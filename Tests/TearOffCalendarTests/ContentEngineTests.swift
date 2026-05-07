import XCTest

@testable import TearOffCalendar

final class ContentEngineTests: XCTestCase {
    private let calendar = Calendar.appGregorian

    func testDayContentFormatsBaseGregorianFields() {
        let service = DayContentService(calendar: calendar)
        let content = service.makeContent(for: fixedDate(year: 2026, month: 4, day: 24))

        XCTAssertEqual(content.dayNumberText, "24")
        XCTAssertEqual(content.weekdayText, "星期五")
        XCTAssertEqual(content.monthText, "四月")
        XCTAssertEqual(content.yearText, "二零二六年")
        XCTAssertEqual(content.monthYearText, "2026年4月")
    }

    func testDayContentProvidesFestivalAndSimplifiedAlmanac() {
        let service = DayContentService(calendar: calendar)
        let content = service.makeContent(for: fixedDate(year: 2026, month: 10, day: 1))

        XCTAssertTrue(content.lunarText.hasPrefix("农历 "))
        XCTAssertEqual(content.specialMoment.kind, .festival)
        XCTAssertEqual(content.specialMoment.title, "国庆节")
        XCTAssertEqual(content.holiday?.name, "国庆节")
        XCTAssertEqual(content.holiday?.isOffDay, true)
        XCTAssertFalse(content.almanac.good.isEmpty)
        XCTAssertFalse(content.almanac.avoid.isEmpty)
    }

    func testDayContentUsesGeneratedRealAlmanacData() {
        let service = DayContentService(calendar: calendar)
        let content = service.makeContent(for: fixedDate(year: 2026, month: 4, day: 24))

        XCTAssertEqual(content.almanac.good, "祭祀 修饰垣墙 馀事勿取")
        XCTAssertEqual(content.almanac.avoid, "开光 修造 动土 破土")
        XCTAssertEqual(content.almanac.yearGanZhi, "丙午")
        XCTAssertEqual(content.almanac.monthGanZhi, "壬辰")
        XCTAssertEqual(content.almanac.dayGanZhi, "戊辰")
        XCTAssertEqual(content.almanac.conflict, "(壬戌)狗")
        XCTAssertEqual(content.almanac.sha, "南")
        XCTAssertEqual(content.almanac.heavenlyOfficerType, "黄道")
    }

    func testDayContentProvidesSolarTermWhenDateMatchesTermSeed() {
        let service = DayContentService(calendar: calendar)
        let content = service.makeContent(for: fixedDate(year: 2026, month: 4, day: 20))

        XCTAssertEqual(content.specialMoment.kind, .solarTerm)
        XCTAssertEqual(content.specialMoment.title, "谷雨")
        XCTAssertEqual(content.specialMoment.kind.displayName, "二十四节气")
    }

    func testDayContentFallsBackToSeasonalMomentWhenNoFestivalOrSolarTerm() {
        let service = DayContentService(calendar: calendar)
        let content = service.makeContent(for: fixedDate(year: 2026, month: 4, day: 24))

        XCTAssertEqual(content.specialMoment.kind, .seasonal)
        XCTAssertEqual(content.specialMoment.title, "暮春")
        XCTAssertFalse(content.specialMoment.detail.isEmpty)
    }

    func testDayContentReturnsStableDailyQuoteForSameDay() {
        let service = DayContentService(calendar: calendar)
        let date = fixedDate(year: 2026, month: 4, day: 24)

        let first = service.makeContent(for: date).quote
        let second = service.makeContent(for: date).quote

        XCTAssertEqual(first, second)
        XCTAssertFalse(first.text.isEmpty)
    }

    func testDayContentUsesPublicDomainQuoteDataset() {
        let provider = DailyQuoteDataProvider()

        XCTAssertEqual(provider.quoteCount, 10_000)
        XCTAssertEqual(provider.quote(forDayKey: "2024-01-01"), provider.quote(forDayKey: "2024-01-01"))
        XCTAssertFalse(provider.quote(forDayKey: "2026-04-24")?.text.isEmpty ?? true)
    }

