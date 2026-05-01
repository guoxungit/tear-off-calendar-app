import Foundation

struct DayContentService {
    private let calendar: Calendar
    private let chineseCalendar: Calendar
    private let holidayDataProvider: HolidayDataProvider
    private let almanacDataProvider: AlmanacDataProvider
    private let quoteDataProvider: DailyQuoteDataProvider
    private let lunarYearFormatter: DateFormatter

    init(
        calendar: Calendar = .appGregorian,
        holidayDataProvider: HolidayDataProvider = HolidayDataProvider(),
        almanacDataProvider: AlmanacDataProvider = AlmanacDataProvider(),
        quoteDataProvider: DailyQuoteDataProvider = DailyQuoteDataProvider()
    ) {
        self.calendar = calendar
        self.holidayDataProvider = holidayDataProvider
        self.almanacDataProvider = almanacDataProvider
        self.quoteDataProvider = quoteDataProvider

        var chineseCalendar = Calendar(identifier: .chinese)
        chineseCalendar.locale = Locale(identifier: "zh_Hans_CN")
        chineseCalendar.timeZone = calendar.timeZone
        self.chineseCalendar = chineseCalendar

        let lunarYearFormatter = DateFormatter()
        lunarYearFormatter.calendar = chineseCalendar
        lunarYearFormatter.locale = Locale(identifier: "zh_Hans_CN")
        lunarYearFormatter.timeZone = calendar.timeZone
        lunarYearFormatter.dateFormat = "U"
        self.lunarYearFormatter = lunarYearFormatter
    }

    func makeContent(for date: Date) -> DayContent {
        let normalizedDate = calendar.startOfDay(for: date)
        let components = calendar.dateComponents([.year, .month, .day], from: normalizedDate)
        let dayKey = CalendarDay.dayKey(for: normalizedDate, calendar: calendar)
        let ordinalDay = calendar.ordinality(of: .day, in: .year, for: normalizedDate) ?? 1
        let quoteIndex = max(0, (ordinalDay - 1) % Self.quotes.count)
        let lunarInfo = lunarInfo(for: normalizedDate)
        let holiday = holidayDataProvider.holiday(forDayKey: dayKey)
        let almanac = almanacDataProvider.almanac(forDayKey: dayKey)
            ?? fallbackAlmanac(for: normalizedDate, ordinalDay: ordinalDay)
        let quote = quoteDataProvider.quote(forDayKey: dayKey) ?? Self.quotes[quoteIndex]

        return DayContent(
            date: normalizedDate,
            dayNumberText: String(components.day ?? 0),
            weekdayText: AppDateFormatting.weekday.string(from: normalizedDate),
            monthText: monthText(for: components.month ?? 1),
            yearText: yearText(for: components.year ?? 0),
            monthYearText: AppDateFormatting.monthYear.string(from: normalizedDate),
            monthDayText: AppDateFormatting.monthDay.string(from: normalizedDate),
            lunarText: lunarInfo.fullText,
            lunarDayText: lunarInfo.shortText,
            specialMoment: specialMoment(for: normalizedDate, holiday: holiday),
            holiday: holiday,
            almanac: almanac,
            quote: quote,
            completionEmoji: completionEmoji(forDayKey: dayKey)
        )
    }

    private func fallbackAlmanac(for date: Date, ordinalDay: Int) -> DayAlmanac {
        let almanacIndex = max(0, (ordinalDay - 1) % Self.almanacPairs.count)
        let lunarComponents = chineseCalendar.dateComponents([.year, .month, .day], from: date)
        let lunarMonth = lunarComponents.month ?? 1
        let lunarDay = lunarComponents.day ?? 1

        return DayAlmanac(
            good: Self.almanacPairs[almanacIndex].good,
            avoid: Self.almanacPairs[almanacIndex].avoid,
            yearGanZhi: lunarYearFormatter.string(from: date),
            monthGanZhi: "\(lunarMonth)月",
            dayGanZhi: "\(lunarDay)日",
            pengZu: "",
            luckyGods: [],
            unluckyGods: [],
            joyDirection: "",
            blessingDirection: "",
            wealthDirection: "",
            fetusGod: "",
            conflict: "",
            sha: "",
            naYin: "",
            star: "",
            heavenlyOfficer: "",
            heavenlyOfficerType: ""
        )
    }

    private func completionEmoji(forDayKey dayKey: String) -> String {
        Self.completionEmojis[stableIndex(for: dayKey, count: Self.completionEmojis.count)]
    }

    private func stableIndex(for dayKey: String, count: Int) -> Int {
        var value: UInt64 = 0
        for scalar in dayKey.unicodeScalars {
            value = value &* 31 &+ UInt64(scalar.value)
        }
        return Int(value % UInt64(count))
    }

