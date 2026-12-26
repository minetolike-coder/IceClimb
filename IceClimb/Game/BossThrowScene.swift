import SpriteKit

/// Every 500 m boss mini-game: tap to throw icicles into a rotating ice disc
/// without hitting already stuck icicles. Winning opens a reward chest!
final class BossThrowScene: SKScene {
    private let stageNumber: Int
    private let onComplete: (_ rewardCoins: Int) -> Void

    private let discContainer = SKNode()
    private let discRadius: CGFloat = 68.0
    private var discAngle: CGFloat = 0.0
    private var rotSpeed: CGFloat = 1.65
    private var stuckAngles: [CGFloat] = []

    private var iciclesLeft: Int = 6
    private var isThrowing = false
    private var isFinished = false
    private var flyingIcicle: SKShapeNode?
    private var ammoDots: [SKShapeNode] = []

    private let titleLabel = SKLabelNode(fontNamed: "AvenirNext-Heavy")
    private let hintLabel = SKLabelNode(fontNamed: "AvenirNext-DemiBold")
    private let resultLabel = SKLabelNode(fontNamed: "AvenirNext-Heavy")
    private let readyIcicle = SKShapeNode()

    private var totalTime: CGFloat = 0.0
    private var lastTime: TimeInterval = 0.0
    private var rewardAmount: Int = 0

    init(size: CGSize, stageNumber: Int, onComplete: @escaping (Int) -> Void) {
        self.stageNumber = stageNumber
        self.onComplete = onComplete
        super.init(size: size)
        self.iciclesLeft = min(9, 5 + stageNumber)
        self.rotSpeed = min(3.1, 1.55 + CGFloat(stageNumber) * 0.25)
    }

