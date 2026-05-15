import SwiftData
import XCTest

@testable import TearOffCalendar

// MARK: - AlmanacQueryService Tests

final class AlmanacQueryServiceTests: XCTestCase {
    private let service = AlmanacQueryService(calendar: .appGregorian)

    func testAuspiciousDaysForMarryIn2026May() {
        let days = service.auspiciousDays(inYear: 2026, month: 5, for: .marry)
        // 数据覆盖 2026 年，结果应非空
        XCTAssertFalse(days.isEmpty, "Expected auspicious days for marry in 2026-05")
        // 每条结果的 goodItems 应包含嫁娶相关词
        for day in days {
            let hasKeyword = day.goodItems.contains { item in
                AlmanacEventKind.marry.almanacKeywords.contains { item.contains($0) || $0.contains(item) }
            }
            XCTAssertTrue(hasKeyword, "Day \(day.date) should contain marry keyword in goodItems: \(day.goodItems)")
        }
    }

    func testAuspiciousDaysForMoveIn2026June() {
        let days = service.auspiciousDays(inYear: 2026, month: 6, for: .move)
        XCTAssertFalse(days.isEmpty, "Expected auspicious days for move in 2026-06")
    }

    func testAuspiciousDaysForUncoveredYearReturnsEmpty() {
        let days = service.auspiciousDays(inYear: 2030, month: 5, for: .marry)
        XCTAssertTrue(days.isEmpty, "Should return empty for uncovered year")
    }

    func testDayAlmanacReturnsResultForCoveredDate() {
        var components = DateComponents()
        components.year = 2026
        components.month = 5
        components.day = 12
        let date = Calendar.appGregorian.date(from: components)!
        let result = service.dayAlmanac(for: date)
        XCTAssertNotNil(result, "Should return almanac for 2026-05-12")
        XCTAssertFalse(result?.goodItems.isEmpty ?? true, "goodItems should not be empty")
        XCTAssertFalse(result?.avoidItems.isEmpty ?? true, "avoidItems should not be empty")
    }

    func testDayAlmanacReturnsNilForUncoveredDate() {
        var components = DateComponents()
        components.year = 2030
        components.month = 1
        components.day = 1
        let date = Calendar.appGregorian.date(from: components)!
        let result = service.dayAlmanac(for: date)
        XCTAssertNil(result, "Should return nil for uncovered year")
    }

    func testHasDataForCoveredYears() {
        XCTAssertTrue(service.hasData(forYear: 2024))
        XCTAssertTrue(service.hasData(forYear: 2025))
        XCTAssertTrue(service.hasData(forYear: 2026))
        XCTAssertFalse(service.hasData(forYear: 2027))
    }
}

// MARK: - AlmanacEventKind Tests

final class AlmanacEventKindTests: XCTestCase {

    func testDetectMarryKeywords() {
        XCTAssertEqual(AlmanacEventKind.detect(in: "本月适合结婚的日子"), .marry)
        XCTAssertEqual(AlmanacEventKind.detect(in: "这个月嫁娶吉日"), .marry)
    }

    func testDetectOpenKeywords() {
        XCTAssertEqual(AlmanacEventKind.detect(in: "本月适合开业的日子"), .open)
        XCTAssertEqual(AlmanacEventKind.detect(in: "下个月开市吉日"), .open)
    }

    func testDetectMoveKeywords() {
        XCTAssertEqual(AlmanacEventKind.detect(in: "本月适合搬家的日子"), .move)
        XCTAssertEqual(AlmanacEventKind.detect(in: "入宅吉日"), .move)
        XCTAssertEqual(AlmanacEventKind.detect(in: "乔迁好日子"), .move)
    }

    func testDetectPrayKeywords() {
        XCTAssertEqual(AlmanacEventKind.detect(in: "本月适合祈福的日子"), .pray)
    }

    func testDetectTravelKeywords() {
        XCTAssertEqual(AlmanacEventKind.detect(in: "本月适合出行的日子"), .travel)
        XCTAssertEqual(AlmanacEventKind.detect(in: "旅游吉日"), .travel)
    }

    func testDetectNilForUnknownKeyword() {
        XCTAssertNil(AlmanacEventKind.detect(in: "今天天气怎么样"))
        XCTAssertNil(AlmanacEventKind.detect(in: "查询全部纪念日"))
    }
}

// MARK: - Parser Tests

final class TextAssistantAlmanacParserTests: XCTestCase {
    private let parser = TextAssistantIntentParser(calendar: .appGregorian)

    func testParsesCurrentMonthMarryQuery() throws {
        let command = try parser.parse(
            "本月适合结婚的日子",
            referenceDate: fixedDate(year: 2026, month: 5, day: 7)
        )
        XCTAssertEqual(command.kind, .queryAuspiciousDays)
        XCTAssertEqual(command.keyword, AlmanacEventKind.marry.rawValue)
        // date 应为 2026-05-01
        let components = Calendar.appGregorian.dateComponents([.year, .month, .day], from: command.date!)
        XCTAssertEqual(components.year, 2026)
        XCTAssertEqual(components.month, 5)
        XCTAssertEqual(components.day, 1)
        XCTAssertFalse(command.requiresConfirmation)
    }

