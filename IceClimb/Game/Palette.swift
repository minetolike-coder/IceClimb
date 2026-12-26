import UIKit
import SpriteKit

/// Minimalist winter color palette: white, sky blue, deep navy, and warm yellow.
enum Palette {
    static let skyTop        = SKColor(hex: 0x0B1E3B) // deep winter navy
    static let skyMid        = SKColor(hex: 0x1D4473) // cold twilight blue
    static let skyBottom     = SKColor(hex: 0x8ECAE6) // crisp ice horizon
    static let sunGlow       = SKColor(hex: 0xFFD166) // warm yellow

    static let mountainFar   = SKColor(hex: 0x264D79)
    static let mountainMid   = SKColor(hex: 0x1A385E)
    static let pineDark      = SKColor(hex: 0x132A46)
    static let pineSnow      = SKColor(hex: 0xEAF6FF)

    static let snowSurface   = SKColor(hex: 0xF7FBFF) // crisp white
    static let snowShadow    = SKColor(hex: 0xCBE7F7) // light ice blue
    static let groundDeep    = SKColor(hex: 0x132D4F) // deep blue under-snow
    static let groundMid     = SKColor(hex: 0x1E426E)

    static let sledBody      = SKColor(hex: 0xF7FBFF)
    static let sledAccent    = SKColor(hex: 0xFFC857) // warm yellow
    static let sledDark      = SKColor(hex: 0x0E223D)
    static let riderSuit     = SKColor(hex: 0x1D4E89)
    static let scarf         = SKColor(hex: 0xFFC857)

    static let coinGold      = SKColor(hex: 0xFFD166)
    static let coinRim       = SKColor(hex: 0xD9911A)
    static let fuelBody      = SKColor(hex: 0xFF9F1C)
    static let fuelCap       = SKColor(hex: 0xFFF3B0)
    static let fuelDanger    = SKColor(hex: 0xE63946)

    static let hudPanel      = SKColor(hex: 0x091A30, alpha: 0.62)
    static let hudBorder     = SKColor(hex: 0x8ECAE6, alpha: 0.35)
    static let textLight     = SKColor(hex: 0xF7FBFF)
    static let textMuted     = SKColor(hex: 0xB8DDF0)
}

extension SKColor {
    convenience init(hex: UInt32, alpha: CGFloat = 1.0) {
        let r = CGFloat((hex >> 16) & 0xFF) / 255.0
        let g = CGFloat((hex >> 8) & 0xFF) / 255.0
        let b = CGFloat(hex & 0xFF) / 255.0
        self.init(red: r, green: g, blue: b, alpha: alpha)
    }
}
