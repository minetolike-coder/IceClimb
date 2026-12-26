import SpriteKit

/// Four minimalist winter locations with distinct palettes, physics feel, and atmosphere.
struct LocationTheme {
    let id: String
    let name: String
    let description: String
    let unlockPrice: Int

    let skyColors: [UInt32]
    let sunHex: UInt32
    let mountainFarHex: UInt32
    let mountainMidHex: UInt32
    let surfaceHex: UInt32
    let shadowBandHex: UInt32
    let groundDeepHex: UInt32
    let pineDarkHex: UInt32
    let showPines: Bool
    let showAurora: Bool
    let showStars: Bool
    let terrainSeed: CGFloat
    let hillAmpMult: CGFloat
    let gripFactor: CGFloat
    let dragFactor: CGFloat

    static let all: [LocationTheme] = [
        LocationTheme(
            id: "forest",
            name: "Зимний лес",
            description: "Мягкий снег и ровные холмы",
            unlockPrice: 0,
            skyColors: [0x0B1E3B, 0x1D4473, 0x5692BE, 0xB8E2F4],
            sunHex: 0xFFF3C4,
            mountainFarHex: 0x264D79,
            mountainMidHex: 0x1A385E,
            surfaceHex: 0xF7FBFF,
            shadowBandHex: 0xCBE7F7,
            groundDeepHex: 0x132D4F,
            pineDarkHex: 0x132A46,
            showPines: true,
            showAurora: false,
            showStars: false,
            terrainSeed: 17.3,
            hillAmpMult: 1.0,
            gripFactor: 1.0,
            dragFactor: 1.0
        ),
        LocationTheme(
            id: "lake",
            name: "Замёрзшее озеро",
            description: "Скользкий лёд и длинный накат",
            unlockPrice: 180,
            skyColors: [0x123254, 0x2B6799, 0x7DC4E4, 0xD8F3FF],
            sunHex: 0xFFFFFF,
            mountainFarHex: 0x457B9D,
            mountainMidHex: 0x2A547A,
            surfaceHex: 0xD7F3FF,
            shadowBandHex: 0x8ECAE6,
            groundDeepHex: 0x1D4E78,
            pineDarkHex: 0x214A6B,
            showPines: false,
            showAurora: false,
            showStars: false,
            terrainSeed: 41.8,
            hillAmpMult: 0.62,
            gripFactor: 0.64,
            dragFactor: 0.35
        ),
        LocationTheme(
            id: "mountains",
            name: "Снежные горы",
            description: "Крутые подъёмы и высокие прыжки",
            unlockPrice: 360,
            skyColors: [0x0A1A36, 0x193860, 0x40719F, 0xA8D5E8],
            sunHex: 0xFFE8A3,
            mountainFarHex: 0x1E3A5F,
            mountainMidHex: 0x142A48,
            surfaceHex: 0xF7FBFF,
            shadowBandHex: 0xB8DDF0,
            groundDeepHex: 0x0E223D,
            pineDarkHex: 0x0E223D,
            showPines: true,
            showAurora: false,
            showStars: true,
            terrainSeed: 73.2,
            hillAmpMult: 1.38,
            gripFactor: 1.04,
            dragFactor: 1.05
        ),
        LocationTheme(
            id: "aurora",
            name: "Северное сияние",
            description: "Ночь, звёзды и сияние над склоном",
            unlockPrice: 540,
            skyColors: [0x040B1A, 0x0A1E3D, 0x133B5C, 0x1E5F74],
            sunHex: 0xF7FBFF,
            mountainFarHex: 0x102A43,
            mountainMidHex: 0x0B1F36,
            surfaceHex: 0xE6F4FA,
            shadowBandHex: 0x6FB3CC,
            groundDeepHex: 0x08172B,
            pineDarkHex: 0x091A30,
            showPines: true,
            showAurora: true,
            showStars: true,
            terrainSeed: 99.5,
            hillAmpMult: 1.18,
            gripFactor: 0.94,
            dragFactor: 0.92
        )
    ]
}
