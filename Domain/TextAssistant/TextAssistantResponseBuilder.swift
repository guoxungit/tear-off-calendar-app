import Foundation

struct TextAssistantResponseBuilder {
    var calendar: Calendar = .appGregorian

    // MARK: - 原有响应

    func weekdayMessage(for date: Date) -> TextAssistantExecutionResult {
        let weekday = AppDateFormatting.weekday.string(from: date)
        return .message(
            title: "查询结果",
            message: "\(AppDateFormatting.yearMonthDay.string(from: date)) 是\(weekday)"
        )
    }

    func holidayMessage(
        for date: Date,
        holiday: DayHolidayInfo?,
        hasStaticData: Bool
    ) -> TextAssistantExecutionResult {
        let dateText = AppDateFormatting.yearMonthDay.string(from: date)

        guard hasStaticData else {
            let year = calendar.component(.year, from: date)
            return .message(title: "暂未收录", message: "暂未收录 \(year) 年节假日数据")
        }

        guard let holiday else {
            return .message(title: "查询结果", message: "\(dateText) 不是已收录的法定节假日")
        }

        if holiday.isOffDay {
            return .message(title: "查询结果", message: "\(dateText) 是\(holiday.name)，放假")
        } else {
            return .message(title: "查询结果", message: "\(dateText) 是\(holiday.name)调休工作日，不放假")
        }
    }

    func holidaySpanMessage(_ span: HolidaySpan) -> TextAssistantExecutionResult {
        let startText = AppDateFormatting.yearMonthDay.string(from: span.startDate)
        let endText = AppDateFormatting.yearMonthDay.string(from: span.endDate)
        return .message(
            title: "假期安排",
            message: "\(span.name)共放假 \(span.dayCount) 天，从 \(startText) 到 \(endText)"
        )
    }

    func addConfirmation(title: String, date: Date) -> TextAssistantExecutionResult {
        .needsConfirmation(
            title: "确认添加",
            message: "要把「\(title)」添加到 \(AppDateFormatting.yearMonthDay.string(from: date)) 吗？",
            action: .addAnniversary(title: title, date: date)
        )
    }

    func deleteConfirmation(match: TextAssistantAnniversaryMatch) -> TextAssistantExecutionResult {
        .needsConfirmation(
            title: "确认删除",
            message: "要删除「\(match.title)」吗？日期是 \(AppDateFormatting.yearMonthDay.string(from: match.targetDate))。",
            action: .deleteAnniversary(match: match)
        )
    }

    func chooseDeleteTarget(matches: [TextAssistantAnniversaryMatch]) -> TextAssistantExecutionResult {
        .needsConfirmation(
            title: "选择要删除的纪念日",
            message: "找到了 \(matches.count) 个匹配结果，需要先选择一个再删除。",
            action: .chooseAnniversaryToDelete(matches: matches)
        )
    }

    func deleteAllConfirmation(matches: [TextAssistantAnniversaryMatch]) -> TextAssistantExecutionResult {
        .needsConfirmation(
            title: "确认删除全部",
            message: "要删除全部 \(matches.count) 个纪念日吗？这个操作不能撤销。",
            action: .deleteAllAnniversaries(matches: matches)
        )
    }

    func anniversaryQuery(date: Date, matches: [TextAssistantAnniversaryMatch]) -> TextAssistantExecutionResult {
        let dateText = AppDateFormatting.yearMonthDay.string(from: date)
        guard matches.isEmpty == false else {
            return .message(title: "查询结果", message: "\(dateText) 暂时没有已添加的纪念日")
        }
        let titles = matches.map(\.title).joined(separator: "、")
        return .message(title: "查询结果", message: "\(dateText) 是：\(titles)")
    }

