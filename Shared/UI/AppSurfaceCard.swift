import SwiftUI

struct AppSurfaceCard<Content: View>: View {
    private let background: Color
    private let border: Color
    private let padding: CGFloat
    private let content: Content

    init(
        background: Color = AppTheme.Colors.card,
        border: Color = AppTheme.Colors.outline,
        padding: CGFloat = 20,
        @ViewBuilder content: () -> Content
    ) {
        self.background = background
        self.border = border
        self.padding = padding
        self.content = content()
    }

    var body: some View {
        content
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(padding)
            .background(
                RoundedRectangle(cornerRadius: AppTheme.Metrics.cardRadius, style: .continuous)
                    .fill(background)
            )
            .overlay(
                RoundedRectangle(cornerRadius: AppTheme.Metrics.cardRadius, style: .continuous)
                    .stroke(border, lineWidth: 1)
            )
            .shadow(color: AppTheme.Colors.shadow.opacity(0.75), radius: 26, x: 0, y: 16)
    }
}
