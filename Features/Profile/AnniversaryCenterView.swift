import SwiftData
import SwiftUI

struct AnniversaryCenterView: View {
    @Environment(\.dismiss) private var dismiss

    @Query(sort: \Anniversary.targetDate) private var anniversaries: [Anniversary]

    private let calendar = Calendar.appGregorian

    var body: some View {
        NavigationStack {
            AppScaffold {
                AppSectionHeader(
                    "纪念日",
                    subtitle: anniversaries.isEmpty
                        ? "还没有添加纪念日。"
                        : "先保留最重要的几件事，日历会替你持续提醒。"
                ) {
                    AppBadge("\(anniversaries.count) 个", tone: .muted, icon: "calendar")
                }

                if anniversaries.isEmpty {
                    emptyState
                } else {
                    VStack(spacing: 10) {
                        ForEach(anniversaries) { anniversary in
                            anniversaryCard(anniversary)
                        }
                    }
                }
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
        }
    }

    private var emptyState: some View {
        AppSurfaceCard {
            Text("后续可以在这里新增、置顶和整理纪念日。当前先把浏览入口接通。")
                .font(.subheadline)
                .foregroundStyle(AppTheme.Colors.secondaryText)
        }
    }

    private func anniversaryCard(_ anniversary: Anniversary) -> some View {
        let delta = dayDelta(to: anniversary.targetDate)

        return AppSurfaceCard(background: AppTheme.Colors.card, padding: 16) {
            HStack(alignment: .top, spacing: 14) {
                Image(systemName: anniversary.isPinned ? "pin.fill" : "calendar")
                    .font(.system(size: 16, weight: .semibold))
                    .foregroundStyle(AppTheme.Colors.primary)
                    .frame(width: 30, height: 30)
                    .background(AppTheme.Colors.primary.opacity(0.10), in: Circle())

                VStack(alignment: .leading, spacing: 6) {
                    Text(anniversary.title)
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(AppTheme.Colors.ink)

                    Text(AppDateFormatting.yearMonthDay.string(from: anniversary.targetDate))
                        .font(.caption)
                        .foregroundStyle(AppTheme.Colors.secondaryText)
                }

                Spacer(minLength: 12)

                Text(delta >= 0 ? "还有 \(delta) 天" : "已过去 \(abs(delta)) 天")
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(AppTheme.Colors.secondaryText)
            }
        }
    }

    private func dayDelta(to targetDate: Date) -> Int {
        calendar.dateComponents(
            [.day],
            from: calendar.startOfDay(for: .now),
            to: calendar.startOfDay(for: targetDate)
        ).day ?? 0
    }
}
