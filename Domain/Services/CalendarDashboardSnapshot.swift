import Foundation

struct CalendarDashboardSnapshot: Equatable {
    let currentDate: Date
    let trackingStartDate: Date
    let lastTearOffDate: Date?
    let pendingTearCount: Int
    let completedPageCount: Int
    let activityBookProgress: Int
    let currentBookTitle: String?
    let isTodayCompleted: Bool
}

