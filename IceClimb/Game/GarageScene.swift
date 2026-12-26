import SpriteKit

/// Clean minimalist winter Garage & Launch screen.
/// Lets the player upgrade engine/grip/suspension/tank, pick snowmobiles, and choose locations.
final class GarageScene: SKScene {
    private enum Tab { case upgrades, sleds, locations }
    private var activeTab: Tab = .upgrades

    private let contentLayer = SKNode()
    private let coinLabel = SKLabelNode(fontNamed: "AvenirNext-Heavy")
    private let bestLabel = SKLabelNode(fontNamed: "AvenirNext-DemiBold")
    private let playButton = SKShapeNode()
    private var tabButtons: [(Tab, SKShapeNode, SKLabelNode)] = []
    private var actionNodes: [(SKShapeNode, () -> Void)] = []

    override func didMove(to view: SKView) {
        anchorPoint = CGPoint(x: 0.5, y: 0.5)
        backgroundColor = Palette.skyTop

        addChild(contentLayer)
        buildHeader()
        buildTabs()
        buildPlayButton()
        rebuildContent()
    }

    private func buildHeader() {
        let title = SKLabelNode(fontNamed: "AvenirNext-Heavy")
        title.text = "ЛЕДЯНОЙ ПОДЪЁМ"
        title.fontSize = 26
        title.fontColor = Palette.textLight
        title.horizontalAlignmentMode = .left
        title.position = CGPoint(x: -size.width * 0.44, y: size.height * 0.36)
        addChild(title)

        bestLabel.fontSize = 13
        bestLabel.fontColor = Palette.textMuted
        bestLabel.horizontalAlignmentMode = .left
        bestLabel.position = CGPoint(x: -size.width * 0.44, y: size.height * 0.28)
        addChild(bestLabel)

        coinLabel.fontSize = 22
        coinLabel.fontColor = Palette.coinGold
        coinLabel.horizontalAlignmentMode = .right
        coinLabel.position = CGPoint(x: size.width * 0.44, y: size.height * 0.36)
        addChild(coinLabel)

        updateHeaderStats()
    }

    private func updateHeaderStats() {
        let p = GameProgress.shared
        coinLabel.text = "● \(p.coins)"
        bestLabel.text = "Рекорд: \(p.bestMeters) м   •   Сундуки: \(p.chestsOpened)"
    }

    private func buildTabs() {
        let defs: [(Tab, String)] = [
            (.upgrades, "ПРОКАЧКА"),
            (.sleds, "СНЕГОХОДЫ"),
            (.locations, "ЛОКАЦИИ")
        ]
        let btnW: CGFloat = 132
        let spacing: CGFloat = 14
        let totalW = CGFloat(defs.count) * btnW + CGFloat(defs.count - 1) * spacing
        let startX = -totalW / 2.0 + btnW / 2.0
        let y = size.height * 0.19

        for (i, def) in defs.enumerated() {
            let box = SKShapeNode(rectOf: CGSize(width: btnW, height: 34), cornerRadius: 12)
            box.position = CGPoint(x: startX + CGFloat(i) * (btnW + spacing), y: y)
            box.lineWidth = 1.6
            addChild(box)

            let lbl = SKLabelNode(fontNamed: "AvenirNext-Bold")
            lbl.text = def.1
            lbl.fontSize = 12
            lbl.verticalAlignmentMode = .center
            box.addChild(lbl)

            tabButtons.append((def.0, box, lbl))
        }
        refreshTabStyles()
    }

    private func refreshTabStyles() {
        for (tab, box, lbl) in tabButtons {
            let selected = tab == activeTab
            box.fillColor = selected ? Palette.sledAccent : Palette.hudPanel
            box.strokeColor = selected ? Palette.sledAccent : Palette.hudBorder
            lbl.fontColor = selected ? Palette.sledDark : Palette.textLight
        }
    }

    private func buildPlayButton() {
        let rect = CGRect(x: -115, y: -24, width: 230, height: 48)
        playButton.path = CGPath(roundedRect: rect, cornerWidth: 16, cornerHeight: 16, transform: nil)
        playButton.fillColor = Palette.sledAccent
        playButton.strokeColor = Palette.sledDark
        playButton.lineWidth = 2.0
        playButton.position = CGPoint(x: 0, y: -size.height * 0.36)
        addChild(playButton)

        let lbl = SKLabelNode(fontNamed: "AvenirNext-Heavy")
        lbl.text = "ПОЕХАЛИ"
        lbl.fontSize = 19
        lbl.fontColor = Palette.sledDark
        lbl.verticalAlignmentMode = .center
        playButton.addChild(lbl)
    }

