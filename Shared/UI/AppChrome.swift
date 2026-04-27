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

struct AppBottomTabBar: View {
    @Binding var selectedTab: AppTab
    @Namespace private var liquidGlassNamespace

    private let items: [(tab: AppTab, title: String, icon: String, selectedIcon: String)] = [
        (.today, "今天", "house", "house.fill"),
        (.calendar, "日历", "calendar", "calendar.circle.fill"),
        (.profile, "我的", "person", "person.fill")
    ]

    var body: some View {
        HStack(spacing: 6) {
            ForEach(items, id: \.0) { item in
                tabItem(item)
            }
        }
        .padding(.horizontal, 8)
        .padding(.vertical, 8)
        .background(
            ZStack {
                RoundedRectangle(cornerRadius: AppTheme.Metrics.tabBarRadius, style: .continuous)
                    .fill(.thinMaterial)

                RoundedRectangle(cornerRadius: AppTheme.Metrics.tabBarRadius, style: .continuous)
                    .fill(
                        LinearGradient(
                            colors: [
                                AppTheme.Colors.surface.opacity(0.52),
                                AppTheme.Colors.surfaceSoft.opacity(0.24)
                            ],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        )
                    )

                RoundedRectangle(cornerRadius: AppTheme.Metrics.tabBarRadius, style: .continuous)
                    .strokeBorder(.white.opacity(0.28), lineWidth: 0.8)
            }
        )
        .overlay(
            RoundedRectangle(cornerRadius: AppTheme.Metrics.tabBarRadius, style: .continuous)
                .stroke(AppTheme.Colors.borderSoft.opacity(0.8), lineWidth: 0.8)
        )
        .shadow(color: AppTheme.Colors.shadow.opacity(0.10), radius: 14, x: 0, y: 6)
        .shadow(color: .white.opacity(0.08), radius: 5, x: 0, y: -1)
        .padding(.horizontal, AppTheme.Metrics.pagePadding)
        .padding(.bottom, 10)
    }

    private func tabItem(_ item: (tab: AppTab, title: String, icon: String, selectedIcon: String)) -> some View {
        let isSelected = selectedTab == item.tab

        return Button {
            withAnimation(.easeOut(duration: 0.22)) {
                selectedTab = item.tab
            }
        } label: {
            VStack(spacing: 4) {
                ZStack {
                    if isSelected {
                        RoundedRectangle(cornerRadius: 20, style: .continuous)
                            .fill(.thinMaterial)
                            .overlay(
                                RoundedRectangle(cornerRadius: 20, style: .continuous)
                                    .fill(
                                        LinearGradient(
                                            colors: [
                                                .white.opacity(0.18),
                                                AppTheme.Colors.surface.opacity(0.08)
                                            ],
                                            startPoint: .topLeading,
                                            endPoint: .bottomTrailing
                                        )
                                    )
                            )
                            .overlay(
                                RoundedRectangle(cornerRadius: 20, style: .continuous)
                                    .stroke(.white.opacity(0.24), lineWidth: 0.8)
                            )
                            .shadow(color: AppTheme.Colors.shadow.opacity(0.06), radius: 7, x: 0, y: 3)
                            .matchedGeometryEffect(id: "liquid-glass-highlight", in: liquidGlassNamespace)
                    }

                    Image(systemName: isSelected ? item.selectedIcon : item.icon)
                        .font(.system(size: isSelected ? 18 : 17, weight: isSelected ? .semibold : .medium))
                        .scaleEffect(isSelected ? 1.03 : 1)
                }
                .frame(height: 38)

                Text(item.title)
                    .font(.system(size: 11, weight: isSelected ? .semibold : .medium))
                    .scaleEffect(isSelected ? 1.02 : 1)
            }
            .foregroundStyle(isSelected ? AppTheme.Colors.textPrimary : AppTheme.Colors.textTertiary)
            .frame(maxWidth: .infinity)
            .frame(height: 56)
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
