import Foundation
import SwiftData

@Model
final class FavoriteDay {
    var id: UUID

    @Attribute(.unique)
    var dayKey: String

    var date: Date
    var createdAt: Date

    init(
        id: UUID = UUID(),
        date: Date,
        createdAt: Date = .now,
        calendar: Calendar = .appGregorian
    ) {
        self.id = id
        self.dayKey = CalendarDay.dayKey(for: date, calendar: calendar)
        self.date = calendar.startOfDay(for: date)
        self.createdAt = createdAt
    }
}

