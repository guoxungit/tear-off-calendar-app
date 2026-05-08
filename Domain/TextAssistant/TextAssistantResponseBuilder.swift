import Foundation

struct TextAssistantResponseBuilder {
    var calendar: Calendar = .appGregorian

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

        let lines = matches.map { match in
            "\(AppDateFormatting.yearMonthDay.string(from: match.targetDate))：\(match.title)"
        }
        return .message(title: "最近纪念日", message: lines.joined(separator: "\n"))
    }

    func allAnniversaries(_ matches: [TextAssistantAnniversaryMatch]) -> TextAssistantExecutionResult {
        guard matches.isEmpty == false else {
            return .message(title: "全部纪念日", message: "暂时还没有已添加的纪念日")
        }

        let lines = matches.map { match in
            "\(AppDateFormatting.yearMonthDay.string(from: match.targetDate))：\(match.title)"
        }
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
}
