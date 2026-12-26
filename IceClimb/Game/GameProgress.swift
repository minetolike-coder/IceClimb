import Foundation
import CoreGraphics

enum UpgradeType: String, CaseIterable {
    case engine
    case grip
    case suspension
    case tank

    var title: String {
        switch self {
        case .engine: return "Двигатель"
        case .grip: return "Сцепление"
        case .suspension: return "Подвеска"
        case .tank: return "Бак"
        }
    }

    var shortLabel: String {
        switch self {
        case .engine: return "Тяга и разгон"
        case .grip: return "Держит склон"
        case .suspension: return "Мягкий ход"
        case .tank: return "Больше топлива"
        }
    }

    /// Designed so the FIRST upgrade is affordable after just 1–2 short runs (~40–60 coins).
    func cost(forCurrentLevel level: Int) -> Int {
        switch level {
        case 0: return 40
        case 1: return 85
        case 2: return 150
        case 3: return 240
        case 4: return 360
        default: return 0
        }
    }
}

struct SnowmobileModel: Identifiable {
    let id: String
    let name: String
    let price: Int
    let bodyHex: UInt32
    let accentHex: UInt32
    let suitHex: UInt32
    let engineMult: CGFloat
    let gripMult: CGFloat
    let suspensionMult: CGFloat
    let fuelMult: CGFloat
    let pitchMult: CGFloat

    static let catalog: [SnowmobileModel] = [
        SnowmobileModel(
            id: "frost_cub",
            name: "Искра",
            price: 0,
            bodyHex: 0xF7FBFF,
            accentHex: 0xFFC857,
            suitHex: 0x1D4E89,
            engineMult: 1.0,
            gripMult: 1.0,
            suspensionMult: 1.0,
            fuelMult: 1.0,
            pitchMult: 1.0
        ),
        SnowmobileModel(
            id: "glacier_fox",
            name: "Полярный лис",
            price: 260,
            bodyHex: 0xD8F3FF,
            accentHex: 0xFF9F1C,
            suitHex: 0x0B3C5D,
            engineMult: 1.12,
            gripMult: 1.10,
            suspensionMult: 1.14,
            fuelMult: 1.08,
            pitchMult: 1.12
        ),
        SnowmobileModel(
            id: "aurora_bolt",
            name: "Северный вектор",
            price: 620,
            bodyHex: 0x1A385E,
            accentHex: 0xFFD166,
            suitHex: 0x4ECDC4,
            engineMult: 1.24,
            gripMult: 1.18,
            suspensionMult: 1.22,
            fuelMult: 1.20,
            pitchMult: 1.22
        )
    ]
}

/// Persisted offline player progress using UserDefaults.
final class GameProgress {
    static let shared = GameProgress()
    static let maxUpgradeLevel = 5

    private let defaults = UserDefaults.standard

    var coins: Int {
        get { defaults.integer(forKey: "ic_coins") }
        set { defaults.set(max(0, newValue), forKey: "ic_coins") }
    }

    var bestMeters: Int {
        get { defaults.integer(forKey: "ic_best_meters") }
        set { defaults.set(max(0, newValue), forKey: "ic_best_meters") }
    }

    var chestsOpened: Int {
        get { defaults.integer(forKey: "ic_chests") }
        set { defaults.set(max(0, newValue), forKey: "ic_chests") }
    }

    var selectedSledId: String {
        get { defaults.string(forKey: "ic_selected_sled") ?? SnowmobileModel.catalog[0].id }
        set { defaults.set(newValue, forKey: "ic_selected_sled") }
    }

    var selectedLocationId: String {
        get { defaults.string(forKey: "ic_selected_location") ?? LocationTheme.all[0].id }
        set { defaults.set(newValue, forKey: "ic_selected_location") }
    }

    var selectedSled: SnowmobileModel {
        SnowmobileModel.catalog.first(where: { $0.id == selectedSledId }) ?? SnowmobileModel.catalog[0]
    }

