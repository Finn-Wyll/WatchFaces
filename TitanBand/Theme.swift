import SwiftUI

struct Theme {
    let name: String
    /// Hand / emblem colour and its shaded facet.
    let primary: Color
    let primaryShade: Color
    /// Warm activation beam colour.
    let secondary: Color
    /// Dial centre tint (fades to black at the edge).
    let dial: Color
    /// Tint of the small dots between the edge glyphs.
    let dots: Color

    static let all: [Theme] = [
        Theme(name: "BAND",
              primary: Color(hex: 0xFFD21F), primaryShade: Color(hex: 0xC99A00), secondary: Color(hex: 0xFF8A1F),
              dial: Color(hex: 0x15111F),
              dots: Color(hex: 0xCFCDF7)),
        Theme(name: "EMBER",
              primary: Color(hex: 0xFF7A2E), primaryShade: Color(hex: 0xB8460F), secondary: Color(hex: 0xFFD27A),
              dial: Color(hex: 0x1A0F0B),
              dots: Color(hex: 0xE3C3A6)),
        Theme(name: "NIGHT",
              primary: Color(hex: 0x49E6FF), primaryShade: Color(hex: 0x1E95B3), secondary: Color(hex: 0xFFFFFF),
              dial: Color(hex: 0x0B1218),
              dots: Color(hex: 0xB4C0CC)),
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
