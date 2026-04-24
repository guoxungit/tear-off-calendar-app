import SwiftUI

extension Color {
    init?(appHex: String) {
        let sanitized = appHex.trimmingCharacters(in: CharacterSet.alphanumerics.inverted)

        guard sanitized.count == 6, let value = UInt64(sanitized, radix: 16) else {
            return nil
        }

        let red = Double((value & 0xFF0000) >> 16) / 255
        let green = Double((value & 0x00FF00) >> 8) / 255
        let blue = Double(value & 0x0000FF) / 255

        self.init(red: red, green: green, blue: blue)
    }
}
