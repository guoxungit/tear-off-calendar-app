import Foundation

struct CalendarStateQueryService {
    private let calendar: Calendar

    init(calendar: Calendar = .appGregorian) {
        self.calendar = calendar
    }

    func makeSnapshot(
        currentDate: Date,
        state: UserCalendarState?,
        books: [CalendarBook]
    ) -> CalendarDashboardSnapshot {
        let normalizedCurrentDate = calendar.startOfDay(for: currentDate)
        let trackingStartDate = state?.trackingStartDate ?? normalizedCurrentDate
        let normalizedLastTearOffDate = state?.lastTearOffDate.map { calendar.startOfDay(for: $0) }
        let currentBookTitle = state.flatMap { state in
            books.first(where: { $0.slug == state.selectedBookSlug })?.title
        }
        let isTodayCompleted = normalizedLastTearOffDate == normalizedCurrentDate

        return CalendarDashboardSnapshot(
            currentDate: normalizedCurrentDate,
            trackingStartDate: trackingStartDate,
            lastTearOffDate: normalizedLastTearOffDate,
            pendingTearCount: pendingTearCount(
                trackingStartDate: trackingStartDate,
                lastTearOffDate: normalizedLastTearOffDate,
                currentDate: normalizedCurrentDate
            ),
            completedPageCount: state?.completedPageCount ?? 0,
            activityBookProgress: state?.activityBookProgress ?? 0,
            currentBookTitle: currentBookTitle,
            isTodayCompleted: isTodayCompleted
        )
    }

    func pendingTearCount(
        trackingStartDate: Date,
        lastTearOffDate: Date?,
        currentDate: Date
    ) -> Int {
        let startDate = calendar.startOfDay(for: trackingStartDate)
        let normalizedCurrentDate = calendar.startOfDay(for: currentDate)

        if startDate > normalizedCurrentDate {
            return 0
        }

        let firstPendingDate: Date
        if let lastTearOffDate {
            let normalizedLastTearOffDate = calendar.startOfDay(for: lastTearOffDate)
            if normalizedLastTearOffDate >= normalizedCurrentDate {
                return 0
            }

            firstPendingDate = calendar.date(byAdding: .day, value: 1, to: normalizedLastTearOffDate) ?? normalizedCurrentDate
        } else {
            firstPendingDate = startDate
        }

        let pendingDays = calendar.dateComponents([.day], from: firstPendingDate, to: normalizedCurrentDate).day ?? 0
        return max(0, pendingDays + 1)
    }

    func isDateInCompletedTearRange(
        _ date: Date,
        trackingStartDate: Date,
        lastTearOffDate: Date?
    ) -> Bool {
        guard let lastTearOffDate else {
            return false
        }

        let normalizedDate = calendar.startOfDay(for: date)
        let normalizedTrackingStartDate = calendar.startOfDay(for: trackingStartDate)
        let normalizedLastTearOffDate = calendar.startOfDay(for: lastTearOffDate)

        return normalizedDate >= normalizedTrackingStartDate
            && normalizedDate <= normalizedLastTearOffDate
    }
}
