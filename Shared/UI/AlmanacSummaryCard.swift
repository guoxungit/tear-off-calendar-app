import SwiftUI

struct AlmanacSummaryCard: View {
    let date: Date
    let dayContent: DayContent
    let calendar: Calendar
    let isUnlocked: Bool
    let lockedMessage: String
    let onLockedTap: () -> Void

    init(
        date: Date,
        dayContent: DayContent,
        calendar: Calendar = .appGregorian,
        isUnlocked: Bool,
        lockedMessage: String,
        onLockedTap: @escaping () -> Void
    ) {
        self.date = date
        self.dayContent = dayContent
        self.calendar = calendar
        self.isUnlocked = isUnlocked
        self.lockedMessage = lockedMessage
        self.onLockedTap = onLockedTap
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            HStack(spacing: 9) {
                Image(systemName: "rosette")
                    .font(.system(size: 14, weight: .semibold))
                    .foregroundStyle(Color(appHex: "#9A6A33") ?? AppTheme.Colors.warning)
                    .frame(width: 26, height: 26)
                    .background(
                        Circle()
                            .fill((Color(appHex: "#F7EFE3") ?? AppTheme.Colors.surfaceMuted).opacity(0.9))
                    )

                Text("今日黄历")
                    .font(.system(size: 20, weight: .semibold))
                    .foregroundStyle(Color(appHex: "#6B4525") ?? AppTheme.Colors.textPrimary)

                Spacer(minLength: 0)
            }

            if isUnlocked {
                unlockedContent
            } else {
                lockedContent
            }
        }
        .padding(20)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(AppTheme.Colors.surface, in: RoundedRectangle(cornerRadius: AppTheme.Metrics.innerCardRadius, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: AppTheme.Metrics.innerCardRadius, style: .continuous)
                .stroke(AppTheme.Colors.borderSoft, lineWidth: 1)
        )
        .shadow(color: AppTheme.Colors.shadow.opacity(0.42), radius: 16, x: 0, y: 8)
    }

    private var unlockedContent: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack(spacing: 8) {
                ForEach(almanacDateChips, id: \.self) { chip in
                    almanacMetaChip(chip)
                }

                Spacer(minLength: 0)

                ForEach(almanacConflictChips, id: \.self) { chip in
                    almanacMetaChip(chip, isWarning: true)
                }
            }

            HStack(alignment: .top, spacing: 12) {
                almanacListPanel(
                    marker: "宜",
                    markerColor: Color(appHex: "#2E8A5C") ?? AppTheme.Colors.success,
                    background: Color(appHex: "#F3FAF4") ?? AppTheme.Colors.accentGreen,
                    border: Color(appHex: "#DCEEE2") ?? AppTheme.Colors.borderSoft,
                    items: almanacGoodItems,
                    iconProvider: almanacGoodIcon
                )

                almanacListPanel(
                    marker: "忌",
                    markerColor: Color(appHex: "#B37820") ?? AppTheme.Colors.warning,
                    background: Color(appHex: "#FFF7EA") ?? AppTheme.Colors.surfaceSoft,
                    border: Color(appHex: "#F2E3C9") ?? AppTheme.Colors.borderSoft,
                    items: almanacAvoidItems,
                    iconProvider: almanacAvoidIcon
                )
            }
        }
    }

    private var lockedContent: some View {
        HStack(spacing: 8) {
            Image(systemName: "lock.fill")
                .font(.system(size: 12, weight: .medium))
                .foregroundStyle(AppTheme.Colors.textTertiary)

            Text(lockedMessage)
                .font(AppTheme.Typography.caption)
                .foregroundStyle(AppTheme.Colors.textTertiary)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .contentShape(Rectangle())
        .onTapGesture(perform: onLockedTap)
    }

    private func almanacMetaChip(_ title: String, isWarning: Bool = false) -> some View {
        Text(title)
            .font(.system(size: 13, weight: .semibold))
            .foregroundStyle(isWarning ? (Color(appHex: "#9F4F38") ?? AppTheme.Colors.warning) : (Color(appHex: "#6F533C") ?? AppTheme.Colors.textSecondary))
            .lineLimit(1)
            .minimumScaleFactor(0.82)
            .padding(.horizontal, 12)
            .frame(height: 30)
            .background(
                Capsule()
                    .fill(isWarning ? (Color(appHex: "#FBF1EC") ?? AppTheme.Colors.surfaceSoft) : (Color(appHex: "#F7F0E7") ?? AppTheme.Colors.surfaceMuted))
            )
    }

    private func almanacListPanel(
        marker: String,
        markerColor: Color,
        background: Color,
        border: Color,
        items: [String],
        iconProvider: @escaping (String) -> String
    ) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            ForEach(Array(items.enumerated()), id: \.element) { index, item in
                HStack(spacing: 10) {
                    if index == 0 {
                        Text(marker)
                            .font(.system(size: 15, weight: .bold))
                            .foregroundStyle(.white)
                            .frame(width: 28, height: 28)
                            .background(markerColor, in: Circle())
                    } else {
                        Image(systemName: iconProvider(item))
                            .font(.system(size: 14, weight: .medium))
                            .foregroundStyle(markerColor)
                            .frame(width: 28, height: 28)
                    }

                    Text(item)
                        .font(.system(size: 15, weight: .medium))
                        .foregroundStyle(markerColor)
                        .lineLimit(1)
                }
            }
        }
        .padding(14)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(background, in: RoundedRectangle(cornerRadius: 18, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 18, style: .continuous)
                .stroke(border, lineWidth: 1)
        )
    }

    private var almanacGoodItems: [String] {
        let items = splitAlmanac(dayContent.almanac.good, limit: 5)
        return normalizedAlmanacItems(items, fallback: ["祭祀", "祈福", "出行", "会友", "整理"])
    }

    private var almanacAvoidItems: [String] {
        let items = splitAlmanac(dayContent.almanac.avoid, limit: 5)
        return normalizedAlmanacItems(items, fallback: ["开仓", "动土", "争执", "远行", "熬夜"])
    }

    private var almanacDateChips: [String] {
        [
            dayContent.almanac.yearGanZhi.isEmpty ? nil : "\(dayContent.almanac.yearGanZhi)年",
            dayContent.almanac.monthGanZhi.isEmpty ? nil : "\(dayContent.almanac.monthGanZhi)月",
            dayContent.almanac.dayGanZhi.isEmpty ? nil : "\(dayContent.almanac.dayGanZhi)日"
        ].compactMap { $0 }
    }

    private var almanacConflictChips: [String] {
        [
            dayContent.almanac.conflict.isEmpty ? nil : "冲\(dayContent.almanac.conflict)",
            dayContent.almanac.sha.isEmpty ? nil : "煞\(dayContent.almanac.sha)"
        ].compactMap { $0 }
    }

    private func splitAlmanac(_ text: String, limit: Int) -> [String] {
        let parts = text
            .replacingOccurrences(of: "、", with: " ")
            .replacingOccurrences(of: "，", with: " ")
            .replacingOccurrences(of: ",", with: " ")
            .replacingOccurrences(of: "/", with: " ")
            .split(separator: " ")
            .map(String.init)
            .filter { $0.isEmpty == false }

        if parts.isEmpty {
            return [text]
        }

        return Array(parts.prefix(limit))
    }

    private func normalizedAlmanacItems(_ items: [String], fallback: [String]) -> [String] {
        var result = items.filter { $0.isEmpty == false }

        for item in fallback where result.contains(item) == false {
            result.append(item)
        }

        return Array(result.prefix(5))
    }

    private func almanacGoodIcon(for item: String) -> String {
        switch item {
        case "祭祀":
            return "seal"
        case "祈福":
            return "hands.sparkles"
        case "出行", "远行":
            return "figure.walk"
        case "会友":
            return "person.2"
        case "整理":
            return "rectangle.stack"
        default:
            return "sparkle"
        }
    }

    private func almanacAvoidIcon(for item: String) -> String {
        switch item {
        case "开仓":
            return "shippingbox"
        case "动土":
            return "hammer"
        case "争执":
            return "bubble.left.and.exclamationmark.bubble.right"
        case "远行":
            return "airplane"
        case "熬夜":
            return "moon"
        default:
            return "exclamationmark.triangle"
        }
    }
}
