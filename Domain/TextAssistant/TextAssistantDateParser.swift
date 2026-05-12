import Foundation

struct TextAssistantDateParser {
    var calendar: Calendar = .appGregorian
    var holidayDataProvider: HolidayDataProvider = HolidayDataProvider()

    func parseDate(in normalizedText: String, referenceDate: Date) -> TextAssistantDateParseResult? {
        let today = calendar.startOfDay(for: referenceDate)

        if normalizedText.contains("后天"),
           let date = calendar.date(byAdding: .day, value: 2, to: today) {
            return TextAssistantDateParseResult(date: date, matchedText: "后天")
        }

        if normalizedText.contains("明天"),
           let date = calendar.date(byAdding: .day, value: 1, to: today) {
            return TextAssistantDateParseResult(date: date, matchedText: "明天")
        }

        if normalizedText.contains("今天") {
            return TextAssistantDateParseResult(date: today, matchedText: "今天")
        }

        if let result = parseWeekday(in: normalizedText, referenceDate: today) {
            return result
        }

        if let result = parseRelativeYearDate(in: normalizedText, referenceDate: today) {
            return result
        }

        if let result = parseFullDate(in: normalizedText) {
            return result
        }

        if let result = parseMonthDay(in: normalizedText, referenceDate: today) {
            return result
        }

        return parseNamedHoliday(in: normalizedText, referenceDate: today)
    }

    private func parseWeekday(in text: String, referenceDate: Date) -> TextAssistantDateParseResult? {
        guard let match = firstMatch(pattern: "下星期([一二三四五六日天])", in: text),
              let token = match.groups.first,
              let offset = mondayBasedOffset(for: token) else {
            return nil
        }

        var weekCalendar = calendar
        weekCalendar.firstWeekday = 2
        guard let currentWeek = weekCalendar.dateInterval(of: .weekOfYear, for: referenceDate),
              let nextWeekStart = weekCalendar.date(byAdding: .day, value: 7, to: currentWeek.start),
              let date = weekCalendar.date(byAdding: .day, value: offset, to: nextWeekStart) else {
            return nil
        }
        return TextAssistantDateParseResult(date: calendar.startOfDay(for: date), matchedText: match.text)
    }

    private func parseRelativeYearDate(in text: String, referenceDate: Date) -> TextAssistantDateParseResult? {
        guard let match = firstMatch(pattern: "(今年|明年)(\\d{1,2})月(\\d{1,2})日?", in: text),
              match.groups.count == 3,
              let month = Int(match.groups[1]),
              let day = Int(match.groups[2]) else {
            return nil
        }

        var components = calendar.dateComponents([.year], from: referenceDate)
        components.calendar = calendar
        components.timeZone = calendar.timeZone
        if match.groups[0] == "明年" {
            components.year = (components.year ?? 0) + 1
        }
        components.month = month
        components.day = day
        components.hour = 12

        guard let date = components.date else {
            return nil
        }
        return TextAssistantDateParseResult(date: calendar.startOfDay(for: date), matchedText: match.text)
    }

    private func parseFullDate(in text: String) -> TextAssistantDateParseResult? {
        guard let match = firstMatch(pattern: "(\\d{4})年?(\\d{1,2})月(\\d{1,2})日?", in: text),
              match.groups.count == 3,
              let year = Int(match.groups[0]),
              let month = Int(match.groups[1]),
              let day = Int(match.groups[2]) else {
            return nil
        }

        var components = DateComponents()
        components.calendar = calendar
        components.timeZone = calendar.timeZone
        components.year = year
        components.month = month
        components.day = day
        components.hour = 12

        guard let date = components.date else {
            return nil
        }
        return TextAssistantDateParseResult(date: calendar.startOfDay(for: date), matchedText: match.text)
    }

    private func parseMonthDay(in text: String, referenceDate: Date) -> TextAssistantDateParseResult? {
        guard let match = firstMatch(pattern: "(\\d{1,2})月(\\d{1,2})日?", in: text),
              match.groups.count == 2,
              let month = Int(match.groups[0]),
              let day = Int(match.groups[1]) else {
            return nil
        }

        var components = calendar.dateComponents([.year], from: referenceDate)
        components.calendar = calendar
        components.timeZone = calendar.timeZone
        components.month = month
        components.day = day
        components.hour = 12

        guard var date = components.date else {
            return nil
        }
        date = calendar.startOfDay(for: date)

        if date < referenceDate,
           let nextYear = calendar.date(byAdding: .year, value: 1, to: date) {
            date = calendar.startOfDay(for: nextYear)
        }

        return TextAssistantDateParseResult(date: date, matchedText: match.text)
    }

