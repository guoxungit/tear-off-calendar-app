import Foundation
import SwiftData

@Model
final class TearPageRecord {
    var id: UUID

    @Attribute(.unique)
    var dayKey: String

    var date: Date
    var tornAt: Date
    var sourceRawValue: String

    init(
        id: UUID = UUID(),
        date: Date,
        tornAt: Date = .now,
        source: TearPageRecordSource,
        calendar: Calendar = .appGregorian
    ) {
        self.id = id
        self.dayKey = CalendarDay.dayKey(for: date, calendar: calendar)
        self.date = calendar.startOfDay(for: date)
        self.tornAt = tornAt
        self.sourceRawValue = source.rawValue
    }
}

extension TearPageRecord {
    var source: TearPageRecordSource {
        TearPageRecordSource(rawValue: sourceRawValue) ?? .today
    }
}

