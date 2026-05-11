import StoreKit
import SwiftUI

struct SettingsRootView: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.requestReview) private var requestReview
    @EnvironmentObject private var dependencies: AppDependencies
    @EnvironmentObject private var router: AppRouter
    @EnvironmentObject private var preferencesStore: AppPreferencesStore

    private var membershipSnapshot: MembershipAccessSnapshot {
        preferencesStore.currentMembershipSnapshot(
            now: dependencies.currentDate,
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

                    settingsButton(
                        icon: preferencesStore.soundAndHapticsEnabled ? "speaker.wave.2" : "speaker.slash",
                        title: "声音与震动",
                        trailing: preferencesStore.soundAndHapticsEnabled ? "开启" : "关闭"
                    ) {
                        toggleSoundAndHaptics()
                    }

                    rowDivider

                    settingsButton(icon: "star", title: "给我们好评", trailing: nil) {
                        requestAppReview()
                    }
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

                Spacer(minLength: 0)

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
            .frame(maxWidth: .infinity, minHeight: 56, alignment: .leading)
            .contentShape(Rectangle())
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

    private func toggleSoundAndHaptics() {
        Task {
            await preferencesStore.updateSoundAndHaptics(
                enabled: preferencesStore.soundAndHapticsEnabled == false
            )
        }
    }

    private func requestAppReview() {
        preferencesStore.recordEvent(name: "app_review_request_click", detail: "settings")
        requestReview()
    }
}