    func recentAnniversaries(_ matches: [TextAssistantAnniversaryMatch]) -> TextAssistantExecutionResult {
        guard matches.isEmpty == false else {
            return .message(title: "最近纪念日", message: "暂时还没有已添加的纪念日")
        }
        let lines = matches.map { "\(AppDateFormatting.yearMonthDay.string(from: $0.targetDate))：\($0.title)" }
        return .message(title: "最近纪念日", message: lines.joined(separator: "\n"))
    }

    func allAnniversaries(_ matches: [TextAssistantAnniversaryMatch]) -> TextAssistantExecutionResult {
        guard matches.isEmpty == false else {
            return .message(title: "全部纪念日", message: "暂时还没有已添加的纪念日")
        }
        let lines = matches.map { "\(AppDateFormatting.yearMonthDay.string(from: $0.targetDate))：\($0.title)" }
        return .message(title: "全部纪念日", message: lines.joined(separator: "\n"))
    }

    func added(match: TextAssistantAnniversaryMatch) -> TextAssistantExecutionResult {
        .message(
            title: "已添加",
            message: "已创建「\(match.title)」，日期是 \(AppDateFormatting.yearMonthDay.string(from: match.targetDate))"
        )
    }

    func deleted(match: TextAssistantAnniversaryMatch) -> TextAssistantExecutionResult {
        .message(title: "已删除", message: "已删除「\(match.title)」")
    }

    func deletedAll(count: Int) -> TextAssistantExecutionResult {
        .message(title: "已删除", message: "已删除全部 \(count) 个纪念日")
    }

    // MARK: - 纪念日增强

    func editDateConfirmation(match: TextAssistantAnniversaryMatch, newDate: Date) -> TextAssistantExecutionResult {
        .needsConfirmation(
            title: "确认修改日期",
            message: "要把「\(match.title)」的日期从 \(AppDateFormatting.yearMonthDay.string(from: match.targetDate)) 改为 \(AppDateFormatting.yearMonthDay.string(from: newDate)) 吗？",
            action: .editAnniversaryDate(match: match, newDate: newDate)
        )
    }

    func chooseEditTarget(
        matches: [TextAssistantAnniversaryMatch],
        editKind: AnniversaryEditKind
    ) -> TextAssistantExecutionResult {
        .needsConfirmation(
            title: "选择要修改的纪念日",
            message: "找到了 \(matches.count) 个匹配结果，请选择要修改的那个。",
            action: .chooseAnniversaryToEdit(matches: matches, editKind: editKind)
        )
    }

    func editTitleConfirmation(match: TextAssistantAnniversaryMatch, newTitle: String) -> TextAssistantExecutionResult {
        .needsConfirmation(
            title: "确认修改名称",
            message: "要把「\(match.title)」改名为「\(newTitle)」吗？",
            action: .editAnniversaryTitle(match: match, newTitle: newTitle)
        )
    }

    func pinConfirmation(match: TextAssistantAnniversaryMatch) -> TextAssistantExecutionResult {
        .needsConfirmation(
            title: "确认置顶",
            message: "要置顶「\(match.title)」吗？",
            action: .pinAnniversary(match: match)
        )
    }

    func unpinConfirmation(match: TextAssistantAnniversaryMatch) -> TextAssistantExecutionResult {
        .needsConfirmation(
            title: "确认取消置顶",
            message: "要取消「\(match.title)」的置顶吗？",
            action: .unpinAnniversary(match: match)
        )
    }

    func editedDate(match: TextAssistantAnniversaryMatch) -> TextAssistantExecutionResult {
        .message(
            title: "已修改",
            message: "「\(match.title)」的日期已更新为 \(AppDateFormatting.yearMonthDay.string(from: match.targetDate))"
        )
    }

    func editedTitle(oldTitle: String, match: TextAssistantAnniversaryMatch) -> TextAssistantExecutionResult {
        .message(title: "已修改", message: "「\(oldTitle)」已改名为「\(match.title)」")
    }

    func pinned(match: TextAssistantAnniversaryMatch) -> TextAssistantExecutionResult {
        .message(title: "已置顶", message: "「\(match.title)」已置顶")
    }

