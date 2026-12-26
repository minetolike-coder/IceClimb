import SpriteKit
import UIKit

/// Racing prototype scene for «Ледяной подъём».
/// Phase 1: Pure hill-climb snowmobile racing with elastic suspension, fuel, coins, flips, snow particles, and one-tap restart.
final class GameScene: SKScene {
    // MARK: - Core systems
    private let theme: LocationTheme = GameProgress.shared.selectedLocation
    private lazy var terrain = TerrainGenerator(seed: theme.terrainSeed, hillAmpMult: theme.hillAmpMult)
    private lazy var physics = SnowmobilePhysics(terrain: terrain)
    private let sledNode = SnowmobileNode()
    private let worldCamera = SKCameraNode()

    // MARK: - Layers
    private let backgroundLayer = SKNode()
    private let terrainLayer = SKNode()
    private let pickupLayer = SKNode()
    private let fxLayer = SKNode()
    private let hudLayer = SKNode()

    // Parallax shapes
    private var farMountains: [SKShapeNode] = []
    private var midMountains: [SKShapeNode] = []
    private var auroraRibbons: [SKShapeNode] = []

    // Terrain chunk cache
    private let chunkWidth: CGFloat = 520.0
    private var activeChunks: [Int: SKNode] = [:]

    // Pickups
    private enum PickupKind { case coin, fuel }
    private struct PickupItem {
        let id: Int
        let kind: PickupKind
        let position: CGPoint
        let node: SKNode
        var collected: Bool = false
    }
    private var pickups: [PickupItem] = []
    private var nextPickupChunk: Int = 0
    private var pickupIdCounter: Int = 0
    private var nextFuelMeter: CGFloat = 95.0
    private var nextBossMeter: Int = 500

    // Falling snow particles
    private struct Snowflake {
        let node: SKShapeNode
        var x: CGFloat
        var y: CGFloat
        var speedY: CGFloat
        var drift: CGFloat
        var phase: CGFloat
    }
    private var snowflakes: [Snowflake] = []

    // Spray particles
    private var sprayTimer: CGFloat = 0.0

    // Input & state
    private var activeTouches: [UITouch: String] = [:] // "gas" or "brake"
    private var input = InputState()
    private var isGameOver = false
    private var isBossActive = false
    private var totalTime: CGFloat = 0.0
    private var accumulator: CGFloat = 0.0
    private var lastUpdateTime: TimeInterval = 0.0

    // Run stats & persistence
    private var runCoins: Int = 0
    private var totalCoins: Int = GameProgress.shared.coins
    private var bestMeters: Int = GameProgress.shared.bestMeters

    // MARK: - HUD nodes
    private let distanceLabel = SKLabelNode(fontNamed: "AvenirNext-Heavy")
    private let bestLabel = SKLabelNode(fontNamed: "AvenirNext-DemiBold")
    private let coinLabel = SKLabelNode(fontNamed: "AvenirNext-Heavy")
    private let fuelBarBg = SKShapeNode()
    private let fuelBarFill = SKShapeNode()
    private let fuelIcon = SKShapeNode()
    private let muteButton = SKShapeNode(circleOfRadius: 20)
    private let muteLabel = SKLabelNode(fontNamed: "AvenirNext-Bold")
    private let garageButton = SKShapeNode(rectOf: CGSize(width: 78, height: 32), cornerRadius: 12)
    private let garageLabel = SKLabelNode(fontNamed: "AvenirNext-Bold")

    private let brakeButton = SKShapeNode()
    private let gasButton = SKShapeNode()
    private let brakeLabel = SKLabelNode(fontNamed: "AvenirNext-Heavy")
    private let gasLabel = SKLabelNode(fontNamed: "AvenirNext-Heavy")

    private let gameOverOverlay = SKNode()
    private let gameOverTitle = SKLabelNode(fontNamed: "AvenirNext-Heavy")
    private let gameOverStats = SKLabelNode(fontNamed: "AvenirNext-DemiBold")
    private let restartHint = SKLabelNode(fontNamed: "AvenirNext-Bold")
    private let overGarageButton = SKShapeNode(rectOf: CGSize(width: 150, height: 36), cornerRadius: 12)

    // MARK: - Lifecycle
    override func didMove(to view: SKView) {
        anchorPoint = CGPoint(x: 0.5, y: 0.5)
        backgroundColor = Palette.skyMid

        camera = worldCamera
        addChild(worldCamera)

        addChild(backgroundLayer)
        addChild(terrainLayer)
        addChild(pickupLayer)
        addChild(sledNode)
        addChild(fxLayer)

        worldCamera.addChild(hudLayer)

        buildSkyAndParallax()
        buildSnowfall()
        buildHUD()
        buildGameOverOverlay()
        layoutHUD()

        startNewRun()
    }

    override func didChangeSize(_ oldSize: CGSize) {
        super.didChangeSize(oldSize)
        layoutHUD()
    }

