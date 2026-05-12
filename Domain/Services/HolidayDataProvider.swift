import Foundation

struct HolidayDataProvider {
    static let coveredYears: ClosedRange<Int> = 2024...2026

    func hasStaticData(forYear year: Int) -> Bool {
        Self.coveredYears.contains(year)
    }

    func holiday(forDayKey dayKey: String) -> DayHolidayInfo? {
        guard let entry = Self.entries[dayKey] else {
            return nil
        }

        return DayHolidayInfo(name: entry.name, isOffDay: entry.isOffDay)
    }

    func nextOffDay(on currentDate: Date, calendar: Calendar = .appGregorian) -> UpcomingHoliday? {
        let today = calendar.startOfDay(for: currentDate)

        return Self.entries.compactMap { dayKey, entry -> UpcomingHoliday? in
            guard entry.isOffDay,
                  let date = CalendarDay.date(forDayKey: dayKey, calendar: calendar),
                  date >= today else {
                return nil
            }

            return UpcomingHoliday(
                date: date,
                dayKey: dayKey,
                info: DayHolidayInfo(name: entry.name, isOffDay: entry.isOffDay)
            )
        }
        .min { lhs, rhs in
            lhs.date < rhs.date
        }
    }

    func nextOffDay(
        matching holidayName: String,
        on currentDate: Date,
        calendar: Calendar = .appGregorian
    ) -> UpcomingHoliday? {
        let today = calendar.startOfDay(for: currentDate)
        let normalizedHolidayName = normalizeHolidayName(holidayName)

        return Self.entries.compactMap { dayKey, entry -> UpcomingHoliday? in
            guard entry.isOffDay,
                  normalizeHolidayName(entry.name).contains(normalizedHolidayName),
                  let date = CalendarDay.date(forDayKey: dayKey, calendar: calendar),
                  date >= today else {
                return nil
            }

            return UpcomingHoliday(
                date: date,
                dayKey: dayKey,
                info: DayHolidayInfo(name: entry.name, isOffDay: entry.isOffDay)
            )
        }
        .min { lhs, rhs in
            lhs.date < rhs.date
        }
    }

    func holidaySpan(
        matching holidayName: String,
        inYear year: Int,
        calendar: Calendar = .appGregorian
    ) -> HolidaySpan? {
        let normalizedHolidayName = normalizeHolidayName(holidayName)
        let holidays = Self.entries.compactMap { dayKey, entry -> (date: Date, name: String)? in
            guard entry.isOffDay,
                  dayKey.hasPrefix("\(year)-"),
                  normalizeHolidayName(entry.name).contains(normalizedHolidayName),
                  let date = CalendarDay.date(forDayKey: dayKey, calendar: calendar) else {
                return nil
            }
            return (date, entry.name)
        }
        .sorted { $0.date < $1.date }

        guard let first = holidays.first,
              let last = holidays.last else {
            return nil
        }

        return HolidaySpan(
            name: first.name,
            startDate: first.date,
            endDate: last.date,
            dayCount: holidays.count
        )
    }

    func firstOffDay(
        matching holidayName: String,
        inYear year: Int,
        calendar: Calendar = .appGregorian
    ) -> UpcomingHoliday? {
        let normalizedHolidayName = normalizeHolidayName(holidayName)

        return Self.entries.compactMap { dayKey, entry -> UpcomingHoliday? in
            guard entry.isOffDay,
                  dayKey.hasPrefix("\(year)-"),
                  normalizeHolidayName(entry.name).contains(normalizedHolidayName),
                  let date = CalendarDay.date(forDayKey: dayKey, calendar: calendar) else {
                return nil
            }
            return UpcomingHoliday(
                date: date,
                dayKey: dayKey,
                info: DayHolidayInfo(name: entry.name, isOffDay: entry.isOffDay)
            )
        }
        .min { lhs, rhs in
            lhs.date < rhs.date
        }
    }

    private struct HolidayEntry: Equatable {
        let name: String
        let isOffDay: Bool
    }

    private func normalizeHolidayName(_ name: String) -> String {
        name
            .replacingOccurrences(of: "、", with: "")
            .replacingOccurrences(of: "，", with: "")
            .replacingOccurrences(of: ",", with: "")
            .replacingOccurrences(of: "节", with: "")
    }

