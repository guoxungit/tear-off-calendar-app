import Foundation
import SwiftData

@MainActor
struct CalendarBootstrapper {
    private let calendar: Calendar

    init(calendar: Calendar = .appGregorian) {
        self.calendar = calendar
    }

    func bootstrapIfNeeded(modelContext: ModelContext, now: Date) throws {
        let books = try modelContext.fetch(
            FetchDescriptor<CalendarBook>(sortBy: [SortDescriptor(\.sortOrder)])
        )

        if books.isEmpty {
            for seed in DefaultBookSeed.defaults {
                modelContext.insert(seed.makeModel())
            }
        }

        if try modelContext.fetch(FetchDescriptor<UserCalendarState>()).first == nil {
            let startDate = calendar.startOfDay(for: now)
            modelContext.insert(
                UserCalendarState(
                    selectedBookSlug: DefaultBookSeed.freeBookSlug,
                    trackingStartDate: startDate,
                    calendar: calendar
                )
            )
        }

        if modelContext.hasChanges {
            try modelContext.save()
        }
    }
}
