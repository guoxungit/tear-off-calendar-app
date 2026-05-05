import Foundation

struct TearFlowService {
    private let calendar: Calendar

    init(calendar: Calendar = .appGregorian) {
        self.calendar = calendar
    }

    func makeSnapshot(currentDate: Date, state: UserCalendarState?) -> TearFlowSnapshot {
        let normalizedCurrentDate = calendar.startOfDay(for: currentDate)

        guard let state else {
            return TearFlowSnapshot(
                currentDate: normalizedCurrentDate,
                trackingStartDate: nil,
                currentPageDate: nil,
                pendingCount: 0,
                status: .unavailable,
                canTear: false
            )
        }

        let trackingStartDate = calendar.startOfDay(for: state.trackingStartDate)

        guard trackingStartDate <= normalizedCurrentDate else {
            return TearFlowSnapshot(
                currentDate: normalizedCurrentDate,
                trackingStartDate: trackingStartDate,
                currentPageDate: nil,
                pendingCount: 0,
                status: .idle,
                canTear: false
            )
        }

        if let lastTearOffDate = state.lastTearOffDate.map({ calendar.startOfDay(for: $0) }),
           lastTearOffDate >= normalizedCurrentDate {
            return TearFlowSnapshot(
                currentDate: normalizedCurrentDate,
                trackingStartDate: trackingStartDate,
                currentPageDate: nil,
                pendingCount: 0,
                status: .completedToday,
                canTear: false
            )
        }

        let currentPageDate = nextPendingDate(
            trackingStartDate: trackingStartDate,
            lastTearOffDate: state.lastTearOffDate,
            currentDate: normalizedCurrentDate
        )

        guard let currentPageDate else {
            return TearFlowSnapshot(
                currentDate: normalizedCurrentDate,
                trackingStartDate: trackingStartDate,
                currentPageDate: nil,
                pendingCount: 0,
                status: .idle,
                canTear: false
            )
        }

        let pendingCount = pendingCount(from: currentPageDate, to: normalizedCurrentDate)
        let status: TearFlowStatus = calendar.isDate(currentPageDate, inSameDayAs: normalizedCurrentDate)
            ? .pendingToday
            : .catchUp

        return TearFlowSnapshot(
            currentDate: normalizedCurrentDate,
            trackingStartDate: trackingStartDate,
            currentPageDate: currentPageDate,
            pendingCount: pendingCount,
            status: status,
            canTear: true
        )
    }

    func completeNextPage(
        state: UserCalendarState?,
        currentDate: Date,
        existingDayKeys: Set<String>,
        tornAt: Date
    ) throws -> TearCompletion {
        guard let state else {
            throw TearFlowError.missingState
        }

        let normalizedCurrentDate = calendar.startOfDay(for: currentDate)
        let snapshot = makeSnapshot(currentDate: normalizedCurrentDate, state: state)

        guard snapshot.canTear, let pageDate = snapshot.currentPageDate else {
            throw TearFlowError.noPendingPage
        }

        guard pageDate <= normalizedCurrentDate else {
            throw TearFlowError.futurePage
        }

        let dayKey = CalendarDay.dayKey(for: pageDate, calendar: calendar)
        guard existingDayKeys.contains(dayKey) == false else {
            throw TearFlowError.duplicatePage(dayKey)
        }

        let source: TearPageRecordSource = calendar.isDate(pageDate, inSameDayAs: normalizedCurrentDate)
            ? .today
            : .catchUp
        let normalizedTornAt = tornAt

        state.lastTearOffDate = pageDate
        state.completedPageCount += 1
        state.activityBookProgress += 1
        state.updatedAt = normalizedTornAt

        let remainingSnapshot = makeSnapshot(currentDate: normalizedCurrentDate, state: state)

        return TearCompletion(
            pageDate: pageDate,
            dayKey: dayKey,
            source: source,
            tornAt: normalizedTornAt,
            isCompletingToday: source == .today,
            completedPageCount: state.completedPageCount,
            remainingPendingCount: remainingSnapshot.pendingCount
        )
    }

    private func nextPendingDate(
        trackingStartDate: Date,
        lastTearOffDate: Date?,
        currentDate: Date
    ) -> Date? {
        if let lastTearOffDate {
            let normalizedLastTearOffDate = calendar.startOfDay(for: lastTearOffDate)
            guard normalizedLastTearOffDate < currentDate else {
                return nil
            }

            return calendar.date(byAdding: .day, value: 1, to: normalizedLastTearOffDate)
        }

        return trackingStartDate <= currentDate ? trackingStartDate : nil
    }

    private func pendingCount(from firstPendingDate: Date, to currentDate: Date) -> Int {
        let days = calendar.dateComponents([.day], from: firstPendingDate, to: currentDate).day ?? 0
        return max(0, days + 1)
    }
}