    // MARK: - Visual Setup
    private func buildSkyAndParallax() {
        // Sky gradient plane attached to camera so it always fills viewport
        let skyNode = SKSpriteNode(texture: makeSkyTexture(), size: CGSize(width: 2400, height: 1400))
        skyNode.zPosition = -100
        worldCamera.addChild(skyNode)

        if theme.showStars {
            for _ in 0..<45 {
                let star = SKShapeNode(circleOfRadius: CGFloat.random(in: 1.0...2.2))
                star.fillColor = SKColor(hex: 0xFFFFFF, alpha: CGFloat.random(in: 0.45...0.95))
                star.strokeColor = .clear
                star.position = CGPoint(x: CGFloat.random(in: -620...620), y: CGFloat.random(in: 20...340))
                star.zPosition = -97
                worldCamera.addChild(star)
            }
        }

        if theme.showAurora {
            let auroraColors: [UInt32] = [0x4ECDC4, 0x64DFDF, 0x80FFDB]
            for (i, hex) in auroraColors.enumerated() {
                let path = CGMutablePath()
                path.move(to: CGPoint(x: -700, y: 120 + CGFloat(i) * 28))
                path.addCurve(
                    to: CGPoint(x: 700, y: 145 + CGFloat(i) * 24),
                    control1: CGPoint(x: -240, y: 240 + CGFloat(i) * 18),
                    control2: CGPoint(x: 240, y: 70 + CGFloat(i) * 26)
                )
                let ribbon = SKShapeNode(path: path)
                ribbon.strokeColor = SKColor(hex: hex, alpha: 0.24)
                ribbon.lineWidth = 26
                ribbon.lineCap = .round
                ribbon.zPosition = -96
                worldCamera.addChild(ribbon)
                auroraRibbons.append(ribbon)
            }
        }

        // Warm winter sun / moon glow in upper right
        let sunGlow = SKShapeNode(circleOfRadius: 72)
        sunGlow.fillColor = SKColor(hex: theme.sunHex, alpha: 0.14)
        sunGlow.strokeColor = .clear
        sunGlow.position = CGPoint(x: 240, y: 120)
        sunGlow.zPosition = -95
        worldCamera.addChild(sunGlow)

        let sunCore = SKShapeNode(circleOfRadius: 34)
        sunCore.fillColor = SKColor(hex: theme.sunHex, alpha: 0.85)
        sunCore.strokeColor = .clear
        sunCore.position = CGPoint(x: 240, y: 120)
        sunCore.zPosition = -94
        worldCamera.addChild(sunCore)

        // Two repeating mountain silhouette layers
        for i in 0..<3 {
            let far = makeMountainBand(width: 1200, baseHeight: 190, peakAmp: 95, color: SKColor(hex: theme.mountainFarHex), seed: CGFloat(i) * 2.1 + 1.0)
            far.zPosition = -80
            backgroundLayer.addChild(far)
            farMountains.append(far)

            let mid = makeMountainBand(width: 1200, baseHeight: 130, peakAmp: 62, color: SKColor(hex: theme.mountainMidHex), seed: CGFloat(i) * 1.7 + 4.3)
            mid.zPosition = -60
            backgroundLayer.addChild(mid)
            midMountains.append(mid)
        }
    }

    private func makeSkyTexture() -> SKTexture {
        let size = CGSize(width: 4, height: 256)
        UIGraphicsBeginImageContextWithOptions(size, true, 1.0)
        guard let ctx = UIGraphicsGetCurrentContext() else {
            UIGraphicsEndImageContext()
            return SKTexture()
        }
        let colors = theme.skyColors.map { UIColor(hex: $0).cgColor } as CFArray
        let locations: [CGFloat] = [0.0, 0.36, 0.72, 1.0]
        if let gradient = CGGradient(colorsSpace: CGColorSpaceCreateDeviceRGB(), colors: colors, locations: locations) {
            ctx.drawLinearGradient(gradient, start: .zero, end: CGPoint(x: 0, y: size.height), options: [])
        }
        let img = UIGraphicsGetImageFromCurrentImageContext()
        UIGraphicsEndImageContext()
        return img.map { SKTexture(image: $0) } ?? SKTexture()
    }

    private func makeMountainBand(width: CGFloat, baseHeight: CGFloat, peakAmp: CGFloat, color: SKColor, seed: CGFloat) -> SKShapeNode {
        let path = CGMutablePath()
        path.move(to: CGPoint(x: -width / 2, y: -500))
        let steps = 16
        for s in 0...steps {
            let t = CGFloat(s) / CGFloat(steps)
            let x = -width / 2 + t * width
            let y = baseHeight + abs(sin(t * .pi * 3.0 + seed)) * peakAmp + sin(t * .pi * 7.0 + seed * 1.4) * (peakAmp * 0.28)
            path.addLine(to: CGPoint(x: x, y: y))
        }
        path.addLine(to: CGPoint(x: width / 2, y: -500))
        path.closeSubpath()
        let node = SKShapeNode(path: path)
        node.fillColor = color
        node.strokeColor = .clear
        return node
    }

    private func buildSnowfall() {
        for _ in 0..<42 {
            let r = CGFloat.random(in: 1.5...3.4)
            let flake = SKShapeNode(circleOfRadius: r)
            flake.fillColor = SKColor(hex: 0xFFFFFF, alpha: CGFloat.random(in: 0.35...0.8))
            flake.strokeColor = .clear
            flake.zPosition = 30
            worldCamera.addChild(flake)
            snowflakes.append(Snowflake(
                node: flake,
                x: CGFloat.random(in: -700...700),
                y: CGFloat.random(in: -380...380),
                speedY: CGFloat.random(in: 36...88),
                drift: CGFloat.random(in: 18...46),
                phase: CGFloat.random(in: 0...(2 * .pi))
            ))
        }
    }