    private func yearText(for year: Int) -> String {
        let digits = String(year).compactMap(\.wholeNumberValue)
        return digits.map { Self.chineseDigits[$0] }.joined() + "年"
    }

    private func monthText(for month: Int) -> String {
        let monthNames = [
            "一月", "二月", "三月", "四月", "五月", "六月",
            "七月", "八月", "九月", "十月", "十一月", "十二月"
        ]
        let index = max(1, min(12, month)) - 1
        return monthNames[index]
    }

    private func lunarInfo(for date: Date) -> (fullText: String, shortText: String) {
        let components = chineseCalendar.dateComponents([.month, .day, .isLeapMonth], from: date)
        let monthIndex = max(1, min(12, components.month ?? 1)) - 1
        let dayIndex = max(1, min(30, components.day ?? 1)) - 1
        let leapPrefix = (components.isLeapMonth ?? false) ? "闰" : ""
        let monthText = "\(leapPrefix)\(Self.lunarMonthNames[monthIndex])"
        let dayText = Self.lunarDayNames[dayIndex]
        let shortText = (components.day ?? 1) == 1 ? monthText : dayText
        let lunarYearText = lunarYearFormatter.string(from: date)

        return ("农历 \(lunarYearText)年\(monthText)\(dayText)", shortText)
    }

    private func specialMoment(for date: Date, holiday: DayHolidayInfo?) -> DaySpecialMoment {
        let solar = calendar.dateComponents([.month, .day], from: date)
        let solarKey = Self.key(month: solar.month, day: solar.day)

        if let holiday {
            return DaySpecialMoment(
                kind: .festival,
                title: holiday.name,
                detail: holiday.detail
            )
        }

        if let solarTerm = Self.solarTerms[solarKey] {
            return DaySpecialMoment(
                kind: .solarTerm,
                title: solarTerm.title,
                detail: solarTerm.detail
            )
        }

        let lunar = chineseCalendar.dateComponents([.month, .day], from: date)
        let lunarKey = Self.key(month: lunar.month, day: lunar.day)

        if let festival = Self.solarFestivals[solarKey] ?? Self.lunarFestivals[lunarKey] {
            return DaySpecialMoment(
                kind: .festival,
                title: festival.title,
                detail: festival.detail
            )
        }

        let month = solar.month ?? 1
        let seasonal = Self.seasonalMoments[month] ?? Self.defaultSeasonalMoment
        return DaySpecialMoment(
            kind: .seasonal,
            title: seasonal.title,
            detail: seasonal.detail
        )
    }

    private static func key(month: Int?, day: Int?) -> String {
        String(format: "%02d-%02d", month ?? 0, day ?? 0)
    }

    private static let chineseDigits = ["零", "一", "二", "三", "四", "五", "六", "七", "八", "九"]

    private static let lunarMonthNames = [
        "正月", "二月", "三月", "四月", "五月", "六月",
        "七月", "八月", "九月", "十月", "冬月", "腊月"
    ]

    private static let lunarDayNames = [
        "初一", "初二", "初三", "初四", "初五", "初六", "初七", "初八", "初九", "初十",
        "十一", "十二", "十三", "十四", "十五", "十六", "十七", "十八", "十九", "二十",
        "廿一", "廿二", "廿三", "廿四", "廿五", "廿六", "廿七", "廿八", "廿九", "三十"
    ]

    private static let solarTerms: [String: (title: String, detail: String)] = [
        "01-05": ("小寒", "寒意入深，适合把步子放慢。"),
        "01-20": ("大寒", "旧岁的尾声，也适合整理和收束。"),
        "02-04": ("立春", "春意初立，万事可以从轻处开始。"),
        "02-19": ("雨水", "东风解冻，适合给生活一点松动。"),
        "03-05": ("惊蛰", "春雷动，适合唤醒搁置的小愿望。"),
        "03-20": ("春分", "昼夜均分，今天适合把心放平。"),
        "04-04": ("清明", "风清景明，适合纪念，也适合重新出发。"),
        "04-20": ("谷雨", "雨生百谷，万物更新。"),
        "05-05": ("立夏", "夏意初成，纸页也有了温度。"),
        "05-21": ("小满", "将满未满，正是最适合期待的时候。"),
        "06-05": ("芒种", "有芒之种，适合把重要的事播下去。"),
        "06-21": ("夏至", "白昼最长，适合把喜欢的事认真做完。"),
        "07-07": ("小暑", "暑气渐起，今天需要一点清凉和耐心。"),
        "07-22": ("大暑", "热到深处，也要给心留一点阴影。"),
        "08-07": ("立秋", "秋意初来，适合把日子重新收拢。"),
        "08-23": ("处暑", "暑气将止，生活开始慢慢回声。"),
        "09-07": ("白露", "露从今夜白，适合记下一点细小的亮。"),
        "09-23": ("秋分", "秋色平分，适合保持从容。"),
        "10-08": ("寒露", "清寒渐起，适合把温暖的事留住。"),
        "10-23": ("霜降", "秋声已深，适合为重要的事收尾。"),
        "11-07": ("立冬", "冬意初立，适合把生活过得更稳。"),
        "11-22": ("小雪", "寒意落下，纸页更适合慢慢翻。"),
        "12-07": ("大雪", "雪意渐盛，适合把心事放轻。"),
        "12-21": ("冬至", "日短情长，适合和重要的人相见。")
    ]

