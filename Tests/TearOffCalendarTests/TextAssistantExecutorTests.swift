import SwiftData
import XCTest

@testable import TearOffCalendar

@MainActor
final class TextAssistantExecutorTests: XCTestCase {
    private let parser = TextAssistantIntentParser(calendar: .appGregorian)
    private let executor = TextAssistantExecutor(calendar: .appGregorian)

    func testWeekdayQueryReturnsWeekdayText() throws {
        let container = try makeInMemoryContainer()
        let command = try parser.parse(
            "2026年6月27日是星期几",
            referenceDate: fixedDate(year: 2026, month: 5, day: 7)
        )

        let result = try executor.execute(command, modelContext: container.mainContext)

        XCTAssertEqual(
            result,
            .message(title: "查询结果", message: "2026年6月27日 是星期六")
        )
    }

    func testHolidayQueryReturnsOffDayText() throws {
        let container = try makeInMemoryContainer()
        let command = try parser.parse(
            "2026年10月1日放假吗",
            referenceDate: fixedDate(year: 2026, month: 5, day: 7)
        )

        let result = try executor.execute(command, modelContext: container.mainContext)

        XCTAssertEqual(
            result,
            .message(title: "查询结果", message: "2026年10月1日 是国庆节，放假")
        )
    }

    func testHolidayDurationQueryReturnsFullHolidaySpan() throws {
        let container = try makeInMemoryContainer()
        let command = try parser.parse(
            "端午节放几天",
            referenceDate: fixedDate(year: 2026, month: 5, day: 7)
        )

        let result = try executor.execute(command, modelContext: container.mainContext)

        XCTAssertEqual(
            result,
            .message(title: "假期安排", message: "端午节共放假 3 天，从 2026年6月19日 到 2026年6月21日")
        )
    }

    func testPastYearNationalDayDurationQueryReturnsHistoricalSpan() throws {
        let container = try makeInMemoryContainer()
        let command = try parser.parse(
            "2024年国庆节放几天",
            referenceDate: fixedDate(year: 2026, month: 5, day: 7)
        )

        let result = try executor.execute(command, modelContext: container.mainContext)

        XCTAssertEqual(
            result,
            .message(title: "假期安排", message: "国庆节共放假 7 天，从 2024年10月1日 到 2024年10月7日")
        )
    }

    func testHolidayQueryReturnsMakeUpWorkdayText() throws {
        let container = try makeInMemoryContainer()
        let command = try parser.parse(
            "2026年10月10日放假吗",
            referenceDate: fixedDate(year: 2026, month: 5, day: 7)
        )

        let result = try executor.execute(command, modelContext: container.mainContext)

        XCTAssertEqual(
            result,
            .message(title: "查询结果", message: "2026年10月10日 是国庆节调休工作日，不放假")
        )
    }

    func testHolidayQueryReturnsNoDataText() throws {
        let container = try makeInMemoryContainer()
        let command = try parser.parse(
            "2027年10月1日放假吗",
            referenceDate: fixedDate(year: 2026, month: 5, day: 7)
        )

        let result = try executor.execute(command, modelContext: container.mainContext)

        XCTAssertEqual(
            result,
            .message(title: "暂未收录", message: "暂未收录 2027 年节假日数据")
        )
    }

    func testAddAnniversaryRequiresConfirmationAndConfirmWritesModel() throws {
        let container = try makeInMemoryContainer()
        let context = container.mainContext
        let command = try parser.parse(
            "帮我在6月27日添加结婚纪念日",
            referenceDate: fixedDate(year: 2026, month: 5, day: 7)
        )

        let result = try executor.execute(command, modelContext: context)
        guard case let .needsConfirmation(_, _, action) = result else {
            XCTFail("Expected confirmation")
            return
        }

        let confirmed = try executor.confirm(action, modelContext: context)
        let anniversaries = try context.fetch(FetchDescriptor<Anniversary>())

        XCTAssertEqual(anniversaries.count, 1)
        XCTAssertEqual(anniversaries.first?.title, "结婚纪念日")
        XCTAssertEqual(anniversaries.first?.targetDate, fixedDate(year: 2026, month: 6, day: 27))
        XCTAssertEqual(
            confirmed,
            .message(title: "已添加", message: "已创建「结婚纪念日」，日期是 2026年6月27日")
        )
    }

