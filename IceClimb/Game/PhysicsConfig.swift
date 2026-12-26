import CoreGraphics

/// Centralized physics and gameplay tuning constants.
/// Shared verbatim with the interactive prototype preview so feel stays consistent.
enum PhysicsConfig {
    // World & conversion
    static let pixelsPerMeter: CGFloat = 16.0
    static let fixedDt: CGFloat = 1.0 / 60.0
    static let gravity: CGFloat = 780.0 // pt/s^2 downward

    // Snowmobile geometry (relative to chassis center)
    static let wheelBaseHalf: CGFloat = 30.0     // distance from center to front ski / rear track
    static let wheelOffsetY: CGFloat = -16.0     // rest suspension anchor Y
    static let restSuspension: CGFloat = 18.0    // uncompressed spring length
    static let maxCompression: CGFloat = 15.0    // bump stop
    static let riderHeadOffset: CGPoint = CGPoint(x: -6, y: 34)
    static let riderHeadRadius: CGFloat = 11.0

    // Suspension (elastic and readable)
    static let springStiffness: CGFloat = 46.0   // spring acceleration per pt compression
    static let springDamping: CGFloat = 8.4      // damping ratio tuned for playful bounce
    static let bodyMomentArm: CGFloat = 0.042    // torque from unequal front/rear spring loads

    // Drive & grip
    static let engineAccel: CGFloat = 620.0      // forward drive acceleration on snow
    static let brakeAccel: CGFloat = 460.0       // reverse / brake acceleration
    static let maxForwardSpeed: CGFloat = 560.0  // pt/s (~35 m/s feel)
    static let maxReverseSpeed: CGFloat = 220.0
    static let snowGrip: CGFloat = 0.92          // higher = sticks better up steep hills
    static let rollingDrag: CGFloat = 0.28       // gentle coast drag
    static let airDrag: CGFloat = 0.06

    // Rotation & air control
    static let airPitchTorque: CGFloat = 9.2     // rad/s^2 pitch control while airborne
    static let groundPitchTorque: CGFloat = 2.6  // subtle wheelie / nose shift on ground
    static let maxAngularVel: CGFloat = 7.4
    static let airAngularDamping: CGFloat = 0.75
    static let groundAngularDamping: CGFloat = 5.2

    // Fuel
    static let maxFuel: CGFloat = 100.0
    static let fuelBurnIdle: CGFloat = 2.0       // per second
    static let fuelBurnThrottle: CGFloat = 4.6   // extra per second while pressing gas/brake
    static let fuelPickupAmount: CGFloat = 52.0
    static let fuelIntervalMeters: CGFloat = 110.0

    // Stunts & scoring
    static let coinValue: Int = 5
    static let flipBonus: Int = 50
    static let cleanLandingBonus: Int = 25
    static let cleanLandingMaxAngleDiff: CGFloat = 0.24 // ~14 deg vs slope normal
    static let minAirTimeForBonus: CGFloat = 0.55
    static let flipAngleThreshold: CGFloat = CGFloat.pi * 1.72

    // Crash
    static let headCrashGraceTime: CGFloat = 0.35
}
