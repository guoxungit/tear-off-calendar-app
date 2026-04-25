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
            case .brand, .info:
                return AppTheme.Colors.primary
            case .muted:
                return AppTheme.Colors.textSecondary
            case .success:
                return AppTheme.Colors.success
            case .warning:
                return AppTheme.Colors.warning
            }
        }

        var background: Color {
            switch self {
            case .brand, .info:
                return AppTheme.Colors.primarySoft
            case .muted:
                return AppTheme.Colors.surfaceMuted
            case .success:
                return AppTheme.Colors.success.opacity(0.12)
            case .warning:
                return AppTheme.Colors.warning.opacity(0.14)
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
                .font(AppTheme.Typography.label)
        }
        .foregroundStyle(tone.foreground)
        .padding(.horizontal, 12)
        .frame(height: 28)
        .background(
            Capsule(style: .continuous)
                .fill(tone.background)
        )
    }
}