    private func buildHUD() {
        hudLayer.zPosition = 100

        // Distance label
        distanceLabel.fontSize = 30
        distanceLabel.fontColor = Palette.textLight
        distanceLabel.horizontalAlignmentMode = .center
        distanceLabel.verticalAlignmentMode = .top
        hudLayer.addChild(distanceLabel)

        bestLabel.fontSize = 13
        bestLabel.fontColor = Palette.textMuted
        bestLabel.horizontalAlignmentMode = .center
        bestLabel.verticalAlignmentMode = .top
        hudLayer.addChild(bestLabel)

        // Coin label
        coinLabel.fontSize = 20
        coinLabel.fontColor = Palette.coinGold
        coinLabel.horizontalAlignmentMode = .left
        coinLabel.verticalAlignmentMode = .center
        hudLayer.addChild(coinLabel)

        // Fuel bar
        fuelBarBg.fillColor = Palette.hudPanel
        fuelBarBg.strokeColor = Palette.hudBorder
        fuelBarBg.lineWidth = 1.5
        hudLayer.addChild(fuelBarBg)

        fuelBarFill.fillColor = Palette.fuelBody
        fuelBarFill.strokeColor = .clear
        hudLayer.addChild(fuelBarFill)

        // Small fuel icon
        let canPath = CGMutablePath()
        canPath.addRoundedRect(in: CGRect(x: -7, y: -9, width: 14, height: 18), cornerWidth: 3, cornerHeight: 3)
        fuelIcon.path = canPath
        fuelIcon.fillColor = Palette.fuelBody
        fuelIcon.strokeColor = Palette.sledDark
        fuelIcon.lineWidth = 1.2
        hudLayer.addChild(fuelIcon)

        // Mute button
        muteButton.fillColor = Palette.hudPanel
        muteButton.strokeColor = Palette.hudBorder
        muteButton.lineWidth = 1.5
        hudLayer.addChild(muteButton)

        muteLabel.fontSize = 16
        muteLabel.fontColor = Palette.textLight
        muteLabel.verticalAlignmentMode = .center
        muteLabel.horizontalAlignmentMode = .center
        muteButton.addChild(muteLabel)
        updateMuteVisual()

        // Garage button
        garageButton.fillColor = Palette.hudPanel
        garageButton.strokeColor = Palette.hudBorder
        garageButton.lineWidth = 1.5
        hudLayer.addChild(garageButton)

        garageLabel.text = "ГАРАЖ"
        garageLabel.fontSize = 12
        garageLabel.fontColor = Palette.textLight
        garageLabel.verticalAlignmentMode = .center
        garageLabel.horizontalAlignmentMode = .center
        garageButton.addChild(garageLabel)

        // Gas / Brake buttons
        let btnRect = CGRect(x: -66, y: -42, width: 132, height: 84)
        brakeButton.path = CGPath(roundedRect: btnRect, cornerWidth: 22, cornerHeight: 22, transform: nil)
        brakeButton.fillColor = Palette.hudPanel
        brakeButton.strokeColor = Palette.hudBorder
        brakeButton.lineWidth = 2.0
        hudLayer.addChild(brakeButton)

        brakeLabel.text = "ТОРМОЗ"
        brakeLabel.fontSize = 17
        brakeLabel.fontColor = Palette.textLight
        brakeLabel.verticalAlignmentMode = .center
        brakeLabel.horizontalAlignmentMode = .center
        brakeButton.addChild(brakeLabel)

        gasButton.path = CGPath(roundedRect: btnRect, cornerWidth: 22, cornerHeight: 22, transform: nil)
        gasButton.fillColor = Palette.hudPanel
        gasButton.strokeColor = SKColor(hex: 0xFFD166, alpha: 0.72)
        gasButton.lineWidth = 2.2
        hudLayer.addChild(gasButton)

        gasLabel.text = "ГАЗ"
        gasLabel.fontSize = 20
        gasLabel.fontColor = Palette.sledAccent
        gasLabel.verticalAlignmentMode = .center
        gasLabel.horizontalAlignmentMode = .center
        gasButton.addChild(gasLabel)
    }

    private func buildGameOverOverlay() {
        gameOverOverlay.zPosition = 200
        gameOverOverlay.isHidden = true

        let dim = SKShapeNode(rectOf: CGSize(width: 2400, height: 1400))
        dim.fillColor = SKColor(hex: 0x071426, alpha: 0.62)
        dim.strokeColor = .clear
        gameOverOverlay.addChild(dim)

        let card = SKShapeNode(rectOf: CGSize(width: 360, height: 228), cornerRadius: 24)
        card.fillColor = SKColor(hex: 0x102847, alpha: 0.96)
        card.strokeColor = Palette.hudBorder
        card.lineWidth = 2.0
        gameOverOverlay.addChild(card)

        gameOverTitle.fontSize = 28
        gameOverTitle.fontColor = Palette.textLight
        gameOverTitle.position = CGPoint(x: 0, y: 60)
        gameOverOverlay.addChild(gameOverTitle)

        gameOverStats.fontSize = 16
        gameOverStats.fontColor = Palette.textMuted
        gameOverStats.position = CGPoint(x: 0, y: 18)
        gameOverOverlay.addChild(gameOverStats)

        overGarageButton.fillColor = SKColor(hex: 0x1D4473)
        overGarageButton.strokeColor = Palette.sledAccent
        overGarageButton.lineWidth = 1.8
        overGarageButton.position = CGPoint(x: 0, y: -26)
        gameOverOverlay.addChild(overGarageButton)

        let ogLbl = SKLabelNode(fontNamed: "AvenirNext-Heavy")
        ogLbl.text = "ГАРАЖ / ПРОКАЧКА"
        ogLbl.fontSize = 12
        ogLbl.fontColor = Palette.sledAccent
        ogLbl.verticalAlignmentMode = .center
        overGarageButton.addChild(ogLbl)

        restartHint.text = "Коснись мимо кнопки для нового заезда"
        restartHint.fontSize = 13
        restartHint.fontColor = Palette.textLight
        restartHint.position = CGPoint(x: 0, y: -74)
        gameOverOverlay.addChild(restartHint)

        hudLayer.addChild(gameOverOverlay)
    }

