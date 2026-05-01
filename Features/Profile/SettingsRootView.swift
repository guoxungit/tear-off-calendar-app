import SwiftUI

struct SettingsRootView: View {
    @Environment(\.dismiss) private var dismiss
    @EnvironmentObject private var dependencies: AppDependencies
    @EnvironmentObject private var router: AppRouter
    @EnvironmentObject private var preferencesStore: AppPreferencesStore

    private var membershipSnapshot: MembershipAccessSnapshot {
        preferencesStore.currentMembershipSnapshot(
            now: dependencies.dateProvider.now(),
            accessService: dependencies.membershipAccessService
        )
    }

    var body: some View {
        NavigationStack {
            AppScaffold {
                Text("设置")
                    .font(AppTheme.Typography.pageTitle)
                    .foregroundStyle(AppTheme.Colors.textPrimary)

                VStack(spacing: 0) {
                    settingsButton(
                        icon: "bell",
                        title: "提醒设置",
                        trailing: preferencesStore.reminderEnabled
                            ? String(format: "每日 %02d:%02d", preferencesStore.reminderHour, preferencesStore.reminderMinute)
                            : "每日 08:00"
                    ) {
                        openReminderCenter()
                    }

                    rowDivider

                    settingsButton(icon: "speaker.wave.2", title: "声音与震动", trailing: "开启") {}

                    rowDivider

                    settingsButton(icon: "circle.lefthalf.filled", title: "外观主题", trailing: nil) {
                        router.showThemeCenter()
                    }

                    rowDivider

                    settingsButton(icon: "questionmark.circle", title: "帮助与反馈", trailing: nil) {}

                    rowDivider

                    settingsButton(icon: "info.circle", title: "关于我们", trailing: "1.0.0") {}
                }
                .background(AppTheme.Colors.surface, in: RoundedRectangle(cornerRadius: AppTheme.Metrics.cardRadius, style: .continuous))
                .overlay(
                    RoundedRectangle(cornerRadius: AppTheme.Metrics.cardRadius, style: .continuous)
                        .stroke(AppTheme.Colors.borderSoft, lineWidth: 1)
                )

                Button {
                } label: {
                    Text("退出登录")
                        .font(.system(size: 15, weight: .medium))
                        .foregroundStyle(AppTheme.Colors.danger)
                        .frame(maxWidth: .infinity)
                        .frame(height: 52)
                        .background(AppTheme.Colors.surface, in: RoundedRectangle(cornerRadius: AppTheme.Metrics.buttonRadius, style: .continuous))
                }
                .buttonStyle(.plain)
            }
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("关闭") {
                        dismiss()
                    }
                    .font(.system(size: 15, weight: .semibold))
                }
            }
        }
    }

    private func settingsButton(icon: String, title: String, trailing: String?, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            HStack(spacing: 12) {
                RoundedRectangle(cornerRadius: 14, style: .continuous)
                    .fill(AppTheme.Colors.background)
                    .frame(width: 28, height: 28)
                    .overlay {
                        Image(systemName: icon)
                            .font(.system(size: 14, weight: .medium))
                            .foregroundStyle(AppTheme.Colors.textTertiary)
                    }

                Text(title)
                    .font(.system(size: 15, weight: .medium))
                    .foregroundStyle(AppTheme.Colors.textPrimary)

                Spacer()

                if let trailing {
                    Text(trailing)
                        .font(.system(size: 13, weight: .regular))
                        .foregroundStyle(AppTheme.Colors.textTertiary)
                }

                Image(systemName: "chevron.right")
                    .font(.system(size: 12, weight: .semibold))
                    .foregroundStyle(AppTheme.Colors.textTertiary)
            }
            .padding(.horizontal, 18)
            .frame(height: 56)
        }
        .buttonStyle(.plain)
    }

    private var rowDivider: some View {
        Rectangle()
            .fill(AppTheme.Colors.divider)
            .frame(height: 1)
            .padding(.leading, 56)
    }

    private func openReminderCenter() {
        if dependencies.membershipAccessService.canUseReminder(snapshot: membershipSnapshot) {
            router.showReminderCenter()
        } else {
            preferencesStore.recordEvent(name: "feature_locked_trigger", detail: "reminder")
            router.showMembershipPaywall(source: "settings_reminder_locked")
        }
    }
}
