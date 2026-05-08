import SwiftUI

struct PaperGrain: View {
    var opacity: Double = 0.08

    var body: some View {
        Canvas { context, size in
            for index in 0..<64 {
                let x = CGFloat((index * 37) % 100) / 100 * size.width
                let y = CGFloat((index * 53) % 100) / 100 * size.height
                let rect = CGRect(x: x, y: y, width: CGFloat(6 + (index % 5)), height: 0.5)
                context.fill(Path(rect), with: .color(AppTheme.Colors.textTertiary.opacity(0.10)))
            }
        }
        .opacity(opacity)
        .allowsHitTesting(false)
    }
}

struct AppIconButton: View {
    let systemName: String

    var body: some View {
        Image(systemName: systemName)
            .font(.system(size: 14, weight: .semibold))
            .foregroundStyle(AppTheme.Colors.textSecondary)
            .frame(width: 32, height: 32)
            .contentShape(Rectangle())
    }
}

struct AppPageHeader<Trailing: View>: View {
    let title: String
    let subtitle: String?
    private let trailing: Trailing

    init(
        title: String,
        subtitle: String? = nil,
        @ViewBuilder trailing: () -> Trailing
    ) {
        self.title = title
        self.subtitle = subtitle
        self.trailing = trailing()
    }

    var body: some View {
        HStack(alignment: .top, spacing: 12) {
            VStack(alignment: .leading, spacing: 4) {
                Text(title)
                    .font(AppTheme.Typography.pageTitle)
                    .foregroundStyle(AppTheme.Colors.textPrimary)
                    .lineLimit(1)

                if let subtitle {
                    Text(subtitle)
                        .font(AppTheme.Typography.pageSubtitle)
                        .foregroundStyle(AppTheme.Colors.textTertiary)
                        .lineLimit(2)
                        .fixedSize(horizontal: false, vertical: true)
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)

            trailing
                .frame(maxHeight: 36, alignment: .topTrailing)
        }
        .frame(height: subtitle == nil ? AppTheme.Metrics.headerCompactHeight : AppTheme.Metrics.headerHeight, alignment: .top)
    }
}

extension AppPageHeader where Trailing == EmptyView {
    init(title: String, subtitle: String? = nil) {
        self.init(title: title, subtitle: subtitle) {
            EmptyView()
        }
    }
}

struct AppInfoBar<Trailing: View>: View {
    enum Size {
        case compact
        case standard

        var height: CGFloat {
            switch self {
            case .compact:
                return AppTheme.Metrics.infoBarCompactHeight
            case .standard:
                return AppTheme.Metrics.infoBarStandardHeight
            }
        }
    }

    let title: String
    let subtitle: String?
    var size: Size = .standard
    var tone: AppBadge.Tone = .muted
    private let trailing: Trailing

    init(
        title: String,
        subtitle: String? = nil,
        size: Size = .standard,
        tone: AppBadge.Tone = .muted,
        @ViewBuilder trailing: () -> Trailing
    ) {
        self.title = title
        self.subtitle = subtitle
        self.size = size
        self.tone = tone
        self.trailing = trailing()
    }

    var body: some View {
        HStack(spacing: 12) {
            Circle()
                .fill(tone.foreground)
                .frame(width: size == .compact ? 6 : 8, height: size == .compact ? 6 : 8)

            VStack(alignment: .leading, spacing: 2) {
                Text(title)
                    .font(size == .compact ? AppTheme.Typography.label : AppTheme.Typography.bodyMedium)
                    .foregroundStyle(AppTheme.Colors.textPrimary)
                    .lineLimit(1)

                if let subtitle, size == .standard {
                    Text(subtitle)
                        .font(AppTheme.Typography.caption)
                        .foregroundStyle(AppTheme.Colors.textTertiary)
                        .lineLimit(1)
                }
            }

            Spacer(minLength: 8)

            trailing
        }
        .padding(.horizontal, size == .compact ? 14 : 16)
        .frame(maxWidth: .infinity)
        .frame(height: size.height)
        .background(AppTheme.Colors.surface, in: RoundedRectangle(cornerRadius: AppTheme.Metrics.smallCardRadius, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: AppTheme.Metrics.smallCardRadius, style: .continuous)
                .stroke(AppTheme.Colors.borderSoft, lineWidth: 1)
        )
    }
}

extension AppInfoBar where Trailing == EmptyView {
    init(
        title: String,
        subtitle: String? = nil,
        size: Size = .standard,
        tone: AppBadge.Tone = .muted
    ) {
        self.init(title: title, subtitle: subtitle, size: size, tone: tone) {
            EmptyView()
        }
    }
}

struct AppPill: View {
    let title: String
    var tone: AppBadge.Tone = .muted