    private func rebuildContent() {
        contentLayer.removeAllChildren()
        actionNodes.removeAll()
        updateHeaderStats()

        switch activeTab {
        case .upgrades:
            buildUpgradesGrid()
        case .sleds:
            buildSledsRow()
        case .locations:
            buildLocationsGrid()
        }
    }

    private func buildUpgradesGrid() {
        let items = UpgradeType.allCases
        let cardW = min(210, size.width * 0.42)
        let cardH: CGFloat = 72
        let gapX: CGFloat = 18
        let gapY: CGFloat = 14
        let p = GameProgress.shared

        for (i, upg) in items.enumerated() {
            let col = i % 2
            let row = i / 2
            let x = (col == 0 ? -1 : 1) * (cardW / 2 + gapX / 2)
            let y = (row == 0 ? 1 : -1) * (cardH / 2 + gapY / 2) - 8

            let lvl = p.upgradeLevel(upg)
            let isMax = lvl >= GameProgress.maxUpgradeLevel
            let cost = upg.cost(forCurrentLevel: lvl)
            let canBuy = !isMax && p.coins >= cost

            let card = SKShapeNode(rectOf: CGSize(width: cardW, height: cardH), cornerRadius: 16)
            card.fillColor = SKColor(hex: 0x102847)
            card.strokeColor = canBuy ? Palette.sledAccent : Palette.hudBorder
            card.lineWidth = canBuy ? 2.0 : 1.4
            card.position = CGPoint(x: x, y: y)
            contentLayer.addChild(card)

            let name = SKLabelNode(fontNamed: "AvenirNext-Heavy")
            name.text = upg.title
            name.fontSize = 15
            name.fontColor = Palette.textLight
            name.horizontalAlignmentMode = .left
            name.position = CGPoint(x: -cardW / 2 + 14, y: 12)
            card.addChild(name)

            let sub = SKLabelNode(fontNamed: "AvenirNext-Medium")
            sub.text = upg.shortLabel
            sub.fontSize = 11
            sub.fontColor = Palette.textMuted
            sub.horizontalAlignmentMode = .left
            sub.position = CGPoint(x: -cardW / 2 + 14, y: -4)
            card.addChild(sub)

            // Level dots
            for d in 0..<GameProgress.maxUpgradeLevel {
                let dot = SKShapeNode(rectOf: CGSize(width: 14, height: 5), cornerRadius: 2.5)
                dot.fillColor = d < lvl ? Palette.sledAccent : SKColor(hex: 0x264D79)
                dot.strokeColor = .clear
                dot.position = CGPoint(x: -cardW / 2 + 21 + CGFloat(d) * 18, y: -22)
                card.addChild(dot)
            }

            let priceLbl = SKLabelNode(fontNamed: "AvenirNext-Heavy")
            priceLbl.text = isMax ? "МАКС" : "● \(cost)"
            priceLbl.fontSize = 13
            priceLbl.fontColor = isMax ? Palette.textMuted : (canBuy ? Palette.coinGold : SKColor(hex: 0x6B8EB0))
            priceLbl.horizontalAlignmentMode = .right
            priceLbl.position = CGPoint(x: cardW / 2 - 14, y: 10)
            card.addChild(priceLbl)

            actionNodes.append((card, { [weak self] in
                if GameProgress.shared.buyUpgrade(upg) {
                    WinterAudio.shared.playStunt()
                    self?.rebuildContent()
                }
            }))
        }
    }

