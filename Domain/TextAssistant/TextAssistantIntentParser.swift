import Foundation

struct TextAssistantIntentParser {
    var calendar: Calendar = .appGregorian
    var normalizer = CommandTextNormalizer()
    var holidayDataProvider = HolidayDataProvider()

    func parse(_ rawText: String, referenceDate: Date) throws -> ParsedTextAssistantCommand {
        let trimmed = rawText.trimmingCharacters(in: .whitespacesAndNewlines)
        guard trimmed.isEmpty == false else {
            throw TextAssistantParserError.emptyInput
        }

        let normalizedText = normalizer.normalize(trimmed)
        let dateResult = parseHolidayOffDay(
            in: normalizedText,
            referenceDate: referenceDate
        ) ?? TextAssistantDateParser(calendar: calendar).parseDate(
            in: normalizedText,
            referenceDate: referenceDate
        )

        if isWeekdayQuery(normalizedText) {
            guard let dateResult else {
                throw TextAssistantParserError.missingDate
            }
            return makeCommand(
                rawText: rawText,
                normalizedText: normalizedText,
                kind: .queryWeekday,
                title: nil,
                dateResult: dateResult,
                requiresConfirmation: false
            )
        }

        if isHolidayQuery(normalizedText) {
            guard let dateResult else {
                throw TextAssistantParserError.missingDate
            }
            return makeCommand(
                rawText: rawText,
                normalizedText: normalizedText,
                kind: .queryHoliday,
                title: nil,
                dateResult: dateResult,
                requiresConfirmation: false
            )
        }

        if isRecentAnniversaryQuery(normalizedText) {
            return makeCommand(
                rawText: rawText,
                normalizedText: normalizedText,
                kind: .queryRecentAnniversary,
                title: nil,
                dateResult: TextAssistantDateParseResult(
                    date: calendar.startOfDay(for: referenceDate),
                    matchedText: "最近"
                ),
                requiresConfirmation: false
            )
        }

        if isAnniversaryQuery(normalizedText) {
            guard let dateResult else {
                throw TextAssistantParserError.missingDate
            }
            return makeCommand(
                rawText: rawText,
                normalizedText: normalizedText,
                kind: .queryAnniversary,
                title: nil,
                dateResult: dateResult,
                requiresConfirmation: false
            )
        }

        if isDeleteAllAnniversaries(normalizedText) {
            return makeCommand(
                rawText: rawText,
                normalizedText: normalizedText,
                kind: .deleteAllAnniversaries,
                title: nil,
                dateResult: nil,
                requiresConfirmation: true
            )
        }

        if containsAny(normalizedText, keywords: deleteKeywords) {
            let title = extractTitle(
                from: normalizedText,
                dateText: dateResult?.matchedText,
                keywords: deleteKeywords
            )
            guard dateResult != nil || title != nil else {
                throw TextAssistantParserError.missingTitle
            }
            return makeCommand(
                rawText: rawText,
                normalizedText: normalizedText,
                kind: .deleteAnniversary,
                title: title,
                dateResult: dateResult,
                requiresConfirmation: true
            )
        }

        if isQueryAllAnniversaries(normalizedText) {
            return makeCommand(
                rawText: rawText,
                normalizedText: normalizedText,
                kind: .queryAllAnniversaries,
                title: nil,
                dateResult: nil,
                requiresConfirmation: false
            )
        }

        if containsAny(normalizedText, keywords: addKeywords) {
            guard let dateResult else {
                throw TextAssistantParserError.missingDate
            }

            var title = extractTitle(
                from: normalizedText,
                dateText: dateResult.matchedText,
                keywords: addKeywords
            )
            if isGenericAnniversaryTitle(title), isHolidayName(dateResult.matchedText) {
                title = dateResult.matchedText
            }
            guard let title else {
                throw TextAssistantParserError.missingTitle
            }

            return makeCommand(
                rawText: rawText,
                normalizedText: normalizedText,
                kind: .addAnniversary,
                title: title,
                dateResult: dateResult,
                requiresConfirmation: true
            )
        }

        throw TextAssistantParserError.unsupportedIntent
    }

    private func makeCommand(
        rawText: String,
        normalizedText: String,
        kind: TextAssistantIntentKind,
        title: String?,
        dateResult: TextAssistantDateParseResult?,
        requiresConfirmation: Bool
    ) -> ParsedTextAssistantCommand {
        var missingFields: [TextAssistantCommandField] = []
        if kind == .addAnniversary, title == nil {
            missingFields.append(.title)
        }
        let needsDate = [
            TextAssistantIntentKind.addAnniversary,
            .queryWeekday,
            .queryHoliday,
            .queryAnniversary
        ].contains(kind)
        if needsDate, dateResult == nil {
            missingFields.append(.date)
        }

        return ParsedTextAssistantCommand(
            rawText: rawText,
            normalizedText: normalizedText,
            kind: kind,
            title: title,
            date: dateResult?.date,
            matchedDateText: dateResult?.matchedText,
            requiresConfirmation: requiresConfirmation,
            missingFields: missingFields
        )
    }

    private func isWeekdayQuery(_ text: String) -> Bool {
        text.contains("星期几")
    }

