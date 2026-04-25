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
        case completed
        case pending
        case today
        case future
    }

    @EnvironmentObject private var dependencies: AppDependencies

    @Query private var states: [UserCalendarState]
    @Query(sort: \CalendarBook.sortOrder) private var books: [CalendarBook]
    @Query(sort: \TearPageRecord.date, order: .forward) private var tearRecords: [TearPageRecord]

    @State private var displayMode: DisplayMode = .month
    @State private var displayedMonthDate: Date = Calendar.appGregorian.startOfDay(for: .now)
    @State private var selectedDate: Date = Calendar.appGregorian.startOfDay(for: .now)

    private let calendar = Calendar.appGregorian
    private let browseService = CalendarBrowseService(calendar: .appGregorian)

    private var snapshot: CalendarDashboardSnapshot {
        dependencies.stateQueryService.makeSnapshot(
            currentDate: dependencies.dateProvider.now(),
            state: states.first,
            books: books
        )
    }

    private var currentDate: Date {
        calendar.startOfDay(for: snapshot.currentDate)
    }

    private var displayedMonthAnchor: Date {
        browseService.startOfMonth(for: displayedMonthDate)
    }

    private var completedDayKeys: Set<String> {
        Set(tearRecords.map(\.dayKey))
    }

    private var monthGrid: [Date?] {
        browseService.monthGrid(for: displayedMonthAnchor)
    }

    private var selectedDayContent: DayContent {
        dependencies.dayContentService.makeContent(for: selectedDate)
    }

    var body: some View {
        AppScaffold {
            header
            displayModePicker

            if displayMode == .month {
                monthBoard
                selectedInfoCard
            } else {
                yearBoard
            }
        }
        .task {
            displayedMonthDate = browseService.startOfMonth(for: currentDate)
            selectedDate = currentDate
        }
    }

    private var header: some View {
        HStack(alignment: .top) {
            Text("日历")
                .font(AppTheme.Typography.pageTitle)
                .foregroundStyle(AppTheme.Colors.textPrimary)

            Spacer(minLength: 12)

            Button {
                displayedMonthDate = browseService.startOfMonth(for: currentDate)
                selectedDate = currentDate
                displayMode = .month
            } label: {
                Text("今天")
                    .font(AppTheme.Typography.sectionTitle)
                    .foregroundStyle(AppTheme.Colors.textSecondary)
                    .padding(.horizontal, 12)
                    .frame(height: 32)
                    .background(AppTheme.Colors.surface, in: Capsule())
                    .overlay(
                        Capsule()
                            .stroke(AppTheme.Colors.borderSoft.opacity(1.2), lineWidth: 1)
                    )
            }
            .buttonStyle(.plain)
        }
    }

    private var displayModePicker: some View {
        HStack(spacing: 0) {
            ForEach(DisplayMode.allCases) { mode in
                let isSelected = displayMode == mode

                Button {
                    withAnimation(.easeInOut(duration: 0.18)) {
                        displayMode = mode
                    }
                } label: {
                    Text(mode.rawValue)
                        .font(AppTheme.Typography.sectionTitle)
                        .foregroundStyle(isSelected ? AppTheme.Colors.primary : AppTheme.Colors.textSecondary)
                        .frame(maxWidth: .infinity)
                        .frame(height: 30)
                        .background(
                            RoundedRectangle(cornerRadius: 15, style: .continuous)
                                .fill(isSelected ? AppTheme.Colors.surface : .clear)
                                .shadow(
                                    color: AppTheme.Colors.shadow.opacity(isSelected ? 0.55 : 0),
                                    radius: 12,
                                    x: 0,
                                    y: 4
                                )
                        )
                }
                .buttonStyle(.plain)
            }
        }
        .padding(3)
        .background(AppTheme.Colors.surfaceMuted, in: RoundedRectangle(cornerRadius: 18, style: .continuous))
    }

    private var monthBoard: some View {
        AppSurfaceCard(
            background: AppTheme.Colors.surface,
            radius: AppTheme.Metrics.mainCardRadius,
            padding: 22,
            shadowOpacity: 0.9,
            shadowRadius: 32,
            shadowYOffset: 12
        ) {
            VStack(spacing: 0) {
                HStack {
                    Button {
                        let previousMonth = browseService.shiftMonth(displayedMonthAnchor, by: -1)
                        displayedMonthDate = previousMonth
                        selectedDate = previousMonth
                    } label: {
                        AppIconButton(systemName: "chevron.left")
                    }
                    .buttonStyle(.plain)

                    Spacer()

                    Text(monthTitle(for: displayedMonthAnchor))
                        .font(.system(size: 18, weight: .semibold))
                        .foregroundStyle(AppTheme.Colors.textPrimary)

                    Spacer()

                    Button {
                        let nextMonth = browseService.shiftMonth(displayedMonthAnchor, by: 1)
                        displayedMonthDate = nextMonth
                        selectedDate = nextMonth
                    } label: {
                        AppIconButton(systemName: "chevron.right")
                    }
                    .buttonStyle(.plain)
                }

                HStack {
                    ForEach(["日", "一", "二", "三", "四", "五", "六"], id: \.self) { symbol in
                        Text(symbol)
                            .font(AppTheme.Typography.label)
                            .foregroundStyle(AppTheme.Colors.textTertiary)
                            .frame(maxWidth: .infinity)
                    }
                }
                .padding(.top, 20)
                .padding(.bottom, 12)

                LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 0), count: 7), spacing: 8) {
                    ForEach(Array(monthGrid.enumerated()), id: \.offset) { _, date in
                        if let date {
                            dayCell(for: date)
                        } else {
                            Color.clear
                                .frame(height: 36)
                        }
                    }
                }
            }
        }
    }

    private func dayCell(for date: Date) -> some View {
        let status = status(for: date)
        let isSelected = calendar.isDate(date, inSameDayAs: selectedDate)
        let isToday = calendar.isDate(date, inSameDayAs: currentDate)
        let day = calendar.component(.day, from: date)

        return Button {
            selectedDate = date
        } label: {
            VStack(spacing: 3) {
                Text("\(day)")
                    .font(.system(size: 15, weight: isToday ? .medium : .regular))
                    .foregroundStyle(dayTextColor(for: status, isSelected: isSelected))
                    .frame(width: 32, height: 32)
                    .background(dayBackground(for: status, isSelected: isSelected))

                if status == .completed {
                    Circle()
                        .fill(AppTheme.Colors.primary)
                        .frame(width: 4, height: 4)
                } else {
                    Color.clear
                        .frame(width: 4, height: 4)
                }
            }
            .frame(maxWidth: .infinity)
            .frame(height: 44)
            .opacity(status == .future ? 0.45 : 1)
        }
        .buttonStyle(.plain)
    }

    @ViewBuilder
    private func dayBackground(for status: DayStatus, isSelected: Bool) -> some View {
        if status == .today && isSelected == false {
            Circle()
                .fill(AppTheme.Colors.primary)
        } else if isSelected {
            Circle()
                .fill(AppTheme.Colors.primarySoft)
                .overlay(
                    Circle()
                        .stroke(AppTheme.Colors.primary, lineWidth: 1.5)
                )
        } else {
            Color.clear
        }
    }

    private func dayTextColor(for status: DayStatus, isSelected: Bool) -> Color {
        if status == .today && isSelected == false {
            return .white
        }

        if isSelected {
            return AppTheme.Colors.primary
        }

        return status == .future ? AppTheme.Colors.textTertiary : AppTheme.Colors.textSecondary
    }

    private var selectedInfoCard: some View {
        let selectedStatus = status(for: selectedDate)

        return VStack(alignment: .leading, spacing: 14) {
            HStack(alignment: .top) {
                VStack(alignment: .leading, spacing: 4) {
                    Text(selectedDateTitle)
                        .font(AppTheme.Typography.cardTitle)
                        .foregroundStyle(AppTheme.Colors.textPrimary)

                    Text("\(selectedDayContent.lunarText)  \(selectedDayContent.specialMoment.title)")
                        .font(AppTheme.Typography.caption)
                        .foregroundStyle(AppTheme.Colors.textTertiary)
                }

                Spacer(minLength: 12)

                AppBadge(statusText(for: selectedStatus), tone: .info)
            }

            HStack(spacing: 10) {
                ForEach(Array(infoTags.prefix(5).enumerated()), id: \.offset) { _, tag in
                    HStack(spacing: 4) {
                        Circle()
                            .fill(tag.color)
                            .frame(width: 12, height: 12)

                        Text(tag.title)
                            .font(.system(size: 12, weight: .medium))
                            .foregroundStyle(AppTheme.Colors.textSecondary)
                    }
                }
            }
        }
        .padding(18)
        .background(AppTheme.Colors.surface, in: RoundedRectangle(cornerRadius: AppTheme.Metrics.cardRadius, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: AppTheme.Metrics.cardRadius, style: .continuous)
                .stroke(AppTheme.Colors.borderSoft, lineWidth: 1)
        )
        .shadow(color: AppTheme.Colors.shadow.opacity(0.65), radius: 24, x: 0, y: 10)
    }

    private var yearBoard: some View {
        LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 12), count: 3), spacing: 12) {
            ForEach(browseService.monthsInYear(containing: displayedMonthAnchor), id: \.self) { month in
                yearMonthCard(month)
            }
        }
    }

    private func yearMonthCard(_ month: Date) -> some View {
        let isSelected = calendar.isDate(month, equalTo: displayedMonthAnchor, toGranularity: .month)
        let miniGrid = browseService.monthGrid(for: month)

        return Button {
            displayedMonthDate = month
            selectedDate = month
            displayMode = .month
        } label: {
            VStack(alignment: .leading, spacing: 8) {
                Text(monthShortTitle(for: month))
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundStyle(AppTheme.Colors.textPrimary)

                LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 1), count: 7), spacing: 2) {
                    ForEach(Array(miniGrid.enumerated()), id: \.offset) { _, date in
                        if let date {
                            Text("\(calendar.component(.day, from: date))")
                                .font(.system(size: 6.5, weight: .regular))
                                .foregroundStyle(calendar.isDate(date, inSameDayAs: currentDate) ? AppTheme.Colors.primary : AppTheme.Colors.textSecondary)
                                .frame(maxWidth: .infinity)
                        } else {
                            Color.clear
                                .frame(height: 6)
                        }
                    }
                }
            }
            .padding(12)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(
                RoundedRectangle(cornerRadius: 18, style: .continuous)
                    .fill(isSelected ? AppTheme.Colors.primarySoft.opacity(0.6) : AppTheme.Colors.surface)
            )
            .overlay(
                RoundedRectangle(cornerRadius: 18, style: .continuous)
                    .stroke(isSelected ? AppTheme.Colors.primary : AppTheme.Colors.borderSoft.opacity(1.2), lineWidth: isSelected ? 1.5 : 1)
            )
        }
        .buttonStyle(.plain)
    }

    private func status(for date: Date) -> DayStatus {
        let normalizedDate = calendar.startOfDay(for: date)

        if normalizedDate > currentDate {
            return .future
        }

        if calendar.isDate(normalizedDate, inSameDayAs: currentDate), snapshot.isTodayCompleted == false {
            return .today
        }

        let dayKey = CalendarDay.dayKey(for: normalizedDate, calendar: calendar)
        if completedDayKeys.contains(dayKey) {
            return .completed
        }

        if let lastTearOffDate = snapshot.lastTearOffDate, normalizedDate <= lastTearOffDate {
            return .completed
        }

        if normalizedDate >= snapshot.trackingStartDate {
            return .pending
        }

        return .inactive
    }

    private func monthTitle(for date: Date) -> String {
        let components = calendar.dateComponents([.year, .month], from: date)
        return String(format: "%04d年%d月", components.year ?? 0, components.month ?? 0)
    }

    private func monthShortTitle(for date: Date) -> String {
        "\(calendar.component(.month, from: date))月"
    }

    private var selectedDateTitle: String {
        let weekday = AppDateFormatting.weekday.string(from: selectedDate)
        let components = calendar.dateComponents([.month, .day], from: selectedDate)
        return "\(components.month ?? 0)月\(components.day ?? 0)日  \(weekday)"
    }

    private func statusText(for status: DayStatus) -> String {
        switch status {
        case .completed:
            return "已撕"
        case .pending:
            return "待撕"
        case .today:
            return "今天"
        case .future:
            return "未来"
        case .inactive:
            return "未开始"
        }
    }

    private var infoTags: [(title: String, color: Color)] {
        [
            (splitAlmanac(selectedDayContent.almanac.good).first ?? "整理", AppTheme.Colors.success),
            (splitAlmanac(selectedDayContent.almanac.good).dropFirst().first ?? "记录", AppTheme.Colors.success),
            (splitAlmanac(selectedDayContent.almanac.avoid).first ?? "拖延", AppTheme.Colors.warning)
        ]
    }

    private func splitAlmanac(_ text: String) -> [String] {
        let parts = text
            .replacingOccurrences(of: "、", with: " ")
            .replacingOccurrences(of: "，", with: " ")
            .replacingOccurrences(of: ",", with: " ")
            .split(separator: " ")
            .map(String.init)
            .filter { $0.isEmpty == false }

        return parts.isEmpty ? [text] : parts
    }
}