    required init?(coder aDecoder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    override func didMove(to view: SKView) {
        anchorPoint = CGPoint(x: 0.5, y: 0.5)
        backgroundColor = Palette.skyTop

        buildScene()
    }

    private func buildScene() {
        // Subtle radial glow behind target disc
        let glow = SKShapeNode(circleOfRadius: 120)
        glow.fillColor = SKColor(hex: 0x8ECAE6, alpha: 0.14)
        glow.strokeColor = .clear
        glow.position = CGPoint(x: 0, y: 26)
        addChild(glow)

        // Rotating ice target disc
        discContainer.position = CGPoint(x: 0, y: 26)
        addChild(discContainer)

        let outer = SKShapeNode(circleOfRadius: discRadius)
        outer.fillColor = SKColor(hex: 0x8ECAE6)
        outer.strokeColor = Palette.snowSurface
        outer.lineWidth = 6
        discContainer.addChild(outer)

        let inner = SKShapeNode(circleOfRadius: discRadius * 0.62)
        inner.fillColor = SKColor(hex: 0x5692BE)
        inner.strokeColor = SKColor(hex: 0xD7F3FF, alpha: 0.7)
        inner.lineWidth = 3
        discContainer.addChild(inner)

        let core = SKShapeNode(circleOfRadius: discRadius * 0.24)
        core.fillColor = Palette.snowSurface
        core.strokeColor = .clear
        discContainer.addChild(core)

        // Pre-stuck icicles so challenge is readable immediately
        let presetCount = min(4, 1 + stageNumber)
        for i in 0..<presetCount {
            let a = (CGFloat(i) / CGFloat(presetCount)) * (.pi * 2.0)
            stuckAngles.append(a)
            attachIcicleNode(atAngle: a, isPreset: true)
        }

        // Ready icicle at bottom
        readyIcicle.path = makeIciclePath()
        readyIcicle.fillColor = Palette.snowSurface
        readyIcicle.strokeColor = Palette.snowShadow
        readyIcicle.lineWidth = 1.5
        readyIcicle.position = CGPoint(x: 0, y: -size.height * 0.34)
        addChild(readyIcicle)

        // Header
        titleLabel.text = "БОСС-БРОСОК • \(stageNumber * 500) м"
        titleLabel.fontSize = 24
        titleLabel.fontColor = Palette.sledAccent
        titleLabel.position = CGPoint(x: 0, y: size.height * 0.40)
        addChild(titleLabel)

        hintLabel.text = "Коснись экрана, чтобы метнуть сосульку"
        hintLabel.fontSize = 14
        hintLabel.fontColor = Palette.textMuted
        hintLabel.position = CGPoint(x: 0, y: size.height * 0.32)
        addChild(hintLabel)

        resultLabel.fontSize = 26
        resultLabel.fontColor = Palette.sledAccent
        resultLabel.position = CGPoint(x: 0, y: -size.height * 0.14)
        resultLabel.isHidden = true
        addChild(resultLabel)

        // Ammo dots (left side)
        let startY = -CGFloat(iciclesLeft - 1) * 14.0
        for i in 0..<iciclesLeft {
            let dot = SKShapeNode(circleOfRadius: 6)
            dot.fillColor = Palette.sledAccent
            dot.strokeColor = .clear
            dot.position = CGPoint(x: -size.width * 0.36, y: startY + CGFloat(i) * 28.0)
            addChild(dot)
            ammoDots.append(dot)
        }
    }

    private func makeIciclePath() -> CGPath {
        let p = CGMutablePath()
        p.move(to: CGPoint(x: -5, y: -18))
        p.addLine(to: CGPoint(x: 5, y: -18))
        p.addLine(to: CGPoint(x: 0, y: 24))
        p.closeSubpath()
        return p
    }

    private func attachIcicleNode(atAngle a: CGFloat, isPreset: Bool) {
        let icicle = SKShapeNode(path: makeIciclePath())
        icicle.fillColor = isPreset ? SKColor(hex: 0xD7F3FF) : Palette.sledAccent
        icicle.strokeColor = Palette.sledDark
        icicle.lineWidth = 1.2
        let r = discRadius + 14
        icicle.position = CGPoint(x: cos(a) * r, y: sin(a) * r)
        icicle.zRotation = a + .pi / 2.0
        discContainer.addChild(icicle)
    }

    override func touchesBegan(_ touches: Set<UITouch>, with event: UIEvent?) {
        if isFinished {
            onComplete(rewardAmount)
            return
        }
        guard !isThrowing, iciclesLeft > 0 else { return }
        throwIcicle()
    }

    private func throwIcicle() {
        isThrowing = true
        readyIcicle.isHidden = true

        let proj = SKShapeNode(path: makeIciclePath())
        proj.fillColor = Palette.sledAccent
        proj.strokeColor = Palette.sledDark
        proj.lineWidth = 1.2
        proj.position = readyIcicle.position
        proj.zPosition = 10
        addChild(proj)
        flyingIcicle = proj

        let hitY = discContainer.position.y - discRadius - 14
        proj.run(SKAction.moveTo(y: hitY, duration: 0.11)) { [weak self] in
            self?.resolveHit()
        }
    }

    private func resolveHit() {
        flyingIcicle?.removeFromParent()
        flyingIcicle = nil

        // Impact angle on disc's local coordinate system (bottom is -pi/2)
        let worldHitAngle = -CGFloat.pi / 2.0
        let localAngle = normalizeAngle(worldHitAngle - discAngle)

        // Check collision with existing stuck icicles (~18 deg clearance)
        let collided = stuckAngles.contains { abs(normalizeAngle($0 - localAngle)) < 0.30 }
        if collided {
            WinterAudio.shared.playCrash()
            isFinished = true
            rewardAmount = 0
            resultLabel.text = "СТОЛКНОВЕНИЕ! Нажми, чтобы ехать дальше"
            resultLabel.fontColor = Palette.fuelDanger
            resultLabel.isHidden = false
            hintLabel.isHidden = true
            discContainer.run(SKAction.sequence([
                SKAction.moveBy(x: 10, y: 0, duration: 0.05),
                SKAction.moveBy(x: -20, y: 0, duration: 0.05),
                SKAction.moveBy(x: 10, y: 0, duration: 0.05)
            ]))
            return
        }

        // Stick successfully!
        stuckAngles.append(localAngle)
        attachIcicleNode(atAngle: localAngle, isPreset: false)
        iciclesLeft -= 1
        WinterAudio.shared.playCoin()

        if iciclesLeft < ammoDots.count {
            ammoDots[iciclesLeft].fillColor = SKColor(hex: 0x1E426E, alpha: 0.5)
        }

        // Subtle punch bounce on disc
        discContainer.run(SKAction.sequence([
            SKAction.moveBy(x: 0, y: 8, duration: 0.05),
            SKAction.moveBy(x: 0, y: -8, duration: 0.08)
        ]))

        if iciclesLeft == 0 {
            // Victory! Open reward chest
            isFinished = true
            rewardAmount = 100 + stageNumber * 50
            GameProgress.shared.coins += rewardAmount
            GameProgress.shared.chestsOpened += 1
            WinterAudio.shared.playStunt()
            showChestVictory(reward: rewardAmount)
        } else {
            isThrowing = false
            readyIcicle.isHidden = false
        }
    }

    private func showChestVictory(reward: Int) {
        hintLabel.isHidden = true
        readyIcicle.isHidden = true

        let chest = SKShapeNode(rectOf: CGSize(width: 74, height: 50), cornerRadius: 10)
        chest.fillColor = Palette.fuelBody
        chest.strokeColor = Palette.sledDark
        chest.lineWidth = 3
        chest.position = CGPoint(x: 0, y: -size.height * 0.28)
        chest.setScale(0.2)
        addChild(chest)

        let latch = SKShapeNode(rectOf: CGSize(width: 16, height: 14), cornerRadius: 3)
        latch.fillColor = Palette.sunGlow
        latch.strokeColor = Palette.sledDark
        latch.lineWidth = 1.5
        chest.addChild(latch)

        chest.run(SKAction.scale(to: 1.0, duration: 0.25))

        resultLabel.text = "СУНДУК ОТКРЫТ! +\(reward) МОНЕТ"
        resultLabel.fontColor = Palette.sledAccent
        resultLabel.isHidden = false
    }

    override func update(_ currentTime: TimeInterval) {
        if lastTime == 0 { lastTime = currentTime; return }
        let dt = CGFloat(min(0.05, currentTime - lastTime))
        lastTime = currentTime
        totalTime += dt

        if !isFinished {
            // Gentle playful speed wobble on higher stages
            let wobble = stageNumber >= 2 ? sin(totalTime * 2.2) * 0.45 : 0.0
            discAngle += (rotSpeed + wobble) * dt
            discContainer.zRotation = discAngle
        }
    }

    private func normalizeAngle(_ a: CGFloat) -> CGFloat {
        var x = a.truncatingRemainder(dividingBy: 2.0 * .pi)
        if x > .pi { x -= 2.0 * .pi }
        if x < -.pi { x += 2.0 * .pi }
        return x
    }
}
