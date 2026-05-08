import Foundation

struct DayContent: Equatable {
    let date: Date
    let dayNumberText: String
    let weekdayText: String
    let monthText: String
    let yearText: String
    let monthYearText: String
    let monthDayText: String
    let lunarText: String
    let lunarDayText: String
    let specialMoment: DaySpecialMoment
    let holiday: DayHolidayInfo?
    let almanac: DayAlmanac
    let quote: DailyQuote
    let completionEmoji: String
}

struct DaySpecialMoment: Equatable {
    let kind: DaySpecialMomentKind
    let title: String
    let detail: String
}

enum DaySpecialMomentKind: Equatable {
    case solarTerm
    case festival
    case seasonal

    var displayName: String {
        switch self {
        case .solarTerm:
            return "二十四节气"
        case .festival:
            return "节日"
        case .seasonal:
            return "节气位"
        }
    }
}

struct DayAlmanac: Equatable, Codable {
    let good: String
    let avoid: String
    let yearGanZhi: String
    let monthGanZhi: String
    let dayGanZhi: String
    let pengZu: String
    let luckyGods: [String]
    let unluckyGods: [String]
    let joyDirection: String
    let blessingDirection: String
    let wealthDirection: String
    let fetusGod: String
    let conflict: String
    let sha: String
    let naYin: String
    let star: String
    let heavenlyOfficer: String
    let heavenlyOfficerType: String
}

struct DayHolidayInfo: Equatable {
    let name: String
    let isOffDay: Bool

    var badgeText: String {
        isOffDay ? "休" : "班"
    }

    var shortName: String {
        let compact = name
            .replacingOccurrences(of: "节", with: "")
            .replacingOccurrences(of: "、", with: "")
            .replacingOccurrences(of: ",", with: "")
            .replacingOccurrences(of: "国庆", with: "国庆")
            .replacingOccurrences(of: "中秋", with: "中秋")
            .replacingOccurrences(of: "劳动", with: "劳动")
            .replacingOccurrences(of: "清明", with: "清明")
            .replacingOccurrences(of: "春节", with: "春节")
            .replacingOccurrences(of: "元旦", with: "元旦")
            .replacingOccurrences(of: "端午", with: "端午")

        let preferredTokens = ["元旦", "春节", "清明", "劳动", "端午", "中秋", "国庆"]
        if let token = preferredTokens.first(where: { compact.contains($0) }) {
            return token
        }

        return compact.count > 2 ? String(compact.prefix(2)) : compact
    }

    var detail: String {
        isOffDay ? "\(name)假期安排，今天为法定休息日。" : "\(name)调休安排，今天需要上班。"
    }
}

struct UpcomingHoliday: Equatable {
    let date: Date
    let dayKey: String
    let info: DayHolidayInfo
}

struct HolidaySpan: Equatable {
    let name: String
    let startDate: Date
    let endDate: Date
    let dayCount: Int
}

struct DailyQuote: Equatable {
    let text: String
    let author: String?
}
