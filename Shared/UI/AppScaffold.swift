import SwiftUI

struct AppScaffold<Content: View>: View {
    private let content: Content

    init(@ViewBuilder content: () -> Content) {
        self.content = content()
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: AppTheme.Metrics.sectionGap) {
                content
            }
            .padding(.horizontal, AppTheme.Metrics.pagePadding)
            .padding(.top, AppTheme.Metrics.pageTop)
            .padding(.bottom, AppTheme.Metrics.pageBottom)
        }
        .scrollIndicators(.hidden)
        .background(
            AppTheme.Colors.background
                .overlay(alignment: .top) {
                    LinearGradient(
                        colors: [
                            AppTheme.Colors.surface.opacity(0.62),
                            AppTheme.Colors.background.opacity(0)
                        ],
                        startPoint: .top,
                        endPoint: .bottom
                    )
                    .frame(height: 180)
                    .allowsHitTesting(false)
                }
                .ignoresSafeArea()
        )
    }
}
