import SwiftUI

struct Theme {
    let name: String
    /// Energy colour: bolt, seconds, lit ticks, time readout.
    let primary: Color
    /// Accent: hour marker, rivets.
    let secondary: Color
    /// Case metal.
    let metal: Color
    /// Dial ring.
    let dial: Color

    static let all: [Theme] = [
        Theme(name: "BAND", primary: Color(hex: 0xFFD21F), secondary: Color(hex: 0xE0383E),
              metal: Color(hex: 0x5E566F), dial: Color(hex: 0x8C88A0)),
        Theme(name: "TEAL", primary: Color(hex: 0x35F0C8), secondary: Color(hex: 0x2E9BFF),
              metal: Color(hex: 0x4E5A63), dial: Color(hex: 0x7F8E96)),
        Theme(name: "EMBER", primary: Color(hex: 0xFF8A2A), secondary: Color(hex: 0xFFD21F),
              metal: Color(hex: 0x5A4A44), dial: Color(hex: 0x8F7E76)),
        Theme(name: "VIOLET", primary: Color(hex: 0xC29BFF), secondary: Color(hex: 0xFF5ACD),
              metal: Color(hex: 0x4A3F63), dial: Color(hex: 0x7C6F9A)),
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
