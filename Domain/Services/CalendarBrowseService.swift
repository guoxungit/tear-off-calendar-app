import Foundation

struct CalendarBrowseService {
    private let calendar: Calendar

    init(calendar: Calendar = .appGregorian) {
        self.calendar = calendar
    }

    func startOfMonth(for date: Date) -> Date {
        let normalizedDate = calendar.startOfDay(for: date)
        let components = calendar.dateComponents([.year, .month], from: normalizedDate)
        return calendar.date(from: components).map { calendar.startOfDay(for: $0) } ?? normalizedDate
    }

    func shiftMonth(_ date: Date, by value: Int) -> Date {
        let base = startOfMonth(for: date)
        let shifted = calendar.date(byAdding: .month, value: value, to: base) ?? base
        return startOfMonth(for: shifted)
    }

    func shiftYear(_ date: Date, by value: Int) -> Date {
        let base = startOfMonth(for: date)
        let shifted = calendar.date(byAdding: .year, value: value, to: base) ?? base
        return startOfMonth(for: shifted)
    }

    func monthGrid(for displayedMonth: Date) -> [Date?] {
        let monthStart = startOfMonth(for: displayedMonth)
        let firstWeekday = calendar.component(.weekday, from: monthStart)
        let leadingBlanks = (firstWeekday + 5) % 7
        let dayCount = calendar.range(of: .day, in: .month, for: monthStart)?.count ?? 0

        var grid = Array<Date?>(repeating: nil, count: leadingBlanks)
        for offset in 0..<dayCount {
            if let date = calendar.date(byAdding: .day, value: offset, to: monthStart) {
                grid.append(date)
            }
        }

        while grid.count % 7 != 0 {
            grid.append(nil)
        }

        return grid
    }

    func monthsInYear(containing date: Date) -> [Date] {
        let monthStart = startOfMonth(for: date)
        let year = calendar.component(.year, from: monthStart)

        return (1...12).compactMap { month in
            calendar.date(from: DateComponents(year: year, month: month, day: 1))
        }
    }
}
