import CoreGraphics
import Foundation

enum EndRunReason {
    case flipped
    case outOfFuel
}

struct InputState {
    var gas: Bool = false
    var brake: Bool = false
}

struct StuntEvent {
    enum Kind {
        case backflip
        case frontflip
        case cleanLanding
    }
    let kind: Kind
    let bonus: Int
}

/// Deterministic analytical dual-suspension physics for the snowmobile.
/// Guarantees zero tunneling, elastic spring feel, crisp air tilt, and 60 FPS stability.
final class SnowmobilePhysics {
    var position: CGPoint = CGPoint(x: 60, y: 175)
    var velocity: CGVector = .zero
    var angle: CGFloat = 0.0
    var angularVelocity: CGFloat = 0.0

    var rearCompression: CGFloat = 0.0
    var frontCompression: CGFloat = 0.0
    var isRearGrounded: Bool = false
    var isFrontGrounded: Bool = false
    var isGrounded: Bool { isRearGrounded || isFrontGrounded }

    var fuel: CGFloat = PhysicsConfig.maxFuel
    var distanceMeters: CGFloat = 0.0
    var maxDistanceMeters: CGFloat = 0.0
    var trackPhase: CGFloat = 0.0

    // Stunt tracking
    private var airTime: CGFloat = 0.0
    private var airRotationAccum: CGFloat = 0.0
    private var flipsThisJump: Int = 0
    private var wasGrounded: Bool = true
    private var runTime: CGFloat = 0.0
    private var outOfFuelTimer: CGFloat = 0.0

    private let terrain: TerrainGenerator
    var stats: EffectiveStats

    init(terrain: TerrainGenerator, stats: EffectiveStats = GameProgress.shared.effectiveStats()) {
        self.terrain = terrain
        self.stats = stats
        reset()
    }

    func reset() {
        stats = GameProgress.shared.effectiveStats()
        let startX: CGFloat = 70.0
        let groundY = terrain.height(at: startX)
        position = CGPoint(x: startX, y: groundY + PhysicsConfig.restSuspension + abs(PhysicsConfig.wheelOffsetY) + 4)
        velocity = .zero
        angle = terrain.angle(at: startX)
        angularVelocity = 0.0
        rearCompression = 0.0
        frontCompression = 0.0
        isRearGrounded = false
        isFrontGrounded = false
        fuel = stats.maxFuel
        distanceMeters = 0.0
        maxDistanceMeters = 0.0
        trackPhase = 0.0
        airTime = 0.0
        airRotationAccum = 0.0
        flipsThisJump = 0
        wasGrounded = true
        runTime = 0.0
        outOfFuelTimer = 0.0
    }

