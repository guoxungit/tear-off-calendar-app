import Foundation

enum CalendarBookKind: String, Codable {
    case free
    case premium
    case eventReward

    var displayName: String {
        switch self {
        case .free:
            "免费本"
        case .premium:
            "付费本"
        case .eventReward:
            "活动本"
        }
    }
}