    var selectedLocation: LocationTheme {
        LocationTheme.all.first(where: { $0.id == selectedLocationId }) ?? LocationTheme.all[0]
    }

    func upgradeLevel(_ type: UpgradeType) -> Int {
        defaults.integer(forKey: "ic_upg_\(type.rawValue)")
    }

    @discardableResult
    func buyUpgrade(_ type: UpgradeType) -> Bool {
        let lvl = upgradeLevel(type)
        guard lvl < Self.maxUpgradeLevel else { return false }
        let cost = type.cost(forCurrentLevel: lvl)
        guard coins >= cost else { return false }
        coins -= cost
        defaults.set(lvl + 1, forKey: "ic_upg_\(type.rawValue)")
        return true
    }

    func isSledUnlocked(_ id: String) -> Bool {
        if id == SnowmobileModel.catalog[0].id { return true }
        let list = defaults.stringArray(forKey: "ic_unlocked_sleds") ?? []
        return list.contains(id)
    }

    @discardableResult
    func buyOrSelectSled(_ model: SnowmobileModel) -> Bool {
        if isSledUnlocked(model.id) {
            selectedSledId = model.id
            return true
        }
        guard coins >= model.price else { return false }
        coins -= model.price
        var list = defaults.stringArray(forKey: "ic_unlocked_sleds") ?? []
        list.append(model.id)
        defaults.set(list, forKey: "ic_unlocked_sleds")
        selectedSledId = model.id
        return true
    }

    func isLocationUnlocked(_ id: String) -> Bool {
        if id == LocationTheme.all[0].id { return true }
        let list = defaults.stringArray(forKey: "ic_unlocked_locations") ?? []
        return list.contains(id)
    }

    @discardableResult
    func buyOrSelectLocation(_ loc: LocationTheme) -> Bool {
        if isLocationUnlocked(loc.id) {
            selectedLocationId = loc.id
            return true
        }
        guard coins >= loc.unlockPrice else { return false }
        coins -= loc.unlockPrice
        var list = defaults.stringArray(forKey: "ic_unlocked_locations") ?? []
        list.append(loc.id)
        defaults.set(list, forKey: "ic_unlocked_locations")
        selectedLocationId = loc.id
        return true
    }

    /// Computes live tuned physics stats from current upgrades and selected snowmobile.
    func effectiveStats() -> EffectiveStats {
        let s = selectedSled
        let eng = CGFloat(upgradeLevel(.engine))
        let grp = CGFloat(upgradeLevel(.grip))
        let sus = CGFloat(upgradeLevel(.suspension))
        let tnk = CGFloat(upgradeLevel(.tank))
        let loc = selectedLocation

        return EffectiveStats(
            engineAccel: PhysicsConfig.engineAccel * s.engineMult * (1.0 + eng * 0.12),
            maxForwardSpeed: PhysicsConfig.maxForwardSpeed * s.engineMult * (1.0 + eng * 0.08),
            grip: PhysicsConfig.snowGrip * s.gripMult * (1.0 + grp * 0.09) * loc.gripFactor,
            springStiffness: PhysicsConfig.springStiffness * s.suspensionMult * (1.0 + sus * 0.08),
            springDamping: PhysicsConfig.springDamping * (1.0 + sus * 0.11),
            maxFuel: PhysicsConfig.maxFuel * s.fuelMult * (1.0 + tnk * 0.16),
            airPitchTorque: PhysicsConfig.airPitchTorque * s.pitchMult * (1.0 + sus * 0.05),
            rollingDrag: PhysicsConfig.rollingDrag * loc.dragFactor
        )
    }
}

struct EffectiveStats {
    let engineAccel: CGFloat
    let maxForwardSpeed: CGFloat
    let grip: CGFloat
    let springStiffness: CGFloat
    let springDamping: CGFloat
    let maxFuel: CGFloat
    let airPitchTorque: CGFloat
    let rollingDrag: CGFloat
}