    private func layoutHUD() {
        let halfW = size.width / 2.0
        let halfH = size.height / 2.0
        let safeTop = view?.safeAreaInsets.top ?? 12
        let safeBottom = view?.safeAreaInsets.bottom ?? 12
        let safeSide = max(24, view?.safeAreaInsets.left ?? 24)

        let topY = halfH - max(18, safeTop + 12)
        distanceLabel.position = CGPoint(x: 0, y: topY)
        bestLabel.position = CGPoint(x: 0, y: topY - 34)

        // Fuel bar (top-left)
        let fuelX = -halfW + safeSide + 24
        fuelIcon.position = CGPoint(x: fuelX, y: topY - 14)
        let barW: CGFloat = 136
        let barH: CGFloat = 16
        fuelBarBg.path = CGPath(roundedRect: CGRect(x: 0, y: -barH / 2, width: barW, height: barH), cornerWidth: 8, cornerHeight: 8, transform: nil)
        fuelBarBg.position = CGPoint(x: fuelX + 18, y: topY - 14)
        fuelBarFill.position = fuelBarBg.position

        // Coins right under fuel bar
        coinLabel.position = CGPoint(x: fuelX - 6, y: topY - 40)

        // Mute & Garage buttons (top-right)
        muteButton.position = CGPoint(x: halfW - safeSide - 12, y: topY - 16)
        garageButton.position = CGPoint(x: halfW - safeSide - 82, y: topY - 16)

        // Bottom pedals
        let btnY = -halfH + max(60, safeBottom + 56)
        brakeButton.position = CGPoint(x: -halfW + safeSide + 68, y: btnY)
        gasButton.position = CGPoint(x: halfW - safeSide - 68, y: btnY)
    }

    private func updateMuteVisual() {
        muteLabel.text = WinterAudio.shared.isMuted ? "×" : "♪"
        muteLabel.fontColor = WinterAudio.shared.isMuted ? Palette.textMuted : Palette.sledAccent
    }

    // MARK: - Run Management
    private func startNewRun() {
        isGameOver = false
        isBossActive = false
        gameOverOverlay.isHidden = true
        activeTouches.removeAll()
        input = InputState()
        updateButtonHighlights()

        physics.reset()
        sledNode.apply(model: GameProgress.shared.selectedSled)
        runCoins = 0
        nextFuelMeter = 90.0
        nextBossMeter = 500
        nextPickupChunk = 0
        lastUpdateTime = 0.0
        accumulator = 0.0

        // Reset terrain chunks & pickups
        activeChunks.values.forEach { $0.removeFromParent() }
        activeChunks.removeAll()
        pickups.forEach { $0.node.removeFromParent() }
        pickups.removeAll()
        fxLayer.removeAllChildren()

        ensureTerrainAndPickups(aroundX: physics.position.x)
        sledNode.sync(with: physics, time: totalTime)
        worldCamera.position = CGPoint(x: physics.position.x + 120, y: physics.position.y + 42)
        updateHUD()
    }

    private func openGarage() {
        let dist = Int(physics.maxDistanceMeters)
        if !isGameOver {
            GameProgress.shared.coins += runCoins
            if dist > GameProgress.shared.bestMeters {
                GameProgress.shared.bestMeters = dist
            }
            runCoins = 0
        }
        let garage = GarageScene(size: size)
        garage.scaleMode = .resizeFill
        view?.presentScene(garage, transition: SKTransition.fade(withDuration: 0.25))
    }

    private func finishRun(reason: EndRunReason) {
        guard !isGameOver else { return }
        isGameOver = true
        input = InputState()
        activeTouches.removeAll()
        updateButtonHighlights()

        let dist = Int(physics.maxDistanceMeters)
        if dist > bestMeters {
            bestMeters = dist
            GameProgress.shared.bestMeters = bestMeters
        }
        totalCoins = GameProgress.shared.coins + runCoins
        GameProgress.shared.coins = totalCoins

        if reason == .flipped {
            gameOverTitle.text = "ПЕРЕВОРОТ!"
            WinterAudio.shared.playCrash()
        } else {
            gameOverTitle.text = "НЕТ ТОПЛИВА"
            WinterAudio.shared.playCrash()
        }

        gameOverStats.text = "Дистанция: \(dist) м   •   Монеты: +\(runCoins)"
        gameOverOverlay.isHidden = false
        restartHint.removeAllActions()
        restartHint.run(SKAction.repeatForever(SKAction.sequence([
            SKAction.fadeAlpha(to: 0.45, duration: 0.6),
            SKAction.fadeAlpha(to: 1.0, duration: 0.6)
        ])))
    }

