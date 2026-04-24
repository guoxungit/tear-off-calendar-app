import SwiftData
import SwiftUI

struct CalendarRootView: View {
    private enum DisplayMode: String, CaseIterable, Identifiable {
        case month = "月视图"
        case year = "年视图"

        var id: String { rawValue }
    }

    private enum DayStatus {
        case inactive
        case torn
        case pending
        case today
        case future
    }

    @EnvironmentObject private var dependencies: AppDependencies

    @Query private var states: [UserCalendarState]
    @Query(sort: \CalendarBook.sortOrder) private var books: [CalendarBook]
    @Query(sort: \TearPageRecord.date, order: .forward) private var tearRecords: [TearPageRecord]
    @Query private var favorites: [FavoriteDay]

    @State private var displayMode: DisplayMode = .month

    private let calendar = Calendar.appGregorian
    private let weekdaySymbols = ["一", "二", "三", "四", "五", "六", "日"]

    private var snapshot: CalendarDashboardSnapshot {
        dependencies.stateQueryService.makeSnapshot(
            currentDate: dependencies.dateProvider.now(),
            state: states.first,
            books: books
        )
    }

    private var dayContent: DayContent {
        dependencies.dayContentService.makeContent(for: snapshot.currentDate)
    }

    private var currentMonthSummary: (completed: Int, total: Int, progress: Double, progressText: String) {
        monthSummary(for: calendar.component(.month, from: snapshot.currentDate))
    }

    private var completedDayKeys: Set<String> {
        Set(tearRecords.map(\.dayKey))
    }

    private var favoriteDayKeys: Set<String> {
        Set(favorites.map(\.dayKey))
    }

    private var monthGrid: [Date?] {
        guard let monthInterval = calendar.dateInterval(of: .month, for: snapshot.currentDate) else {
            return []
        }

        let monthStart = monthInterval.start
        let firstWeekday = calendar.component(.weekday, from: monthStart)
        let leadingBlanks = (firstWeekday + 5) % 7
        let dayCount = calendar.range(of: .day, in: .month, for: monthStart)?.count ?? 0

        var grid = Array<Date?>(repeating: nil, count: leadingBlanks)
        for offset in 0..<dayCount {
            if let date = calendar.date(byAdding: .day, value: offset, to: monthStart) {
                grid.append(date)
            }
        }

        while grid.count % 7 != 0 {
            grid.append(nil)
        }

        return grid
    }

    private var recentArchiveDates: [Date] {
        if tearRecords.isEmpty == false {
            return Array(tearRecords.map(\.date).suffix(3).reversed())
        }

        guard let lastTearOffDate = snapshot.lastTearOffDate else {
            return []
        }

        let availableCount = min(3, snapshot.completedPageCount)
        return (0..<availableCount).compactMap { offset in
            calendar.date(byAdding: .day, value: -offset, to: lastTearOffDate)
        }
    }

    var body: some View {
        AppScaffold {
            calendarHeader
            monthBoard
            calendarSummaryCard
        }
    }

    private var calendarHeader: some View {
        HStack(alignment: .center) {
            HStack(spacing: 6) {
                Text("日历")
                    .font(AppTheme.Typography.display(27, weight: .semibold))
                    .foregroundStyle(AppTheme.Colors.ink)

                Image(systemName: "chevron.down")
                    .font(.system(size: 11, weight: .semibold))
                    .foregroundStyle(AppTheme.Colors.ink)
            }

            Spacer()

            Button("今天") {
                displayMode = .month
            }
            .font(.subheadline.weight(.semibold))
            .foregroundStyle(AppTheme.Colors.primary)

            AppIconButton(systemName: "calendar")
        }
        .padding(.top, 2)
    }

