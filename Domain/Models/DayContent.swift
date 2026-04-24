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
    let specialMoment: DaySpecialMoment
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

struct DailyQuote: Equatable {
    let text: String
    let author: String?
}
