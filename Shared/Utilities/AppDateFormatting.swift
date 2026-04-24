import Foundation

enum AppDateFormatting {
    private static func formatter(_ format: String) -> DateFormatter {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "zh_Hans_CN")
        formatter.calendar = .appGregorian
        formatter.timeZone = .autoupdatingCurrent
        formatter.dateFormat = format
        return formatter
    }

    static let weekday = formatter("EEEE")
    static let monthYear = formatter("yyyy年 M月")
    static let monthTitle = formatter("M月")
    static let monthDay = formatter("M月d日")
    static let shortMonthDay = formatter("M.d")
    static let yearMonthDay = formatter("yyyy年M月d日")
}