    var body: some View {
        Text(title)
            .font(AppTheme.Typography.label)
            .foregroundStyle(tone.foreground)
            .lineLimit(1)
            .padding(.horizontal, 12)
            .frame(height: AppTheme.Metrics.tagHeight)
            .background(tone.background, in: Capsule())
    }
}

struct AppBottomTabBar: View {
    @EnvironmentObject private var dependencies: AppDependencies
    @EnvironmentObject private var preferencesStore: AppPreferencesStore
    @EnvironmentObject private var router: AppRouter
    @Binding var selectedTab: AppTab
    @Namespace private var liquidGlassNamespace

    private let items: [(tab: AppTab, title: String, icon: String, selectedIcon: String)] = [
        (.today, "今天", "house", "house.fill"),
        (.calendar, "日历", "calendar", "calendar.circle.fill"),
        (.profile, "我的", "person", "person.fill")
    ]

    var body: some View {
        HStack(spacing: 6) {
            tabItem(items[0])
            tabItem(items[1])
            assistantItem
            tabItem(items[2])
        }
        .padding(.horizontal, 8)
        .frame(maxWidth: .infinity)
        .frame(height: AppTheme.Metrics.bottomNavHeight)
        .background(
            ZStack {
                RoundedRectangle(cornerRadius: AppTheme.Metrics.tabBarRadius, style: .continuous)
                    .fill(.ultraThinMaterial)

                RoundedRectangle(cornerRadius: AppTheme.Metrics.tabBarRadius, style: .continuous)
                    .fill(AppTheme.Colors.surface.opacity(0.72))

                RoundedRectangle(cornerRadius: AppTheme.Metrics.tabBarRadius, style: .continuous)
                    .strokeBorder(.white.opacity(0.24), lineWidth: 0.8)
            }
        )
        .overlay(
            RoundedRectangle(cornerRadius: AppTheme.Metrics.tabBarRadius, style: .continuous)
                .stroke(AppTheme.Colors.borderSoft.opacity(0.8), lineWidth: 0.8)
        )
        .shadow(color: AppTheme.Colors.shadow.opacity(0.07), radius: 12, x: 0, y: 6)
        .shadow(color: .white.opacity(0.05), radius: 4, x: 0, y: -1)
        .padding(.horizontal, AppTheme.Metrics.pagePadding)
        .padding(.bottom, 10)
    }