    // MARK: - Terrain & Pickups
    private func ensureTerrainAndPickups(aroundX x: CGFloat) {
        let currentChunk = Int(floor(x / chunkWidth))
        let minChunk = currentChunk - 2
        let maxChunk = currentChunk + 3

        for c in minChunk...maxChunk where activeChunks[c] == nil {
            let chunkNode = buildTerrainChunk(index: c)
            terrainLayer.addChild(chunkNode)
            activeChunks[c] = chunkNode
            spawnPickupsForChunk(index: c)
        }

        for (c, node) in activeChunks where c < minChunk - 1 || c > maxChunk + 1 {
            node.removeFromParent()
            activeChunks.removeValue(forKey: c)
        }

        // Remove far-behind pickups
        pickups.removeAll { item in
            if item.collected || item.position.x < x - 900 {
                item.node.removeFromParent()
                return true
            }
            return false
        }
    }

    private func buildTerrainChunk(index: Int) -> SKNode {
        let container = SKNode()
        let startX = CGFloat(index) * chunkWidth
        let step: CGFloat = 16.0
        let count = Int(chunkWidth / step)
        let bottomY: CGFloat = -900.0

        // Deep blue snow mass
        let bodyPath = CGMutablePath()
        let firstY = terrain.height(at: startX)
        bodyPath.move(to: CGPoint(x: startX, y: bottomY))
        bodyPath.addLine(to: CGPoint(x: startX, y: firstY))

        // Crisp white snow cap strip
        let capPath = CGMutablePath()
        capPath.move(to: CGPoint(x: startX, y: firstY))

        let shadowPath = CGMutablePath()
        shadowPath.move(to: CGPoint(x: startX, y: firstY - 12))

        for i in 1...count {
            let px = startX + CGFloat(i) * step
            let py = terrain.height(at: px)
            bodyPath.addLine(to: CGPoint(x: px, y: py))
            capPath.addLine(to: CGPoint(x: px, y: py))
            shadowPath.addLine(to: CGPoint(x: px, y: py - 12))
        }
        bodyPath.addLine(to: CGPoint(x: startX + chunkWidth, y: bottomY))
        bodyPath.closeSubpath()

        let body = SKShapeNode(path: bodyPath)
        body.fillColor = SKColor(hex: theme.groundDeepHex)
        body.strokeColor = .clear
        body.zPosition = 0
        container.addChild(body)

        // Sub-surface ice blue band
        let iceBand = SKShapeNode(path: shadowPath)
        iceBand.strokeColor = SKColor(hex: theme.shadowBandHex)
        iceBand.lineWidth = 14
        iceBand.lineCap = .round
        iceBand.lineJoin = .round
        iceBand.zPosition = 1
        container.addChild(iceBand)

        // Top white snow / ice crust
        let cap = SKShapeNode(path: capPath)
        cap.strokeColor = SKColor(hex: theme.surfaceHex)
        cap.lineWidth = 15
        cap.lineCap = .round
        cap.lineJoin = .round
        cap.zPosition = 2
        container.addChild(cap)

        // Decorative pine trees placed behind the snow ridge (hidden on open frozen lake)
        if index >= 0 && theme.showPines {
            let treeCount = 2 + abs(index * 7) % 3
            for t in 0..<treeCount {
                let frac = CGFloat(t + 1) / CGFloat(treeCount + 1)
                let tx = startX + frac * chunkWidth + CGFloat((index * 19 + t * 31) % 36 - 18)
                let ty = terrain.height(at: tx)
                let tree = makePineNode(scale: CGFloat(0.75 + Double((abs(index + t * 3) % 4)) * 0.14))
                tree.position = CGPoint(x: tx, y: ty - 4)
                tree.zPosition = -5
                container.addChild(tree)
            }
        }

        // Start marker flag at x = 70
        if index == 0 {
            let pole = SKShapeNode(rectOf: CGSize(width: 4, height: 56))
            pole.fillColor = Palette.sledDark
            pole.strokeColor = .clear
            pole.position = CGPoint(x: 70, y: terrain.height(at: 70) + 26)
            pole.zPosition = -2
            container.addChild(pole)

            let flagPath = CGMutablePath()
            flagPath.move(to: CGPoint(x: 72, y: terrain.height(at: 70) + 52))
            flagPath.addLine(to: CGPoint(x: 102, y: terrain.height(at: 70) + 42))
            flagPath.addLine(to: CGPoint(x: 72, y: terrain.height(at: 70) + 32))
            flagPath.closeSubpath()
            let flag = SKShapeNode(path: flagPath)
            flag.fillColor = Palette.sledAccent
            flag.strokeColor = .clear
            flag.zPosition = -2
            container.addChild(flag)
        }

        return container
    }