    func testDailyQuoteDatasetDoesNotExposeReminderSuffixes() {
        let quotes = loadDailyQuoteDatasetForTest()

        XCTAssertEqual(quotes.count, 10_000)
        for quote in quotes {
            XCTAssertFalse(
                quote.range(of: #"（第\d+次提醒）"#, options: .regularExpression) != nil,
                "Quote still contains reminder suffix: \(quote)"
            )
        }
    }

    func testDayContentProvidesStableCompletionEmoji() {
        let service = DayContentService(calendar: calendar)
        let date = fixedDate(year: 2026, month: 4, day: 24)

        let first = service.makeContent(for: date).completionEmoji
        let second = service.makeContent(for: date).completionEmoji

        XCTAssertEqual(first, second)
        XCTAssertFalse(first.isEmpty)
    }

    func testDayContentFormatsRealLunarTextAndShortLabel() {
        let service = DayContentService(calendar: calendar)
        let content = service.makeContent(for: fixedDate(year: 2026, month: 4, day: 24))

        XCTAssertEqual(content.lunarText, "农历 丙午年三月初八")
        XCTAssertEqual(content.lunarDayText, "初八")
        XCTAssertNil(content.holiday)
    }

    func testDayContentRecognizesMakeUpWorkdayFromHolidayData() {
        let service = DayContentService(calendar: calendar)
        let content = service.makeContent(for: fixedDate(year: 2026, month: 1, day: 4))

        XCTAssertEqual(content.holiday?.name, "元旦")
        XCTAssertEqual(content.holiday?.isOffDay, false)
        XCTAssertEqual(content.specialMoment.title, "元旦")
    }

    func testHolidayDataProviderDocumentsCoveredYears() {
        let provider = HolidayDataProvider()

        XCTAssertTrue(provider.hasStaticData(forYear: 2024))
        XCTAssertTrue(provider.hasStaticData(forYear: 2026))
        XCTAssertFalse(provider.hasStaticData(forYear: 2027))
    }

    func testHolidayDataProviderFindsNextOffDayAndSkipsMakeUpWorkday() {
        let provider = HolidayDataProvider()
        let holiday = provider.nextOffDay(on: fixedDate(year: 2026, month: 5, day: 6), calendar: calendar)

        XCTAssertEqual(holiday?.dayKey, "2026-06-19")
        XCTAssertEqual(holiday?.info.name, "端午节")
        XCTAssertEqual(holiday?.info.isOffDay, true)
    }

    func testHolidayDataProviderReturnsTodayWhenTodayIsOffDay() {
        let provider = HolidayDataProvider()
        let holiday = provider.nextOffDay(on: fixedDate(year: 2026, month: 10, day: 1), calendar: calendar)

        XCTAssertEqual(holiday?.dayKey, "2026-10-01")
        XCTAssertEqual(holiday?.info.name, "国庆节")
    }

    func testAlmanacDataProviderDocumentsCoveredYears() {
        let provider = AlmanacDataProvider()

        XCTAssertTrue(provider.hasStaticData(forYear: 2024))
        XCTAssertTrue(provider.hasStaticData(forYear: 2026))
        XCTAssertFalse(provider.hasStaticData(forYear: 2027))
    }

    func testFeaturedAnniversaryPrefersPinnedUpcomingDate() {
        let service = FeaturedAnniversaryService(calendar: calendar)
        let currentDate = fixedDate(year: 2026, month: 4, day: 24)
        let anniversaries = [
            Anniversary(title: "周末出游", targetDate: fixedDate(year: 2026, month: 4, day: 26), isPinned: false),
            Anniversary(title: "妈妈生日", targetDate: fixedDate(year: 2026, month: 5, day: 10), isPinned: true),
            Anniversary(title: "旅行", targetDate: fixedDate(year: 2026, month: 6, day: 1), isPinned: false)
        ]

        let featured = service.selectFeaturedAnniversary(from: anniversaries, on: currentDate)

        XCTAssertEqual(featured?.title, "妈妈生日")
        XCTAssertEqual(featured?.headline, "还有 16 天")
    }

    func testFeaturedAnniversaryRecalculatesWhenCurrentDateChanges() {
        let service = FeaturedAnniversaryService(calendar: calendar)
        let anniversaries = [
            Anniversary(title: "妈妈生日", targetDate: fixedDate(year: 2026, month: 5, day: 10), isPinned: true)
        ]

        let today = service.selectFeaturedAnniversary(
            from: anniversaries,
            on: fixedDate(year: 2026, month: 5, day: 10)
        )
        let past = service.selectFeaturedAnniversary(
            from: anniversaries,
            on: fixedDate(year: 2026, month: 5, day: 12)
        )

        XCTAssertEqual(today?.headline, "就是今天")
        XCTAssertEqual(past?.headline, "已过 2 天")
    }

    func testFeaturedAnniversaryReturnsNilForEmptyInput() {
        let service = FeaturedAnniversaryService(calendar: calendar)
        let featured = service.selectFeaturedAnniversary(from: [], on: fixedDate(year: 2026, month: 4, day: 24))

        XCTAssertNil(featured)
    }

    func testHolidaySuggestionAppearsForEmptyAnniversaryList() {
        let service = HolidaySuggestionService(calendar: calendar)
        let suggestion = service.makeSuggestion(
            upcomingHoliday: upcomingHoliday(dayKey: "2026-06-19", name: "端午节"),
            anniversaries: [],
            currentDate: fixedDate(year: 2026, month: 5, day: 6),
            acceptedDayKey: nil,
            dismissedDayKey: nil
        )

        XCTAssertEqual(suggestion?.title, "端午节")
        XCTAssertEqual(suggestion?.dayKey, "2026-06-19")
        XCTAssertEqual(suggestion?.daysUntil, 44)
    }

    func testHolidaySuggestionHidesAfterUserAcceptedOrDismissedSameHoliday() {
        let service = HolidaySuggestionService(calendar: calendar)
        let holiday = upcomingHoliday(dayKey: "2026-06-19", name: "端午节")
        let currentDate = fixedDate(year: 2026, month: 5, day: 6)

        let accepted = service.makeSuggestion(
            upcomingHoliday: holiday,
            anniversaries: [],
            currentDate: currentDate,
            acceptedDayKey: "2026-06-19",
            dismissedDayKey: nil
        )
        let dismissed = service.makeSuggestion(
            upcomingHoliday: holiday,
            anniversaries: [],
            currentDate: currentDate,
            acceptedDayKey: nil,
            dismissedDayKey: "2026-06-19"
        )

        XCTAssertNil(accepted)
        XCTAssertNil(dismissed)
    }

    func testHolidaySuggestionHidesWhenUserAlreadyHasAnniversary() {
        let service = HolidaySuggestionService(calendar: calendar)
        let suggestion = service.makeSuggestion(
            upcomingHoliday: upcomingHoliday(dayKey: "2026-06-19", name: "端午节"),
            anniversaries: [
                Anniversary(title: "生日", targetDate: fixedDate(year: 2026, month: 8, day: 10))
            ],
            currentDate: fixedDate(year: 2026, month: 5, day: 6),
            acceptedDayKey: nil,
            dismissedDayKey: nil
        )

        XCTAssertNil(suggestion)
    }

    private func fixedDate(year: Int, month: Int, day: Int) -> Date {
        var components = DateComponents()
        components.calendar = calendar
        components.timeZone = calendar.timeZone
        components.year = year
        components.month = month
        components.day = day
        components.hour = 12
        return components.date.map { calendar.startOfDay(for: $0) } ?? .distantPast
    }

    private func upcomingHoliday(dayKey: String, name: String) -> UpcomingHoliday {
        UpcomingHoliday(
            date: CalendarDay.date(forDayKey: dayKey, calendar: calendar) ?? .distantPast,
            dayKey: dayKey,
            info: DayHolidayInfo(name: name, isOffDay: true)
        )
    }

    private func loadDailyQuoteDatasetForTest() -> [String] {
        let bundles = [Bundle.main] + Bundle.allBundles + Bundle.allFrameworks
        guard let url = bundles.lazy.compactMap({ bundle in
            bundle.url(forResource: "daily-quotes-public-domain", withExtension: "json")
        }).first else {
            XCTFail("Missing daily quote dataset resource")
            return []
        }

        do {
            let data = try Data(contentsOf: url)
            return try JSONDecoder().decode([String].self, from: data)
        } catch {
            XCTFail("Failed to load daily quote dataset: \(error.localizedDescription)")
            return []
        }
    }
}
