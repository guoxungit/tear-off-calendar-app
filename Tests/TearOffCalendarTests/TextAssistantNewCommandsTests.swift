import SwiftData
import XCTest

@testable import TearOffCalendar

// MARK: - Parser Tests

final class TextAssistantNewCommandsParserTests: XCTestCase {
    private let parser = TextAssistantIntentParser(calendar: .appGregorian)

    // MARK: 纪念日增强 - 修改日期

    func testParsesEditAnniversaryDateCommand() throws {
        let command = try parser.parse(
            "把结婚纪念日改为7月1日",
            referenceDate: fixedDate(year: 2026, month: 5, day: 7)
        )
        XCTAssertEqual(command.kind, .editAnniversaryDate)
        XCTAssertEqual(command.newDate, fixedDate(year: 2026, month: 7, day: 1))
        XCTAssertTrue(command.requiresConfirmation)
    }

    func testParsesEditAnniversaryDateWithModifyKeyword() throws {
        let command = try parser.parse(
            "修改结婚纪念日日期为8月15日",
            referenceDate: fixedDate(year: 2026, month: 5, day: 7)
        )
        XCTAssertEqual(command.kind, .editAnniversaryDate)
        XCTAssertEqual(command.newDate, fixedDate(year: 2026, month: 8, day: 15))
    }

    // MARK: 纪念日增强 - 修改名称

    func testParsesEditAnniversaryTitleCommand() throws {
        let command = try parser.parse(
            "把结婚纪念日改名为周年纪念",
            referenceDate: fixedDate(year: 2026, month: 5, day: 7)
        )
        XCTAssertEqual(command.kind, .editAnniversaryTitle)
        XCTAssertEqual(command.title, "结婚纪念日")
        XCTAssertEqual(command.newTitle, "周年纪念")
        XCTAssertTrue(command.requiresConfirmation)
    }

    func testParsesRenameAnniversaryCommand() throws {
        let command = try parser.parse(
            "将宝宝生日重命名为小宝生日",
            referenceDate: fixedDate(year: 2026, month: 5, day: 7)
        )
        XCTAssertEqual(command.kind, .editAnniversaryTitle)
        XCTAssertEqual(command.newTitle, "小宝生日")
    }

    // MARK: 纪念日增强 - 置顶

    func testParsesPinAnniversaryCommand() throws {
        let command = try parser.parse(
            "置顶宝宝生日",
            referenceDate: fixedDate(year: 2026, month: 5, day: 7)
        )
        XCTAssertEqual(command.kind, .pinAnniversary)
        XCTAssertEqual(command.title, "宝宝生日")
        XCTAssertTrue(command.requiresConfirmation)
    }

    func testParsesUnpinAnniversaryCommand() throws {
        let command = try parser.parse(
            "取消置顶宝宝生日",
            referenceDate: fixedDate(year: 2026, month: 5, day: 7)
        )
        XCTAssertEqual(command.kind, .unpinAnniversary)
        XCTAssertEqual(command.title, "宝宝生日")
        XCTAssertTrue(command.requiresConfirmation)
    }

    // MARK: 纪念日增强 - 搜索

    func testParsesSearchAnniversaryCommand() throws {
        let command = try parser.parse(
            "搜索包含生日的纪念日",
            referenceDate: fixedDate(year: 2026, month: 5, day: 7)
        )
        XCTAssertEqual(command.kind, .searchAnniversary)
        XCTAssertEqual(command.keyword, "生日")
        XCTAssertFalse(command.requiresConfirmation)
    }

    func testParsesSearchAnniversaryWithFindKeyword() throws {
        let command = try parser.parse(
            "查找结婚纪念日",
            referenceDate: fixedDate(year: 2026, month: 5, day: 7)
        )
        XCTAssertEqual(command.kind, .searchAnniversary)
        XCTAssertEqual(command.keyword, "结婚")
    }

    // MARK: 倒计时查询

