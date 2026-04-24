import SwiftUI

struct PaperGrain: View {
    var opacity: Double = 0.12

    var body: some View {
        Canvas { context, size in
            for index in 0..<95 {
                let x = CGFloat((index * 37) % 100) / 100 * size.width
                let y = CGFloat((index * 61) % 100) / 100 * size.height
                let width = CGFloat(10 + (index % 11))
                let rect = CGRect(x: x, y: y, width: width, height: 0.45)
                context.fill(Path(roundedRect: rect, cornerRadius: 0.2), with: .color(AppTheme.Colors.ink.opacity(0.045)))
            }
        }
        .opacity(opacity)
        .allowsHitTesting(false)
    }
}

struct AppIconButton: View {
    let systemName: String
    var isFilled = false

    var body: some View {
        Image(systemName: systemName)
            .font(.system(size: 15, weight: .semibold))
            .foregroundStyle(isFilled ? AppTheme.Colors.card : AppTheme.Colors.ink)
            .frame(width: 34, height: 34)
            .background(isFilled ? AppTheme.Colors.ink : AppTheme.Colors.card, in: Circle())
            .overlay(
                Circle()
                    .stroke(AppTheme.Colors.outline.opacity(0.75), lineWidth: isFilled ? 0 : 1)
            )
    }
}

struct AppBottomTabBar: View {
    @Binding var selectedTab: AppTab

    private let items: [(AppTab, String, String)] = [
        (.today, "今天", "calendar.day.timeline.left"),
        (.calendar, "日历", "calendar"),
        (.books, "日历本", "book"),
        (.profile, "我的", "person.circle")
    ]

    var body: some View {
        HStack(spacing: 0) {
            ForEach(items, id: \.0) { item in
                Button {
                    selectedTab = item.0
                } label: {
                    VStack(spacing: 5) {
                        Image(systemName: item.2)
                            .font(.system(size: 19, weight: selectedTab == item.0 ? .bold : .medium))
                            .symbolVariant(selectedTab == item.0 ? .fill : .none)

                        Text(item.1)
                            .font(.caption2.weight(selectedTab == item.0 ? .semibold : .regular))
                    }
                    .foregroundStyle(selectedTab == item.0 ? AppTheme.Colors.primary : AppTheme.Colors.secondaryText)
                    .frame(maxWidth: .infinity)
                    .frame(height: 62)
                }
                .buttonStyle(.plain)
            }
        }
        .padding(.horizontal, 10)
        .padding(.top, 8)
        .padding(.bottom, 10)
        .background(
            UnevenRoundedRectangle(topLeadingRadius: 24, bottomLeadingRadius: 0, bottomTrailingRadius: 0, topTrailingRadius: 24, style: .continuous)
                .fill(AppTheme.Colors.card.opacity(0.96))
                .shadow(color: AppTheme.Colors.shadow.opacity(0.42), radius: 24, x: 0, y: -10)
        )
        .overlay(alignment: .top) {
            Rectangle()
                .fill(AppTheme.Colors.outline.opacity(0.50))
                .frame(height: 1)
        }
    }
}

struct MiniTornPage: View {
    let month: String
    let day: String
    let title: String

    var body: some View {
        VStack(spacing: 5) {
            Text(month)
                .font(.caption2.weight(.semibold))
                .foregroundStyle(AppTheme.Colors.secondaryText)
            Text(day)
                .font(AppTheme.Typography.display(26, weight: .semibold))
                .foregroundStyle(AppTheme.Colors.ink)
            Text(title)
                .font(.caption2)
                .foregroundStyle(AppTheme.Colors.secondaryText)
                .lineLimit(1)
        }
        .frame(width: 58, height: 80)
        .background(AppTheme.Colors.paper, in: RoundedRectangle(cornerRadius: 8, style: .continuous))
        .overlay(alignment: .topTrailing) {
            TornCorner(size: 18, color: AppTheme.Colors.paperShadow.opacity(0.55))
                .padding(4)
        }
        .overlay(
            RoundedRectangle(cornerRadius: 8, style: .continuous)
                .stroke(AppTheme.Colors.outline.opacity(0.55), lineWidth: 1)
        )
        .shadow(color: AppTheme.Colors.shadow.opacity(0.26), radius: 10, x: 0, y: 7)
    }
}

struct TornCorner: View {
    let size: CGFloat
    let color: Color

    var body: some View {
        Path { path in
            path.move(to: CGPoint(x: 0, y: 0))
            path.addLine(to: CGPoint(x: size, y: 0))
            path.addLine(to: CGPoint(x: size, y: size))
            path.closeSubpath()
        }
        .fill(color)
        .frame(width: size, height: size)
    }
}
