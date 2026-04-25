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
        .background(AppTheme.Colors.background.ignoresSafeArea())
        .task {
            await bootstrapIfNeeded()
            await dependencies.purchaseStore.prepare()
            await preferencesStore.refreshReminderAuthorizationStatus()
        }
        .overlay(alignment: .bottom) {
            if let bootstrapError {
                Text(bootstrapError)
                    .font(AppTheme.Typography.caption)
                    .foregroundStyle(.white)
                    .padding(.horizontal, 14)
                    .padding(.vertical, 10)
                    .background(AppTheme.Colors.danger, in: Capsule())
                    .padding(.bottom, 104)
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

        return ZStack {
            Color.black.opacity(0.18)
                .ignoresSafeArea()

            VStack(alignment: .leading, spacing: 18) {
                AppBadge("首次打开", tone: .info)

                Text("先选一本默认日历本，再从今天开始撕下第一张。")
                    .font(.system(size: 24, weight: .bold))
                    .foregroundStyle(AppTheme.Colors.textPrimary)

                Text("MVP 先默认使用免费本，后续你可以在「日历本」页切换其他主题。")
                    .font(AppTheme.Typography.body)
                    .foregroundStyle(AppTheme.Colors.textSecondary)

                HStack(spacing: 16) {
                    RoundedRectangle(cornerRadius: 18, style: .continuous)
                        .fill(
                            LinearGradient(
                                colors: [
                                    AppTheme.Colors.surfaceSoft,
                                    AppTheme.Colors.primaryLight.opacity(0.42)
                                ],
                                startPoint: .topLeading,
                                endPoint: .bottomTrailing
                            )
                        )
                        .frame(width: 96, height: 120)
                        .overlay(alignment: .bottomTrailing) {
                            TornCorner(size: 28, color: AppTheme.Colors.surfaceSoft)
                        }

                    VStack(alignment: .leading, spacing: 6) {
                        Text(defaultBook?.title ?? "极简白")
                            .font(.system(size: 18, weight: .semibold))
                            .foregroundStyle(AppTheme.Colors.textPrimary)

                        Text(defaultBook?.subtitle ?? "默认免费本")
                            .font(AppTheme.Typography.caption)
                            .foregroundStyle(AppTheme.Colors.textTertiary)
                    }
                }

                Button {
                    let previousBookSlug = state.selectedBookSlug
                    let previousUpdatedAt = state.updatedAt

                    state.selectedBookSlug = DefaultBookSeed.freeBookSlug
                    state.updatedAt = dependencies.dateProvider.now()

                    do {
                        try modelContext.save()
                        bootstrapError = nil
                        preferencesStore.completeWelcome()
                        router.selectedTab = .today
                    } catch {
                        modelContext.rollback()
                        state.selectedBookSlug = previousBookSlug
                        state.updatedAt = previousUpdatedAt
                        bootstrapError = "默认日历本保存失败: \(error.localizedDescription)"
                    }
                } label: {
                    Text("从今天开始")
                        .font(.system(size: 15, weight: .semibold))
                        .foregroundStyle(.white)
                        .frame(maxWidth: .infinity)
                        .frame(height: 52)
                        .background(AppTheme.Colors.primary, in: RoundedRectangle(cornerRadius: 18, style: .continuous))
                }
                .buttonStyle(.plain)
            }
            .padding(24)
            .background(AppTheme.Colors.surface, in: RoundedRectangle(cornerRadius: 28, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: 28, style: .continuous)
                    .stroke(AppTheme.Colors.borderSoft, lineWidth: 1)
            )
            .shadow(color: AppTheme.Colors.shadow.opacity(0.9), radius: 32, x: 0, y: 18)
            .padding(.horizontal, 24)
        }
    }
}
