import SwiftUI

/// An energy colour set. Light-emitting parts use `core`/`hot`;
/// the smoked-glass ring is tinted by `glass` and `trim`.
struct Theme {
    let name: String
    /// Main emissive colour (core, hands, date readout).
    let core: Color
    /// White-hot centre of emissive parts.
    let hot: Color
    /// Warm beam colour used during activation.
    let warm: Color
    /// Smoked-glass tint of the ring.
    let glass: Color
    /// Hairline and glint tint.
    let trim: Color

    static let all: [Theme] = [
        Theme(name: "SOLAR", core: Color(hex: 0xFFC21A), hot: Color(hex: 0xFFF3C4), warm: Color(hex: 0xFF8A2A),
              glass: Color(hex: 0x0E0C14), trim: Color(hex: 0xCFC9FF)),
        Theme(name: "PLASMA", core: Color(hex: 0x5CE1FF), hot: Color(hex: 0xE6FBFF), warm: Color(hex: 0xB48CFF),
              glass: Color(hex: 0x0A0E14), trim: Color(hex: 0xBFE9FF)),
        Theme(name: "EMBER", core: Color(hex: 0xFF5A3C), hot: Color(hex: 0xFFE0D6), warm: Color(hex: 0xFFB02A),
              glass: Color(hex: 0x120B0B), trim: Color(hex: 0xFFD0C4)),
    ]
}

extension Color {
    init(hex: UInt32) {
        self.init(
            red: Double((hex >> 16) & 0xFF) / 255,
            green: Double((hex >> 8) & 0xFF) / 255,
            blue: Double(hex & 0xFF) / 255
        )
    }
}
