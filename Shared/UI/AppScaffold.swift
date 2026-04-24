import SwiftUI

struct AppScaffold<Content: View>: View {
    private let content: Content

    init(@ViewBuilder content: () -> Content) {
        self.content = content()
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 18) {
                content
            }
            .padding(.horizontal, 20)
            .padding(.top, 18)
            .padding(.bottom, 118)
        }
        .scrollIndicators(.hidden)
        .background(
            AppTheme.Colors.surface
                .overlay(PaperGrain(opacity: 0.28))
                .ignoresSafeArea()
        )
    }
}