    private var assistantItem: some View {
        let isSelected = router.presentedSheet == .textAssistant

        return Button {
            withAnimation(.easeOut(duration: 0.22)) {
                if canUseTextAssistant {
                    router.showTextAssistant()
                } else {
                    router.showMembershipPaywall(source: "bottom_text_assistant")
                }
            }
        } label: {
            VStack(spacing: 4) {
                ZStack {
                    if isSelected {
                        Capsule(style: .continuous)
                            .fill(AppTheme.Colors.surfaceSoft)
                            .overlay(
                                Capsule(style: .continuous)
                                    .stroke(AppTheme.Colors.borderSoft, lineWidth: 0.8)
                            )
                            .matchedGeometryEffect(id: "liquid-glass-highlight", in: liquidGlassNamespace)
                    }

                    Image("CatTabIcon")
                        .renderingMode(.template)
                        .resizable()
                        .scaledToFit()
                        .frame(width: isSelected ? 21 : 20, height: isSelected ? 21 : 20)
                        .scaleEffect(isSelected ? 1.03 : 1)
                }
                .frame(width: 56, height: 28)

                Text("助手")
                    .font(.system(size: 11, weight: isSelected ? .semibold : .medium))
                    .scaleEffect(isSelected ? 1.02 : 1)
            }
            .foregroundStyle(isSelected ? AppTheme.Colors.textPrimary : AppTheme.Colors.textTertiary)
            .frame(maxWidth: .infinity)
            .frame(height: 52)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel("打开小日历助手")
    }

    private var membershipSnapshot: MembershipAccessSnapshot {
        preferencesStore.currentMembershipSnapshot(
            now: dependencies.currentDate,
            accessService: dependencies.membershipAccessService
        )
    }

    private var canUseTextAssistant: Bool {
        dependencies.membershipAccessService.canUseTextAssistant(snapshot: membershipSnapshot)
    }

    private func tabItem(_ item: (tab: AppTab, title: String, icon: String, selectedIcon: String)) -> some View {
        let isSelected = selectedTab == item.tab && router.presentedSheet != .textAssistant

        return Button {
            withAnimation(.easeOut(duration: 0.22)) {
                selectedTab = item.tab
            }
        } label: {
            VStack(spacing: 4) {
                ZStack {
                    if isSelected {
                        Capsule(style: .continuous)
                            .fill(AppTheme.Colors.surfaceSoft)
                            .overlay(
                                Capsule(style: .continuous)
                                    .stroke(AppTheme.Colors.borderSoft, lineWidth: 0.8)
                            )
                            .matchedGeometryEffect(id: "liquid-glass-highlight", in: liquidGlassNamespace)
                    }

                    Image(systemName: isSelected ? item.selectedIcon : item.icon)
                        .font(.system(size: isSelected ? 18 : 17, weight: isSelected ? .semibold : .medium))
                        .scaleEffect(isSelected ? 1.03 : 1)
                }
                .frame(width: 56, height: 28)

                Text(item.title)
                    .font(.system(size: 11, weight: isSelected ? .semibold : .medium))
                    .scaleEffect(isSelected ? 1.02 : 1)
            }
            .foregroundStyle(isSelected ? AppTheme.Colors.textPrimary : AppTheme.Colors.textTertiary)
            .frame(maxWidth: .infinity)
            .frame(height: 52)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }
}

struct MiniTornPage: View {
    let month: String
    let day: String
    let title: String

    var body: some View {
        VStack(spacing: 4) {
            Text(month)
                .font(.system(size: 10, weight: .medium))
                .foregroundStyle(AppTheme.Colors.textTertiary)

            Text(day)
                .font(.system(size: 24, weight: .bold))
                .foregroundStyle(AppTheme.Colors.textPrimary)

            Text(title)
                .font(.system(size: 10, weight: .regular))
                .foregroundStyle(AppTheme.Colors.textSecondary)
                .lineLimit(1)
        }
        .frame(width: 58, height: 80)
        .background(AppTheme.Colors.surface, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
        .overlay(alignment: .topTrailing) {
            TornCorner(size: 18, color: AppTheme.Colors.surfaceSoft)
        }
        .overlay(
            RoundedRectangle(cornerRadius: 14, style: .continuous)
                .stroke(AppTheme.Colors.borderSoft, lineWidth: 1)
        )
    }
}

struct TornCorner: View {
    let size: CGFloat
    let color: Color

    var body: some View {
        ZStack {
            Path { path in
                path.move(to: CGPoint(x: size * 0.24, y: 0))
                path.addLine(to: CGPoint(x: size, y: 0))
                path.addLine(to: CGPoint(x: size, y: size))
                path.addQuadCurve(
                    to: CGPoint(x: size * 0.24, y: 0),
                    control: CGPoint(x: size * 0.62, y: size * 0.58)
                )
                path.closeSubpath()
            }
            .fill(
                LinearGradient(
                    colors: [
                        AppTheme.Colors.surface,
                        color
                    ],
                    startPoint: .topLeading,
                    endPoint: .bottomTrailing
                )
            )

            Path { path in
                path.move(to: CGPoint(x: size * 0.24, y: 0))
                path.addQuadCurve(
                    to: CGPoint(x: size, y: size),
                    control: CGPoint(x: size * 0.60, y: size * 0.58)
                )
            }
            .stroke(AppTheme.Colors.borderSoft, lineWidth: 1)
        }
        .frame(width: size, height: size)
    }
}

struct ThemeBellIcon: View {
    var dotColor: Color = AppTheme.Colors.primary

    var body: some View {
        ZStack(alignment: .topTrailing) {
            Image(systemName: "bell")
                .font(.system(size: 18, weight: .medium))
                .foregroundStyle(AppTheme.Colors.textPrimary)

            Circle()
                .fill(dotColor)
                .frame(width: 6, height: 6)
                .offset(x: 1, y: -1)
        }
        .frame(width: 32, height: 32)
    }
}

struct ThemePaperclipIcon: View {
    var body: some View {
        Image(systemName: "paperclip")
            .font(.system(size: 18, weight: .medium))
            .foregroundStyle(AppTheme.Colors.primaryLight)
    }
}

struct ProfileLeafAvatar: View {
    var body: some View {
        ZStack {
            Circle()
                .fill(AppTheme.Colors.surfaceMuted)

            Image(systemName: "person.fill")
                .font(.system(size: 20, weight: .medium))
                .foregroundStyle(AppTheme.Colors.textTertiary)
        }
    }
}

struct FloatingCloud: View {
    var body: some View {
        Capsule(style: .continuous)
            .fill(AppTheme.Colors.surfaceSoft)
            .frame(width: 40, height: 16)
    }
}

struct Triangle: Shape {
    func path(in rect: CGRect) -> Path {
        var path = Path()
        path.move(to: CGPoint(x: rect.midX, y: rect.minY))
        path.addLine(to: CGPoint(x: rect.maxX, y: rect.maxY))
        path.addLine(to: CGPoint(x: rect.minX, y: rect.maxY))
        path.closeSubpath()
        return path
    }
}

struct MountainFooter: View {
    var body: some View {
        Rectangle()
            .fill(
                LinearGradient(
                    colors: [
                        AppTheme.Colors.primaryLight.opacity(0.48),
                        AppTheme.Colors.surfaceSoft
                    ],
                    startPoint: .top,
                    endPoint: .bottom
                )
            )
            .frame(height: 24)
    }
}

struct LavenderSprig: View {
    var body: some View {
        Image(systemName: "quote.opening")
            .font(.system(size: 20, weight: .light))
            .foregroundStyle(AppTheme.Colors.textTertiary.opacity(0.7))
    }
}
