import SwiftData
import SwiftUI

struct AppRootView: View {
    @Environment(\.modelContext) private var modelContext
    @EnvironmentObject private var dependencies: AppDependencies
    @EnvironmentObject private var router: AppRouter
    @EnvironmentObject private var preferencesStore: AppPreferencesStore

    @Query private var states: [UserCalendarState]
    @Query(sort: \CalendarBook.sortOrder) private var books: [CalendarBook]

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
            await dependencies.purchaseStore.prepare()
            await preferencesStore.refreshReminderAuthorizationStatus()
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
        .overlay {
            if shouldShowWelcomeOnboarding, let state = states.first {
                welcomeOverlay(state: state)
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

    private var shouldShowWelcomeOnboarding: Bool {
        guard let state = states.first else {
            return false
        }

        return preferencesStore.onboardingStage == .welcome && state.completedPageCount == 0
    }

    private func welcomeOverlay(state: UserCalendarState) -> some View {
        let defaultBook = books.first(where: { $0.slug == DefaultBookSeed.freeBookSlug }) ?? books.first
        let theme = BookVisualTheme.make(for: defaultBook)

        return ZStack {
            Color.black.opacity(0.22)
                .ignoresSafeArea()

            VStack(alignment: .leading, spacing: 18) {
                AppBadge("首次打开", tone: .info, icon: "sparkles")

                Text("先选一本默认日历本，再从今天开始撕下第一张。")
                    .font(AppTheme.Typography.display(26, weight: .semibold))
                    .foregroundStyle(AppTheme.Colors.ink)

                Text("MVP 先默认使用免费本，后续你可以在「日历本」页切换到夏日浮光、漫画手札或活动奖励本。")
                    .font(.subheadline)
                    .foregroundStyle(AppTheme.Colors.secondaryText)

                HStack(spacing: 14) {
                    RoundedRectangle(cornerRadius: 20, style: .continuous)
                        .fill(theme.headerGradient)
                        .frame(width: 96, height: 128)
                        .overlay(
                            Text(defaultBook?.title ?? "素纸")
                                .font(AppTheme.Typography.display(18, weight: .bold))
                                .foregroundStyle(theme.accent)
                        )

                    VStack(alignment: .leading, spacing: 8) {
                        Text(defaultBook?.title ?? "素纸")
                            .font(AppTheme.Typography.ui(22, weight: .semibold))
                            .foregroundStyle(AppTheme.Colors.ink)

                        Text(defaultBook?.subtitle ?? "默认免费本")
                            .font(.subheadline)
                            .foregroundStyle(AppTheme.Colors.secondaryText)

                        AppBadge("免费本", tone: .brand)
                    }
                }

                Button {
                    state.selectedBookSlug = DefaultBookSeed.freeBookSlug
                    state.updatedAt = dependencies.dateProvider.now()
                    try? modelContext.save()
                    preferencesStore.completeWelcome()
                    router.selectedTab = .today
                } label: {
                    Text("从今天开始")
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(AppTheme.Colors.card)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 14)
                        .background(AppTheme.Colors.ink, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
                }
                .buttonStyle(.plain)
            }
            .padding(22)
            .background(AppTheme.Colors.card, in: RoundedRectangle(cornerRadius: 28, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: 28, style: .continuous)
                    .stroke(AppTheme.Colors.outline.opacity(0.7), lineWidth: 1)
            )
            .shadow(color: AppTheme.Colors.shadow.opacity(0.3), radius: 22, x: 0, y: 14)
            .padding(.horizontal, 24)
        }
    }
}