    func step(dt: CGFloat, input: InputState, onStunt: (StuntEvent) -> Void, onLand: (CGFloat) -> Void, onEnd: (EndRunReason) -> Void) {
        runTime += dt

        // Fuel consumption (only stops driving when empty, coasts gracefully before end)
        let hasFuel = fuel > 0.0
        if hasFuel {
            let throttleActive = input.gas || input.brake
            let burn = PhysicsConfig.fuelBurnIdle + (throttleActive ? PhysicsConfig.fuelBurnThrottle : 0.0)
            fuel = max(0.0, fuel - burn * dt)
        }

        let effectiveGas = hasFuel && input.gas
        let effectiveBrake = hasFuel && input.brake

        // Gravity
        var ax: CGFloat = 0.0
        var ay: CGFloat = -PhysicsConfig.gravity
        var angAcc: CGFloat = 0.0

        let cosA = cos(angle)
        let sinA = sin(angle)

        // Two contact anchors: rear track and front ski
        let rearAnchor = CGPoint(
            x: position.x + (-PhysicsConfig.wheelBaseHalf) * cosA - PhysicsConfig.wheelOffsetY * sinA,
            y: position.y + (-PhysicsConfig.wheelBaseHalf) * sinA + PhysicsConfig.wheelOffsetY * cosA
        )
        let frontAnchor = CGPoint(
            x: position.x + PhysicsConfig.wheelBaseHalf * cosA - PhysicsConfig.wheelOffsetY * sinA,
            y: position.y + PhysicsConfig.wheelBaseHalf * sinA + PhysicsConfig.wheelOffsetY * cosA
        )

        func evaluateWheel(anchor: CGPoint, offsetSign: CGFloat) -> (grounded: Bool, compression: CGFloat, forceY: CGFloat, normal: CGVector) {
            let groundY = terrain.height(at: anchor.x)
            let n = terrain.normal(at: anchor.x)
            let dist = anchor.y - groundY
            let comp = PhysicsConfig.restSuspension - dist
            if comp > 0 {
                // Anchor velocity along vertical due to body rotation
                let rX = anchor.x - position.x
                let vYAtWheel = velocity.dy + angularVelocity * rX
                let clampedComp = min(comp, PhysicsConfig.maxCompression + 8.0)
                var force = clampedComp * stats.springStiffness - vYAtWheel * stats.springDamping
                force = max(0.0, force)

                // Bump stop correction prevents bottoming out on big landings
                if comp > PhysicsConfig.maxCompression {
                    let excess = comp - PhysicsConfig.maxCompression
                    position.y += excess * 0.55
                    if velocity.dy < 0 { velocity.dy *= 0.45 }
                }

                // Spring torque tilts body to match terrain smoothly
                let torque = offsetSign * PhysicsConfig.wheelBaseHalf * force * PhysicsConfig.bodyMomentArm
                angAcc += torque
                return (true, min(comp, PhysicsConfig.maxCompression), force, n)
            }
            return (false, 0.0, 0.0, n)
        }

        let rear = evaluateWheel(anchor: rearAnchor, offsetSign: -1.0)
        let front = evaluateWheel(anchor: frontAnchor, offsetSign: 1.0)

        isRearGrounded = rear.grounded
        isFrontGrounded = front.grounded
        rearCompression = rear.compression
        frontCompression = front.compression

        // Apply normal suspension forces
        if rear.grounded {
            ax += rear.normal.dx * rear.forceY
            ay += rear.normal.dy * rear.forceY
        }
        if front.grounded {
            ax += front.normal.dx * front.forceY
            ay += front.normal.dy * front.forceY
        }

        // Ground drive / brake along averaged surface tangent
        if isGrounded {
            var nx: CGFloat = 0
            var ny: CGFloat = 0
            if rear.grounded { nx += rear.normal.dx; ny += rear.normal.dy }
            if front.grounded { nx += front.normal.dx; ny += front.normal.dy }
            let nLen = max(0.0001, hypot(nx, ny))
            nx /= nLen; ny /= nLen
            let tx = ny
            let ty = -nx

            let speedAlongSlope = velocity.dx * tx + velocity.dy * ty

            if effectiveGas {
                let speedFactor = max(0.25, 1.0 - max(0, speedAlongSlope) / stats.maxForwardSpeed)
                let drive = stats.engineAccel * stats.grip * speedFactor
                ax += tx * drive
                ay += ty * drive
                angAcc += PhysicsConfig.groundPitchTorque // subtle wheelie feel on gas
            } else if effectiveBrake {
                if speedAlongSlope > 18 {
                    let brake = PhysicsConfig.brakeAccel * 1.35 * stats.grip
                    ax -= tx * brake
                    ay -= ty * brake
                } else {
                    let revFactor = max(0.2, 1.0 - max(0, -speedAlongSlope) / PhysicsConfig.maxReverseSpeed)
                    let rev = PhysicsConfig.brakeAccel * 0.72 * revFactor * stats.grip
                    ax -= tx * rev
                    ay -= ty * rev
                }
                angAcc -= PhysicsConfig.groundPitchTorque
            }

            // Rolling drag (lower on frozen lake!)
            ax -= tx * speedAlongSlope * stats.rollingDrag
            ay -= ty * speedAlongSlope * stats.rollingDrag

            // Ground angular damping
            angularVelocity *= max(0, 1.0 - PhysicsConfig.groundAngularDamping * dt)

            // Detect landing event
            if !wasGrounded && airTime > 0.16 {
                let impactSpeed = min(1.0, abs(velocity.dy) / 520.0)
                onLand(impactSpeed)

                if airTime >= PhysicsConfig.minAirTimeForBonus {
                    let slopeAngle = terrain.angle(at: position.x)
                    let diff = abs(normalizeAngle(angle - slopeAngle))
                    if diff <= PhysicsConfig.cleanLandingMaxAngleDiff && flipsThisJump == 0 {
                        onStunt(StuntEvent(kind: .cleanLanding, bonus: PhysicsConfig.cleanLandingBonus))
                    } else if diff <= PhysicsConfig.cleanLandingMaxAngleDiff * 1.4 && flipsThisJump > 0 {
                        onStunt(StuntEvent(kind: .cleanLanding, bonus: PhysicsConfig.cleanLandingBonus))
                    }
                }
                airTime = 0.0
                airRotationAccum = 0.0
                flipsThisJump = 0
            }

            trackPhase += speedAlongSlope * dt * 0.08
        } else {
            // Airborne tilt controls: Gas tilts nose down (frontflip), Brake tilts nose up (backflip)
            // Classic Hill Climb Racing intuition feels super natural!
            if effectiveGas {
                angAcc -= stats.airPitchTorque
            } else if effectiveBrake {
                angAcc += stats.airPitchTorque
            }

            airTime += dt
            velocity.dx *= max(0, 1.0 - PhysicsConfig.airDrag * dt)
            angularVelocity *= max(0, 1.0 - PhysicsConfig.airAngularDamping * dt)

            // Accumulate rotation for flip bonuses
            let prevAccum = airRotationAccum
            airRotationAccum += angularVelocity * dt
            if abs(airRotationAccum) >= PhysicsConfig.flipAngleThreshold &&
                floor(abs(airRotationAccum) / PhysicsConfig.flipAngleThreshold) > floor(abs(prevAccum) / PhysicsConfig.flipAngleThreshold) {
                flipsThisJump += 1
                if airRotationAccum > 0 {
                    onStunt(StuntEvent(kind: .backflip, bonus: PhysicsConfig.flipBonus))
                } else {
                    onStunt(StuntEvent(kind: .frontflip, bonus: PhysicsConfig.flipBonus))
                }
            }

            if input.gas {
                trackPhase += 12.0 * dt
            }
        }

        // Integrate velocities & position
        velocity.dx += ax * dt
        velocity.dy += ay * dt

        // Soft speed clamps
        velocity.dx = max(-PhysicsConfig.maxReverseSpeed, min(stats.maxForwardSpeed * 1.15, velocity.dx))

        position.x += velocity.dx * dt
        position.y += velocity.dy * dt

        // Soft rear wall boundary behind starting line
        if position.x < -55 {
            position.x = -55
            if velocity.dx < 0 { velocity.dx = 0 }
        }

        angularVelocity += angAcc * dt
        angularVelocity = max(-PhysicsConfig.maxAngularVel, min(PhysicsConfig.maxAngularVel, angularVelocity))
        angle += angularVelocity * dt

        // Distance tracking
        distanceMeters = max(0, (position.x - 70.0) / PhysicsConfig.pixelsPerMeter)
        maxDistanceMeters = max(maxDistanceMeters, distanceMeters)

        // Head crash detection
        if runTime > PhysicsConfig.headCrashGraceTime {
            let headWorld = CGPoint(
                x: position.x + PhysicsConfig.riderHeadOffset.x * cos(angle) - PhysicsConfig.riderHeadOffset.y * sin(angle),
                y: position.y + PhysicsConfig.riderHeadOffset.x * sin(angle) + PhysicsConfig.riderHeadOffset.y * cos(angle)
            )
            let headGroundY = terrain.height(at: headWorld.x)
            if headWorld.y - PhysicsConfig.riderHeadRadius * 0.72 < headGroundY {
                onEnd(.flipped)
                return
            }
        }

        // Out-of-fuel end detection (once sled slows down)
        if !hasFuel {
            if abs(velocity.dx) < 28.0 && isGrounded {
                outOfFuelTimer += dt
                if outOfFuelTimer > 1.25 {
                    onEnd(.outOfFuel)
                    return
                }
            } else {
                outOfFuelTimer = 0.0
            }
        }

        wasGrounded = isGrounded
    }

    private func normalizeAngle(_ a: CGFloat) -> CGFloat {
        var x = a.truncatingRemainder(dividingBy: 2.0 * .pi)
        if x > .pi { x -= 2.0 * .pi }
        if x < -.pi { x += 2.0 * .pi }
        return x
    }
}
