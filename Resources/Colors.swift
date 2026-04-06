import SwiftUI

extension Color {
    static let appBackground  = Color(hex: "#0D0D1A")
    static let accent         = Color(hex: "#FFB800")
    static let moneyGreen     = Color(hex: "#1D9E75")
    static let surface        = Color(hex: "#13132A")
    static let surfaceElevated = Color(hex: "#1C1C36")
}

extension Color {
    init(hex: String) {
        let hex = hex.trimmingCharacters(in: CharacterSet.alphanumerics.inverted)
        var int: UInt64 = 0
        Scanner(string: hex).scanHexInt64(&int)
        let r = Double((int >> 16) & 0xFF) / 255
        let g = Double((int >>  8) & 0xFF) / 255
        let b = Double( int        & 0xFF) / 255
        self.init(red: r, green: g, blue: b)
    }
}
