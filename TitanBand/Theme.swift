import SwiftUI

/// A material set: lacquered hand paint plus an anodised ring finish.
struct Theme {
    let name: String
    /// Hand lacquer: lit facet, shaded facet, edge highlight.
    let primary: Color
    let primaryShade: Color
    let primaryEdge: Color
    /// Anodised chapter ring: base, sheen and shadow tones.
    let ring: Color
    let ringLight: Color
    let ringShade: Color

    static let all: [Theme] = [
        Theme(name: "SLATE",
              primary: Color(hex: 0xFFC81A), primaryShade: Color(hex: 0xC99400), primaryEdge: Color(hex: 0xFFE98F),
              ring: Color(hex: 0x3E3852), ringLight: Color(hex: 0x7C75A3), ringShade: Color(hex: 0x1C1827)),
        Theme(name: "LAVENDER",
              primary: Color(hex: 0xFFC81A), primaryShade: Color(hex: 0xC99400), primaryEdge: Color(hex: 0xFFE98F),
              ring: Color(hex: 0x7F7BBE), ringLight: Color(hex: 0xC9C6F0), ringShade: Color(hex: 0x3F3B66)),
        Theme(name: "GRAPHITE",
              primary: Color(hex: 0xFF7A1F), primaryShade: Color(hex: 0xC2520A), primaryEdge: Color(hex: 0xFFC08A),
              ring: Color(hex: 0x3A3B40), ringLight: Color(hex: 0x80828A), ringShade: Color(hex: 0x18191C)),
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
