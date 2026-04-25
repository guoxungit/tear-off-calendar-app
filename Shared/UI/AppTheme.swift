import SwiftUI

enum AppTheme {
    enum Colors {
        static let background = Color(appHex: "#F4F5FA") ?? Color(red: 0.957, green: 0.961, blue: 0.980)
        static let surface = Color(appHex: "#FFFFFF") ?? .white
        static let surfaceSoft = Color(appHex: "#F8F9FC") ?? Color(red: 0.973, green: 0.976, blue: 0.988)
        static let surfaceMuted = Color(appHex: "#EEF1F7") ?? Color(red: 0.933, green: 0.945, blue: 0.969)
        static let primary = Color(appHex: "#1E44DB") ?? Color(red: 0.118, green: 0.267, blue: 0.859)
        static let primaryPressed = Color(appHex: "#1538C2") ?? Color(red: 0.082, green: 0.220, blue: 0.761)
        static let primarySoft = Color(red: 30 / 255, green: 68 / 255, blue: 219 / 255, opacity: 0.08)
        static let primaryLight = Color(appHex: "#B5C8EC") ?? Color(red: 0.710, green: 0.784, blue: 0.925)
        static let textPrimary = Color(appHex: "#030304") ?? Color(red: 0.012, green: 0.012, blue: 0.016)
        static let textSecondary = Color(appHex: "#474C54") ?? Color(red: 0.278, green: 0.298, blue: 0.329)
        static let textTertiary = Color(appHex: "#A4ADBA") ?? Color(red: 0.643, green: 0.678, blue: 0.729)
        static let divider = Color(red: 164 / 255, green: 173 / 255, blue: 186 / 255, opacity: 0.16)
        static let borderSoft = Color(red: 164 / 255, green: 173 / 255, blue: 186 / 255, opacity: 0.10)
        static let danger = Color(appHex: "#FF3B30") ?? Color(red: 1.0, green: 0.231, blue: 0.188)
        static let success = Color(appHex: "#2E8A5C") ?? Color(red: 0.180, green: 0.541, blue: 0.361)
        static let warning = Color(appHex: "#F28C28") ?? Color(red: 0.949, green: 0.549, blue: 0.157)
        static let shadow = textPrimary.opacity(0.12)

        static let card = surface
        static let paper = surface
        static let paperShadow = surfaceMuted
        static let surfaceTint = surfaceSoft
        static let ink = textPrimary
        static let secondaryText = textSecondary
        static let tertiaryText = textTertiary
        static let outline = borderSoft
        static let error = danger
        static let primaryDeep = textPrimary
        static let accentBlue = primary
        static let accentGreen = Color(appHex: "#E8F3ED") ?? Color(red: 0.910, green: 0.953, blue: 0.929)
        static let accentGreenDeep = Color(appHex: "#6E9B82") ?? Color(red: 0.431, green: 0.608, blue: 0.510)
    }

    enum Metrics {
        static let pagePadding: CGFloat = 24
        static let pageTop: CGFloat = 56
        static let pageBottom: CGFloat = 112
        static let sectionGap: CGFloat = 24
        static let cardGap: CGFloat = 16
        static let itemGap: CGFloat = 12

        static let paperRadius: CGFloat = 32
        static let mainCardRadius: CGFloat = 28
        static let cardRadius: CGFloat = 24
        static let innerCardRadius: CGFloat = 22
        static let smallCardRadius: CGFloat = 20
        static let buttonRadius: CGFloat = 18
        static let dateRadius: CGFloat = 16
        static let iconRadius: CGFloat = 14
        static let tabBarRadius: CGFloat = 34
        static let pillRadius: CGFloat = 999
        static let compactRadius: CGFloat = 18
    }

    enum Typography {
        static func display(_ size: CGFloat, weight: Font.Weight = .semibold) -> Font {
            .system(size: size, weight: weight)
        }

        static func ui(_ size: CGFloat, weight: Font.Weight = .regular) -> Font {
            .system(size: size, weight: weight)
        }

        static let pageTitle = Font.system(size: 28, weight: .semibold)
        static let pageSubtitle = Font.system(size: 14, weight: .regular)
        static let sectionTitle = Font.system(size: 13, weight: .medium)
        static let cardTitle = Font.system(size: 17, weight: .semibold)
        static let body = Font.system(size: 15, weight: .regular)
        static let bodyMedium = Font.system(size: 15, weight: .medium)
        static let caption = Font.system(size: 13, weight: .regular)
        static let label = Font.system(size: 12, weight: .medium)
        static let tabLabel = Font.system(size: 11, weight: .medium)
        static let weekday = Font.system(size: 24, weight: .semibold)
        static let statNumber = Font.system(size: 22, weight: .bold)
        static let largeDate = Font.system(size: 104, weight: .bold)
    }
}
