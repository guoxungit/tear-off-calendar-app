import Foundation

struct FeaturedAnniversaryService {
    private let calendar: Calendar

    init(calendar: Calendar = .appGregorian) {
        self.calendar = calendar
    }

    func selectFeaturedAnniversary(
        from anniversaries: [Anniversary],
        on currentDate: Date
    ) -> FeaturedAnniversary? {
        let today = calendar.startOfDay(for: currentDate)
        let candidates = anniversaries.map { anniversary in
            let targetDate = calendar.startOfDay(for: anniversary.targetDate)
            let delta = calendar.dateComponents([.day], from: today, to: targetDate).day ?? 0
            return AnniversaryCandidate(
                anniversary: anniversary,
                targetDate: targetDate,
                delta: delta
            )
        }

        guard let selected = selectCandidate(from: candidates) else {
            return nil
        }

        return FeaturedAnniversary(
            title: selected.anniversary.title,
            targetDate: selected.targetDate,
            dateText: dateText(for: selected.targetDate),
            headline: headline(for: selected.delta),
            supporting: supporting(for: selected.targetDate),
            isPinned: selected.anniversary.isPinned
        )
    }

    private func selectCandidate(from candidates: [AnniversaryCandidate]) -> AnniversaryCandidate? {
        let pinnedUpcoming = candidates
            .filter { $0.anniversary.isPinned && $0.delta >= 0 }
            .min { $0.delta < $1.delta }
        if let pinnedUpcoming {
            return pinnedUpcoming
        }

        let upcoming = candidates
            .filter { $0.delta >= 0 }
            .min { $0.delta < $1.delta }
        if let upcoming {
            return upcoming
        }

        let pinnedPast = candidates
            .filter { $0.anniversary.isPinned }
            .max { $0.delta < $1.delta }
        if let pinnedPast {
            return pinnedPast
        }

        return candidates.max { $0.delta < $1.delta }
    }

    private func headline(for delta: Int) -> String {
        if delta > 0 {
            return "还有 \(delta) 天"
        }

        if delta == 0 {
            return "就是今天"
        }

        return "已过 \(abs(delta)) 天"
    }

    private func supporting(for targetDate: Date) -> String {
        "目标日是 \(dateText(for: targetDate))"
    }

    private func dateText(for targetDate: Date) -> String {
        "\(AppDateFormatting.yearMonthDay.string(from: targetDate)) \(AppDateFormatting.weekday.string(from: targetDate))"
    }
}

private struct AnniversaryCandidate {
    let anniversary: Anniversary
    let targetDate: Date
    let delta: Int
}

struct HolidaySuggestion: Equatable {
    let title: String
    let targetDate: Date
    let dayKey: String
    let daysUntil: Int
}

struct HolidaySuggestionService {
    private let calendar: Calendar

    init(calendar: Calendar = .appGregorian) {
        self.calendar = calendar
    }

    func makeSuggestion(
        upcomingHoliday: UpcomingHoliday?,
        anniversaries: [Anniversary],
        currentDate: Date,
        acceptedDayKey: String?,
        dismissedDayKey: String?
    ) -> HolidaySuggestion? {
        guard anniversaries.isEmpty,
              let upcomingHoliday,
              upcomingHoliday.dayKey != acceptedDayKey,
              upcomingHoliday.dayKey != dismissedDayKey else {
            return nil
        }

        let targetDate = calendar.startOfDay(for: upcomingHoliday.date)
        let today = calendar.startOfDay(for: currentDate)
        guard let daysUntil = calendar.dateComponents([.day], from: today, to: targetDate).day,
              daysUntil >= 0 else {
            return nil
        }

        return HolidaySuggestion(
            title: upcomingHoliday.info.name,
            targetDate: targetDate,
            dayKey: upcomingHoliday.dayKey,
            daysUntil: daysUntil
        )
    }
}