    func testConfirmThrowsWhenProtectedActionIsUnauthorized() throws {
        let container = try makeInMemoryContainer()
        let context = container.mainContext
        let action = TextAssistantPendingAction.addAnniversary(
            title: "结婚纪念日",
            date: fixedDate(year: 2026, month: 6, day: 27)
        )

        XCTAssertThrowsError(
            try executor.confirm(action, modelContext: context, canPerformProtectedAction: false)
        ) { error in
            XCTAssertEqual(error as? TextAssistantExecutionError, .unauthorized)
        }

        let anniversaries = try context.fetch(FetchDescriptor<Anniversary>())
        XCTAssertTrue(anniversaries.isEmpty)
    }

    func testChoosingDeleteTargetReturnsConfirmationBeforeDeleting() throws {
        let match = TextAssistantAnniversaryMatch(
            id: UUID(),
            title: "结婚纪念日",
            targetDate: fixedDate(year: 2026, month: 6, day: 27)
        )

        let result = try executor.confirmationResult(for: .deleteAnniversary(match: match))

        XCTAssertEqual(
            result,
            .needsConfirmation(
                title: "确认删除",
                message: "要删除「结婚纪念日」吗？日期是 2026年6月27日。",
                action: .deleteAnniversary(match: match)
            )
        )
    }

    func testDeleteAnniversaryRequiresConfirmationAndConfirmDeletesModel() throws {
        let container = try makeInMemoryContainer()
        let context = container.mainContext
        context.insert(
            Anniversary(
                title: "结婚纪念日",
                targetDate: fixedDate(year: 2026, month: 6, day: 27)
            )
        )
        try context.save()

        let command = try parser.parse(
            "删除6月27日的结婚纪念日",
            referenceDate: fixedDate(year: 2026, month: 5, day: 7)
        )

        let result = try executor.execute(command, modelContext: context)
        guard case let .needsConfirmation(_, _, action) = result else {
            XCTFail("Expected confirmation")
            return
        }

        let confirmed = try executor.confirm(action, modelContext: context)
        let anniversaries = try context.fetch(FetchDescriptor<Anniversary>())

        XCTAssertTrue(anniversaries.isEmpty)
        XCTAssertEqual(confirmed, .message(title: "已删除", message: "已删除「结婚纪念日」"))
    }

    func testDeleteAnniversaryReturnsChoiceWhenMultipleMatches() throws {
        let container = try makeInMemoryContainer()
        let context = container.mainContext
        context.insert(Anniversary(title: "结婚纪念日", targetDate: fixedDate(year: 2026, month: 6, day: 27)))
        context.insert(Anniversary(title: "结婚纪念日", targetDate: fixedDate(year: 2027, month: 6, day: 27)))
        try context.save()

        let command = try parser.parse(
            "删除结婚纪念日",
            referenceDate: fixedDate(year: 2026, month: 5, day: 7)
        )

        let result = try executor.execute(command, modelContext: context)

        guard case let .needsConfirmation(_, _, action) = result,
              case let .chooseAnniversaryToDelete(matches) = action else {
            XCTFail("Expected multiple match choice")
            return
        }

        XCTAssertEqual(matches.count, 2)
    }

    func testDeleteAnniversarySupportsFuzzyTitleMatch() throws {
        let container = try makeInMemoryContainer()
        let context = container.mainContext
        context.insert(Anniversary(title: "宝宝生日", targetDate: fixedDate(year: 2026, month: 6, day: 3)))
        try context.save()

        let command = try parser.parse(
            "删除6月3日宝宝",
            referenceDate: fixedDate(year: 2026, month: 5, day: 7)
        )

        let result = try executor.execute(command, modelContext: context)

        guard case let .needsConfirmation(_, _, action) = result,
              case let .deleteAnniversary(match) = action else {
            XCTFail("Expected fuzzy delete confirmation")
            return
        }

        XCTAssertEqual(match.title, "宝宝生日")
    }