    private func isHolidayQuery(_ text: String) -> Bool {
        if containsAny(text, keywords: holidayKeywords) {
            return true
        }

        if holidayName(in: text) != nil,
           containsAny(text, keywords: holidayDateQueryKeywords) {
            return true
        }

        return false
    }

    private func isDeleteAllAnniversaries(_ text: String) -> Bool {
        containsAny(text, keywords: deleteKeywords)
            && containsAny(text, keywords: ["全部", "所有"])
            && containsAny(text, keywords: anniversaryWords)
    }

    private func isQueryAllAnniversaries(_ text: String) -> Bool {
        containsAny(text, keywords: queryKeywords)
            && containsAny(text, keywords: ["全部", "所有"])
            && containsAny(text, keywords: anniversaryWords)
    }

    private func isRecentAnniversaryQuery(_ text: String) -> Bool {
        containsAny(text, keywords: ["最近"]) && containsAny(text, keywords: anniversaryQueryKeywords)
    }

    private func isAnniversaryQuery(_ text: String) -> Bool {
        containsAny(text, keywords: anniversaryQueryKeywords)
    }

    private func parseHolidayOffDay(in text: String, referenceDate: Date) -> TextAssistantDateParseResult? {
        guard let holidayName = holidayName(in: text) else {
            return nil
        }

        let referenceYear = calendar.component(.year, from: referenceDate)
        if let targetYear = explicitYear(in: text) ?? relativeYear(in: text, referenceYear: referenceYear) {
            if let holiday = holidayDataProvider.firstOffDay(
                matching: holidayName,
                inYear: targetYear,
                calendar: calendar
            ) {
                return TextAssistantDateParseResult(date: holiday.date, matchedText: holiday.info.name)
            }
        }

        if let holiday = holidayDataProvider.nextOffDay(
            matching: holidayName,
            on: referenceDate,
            calendar: calendar
        ) {
            return TextAssistantDateParseResult(date: holiday.date, matchedText: holiday.info.name)
        }

        return nil
    }

    private func explicitYear(in text: String) -> Int? {
        guard let regex = try? NSRegularExpression(pattern: "(\\d{4})年") else {
            return nil
        }
        let nsText = text as NSString
        guard let match = regex.firstMatch(in: text, range: NSRange(location: 0, length: nsText.length)),
              match.numberOfRanges >= 2,
              match.range(at: 1).location != NSNotFound else {
            return nil
        }
        return Int(nsText.substring(with: match.range(at: 1)))
    }

    private func relativeYear(in text: String, referenceYear: Int) -> Int? {
        if text.contains("前年") {
            return referenceYear - 2
        }
        if text.contains("去年") {
            return referenceYear - 1
        }
        if text.contains("今年") {
            return referenceYear
        }
        if text.contains("明年") {
            return referenceYear + 1
        }
        if text.contains("后年") {
            return referenceYear + 2
        }
        return nil
    }

    private func holidayName(in text: String) -> String? {
        holidayNames.first { text.contains($0) }
    }

    private func isHolidayName(_ text: String) -> Bool {
        holidayNames.contains { text.contains($0) || $0.contains(text) }
    }

    private func isGenericAnniversaryTitle(_ title: String?) -> Bool {
        guard let title else {
            return false
        }
        return ["纪念日", "倒数日", "日程", "提醒"].contains(title)
    }

    private func containsAny(_ text: String, keywords: [String]) -> Bool {
        keywords.contains { text.contains($0) }
    }

    private func extractTitle(
        from normalizedText: String,
        dateText: String?,
        keywords: [String]
    ) -> String? {
        var title = normalizedText

        if let dateText {
            title = title.replacingOccurrences(of: dateText, with: "")
        }

        for keyword in keywords {
            title = title.replacingOccurrences(of: keyword, with: "")
        }

        let fillers = [
            "帮我", "给我", "我想", "请", "在", "的", "一个", "一下", "日子", "提醒",
            "设置", "设为", "把", "这个", "那个", "需要", "要"
        ]
        for filler in fillers {
            title = title.replacingOccurrences(of: filler, with: "")
        }

        title = title.trimmingCharacters(in: CharacterSet(charactersIn: "，。,.、：:；;「」『』“”\"' "))
        return title.isEmpty ? nil : title
    }

    private let addKeywords = [
        "添加", "新增", "加一个", "记一下", "帮我记", "创建"
    ]

    private let deleteKeywords = [
        "删除", "删掉", "取消", "移除", "不要了"
    ]

    private let holidayKeywords = [
        "放假吗", "放几天", "是不是节假日", "节假日", "什么节日", "节日"
    ]

    private let holidayDateQueryKeywords = [
        "是哪天", "哪天", "是几号", "几号", "是哪一天", "哪一天", "什么时候"
    ]

    private let anniversaryQueryKeywords = [
        "什么日子", "是什么日子", "什么纪念日", "有什么纪念日", "有哪些纪念日",
        "什么倒数日", "有什么倒数日", "有哪些倒数日", "日程"
    ]

    private let queryKeywords = [
        "查询", "查看", "看看", "列出", "显示", "有什么", "有哪些"
    ]

    private let anniversaryWords = [
        "纪念日", "倒数日", "日程"
    ]

    private let holidayNames = [
        "元旦", "春节", "清明节", "清明", "劳动节", "五一", "端午节", "端午",
        "中秋节", "中秋", "国庆节", "国庆"
    ]
}