    private func buildSledsRow() {
        let models = SnowmobileModel.catalog
        let cardW = min(176, size.width * 0.28)
        let cardH: CGFloat = 132
        let gap: CGFloat = 16
        let totalW = CGFloat(models.count) * cardW + CGFloat(models.count - 1) * gap
        let startX = -totalW / 2 + cardW / 2
        let p = GameProgress.shared

        for (i, m) in models.enumerated() {
            let unlocked = p.isSledUnlocked(m.id)
            let selected = p.selectedSledId == m.id

            let card = SKShapeNode(rectOf: CGSize(width: cardW, height: cardH), cornerRadius: 16)
            card.fillColor = SKColor(hex: 0x102847)
            card.strokeColor = selected ? Palette.sledAccent : Palette.hudBorder
            card.lineWidth = selected ? 2.5 : 1.4
            card.position = CGPoint(x: startX + CGFloat(i) * (cardW + gap), y: -12)
            contentLayer.addChild(card)

            // Mini color swatch preview
            let swatch = SKShapeNode(rectOf: CGSize(width: 56, height: 22), cornerRadius: 6)
            swatch.fillColor = SKColor(hex: m.bodyHex)
            swatch.strokeColor = SKColor(hex: m.accentHex)
            swatch.lineWidth = 3
            swatch.position = CGPoint(x: 0, y: 28)
            card.addChild(swatch)

            let name = SKLabelNode(fontNamed: "AvenirNext-Heavy")
            name.text = m.name
            name.fontSize = 14
            name.fontColor = Palette.textLight
            name.position = CGPoint(x: 0, y: -4)
            card.addChild(name)

            let status = SKLabelNode(fontNamed: "AvenirNext-Bold")
            if selected {
                status.text = "ВЫБРАН"
                status.fontColor = Palette.sledAccent
            } else if unlocked {
                status.text = "ВЫБРАТЬ"
                status.fontColor = Palette.textMuted
            } else {
                status.text = "● \(m.price)"
                status.fontColor = p.coins >= m.price ? Palette.coinGold : SKColor(hex: 0x6B8EB0)
            }
            status.fontSize = 13
            status.position = CGPoint(x: 0, y: -36)
            card.addChild(status)

            actionNodes.append((card, { [weak self] in
                if GameProgress.shared.buyOrSelectSled(m) {
                    WinterAudio.shared.playCoin()
                    self?.rebuildContent()
                }
            }))
        }
    }

    private func buildLocationsGrid() {
        let locs = LocationTheme.all
        let cardW = min(210, size.width * 0.42)
        let cardH: CGFloat = 72
        let gapX: CGFloat = 18
        let gapY: CGFloat = 14
        let p = GameProgress.shared

        for (i, loc) in locs.enumerated() {
            let col = i % 2
            let row = i / 2
            let x = (col == 0 ? -1 : 1) * (cardW / 2 + gapX / 2)
            let y = (row == 0 ? 1 : -1) * (cardH / 2 + gapY / 2) - 8

            let unlocked = p.isLocationUnlocked(loc.id)
            let selected = p.selectedLocationId == loc.id

            let card = SKShapeNode(rectOf: CGSize(width: cardW, height: cardH), cornerRadius: 16)
            card.fillColor = SKColor(hex: loc.groundDeepHex)
            card.strokeColor = selected ? Palette.sledAccent : Palette.hudBorder
            card.lineWidth = selected ? 2.5 : 1.4
            card.position = CGPoint(x: x, y: y)
            contentLayer.addChild(card)

            let name = SKLabelNode(fontNamed: "AvenirNext-Heavy")
            name.text = loc.name
            name.fontSize = 14
            name.fontColor = Palette.textLight
            name.horizontalAlignmentMode = .left
            name.position = CGPoint(x: -cardW / 2 + 14, y: 12)
            card.addChild(name)

            let desc = SKLabelNode(fontNamed: "AvenirNext-Medium")
            desc.text = loc.description
            desc.fontSize = 10.5
            desc.fontColor = Palette.textMuted
            desc.horizontalAlignmentMode = .left
            desc.position = CGPoint(x: -cardW / 2 + 14, y: -10)
            card.addChild(desc)

            let status = SKLabelNode(fontNamed: "AvenirNext-Bold")
            if selected {
                status.text = "✓"
                status.fontColor = Palette.sledAccent
            } else if unlocked {
                status.text = "ОТКР."
                status.fontColor = Palette.textMuted
            } else {
                status.text = "● \(loc.unlockPrice)"
                status.fontColor = p.coins >= loc.unlockPrice ? Palette.coinGold : SKColor(hex: 0x6B8EB0)
            }
            status.fontSize = 12.5
            status.horizontalAlignmentMode = .right
            status.position = CGPoint(x: cardW / 2 - 14, y: 12)
            card.addChild(status)

            actionNodes.append((card, { [weak self] in
                if GameProgress.shared.buyOrSelectLocation(loc) {
                    WinterAudio.shared.playCoin()
                    self?.rebuildContent()
                }
            }))
        }
    }

    override func touchesBegan(_ touches: Set<UITouch>, with event: UIEvent?) {
        guard let touch = touches.first else { return }
        let pt = touch.location(in: self)

        if playButton.contains(pt) {
            WinterAudio.shared.playCoin()
            let race = GameScene(size: size)
            race.scaleMode = .resizeFill
            view?.presentScene(race, transition: SKTransition.fade(withDuration: 0.25))
            return
        }

        for (tab, box, _) in tabButtons where box.contains(pt) {
            activeTab = tab
            refreshTabStyles()
            rebuildContent()
            return
        }

        let contentPt = touch.location(in: contentLayer)
        for (node, handler) in actionNodes where node.contains(contentPt) {
            handler()
            return
        }
    }
}