    func unpinned(match: TextAssistantAnniversaryMatch) -> TextAssistantExecutionResult {
        .message(title: "已取消置顶", message: "「\(match.title)」已取消置顶")
    }

    func searchResults(keyword: String, matches: [TextAssistantAnniversaryMatch]) -> TextAssistantExecutionResult {
        guard matches.isEmpty == false else {
            return .message(title: "搜索结果", message: "没有找到包含「\(keyword)」的纪念日")
        }
        let lines = matches.map { "\(AppDateFormatting.yearMonthDay.string(from: $0.targetDate))：\($0.title)" }
        return .message(title: "搜索结果（\(matches.count) 条）", message: lines.joined(separator: "\n"))
    }

    // MARK: - 倒计时查询

    func countdownToDate(targetDate: Date, referenceDate: Date, label: String?) -> TextAssistantExecutionResult {
        let today = calendar.startOfDay(for: referenceDate)
        let target = calendar.startOfDay(for: targetDate)
        let days = calendar.dateComponents([.day], from: today, to: target).day ?? 0
        let labelText = label.map { "「\($0)」" } ?? AppDateFormatting.yearMonthDay.string(from: targetDate)

        if days < 0 {
            return .message(title: "倒计时", message: "\(labelText) 已经过去了 \(abs(days)) 天")
        } else if days == 0 {
            return .message(title: "倒计时", message: "\(labelText) 就是今天")
        } else {
            return .message(title: "倒计时", message: "距离 \(labelText) 还有 \(days) 天")
        }
    }

    func countdownFromDate(fromDate: Date, referenceDate: Date, label: String?) -> TextAssistantExecutionResult {
        let from = calendar.startOfDay(for: fromDate)
        let today = calendar.startOfDay(for: referenceDate)
        let days = calendar.dateComponents([.day], from: from, to: today).day ?? 0
        let labelText = label.map { "「\($0)」" } ?? AppDateFormatting.yearMonthDay.string(from: fromDate)

        if days < 0 {
            return .message(title: "已过天数", message: "\(labelText) 还没到，距今还有 \(abs(days)) 天")
        } else if days == 0 {
            return .message(title: "已过天数", message: "\(labelText) 就是今天")
        } else {
            return .message(title: "已过天数", message: "距离 \(labelText) 已经过去了 \(days) 天")
        }
    }

    // MARK: - 日期计算

    func dateOffsetResult(baseDate: Date, offsetDays: Int) -> TextAssistantExecutionResult {
        guard let resultDate = calendar.date(byAdding: .day, value: offsetDays, to: baseDate) else {
            return .message(title: "计算失败", message: "日期计算出错，请重试")
        }
        let baseDateText = AppDateFormatting.yearMonthDay.string(from: baseDate)
        let resultDateText = AppDateFormatting.yearMonthDay.string(from: resultDate)
        let sign = offsetDays >= 0 ? "加" : "减"
        return .message(
            title: "日期计算",
            message: "\(baseDateText) \(sign) \(abs(offsetDays)) 天 = \(resultDateText)"
        )
    }

    func dateDiffResult(fromDate: Date, toDate: Date) -> TextAssistantExecutionResult {
        let days = calendar.dateComponents([.day], from: fromDate, to: toDate).day ?? 0
        let fromText = AppDateFormatting.yearMonthDay.string(from: fromDate)
        let toText = AppDateFormatting.yearMonthDay.string(from: toDate)
        return .message(
            title: "日期差",
            message: "从 \(fromText) 到 \(toText) 共 \(days) 天"
        )
    }

    func yearRemainingResult(referenceDate: Date) -> TextAssistantExecutionResult {
        let year = calendar.component(.year, from: referenceDate)
        var endComponents = DateComponents()
        endComponents.year = year
        endComponents.month = 12
        endComponents.day = 31
        guard let yearEnd = calendar.date(from: endComponents) else {
            return .message(title: "计算失败", message: "日期计算出错，请重试")
        }
        let today = calendar.startOfDay(for: referenceDate)
        let end = calendar.startOfDay(for: yearEnd)
        let days = (calendar.dateComponents([.day], from: today, to: end).day ?? 0) + 1
        return .message(title: "年度倒计时", message: "\(year) 年还剩 \(days) 天")
    }

