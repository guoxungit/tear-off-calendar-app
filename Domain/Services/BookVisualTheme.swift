import SwiftUI

struct BookVisualTheme {
    let accent: Color
    let secondaryAccent: Color
    let headerGradient: LinearGradient
    let ornament: String
    let quoteAccent: Color
    let ink: Color
    let badgeTone: AppBadge.Tone

    static func make(for book: CalendarBook?) -> BookVisualTheme {
        let themeKey = book.flatMap { DefaultBookSeed.seed(for: $0.slug)?.themeKey } ?? "classic-paper"

        switch themeKey {
        case "summer-garden":
            return BookVisualTheme(
                accent: Color(appHex: "#7E69E7") ?? AppTheme.Colors.primary,
                secondaryAccent: Color(appHex: "#B8AFFA") ?? AppTheme.Colors.surfaceTint,
                headerGradient: LinearGradient(
                    colors: [
                        Color(appHex: "#D9D1FF") ?? AppTheme.Colors.surfaceTint,
                        Color(appHex: "#EEE9FF") ?? AppTheme.Colors.card
                    ],
                    startPoint: .topLeading,
                    endPoint: .bottomTrailing
                ),
                ornament: "cloud.fill",
                quoteAccent: Color(appHex: "#A496F0") ?? AppTheme.Colors.primary.opacity(0.4),
                ink: AppTheme.Colors.ink,
                badgeTone: .brand
            )
        case "comic-notebook":
            return BookVisualTheme(
                accent: Color(appHex: "#1A1A1A") ?? AppTheme.Colors.ink,
                secondaryAccent: Color(appHex: "#D8D8D8") ?? AppTheme.Colors.outline,
                headerGradient: LinearGradient(
                    colors: [
                        Color(appHex: "#F4F4F4") ?? AppTheme.Colors.card,
                        Color(appHex: "#FFFFFF") ?? AppTheme.Colors.paper
                    ],
                    startPoint: .leading,
                    endPoint: .trailing
                ),
                ornament: "scribble.variable",
                quoteAccent: Color(appHex: "#B3B3B3") ?? AppTheme.Colors.outline,
                ink: Color(appHex: "#171717") ?? AppTheme.Colors.ink,
                badgeTone: .muted
            )
        case "seasonal-reward":
            return BookVisualTheme(
                accent: Color(appHex: "#2E74C9") ?? AppTheme.Colors.accentBlue,
                secondaryAccent: Color(appHex: "#C8DDF6") ?? AppTheme.Colors.surfaceTint,
                headerGradient: LinearGradient(
                    colors: [
                        Color(appHex: "#CFE5FF") ?? AppTheme.Colors.surfaceTint,
                        Color(appHex: "#F4F8FF") ?? AppTheme.Colors.card
                    ],
                    startPoint: .topLeading,
                    endPoint: .bottomTrailing
                ),
                ornament: "mountain.2.fill",
                quoteAccent: Color(appHex: "#91B7E4") ?? AppTheme.Colors.primary.opacity(0.4),
                ink: AppTheme.Colors.ink,
                badgeTone: .info
            )
        default:
            return BookVisualTheme(
                accent: AppTheme.Colors.primary,
                secondaryAccent: Color(appHex: "#C2B9FF") ?? AppTheme.Colors.surfaceTint,
                headerGradient: LinearGradient(
                    colors: [
                        Color(appHex: "#CFC6FF") ?? AppTheme.Colors.surfaceTint,
                        Color(appHex: "#EEF0FF") ?? AppTheme.Colors.card
                    ],
                    startPoint: .topLeading,
                    endPoint: .bottomTrailing
                ),
                ornament: "leaf.fill",
                quoteAccent: Color(appHex: "#B39BF6") ?? AppTheme.Colors.primary.opacity(0.35),
                ink: AppTheme.Colors.ink,
                badgeTone: .brand
            )
        }
    }
}
