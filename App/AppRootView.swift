import SwiftData
import SwiftUI

struct AppRootView: View {
    @Environment(\.modelContext) private var modelContext
    @EnvironmentObject private var dependencies: AppDependencies
    @EnvironmentObject private var router: AppRouter

    @State private var hasBootstrapped = false
    @State private var bootstrapError: String?

    var body: some View {
        ZStack(alignment: .bottom) {
            Group {
                switch router.selectedTab {
                case .today:
                    TodayRootView()
                case .calendar:
                    CalendarRootView()
                case .books:
                    BooksRootView()
                case .profile:
                    ProfileRootView()
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)

            AppBottomTabBar(selectedTab: $router.selectedTab)
                .ignoresSafeArea(edges: .bottom)
        }
        .tint(AppTheme.Colors.primary)
        .background(AppTheme.Colors.surface.ignoresSafeArea())
        .task {
            await bootstrapIfNeeded()
        }
        .overlay(alignment: .bottom) {
            if let bootstrapError {
                Text(bootstrapError)
                    .font(.footnote)
                    .foregroundStyle(.white)
                    .padding(.horizontal, 14)
                    .padding(.vertical, 10)
                    .background(AppTheme.Colors.error, in: Capsule())
                    .padding(.bottom, 96)
            }
        }
        .sheet(item: $router.presentedSheet) { destination in
            AppSheetContainer(destination: destination)
                .presentationDragIndicator(.visible)
        }
    }

    @MainActor
    private func bootstrapIfNeeded() async {
        guard hasBootstrapped == false else {
            return
        }

        do {
            try dependencies.bootstrapper.bootstrapIfNeeded(
                modelContext: modelContext,
                now: dependencies.dateProvider.now()
            )
            hasBootstrapped = true
        } catch {
            bootstrapError = "默认数据初始化失败: \(error.localizedDescription)"
        }
    }
}
