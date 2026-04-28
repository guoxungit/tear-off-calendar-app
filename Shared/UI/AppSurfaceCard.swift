import SwiftUI

struct AppSurfaceCard<Content: View>: View {
    private let background: Color
    private let border: Color
    private let radius: CGFloat
    private let padding: CGFloat
    private let shadowOpacity: Double
    private let shadowRadius: CGFloat
    private let shadowYOffset: CGFloat
    private let content: Content

    init(
        background: Color = AppTheme.Colors.card,
        border: Color = AppTheme.Colors.borderSoft,
        radius: CGFloat = AppTheme.Metrics.cardRadius,
        padding: CGFloat = 20,
        shadowOpacity: Double = 1,
        shadowRadius: CGFloat = 32,
        shadowYOffset: CGFloat = 12,
        @ViewBuilder content: () -> Content
    ) {
        self.background = background
        self.border = border
        self.radius = radius
        self.padding = padding
        self.shadowOpacity = shadowOpacity
        self.shadowRadius = shadowRadius
        self.shadowYOffset = shadowYOffset
        self.content = content()
    }

    var body: some View {
        content
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(padding)
            .background(
                RoundedRectangle(cornerRadius: radius, style: .continuous)
                    .fill(background)
            )
            .overlay {
                RoundedRectangle(cornerRadius: radius, style: .continuous)
                    .fill(.white.opacity(0.18))
                    .padding(1)
                    .mask(alignment: .top) {
                        LinearGradient(
                            colors: [.white, .clear],
                            startPoint: .top,
                            endPoint: .bottom
                        )
                    }
                    .allowsHitTesting(false)
            }
            .overlay {
                PaperGrain(opacity: 0.04)
                    .clipShape(RoundedRectangle(cornerRadius: radius, style: .continuous))
                    .allowsHitTesting(false)
            }
            .overlay(
                RoundedRectangle(cornerRadius: radius, style: .continuous)
                    .stroke(border, lineWidth: 1)
                    .allowsHitTesting(false)
            )
            .shadow(
                color: AppTheme.Colors.shadow.opacity(shadowOpacity),
                radius: shadowRadius,
                x: 0,
                y: shadowYOffset
            )
    }
}