    func testParsesThisMonthMoveQuery() throws {
        let command = try parser.parse(
            "这个月适合搬家的吉日",
            referenceDate: fixedDate(year: 2026, month: 5, day: 7)
        )
        XCTAssertEqual(command.kind, .queryAuspiciousDays)
        XCTAssertEqual(command.keyword, AlmanacEventKind.move.rawValue)
    }

    func testParsesNextMonthOpenQuery() throws {
        let command = try parser.parse(
            "下个月适合开业的日子",
            referenceDate: fixedDate(year: 2026, month: 5, day: 7)
        )
        XCTAssertEqual(command.kind, .queryAuspiciousDays)
        XCTAssertEqual(command.keyword, AlmanacEventKind.open.rawValue)
        let components = Calendar.appGregorian.dateComponents([.year, .month], from: command.date!)
        XCTAssertEqual(components.month, 6)
    }

    func testParsesExplicitMonthQuery() throws {
        let command = try parser.parse(
            "6月适合祈福的日期",
            referenceDate: fixedDate(year: 2026, month: 5, day: 7)
        )
        XCTAssertEqual(command.kind, .queryAuspiciousDays)
        XCTAssertEqual(command.keyword, AlmanacEventKind.pray.rawValue)
        let components = Calendar.appGregorian.dateComponents([.month], from: command.date!)
        XCTAssertEqual(components.month, 6)
    }

    func testParsesDayAlmanacQuery() throws {
        let command = try parser.parse(
            "5月12日适合做什么",
            referenceDate: fixedDate(year: 2026, month: 5, day: 7)
        )
        XCTAssertEqual(command.kind, .queryDayAlmanac)
        let components = Calendar.appGregorian.dateComponents([.month, .day], from: command.date!)
        XCTAssertEqual(components.month, 5)
        XCTAssertEqual(components.day, 12)
        XCTAssertFalse(command.requiresConfirmation)
    }

    func testParsesDayAlmanacQueryWithYiWording() throws {
        let command = try parser.parse(
            "今天宜什么",
            referenceDate: fixedDate(year: 2026, month: 5, day: 7)
        )
        XCTAssertEqual(command.kind, .queryDayAlmanac)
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

// MARK: - Executor Tests

@MainActor
final class TextAssistantAlmanacExecutorTests: XCTestCase {
    private let parser = TextAssistantIntentParser(calendar: .appGregorian)
    private let executor = TextAssistantExecutor(calendar: .appGregorian)

    func testAuspiciousDaysQueryReturnsMessage() throws {
        let container = try makeInMemoryContainer()
        let command = try parser.parse(
            "本月适合结婚的日子",
            referenceDate: fixedDate(year: 2026, month: 5, day: 7)
        )
        let result = try executor.execute(
            command,
            modelContext: container.mainContext,
            referenceDate: fixedDate(year: 2026, month: 5, day: 7)
        )
        if case let .message(title, message) = result {
            XCTAssertTrue(title.contains("结婚") || title.contains("嫁娶"), "Title should mention event: \(title)")
            XCTAssertFalse(message.isEmpty)
        } else {
            XCTFail("Expected .message result")
        }
    }

    func testDayAlmanacQueryReturnsYiJi() throws {
        let container = try makeInMemoryContainer()
        let command = try parser.parse(
            "5月12日适合做什么",
            referenceDate: fixedDate(year: 2026, month: 5, day: 7)
        )
        let result = try executor.execute(
            command,
            modelContext: container.mainContext,
            referenceDate: fixedDate(year: 2026, month: 5, day: 7)
        )
        if case let .message(_, message) = result {
            XCTAssertTrue(message.contains("宜"), "Message should contain 宜: \(message)")
            XCTAssertTrue(message.contains("忌"), "Message should contain 忌: \(message)")
        } else {
            XCTFail("Expected .message result")
        }
    }

    func testAuspiciousDaysForUncoveredYearReturnsNoDataMessage() throws {
        let container = try makeInMemoryContainer()
        let command = try parser.parse(
            "本月适合结婚的日子",
            referenceDate: fixedDate(year: 2030, month: 5, day: 7)
        )
        let result = try executor.execute(
            command,
            modelContext: container.mainContext,
            referenceDate: fixedDate(year: 2030, month: 5, day: 7)
        )
        if case let .message(title, _) = result {
            XCTAssertEqual(title, "暂未收录")
        } else {
            XCTFail("Expected .message result")
        }
    }

    private func makeInMemoryContainer() throws -> ModelContainer {
        let schema = Schema([
            CalendarBook.self,
            UserCalendarState.self,
            TearPageRecord.self,
            Anniversary.self
        ])
        let configuration = ModelConfiguration(schema: schema, isStoredInMemoryOnly: true)
        return try ModelContainer(for: schema, configurations: [configuration])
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
