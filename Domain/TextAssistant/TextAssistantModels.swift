import Foundation

enum TextAssistantIntentKind: String, CaseIterable, Equatable {
    case addAnniversary
    case deleteAnniversary
    case deleteAllAnniversaries
    case queryAnniversary
    case queryRecentAnniversary
    case queryAllAnniversaries
    case queryWeekday
    case queryHoliday
    // 纪念日增强
    case editAnniversaryDate
    case editAnniversaryTitle
    case pinAnniversary
    case unpinAnniversary
    case searchAnniversary
    // 倒计时查询
    case countdownToDate
    case countdownFromDate
    // 日期计算
    case dateOffset
    case dateDiff
    case yearRemaining
    // 节假日扩展
    case queryNextHoliday
    case queryYearHolidayTotal
    case queryWeekMakeupWork
    // 黄历查询
    case queryAuspiciousDays     // 本月适合结婚的日子
    case queryDayAlmanac         // 5月12日适合做什么

    var displayName: String {
        switch self {
        case .addAnniversary:
            return "添加纪念日"
        case .deleteAnniversary:
            return "删除纪念日"
        case .deleteAllAnniversaries:
            return "删除全部纪念日"
        case .queryAnniversary:
            return "查询纪念日"
        case .queryRecentAnniversary:
            return "最近纪念日"
        case .queryAllAnniversaries:
            return "全部纪念日"
        case .queryWeekday:
            return "查询星期"
        case .queryHoliday:
            return "查询节假日"
        case .editAnniversaryDate:
            return "修改纪念日日期"
        case .editAnniversaryTitle:
            return "修改纪念日名称"
        case .pinAnniversary:
            return "置顶纪念日"
        case .unpinAnniversary:
            return "取消置顶"
        case .searchAnniversary:
            return "搜索纪念日"
        case .countdownToDate:
            return "倒计时"
        case .countdownFromDate:
            return "已过天数"
        case .dateOffset:
            return "日期加减"
        case .dateDiff:
            return "日期差"
        case .yearRemaining:
            return "年度倒计时"
        case .queryNextHoliday:
            return "下一个节假日"
        case .queryYearHolidayTotal:
            return "全年假期天数"
        case .queryWeekMakeupWork:
            return "本周调休"
        case .queryAuspiciousDays:
            return "黄历吉日"
        case .queryDayAlmanac:
            return "当日宜忌"
        }
    }
}

enum TextAssistantCommandField: String, Equatable {
    case title
    case date
    case newTitle
    case newDate
    case keyword
    case offsetDays
    case secondDate
}

struct ParsedTextAssistantCommand: Equatable {
    let rawText: String
    let normalizedText: String
    let kind: TextAssistantIntentKind
    let title: String?
    let date: Date?
    let matchedDateText: String?
    let requiresConfirmation: Bool
    let missingFields: [TextAssistantCommandField]
    // 扩展字段
    let newTitle: String?
    let newDate: Date?
    let keyword: String?
    let offsetDays: Int?
    let secondDate: Date?

    init(
        rawText: String,
        normalizedText: String,
        kind: TextAssistantIntentKind,
        title: String? = nil,
        date: Date? = nil,
        matchedDateText: String? = nil,
        requiresConfirmation: Bool = false,
        missingFields: [TextAssistantCommandField] = [],
        newTitle: String? = nil,
        newDate: Date? = nil,
        keyword: String? = nil,
        offsetDays: Int? = nil,
        secondDate: Date? = nil
    ) {
        self.rawText = rawText
        self.normalizedText = normalizedText
        self.kind = kind
        self.title = title
        self.date = date
        self.matchedDateText = matchedDateText
        self.requiresConfirmation = requiresConfirmation
        self.missingFields = missingFields
        self.newTitle = newTitle
        self.newDate = newDate
        self.keyword = keyword
        self.offsetDays = offsetDays
        self.secondDate = secondDate
    }
}

enum TextAssistantParserError: LocalizedError, Equatable {
    case emptyInput
    case unsupportedIntent
    case missingDate
    case missingTitle

    var errorDescription: String? {
        switch self {
        case .emptyInput:
            return "请输入一句指令"
        case .unsupportedIntent:
            return "暂时还不支持这类指令，请重新输入完整指令"
        case .missingDate:
            return "没有识别到日期，请重新输入完整指令"
        case .missingTitle:
            return "没有识别到纪念日名称，请重新输入完整指令"
        }
    }
}

struct TextAssistantDateParseResult: Equatable {
    let date: Date
    let matchedText: String
}

struct TextAssistantAnniversaryMatch: Equatable, Identifiable {
    let id: UUID
    let title: String
    let targetDate: Date
}

enum TextAssistantPendingAction: Equatable {
    case addAnniversary(title: String, date: Date)
    case deleteAnniversary(match: TextAssistantAnniversaryMatch)
    case deleteAllAnniversaries(matches: [TextAssistantAnniversaryMatch])
    case chooseAnniversaryToDelete(matches: [TextAssistantAnniversaryMatch])
    case editAnniversaryDate(match: TextAssistantAnniversaryMatch, newDate: Date)
    case editAnniversaryTitle(match: TextAssistantAnniversaryMatch, newTitle: String)
    case pinAnniversary(match: TextAssistantAnniversaryMatch)
    case unpinAnniversary(match: TextAssistantAnniversaryMatch)
    case chooseAnniversaryToEdit(matches: [TextAssistantAnniversaryMatch], editKind: AnniversaryEditKind)
}

enum AnniversaryEditKind: Equatable {
    case date(newDate: Date)
    case title(newTitle: String)
    case pin
    case unpin
}

enum TextAssistantExecutionResult: Equatable {
    case message(title: String, message: String)
    case needsConfirmation(title: String, message: String, action: TextAssistantPendingAction)
}

enum TextAssistantExecutionError: LocalizedError, Equatable {
    case missingDate
    case missingTitle
    case missingKeyword
    case missingNewDate
    case missingNewTitle
    case missingOffsetDays
    case missingSecondDate
    case notFound
    case saveFailed(String)
    case unauthorized

    var errorDescription: String? {
        switch self {
        case .missingDate:
            return "没有识别到日期，请重新输入完整指令"
        case .missingTitle:
            return "没有识别到纪念日名称，请重新输入完整指令"
        case .missingKeyword:
            return "没有识别到搜索关键词，请重新输入"
        case .missingNewDate:
            return "没有识别到新日期，请重新输入完整指令"
        case .missingNewTitle:
            return "没有识别到新名称，请重新输入完整指令"
        case .missingOffsetDays:
            return "没有识别到天数，请重新输入完整指令"
        case .missingSecondDate:
            return "没有识别到第二个日期，请重新输入完整指令"
        case .notFound:
            return "没有找到匹配的纪念日"
        case let .saveFailed(message):
            return "操作没有保存成功：\(message)"
        case .unauthorized:
            return "会员状态已失效，请重新开通后再操作"
        }
    }
}
