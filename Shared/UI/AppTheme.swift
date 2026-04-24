import SwiftUI

enum AppTheme {
    enum Colors {
        static let surface = Color(red: 0.955, green: 0.945, blue: 0.915)
        static let surfaceTint = Color(red: 0.895, green: 0.885, blue: 0.855)
        static let card = Color(red: 0.985, green: 0.975, blue: 0.945)
        static let paper = Color(red: 0.975, green: 0.962, blue: 0.925)
        static let paperShadow = Color(red: 0.72, green: 0.72, blue: 0.68)
        static let primary = Color(red: 0.16, green: 0.36, blue: 0.92)
        static let primaryDeep = Color(red: 0.07, green: 0.10, blue: 0.16)
        static let accentGreen = Color(red: 0.33, green: 0.52, blue: 0.43)
        static let accentBlue = Color(red: 0.18, green: 0.45, blue: 0.82)
        static let success = Color(red: 0.22, green: 0.54, blue: 0.40)
        static let warning = Color(red: 0.82, green: 0.56, blue: 0.22)
        static let ink = Color(red: 0.10, green: 0.11, blue: 0.14)
        static let error = Color(red: 0.74, green: 0.24, blue: 0.24)
        static let secondaryText = Color(red: 0.33, green: 0.36, blue: 0.42)
        static let tertiaryText = Color(red: 0.55, green: 0.58, blue: 0.64)
        static let outline = Color(red: 0.82, green: 0.85, blue: 0.89)
        static let divider = Color(red: 0.86, green: 0.88, blue: 0.91)
        static let shadow = Color(red: 0.07, green: 0.10, blue: 0.16).opacity(0.10)
    }

    enum Metrics {
        static let cardRadius: CGFloat = 26
        static let compactRadius: CGFloat = 16
    }

    enum Typography {
        static func display(_ size: CGFloat, weight: Font.Weight = .semibold) -> Font {
            .system(size: size, weight: weight, design: .serif)
        }

        static func ui(_ size: CGFloat, weight: Font.Weight = .regular) -> Font {
            .system(size: size, weight: weight, design: .rounded)
        }
    }
}
