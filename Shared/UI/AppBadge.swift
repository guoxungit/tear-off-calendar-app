import SwiftUI

struct AppBadge: View {
    enum Tone {
        case brand
        case muted
        case success
        case warning
        case info

        var foreground: Color {
            switch self {
            case .brand:
                AppTheme.Colors.primary
            case .muted:
                AppTheme.Colors.secondaryText
            case .success:
                AppTheme.Colors.success
            case .warning:
                AppTheme.Colors.warning
            case .info:
                AppTheme.Colors.accentBlue
            }
        }

        var background: Color {
            switch self {
            case .brand:
                AppTheme.Colors.primary.opacity(0.11)
            case .muted:
                AppTheme.Colors.surfaceTint.opacity(0.55)
            case .success:
                AppTheme.Colors.success.opacity(0.14)
            case .warning:
                AppTheme.Colors.warning.opacity(0.14)
            case .info:
                AppTheme.Colors.accentBlue.opacity(0.14)
            }
        }
    }

    let title: String
    let tone: Tone
    let icon: String?

    init(_ title: String, tone: Tone = .muted, icon: String? = nil) {
        self.title = title
        self.tone = tone
        self.icon = icon
    }

    var body: some View {
        HStack(spacing: 6) {
            if let icon {
                Image(systemName: icon)
                    .font(.system(size: 10, weight: .semibold))
            }

            Text(title)
                .font(.caption.weight(.semibold))
        }
        .foregroundStyle(tone.foreground)
        .padding(.horizontal, 10)
        .padding(.vertical, 7)
        .background(
            Capsule(style: .continuous)
                .fill(tone.background)
        )
    }
}
