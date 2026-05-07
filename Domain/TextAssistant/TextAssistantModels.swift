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
        }
    }
}

enum TextAssistantCommandField: String, Equatable {
    case title
    case date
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
}

enum TextAssistantExecutionResult: Equatable {
    case message(title: String, message: String)
    case needsConfirmation(title: String, message: String, action: TextAssistantPendingAction)
}

enum TextAssistantExecutionError: LocalizedError, Equatable {
    case missingDate
    case missingTitle
    case notFound
    case saveFailed(String)

    var errorDescription: String? {
        switch self {
        case .missingDate:
            return "没有识别到日期，请重新输入完整指令"
        case .missingTitle:
            return "没有识别到纪念日名称，请重新输入完整指令"
        case .notFound:
            return "没有找到匹配的纪念日"
        case let .saveFailed(message):
            return "操作没有保存成功：\(message)"
        }
    }
}
