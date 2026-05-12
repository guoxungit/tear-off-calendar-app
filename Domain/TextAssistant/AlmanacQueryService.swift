import Foundation

/// 黄历事件类型
enum AlmanacEventKind: String, CaseIterable {
    case marry      // 嫁娶、结婚
    case open       // 开市、开业
    case move       // 搬家、入宅、乔迁
    case pray       // 祈福
    case travel     // 出行、旅游
    case groundwork // 动土
    case renovate   // 修造、装修
    case startWork  // 开工
    case seekWealth // 求财
    case setBed     // 安床

    /// 在黄历 good/avoid 字段中匹配的关键词
    var almanacKeywords: [String] {
        switch self {
        case .marry:      return ["嫁娶", "结婚"]
        case .open:       return ["开市", "开业"]
        case .move:       return ["入宅", "搬家", "乔迁"]
        case .pray:       return ["祈福"]
        case .travel:     return ["出行", "旅游"]
        case .groundwork: return ["动土"]
        case .renovate:   return ["修造", "装修"]
        case .startWork:  return ["开工"]
        case .seekWealth: return ["求财"]
        case .setBed:     return ["安床"]
        }
    }

    /// 用于展示的中文名称（取第一个关键词）
    var displayName: String {
        almanacKeywords[0]
    }

    /// 从用户输入文本中识别事件类型
    static func detect(in text: String) -> AlmanacEventKind? {
        for kind in AlmanacEventKind.allCases {
            if kind.almanacKeywords.contains(where: { text.contains($0) }) {
                return kind
            }
        }
        return nil
    }
}

/// 单日黄历查询结果
struct AlmanacDayResult {
    let date: Date
    let goodItems: [String]
    let avoidItems: [String]
}

/// 黄历查询服务
struct AlmanacQueryService {
    var calendar: Calendar = .appGregorian
    var almanacDataProvider: AlmanacDataProvider = AlmanacDataProvider()

    // MARK: - 按月 + 事件查询吉日

    /// 查询某月内适合某事件的所有吉日
    func auspiciousDays(
        inYear year: Int,
        month: Int,
        for eventKind: AlmanacEventKind
    ) -> [AlmanacDayResult] {
        guard let range = calendar.range(of: .day, in: .month, for: firstDayOf(year: year, month: month)) else {
            return []
        }

        return range.compactMap { day -> AlmanacDayResult? in
            let dayKey = String(format: "%04d-%02d-%02d", year, month, day)
            guard let almanac = almanacDataProvider.almanac(forDayKey: dayKey) else {
                return nil
            }
            let goodItems = splitAlmanac(almanac.good)
            let avoidItems = splitAlmanac(almanac.avoid)

            // 宜中包含该事件关键词
            let isAuspicious = eventKind.almanacKeywords.contains { keyword in
                goodItems.contains { $0.contains(keyword) || keyword.contains($0) }
            }
            guard isAuspicious else { return nil }

            guard let date = CalendarDay.date(forDayKey: dayKey, calendar: calendar) else {
                return nil
            }
            return AlmanacDayResult(date: date, goodItems: goodItems, avoidItems: avoidItems)
        }
    }

    // MARK: - 单日宜忌查询

    /// 查询某天的完整宜忌
    func dayAlmanac(for date: Date) -> AlmanacDayResult? {
        let dayKey = CalendarDay.dayKey(for: date, calendar: calendar)
        guard let almanac = almanacDataProvider.almanac(forDayKey: dayKey) else {
            return nil
        }
        return AlmanacDayResult(
            date: calendar.startOfDay(for: date),
            goodItems: splitAlmanac(almanac.good),
            avoidItems: splitAlmanac(almanac.avoid)
        )
    }

    // MARK: - 是否有数据

    func hasData(forYear year: Int) -> Bool {
        almanacDataProvider.hasStaticData(forYear: year)
    }

    // MARK: - Helpers

    private func firstDayOf(year: Int, month: Int) -> Date {
        var components = DateComponents()
        components.year = year
        components.month = month
        components.day = 1
        return calendar.date(from: components) ?? Date()
    }

    private func splitAlmanac(_ text: String) -> [String] {
        text
            .replacingOccurrences(of: "、", with: " ")
            .replacingOccurrences(of: "，", with: " ")
            .replacingOccurrences(of: ",", with: " ")
            .replacingOccurrences(of: "/", with: " ")
            .split(separator: " ")
            .map(String.init)
            .filter { $0.isEmpty == false }
    }
}