    // Source: holiday-cn (https://github.com/NateScarlet/holiday-cn), frozen locally for stable offline rendering.
    private static let entries: [String: HolidayEntry] = [
        "2024-01-01": HolidayEntry(name: "元旦", isOffDay: true),
        "2024-02-04": HolidayEntry(name: "春节", isOffDay: false),
        "2024-02-10": HolidayEntry(name: "春节", isOffDay: true),
        "2024-02-11": HolidayEntry(name: "春节", isOffDay: true),
        "2024-02-12": HolidayEntry(name: "春节", isOffDay: true),
        "2024-02-13": HolidayEntry(name: "春节", isOffDay: true),
        "2024-02-14": HolidayEntry(name: "春节", isOffDay: true),
        "2024-02-15": HolidayEntry(name: "春节", isOffDay: true),
        "2024-02-16": HolidayEntry(name: "春节", isOffDay: true),
        "2024-02-17": HolidayEntry(name: "春节", isOffDay: true),
        "2024-02-18": HolidayEntry(name: "春节", isOffDay: false),
        "2024-04-04": HolidayEntry(name: "清明节", isOffDay: true),
        "2024-04-05": HolidayEntry(name: "清明节", isOffDay: true),
        "2024-04-06": HolidayEntry(name: "清明节", isOffDay: true),
        "2024-04-07": HolidayEntry(name: "清明节", isOffDay: false),
        "2024-04-28": HolidayEntry(name: "劳动节", isOffDay: false),
        "2024-05-01": HolidayEntry(name: "劳动节", isOffDay: true),
        "2024-05-02": HolidayEntry(name: "劳动节", isOffDay: true),
        "2024-05-03": HolidayEntry(name: "劳动节", isOffDay: true),
        "2024-05-04": HolidayEntry(name: "劳动节", isOffDay: true),
        "2024-05-05": HolidayEntry(name: "劳动节", isOffDay: true),
        "2024-05-11": HolidayEntry(name: "劳动节", isOffDay: false),
        "2024-06-10": HolidayEntry(name: "端午节", isOffDay: true),
        "2024-09-14": HolidayEntry(name: "中秋节", isOffDay: false),
        "2024-09-15": HolidayEntry(name: "中秋节", isOffDay: true),
        "2024-09-16": HolidayEntry(name: "中秋节", isOffDay: true),
        "2024-09-17": HolidayEntry(name: "中秋节", isOffDay: true),
        "2024-09-29": HolidayEntry(name: "国庆节", isOffDay: false),
        "2024-10-01": HolidayEntry(name: "国庆节", isOffDay: true),
        "2024-10-02": HolidayEntry(name: "国庆节", isOffDay: true),
        "2024-10-03": HolidayEntry(name: "国庆节", isOffDay: true),
        "2024-10-04": HolidayEntry(name: "国庆节", isOffDay: true),
        "2024-10-05": HolidayEntry(name: "国庆节", isOffDay: true),
        "2024-10-06": HolidayEntry(name: "国庆节", isOffDay: true),
        "2024-10-07": HolidayEntry(name: "国庆节", isOffDay: true),
        "2024-10-12": HolidayEntry(name: "国庆节", isOffDay: false),
        "2025-01-01": HolidayEntry(name: "元旦", isOffDay: true),
        "2025-01-26": HolidayEntry(name: "春节", isOffDay: false),
        "2025-01-28": HolidayEntry(name: "春节", isOffDay: true),
        "2025-01-29": HolidayEntry(name: "春节", isOffDay: true),
        "2025-01-30": HolidayEntry(name: "春节", isOffDay: true),
        "2025-01-31": HolidayEntry(name: "春节", isOffDay: true),
        "2025-02-01": HolidayEntry(name: "春节", isOffDay: true),
        "2025-02-02": HolidayEntry(name: "春节", isOffDay: true),
        "2025-02-03": HolidayEntry(name: "春节", isOffDay: true),
        "2025-02-04": HolidayEntry(name: "春节", isOffDay: true),
        "2025-02-08": HolidayEntry(name: "春节", isOffDay: false),
        "2025-04-04": HolidayEntry(name: "清明节", isOffDay: true),
        "2025-04-05": HolidayEntry(name: "清明节", isOffDay: true),
        "2025-04-06": HolidayEntry(name: "清明节", isOffDay: true),
        "2025-04-27": HolidayEntry(name: "劳动节", isOffDay: false),
        "2025-05-01": HolidayEntry(name: "劳动节", isOffDay: true),
        "2025-05-02": HolidayEntry(name: "劳动节", isOffDay: true),
        "2025-05-03": HolidayEntry(name: "劳动节", isOffDay: true),
        "2025-05-04": HolidayEntry(name: "劳动节", isOffDay: true),
        "2025-05-05": HolidayEntry(name: "劳动节", isOffDay: true),
        "2025-05-31": HolidayEntry(name: "端午节", isOffDay: true),
        "2025-06-01": HolidayEntry(name: "端午节", isOffDay: true),
        "2025-06-02": HolidayEntry(name: "端午节", isOffDay: true),
        "2025-09-28": HolidayEntry(name: "国庆节、中秋节", isOffDay: false),
        "2025-10-01": HolidayEntry(name: "国庆节、中秋节", isOffDay: true),
        "2025-10-02": HolidayEntry(name: "国庆节、中秋节", isOffDay: true),
        "2025-10-03": HolidayEntry(name: "国庆节、中秋节", isOffDay: true),
        "2025-10-04": HolidayEntry(name: "国庆节、中秋节", isOffDay: true),
        "2025-10-05": HolidayEntry(name: "国庆节、中秋节", isOffDay: true),
        "2025-10-06": HolidayEntry(name: "国庆节、中秋节", isOffDay: true),
        "2025-10-07": HolidayEntry(name: "国庆节、中秋节", isOffDay: true),
        "2025-10-08": HolidayEntry(name: "国庆节、中秋节", isOffDay: true),
        "2025-10-11": HolidayEntry(name: "国庆节、中秋节", isOffDay: false),
        "2026-01-01": HolidayEntry(name: "元旦", isOffDay: true),
        "2026-01-02": HolidayEntry(name: "元旦", isOffDay: true),
        "2026-01-03": HolidayEntry(name: "元旦", isOffDay: true),
        "2026-01-04": HolidayEntry(name: "元旦", isOffDay: false),
        "2026-02-14": HolidayEntry(name: "春节", isOffDay: false),
        "2026-02-15": HolidayEntry(name: "春节", isOffDay: true),
        "2026-02-16": HolidayEntry(name: "春节", isOffDay: true),
        "2026-02-17": HolidayEntry(name: "春节", isOffDay: true),
        "2026-02-18": HolidayEntry(name: "春节", isOffDay: true),
        "2026-02-19": HolidayEntry(name: "春节", isOffDay: true),
        "2026-02-20": HolidayEntry(name: "春节", isOffDay: true),
        "2026-02-21": HolidayEntry(name: "春节", isOffDay: true),
        "2026-02-22": HolidayEntry(name: "春节", isOffDay: true),
        "2026-02-23": HolidayEntry(name: "春节", isOffDay: true),
        "2026-02-28": HolidayEntry(name: "春节", isOffDay: false),
        "2026-04-04": HolidayEntry(name: "清明节", isOffDay: true),
        "2026-04-05": HolidayEntry(name: "清明节", isOffDay: true),
        "2026-04-06": HolidayEntry(name: "清明节", isOffDay: true),
        "2026-05-01": HolidayEntry(name: "劳动节", isOffDay: true),
        "2026-05-02": HolidayEntry(name: "劳动节", isOffDay: true),
        "2026-05-03": HolidayEntry(name: "劳动节", isOffDay: true),
        "2026-05-04": HolidayEntry(name: "劳动节", isOffDay: true),
        "2026-05-05": HolidayEntry(name: "劳动节", isOffDay: true),
        "2026-05-09": HolidayEntry(name: "劳动节", isOffDay: false),
        "2026-06-19": HolidayEntry(name: "端午节", isOffDay: true),
        "2026-06-20": HolidayEntry(name: "端午节", isOffDay: true),
        "2026-06-21": HolidayEntry(name: "端午节", isOffDay: true),
        "2026-09-20": HolidayEntry(name: "国庆节", isOffDay: false),
        "2026-09-25": HolidayEntry(name: "中秋节", isOffDay: true),
        "2026-09-26": HolidayEntry(name: "中秋节", isOffDay: true),
        "2026-09-27": HolidayEntry(name: "中秋节", isOffDay: true),
        "2026-10-01": HolidayEntry(name: "国庆节", isOffDay: true),
        "2026-10-02": HolidayEntry(name: "国庆节", isOffDay: true),
        "2026-10-03": HolidayEntry(name: "国庆节", isOffDay: true),
        "2026-10-04": HolidayEntry(name: "国庆节", isOffDay: true),
        "2026-10-05": HolidayEntry(name: "国庆节", isOffDay: true),
        "2026-10-06": HolidayEntry(name: "国庆节", isOffDay: true),
        "2026-10-07": HolidayEntry(name: "国庆节", isOffDay: true),
        "2026-10-10": HolidayEntry(name: "国庆节", isOffDay: false)
    ]
}