    private func makePineNode(scale: CGFloat) -> SKNode {
        let g = SKNode()
        let trunk = SKShapeNode(rectOf: CGSize(width: 8, height: 20))
        trunk.fillColor = Palette.sledDark
        trunk.strokeColor = .clear
        trunk.position = CGPoint(x: 0, y: 10)
        g.addChild(trunk)

        for layer in 0..<3 {
            let w = CGFloat(44 - layer * 10)
            let h = CGFloat(32 - layer * 4)
            let y0 = CGFloat(18 + layer * 18)
            let tri = CGMutablePath()
            tri.move(to: CGPoint(x: -w / 2, y: y0))
            tri.addLine(to: CGPoint(x: w / 2, y: y0))
            tri.addLine(to: CGPoint(x: 0, y: y0 + h))
            tri.closeSubpath()
            let foliage = SKShapeNode(path: tri)
            foliage.fillColor = Palette.pineDark
            foliage.strokeColor = .clear
            g.addChild(foliage)

            // Tiny snow tip cap
            let cap = CGMutablePath()
            cap.move(to: CGPoint(x: -w * 0.22, y: y0 + h * 0.56))
            cap.addLine(to: CGPoint(x: w * 0.22, y: y0 + h * 0.56))
            cap.addLine(to: CGPoint(x: 0, y: y0 + h))
            cap.closeSubpath()
            let snow = SKShapeNode(path: cap)
            snow.fillColor = Palette.pineSnow
            snow.strokeColor = .clear
            g.addChild(snow)
        }
        g.setScale(scale)
        return g
    }

    private func spawnPickupsForChunk(index: Int) {
        guard index >= 0 else { return }
        let startX = max(210.0, CGFloat(index) * chunkWidth + 60.0)
        let endX = CGFloat(index + 1) * chunkWidth - 40.0
        guard endX > startX else { return }

        // Coins in playful arcs following hills
        let coinCount = 4
        let spacing = (endX - startX) / CGFloat(coinCount)
        for i in 0..<coinCount {
            let cx = startX + CGFloat(i) * spacing
            let meter = (cx - 70.0) / PhysicsConfig.pixelsPerMeter
            // Place fuel can at regular intervals instead of coin
            if meter >= nextFuelMeter {
                let fy = terrain.height(at: cx) + 28
                addPickup(kind: .fuel, at: CGPoint(x: cx, y: fy))
                nextFuelMeter += PhysicsConfig.fuelIntervalMeters
            } else {
                let cy = terrain.height(at: cx) + 34 + sin(CGFloat(i) * 0.9) * 14
                addPickup(kind: .coin, at: CGPoint(x: cx, y: cy))
            }
        }
    }

    private func addPickup(kind: PickupKind, at pos: CGPoint) {
        let node: SKNode
        if kind == .coin {
            let coin = SKShapeNode(circleOfRadius: 11)
            coin.fillColor = Palette.coinGold
            coin.strokeColor = Palette.coinRim
            coin.lineWidth = 2.5
            let shine = SKShapeNode(circleOfRadius: 4)
            shine.fillColor = SKColor(hex: 0xFFF8D6)
            shine.strokeColor = .clear
            shine.position = CGPoint(x: -3, y: 3)
            coin.addChild(shine)
            node = coin
        } else {
            let can = SKShapeNode(rectOf: CGSize(width: 22, height: 26), cornerRadius: 5)
            can.fillColor = Palette.fuelBody
            can.strokeColor = Palette.sledDark
            can.lineWidth = 2.0
            let cap = SKShapeNode(rectOf: CGSize(width: 8, height: 6), cornerRadius: 2)
            cap.fillColor = Palette.fuelCap
            cap.strokeColor = .clear
            cap.position = CGPoint(x: 4, y: 15)
            can.addChild(cap)
            let label = SKLabelNode(fontNamed: "AvenirNext-Heavy")
            label.text = "F"
            label.fontSize = 13
            label.fontColor = Palette.sledDark
            label.verticalAlignmentMode = .center
            label.position = CGPoint(x: 0, y: -1)
            can.addChild(label)
            node = can
        }
        node.position = pos
        node.zPosition = 12
        pickupLayer.addChild(node)

        pickupIdCounter += 1
        pickups.append(PickupItem(id: pickupIdCounter, kind: kind, position: pos, node: node))
    }

    // MARK: - Loop
    override func update(_ currentTime: TimeInterval) {
        if lastUpdateTime == 0 {
            lastUpdateTime = currentTime
            return
        }
        let rawDt = CGFloat(min(0.05, currentTime - lastUpdateTime))
        lastUpdateTime = currentTime
        totalTime += rawDt

        if !isGameOver && !isBossActive {
            accumulator += rawDt
            while accumulator >= PhysicsConfig.fixedDt {
                physics.step(
                    dt: PhysicsConfig.fixedDt,
                    input: input,
                    onStunt: { [weak self] event in self?.handleStunt(event) },
                    onLand: { [weak self] impact in self?.handleLanding(impact) },
                    onEnd: { [weak self] reason in self?.finishRun(reason: reason) }
                )
                accumulator -= PhysicsConfig.fixedDt
                if isGameOver { break }
            }
            checkPickups()
            emitSnowSpray(dt: rawDt)

            // Every 500 meters launch Boss-Throw icicle mini-game!
            if !isGameOver && Int(physics.maxDistanceMeters) >= nextBossMeter {
                let stage = nextBossMeter / 500
                nextBossMeter += 500
                isBossActive = true
                activeTouches.removeAll()
                input = InputState()
                updateButtonHighlights()
                let boss = BossThrowScene(size: size, stageNumber: stage) { [weak self] reward in
                    guard let self = self else { return }
                    self.runCoins += reward
                    self.isBossActive = false
                    self.lastUpdateTime = 0
                    self.view?.presentScene(self, transition: SKTransition.fade(withDuration: 0.25))
                }
                boss.scaleMode = .resizeFill
                view?.presentScene(boss, transition: SKTransition.fade(withDuration: 0.25))
                return
            }
        }

        sledNode.sync(with: physics, time: totalTime)
        updateCamera(dt: rawDt)
        updateParallax()
        updateSnowfall(dt: rawDt)
        ensureTerrainAndPickups(aroundX: physics.position.x)
        animatePickups()
        updateHUD()
    }

