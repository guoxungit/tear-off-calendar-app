import SwiftUI
import UIKit

struct AppIconCenterView: View {
    @Environment(\.dismiss) private var dismiss
    @EnvironmentObject private var dependencies: AppDependencies
    @EnvironmentObject private var router: AppRouter
    @EnvironmentObject private var preferencesStore: AppPreferencesStore

    @State private var selectedIconName = UIApplication.shared.alternateIconName
    @State private var isChangingIcon = false
    @State private var statusMessage: String?

    private let options = AppIconOption.allCases

    private var membershipSnapshot: MembershipAccessSnapshot {
        preferencesStore.currentMembershipSnapshot(
            now: dependencies.dateProvider.now(),
            accessService: dependencies.membershipAccessService
        )
    }

    private var canUseAppIcon: Bool {
        dependencies.membershipAccessService.hasFullAccess(snapshot: membershipSnapshot)
    }

    var body: some View {
        NavigationStack {
            AppScaffold {
                VStack(alignment: .leading, spacing: 8) {
                    HStack {
                        Text("个性图标")
                            .font(AppTheme.Typography.pageTitle)
                            .foregroundStyle(AppTheme.Colors.textPrimary)

                        Spacer()

                        AppBadge(canUseAppIcon ? "会员可用" : "会员功能", tone: canUseAppIcon ? .success : .warning)
                    }

                    Text("选择一个喜欢的桌面图标。默认使用 01 白色款，切换后会由 iOS 系统展示确认提示。")
                        .font(AppTheme.Typography.caption)
                        .foregroundStyle(AppTheme.Colors.textSecondary)
                        .lineSpacing(3)
                }

                LazyVGrid(columns: [GridItem(.adaptive(minimum: 142), spacing: 14)], spacing: 14) {
                    ForEach(options) { option in
                        iconOptionCard(option)
                    }
                }

                if let statusMessage {
                    Text(statusMessage)
                        .font(AppTheme.Typography.caption)
                        .foregroundStyle(AppTheme.Colors.textSecondary)
                        .padding(14)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .background(AppTheme.Colors.surface, in: RoundedRectangle(cornerRadius: 18, style: .continuous))
                        .overlay(
                            RoundedRectangle(cornerRadius: 18, style: .continuous)
                                .stroke(AppTheme.Colors.borderSoft, lineWidth: 1)
                        )
                }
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

    private func iconOptionCard(_ option: AppIconOption) -> some View {
        let isSelected = selectedIconName == option.alternateIconName

        return Button {
            selectIcon(option)
        } label: {
            VStack(alignment: .leading, spacing: 12) {
                ZStack(alignment: .topTrailing) {
                    AppIconPreviewImage(name: option.previewImageName)
                        .frame(width: 78, height: 78)
                        .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
                        .shadow(color: AppTheme.Colors.shadow.opacity(0.34), radius: 12, x: 0, y: 6)

                    if isSelected {
                        Image(systemName: "checkmark.circle.fill")
                            .font(.system(size: 20, weight: .semibold))
                            .foregroundStyle(AppTheme.Colors.primary)
                            .background(.white, in: Circle())
                            .offset(x: 7, y: -7)
                    } else if canUseAppIcon == false {
                        Image(systemName: "lock.fill")
                            .font(.system(size: 11, weight: .bold))
                            .foregroundStyle(AppTheme.Colors.textTertiary)
                            .padding(7)
                            .background(AppTheme.Colors.surface.opacity(0.92), in: Circle())
                            .offset(x: 7, y: -7)
                    }
                }

                VStack(alignment: .leading, spacing: 4) {
                    Text(option.title)
                        .font(.system(size: 15, weight: .semibold))
                        .foregroundStyle(AppTheme.Colors.textPrimary)

                    Text(option.subtitle)
                        .font(AppTheme.Typography.caption)
                        .foregroundStyle(AppTheme.Colors.textTertiary)
                        .lineLimit(2)
                }
            }
            .padding(16)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(
                RoundedRectangle(cornerRadius: AppTheme.Metrics.innerCardRadius, style: .continuous)
                    .fill(isSelected ? AppTheme.Colors.primaryLight.opacity(0.18) : AppTheme.Colors.surface)
            )
            .overlay(
                RoundedRectangle(cornerRadius: AppTheme.Metrics.innerCardRadius, style: .continuous)
                    .stroke(isSelected ? AppTheme.Colors.primary.opacity(0.62) : AppTheme.Colors.borderSoft, lineWidth: isSelected ? 1.5 : 1)
            )
            .opacity(canUseAppIcon || isSelected ? 1 : 0.76)
        }
        .buttonStyle(.plain)
        .disabled(isChangingIcon)
        .accessibilityLabel("\(option.title)，\(isSelected ? "当前使用" : "可选择")")
    }

    private func selectIcon(_ option: AppIconOption) {
        guard canUseAppIcon else {
            preferencesStore.recordEvent(name: "feature_locked_trigger", detail: "app_icon")
            router.showMembershipPaywall(source: "app_icon_locked")
            return
        }

        guard UIApplication.shared.supportsAlternateIcons else {
            statusMessage = "当前设备暂不支持更换 App 图标。"
            return
        }

        guard selectedIconName != option.alternateIconName else {
            return
        }

        isChangingIcon = true
        statusMessage = nil

        UIApplication.shared.setAlternateIconName(option.alternateIconName) { error in
            Task { @MainActor in
                isChangingIcon = false

                if let error {
                    statusMessage = "图标暂时没有切换成功：\(error.localizedDescription)"
                    return
                }

                selectedIconName = option.alternateIconName
                preferencesStore.recordEvent(name: "app_icon_changed", detail: option.analyticsName)
            }
        }
    }
}

private enum AppIconOption: CaseIterable, Identifiable {
    case white
    case red
    case minimal
    case paper
    case premium

    var id: String {
        analyticsName
    }

    var alternateIconName: String? {
        switch self {
        case .white:
            return nil
        case .red:
            return "AppIcon02"
        case .minimal:
            return "AppIcon03"
        case .paper:
            return "AppIcon04"
        case .premium:
            return "AppIcon05"
        }
    }

    var previewImageName: String {
        switch self {
        case .white:
            return "IconPreview01"
        case .red:
            return "IconPreview02"
        case .minimal:
            return "IconPreview03"
        case .paper:
            return "IconPreview04"
        case .premium:
            return "IconPreview05"
        }
    }

    var title: String {
        switch self {
        case .white:
            return "01 白色款"
        case .red:
            return "02 红白款"
        case .minimal:
            return "03 极简黑白"
        case .paper:
            return "04 暖纸款"
        case .premium:
            return "05 深色高级"
        }
    }

    var subtitle: String {
        switch self {
        case .white:
            return "默认图标，稳妥清爽"
        case .red:
            return "高识别，桌面更醒目"
        case .minimal:
            return "黑白克制，安静高级"
        case .paper:
            return "偏纸张质感，更日历"
        case .premium:
            return "深色质感，会员感更强"
        }
    }

    var analyticsName: String {
        switch self {
        case .white:
            return "01_white"
        case .red:
            return "02_red"
        case .minimal:
            return "03_minimal"
        case .paper:
            return "04_paper"
        case .premium:
            return "05_premium"
        }
    }
}

private struct AppIconPreviewImage: View {
    let name: String

    var body: some View {
        if let image = UIImage(named: name) {
            Image(uiImage: image)
                .resizable()
                .scaledToFill()
        } else {
            RoundedRectangle(cornerRadius: 18, style: .continuous)
                .fill(AppTheme.Colors.surfaceSoft)
                .overlay {
                    Image(systemName: "app")
                        .font(.system(size: 24, weight: .medium))
                        .foregroundStyle(AppTheme.Colors.textTertiary)
                }
        }
    }
}