    // MARK: - 节假日扩展

    func nextHolidayResult(_ holiday: UpcomingHoliday, referenceDate: Date) -> TextAssistantExecutionResult {
        let dateText = AppDateFormatting.yearMonthDay.string(from: holiday.date)
        let today = calendar.startOfDay(for: referenceDate)
        let target = calendar.startOfDay(for: holiday.date)
        let days = calendar.dateComponents([.day], from: today, to: target).day ?? 0
        if days == 0 {
            return .message(title: "下一个节假日", message: "\(holiday.info.name) 就是今天（\(dateText)）")
        }
        return .message(title: "下一个节假日", message: "\(holiday.info.name)，\(dateText)，还有 \(days) 天")
    }

    func nextHolidayNotFound() -> TextAssistantExecutionResult {
        .message(title: "下一个节假日", message: "暂未收录更多节假日数据")
    }

    func yearHolidayTotalResult(year: Int, totalDays: Int, hasData: Bool) -> TextAssistantExecutionResult {
        guard hasData else {
            return .message(title: "暂未收录", message: "暂未收录 \(year) 年节假日数据")
        }
        return .message(title: "全年假期", message: "\(year) 年法定节假日共 \(totalDays) 天")
    }

    func weekMakeupWorkResult(days: [UpcomingHoliday], referenceDate: Date) -> TextAssistantExecutionResult {
        guard days.isEmpty == false else {
            return .message(title: "本周调休", message: "本周没有调休补班日")
        }
        let lines = days.map { "\(AppDateFormatting.yearMonthDay.string(from: $0.date))（\($0.info.name)调休）" }
        return .message(title: "本周调休", message: lines.joined(separator: "\n"))
    }

    // MARK: - 黄历查询

    func auspiciousDaysResult(
        year: Int,
        month: Int,
        eventKind: AlmanacEventKind,
        days: [AlmanacDayResult],
        hasData: Bool
    ) -> TextAssistantExecutionResult {
        guard hasData else {
            return .message(title: "暂未收录", message: "暂未收录 \(year) 年黄历数据")
        }
        let monthText = "\(year)年\(month)月"
        guard days.isEmpty == false else {
            return .message(
                title: "黄历查询",
                message: "\(monthText)暂无适合「\(eventKind.displayName)」的吉日"
            )
        }
        let lines = days.map { day in
            let dateText = AppDateFormatting.monthDay.string(from: day.date)
            let weekday = AppDateFormatting.weekday.string(from: day.date)
            return "\(dateText) \(weekday)"
        }
        return .message(
            title: "\(monthText)适合\(eventKind.displayName)的吉日",
            message: lines.joined(separator: "\n")
        )
    }

    func dayAlmanacResult(result: AlmanacDayResult, hasData: Bool) -> TextAssistantExecutionResult {
        guard hasData else {
            return .message(title: "暂未收录", message: "暂未收录该日期的黄历数据")
        }
        let dateText = AppDateFormatting.yearMonthDay.string(from: result.date)
        let goodText = result.goodItems.isEmpty ? "暂无" : result.goodItems.joined(separator: "、")
        let avoidText = result.avoidItems.isEmpty ? "暂无" : result.avoidItems.joined(separator: "、")
        return .message(
            title: "\(dateText) 宜忌",
            message: "宜：\(goodText)\n忌：\(avoidText)"
        )
    }

    func dayAlmanacNotFound(date: Date) -> TextAssistantExecutionResult {
        let dateText = AppDateFormatting.yearMonthDay.string(from: date)
        return .message(title: "暂未收录", message: "暂未收录 \(dateText) 的黄历数据")
    }
}