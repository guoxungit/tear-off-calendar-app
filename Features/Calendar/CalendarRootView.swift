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

    private enum CalendarDayBadge: Equatable {
        case holiday(DayHolidayInfo)
        case workday
        case weekend
        case none
    }

    /// 月视图底部的“节假日 / 调休 / 周末休”三类标签专属色。
    /// 值来自 UI 稿规范，单独抽出方便后续视觉迭代。
    private enum CalendarTagPalette {
        static let holidayText = Color(appHex: "#FF4D4F") ?? Color(red: 1.0, green: 0.302, blue: 0.310)
        static let holidayBackground = Color(appHex: "#FFEAEA") ?? Color(red: 1.0, green: 0.918, blue: 0.918)
        static let workdayText = Color(appHex: "#4C6FFF") ?? Color(red: 0.298, green: 0.435, blue: 1.0)
        static let workdayBackground = Color(appHex: "#EEF2FF") ?? Color(red: 0.933, green: 0.949, blue: 1.0)
        static let weekendText = Color(appHex: "#8E8E93") ?? Color(red: 0.557, green: 0.557, blue: 0.576)
        static let weekendBackground = Color(appHex: "#F1F1F1") ?? Color(red: 0.945, green: 0.945, blue: 0.945)
    }

    @Environment(\.modelContext) private var modelContext
    @EnvironmentObject private var dependencies: AppDependencies
    @EnvironmentObject private var router: AppRouter
    @EnvironmentObject private var preferencesStore: AppPreferencesStore

    @Query private var states: [UserCalendarState]
    @Query(sort: \CalendarBook.sortOrder) private var books: [CalendarBook]
    @Query(sort: \TearPageRecord.date, order: .forward) private var tearRecords: [TearPageRecord]
    @Query(sort: \Anniversary.targetDate) private var anniversaries: [Anniversary]

    @State private var displayMode: DisplayMode = .month
    @State private var displayedMonthDate: Date = Calendar.appGregorian.startOfDay(for: .now)
    @State private var selectedDate: Date = Calendar.appGregorian.startOfDay(for: .now)
    @State private var isShowingMonthJump = false
    @State private var isShowingQuickAnniversary = false
    @State private var monthJumpYear = 2026
    @State private var monthJumpMonth = 4
    @State private var quickAnniversaryTitle = ""
    @State private var quickAnniversaryNote = ""
    @State private var actionErrorMessage: String?

    private let calendar = Calendar.appGregorian
    private let browseService = CalendarBrowseService(calendar: .appGregorian)

    private var snapshot: CalendarDashboardSnapshot {
        dependencies.stateQueryService.makeSnapshot(
            currentDate: dependencies.currentDate,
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

    private var anniversaryByDayKey: [String: [Anniversary]] {
        Dictionary(grouping: anniversaries) { anniversary in
            CalendarDay.dayKey(for: anniversary.targetDate, calendar: calendar)
        }
    }

    private var monthGrid: [Date?] {
        browseService.monthGrid(for: displayedMonthAnchor)
    }

    private var selectedDayContent: DayContent {
        dependencies.dayContentService.makeContent(for: selectedDate)
    }

    private var membershipSnapshot: MembershipAccessSnapshot {
        preferencesStore.currentMembershipSnapshot(
            now: snapshot.currentDate,
            accessService: dependencies.membershipAccessService
        )
    }

    private var canUseEnhancedDateContent: Bool {
        dependencies.membershipAccessService.canUseEnhancedDateContent(snapshot: membershipSnapshot)
    }

    var body: some View {
        AppScaffold {
            header

            if dependencies.membershipAccessService.canUseCalendarView(snapshot: membershipSnapshot) {
                displayModePicker

                if displayMode == .month {
                    monthBoard
                    selectedInfoCard
                } else {
                    yearSwitcher
                    yearBoard
                }
            } else {
                lockedStateCard
            }
        }
        .task {
            displayedMonthDate = browseService.startOfMonth(for: currentDate)
            selectedDate = currentDate
        }
        .onChange(of: currentDate) { oldDate, newDate in
            refreshVisibleDateIfFollowingToday(from: oldDate, to: newDate)
        }
        .sheet(isPresented: $isShowingMonthJump) {
            MonthJumpSheet(
                year: $monthJumpYear,
                month: $monthJumpMonth,
                currentYear: calendar.component(.year, from: currentDate),
                currentMonth: calendar.component(.month, from: currentDate),
                onCancel: {
                    isShowingMonthJump = false
                },
                onConfirm: { year, month in
                    jumpToMonth(year: year, month: month)
                    isShowingMonthJump = false
                }
            )
            .presentationDetents([.height(370)])
            .presentationDragIndicator(.visible)
        }
        .sheet(isPresented: $isShowingQuickAnniversary) {
            CalendarQuickAnniversarySheet(
                date: selectedDate,
                title: $quickAnniversaryTitle,
                note: $quickAnniversaryNote,
                onCancel: {
                    isShowingQuickAnniversary = false
                },
                onSave: {
                    saveQuickAnniversary()
                }
            )
            .presentationDetents([.height(430)])
            .presentationDragIndicator(.visible)
        }
    }

    private var header: some View {
        AppPageHeader(title: "日历") {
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
        .padding(.bottom, -14)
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

    private var lockedStateCard: some View {
        VStack(alignment: .leading, spacing: 16) {
            AppBadge("会员日历", tone: .warning)

            Text("完整日历会留给会员")
                .font(AppTheme.Typography.cardTitle)
                .foregroundStyle(AppTheme.Colors.textPrimary)

            Text("月视图、年视图和历史日期会一起打开，方便你慢慢翻回每一天。")
                .font(AppTheme.Typography.body)
                .foregroundStyle(AppTheme.Colors.textSecondary)

            Text("免费版可浏览基础日历，会员会继续解锁纪念日和更多高级能力。")
                .font(AppTheme.Typography.caption)
                .foregroundStyle(AppTheme.Colors.textTertiary)

            HStack(spacing: 10) {
                Button {
                    preferencesStore.recordEvent(name: "feature_locked_trigger", detail: "calendar_view")
                    router.showMembershipPaywall(source: "calendar_locked")
                } label: {
                    Text("打开完整日历")
                        .font(.system(size: 15, weight: .semibold))
                        .foregroundStyle(.white)
                        .frame(maxWidth: .infinity)
                        .frame(height: 48)
                        .background(AppTheme.Colors.primary, in: RoundedRectangle(cornerRadius: 18, style: .continuous))
                }
                .buttonStyle(.plain)

                Button("输入兑换码") {
                    router.showRedeemCode(source: "calendar_locked")
                }
                .font(AppTheme.Typography.label)
                .foregroundStyle(AppTheme.Colors.textSecondary)
            }
        }
        .padding(22)
        .background(AppTheme.Colors.surface, in: RoundedRectangle(cornerRadius: AppTheme.Metrics.mainCardRadius, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: AppTheme.Metrics.mainCardRadius, style: .continuous)
                .stroke(AppTheme.Colors.borderSoft, lineWidth: 1)
        )
        .shadow(color: AppTheme.Colors.shadow.opacity(0.7), radius: 28, x: 0, y: 12)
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

                    Button {
                        prepareMonthJumpDraft()
                        isShowingMonthJump = true
                    } label: {
                        HStack(spacing: 6) {
                            Text(monthTitle(for: displayedMonthAnchor))
                                .font(.system(size: 18, weight: .semibold))

                            Image(systemName: "chevron.down")
                                .font(.system(size: 11, weight: .bold))
                                .offset(y: 1)
                        }
                        .foregroundStyle(AppTheme.Colors.textPrimary)
                        .padding(.horizontal, 16)
                        .frame(height: 38)
                        .background(AppTheme.Colors.surfaceSoft.opacity(0.72), in: Capsule())
                        .contentShape(Capsule())
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel("快速切换月份")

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
        let day = calendar.component(.day, from: date)
        let dayContent = dependencies.dayContentService.makeContent(for: date)
        let anniversary = primaryAnniversary(on: date)

        return Button {
            withAnimation(.spring(response: 0.26, dampingFraction: 0.82)) {
                selectedDate = date
            }
        } label: {
            VStack(spacing: 4) {
                Text("\(day)")
                    .font(.system(size: 17, weight: primaryDayWeight(status: status, isSelected: isSelected)))
                    .foregroundStyle(dayTextColor(for: status, isSelected: isSelected))
                    .frame(width: 36, height: 36)
                    .background(dayBackground(for: status, isSelected: isSelected))
                    .overlay(alignment: .topTrailing) {
                        if anniversary != nil {
                            anniversaryDot(isSelected: isSelected, status: status)
                                .offset(x: 2, y: 1)
                        }
                    }

                detailLabel(for: dayContent, anniversary: anniversary, status: status, isSelected: isSelected)

                completionIndicator(for: status, dayContent: dayContent)
            }
            .frame(maxWidth: .infinity)
            .frame(height: 60)
            .contentShape(Rectangle())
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
        if isSelected {
            return AppTheme.Colors.primary
        }

        if status == .today && isSelected == false {
            return .white
        }

        return status == .future ? AppTheme.Colors.textTertiary : AppTheme.Colors.textSecondary
    }

    private func primaryDayWeight(status: DayStatus, isSelected: Bool) -> Font.Weight {
        if isSelected || status == .today {
            return .semibold
        }

        return .regular
    }

    @ViewBuilder
    private func detailLabel(
        for dayContent: DayContent,
        anniversary: Anniversary?,
        status: DayStatus,
        isSelected: Bool
    ) -> some View {
        let badge = calendarDayBadge(for: dayContent)

        switch badge {
        case let .holiday(holiday):
            holidayLabel(holiday, isSelected: isSelected, status: status)
        case .workday:
            workdayLabel(isSelected: isSelected, status: status)
        case .weekend:
            weekendRestLabel(isSelected: isSelected, status: status)
        case .none:
            if let anniversary {
                anniversaryLabel(anniversary.title, isSelected: isSelected, status: status)
            } else if dayContent.lunarDayText.isEmpty == false {
                lunarLabel(dayContent.lunarDayText, isSelected: isSelected, status: status)
            } else {
                Color.clear
                    .frame(height: 16)
            }
        }
    }

    private func calendarDayBadge(for dayContent: DayContent) -> CalendarDayBadge {
        if let holiday = dayContent.holiday {
            return holiday.isOffDay ? .holiday(holiday) : .workday
        }

        if isWeekend(dayContent.date) {
            return .weekend
        }

        return .none
    }

    private func isWeekend(_ date: Date) -> Bool {
        let weekday = calendar.component(.weekday, from: date)
        return weekday == 1 || weekday == 7
    }

    private func anniversaryDot(isSelected: Bool, status: DayStatus) -> some View {
        Circle()
            .fill(anniversaryMarkerColor(isSelected: isSelected, status: status))
            .frame(width: 7, height: 7)
            .overlay(
                Circle()
                    .stroke(AppTheme.Colors.surface, lineWidth: 1.2)
            )
    }

    private func anniversaryLabel(_ text: String, isSelected: Bool, status: DayStatus) -> some View {
        Text(text)
            .font(.system(size: 9, weight: .semibold))
            .foregroundStyle(anniversaryTextColor(isSelected: isSelected, status: status))
            .lineLimit(1)
            .minimumScaleFactor(0.72)
            .padding(.horizontal, 6)
            .frame(height: 16)
            .background(anniversaryMarkerColor(isSelected: isSelected, status: status).opacity(isSelected ? 0.14 : 0.10))
            .clipShape(RoundedRectangle(cornerRadius: 8, style: .continuous))
            .frame(maxWidth: .infinity)
    }

    @ViewBuilder
    private func completionIndicator(for status: DayStatus, dayContent: DayContent) -> some View {
        if status == .completed {
            let hasBadge = calendarDayBadge(for: dayContent) != .none
            Capsule(style: .continuous)
                .fill(AppTheme.Colors.primary.opacity(hasBadge ? 0.28 : 0.95))
                .frame(width: hasBadge ? 10 : 14, height: 3)
        } else {
            Color.clear
                .frame(height: 3)
        }
    }

    private func holidayLabel(_ holiday: DayHolidayInfo, isSelected: Bool, status: DayStatus) -> some View {
        Text(holiday.shortName)
            .font(.system(size: 10, weight: .medium))
            .foregroundStyle(holidayTextColor(for: holiday, isSelected: isSelected, status: status))
            .lineLimit(1)
            .minimumScaleFactor(0.78)
            .padding(.horizontal, 6)
            .frame(minWidth: 20)
            .frame(height: 16)
            .background(holidayBackground(for: holiday, isSelected: isSelected, status: status))
            .clipShape(RoundedRectangle(cornerRadius: 8, style: .continuous))
            .frame(maxWidth: .infinity)
    }

    private func workdayLabel(isSelected: Bool, status: DayStatus) -> some View {
        Text("班")
            .font(.system(size: 10, weight: .medium))
            .foregroundStyle(workdayTextColor(isSelected: isSelected, status: status))
            .lineLimit(1)
            .minimumScaleFactor(0.9)
            .padding(.horizontal, 6)
            .frame(minWidth: 20)
            .frame(height: 16)
            .background(workdayBackground(isSelected: isSelected, status: status))
            .clipShape(RoundedRectangle(cornerRadius: 8, style: .continuous))
            .opacity(status == .today && isSelected == false ? 1 : 0.78)
            .frame(maxWidth: .infinity)
    }

    private func weekendRestLabel(isSelected: Bool, status: DayStatus) -> some View {
        Text("休")
            .font(.system(size: 10, weight: .medium))
            .foregroundStyle(weekendRestTextColor(isSelected: isSelected, status: status))
            .lineLimit(1)
            .minimumScaleFactor(0.9)
            .padding(.horizontal, 6)
            .frame(minWidth: 20)
            .frame(height: 16)
            .background(weekendRestBackground(isSelected: isSelected, status: status))
            .clipShape(RoundedRectangle(cornerRadius: 8, style: .continuous))
            .opacity(status == .today && isSelected == false ? 1 : 0.78)
            .frame(maxWidth: .infinity)
    }

    private func lunarLabel(_ text: String, isSelected: Bool, status: DayStatus) -> some View {
        Text(text)
            .font(.system(size: 9, weight: .medium))
            .foregroundStyle(lunarTextColor(isSelected: isSelected, status: status))
            .lineLimit(1)
            .minimumScaleFactor(0.72)
            .frame(maxWidth: .infinity)
    }

    private func holidayTextColor(for holiday: DayHolidayInfo, isSelected: Bool, status: DayStatus) -> Color {
        // 今日圆点是深主色底，节日名字用白字保证对比度；其它状态统一用稿子里的红 / 蓝。
        if status == .today, isSelected == false {
            return Color.white
        }

        return holiday.isOffDay ? CalendarTagPalette.holidayText : CalendarTagPalette.workdayText
    }

    @ViewBuilder
    private func holidayBackground(for holiday: DayHolidayInfo, isSelected: Bool, status: DayStatus) -> some View {
        if status == .today, isSelected == false {
            // 今日圆点上叠一层半透明白，保持原先的层次。
            Color.white.opacity(0.2)
        } else {
            holiday.isOffDay ? CalendarTagPalette.holidayBackground : CalendarTagPalette.workdayBackground
        }
    }

    private func workdayTextColor(isSelected: Bool, status: DayStatus) -> Color {
        if status == .today, isSelected == false {
            return Color.white
        }

        return CalendarTagPalette.workdayText
    }

    @ViewBuilder
    private func workdayBackground(isSelected: Bool, status: DayStatus) -> some View {
        if status == .today, isSelected == false {
            Color.white.opacity(0.18)
        } else {
            CalendarTagPalette.workdayBackground
        }
    }

    private func weekendRestTextColor(isSelected: Bool, status: DayStatus) -> Color {
        if status == .today, isSelected == false {
            return Color.white
        }

        return CalendarTagPalette.weekendText
    }

    @ViewBuilder
    private func weekendRestBackground(isSelected: Bool, status: DayStatus) -> some View {
        if status == .today, isSelected == false {
            Color.white.opacity(0.18)
        } else {
            CalendarTagPalette.weekendBackground
        }
    }

    private func lunarTextColor(isSelected: Bool, status: DayStatus) -> Color {
        if isSelected {
            return AppTheme.Colors.primary.opacity(0.78)
        }

        if status == .today {
            return Color.white.opacity(0.82)
        }

        return AppTheme.Colors.textTertiary
    }

    private func anniversaryMarkerColor(isSelected: Bool, status: DayStatus) -> Color {
        if status == .today && isSelected == false {
            return Color.white
        }

        return AppTheme.Colors.warning
    }

    private func anniversaryTextColor(isSelected: Bool, status: DayStatus) -> Color {
        if status == .today && isSelected == false {
            return Color.white
        }

        return AppTheme.Colors.warning
    }

    private var selectedInfoCard: some View {
        let selectedStatus = status(for: selectedDate)
        let selectedAnniversaries = anniversaries(on: selectedDate)

        return VStack(alignment: .leading, spacing: 12) {
            if let actionErrorMessage {
                Text(actionErrorMessage)
                    .font(AppTheme.Typography.caption)
                    .foregroundStyle(AppTheme.Colors.danger)
                    .padding(.horizontal, 12)
                    .padding(.vertical, 10)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .background(AppTheme.Colors.surface, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
            }

            AppInfoBar(
                title: selectedDateTitle,
                subtitle: selectedMetadataLine,
                tone: selectedStatus == .pending ? .warning : .info
            ) {
                AppPill(title: statusText(for: selectedStatus), tone: selectedStatus == .pending ? .warning : .info)
            }

            Button {
                handleQuickAnniversaryTap()
            } label: {
                HStack(spacing: 10) {
                    Circle()
                        .fill(selectedAnniversaries.isEmpty ? AppTheme.Colors.primarySoft : AppTheme.Colors.warning.opacity(0.14))
                        .frame(width: 34, height: 34)
                        .overlay {
                            Image(systemName: selectedAnniversaries.isEmpty ? "calendar.badge.plus" : "calendar.badge.clock")
                                .font(.system(size: 14, weight: .semibold))
                                .foregroundStyle(selectedAnniversaries.isEmpty ? AppTheme.Colors.primary : AppTheme.Colors.warning)
                        }

                    VStack(alignment: .leading, spacing: 2) {
                        Text(selectedAnniversaries.isEmpty ? "添加纪念日" : "这天有纪念日")
                            .font(.system(size: 14, weight: .semibold))
                            .foregroundStyle(AppTheme.Colors.textPrimary)

                        Text(selectedAnniversaries.isEmpty ? "把这一天保存成重要日期" : selectedAnniversaries.map(\.title).joined(separator: "、"))
                            .font(AppTheme.Typography.caption)
                            .foregroundStyle(AppTheme.Colors.textTertiary)
                            .lineLimit(1)
                    }

                    Spacer()

                    Image(systemName: selectedAnniversaries.isEmpty ? "plus" : "chevron.right")
                        .font(.system(size: 12, weight: .bold))
                        .foregroundStyle(AppTheme.Colors.textTertiary)
                }
                .padding(.horizontal, 14)
                .padding(.vertical, 12)
                .background(AppTheme.Colors.surface, in: RoundedRectangle(cornerRadius: 20, style: .continuous))
                .overlay(
                    RoundedRectangle(cornerRadius: 20, style: .continuous)
                        .stroke(AppTheme.Colors.borderSoft, lineWidth: 1)
                )
            }
            .buttonStyle(.plain)

            AlmanacSummaryCard(
                date: selectedDate,
                dayContent: selectedDayContent,
                calendar: calendar,
                isUnlocked: canUseEnhancedDateContent,
                lockedMessage: "会员会把农历、节气和黄历宜忌一起带回来。"
            ) {
                preferencesStore.recordEvent(name: "feature_locked_trigger", detail: "calendar_enhanced_content")
                router.showMembershipPaywall(source: "calendar_locked_almanac")
            }
        }
    }

    private var yearBoard: some View {
        LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 12), count: 3), spacing: 12) {
            ForEach(browseService.monthsInYear(containing: displayedMonthAnchor), id: \.self) { month in
                yearMonthCard(month)
            }
        }
    }

    private var yearSwitcher: some View {
        HStack(spacing: 14) {
            Button {
                shiftDisplayedYear(by: -1)
            } label: {
                compactYearSwitchButton(systemName: "chevron.left")
            }
            .buttonStyle(.plain)
            .accessibilityLabel("上一年")

            Text(yearTitle(for: displayedMonthAnchor))
                .font(.system(size: 18, weight: .semibold))
                .foregroundStyle(AppTheme.Colors.textPrimary)
                .padding(.horizontal, 16)
                .frame(height: 34)
                .background(AppTheme.Colors.surfaceSoft.opacity(0.72), in: Capsule())

            Button {
                shiftDisplayedYear(by: 1)
            } label: {
                compactYearSwitchButton(systemName: "chevron.right")
            }
            .buttonStyle(.plain)
            .accessibilityLabel("下一年")
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 4)
        .padding(.bottom, -2)
    }

    private func compactYearSwitchButton(systemName: String) -> some View {
        Image(systemName: systemName)
            .font(.system(size: 17, weight: .semibold))
            .foregroundStyle(AppTheme.Colors.textSecondary)
            .frame(width: 34, height: 34)
            .background(AppTheme.Colors.surface.opacity(0.72), in: Circle())
            .overlay(
                Circle()
                    .stroke(AppTheme.Colors.borderSoft.opacity(1.4), lineWidth: 1)
            )
            .contentShape(Circle())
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
                    .font(.system(size: 14, weight: .semibold))
                    .foregroundStyle(isSelected ? AppTheme.Colors.primary : AppTheme.Colors.textPrimary)

                LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 1), count: 7), spacing: 2) {
                    ForEach(Array(miniGrid.enumerated()), id: \.offset) { _, date in
                        if let date {
                            yearOverviewCell(for: date, month: month)
                        } else {
                            Color.clear
                                .frame(height: 8)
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

    private func yearOverviewCell(for date: Date, month: Date) -> some View {
        let status = status(for: date)
        let isToday = calendar.isDate(date, inSameDayAs: currentDate)
        let isWithinMonth = calendar.isDate(date, equalTo: month, toGranularity: .month)
        let hasAnniversary = hasAnniversary(on: date)

        return RoundedRectangle(cornerRadius: 2.5, style: .continuous)
            .fill(yearOverviewCellColor(for: status, isToday: isToday, isWithinMonth: isWithinMonth, hasAnniversary: hasAnniversary))
            .frame(maxWidth: .infinity)
            .frame(height: isToday ? 8 : 6)
            .overlay(alignment: .center) {
                if isToday {
                    RoundedRectangle(cornerRadius: 2.5, style: .continuous)
                        .stroke(AppTheme.Colors.primary.opacity(0.35), lineWidth: 0.8)
                }
            }
            .overlay(alignment: .topTrailing) {
                if hasAnniversary, isWithinMonth {
                    Circle()
                        .fill(AppTheme.Colors.warning)
                        .frame(width: 3.8, height: 3.8)
                        .offset(x: 1.8, y: -1.4)
                }
            }
            .opacity(isWithinMonth ? 1 : 0.26)
    }

    private func yearOverviewCellColor(
        for status: DayStatus,
        isToday: Bool,
        isWithinMonth: Bool,
        hasAnniversary: Bool
    ) -> Color {
        guard isWithinMonth else {
            return AppTheme.Colors.borderSoft.opacity(0.35)
        }

        if hasAnniversary {
            return AppTheme.Colors.warning.opacity(isToday ? 0.85 : 0.58)
        }

        if isToday {
            return AppTheme.Colors.primary
        }

        switch status {
        case .completed:
            return AppTheme.Colors.primary.opacity(0.36)
        case .pending:
            return AppTheme.Colors.textTertiary.opacity(0.24)
        case .future:
            return AppTheme.Colors.borderSoft.opacity(0.45)
        case .inactive:
            return AppTheme.Colors.borderSoft.opacity(0.22)
        case .today:
            return AppTheme.Colors.primary
        }
    }

    private func primaryAnniversary(on date: Date) -> Anniversary? {
        anniversaries(on: date).sorted { lhs, rhs in
            if lhs.isPinned != rhs.isPinned {
                return lhs.isPinned
            }

            return lhs.createdAt < rhs.createdAt
        }.first
    }

    private func anniversaries(on date: Date) -> [Anniversary] {
        let key = CalendarDay.dayKey(for: date, calendar: calendar)
        return anniversaryByDayKey[key] ?? []
    }

    private func hasAnniversary(on date: Date) -> Bool {
        primaryAnniversary(on: date) != nil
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

        if dependencies.stateQueryService.isDateInCompletedTearRange(
            normalizedDate,
            trackingStartDate: snapshot.trackingStartDate,
            lastTearOffDate: snapshot.lastTearOffDate
        ) {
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

    private func yearTitle(for date: Date) -> String {
        "\(calendar.component(.year, from: date))年"
    }

    private var selectedDateTitle: String {
        let weekday = AppDateFormatting.weekday.string(from: selectedDate)
        let components = calendar.dateComponents([.month, .day], from: selectedDate)
        return "\(components.month ?? 0)月\(components.day ?? 0)日 \(weekday)"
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

    private var selectedMetadataLine: String {
        if let holiday = selectedDayContent.holiday {
            return "\(selectedDayContent.lunarText)  ·  \(holiday.name)"
        }

        return "\(selectedDayContent.lunarText)  ·  \(selectedDayContent.specialMoment.title)"
    }

    private func prepareMonthJumpDraft() {
        monthJumpYear = calendar.component(.year, from: displayedMonthAnchor)
        monthJumpMonth = calendar.component(.month, from: displayedMonthAnchor)
    }

    private func jumpToMonth(year: Int, month: Int) {
        guard let targetDate = calendar.date(from: DateComponents(year: year, month: month, day: 1)) else {
            return
        }

        withAnimation(.spring(response: 0.34, dampingFraction: 0.86)) {
            displayedMonthDate = targetDate
            selectedDate = targetDate
            displayMode = .month
        }
    }

    private func shiftDisplayedYear(by value: Int) {
        let components = calendar.dateComponents([.year, .month], from: displayedMonthAnchor)
        guard let year = components.year, let month = components.month else {
            return
        }

        guard let targetDate = calendar.date(from: DateComponents(year: year + value, month: month, day: 1)) else {
            return
        }

        withAnimation(.spring(response: 0.34, dampingFraction: 0.86)) {
            displayedMonthDate = targetDate
            selectedDate = targetDate
            displayMode = .year
        }
    }

    private func refreshVisibleDateIfFollowingToday(from oldDate: Date, to newDate: Date) {
        guard calendar.isDate(selectedDate, inSameDayAs: oldDate) else {
            return
        }

        displayedMonthDate = browseService.startOfMonth(for: newDate)
        selectedDate = calendar.startOfDay(for: newDate)
    }

    private func handleQuickAnniversaryTap() {
        if dependencies.membershipAccessService.canUseAnniversary(snapshot: membershipSnapshot) == false {
            preferencesStore.recordEvent(name: "feature_locked_trigger", detail: "calendar_quick_anniversary")
            router.showMembershipPaywall(source: "calendar_quick_anniversary_locked")
            return
        }

        if hasAnniversary(on: selectedDate) {
            router.showAnniversaryCenter()
            return
        }

        quickAnniversaryTitle = defaultAnniversaryTitle(for: selectedDate)
        quickAnniversaryNote = ""
        actionErrorMessage = nil
        isShowingQuickAnniversary = true
    }

    private func defaultAnniversaryTitle(for date: Date) -> String {
        let components = calendar.dateComponents([.month, .day], from: date)
        return "\(components.month ?? 0)月\(components.day ?? 0)日"
    }

    private func saveQuickAnniversary() {
        let title = quickAnniversaryTitle.trimmingCharacters(in: .whitespacesAndNewlines)
        guard title.isEmpty == false else {
            actionErrorMessage = "先给这个纪念日写一个名字。"
            return
        }

        let anniversary = Anniversary(
            title: title,
            targetDate: calendar.startOfDay(for: selectedDate),
            note: quickAnniversaryNote.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty ? nil : quickAnniversaryNote
        )
        modelContext.insert(anniversary)

        do {
            try modelContext.save()
            preferencesStore.recordEvent(name: "anniversary_added", detail: "calendar_quick_add")
            actionErrorMessage = nil
            isShowingQuickAnniversary = false
        } catch {
            modelContext.rollback()
            actionErrorMessage = "这次没有保存好：\(error.localizedDescription)"
        }
    }
}

private struct CalendarQuickAnniversarySheet: View {
    let date: Date
    @Binding var title: String
    @Binding var note: String

    let onCancel: () -> Void
    let onSave: () -> Void

    private let calendar = Calendar.appGregorian

    var body: some View {
        NavigationStack {
            VStack(alignment: .leading, spacing: 18) {
                VStack(alignment: .leading, spacing: 6) {
                    Text("添加纪念日")
                        .font(AppTheme.Typography.cardTitle)
                        .foregroundStyle(AppTheme.Colors.textPrimary)

                    Text(dateText)
                        .font(AppTheme.Typography.caption)
                        .foregroundStyle(AppTheme.Colors.textTertiary)
                }

                VStack(spacing: 12) {
                    TextField("纪念日名称", text: $title)
                        .font(AppTheme.Typography.body)
                        .textInputAutocapitalization(.never)
                        .padding(.horizontal, 14)
                        .frame(height: 48)
                        .background(AppTheme.Colors.surface, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
                        .overlay(
                            RoundedRectangle(cornerRadius: 16, style: .continuous)
                                .stroke(AppTheme.Colors.borderSoft, lineWidth: 1)
                        )

                    TextField("备注（可选）", text: $note, axis: .vertical)
                        .font(AppTheme.Typography.body)
                        .lineLimit(2...3)
                        .padding(14)
                        .background(AppTheme.Colors.surface, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
                        .overlay(
                            RoundedRectangle(cornerRadius: 16, style: .continuous)
                                .stroke(AppTheme.Colors.borderSoft, lineWidth: 1)
                        )
                }

                Spacer(minLength: 0)

                Button {
                    onSave()
                } label: {
                    Text("保存纪念日")
                        .font(.system(size: 15, weight: .semibold))
                        .foregroundStyle(.white)
                        .frame(maxWidth: .infinity)
                        .frame(height: 52)
                        .background(AppTheme.Colors.primary, in: RoundedRectangle(cornerRadius: AppTheme.Metrics.buttonRadius, style: .continuous))
                }
                .buttonStyle(.plain)
            }
            .padding(24)
            .background(AppTheme.Colors.background.ignoresSafeArea())
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("取消") {
                        onCancel()
                    }
                    .font(.system(size: 15, weight: .semibold))
                }
            }
        }
    }

    private var dateText: String {
        let weekday = AppDateFormatting.weekday.string(from: date)
        let components = calendar.dateComponents([.year, .month, .day], from: date)
        return "\(components.year ?? 0)年\(components.month ?? 0)月\(components.day ?? 0)日 \(weekday)"
    }
}

private struct MonthJumpSheet: View {
    @Binding var year: Int
    @Binding var month: Int

    let currentYear: Int
    let currentMonth: Int
    let onCancel: () -> Void
    let onConfirm: (Int, Int) -> Void

    private var years: [Int] {
        Array((currentYear - 80)...(currentYear + 20))
    }

    var body: some View {
        NavigationStack {
            VStack(alignment: .leading, spacing: 18) {
                Text("快速切换到某个月")
                    .font(AppTheme.Typography.cardTitle)
                    .foregroundStyle(AppTheme.Colors.textPrimary)

                HStack(spacing: 12) {
                    pickerColumn(title: "年份") {
                        Picker("年份", selection: $year) {
                            ForEach(years, id: \.self) { value in
                                Text("\(value)年").tag(value)
                            }
                        }
                    }

                    pickerColumn(title: "月份") {
                        Picker("月份", selection: $month) {
                            ForEach(1...12, id: \.self) { value in
                                Text("\(value)月").tag(value)
                            }
                        }
                    }
                }

                HStack(spacing: 10) {
                    shortcutButton("今年") {
                        year = currentYear
                    }

                    shortcutButton("1月") {
                        month = 1
                    }

                    shortcutButton("12月") {
                        month = 12
                    }
                }

                Button {
                    onConfirm(year, month)
                } label: {
                    Text("跳转到 \(year)年\(month)月")
                        .font(.system(size: 16, weight: .semibold))
                        .foregroundStyle(.white)
                        .frame(maxWidth: .infinity)
                        .frame(height: 50)
                        .background(AppTheme.Colors.primary, in: RoundedRectangle(cornerRadius: 18, style: .continuous))
                }
                .buttonStyle(.plain)
            }
            .padding(.horizontal, AppTheme.Metrics.pagePadding)
            .padding(.top, 18)
            .padding(.bottom, 24)
            .background(AppTheme.Colors.background)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button("取消", action: onCancel)
                        .font(.subheadline.weight(.medium))
                        .foregroundStyle(AppTheme.Colors.textSecondary)
                }

                ToolbarItem(placement: .topBarTrailing) {
                    Button("回到今天") {
                        year = currentYear
                        month = currentMonth
                    }
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(AppTheme.Colors.primary)
                }
            }
        }
        .presentationBackground(AppTheme.Colors.background)
    }

    private func pickerColumn<Content: View>(title: String, @ViewBuilder content: () -> Content) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(title)
                .font(AppTheme.Typography.label)
                .foregroundStyle(AppTheme.Colors.textTertiary)

            content()
                .pickerStyle(.wheel)
                .frame(maxWidth: .infinity)
                .frame(height: 132)
                .clipped()
                .background(AppTheme.Colors.surface, in: RoundedRectangle(cornerRadius: 20, style: .continuous))
                .overlay(
                    RoundedRectangle(cornerRadius: 20, style: .continuous)
                        .stroke(AppTheme.Colors.borderSoft, lineWidth: 1)
                )
        }
    }

    private func shortcutButton(_ title: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Text(title)
                .font(AppTheme.Typography.label)
                .foregroundStyle(AppTheme.Colors.textSecondary)
                .frame(maxWidth: .infinity)
                .frame(height: 34)
                .background(AppTheme.Colors.surfaceSoft, in: Capsule())
        }
        .buttonStyle(.plain)
    }
}
