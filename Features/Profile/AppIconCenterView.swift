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
            now: dependencies.currentDate,
            accessService: dependencies.membershipAccessService
        )
    }

    private var canUseAppIcon: Bool {
        dependencies.membershipAccessService.hasFullAccess(snapshot: membershipSnapshot)
    }

    var body: some View {
        NavigationStack {
            AppScaffold {
                iconPickerHeader

                LazyVGrid(columns: iconGridColumns, spacing: 14) {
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

    private var iconGridColumns: [GridItem] {
        [
            GridItem(.flexible(), spacing: 14),
            GridItem(.flexible(), spacing: 14)
        ]
    }

    private var iconPickerHeader: some View {
        VStack(alignment: .leading, spacing: 16) {
            HStack(alignment: .top) {
                AppBadge("个性图标", tone: .info)

                Spacer(minLength: 12)

                AppBadge(canUseAppIcon ? "会员可用" : "会员功能", tone: canUseAppIcon ? .success : .warning)
            }

            VStack(alignment: .leading, spacing: 8) {
                Text("选择一个您喜欢的桌面图标吧")
                    .font(.system(size: 24, weight: .semibold))
                    .foregroundStyle(AppTheme.Colors.textPrimary)
                    .fixedSize(horizontal: false, vertical: true)

                Text("切换后 iOS 会展示系统确认提示。默认使用「默认图标」，会员可自由更换全部风格。")
                    .font(AppTheme.Typography.caption)
                    .foregroundStyle(AppTheme.Colors.textSecondary)
                    .lineSpacing(3)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
        .padding(18)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(
            RoundedRectangle(cornerRadius: AppTheme.Metrics.cardRadius, style: .continuous)
                .fill(AppTheme.Colors.surface)
        )
        .overlay(
            RoundedRectangle(cornerRadius: AppTheme.Metrics.cardRadius, style: .continuous)
                .stroke(AppTheme.Colors.borderSoft, lineWidth: 1)
        )
        .shadow(color: AppTheme.Colors.shadow.opacity(0.05), radius: 16, x: 0, y: 8)
    }

    private func iconOptionCard(_ option: AppIconOption) -> some View {
        let isSelected = selectedIconName == option.alternateIconName

        return Button {
            selectIcon(option)
        } label: {
            VStack(alignment: .leading, spacing: 14) {
                iconArtwork(option: option, isSelected: isSelected)

                VStack(alignment: .leading, spacing: 4) {
                    Text(option.title)
                        .font(.system(size: 16, weight: .semibold))
                        .foregroundStyle(AppTheme.Colors.textPrimary)
                        .lineLimit(1)
                        .minimumScaleFactor(0.86)

                    Text(option.subtitle)
                        .font(AppTheme.Typography.caption)
                        .foregroundStyle(AppTheme.Colors.textTertiary)
                        .lineLimit(2)
                }
            }
            .padding(16)
            .frame(maxWidth: .infinity, alignment: .leading)
            .frame(height: 184, alignment: .topLeading)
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

    private func iconArtwork(option: AppIconOption, isSelected: Bool) -> some View {
        ZStack(alignment: .topTrailing) {
            AppIconPreviewImage(name: option.previewImageName)
                .frame(width: 82, height: 82)
                .clipShape(RoundedRectangle(cornerRadius: 20, style: .continuous))
                .shadow(color: AppTheme.Colors.shadow.opacity(0.24), radius: 12, x: 0, y: 7)

            if isChangingIcon, isSelected {
                ProgressView()
                    .controlSize(.small)
                    .padding(7)
                    .background(AppTheme.Colors.surface.opacity(0.94), in: Circle())
                    .offset(x: 8, y: -8)
            } else if isSelected {
                Image(systemName: "checkmark.circle.fill")
                    .font(.system(size: 22, weight: .semibold))
                    .foregroundStyle(AppTheme.Colors.primary)
                    .background(.white, in: Circle())
                    .offset(x: 8, y: -8)
            } else if canUseAppIcon == false {
                Image(systemName: "lock.fill")
                    .font(.system(size: 11, weight: .bold))
                    .foregroundStyle(AppTheme.Colors.textTertiary)
                    .padding(7)
                    .background(AppTheme.Colors.surface.opacity(0.92), in: Circle())
                    .offset(x: 8, y: -8)
            }
        }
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
    case blue3D
    case blueFlat
    case minimalLine
    case cartoonDoodle
    case orange3D

    var id: String {
        analyticsName
    }

    var alternateIconName: String? {
        switch self {
        case .blue3D:
            return nil
        case .blueFlat:
            return "AppIcon01"
        case .minimalLine:
            return "AppIcon02"
        case .cartoonDoodle:
            return "AppIcon03"
        case .orange3D:
            return "AppIcon05"
        }
    }

    var previewImageName: String {
        switch self {
        case .blue3D:
            return "IconPreview04"
        case .blueFlat:
            return "IconPreview01"
        case .minimalLine:
            return "IconPreview02"
        case .cartoonDoodle:
            return "IconPreview03"
        case .orange3D:
            return "IconPreview05"
        }
    }

    var title: String {
        switch self {
        case .blue3D:
            return "默认图标"
        case .blueFlat:
            return "蓝色极简风格"
        case .minimalLine:
            return "简笔画风格"
        case .cartoonDoodle:
            return "手绘涂鸦风格"
        case .orange3D:
            return "橙色极简风格"
        }
    }

    var subtitle: String {
        switch self {
        case .blue3D:
            return "默认图标，立体清爽"
        case .blueFlat:
            return "蓝色扁平，识别稳定"
        case .minimalLine:
            return "线条克制，干净轻量"
        case .cartoonDoodle:
            return "更活泼，有手绘感"
        case .orange3D:
            return "橙色立体，更温暖醒目"
        }
    }

    var analyticsName: String {
        switch self {
        case .blue3D:
            return "04_blue_3d"
        case .blueFlat:
            return "01_blue_flat"
        case .minimalLine:
            return "02_minimal_line"
        case .cartoonDoodle:
            return "03_cartoon_doodle"
        case .orange3D:
            return "05_orange_3d"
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
