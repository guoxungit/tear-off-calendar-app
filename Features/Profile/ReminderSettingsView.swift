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
                    subtitle: "选一个固定时间，让今天这页别被忙碌带走。"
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

                        Text("每天到这个时间，轻轻提醒你回来看看今天。")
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
                    Button("再请求一次授权") {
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
            return "通知已经打开，会按你设定的时间提醒。"
        case .denied:
            return "系统现在不允许提醒，需要去设置里手动打开。"
        case .notDetermined:
            return "还没有向系统请求过通知权限。"
        case .unknown:
            return "正在读取当前通知状态。"
        }
    }
}