    private func handleStunt(_ event: StuntEvent) {
        runCoins += event.bonus
        WinterAudio.shared.playStunt()
        let text: String
        switch event.kind {
        case .backflip: text = "САЛЬТО НАЗАД! +\(event.bonus)"
        case .frontflip: text = "САЛЬТО ВПЕРЁД! +\(event.bonus)"
        case .cleanLanding: text = "ЧИСТОЕ ПРИЗЕМЛЕНИЕ! +\(event.bonus)"
        }
        spawnPopup(text: text, color: Palette.sledAccent, at: CGPoint(x: physics.position.x, y: physics.position.y + 56))
    }

    private func handleLanding(_ impact: CGFloat) {
        WinterAudio.shared.playLand(intensity: impact)
        let burstCount = Int(4 + impact * 8)
        for _ in 0..<burstCount {
            spawnSnowParticle(
                at: CGPoint(x: physics.position.x + CGFloat.random(in: -28...28), y: physics.position.y - 22),
                vx: CGFloat.random(in: -110...110),
                vy: CGFloat.random(in: 50...160),
                radius: CGFloat.random(in: 2.5...5.5)
            )
        }
    }

    private func checkPickups() {
        for i in pickups.indices where !pickups[i].collected {
            let dx = pickups[i].position.x - physics.position.x
            let dy = pickups[i].position.y - physics.position.y
            if dx * dx + dy * dy < 40 * 40 {
                pickups[i].collected = true
                pickups[i].node.removeFromParent()
                if pickups[i].kind == .coin {
                    runCoins += PhysicsConfig.coinValue
                    WinterAudio.shared.playCoin()
                    spawnPopup(text: "+\(PhysicsConfig.coinValue)", color: Palette.coinGold, at: pickups[i].position)
                } else {
                    physics.fuel = min(physics.stats.maxFuel, physics.fuel + PhysicsConfig.fuelPickupAmount)
                    WinterAudio.shared.playFuel()
                    spawnPopup(text: "+ТОПЛИВО", color: Palette.fuelBody, at: pickups[i].position)
                }
            }
        }
    }

    private func emitSnowSpray(dt: CGFloat) {
        guard physics.isGrounded, abs(physics.velocity.dx) > 55, input.gas || input.brake else { return }
        sprayTimer += dt
        if sprayTimer >= 0.032 {
            sprayTimer = 0.0
            let cosA = cos(physics.angle)
            let sinA = sin(physics.angle)
            let rearX = physics.position.x - 36 * cosA + 18 * sinA
            let rearY = physics.position.y - 36 * sinA - 18 * cosA
            let dir: CGFloat = input.gas ? -1 : 1
            spawnSnowParticle(
                at: CGPoint(x: rearX, y: rearY),
                vx: dir * CGFloat.random(in: 70...180) + physics.velocity.dx * 0.15,
                vy: CGFloat.random(in: 45...140),
                radius: CGFloat.random(in: 2.2...5.0)
            )
        }
    }

    private func spawnSnowParticle(at pos: CGPoint, vx: CGFloat, vy: CGFloat, radius: CGFloat) {
        let dot = SKShapeNode(circleOfRadius: radius)
        dot.fillColor = SKColor(hex: 0xF7FBFF, alpha: 0.9)
        dot.strokeColor = .clear
        dot.position = pos
        dot.zPosition = 18
        fxLayer.addChild(dot)

        let move = SKAction.customAction(withDuration: 0.45) { node, t in
            let frac = t / 0.45
            node.position = CGPoint(x: pos.x + vx * t, y: pos.y + vy * t - 260 * t * t)
            node.alpha = 1.0 - frac
            node.setScale(1.0 + frac * 0.5)
        }
        dot.run(SKAction.sequence([move, SKAction.removeFromParent()]))
    }

    private func spawnPopup(text: String, color: SKColor, at pos: CGPoint) {
        let label = SKLabelNode(fontNamed: "AvenirNext-Heavy")
        label.text = text
        label.fontSize = 18
        label.fontColor = color
        label.position = pos
        label.zPosition = 40
        fxLayer.addChild(label)

        label.run(SKAction.sequence([
            SKAction.group([
                SKAction.moveBy(x: 0, y: 44, duration: 0.72),
                SKAction.sequence([
                    SKAction.wait(forDuration: 0.35),
                    SKAction.fadeOut(withDuration: 0.37)
                ])
            ]),
            SKAction.removeFromParent()
        ]))
    }

    private func updateCamera(dt: CGFloat) {
        let lookAhead = 110.0 + max(-30.0, min(140.0, physics.velocity.dx * 0.25))
        let targetX = physics.position.x + lookAhead
        let targetY = physics.position.y + 42.0
        let lerp = min(1.0, dt * 6.5)
        worldCamera.position = CGPoint(
            x: worldCamera.position.x + (targetX - worldCamera.position.x) * lerp,
            y: worldCamera.position.y + (targetY - worldCamera.position.y) * lerp
        )
        let speedRatio = min(1.0, hypot(physics.velocity.dx, physics.velocity.dy) / 560.0)
        let targetScale = 1.0 + speedRatio * 0.16
        let currentScale = worldCamera.xScale
        let nextScale = currentScale + (targetScale - currentScale) * min(1.0, dt * 3.0)
        worldCamera.setScale(nextScale)
    }