    private func parseNamedHoliday(in text: String, referenceDate: Date) -> TextAssistantDateParseResult? {
        guard let match = namedHolidayMatch(in: text) else {
            return nil
        }

        let referenceYear = calendar.component(.year, from: referenceDate)
        let targetYear = resolvedYear(
            explicitYear: match.year,
            relativeOffset: match.relativeYearOffset,
            referenceYear: referenceYear
        )

        if let holiday = holidayDataProvider.firstOffDay(
            matching: match.canonicalName,
            inYear: targetYear,
            calendar: calendar
        ) {
            return TextAssistantDateParseResult(date: holiday.date, matchedText: holiday.info.name)
        }

        let fallback = match.fallback
        var components = DateComponents()
        components.calendar = calendar
        components.timeZone = calendar.timeZone
        components.year = targetYear
        components.month = fallback.month
        components.day = fallback.day
        components.hour = 12

        guard var date = components.date else {
            return nil
        }
        date = calendar.startOfDay(for: date)

        if match.year == nil, match.relativeYearOffset == nil, date < referenceDate,
           let nextYear = calendar.date(byAdding: .year, value: 1, to: date) {
            date = calendar.startOfDay(for: nextYear)
        }

        return TextAssistantDateParseResult(date: date, matchedText: fallback.matchedText)
    }

    private func namedHolidayMatch(in text: String) -> NamedHolidayMatch? {
        let holidays: [(keywords: [String], canonical: String, matchedText: String, month: Int, day: Int)] = [
            (["国庆"], "国庆", "国庆节", 10, 1),
            (["五一", "劳动节"], "劳动", "劳动节", 5, 1),
            (["元旦"], "元旦", "元旦", 1, 1),
            (["春节"], "春节", "春节", 2, 10),
            (["清明"], "清明", "清明节", 4, 5),
            (["端午"], "端午", "端午节", 6, 10),
            (["中秋"], "中秋", "中秋节", 9, 20)
        ]

        for holiday in holidays {
            if holiday.keywords.contains(where: { text.contains($0) }) {
                return NamedHolidayMatch(
                    canonicalName: holiday.canonical,
                    fallback: (holiday.month, holiday.day, holiday.matchedText),
                    year: parseExplicitYear(in: text),
                    relativeYearOffset: parseRelativeYearOffset(in: text)
                )
            }
        }

        return nil
    }

    private func parseExplicitYear(in text: String) -> Int? {
        guard let match = firstMatch(pattern: "(\\d{4})年", in: text),
              match.groups.isEmpty == false,
              let year = Int(match.groups[0]) else {
            return nil
        }
        return year
    }

    private func parseRelativeYearOffset(in text: String) -> Int? {
        if text.contains("前年") {
            return -2
        }
        if text.contains("去年") {
            return -1
        }
        if text.contains("今年") {
            return 0
        }
        if text.contains("明年") {
            return 1
        }
        if text.contains("后年") {
            return 2
        }
        return nil
    }

    private func resolvedYear(
        explicitYear: Int?,
        relativeOffset: Int?,
        referenceYear: Int
    ) -> Int {
        if let explicitYear {
            return explicitYear
        }
        if let relativeOffset {
            return referenceYear + relativeOffset
        }
        return referenceYear
    }

    private func mondayBasedOffset(for token: String) -> Int? {
        switch token {
        case "一":
            return 0
        case "二":
            return 1
        case "三":
            return 2
        case "四":
            return 3
        case "五":
            return 4
        case "六":
            return 5
        case "日", "天":
            return 6
        default:
            return nil
        }
    }

    private func firstMatch(pattern: String, in text: String) -> (text: String, groups: [String])? {
        guard let regex = try? NSRegularExpression(pattern: pattern) else {
            return nil
        }
        let nsText = text as NSString
        let range = NSRange(location: 0, length: nsText.length)
        guard let match = regex.firstMatch(in: text, range: range) else {
            return nil
        }

        let groups = (1..<match.numberOfRanges).compactMap { index -> String? in
            let range = match.range(at: index)
            guard range.location != NSNotFound else {
                return nil
            }
            return nsText.substring(with: range)
        }

        return (nsText.substring(with: match.range), groups)
    }
}

private struct NamedHolidayMatch {
    let canonicalName: String
    let fallback: (month: Int, day: Int, matchedText: String)
    let year: Int?
    let relativeYearOffset: Int?
}
