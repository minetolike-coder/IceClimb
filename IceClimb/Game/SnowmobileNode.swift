import SpriteKit

/// Minimalist geometric snowmobile drawn with flat crisp winter shapes.
/// Animates front ski & rear track compression, headlight glow, and rider scarf.
final class SnowmobileNode: SKNode {
    private let bodyContainer = SKNode()
    private let rearTrackGroup = SKNode()
    private let frontSkiGroup = SKNode()
    private let scarfLine = SKShapeNode()
    private var scarfPoints: [CGPoint] = Array(repeating: .zero, count: 6)
    private var cleatNodes: [SKShapeNode] = []

    private var chassisNode: SKShapeNode?
    private var stripeNode: SKShapeNode?
    private var torsoNode: SKShapeNode?
    private var armNode: SKShapeNode?
    private var visorNode: SKShapeNode?
    private var strutNode: SKShapeNode?

    override init() {
        super.init()
        buildGeometry()
        apply(model: GameProgress.shared.selectedSled)
    }

    required init?(coder aDecoder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    func apply(model: SnowmobileModel) {
        chassisNode?.fillColor = SKColor(hex: model.bodyHex)
        stripeNode?.fillColor = SKColor(hex: model.accentHex)
        torsoNode?.fillColor = SKColor(hex: model.suitHex)
        armNode?.fillColor = SKColor(hex: model.suitHex)
        visorNode?.fillColor = SKColor(hex: model.accentHex)
        strutNode?.fillColor = SKColor(hex: model.accentHex)
        scarfLine.strokeColor = SKColor(hex: model.accentHex)
    }

    private func buildGeometry() {
        // Rear track & bogie wheels
        let trackOuter = SKShapeNode(rectOf: CGSize(width: 44, height: 15), cornerRadius: 7.5)
        trackOuter.fillColor = Palette.sledDark
        trackOuter.strokeColor = Palette.snowShadow
        trackOuter.lineWidth = 1.5
        rearTrackGroup.addChild(trackOuter)

        for offsetX in [-13.0, 0.0, 13.0] {
            let wheel = SKShapeNode(circleOfRadius: 5)
            wheel.fillColor = Palette.snowShadow
            wheel.strokeColor = .clear
            wheel.position = CGPoint(x: offsetX, y: 0)
            rearTrackGroup.addChild(wheel)
        }

        // Animated cleats on track
        for i in 0..<6 {
            let cleat = SKShapeNode(rectOf: CGSize(width: 4, height: 3), cornerRadius: 1)
            cleat.fillColor = Palette.sledAccent
            cleat.strokeColor = .clear
            cleat.position = CGPoint(x: -15 + CGFloat(i) * 6, y: -7.5)
            rearTrackGroup.addChild(cleat)
            cleatNodes.append(cleat)
        }
        addChild(rearTrackGroup)

        // Front ski
        let skiPath = CGMutablePath()
        skiPath.move(to: CGPoint(x: -18, y: 0))
        skiPath.addLine(to: CGPoint(x: 15, y: 0))
        skiPath.addQuadCurve(to: CGPoint(x: 24, y: 10), control: CGPoint(x: 23, y: 2))
        skiPath.addLine(to: CGPoint(x: 21, y: 12))
        skiPath.addQuadCurve(to: CGPoint(x: 13, y: 4), control: CGPoint(x: 19, y: 5))
        skiPath.addLine(to: CGPoint(x: -18, y: 4))
        skiPath.closeSubpath()
        let ski = SKShapeNode(path: skiPath)
        ski.fillColor = Palette.sledDark
        ski.strokeColor = Palette.snowShadow
        ski.lineWidth = 1.2
        frontSkiGroup.addChild(ski)

        let strut = SKShapeNode(rectOf: CGSize(width: 5, height: 18), cornerRadius: 2)
        strut.fillColor = Palette.sledAccent
        strut.strokeColor = .clear
        strut.position = CGPoint(x: -2, y: 11)
        strut.zRotation = -0.18
        strutNode = strut
        frontSkiGroup.addChild(strut)
        addChild(frontSkiGroup)

        // Main chassis
        let chassisPath = CGMutablePath()
        chassisPath.move(to: CGPoint(x: -34, y: -4))
        chassisPath.addLine(to: CGPoint(x: 24, y: -4))
        chassisPath.addLine(to: CGPoint(x: 34, y: 8))
        chassisPath.addLine(to: CGPoint(x: 16, y: 19))
        chassisPath.addLine(to: CGPoint(x: -10, y: 12))
        chassisPath.addLine(to: CGPoint(x: -30, y: 12))
        chassisPath.closeSubpath()

        let chassis = SKShapeNode(path: chassisPath)
        chassis.fillColor = Palette.sledBody
        chassis.strokeColor = Palette.sledDark
        chassis.lineWidth = 2.0
        chassisNode = chassis
        bodyContainer.addChild(chassis)

        // Warm yellow accent stripe
        let stripePath = CGMutablePath()
        stripePath.move(to: CGPoint(x: -26, y: 2))
        stripePath.addLine(to: CGPoint(x: 22, y: 2))
        stripePath.addLine(to: CGPoint(x: 27, y: 8))
        stripePath.addLine(to: CGPoint(x: -20, y: 8))
        stripePath.closeSubpath()
        let stripe = SKShapeNode(path: stripePath)
        stripe.fillColor = Palette.sledAccent
        stripe.strokeColor = .clear
        stripeNode = stripe
        bodyContainer.addChild(stripe)

        // Windshield
        let windshieldPath = CGMutablePath()
        windshieldPath.move(to: CGPoint(x: 14, y: 18))
        windshieldPath.addLine(to: CGPoint(x: 24, y: 13))
        windshieldPath.addLine(to: CGPoint(x: 9, y: 29))
        windshieldPath.closeSubpath()
        let windshield = SKShapeNode(path: windshieldPath)
        windshield.fillColor = SKColor(hex: 0x8ECAE6, alpha: 0.78)
        windshield.strokeColor = Palette.sledDark
        windshield.lineWidth = 1.4
        bodyContainer.addChild(windshield)

        // Soft warm headlight beam
        let beamPath = CGMutablePath()
        beamPath.move(to: CGPoint(x: 31, y: 10))
        beamPath.addLine(to: CGPoint(x: 125, y: 28))
        beamPath.addLine(to: CGPoint(x: 125, y: -14))
        beamPath.closeSubpath()
        let beam = SKShapeNode(path: beamPath)
        beam.fillColor = SKColor(hex: 0xFFD166, alpha: 0.14)
        beam.strokeColor = .clear
        bodyContainer.addChild(beam)

        // Headlight dot
        let lamp = SKShapeNode(circleOfRadius: 4)
        lamp.fillColor = Palette.sunGlow
        lamp.strokeColor = .clear
        lamp.position = CGPoint(x: 30, y: 10)
        bodyContainer.addChild(lamp)

        // Rider torso
        let torso = SKShapeNode(rectOf: CGSize(width: 14, height: 20), cornerRadius: 6)
        torso.fillColor = Palette.riderSuit
        torso.strokeColor = Palette.sledDark
        torso.lineWidth = 1.5
        torso.position = CGPoint(x: -9, y: 21)
        torso.zRotation = -0.18
        torsoNode = torso
        bodyContainer.addChild(torso)

        // Rider arm reaching handlebar
        let arm = SKShapeNode(rectOf: CGSize(width: 16, height: 5), cornerRadius: 2.5)
        arm.fillColor = Palette.riderSuit
        arm.strokeColor = .clear
        arm.position = CGPoint(x: 2, y: 22)
        arm.zRotation = -0.22
        armNode = arm
        bodyContainer.addChild(arm)

        // Flowing scarf (behind helmet)
        scarfLine.strokeColor = Palette.scarf
        scarfLine.lineWidth = 4.5
        scarfLine.lineCap = .round
        scarfLine.lineJoin = .round
        scarfLine.fillColor = .clear
        bodyContainer.addChild(scarfLine)

        // Helmet
        let helmet = SKShapeNode(circleOfRadius: PhysicsConfig.riderHeadRadius)
        helmet.fillColor = Palette.snowSurface
        helmet.strokeColor = Palette.sledDark
        helmet.lineWidth = 1.8
        helmet.position = PhysicsConfig.riderHeadOffset
        bodyContainer.addChild(helmet)

        // Visor
        let visor = SKShapeNode(rectOf: CGSize(width: 10, height: 6), cornerRadius: 2.5)
        visor.fillColor = Palette.sledAccent
        visor.strokeColor = Palette.sledDark
        visor.lineWidth = 1.0
        visor.position = CGPoint(x: PhysicsConfig.riderHeadOffset.x + 5.5, y: PhysicsConfig.riderHeadOffset.y + 1)
        visorNode = visor
        bodyContainer.addChild(visor)

        addChild(bodyContainer)
    }

    func sync(with physics: SnowmobilePhysics, time: CGFloat) {
        position = physics.position
        zRotation = physics.angle

        let rearY = PhysicsConfig.wheelOffsetY - PhysicsConfig.restSuspension + physics.rearCompression + 8
        let frontY = PhysicsConfig.wheelOffsetY - PhysicsConfig.restSuspension + physics.frontCompression + 2

        rearTrackGroup.position = CGPoint(x: -PhysicsConfig.wheelBaseHalf + 6, y: rearY)
        frontSkiGroup.position = CGPoint(x: PhysicsConfig.wheelBaseHalf - 2, y: frontY)

        // Subtle cleat cycle on rear track
        let count = cleatNodes.count
        for (i, cleat) in cleatNodes.enumerated() {
            let phase = (physics.trackPhase + CGFloat(i) * (6.0 / CGFloat(count))).truncatingRemainder(dividingBy: 6.0)
            let norm = phase < 0 ? phase + 6.0 : phase
            let x = -18.0 + (norm / 6.0) * 36.0
            cleat.position = CGPoint(x: x, y: -7.5)
        }

        // Trailing scarf wave
        let speed = min(1.0, hypot(physics.velocity.dx, physics.velocity.dy) / 380.0)
        let neck = CGPoint(x: PhysicsConfig.riderHeadOffset.x - 4, y: PhysicsConfig.riderHeadOffset.y - 8)
        let path = CGMutablePath()
        path.move(to: neck)
        for i in 1..<scarfPoints.count {
            let t = CGFloat(i)
            let wave = sin(time * (10.0 + speed * 8.0) - t * 0.9) * (2.5 + speed * 4.5)
            let dx = -(5.5 + speed * 4.5) * t
            let dy = -1.2 * t + wave
            path.addLine(to: CGPoint(x: neck.x + dx, y: neck.y + dy))
        }
        scarfLine.path = path
    }
}