    private var monthBoard: some View {
        VStack(spacing: 24) {
            HStack {
                AppIconButton(systemName: "chevron.left")
                    .scaleEffect(0.82)

                Spacer()

                Text(dayContent.monthYearText)
                    .font(AppTheme.Typography.display(18, weight: .medium))
                    .foregroundStyle(AppTheme.Colors.ink)

                Spacer()

                AppIconButton(systemName: "chevron.right")
                    .scaleEffect(0.82)
            }
            .padding(.horizontal, 8)

            HStack {
                ForEach(["日", "一", "二", "三", "四", "五", "六"], id: \.self) { symbol in
                    Text(symbol)
                        .font(.caption2.weight(.semibold))
                        .foregroundStyle(AppTheme.Colors.tertiaryText)
                        .frame(maxWidth: .infinity)
                }
            }

            LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 6), count: 7), spacing: 18) {
                ForEach(Array(monthGrid.enumerated()), id: \.offset) { _, date in
                    if let date {
                        dayCell(for: date)
                    } else {
                        Color.clear
                            .frame(height: 38)
                    }
                }
            }
        }
        .padding(.top, 16)
        .padding(.horizontal, 8)
    }

    private var calendarSummaryCard: some View {
        VStack(alignment: .leading, spacing: 16) {
            HStack(alignment: .top) {
                VStack(alignment: .leading, spacing: 4) {
                    HStack(spacing: 7) {
                        Circle()
                            .fill(AppTheme.Colors.primary)
                            .frame(width: 6, height: 6)

                        Text(dayContent.specialMoment.title)
                            .font(AppTheme.Typography.ui(16, weight: .semibold))
                            .foregroundStyle(AppTheme.Colors.ink)
                    }

                    Text(dayContent.specialMoment.kind.displayName)
                        .font(.caption2)
                        .foregroundStyle(AppTheme.Colors.tertiaryText)
                }

                Spacer()

                Text(dayContent.monthDayText)
                    .font(.subheadline)
                    .foregroundStyle(AppTheme.Colors.secondaryText)
            }

            Text(dayContent.specialMoment.detail)
                .font(.footnote)
                .foregroundStyle(AppTheme.Colors.secondaryText)

            Rectangle()
                .fill(AppTheme.Colors.outline.opacity(0.68))
                .frame(height: 1)

            HStack(spacing: 0) {
                statBlock(value: "\(currentMonthSummary.completed)", label: "本月已撕")
                dividerLine
                statBlock(value: "\(max(0, min(99, Int(Double(snapshot.completedPageCount) / 90.0 * 100))))%", label: "保存进度")
                dividerLine
                statBlock(value: "\(snapshot.pendingTearCount)", label: "待补撕", color: AppTheme.Colors.error)
            }
        }
        .padding(18)
        .background(AppTheme.Colors.card, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
        .overlay(PaperGrain(opacity: 0.20))
        .overlay(
            RoundedRectangle(cornerRadius: 14, style: .continuous)
                .stroke(AppTheme.Colors.outline.opacity(0.60), lineWidth: 1)
        )
        .shadow(color: AppTheme.Colors.shadow.opacity(0.25), radius: 18, x: 0, y: 12)
        .padding(.top, 18)
    }

    private var dividerLine: some View {
        Rectangle()
            .fill(AppTheme.Colors.outline.opacity(0.65))
            .frame(width: 1, height: 34)
    }

    private func statBlock(value: String, label: String, color: Color = AppTheme.Colors.ink) -> some View {
        VStack(spacing: 3) {
            Text(value)
                .font(AppTheme.Typography.display(21, weight: .semibold))
                .foregroundStyle(color)

            Text(label)
                .font(.caption2)
                .foregroundStyle(AppTheme.Colors.secondaryText)
                .lineLimit(1)
                .minimumScaleFactor(0.75)
        }
        .frame(maxWidth: .infinity)
    }

    private var monthCard: some View {
        AppSurfaceCard(background: AppTheme.Colors.paper) {
            VStack(alignment: .leading, spacing: 18) {
                HStack {
                    VStack(alignment: .leading, spacing: 4) {
                        Text(AppDateFormatting.monthTitle.string(from: snapshot.currentDate))
                            .font(AppTheme.Typography.display(32, weight: .bold))
                            .foregroundStyle(AppTheme.Colors.ink)

                        Text(AppDateFormatting.monthYear.string(from: snapshot.currentDate))
                            .font(.subheadline)
                            .foregroundStyle(AppTheme.Colors.secondaryText)
                    }

                    Spacer()

                    if snapshot.pendingTearCount > 1 {
                        AppBadge("补撕中", tone: .warning, icon: "calendar.badge.clock")
                    } else {
                        AppBadge("今天", tone: .brand, icon: "smallcircle.filled.circle")
                    }
                }

                HStack {
                    ForEach(weekdaySymbols, id: \.self) { symbol in
                        Text(symbol)
                            .font(.caption.weight(.semibold))
                            .foregroundStyle(AppTheme.Colors.tertiaryText)
                            .frame(maxWidth: .infinity)
                    }
                }

                LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 8), count: 7), spacing: 10) {
                    ForEach(Array(monthGrid.enumerated()), id: \.offset) { _, date in
                        if let date {
                            dayCell(for: date)
                        } else {
                            RoundedRectangle(cornerRadius: 14, style: .continuous)
                                .fill(Color.clear)
                                .frame(height: 50)
                        }
                    }
                }

                HStack(spacing: 10) {
                    legendDot(color: AppTheme.Colors.primary, label: "已撕")
                    legendDot(color: AppTheme.Colors.warning, label: "待撕")
                    legendDot(color: AppTheme.Colors.accentBlue, label: "今天")
                }
                .padding(.top, 2)
            }
        }
    }

    private var yearCard: some View {
        AppSurfaceCard(background: AppTheme.Colors.paper) {
            VStack(alignment: .leading, spacing: 18) {
                Text("全年翻页节奏")
                    .font(AppTheme.Typography.ui(22, weight: .bold))
                    .foregroundStyle(AppTheme.Colors.ink)

                LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 12) {
                    ForEach(1...12, id: \.self) { month in
                        let summary = monthSummary(for: month)

                        VStack(alignment: .leading, spacing: 10) {
                            HStack {
                                Text("\(month)月")
                                    .font(AppTheme.Typography.ui(18, weight: .semibold))
                                    .foregroundStyle(AppTheme.Colors.ink)

                                Spacer()

                                if calendar.component(.month, from: snapshot.currentDate) == month {
                                    AppBadge("当前", tone: .info)
                                }
                            }

                            Text("\(summary.completed) / \(summary.total) 页")
                                .font(.subheadline.weight(.medium))
                                .foregroundStyle(AppTheme.Colors.secondaryText)

                            ProgressView(value: summary.progress)
                                .tint(AppTheme.Colors.primary)

                            Text(summary.progressText)
                                .font(.caption)
                                .foregroundStyle(AppTheme.Colors.tertiaryText)
                        }
                        .padding(14)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .background(AppTheme.Colors.card, in: RoundedRectangle(cornerRadius: AppTheme.Metrics.compactRadius, style: .continuous))
                        .overlay(
                            RoundedRectangle(cornerRadius: AppTheme.Metrics.compactRadius, style: .continuous)
                                .stroke(AppTheme.Colors.outline, lineWidth: 1)
                        )
                    }
                }
            }
        }
    }

    private var archiveCard: some View {
        AppSurfaceCard {
            VStack(alignment: .leading, spacing: 16) {
                AppSectionHeader(
                    "最近归档",
                    subtitle: "翻过的每一天都会收进归档，收藏过的日子会留下一颗小记号。"
                ) {
                    AppBadge("归档入口", tone: .muted, icon: "tray.full")
                }

                if recentArchiveDates.isEmpty {
                    Text("你的第一张归档会从今天开始。完成撕页后，这里将显示最近翻过的历史页。")
                        .font(.subheadline)
                        .foregroundStyle(AppTheme.Colors.secondaryText)
                } else {
                    VStack(spacing: 10) {
                        ForEach(recentArchiveDates, id: \.self) { date in
                            HStack {
                                VStack(alignment: .leading, spacing: 4) {
                                    Text(AppDateFormatting.monthDay.string(from: date))
                                        .font(AppTheme.Typography.ui(18, weight: .semibold))
                                        .foregroundStyle(AppTheme.Colors.ink)

                                    Text(archiveSubtitle(for: date))
                                        .font(.footnote)
                                        .foregroundStyle(AppTheme.Colors.secondaryText)
                                }

                                Spacer()

                                if favoriteDayKeys.contains(CalendarDay.dayKey(for: date, calendar: calendar)) {
                                    AppBadge("已收藏", tone: .success, icon: "heart.fill")
                                } else {
                                    AppBadge("查看纸页", tone: .muted, icon: "chevron.right")
                                }
                            }
                            .padding(14)
                            .background(AppTheme.Colors.paper, in: RoundedRectangle(cornerRadius: AppTheme.Metrics.compactRadius, style: .continuous))
                        }
                    }
                }
            }
        }
    }

    private func summaryPill(title: String, value: String) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(title)
                .font(.caption)
                .foregroundStyle(AppTheme.Colors.card.opacity(0.64))
            Text(value)
                .font(AppTheme.Typography.ui(22, weight: .bold))
                .foregroundStyle(AppTheme.Colors.card)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(14)
        .background(AppTheme.Colors.card.opacity(0.10), in: RoundedRectangle(cornerRadius: AppTheme.Metrics.compactRadius, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: AppTheme.Metrics.compactRadius, style: .continuous)
                .stroke(AppTheme.Colors.card.opacity(0.14), lineWidth: 1)
        )
    }

    private func dayCell(for date: Date) -> some View {
        let status = status(for: date)
        let isFavorite = favoriteDayKeys.contains(CalendarDay.dayKey(for: date, calendar: calendar))
        let isCurrentDay = calendar.isDate(date, inSameDayAs: snapshot.currentDate)

        return VStack(spacing: 4) {
            ZStack(alignment: .topTrailing) {
                Text("\(calendar.component(.day, from: date))")
                    .font(AppTheme.Typography.display(17, weight: isCurrentDay ? .semibold : .regular))
                    .foregroundStyle(textColor(for: status))
                    .frame(width: 36, height: 30)
                    .background {
                        if status == .today {
                            Circle()
                                .stroke(AppTheme.Colors.primary, lineWidth: 1.8)
                                .frame(width: 34, height: 34)
                        }
                    }

                if isFavorite {
                    Circle()
                        .fill(AppTheme.Colors.primary)
                        .frame(width: 5, height: 5)
                        .offset(x: 2, y: 28)
                }
            }

            if status == .torn || status == .pending {
                TornCorner(size: 10, color: status == .pending ? AppTheme.Colors.outline : AppTheme.Colors.paperShadow.opacity(0.76))
                    .rotationEffect(.degrees(-18))
                    .shadow(color: AppTheme.Colors.shadow.opacity(0.18), radius: 4, x: 0, y: 2)
            } else {
                Color.clear
                    .frame(width: 10, height: 10)
            }
        }
        .frame(height: 44)
    }

    private func backgroundColor(for status: DayStatus) -> Color {
        switch status {
        case .inactive:
            AppTheme.Colors.card
        case .torn:
            AppTheme.Colors.card
        case .pending:
            AppTheme.Colors.warning.opacity(0.10)
        case .today:
            AppTheme.Colors.accentBlue.opacity(0.12)
        case .future:
            AppTheme.Colors.card.opacity(0.7)
        }
    }

    private func borderColor(for status: DayStatus) -> Color {
        switch status {
        case .inactive:
            AppTheme.Colors.outline.opacity(0.4)
        case .torn:
            AppTheme.Colors.primary.opacity(0.45)
        case .pending:
            AppTheme.Colors.warning.opacity(0.65)
        case .today:
            AppTheme.Colors.primary
        case .future:
            AppTheme.Colors.outline.opacity(0.35)
        }
    }

    private func textColor(for status: DayStatus) -> Color {
        switch status {
        case .future:
            AppTheme.Colors.tertiaryText
        default:
            AppTheme.Colors.ink
        }
    }

    private func legendDot(color: Color, label: String) -> some View {
        HStack(spacing: 6) {
            Circle()
                .fill(color)
                .frame(width: 8, height: 8)

            Text(label)
                .font(.caption)
                .foregroundStyle(AppTheme.Colors.secondaryText)
        }
    }

    private func status(for date: Date) -> DayStatus {
        let normalizedDate = calendar.startOfDay(for: date)
        let currentDate = calendar.startOfDay(for: snapshot.currentDate)

        if normalizedDate > currentDate {
            return .future
        }

        if calendar.isDate(normalizedDate, inSameDayAs: currentDate), snapshot.isTodayCompleted == false {
            return .today
        }

        let dayKey = CalendarDay.dayKey(for: normalizedDate, calendar: calendar)
        if completedDayKeys.contains(dayKey) {
            return .torn
        }

        if let lastTearOffDate = snapshot.lastTearOffDate, normalizedDate <= lastTearOffDate {
            return .torn
        }

        if normalizedDate >= snapshot.trackingStartDate {
            return .pending
        }

        return .inactive
    }

    private func monthSummary(for month: Int) -> (completed: Int, total: Int, progress: Double, progressText: String) {
        let year = calendar.component(.year, from: snapshot.currentDate)
        guard let monthDate = calendar.date(from: DateComponents(year: year, month: month, day: 1)),
              let dayRange = calendar.range(of: .day, in: .month, for: monthDate) else {
            return (0, 0, 0, "暂无记录")
        }

        let total = dayRange.count
        var completed = 0

        for day in dayRange {
            guard let date = calendar.date(from: DateComponents(year: year, month: month, day: day)) else {
                continue
            }

            let status = status(for: date)
            if status == .torn {
                completed += 1
            } else if calendar.isDate(date, inSameDayAs: snapshot.currentDate), snapshot.isTodayCompleted {
                completed += 1
            }
        }

        let progress = total == 0 ? 0 : Double(completed) / Double(total)
        return (
            completed,
            total,
            progress,
            progress > 0 ? "已完成 \(Int(progress * 100))%" : "等待第一张翻页"
        )
    }

    private func archiveSubtitle(for date: Date) -> String {
        if favoriteDayKeys.contains(CalendarDay.dayKey(for: date, calendar: calendar)) {
            return "这一天已被收藏，适合保留纸页与纪念。"
        }

        return "归档里会保留当天的信息、状态与一句话。"
    }
}
