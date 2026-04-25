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

    private let items: [(AppTab, String, String)] = [
        (.today, "今天", "house"),
        (.calendar, "日历", "calendar"),
        (.books, "日历本", "book.closed"),
        (.profile, "我的", "person")
    ]

    var body: some View {
        HStack(spacing: 0) {
            ForEach(items, id: \.0) { item in
                let isSelected = selectedTab == item.0

                Button {
                    selectedTab = item.0
                } label: {
                    VStack(spacing: 3) {
                        ZStack {
                            if isSelected {
                                Capsule(style: .continuous)
                                    .fill(AppTheme.Colors.primarySoft)
                                    .frame(width: 44, height: 40)
                            }

                            Image(systemName: isSelected ? "\(item.2).fill" : item.2)
                                .font(.system(size: 18, weight: .medium))
                        }
                        .frame(height: 40)

                        Text(item.1)
                            .font(AppTheme.Typography.tabLabel)
                    }
                    .foregroundStyle(isSelected ? AppTheme.Colors.primary : AppTheme.Colors.textTertiary)
                    .frame(maxWidth: .infinity)
                    .frame(height: 58)
                }
                .buttonStyle(.plain)
            }
        }
        .padding(.horizontal, 8)
        .padding(.top, 7)
        .padding(.bottom, 7)
        .background(
            ZStack {
                RoundedRectangle(cornerRadius: AppTheme.Metrics.tabBarRadius, style: .continuous)
                    .fill(.ultraThinMaterial)

                RoundedRectangle(cornerRadius: AppTheme.Metrics.tabBarRadius, style: .continuous)
                    .fill(AppTheme.Colors.surface.opacity(0.72))
            }
        )
        .overlay(
            RoundedRectangle(cornerRadius: AppTheme.Metrics.tabBarRadius, style: .continuous)
                .stroke(AppTheme.Colors.surface.opacity(0.60), lineWidth: 1)
        )
        .shadow(color: AppTheme.Colors.shadow.opacity(0.95), radius: 40, x: 0, y: 16)
        .padding(.horizontal, AppTheme.Metrics.pagePadding)
        .padding(.bottom, 14)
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