    func testParsesCountdownToHolidayCommand() throws {
        let command = try parser.parse(
            "距离国庆节还有几天",
            referenceDate: fixedDate(year: 2026, month: 5, day: 7)
        )
        XCTAssertEqual(command.kind, .countdownToDate)
        XCTAssertNotNil(command.date)
        XCTAssertFalse(command.requiresConfirmation)
    }

    func testParsesCountdownToDateCommand() throws {
        let command = try parser.parse(
            "6月27日还有多久",
            referenceDate: fixedDate(year: 2026, month: 5, day: 7)
        )
        XCTAssertEqual(command.kind, .countdownToDate)
        XCTAssertEqual(command.date, fixedDate(year: 2026, month: 6, day: 27))
    }

    func testParsesCountdownFromDateCommand() throws {
        let command = try parser.parse(
            "今天距离元旦过了多少天",
            referenceDate: fixedDate(year: 2026, month: 5, day: 7)
        )
        XCTAssertEqual(command.kind, .countdownFromDate)
        XCTAssertNotNil(command.date)
    }

    // MARK: 日期计算

    func testParsesDateOffsetAddCommand() throws {
        let command = try parser.parse(
            "6月27日加30天是哪天",
            referenceDate: fixedDate(year: 2026, month: 5, day: 7)
        )
        XCTAssertEqual(command.kind, .dateOffset)
        XCTAssertEqual(command.date, fixedDate(year: 2026, month: 6, day: 27))
        XCTAssertEqual(command.offsetDays, 30)
    }

    func testParsesDateOffsetSubtractCommand() throws {
        let command = try parser.parse(
            "今天减7天是哪天",
            referenceDate: fixedDate(year: 2026, month: 5, day: 7)
        )
        XCTAssertEqual(command.kind, .dateOffset)
        XCTAssertEqual(command.offsetDays, -7)
    }

    func testParsesDateDiffCommand() throws {
        let command = try parser.parse(
            "2026年6月27日到2026年12月31日有多少天",
            referenceDate: fixedDate(year: 2026, month: 5, day: 7)
        )
        XCTAssertEqual(command.kind, .dateDiff)
        XCTAssertNotNil(command.date)
        XCTAssertNotNil(command.secondDate)
    }

    func testParsesYearRemainingCommand() throws {
        let command = try parser.parse(
            "今年还剩多少天",
            referenceDate: fixedDate(year: 2026, month: 5, day: 7)
        )
        XCTAssertEqual(command.kind, .yearRemaining)
        XCTAssertFalse(command.requiresConfirmation)
    }

    // MARK: 节假日扩展

    func testParsesNextHolidayCommand() throws {
        let command = try parser.parse(
            "下一个节假日是什么时候",
            referenceDate: fixedDate(year: 2026, month: 5, day: 7)
        )
        XCTAssertEqual(command.kind, .queryNextHoliday)
        XCTAssertFalse(command.requiresConfirmation)
    }

    func testParsesNextHolidayWithAlternateWording() throws {
        let command = try parser.parse(
            "最近的法定假期是哪天",
            referenceDate: fixedDate(year: 2026, month: 5, day: 7)
        )
        XCTAssertEqual(command.kind, .queryNextHoliday)
    }

    func testParsesYearHolidayTotalCommand() throws {
        let command = try parser.parse(
            "今年一共放几天假",
            referenceDate: fixedDate(year: 2026, month: 5, day: 7)
        )
        XCTAssertEqual(command.kind, .queryYearHolidayTotal)
        XCTAssertFalse(command.requiresConfirmation)
    }

    func testParsesWeekMakeupWorkCommand() throws {
        let command = try parser.parse(
            "这周有没有调休",
            referenceDate: fixedDate(year: 2026, month: 5, day: 7)
        )
        XCTAssertEqual(command.kind, .queryWeekMakeupWork)
        XCTAssertFalse(command.requiresConfirmation)
    }

