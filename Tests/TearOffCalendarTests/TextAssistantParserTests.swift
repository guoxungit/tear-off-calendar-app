import XCTest

@testable import TearOffCalendar

final class TextAssistantParserTests: XCTestCase {
    private let parser = TextAssistantIntentParser(calendar: .appGregorian)

    func testParsesAddAnniversaryCommand() throws {
        let command = try parser.parse(
            "帮我在6月27日添加结婚纪念日",
            referenceDate: fixedDate(year: 2026, month: 5, day: 7)
        )

        XCTAssertEqual(command.kind, .addAnniversary)
        XCTAssertEqual(command.title, "结婚纪念日")
        XCTAssertEqual(command.date, fixedDate(year: 2026, month: 6, day: 27))
        XCTAssertTrue(command.requiresConfirmation)
    }

    func testParsesDeleteAnniversaryCommand() throws {
        let command = try parser.parse(
            "删除6月27日的结婚纪念日",
            referenceDate: fixedDate(year: 2026, month: 5, day: 7)
        )

        XCTAssertEqual(command.kind, .deleteAnniversary)
        XCTAssertEqual(command.title, "结婚纪念日")
        XCTAssertEqual(command.date, fixedDate(year: 2026, month: 6, day: 27))
        XCTAssertTrue(command.requiresConfirmation)
    }

    func testParsesWeekdayQueryWithZhouAndLibaiAliases() throws {
        let commandA = try parser.parse(
            "2026年6月27日周几",
            referenceDate: fixedDate(year: 2026, month: 5, day: 7)
        )
        let commandB = try parser.parse(
            "2026年6月27日礼拜几",
            referenceDate: fixedDate(year: 2026, month: 5, day: 7)
        )

        XCTAssertEqual(commandA.kind, .queryWeekday)
        XCTAssertEqual(commandB.kind, .queryWeekday)
        XCTAssertEqual(commandA.date, fixedDate(year: 2026, month: 6, day: 27))
        XCTAssertEqual(commandB.date, fixedDate(year: 2026, month: 6, day: 27))
    }

    func testParsesHolidayQuery() throws {
        let command = try parser.parse(
            "2026年10月1日放假吗",
            referenceDate: fixedDate(year: 2026, month: 5, day: 7)
        )

        XCTAssertEqual(command.kind, .queryHoliday)
        XCTAssertEqual(command.date, fixedDate(year: 2026, month: 10, day: 1))
        XCTAssertFalse(command.requiresConfirmation)
    }

    func testParsesNamedHolidayQuery() throws {
        let command = try parser.parse(
            "国庆放几天",
            referenceDate: fixedDate(year: 2026, month: 5, day: 7)
        )

        XCTAssertEqual(command.kind, .queryHoliday)
        XCTAssertEqual(command.date, fixedDate(year: 2026, month: 10, day: 1))
    }

    func testParsesPastYearHolidayPlanningQuery() throws {
        let command = try parser.parse(
            "2024年国庆节放几天",
            referenceDate: fixedDate(year: 2026, month: 5, day: 7)
        )

        XCTAssertEqual(command.kind, .queryHoliday)
        XCTAssertEqual(command.date, fixedDate(year: 2024, month: 10, day: 1))
    }

    func testParsesRelativeYearHolidayDateQuery() throws {
        let command = try parser.parse(
            "去年中秋节是哪天",
            referenceDate: fixedDate(year: 2026, month: 5, day: 7)
        )

        XCTAssertEqual(command.kind, .queryHoliday)
        XCTAssertEqual(command.date, fixedDate(year: 2025, month: 10, day: 1))
    }

    func testParsesExplicitYearSpringFestivalDateQuery() throws {
        let command = try parser.parse(
            "2026年春节是哪天",
            referenceDate: fixedDate(year: 2026, month: 5, day: 7)
        )

        XCTAssertEqual(command.kind, .queryHoliday)
        XCTAssertEqual(command.date, fixedDate(year: 2026, month: 2, day: 15))
    }

    func testParsesAnniversaryDateQuery() throws {
        let command = try parser.parse(
            "6月3日是什么日子",
            referenceDate: fixedDate(year: 2026, month: 5, day: 7)
        )

        XCTAssertEqual(command.kind, .queryAnniversary)
        XCTAssertEqual(command.date, fixedDate(year: 2026, month: 6, day: 3))
        XCTAssertFalse(command.requiresConfirmation)
    }

    func testParsesRecentAnniversaryQuery() throws {
        let command = try parser.parse(
            "最近有什么纪念日",
            referenceDate: fixedDate(year: 2026, month: 5, day: 7)
        )

        XCTAssertEqual(command.kind, .queryRecentAnniversary)
        XCTAssertEqual(command.date, fixedDate(year: 2026, month: 5, day: 7))
        XCTAssertFalse(command.requiresConfirmation)
    }

