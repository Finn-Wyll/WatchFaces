import SwiftUI

struct Theme {
    let name: String
    let primary: Color
    let secondary: Color
    let deep: Color
    /// Metal colour of the toothed bezel.
    var metal: Color = Color(hex: 0x4A4458)

    static let all: [Theme] = [
        Theme(name: "BAND", primary: Color(hex: 0xFFD21F), secondary: Color(hex: 0xE0383E), deep: Color(hex: 0x241A33), metal: Color(hex: 0x5B4F70)),
        Theme(name: "TEAL", primary: Color(hex: 0x35F0C8), secondary: Color(hex: 0x2E9BFF), deep: Color(hex: 0x05302A)),
        Theme(name: "AMBER", primary: Color(hex: 0xFFB23E), secondary: Color(hex: 0xFF5A36), deep: Color(hex: 0x2E1A05)),
        Theme(name: "VIOLET", primary: Color(hex: 0xB98CFF), secondary: Color(hex: 0xFF5ACD), deep: Color(hex: 0x1D0E35)),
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