    private static let solarFestivals: [String: (title: String, detail: String)] = [
        "01-01": ("元旦", "新的一年开始，适合写下第一件想完成的事。"),
        "02-14": ("情人节", "适合把喜欢说出口，也适合认真回应。"),
        "03-08": ("妇女节", "愿每一种生活，都能按自己的节奏展开。"),
        "05-01": ("劳动节", "辛苦有回响，今天也可以好好休息。"),
        "06-01": ("儿童节", "保留一点天真，也保留一点好奇。"),
        "10-01": ("国庆节", "山河有庆，日子也值得被郑重翻过。")
    ]

    private static let lunarFestivals: [String: (title: String, detail: String)] = [
        "01-01": ("春节", "新岁开启，适合与家人一起翻过第一页。"),
        "01-15": ("元宵", "灯火相逢，愿今天有团圆的亮光。"),
        "05-05": ("端午", "仲夏已至，适合把安康放在心上。"),
        "07-07": ("七夕", "星河有约，适合记住相逢。"),
        "08-15": ("中秋", "月圆人近，适合把思念好好安放。"),
        "09-09": ("重阳", "登高望远，也适合问候长辈。"),
        "12-08": ("腊八", "一碗热粥，替年末留住温度。")
    ]

    private static let seasonalMoments: [Int: (title: String, detail: String)] = [
        1: ("寒冬", "岁首宜立心愿，也宜把步子放稳。"),
        2: ("早春", "春意开始松动，适合给生活一点期待。"),
        3: ("仲春", "春深一寸，纸页也该翻得更轻一点。"),
        4: ("暮春", "暮春留白，适合把心事写得更轻。"),
        5: ("初夏", "风已暖，今天适合认真喜欢眼前的事。"),
        6: ("仲夏", "梅雨将至，把日子过得干净一点。"),
        7: ("盛夏", "盛夏需要仪式感，也需要一点静气。"),
        8: ("晚夏", "暑气渐退，适合把心慢慢收回来。"),
        9: ("初秋", "入秋以后，日子会变得更有层次。"),
        10: ("深秋", "秋光最适合沉淀，也最适合重新开始。"),
        11: ("初冬", "天色更早合上，也更适合写下纪念。"),
        12: ("年末", "年末的每一页，都值得亲手保存。")
    ]

    private static let defaultSeasonalMoment = (
        title: "今日",
        detail: "今天适合把生活过得有一点仪式感。"
    )

    private static let almanacPairs = [
        (good: "出行 祭祀\n沐浴 理发", avoid: "开市 入宅\n动土 安葬"),
        (good: "留白 整理\n早睡 记录", avoid: "拖延 熬夜\n心不在焉"),
        (good: "会友 回信\n散步 整理", avoid: "争执 冲动\n略过小事"),
        (good: "读书 修整\n清扫 计划", avoid: "急躁 冒进\n重复消耗"),
        (good: "表达 整理\n下厨 复盘", avoid: "冷处理\n无意识滑动"),
        (good: "启程 采购\n沟通 定稿", avoid: "迟到 忘事\n匆忙结尾"),
        (good: "静养 写字\n补撕 看展", avoid: "过量安排\n把喜欢搁置")
    ]

    private static let quotes = [
        DailyQuote(text: "把今天慢慢翻过去，明天才会长出新的一页。", author: "可撕日历"),
        DailyQuote(text: "日历不是催促，而是提醒你认真经过。", author: "可撕日历"),
        DailyQuote(text: "把普通的一天过出手感，生活就会有纸的温度。", author: "可撕日历"),
        DailyQuote(text: "愿你撕开的不只是日期，还有一点点迟疑。", author: "可撕日历"),
        DailyQuote(text: "再平常的日子，被认真对待以后都会发光。", author: "可撕日历"),
        DailyQuote(text: "把今天收好，明天会更轻一点。", author: "可撕日历"),
        DailyQuote(text: "生活不是赶路，是一页一页地翻到自己喜欢的样子。", author: "可撕日历")
    ]

    private static let completionEmojis = [
        "🌤️", "🌙", "🌱", "🍀", "🌻", "🍎", "🍵", "🪴",
        "☁️", "⭐️", "🌈", "🫧", "🕊️", "🍊", "🧸", "📮"
    ]
}
