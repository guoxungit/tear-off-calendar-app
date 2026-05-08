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

    private var statusMessage: String? {
        bootstrapError ?? persistenceWarning
    }
}
