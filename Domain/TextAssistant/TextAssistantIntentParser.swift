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

        // ── 黄历查询 ────────────────────────────────────────────────
        // 单日宜忌：「5月12日适合做什么」「5月12日宜什么」
        if isDayAlmanacQuery(normalizedText), let dateResult {
            return ParsedTextAssistantCommand(
                rawText: rawText,
                normalizedText: normalizedText,
                kind: .queryDayAlmanac,
                date: dateResult.date,
                matchedDateText: dateResult.matchedText,
                requiresConfirmation: false
            )
        }

        // 月份吉日：「本月适合结婚的日子」「下个月适合搬家的吉日」
        if let almanacResult = parseAuspiciousDaysQuery(normalizedText, referenceDate: referenceDate) {
            return ParsedTextAssistantCommand(
                rawText: rawText,
                normalizedText: normalizedText,
                kind: .queryAuspiciousDays,
                date: almanacResult.monthStart,
                requiresConfirmation: false,
                keyword: almanacResult.eventKind.rawValue
            )
        }

        // ── 节假日扩展 ──────────────────────────────────────────────
        if isNextHolidayQuery(normalizedText) {
            return ParsedTextAssistantCommand(
                rawText: rawText,
                normalizedText: normalizedText,
                kind: .queryNextHoliday,
                requiresConfirmation: false
            )
        }

        if isYearHolidayTotalQuery(normalizedText) {
            return ParsedTextAssistantCommand(
                rawText: rawText,
                normalizedText: normalizedText,
                kind: .queryYearHolidayTotal,
                date: dateResult?.date ?? calendar.startOfDay(for: referenceDate),
                requiresConfirmation: false
            )
        }

        if isWeekMakeupWorkQuery(normalizedText) {
            return ParsedTextAssistantCommand(
                rawText: rawText,
                normalizedText: normalizedText,
                kind: .queryWeekMakeupWork,
                date: dateResult?.date ?? calendar.startOfDay(for: referenceDate),
                requiresConfirmation: false
            )
        }

        // ── 日期计算 ────────────────────────────────────────────────
        if isYearRemainingQuery(normalizedText) {
            return ParsedTextAssistantCommand(
                rawText: rawText,
                normalizedText: normalizedText,
                kind: .yearRemaining,
                date: calendar.startOfDay(for: referenceDate),
                requiresConfirmation: false
            )
        }

        if let diffResult = parseDateDiff(normalizedText, referenceDate: referenceDate) {
            return diffResult.toCommand(rawText: rawText, normalizedText: normalizedText)
        }

        if let offsetResult = parseDateOffset(normalizedText, referenceDate: referenceDate) {
            return offsetResult.toCommand(rawText: rawText, normalizedText: normalizedText)
        }

        // ── 倒计时查询 ──────────────────────────────────────────────
        if isCountdownFromQuery(normalizedText) {
            guard let dateResult else {
                throw TextAssistantParserError.missingDate
            }
            return ParsedTextAssistantCommand(
                rawText: rawText,
                normalizedText: normalizedText,
                kind: .countdownFromDate,
                date: dateResult.date,
                matchedDateText: dateResult.matchedText,
                requiresConfirmation: false
            )
        }

        if isCountdownToQuery(normalizedText) {
            guard let dateResult else {
                throw TextAssistantParserError.missingDate
            }
            return ParsedTextAssistantCommand(
                rawText: rawText,
                normalizedText: normalizedText,
                kind: .countdownToDate,
                date: dateResult.date,
                matchedDateText: dateResult.matchedText,
                requiresConfirmation: false
            )
        }

        // ── 星期查询 ────────────────────────────────────────────────
        if isWeekdayQuery(normalizedText) {
            guard let dateResult else {
                throw TextAssistantParserError.missingDate
            }
            return ParsedTextAssistantCommand(
                rawText: rawText,
                normalizedText: normalizedText,
                kind: .queryWeekday,
                date: dateResult.date,
                matchedDateText: dateResult.matchedText,
                requiresConfirmation: false
            )
        }

        // ── 节假日查询 ──────────────────────────────────────────────
        if isHolidayQuery(normalizedText) {
            guard let dateResult else {
                throw TextAssistantParserError.missingDate
            }
            return ParsedTextAssistantCommand(
                rawText: rawText,
                normalizedText: normalizedText,
                kind: .queryHoliday,
                date: dateResult.date,
                matchedDateText: dateResult.matchedText,
                requiresConfirmation: false
            )
        }

        // ── 纪念日增强：搜索 ────────────────────────────────────────
        if isSearchAnniversary(normalizedText) {
            let keyword = extractSearchKeyword(from: normalizedText)
            guard let keyword else {
                throw TextAssistantParserError.missingTitle
            }
            return ParsedTextAssistantCommand(
                rawText: rawText,
                normalizedText: normalizedText,
                kind: .searchAnniversary,
                requiresConfirmation: false,
                keyword: keyword
            )
        }

        // ── 纪念日增强：置顶 / 取消置顶 ────────────────────────────
        if isPinAnniversary(normalizedText) {
            let title = extractTitle(from: normalizedText, dateText: dateResult?.matchedText, keywords: pinKeywords)
            guard title != nil || dateResult != nil else {
                throw TextAssistantParserError.missingTitle
            }
            return ParsedTextAssistantCommand(
                rawText: rawText,
                normalizedText: normalizedText,
                kind: .pinAnniversary,
                title: title,
                date: dateResult?.date,
                matchedDateText: dateResult?.matchedText,
                requiresConfirmation: true
            )
        }

        if isUnpinAnniversary(normalizedText) {
            let title = extractTitle(from: normalizedText, dateText: dateResult?.matchedText, keywords: unpinKeywords)
            guard title != nil || dateResult != nil else {
                throw TextAssistantParserError.missingTitle
            }
            return ParsedTextAssistantCommand(
                rawText: rawText,
                normalizedText: normalizedText,
                kind: .unpinAnniversary,
                title: title,
                date: dateResult?.date,
                matchedDateText: dateResult?.matchedText,
                requiresConfirmation: true
            )
        }

        // ── 纪念日增强：修改日期 ────────────────────────────────────
        if isEditAnniversaryDate(normalizedText) {
            let parsed = parseEditDateCommand(normalizedText, referenceDate: referenceDate)
            guard let parsed else {
                throw TextAssistantParserError.missingDate
            }
            return ParsedTextAssistantCommand(
                rawText: rawText,
                normalizedText: normalizedText,
                kind: .editAnniversaryDate,
                title: parsed.title,
                date: parsed.oldDate,
                requiresConfirmation: true,
                newDate: parsed.newDate
            )
        }

        // ── 纪念日增强：修改名称 ────────────────────────────────────
        if isEditAnniversaryTitle(normalizedText) {
            let parsed = parseEditTitleCommand(normalizedText)
            guard let parsed else {
                throw TextAssistantParserError.missingTitle
            }
            return ParsedTextAssistantCommand(
                rawText: rawText,
                normalizedText: normalizedText,
                kind: .editAnniversaryTitle,
                title: parsed.oldTitle,
                date: dateResult?.date,
                requiresConfirmation: true,
                newTitle: parsed.newTitle
            )
        }

        // ── 最近纪念日 ──────────────────────────────────────────────
        if isRecentAnniversaryQuery(normalizedText) {
            return ParsedTextAssistantCommand(
                rawText: rawText,
                normalizedText: normalizedText,
                kind: .queryRecentAnniversary,
                date: calendar.startOfDay(for: referenceDate),
                matchedDateText: "最近",
                requiresConfirmation: false
            )
        }

        // ── 查询某天纪念日 ──────────────────────────────────────────
        if isAnniversaryQuery(normalizedText) {
            guard let dateResult else {
                throw TextAssistantParserError.missingDate
            }
            return ParsedTextAssistantCommand(
                rawText: rawText,
                normalizedText: normalizedText,
                kind: .queryAnniversary,
                date: dateResult.date,
                matchedDateText: dateResult.matchedText,
                requiresConfirmation: false
            )
        }

        // ── 删除全部 ────────────────────────────────────────────────
        if isDeleteAllAnniversaries(normalizedText) {
            return ParsedTextAssistantCommand(
                rawText: rawText,
                normalizedText: normalizedText,
                kind: .deleteAllAnniversaries,
                requiresConfirmation: true
            )
        }

        // ── 删除单条 ────────────────────────────────────────────────
        if containsAny(normalizedText, keywords: deleteKeywords) {
            let title = extractTitle(
                from: normalizedText,
                dateText: dateResult?.matchedText,
                keywords: deleteKeywords
            )
            guard dateResult != nil || title != nil else {
                throw TextAssistantParserError.missingTitle
            }
            return ParsedTextAssistantCommand(
                rawText: rawText,
                normalizedText: normalizedText,
                kind: .deleteAnniversary,
                title: title,
                date: dateResult?.date,
                matchedDateText: dateResult?.matchedText,
                requiresConfirmation: true
            )
        }

        // ── 查询全部 ────────────────────────────────────────────────
        if isQueryAllAnniversaries(normalizedText) {
            return ParsedTextAssistantCommand(
                rawText: rawText,
                normalizedText: normalizedText,
                kind: .queryAllAnniversaries,
                requiresConfirmation: false
            )
        }

        // ── 添加纪念日 ──────────────────────────────────────────────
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

            return ParsedTextAssistantCommand(
                rawText: rawText,
                normalizedText: normalizedText,
                kind: .addAnniversary,
                title: title,
                date: dateResult.date,
                matchedDateText: dateResult.matchedText,
                requiresConfirmation: true
            )
        }

        throw TextAssistantParserError.unsupportedIntent
    }

    // MARK: - Intent detection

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

    // 修改日期：「把结婚纪念日改为7月1日」「修改结婚纪念日为7月1日」
    private func isEditAnniversaryDate(_ text: String) -> Bool {
        containsAny(text, keywords: editKeywords) && containsAny(text, keywords: editDateMarkers)
    }

    // 修改名称：「把结婚纪念日改名为周年纪念」「将结婚纪念日重命名为周年纪念」
    private func isEditAnniversaryTitle(_ text: String) -> Bool {
        containsAny(text, keywords: editKeywords) && containsAny(text, keywords: editTitleMarkers)
    }

    private func isPinAnniversary(_ text: String) -> Bool {
        containsAny(text, keywords: pinKeywords)
            && !containsAny(text, keywords: unpinKeywords)
    }

    private func isUnpinAnniversary(_ text: String) -> Bool {
        containsAny(text, keywords: unpinKeywords)
    }

    private func isSearchAnniversary(_ text: String) -> Bool {
        containsAny(text, keywords: searchKeywords) && containsAny(text, keywords: anniversaryWords)
    }

    // 倒计时：「距离端午节还有几天」「端午节还有多久」
    private func isCountdownToQuery(_ text: String) -> Bool {
        containsAny(text, keywords: countdownToKeywords)
    }

    // 已过天数：「今天距离元旦过了多少天」「元旦过去多少天了」
    private func isCountdownFromQuery(_ text: String) -> Bool {
        containsAny(text, keywords: countdownFromKeywords)
    }

    // 年度倒计时：「今年还剩多少天」
    private func isYearRemainingQuery(_ text: String) -> Bool {
        (text.contains("今年") || text.contains("这一年")) &&
        containsAny(text, keywords: ["还剩", "剩余", "还有多少天", "还有几天"])
    }

    // 下一个节假日
    private func isNextHolidayQuery(_ text: String) -> Bool {
        containsAny(text, keywords: ["下一个", "下个", "最近的", "最近一个"]) &&
        containsAny(text, keywords: ["节假日", "假期", "节日", "法定"])
    }

    // 今年放几天假
    private func isYearHolidayTotalQuery(_ text: String) -> Bool {
        containsAny(text, keywords: ["今年", "明年", "去年", "这一年"]) &&
        containsAny(text, keywords: ["放几天", "放多少天", "假期天数", "共放假", "一共放"])
    }

    // 本周调休
    private func isWeekMakeupWorkQuery(_ text: String) -> Bool {
        containsAny(text, keywords: ["这周", "本周", "这个星期", "本星期"]) &&
        containsAny(text, keywords: ["调休", "补班", "上班"])
    }

    // MARK: - Date diff / offset parsing

    private struct DateDiffParseResult {
        let fromDate: Date
        let toDate: Date

        func toCommand(rawText: String, normalizedText: String) -> ParsedTextAssistantCommand {
            ParsedTextAssistantCommand(
                rawText: rawText,
                normalizedText: normalizedText,
                kind: .dateDiff,
                date: fromDate,
                requiresConfirmation: false,
                secondDate: toDate
            )
        }
    }

    private struct DateOffsetParseResult {
        let baseDate: Date
        let offsetDays: Int

        func toCommand(rawText: String, normalizedText: String) -> ParsedTextAssistantCommand {
            ParsedTextAssistantCommand(
                rawText: rawText,
                normalizedText: normalizedText,
                kind: .dateOffset,
                date: baseDate,
                requiresConfirmation: false,
                offsetDays: offsetDays
            )
        }
    }

    /// 解析「X月X日到Y月Y日有多少天」「从X到Y相差几天」
    private func parseDateDiff(_ text: String, referenceDate: Date) -> DateDiffParseResult? {
        guard containsAny(text, keywords: ["到", "至", "和", "与"]),
              containsAny(text, keywords: ["多少天", "几天", "相差", "差几天", "差多少天"]) else {
            return nil
        }

        let dateParser = TextAssistantDateParser(calendar: calendar)
        // 尝试提取两个日期：先找第一个，再在剩余文本中找第二个
        guard let firstResult = dateParser.parseDate(in: text, referenceDate: referenceDate) else {
            return nil
        }

        // 移除第一个日期文本后再解析第二个
        let remaining = text.replacingOccurrences(of: firstResult.matchedText, with: "")
        guard let secondResult = dateParser.parseDate(in: remaining, referenceDate: referenceDate),
              secondResult.date != firstResult.date else {
            return nil
        }

        let from = min(firstResult.date, secondResult.date)
        let to = max(firstResult.date, secondResult.date)
        return DateDiffParseResult(fromDate: from, toDate: to)
    }

    /// 解析「6月27日加30天是哪天」「今天减7天」
    private func parseDateOffset(_ text: String, referenceDate: Date) -> DateOffsetParseResult? {
        // 匹配「加N天」或「减N天」
        guard let regex = try? NSRegularExpression(pattern: "([加减+-])(\\d+)天") else {
            return nil
        }
        let nsText = text as NSString
        guard let match = regex.firstMatch(in: text, range: NSRange(location: 0, length: nsText.length)),
              match.numberOfRanges >= 3 else {
            return nil
        }
        let sign = nsText.substring(with: match.range(at: 1))
        let daysStr = nsText.substring(with: match.range(at: 2))
        guard let days = Int(daysStr) else {
            return nil
        }
        let offsetDays = (sign == "减" || sign == "-") ? -days : days

        let dateParser = TextAssistantDateParser(calendar: calendar)
        let baseDate = dateParser.parseDate(in: text, referenceDate: referenceDate)?.date
            ?? calendar.startOfDay(for: referenceDate)

        return DateOffsetParseResult(baseDate: baseDate, offsetDays: offsetDays)
    }

    // MARK: - Edit command parsing

    private struct EditDateParseResult {
        let title: String?
        let oldDate: Date?
        let newDate: Date
    }

    private struct EditTitleParseResult {
        let oldTitle: String
        let newTitle: String
    }

    /// 解析「把结婚纪念日改为7月1日」「修改结婚纪念日日期为7月1日」
    private func parseEditDateCommand(_ text: String, referenceDate: Date) -> EditDateParseResult? {
        let dateParser = TextAssistantDateParser(calendar: calendar)

        // 找「为/成/到」后面的新日期
        let newDateMarkers = ["改为", "改成", "修改为", "修改成", "更新为", "更新成", "调整为", "调整到", "换成", "换为"]
        var newDateText: String?
        for marker in newDateMarkers {
            if let range = text.range(of: marker) {
                let after = String(text[range.upperBound...])
                if let result = dateParser.parseDate(in: after, referenceDate: referenceDate) {
                    newDateText = result.matchedText
                    let newDate = result.date
                    // 提取标题：去掉 marker 后面的日期和 marker 本身
                    var titleText = text
                    titleText = titleText.replacingOccurrences(of: marker + after, with: "")
                    let title = extractTitle(from: titleText, dateText: nil, keywords: editKeywords + editDateMarkers)
                    return EditDateParseResult(title: title?.isEmpty == false ? title : nil, oldDate: nil, newDate: newDate)
                }
            }
        }
        _ = newDateText
        return nil
    }

    /// 解析「把结婚纪念日改名为周年纪念」「将结婚纪念日重命名为周年纪念」
    private func parseEditTitleCommand(_ text: String) -> EditTitleParseResult? {
        let markers = ["改名为", "改名叫", "重命名为", "重命名叫", "更名为", "更名叫", "改叫", "改为"]
        for marker in markers {
            if let range = text.range(of: marker) {
                let newTitle = String(text[range.upperBound...])
                    .trimmingCharacters(in: CharacterSet(charactersIn: "，。,.、：:；;「」''\"' "))
                let before = String(text[..<range.lowerBound])
                let oldTitle = extractTitle(from: before, dateText: nil, keywords: editKeywords + editTitleMarkers)
                if let oldTitle, !oldTitle.isEmpty, !newTitle.isEmpty {
                    return EditTitleParseResult(oldTitle: oldTitle, newTitle: newTitle)
                }
            }
        }
        return nil
    }

    // MARK: - Keyword extraction

    private func extractSearchKeyword(from text: String) -> String? {
        var result = text
        for keyword in searchKeywords {
            result = result.replacingOccurrences(of: keyword, with: "")
        }
        for word in anniversaryWords {
            result = result.replacingOccurrences(of: word, with: "")
        }
        let fillers = ["帮我", "给我", "我想", "请", "的", "一下", "包含", "含有", "有"]
        for filler in fillers {
            result = result.replacingOccurrences(of: filler, with: "")
        }
        result = result.trimmingCharacters(in: CharacterSet(charactersIn: "，。,.、：:；;「」''\"' "))
        return result.isEmpty ? nil : result
    }

    // MARK: - Shared helpers (unchanged from original)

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
        if text.contains("前年") { return referenceYear - 2 }
        if text.contains("去年") { return referenceYear - 1 }
        if text.contains("今年") { return referenceYear }
        if text.contains("明年") { return referenceYear + 1 }
        if text.contains("后年") { return referenceYear + 2 }
        return nil
    }

    private func holidayName(in text: String) -> String? {
        holidayNames.first { text.contains($0) }
    }

    private func isHolidayName(_ text: String) -> Bool {
        holidayNames.contains { text.contains($0) || $0.contains(text) }
    }

    private func isGenericAnniversaryTitle(_ title: String?) -> Bool {
        guard let title else { return false }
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
            "设置", "设为", "把", "这个", "那个", "需要", "要", "将"
        ]
        for filler in fillers {
            title = title.replacingOccurrences(of: filler, with: "")
        }

        title = title.trimmingCharacters(in: CharacterSet(charactersIn: "，。,.、：:；;「」『』\u{201C}\u{201D}\"' "))
        return title.isEmpty ? nil : title
    }

    // MARK: - Keyword tables

    private let addKeywords = ["添加", "新增", "加一个", "记一下", "帮我记", "创建"]
    private let deleteKeywords = ["删除", "删掉", "取消", "移除", "不要了"]
    private let editKeywords = ["修改", "更改", "更新", "调整", "把", "将", "改"]
    private let editDateMarkers = ["改为", "改成", "修改为", "修改成", "更新为", "更新成", "调整为", "调整到", "换成", "换为", "日期"]
    private let editTitleMarkers = ["改名", "重命名", "更名", "改叫", "改为", "叫做"]
    private let pinKeywords = ["置顶", "固定", "星标"]
    private let unpinKeywords = ["取消置顶", "取消固定", "取消星标", "撤销置顶"]
    private let searchKeywords = ["搜索", "查找", "找一下", "找找", "搜一下"]
    private let countdownToKeywords = ["还有几天", "还有多久", "距离", "倒计时", "还剩几天", "还剩多少天"]
    private let countdownFromKeywords = ["过了多少天", "过去多少天", "已经过了", "过了几天", "过去几天", "距今多少天"]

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
    private let queryKeywords = ["查询", "查看", "看看", "列出", "显示", "有什么", "有哪些"]
    private let anniversaryWords = ["纪念日", "倒数日", "日程"]
    private let holidayNames = [
        "元旦", "春节", "清明节", "清明", "劳动节", "五一", "端午节", "端午",
        "中秋节", "中秋", "国庆节", "国庆"
    ]

    // MARK: - 黄历查询

    private struct AuspiciousDaysParseResult {
        let monthStart: Date
        let eventKind: AlmanacEventKind
    }

    /// 识别「本月/下个月/X月 适合 Y 的日子」
    private func parseAuspiciousDaysQuery(
        _ text: String,
        referenceDate: Date
    ) -> AuspiciousDaysParseResult? {
        // 必须包含吉日相关词
        guard containsAny(text, keywords: almanacQueryKeywords) else { return nil }
        // 必须能识别出事件类型
        guard let eventKind = AlmanacEventKind.detect(in: text) else { return nil }

        let monthStart = resolveQueryMonth(from: text, referenceDate: referenceDate)
        return AuspiciousDaysParseResult(monthStart: monthStart, eventKind: eventKind)
    }

    /// 识别「X月X日适合做什么」「X月X日宜什么」
    private func isDayAlmanacQuery(_ text: String) -> Bool {
        containsAny(text, keywords: ["适合做什么", "宜什么", "宜忌", "今天宜", "今天适合", "这天适合", "这天宜"])
    }

    /// 解析查询月份，返回该月第一天
    private func resolveQueryMonth(from text: String, referenceDate: Date) -> Date {
        let today = calendar.startOfDay(for: referenceDate)
        var components = calendar.dateComponents([.year, .month], from: today)

        // 「下个月」「下月」
        if text.contains("下个月") || text.contains("下月") {
            components.month = (components.month ?? 1) + 1
            if (components.month ?? 1) > 12 {
                components.month = 1
                components.year = (components.year ?? 2026) + 1
            }
            components.day = 1
            return calendar.date(from: components) ?? today
        }

        // 「明年X月」
        if text.contains("明年") {
            components.year = (components.year ?? 2026) + 1
        }

        // 「X月」（中文数字或阿拉伯数字）
        if let regex = try? NSRegularExpression(pattern: "(\\d{1,2})月"),
           let match = regex.firstMatch(in: text, range: NSRange(text.startIndex..., in: text)),
           let range = Range(match.range(at: 1), in: text),
           let month = Int(text[range]) {
            components.month = month
            components.day = 1
            return calendar.date(from: components) ?? today
        }

        // 「本月」「这个月」→ 当前月
        components.day = 1
        return calendar.date(from: components) ?? today
    }

    private let almanacQueryKeywords = [
        "适合", "吉日", "黄历", "宜", "好日子", "哪天好", "哪几天"
    ]
}