    func testAnniversaryDateQueryReturnsMatches() throws {
        let container = try makeInMemoryContainer()
        let context = container.mainContext
        context.insert(Anniversary(title: "宝宝生日", targetDate: fixedDate(year: 2026, month: 6, day: 3)))
        try context.save()

        let command = try parser.parse(
            "6月3日是什么日子",
            referenceDate: fixedDate(year: 2026, month: 5, day: 7)
        )

        let result = try executor.execute(command, modelContext: context)

        XCTAssertEqual(
            result,
            .message(title: "查询结果", message: "2026年6月3日 是：宝宝生日")
        )
    }

    func testRecentAnniversaryQueryReturnsUpcomingMatches() throws {
        let container = try makeInMemoryContainer()
        let context = container.mainContext
        context.insert(Anniversary(title: "宝宝生日", targetDate: fixedDate(year: 2026, month: 6, day: 3)))
        context.insert(Anniversary(title: "结婚纪念日", targetDate: fixedDate(year: 2026, month: 6, day: 27)))
        try context.save()

        let command = try parser.parse(
            "最近有什么纪念日",
            referenceDate: fixedDate(year: 2026, month: 5, day: 7)
        )

        let result = try executor.execute(command, modelContext: context)

        XCTAssertEqual(
            result,
            .message(title: "最近纪念日", message: "2026年6月3日：宝宝生日\n2026年6月27日：结婚纪念日")
        )
    }

    func testQueryAllAnniversariesReturnsAllMatches() throws {
        let container = try makeInMemoryContainer()
        let context = container.mainContext
        context.insert(Anniversary(title: "宝宝生日", targetDate: fixedDate(year: 2026, month: 6, day: 3)))
        context.insert(Anniversary(title: "结婚纪念日", targetDate: fixedDate(year: 2026, month: 6, day: 27)))
        try context.save()

        let command = try parser.parse(
            "查询全部纪念日",
            referenceDate: fixedDate(year: 2026, month: 5, day: 7)
        )

        let result = try executor.execute(command, modelContext: context)

        XCTAssertEqual(
            result,
            .message(title: "全部纪念日", message: "2026年6月3日：宝宝生日\n2026年6月27日：结婚纪念日")
        )
    }

    func testDeleteAllAnniversariesRequiresConfirmationAndConfirmDeletesAll() throws {
        let container = try makeInMemoryContainer()
        let context = container.mainContext
        context.insert(Anniversary(title: "宝宝生日", targetDate: fixedDate(year: 2026, month: 6, day: 3)))
        context.insert(Anniversary(title: "结婚纪念日", targetDate: fixedDate(year: 2026, month: 6, day: 27)))
        try context.save()

        let command = try parser.parse(
            "删除全部纪念日",
            referenceDate: fixedDate(year: 2026, month: 5, day: 7)
        )

        let result = try executor.execute(command, modelContext: context)
        guard case let .needsConfirmation(_, _, action) = result,
              case let .deleteAllAnniversaries(matches) = action else {
            XCTFail("Expected delete all confirmation")
            return
        }

        XCTAssertEqual(matches.count, 2)

        let confirmed = try executor.confirm(action, modelContext: context)
        let anniversaries = try context.fetch(FetchDescriptor<Anniversary>())

        XCTAssertTrue(anniversaries.isEmpty)
        XCTAssertEqual(confirmed, .message(title: "已删除", message: "已删除全部 2 个纪念日"))
    }

    func testDeleteAnniversaryThrowsWhenNotFound() throws {
        let container = try makeInMemoryContainer()
        let command = try parser.parse(
            "删除6月27日的结婚纪念日",
            referenceDate: fixedDate(year: 2026, month: 5, day: 7)
        )

        XCTAssertThrowsError(try executor.execute(command, modelContext: container.mainContext)) { error in
            XCTAssertEqual(error as? TextAssistantExecutionError, .notFound)
        }
    }

    func testExecutionErrorMessagesAskForCompleteInstructionWhenFieldsAreMissing() {
        XCTAssertEqual(
            TextAssistantExecutionError.missingDate.localizedDescription,
            "没有识别到日期，请重新输入完整指令"
        )
        XCTAssertEqual(
            TextAssistantExecutionError.missingTitle.localizedDescription,
            "没有识别到纪念日名称，请重新输入完整指令"
        )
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
