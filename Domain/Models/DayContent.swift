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

struct DayAlmanac: Equatable {
    let good: String
    let avoid: String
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

        return compact.count > 3 ? String(compact.prefix(3)) : compact
    }

    var detail: String {
        isOffDay ? "\(name)假期安排，今天为法定休息日。" : "\(name)调休安排，今天需要上班。"
    }
}

struct DailyQuote: Equatable {
    let text: String
    let author: String?
}