    func testParsesHolidayAnniversaryAddCommand() throws {
        let command = try parser.parse(
            "添加端午节纪念日",
            referenceDate: fixedDate(year: 2026, month: 5, day: 7)
        )

        XCTAssertEqual(command.kind, .addAnniversary)
        XCTAssertEqual(command.title, "端午节")
        XCTAssertEqual(command.date, fixedDate(year: 2026, month: 6, day: 19))
        XCTAssertTrue(command.requiresConfirmation)
    }

    func testParsesCountdownDayAsAnniversaryAddCommand() throws {
        let command = try parser.parse(
            "添加6月3日宝宝生日倒数日",
            referenceDate: fixedDate(year: 2026, month: 5, day: 7)
        )

        XCTAssertEqual(command.kind, .addAnniversary)
        XCTAssertEqual(command.title, "宝宝生日倒数日")
        XCTAssertEqual(command.date, fixedDate(year: 2026, month: 6, day: 3))
    }

    func testParsesDeleteAllAnniversariesCommand() throws {
        let command = try parser.parse(
            "删除全部纪念日",
            referenceDate: fixedDate(year: 2026, month: 5, day: 7)
        )

        XCTAssertEqual(command.kind, .deleteAllAnniversaries)
        XCTAssertTrue(command.requiresConfirmation)
    }

    func testParsesQueryAllAnniversariesCommand() throws {
        let command = try parser.parse(
            "查询全部倒数日",
            referenceDate: fixedDate(year: 2026, month: 5, day: 7)
        )

        XCTAssertEqual(command.kind, .queryAllAnniversaries)
        XCTAssertFalse(command.requiresConfirmation)
    }

    func testNormalizesChineseDateNumbers() throws {
        let command = try parser.parse(
            "帮我在六月二十七号新增结婚纪念日",
            referenceDate: fixedDate(year: 2026, month: 5, day: 7)
        )

        XCTAssertEqual(command.normalizedText, "帮我在6月27日新增结婚纪念日")
        XCTAssertEqual(command.date, fixedDate(year: 2026, month: 6, day: 27))
    }

    func testMonthDayWithoutYearUsesNextYearWhenDateAlreadyPassed() throws {
        let command = try parser.parse(
            "帮我在1月2日添加纪念日",
            referenceDate: fixedDate(year: 2026, month: 5, day: 7)
        )

        XCTAssertEqual(command.date, fixedDate(year: 2027, month: 1, day: 2))
    }

    func testParsesRelativeDates() throws {
        let command = try parser.parse(
            "明天添加产品复盘日",
            referenceDate: fixedDate(year: 2026, month: 5, day: 7)
        )

        XCTAssertEqual(command.kind, .addAnniversary)
        XCTAssertEqual(command.title, "产品复盘日")
        XCTAssertEqual(command.date, fixedDate(year: 2026, month: 5, day: 8))
    }

    func testParsesNextWeekday() throws {
        let command = try parser.parse(
            "下周一添加团队纪念日",
            referenceDate: fixedDate(year: 2026, month: 5, day: 7)
        )

        XCTAssertEqual(command.date, fixedDate(year: 2026, month: 5, day: 11))
    }

    func testReportsParserErrors() {
        XCTAssertThrowsError(try parser.parse("", referenceDate: fixedDate(year: 2026, month: 5, day: 7))) { error in
            XCTAssertEqual(error as? TextAssistantParserError, .emptyInput)
        }

        XCTAssertThrowsError(try parser.parse("帮我添加结婚纪念日", referenceDate: fixedDate(year: 2026, month: 5, day: 7))) { error in
            XCTAssertEqual(error as? TextAssistantParserError, .missingDate)
        }

        XCTAssertThrowsError(try parser.parse("帮我在6月27日添加", referenceDate: fixedDate(year: 2026, month: 5, day: 7))) { error in
            XCTAssertEqual(error as? TextAssistantParserError, .missingTitle)
        }

        XCTAssertThrowsError(try parser.parse("今天天气怎么样", referenceDate: fixedDate(year: 2026, month: 5, day: 7))) { error in
            XCTAssertEqual(error as? TextAssistantParserError, .unsupportedIntent)
        }
    }

    func testParserErrorMessagesAskForCompleteInstruction() {
        XCTAssertEqual(
            TextAssistantParserError.unsupportedIntent.localizedDescription,
            "暂时还不支持这类指令，请重新输入完整指令"
        )
        XCTAssertEqual(
            TextAssistantParserError.missingDate.localizedDescription,
            "没有识别到日期，请重新输入完整指令"
        )
        XCTAssertEqual(
            TextAssistantParserError.missingTitle.localizedDescription,
            "没有识别到纪念日名称，请重新输入完整指令"
        )
    }

    private func fixedDate(year: Int, month: Int, day: Int) -> Date {
        var components = DateComponents()
        components.calendar = .appGregorian
        components.timeZone = Calendar.appGregorian.timeZone
        components.year = year
        components.month = month
        components.day = day
        components.hour = 12
        return components.date.map { Calendar.appGregorian.startOfDay(for: $0) } ?? .distantPast
    }
}
