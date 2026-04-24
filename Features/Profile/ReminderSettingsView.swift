import SwiftUI

struct ReminderSettingsView: View {
    @Environment(\.dismiss) private var dismiss
    @EnvironmentObject private var preferencesStore: AppPreferencesStore

    @State private var draftHour: Int = 21
    @State private var draftMinute: Int = 0

    var body: some View {
        NavigationStack {
            AppScaffold {
                AppSectionHeader(
                    "提醒设置",
                    subtitle: "MVP 先支持一个固定日提醒，帮助你别把今天这一页忘掉。"
                ) {
                    AppBadge(
                        preferencesStore.reminderEnabled ? "已开启" : "未开启",
                        tone: preferencesStore.reminderEnabled ? .success : .muted,
                        icon: "bell"
                    )
                }

                reminderCard
                authorizationCard
            }
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("关闭") {
                        dismiss()
                    }
                    .font(.subheadline.weight(.semibold))
                }
            }
            .task {
                draftHour = preferencesStore.reminderHour
                draftMinute = preferencesStore.reminderMinute
                await preferencesStore.refreshReminderAuthorizationStatus()
            }
        }
    }

    private var reminderCard: some View {
        AppSurfaceCard(background: AppTheme.Colors.card, padding: 18) {
            VStack(alignment: .leading, spacing: 16) {
                Toggle(isOn: Binding(
                    get: { preferencesStore.reminderEnabled },
                    set: { newValue in
                        Task {
                            await preferencesStore.updateReminder(
                                enabled: newValue,
                                hour: draftHour,
                                minute: draftMinute
                            )
                        }
                    }
                )) {
                    VStack(alignment: .leading, spacing: 4) {
                        Text("每日提醒")
                            .font(.subheadline.weight(.semibold))
                            .foregroundStyle(AppTheme.Colors.ink)

                        Text("默认在每天固定时间提醒一次。")
                            .font(.footnote)
                            .foregroundStyle(AppTheme.Colors.secondaryText)
                    }
                }
                .tint(AppTheme.Colors.primary)

                HStack(spacing: 12) {
                    timePickerColumn(title: "小时", selection: $draftHour, values: Array(6..<24))
                    timePickerColumn(title: "分钟", selection: $draftMinute, values: Array(stride(from: 0, to: 60, by: 5)))
                }

                Button {
                    Task {
                        await preferencesStore.updateReminder(
                            enabled: preferencesStore.reminderEnabled,
                            hour: draftHour,
                            minute: draftMinute
                        )
                    }
                } label: {
                    Text("保存提醒时间")
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(AppTheme.Colors.card)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 13)
                        .background(AppTheme.Colors.ink, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
                }
                .buttonStyle(.plain)
            }
        }
    }

    private var authorizationCard: some View {
        AppSurfaceCard(background: AppTheme.Colors.card, padding: 18) {
            VStack(alignment: .leading, spacing: 10) {
                Text("系统授权")
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(AppTheme.Colors.ink)

                Text(statusDescription)
                    .font(.footnote)
                    .foregroundStyle(AppTheme.Colors.secondaryText)

                if preferencesStore.reminderAuthorizationState != .authorized {
                    Button("重新请求授权") {
                        Task {
                            _ = await preferencesStore.requestReminderAuthorization()
                        }
                    }
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(AppTheme.Colors.primary)
                }
            }
        }
    }

    private func timePickerColumn(title: String, selection: Binding<Int>, values: [Int]) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(title)
                .font(.caption.weight(.semibold))
                .foregroundStyle(AppTheme.Colors.secondaryText)

            Picker(title, selection: selection) {
                ForEach(values, id: \.self) { value in
                    Text(String(format: "%02d", value)).tag(value)
                }
            }
            .pickerStyle(.menu)
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(.horizontal, 14)
            .padding(.vertical, 12)
            .background(AppTheme.Colors.paper, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
        }
    }

    private var statusDescription: String {
        switch preferencesStore.reminderAuthorizationState {
        case .authorized:
            return "通知权限已开启，会按设定时间发送提醒。"
        case .denied:
            return "系统通知权限已拒绝，需要去系统设置中手动开启。"
        case .notDetermined:
            return "还没有请求过通知授权。"
        case .unknown:
            return "正在读取当前通知权限状态。"
        }
    }
}