    func testParsesWeekMakeupWorkWithBanbanWording() throws {
        let command = try parser.parse(
            "本周有补班吗",
            referenceDate: fixedDate(year: 2026, month: 5, day: 7)
        )
        XCTAssertEqual(command.kind, .queryWeekMakeupWork)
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
final class TextAssistantNewCommandsExecutorTests: XCTestCase {
    private let parser = TextAssistantIntentParser(calendar: .appGregorian)
    private let executor = TextAssistantExecutor(calendar: .appGregorian)

    // MARK: 倒计时

    func testCountdownToFutureDate() throws {
        let container = try makeInMemoryContainer()
        let command = try parser.parse(
            "6月27日还有多久",
            referenceDate: fixedDate(year: 2026, month: 5, day: 7)
        )
        let result = try executor.execute(command, modelContext: container.mainContext, referenceDate: fixedDate(year: 2026, month: 5, day: 7))
        if case let .message(_, message) = result {
            XCTAssertTrue(message.contains("51") || message.contains("天"), "Expected countdown days in message: \(message)")
        } else {
            XCTFail("Expected .message result")
        }
    }

    func testCountdownToTodayReturnsToday() throws {
        let container = try makeInMemoryContainer()
        let today = fixedDate(year: 2026, month: 5, day: 7)
        let command = try parser.parse(
            "5月7日还有多久",
            referenceDate: today
        )
        let result = try executor.execute(command, modelContext: container.mainContext, referenceDate: today)
        if case let .message(_, message) = result {
            XCTAssertTrue(message.contains("今天"), "Expected '今天' in message: \(message)")
        } else {
            XCTFail("Expected .message result")
        }
    }

    // MARK: 日期计算

    func testDateOffsetAdd30Days() throws {
        let container = try makeInMemoryContainer()
        let command = try parser.parse(
            "6月27日加30天是哪天",
            referenceDate: fixedDate(year: 2026, month: 5, day: 7)
        )
        let result = try executor.execute(command, modelContext: container.mainContext, referenceDate: fixedDate(year: 2026, month: 5, day: 7))
        if case let .message(_, message) = result {
            XCTAssertTrue(message.contains("7月27日"), "Expected 2026年7月27日 in message: \(message)")
        } else {
            XCTFail("Expected .message result")
        }
    }

    func testDateDiff() throws {
        let container = try makeInMemoryContainer()
        let command = try parser.parse(
            "2026年6月27日到2026年12月31日有多少天",
            referenceDate: fixedDate(year: 2026, month: 5, day: 7)
        )
        let result = try executor.execute(command, modelContext: container.mainContext, referenceDate: fixedDate(year: 2026, month: 5, day: 7))
        if case let .message(_, message) = result {
            XCTAssertTrue(message.contains("187"), "Expected 187 days in message: \(message)")
        } else {
            XCTFail("Expected .message result")
        }
    }

    func testYearRemaining() throws {
        let container = try makeInMemoryContainer()
        let command = try parser.parse(
            "今年还剩多少天",
            referenceDate: fixedDate(year: 2026, month: 5, day: 7)
        )
        let result = try executor.execute(command, modelContext: container.mainContext, referenceDate: fixedDate(year: 2026, month: 5, day: 7))
        if case let .message(title, message) = result {
            XCTAssertEqual(title, "年度倒计时")
            XCTAssertTrue(message.contains("2026"), "Expected year in message: \(message)")
            XCTAssertTrue(message.contains("天"), "Expected days in message: \(message)")
        } else {
            XCTFail("Expected .message result")
        }
    }

    // MARK: 节假日扩展

    func testNextHolidayReturnsResult() throws {
        let container = try makeInMemoryContainer()
        let command = try parser.parse(
            "下一个节假日是什么时候",
            referenceDate: fixedDate(year: 2026, month: 5, day: 7)
        )
        let result = try executor.execute(command, modelContext: container.mainContext, referenceDate: fixedDate(year: 2026, month: 5, day: 7))
        if case let .message(title, _) = result {
            XCTAssertEqual(title, "下一个节假日")
        } else {
            XCTFail("Expected .message result")
        }
    }

    func testYearHolidayTotalFor2026() throws {
        let container = try makeInMemoryContainer()
        let command = try parser.parse(
            "今年一共放几天假",
            referenceDate: fixedDate(year: 2026, month: 5, day: 7)
        )
        let result = try executor.execute(command, modelContext: container.mainContext, referenceDate: fixedDate(year: 2026, month: 5, day: 7))
        if case let .message(title, message) = result {
            XCTAssertEqual(title, "全年假期")
            XCTAssertTrue(message.contains("2026"), "Expected year in message: \(message)")
        } else {
            XCTFail("Expected .message result")
        }
    }

    func testWeekMakeupWorkForWeekWithMakeup() throws {
        let container = try makeInMemoryContainer()
        // 2026-05-09 是劳动节调休补班日，查询包含该日期的那周
        let command = try parser.parse(
            "这周有没有调休",
            referenceDate: fixedDate(year: 2026, month: 5, day: 7)
        )
        let result = try executor.execute(command, modelContext: container.mainContext, referenceDate: fixedDate(year: 2026, month: 5, day: 7))
        if case let .message(title, message) = result {
            XCTAssertEqual(title, "本周调休")
            XCTAssertTrue(message.contains("5月9日") || message.contains("调休"), "Expected makeup day in message: \(message)")
        } else {
            XCTFail("Expected .message result")
        }
    }

    // MARK: 纪念日增强 - 编辑日期

    func testEditAnniversaryDateRequiresConfirmationAndConfirmUpdatesModel() throws {
        let container = try makeInMemoryContainer()
        let context = container.mainContext
        context.insert(Anniversary(title: "结婚纪念日", targetDate: fixedDate(year: 2026, month: 6, day: 27)))
        try context.save()

        let command = try parser.parse(
            "把结婚纪念日改为7月1日",
            referenceDate: fixedDate(year: 2026, month: 5, day: 7)
        )
        let result = try executor.execute(command, modelContext: context, referenceDate: fixedDate(year: 2026, month: 5, day: 7))

        guard case let .needsConfirmation(_, _, action) = result,
              case let .editAnniversaryDate(_, newDate) = action else {
            XCTFail("Expected editAnniversaryDate confirmation")
            return
        }
        XCTAssertEqual(newDate, fixedDate(year: 2026, month: 7, day: 1))

        let confirmed = try executor.confirm(action, modelContext: context)
        let anniversaries = try context.fetch(FetchDescriptor<Anniversary>())
        XCTAssertEqual(anniversaries.first?.targetDate, fixedDate(year: 2026, month: 7, day: 1))
        if case let .message(title, _) = confirmed {
            XCTAssertEqual(title, "已修改")
        }
    }

    // MARK: 纪念日增强 - 编辑名称

    func testEditAnniversaryTitleRequiresConfirmationAndConfirmUpdatesModel() throws {
        let container = try makeInMemoryContainer()
        let context = container.mainContext
        context.insert(Anniversary(title: "结婚纪念日", targetDate: fixedDate(year: 2026, month: 6, day: 27)))
        try context.save()

        let command = try parser.parse(
            "把结婚纪念日改名为周年纪念",
            referenceDate: fixedDate(year: 2026, month: 5, day: 7)
        )
        let result = try executor.execute(command, modelContext: context, referenceDate: fixedDate(year: 2026, month: 5, day: 7))

        guard case let .needsConfirmation(_, _, action) = result,
              case let .editAnniversaryTitle(_, newTitle) = action else {
            XCTFail("Expected editAnniversaryTitle confirmation")
            return
        }
        XCTAssertEqual(newTitle, "周年纪念")

        let confirmed = try executor.confirm(action, modelContext: context)
        let anniversaries = try context.fetch(FetchDescriptor<Anniversary>())
        XCTAssertEqual(anniversaries.first?.title, "周年纪念")
        if case let .message(title, _) = confirmed {
            XCTAssertEqual(title, "已修改")
        }
    }

    // MARK: 纪念日增强 - 置顶

    func testPinAnniversaryRequiresConfirmationAndConfirmPins() throws {
        let container = try makeInMemoryContainer()
        let context = container.mainContext
        context.insert(Anniversary(title: "宝宝生日", targetDate: fixedDate(year: 2026, month: 6, day: 3)))
        try context.save()

        let command = try parser.parse(
            "置顶宝宝生日",
            referenceDate: fixedDate(year: 2026, month: 5, day: 7)
        )
        let result = try executor.execute(command, modelContext: context, referenceDate: fixedDate(year: 2026, month: 5, day: 7))

        guard case let .needsConfirmation(_, _, action) = result,
              case .pinAnniversary = action else {
            XCTFail("Expected pinAnniversary confirmation")
            return
        }

        _ = try executor.confirm(action, modelContext: context)
        let anniversaries = try context.fetch(FetchDescriptor<Anniversary>())
        XCTAssertTrue(anniversaries.first?.isPinned == true)
    }

    func testUnpinAnniversaryConfirmUnpins() throws {
        let container = try makeInMemoryContainer()
        let context = container.mainContext
        context.insert(Anniversary(title: "宝宝生日", targetDate: fixedDate(year: 2026, month: 6, day: 3), isPinned: true))
        try context.save()

        let command = try parser.parse(
            "取消置顶宝宝生日",
            referenceDate: fixedDate(year: 2026, month: 5, day: 7)
        )
        let result = try executor.execute(command, modelContext: context, referenceDate: fixedDate(year: 2026, month: 5, day: 7))

        guard case let .needsConfirmation(_, _, action) = result,
              case .unpinAnniversary = action else {
            XCTFail("Expected unpinAnniversary confirmation")
            return
        }

        _ = try executor.confirm(action, modelContext: context)
        let anniversaries = try context.fetch(FetchDescriptor<Anniversary>())
        XCTAssertFalse(anniversaries.first?.isPinned == true)
    }

    // MARK: 纪念日增强 - 搜索

    func testSearchAnniversaryReturnsMatches() throws {
        let container = try makeInMemoryContainer()
        let context = container.mainContext
        context.insert(Anniversary(title: "宝宝生日", targetDate: fixedDate(year: 2026, month: 6, day: 3)))
        context.insert(Anniversary(title: "结婚纪念日", targetDate: fixedDate(year: 2026, month: 6, day: 27)))
        try context.save()

        let command = try parser.parse(
            "搜索包含生日的纪念日",
            referenceDate: fixedDate(year: 2026, month: 5, day: 7)
        )
        let result = try executor.execute(command, modelContext: context, referenceDate: fixedDate(year: 2026, month: 5, day: 7))

        if case let .message(title, message) = result {
            XCTAssertEqual(title, "搜索结果（1 条）")
            XCTAssertTrue(message.contains("宝宝生日"))
            XCTAssertFalse(message.contains("结婚纪念日"))
        } else {
            XCTFail("Expected .message result")
        }
    }

    func testSearchAnniversaryReturnsEmptyMessage() throws {
        let container = try makeInMemoryContainer()
        let command = try parser.parse(
            "搜索包含生日的纪念日",
            referenceDate: fixedDate(year: 2026, month: 5, day: 7)
        )
        let result = try executor.execute(command, modelContext: container.mainContext, referenceDate: fixedDate(year: 2026, month: 5, day: 7))

        if case let .message(_, message) = result {
            XCTAssertTrue(message.contains("没有找到"))
        } else {
            XCTFail("Expected .message result")
        }
    }

    // MARK: - Helpers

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