    private func updateParallax() {
        let camX = worldCamera.position.x
        let camY = worldCamera.position.y
        let bandW: CGFloat = 1200.0

        for (i, node) in farMountains.enumerated() {
            let offset = (camX * 0.16).truncatingRemainder(dividingBy: bandW)
            node.position = CGPoint(x: camX - offset + CGFloat(i - 1) * bandW, y: camY - 220)
        }
        for (i, node) in midMountains.enumerated() {
            let offset = (camX * 0.32).truncatingRemainder(dividingBy: bandW)
            node.position = CGPoint(x: camX - offset + CGFloat(i - 1) * bandW, y: camY - 210)
        }
    }

    private func updateSnowfall(dt: CGFloat) {
        let wind = max(25.0, physics.velocity.dx * 0.22)
        for i in snowflakes.indices {
            snowflakes[i].y -= snowflakes[i].speedY * dt
            snowflakes[i].x -= (snowflakes[i].drift + wind) * dt
            snowflakes[i].x += sin(totalTime * 1.4 + snowflakes[i].phase) * 14.0 * dt
            if snowflakes[i].y < -380 { snowflakes[i].y = 380 }
            if snowflakes[i].x < -700 { snowflakes[i].x = 700 }
            if snowflakes[i].x > 700 { snowflakes[i].x = -700 }
            snowflakes[i].node.position = CGPoint(x: snowflakes[i].x, y: snowflakes[i].y)
        }
    }

    private func animatePickups() {
        for item in pickups where !item.collected {
            let bob = sin(totalTime * 3.4 + item.position.x * 0.02) * 4.5
            item.node.position = CGPoint(x: item.position.x, y: item.position.y + bob)
            if item.kind == .coin {
                item.node.xScale = 0.72 + abs(cos(totalTime * 2.8 + item.position.x * 0.01)) * 0.28
            }
        }
    }

    private func updateHUD() {
        let m = Int(physics.maxDistanceMeters)
        distanceLabel.text = "\(m) м"
        bestLabel.text = "Рекорд: \(max(bestMeters, m)) м"
        coinLabel.text = "● \(runCoins)"

        let ratio = max(0.0, min(1.0, physics.fuel / physics.stats.maxFuel))
        let fillW = max(0.001, 136.0 * ratio)
        fuelBarFill.path = CGPath(roundedRect: CGRect(x: 0, y: -8, width: fillW, height: 16), cornerWidth: 8, cornerHeight: 8, transform: nil)
        if ratio < 0.28 {
            let pulse = 0.65 + 0.35 * abs(sin(totalTime * 8.0))
            fuelBarFill.fillColor = Palette.fuelDanger.withAlphaComponent(pulse)
            fuelIcon.fillColor = Palette.fuelDanger
        } else {
            fuelBarFill.fillColor = Palette.fuelBody
            fuelIcon.fillColor = Palette.fuelBody
        }
    }

    private func updateButtonHighlights() {
        brakeButton.fillColor = input.brake ? SKColor(hex: 0x26547C, alpha: 0.9) : Palette.hudPanel
        gasButton.fillColor = input.gas ? SKColor(hex: 0xFFC857, alpha: 0.32) : Palette.hudPanel
        brakeButton.setScale(input.brake ? 0.95 : 1.0)
        gasButton.setScale(input.gas ? 0.95 : 1.0)
    }

    // MARK: - Touch Handling
    override func touchesBegan(_ touches: Set<UITouch>, with event: UIEvent?) {
        if isGameOver {
            if let touch = touches.first {
                let overPt = touch.location(in: gameOverOverlay)
                if overGarageButton.contains(overPt) {
                    openGarage()
                    return
                }
            }
            startNewRun()
            return
        }
        for touch in touches {
            let hudPt = touch.location(in: hudLayer)
            if muteButton.contains(hudPt) {
                WinterAudio.shared.isMuted.toggle()
                updateMuteVisual()
                continue
            }
            if garageButton.contains(hudPt) {
                openGarage()
                return
            }
            // Broad thumb zones: left half = brake, right half = gas
            let role = hudPt.x >= 0 ? "gas" : "brake"
            activeTouches[touch] = role
        }
        syncInputFromTouches()
    }

    override func touchesMoved(_ touches: Set<UITouch>, with event: UIEvent?) {
        guard !isGameOver else { return }
        for touch in touches {
            let hudPt = touch.location(in: hudLayer)
            if activeTouches[touch] != nil {
                activeTouches[touch] = hudPt.x >= 0 ? "gas" : "brake"
            }
        }
        syncInputFromTouches()
    }

    override func touchesEnded(_ touches: Set<UITouch>, with event: UIEvent?) {
        for touch in touches {
            activeTouches.removeValue(forKey: touch)
        }
        syncInputFromTouches()
    }

    override func touchesCancelled(_ touches: Set<UITouch>, with event: UIEvent?) {
        touchesEnded(touches, with: event)
    }

    private func syncInputFromTouches() {
        input.gas = activeTouches.values.contains("gas")
        input.brake = activeTouches.values.contains("brake")
        updateButtonHighlights()
    }
}
