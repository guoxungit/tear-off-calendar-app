import SwiftData
import SwiftUI
import UIKit

struct AppRootView: View {
    let persistenceWarning: String?

    @Environment(\.modelContext) private var modelContext
    @Environment(\.scenePhase) private var scenePhase
    @EnvironmentObject private var dependencies: AppDependencies
    @EnvironmentObject private var router: AppRouter
    @EnvironmentObject private var preferencesStore: AppPreferencesStore

    @Query private var states: [UserCalendarState]

    @State private var hasBootstrapped = false
    @State private var bootstrapError: String?

    init(persistenceWarning: String? = nil) {
        self.persistenceWarning = persistenceWarning
    }

    var body: some View {
        ZStack(alignment: .bottom) {
            Group {
                switch router.selectedTab {
                case .today:
                    TodayRootView()
                case .calendar:
                    CalendarRootView()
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
            dependencies.refreshCurrentDate()
            await bootstrapIfNeeded()
            _ = preferencesStore.ensureTrialInitialized(now: dependencies.dateProvider.now())
            await dependencies.membershipStore.refreshEntitlement(
                now: dependencies.dateProvider.now(),
                preferencesStore: preferencesStore
            )
            do {
                _ = try dependencies.membershipMigrationService.migrateIfNeeded(
                    modelContext: modelContext,
                    preferencesStore: preferencesStore,
                    now: dependencies.dateProvider.now()
                )
            } catch {
                bootstrapError = "会员迁移失败: \(error.localizedDescription)"
            }
            await dependencies.membershipStore.prepare()
            await preferencesStore.refreshReminderAuthorizationStatus()
        }
        .onChange(of: scenePhase) { _, newPhase in
            guard newPhase == .active else {
                return
            }

            refreshAfterTimeBoundaryChange()
        }
        .onReceive(NotificationCenter.default.publisher(for: UIApplication.significantTimeChangeNotification)) { _ in
            refreshAfterTimeBoundaryChange()
        }
        .overlay(alignment: .bottom) {
            if let statusMessage {
                Text(statusMessage)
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

    private func refreshAfterTimeBoundaryChange() {
        dependencies.refreshCurrentDate()

        Task { @MainActor in
            await dependencies.membershipStore.refreshEntitlement(
                now: dependencies.dateProvider.now(),
                preferencesStore: preferencesStore
            )
            await preferencesStore.refreshReminderAuthorizationStatus()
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

        return preferencesStore.onboardingStage == .welcome && state.lastTearOffDate == nil
    }

    private var statusMessage: String? {
        bootstrapError ?? persistenceWarning
    }

    private func welcomeOverlay(state: UserCalendarState) -> some View {
        let membershipSnapshot = preferencesStore.currentMembershipSnapshot(
            now: dependencies.currentDate,
            accessService: dependencies.membershipAccessService
        )

        return ZStack {
            Color.black.opacity(0.18)
                .ignoresSafeArea()

            VStack(alignment: .leading, spacing: 18) {
                AppBadge("首次打开", tone: .info)

                Text("获得15天免费体验会员，亲手撕掉今天的日历吧。")
                    .font(.system(size: 24, weight: .bold))
                    .foregroundStyle(AppTheme.Colors.textPrimary)

                Text("免费体验期内可使用今日撕页、日历浏览，以及简版黄历和每日一句。开通会员后，再解锁纪念日、补撕、主题和全部会员功能。")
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
                        .overlay {
                            VStack(spacing: 6) {
                                Text("试用")
                                    .font(.system(size: 12, weight: .semibold))
                                    .foregroundStyle(AppTheme.Colors.primary)
                                Text("\(membershipSnapshot.remainingTrialDays)")
                                    .font(.system(size: 30, weight: .bold))
                                    .foregroundStyle(AppTheme.Colors.textPrimary)
                                Text("天")
                                    .font(.system(size: 12, weight: .medium))
                                    .foregroundStyle(AppTheme.Colors.textTertiary)
                            }
                        }

                    VStack(alignment: .leading, spacing: 6) {
                        Text("免费体验")
                            .font(.system(size: 18, weight: .semibold))
                            .foregroundStyle(AppTheme.Colors.textPrimary)

                        Text("剩余 \(membershipSnapshot.remainingTrialDays) 天，可先体验基础撕页。")
                            .font(AppTheme.Typography.caption)
                            .foregroundStyle(AppTheme.Colors.textTertiary)
                    }
                }

                Button {
                    state.updatedAt = dependencies.dateProvider.now()

                    do {
                        try modelContext.save()
                        bootstrapError = nil
                        preferencesStore.completeWelcome()
                        router.selectedTab = .today
                    } catch {
                        modelContext.rollback()
                        bootstrapError = "试用状态保存失败: \(error.localizedDescription)"
                    }
                } label: {
                    Text("开始免费体验")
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
