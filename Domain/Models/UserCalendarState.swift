import Foundation
import SwiftData

@Model
final class UserCalendarState {
    static let singletonKeyValue = "main"

    var id: UUID

    @Attribute(.unique)
    var singletonKey: String

    var selectedBookSlug: String
    var trackingStartDate: Date
    var lastTearOffDate: Date?
    var completedPageCount: Int
    var activityBookProgress: Int
    var createdAt: Date
    var updatedAt: Date

    init(
        id: UUID = UUID(),
        singletonKey: String = UserCalendarState.singletonKeyValue,
        selectedBookSlug: String,
        trackingStartDate: Date,
        lastTearOffDate: Date? = nil,
        completedPageCount: Int = 0,
        activityBookProgress: Int = 0,
        createdAt: Date = .now,
        updatedAt: Date = .now,
        calendar: Calendar = .appGregorian
    ) {
        self.id = id
        self.singletonKey = singletonKey
        self.selectedBookSlug = selectedBookSlug
        self.trackingStartDate = calendar.startOfDay(for: trackingStartDate)
        self.lastTearOffDate = lastTearOffDate.map { calendar.startOfDay(for: $0) }
        self.completedPageCount = completedPageCount
        self.activityBookProgress = activityBookProgress
        self.createdAt = createdAt
        self.updatedAt = updatedAt
    }
}

