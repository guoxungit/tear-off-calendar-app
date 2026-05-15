import Foundation
import SwiftData

@MainActor
struct TextAssistantExecutor {
    var calendar: Calendar = .appGregorian
    var holidayDataProvider = HolidayDataProvider()
    var repository = AnniversaryRepository()
    var responseBuilder = TextAssistantResponseBuilder()
    var almanacQueryService = AlmanacQueryService()

    func execute(
        _ command: ParsedTextAssistantCommand,
        modelContext: ModelContext,
        referenceDate: Date = Date()
    ) throws -> TextAssistantExecutionResult {
        switch command.kind {

        // MARK: - 原有指令

        case .queryWeekday:
            guard let date = command.date else {
                throw TextAssistantExecutionError.missingDate
            }
            return responseBuilder.weekdayMessage(for: date)

        case .queryHoliday:
            guard let date = command.date else {
                throw TextAssistantExecutionError.missingDate
            }
            let year = calendar.component(.year, from: date)
            if command.normalizedText.contains("放几天"),
               let holidayName = command.matchedDateText,
               let span = holidayDataProvider.holidaySpan(
                matching: holidayName,
                inYear: year,
                calendar: calendar
               ) {
                return responseBuilder.holidaySpanMessage(span)
            }
            let dayKey = CalendarDay.dayKey(for: date, calendar: calendar)
            return responseBuilder.holidayMessage(
                for: date,
                holiday: holidayDataProvider.holiday(forDayKey: dayKey),
                hasStaticData: holidayDataProvider.hasStaticData(forYear: year)
            )

        case .addAnniversary:
            guard let title = command.title else {
                throw TextAssistantExecutionError.missingTitle
            }
            guard let date = command.date else {
                throw TextAssistantExecutionError.missingDate
            }
            return responseBuilder.addConfirmation(title: title, date: date)

        case .deleteAnniversary:
            let matches = try repository.findCandidates(
                title: command.title,
                date: command.date,
                modelContext: modelContext
            )
            if matches.isEmpty {
                throw TextAssistantExecutionError.notFound
            } else if matches.count == 1, let match = matches.first {
                return responseBuilder.deleteConfirmation(match: match)
            } else {
                return responseBuilder.chooseDeleteTarget(matches: matches)
            }

        case .deleteAllAnniversaries:
            let matches = try repository.allAnniversaries(modelContext: modelContext)
            if matches.isEmpty {
                throw TextAssistantExecutionError.notFound
            }
            return responseBuilder.deleteAllConfirmation(matches: matches)

        case .queryAnniversary:
            guard let date = command.date else {
                throw TextAssistantExecutionError.missingDate
            }
            let matches = try repository.anniversaries(on: date, modelContext: modelContext)
            return responseBuilder.anniversaryQuery(date: date, matches: matches)

        case .queryRecentAnniversary:
            let ref = command.date ?? referenceDate
            let matches = try repository.upcomingAnniversaries(from: ref, modelContext: modelContext)
            return responseBuilder.recentAnniversaries(matches)

        case .queryAllAnniversaries:
            let matches = try repository.allAnniversaries(modelContext: modelContext)
            return responseBuilder.allAnniversaries(matches)

        // MARK: - 纪念日增强

        case .editAnniversaryDate:
            guard let newDate = command.newDate else {
                throw TextAssistantExecutionError.missingNewDate
            }
            let matches = try repository.findCandidates(
                title: command.title,
                date: command.date,
                modelContext: modelContext
            )
            if matches.isEmpty {
                throw TextAssistantExecutionError.notFound
            } else if matches.count == 1, let match = matches.first {
                return responseBuilder.editDateConfirmation(match: match, newDate: newDate)
            } else {
                return responseBuilder.chooseEditTarget(matches: matches, editKind: .date(newDate: newDate))
            }

        case .editAnniversaryTitle:
            guard let newTitle = command.newTitle else {
                throw TextAssistantExecutionError.missingNewTitle
            }
            let matches = try repository.findCandidates(
                title: command.title,
                date: command.date,
                modelContext: modelContext
            )
            if matches.isEmpty {
                throw TextAssistantExecutionError.notFound
            } else if matches.count == 1, let match = matches.first {
                return responseBuilder.editTitleConfirmation(match: match, newTitle: newTitle)
            } else {
                return responseBuilder.chooseEditTarget(matches: matches, editKind: .title(newTitle: newTitle))
            }

        case .pinAnniversary:
            let matches = try repository.findCandidates(
                title: command.title,
                date: command.date,
                modelContext: modelContext
            )
            if matches.isEmpty {
                throw TextAssistantExecutionError.notFound
            } else if matches.count == 1, let match = matches.first {
                return responseBuilder.pinConfirmation(match: match)
            } else {
                return responseBuilder.chooseEditTarget(matches: matches, editKind: .pin)
            }

        case .unpinAnniversary:
            let matches = try repository.findCandidates(
                title: command.title,
                date: command.date,
                modelContext: modelContext
            )
            if matches.isEmpty {
                throw TextAssistantExecutionError.notFound
            } else if matches.count == 1, let match = matches.first {
                return responseBuilder.unpinConfirmation(match: match)
            } else {
                return responseBuilder.chooseEditTarget(matches: matches, editKind: .unpin)
            }

        case .searchAnniversary:
            guard let keyword = command.keyword else {
                throw TextAssistantExecutionError.missingKeyword
            }
            let matches = try repository.searchAnniversaries(keyword: keyword, modelContext: modelContext)
            return responseBuilder.searchResults(keyword: keyword, matches: matches)

        // MARK: - 倒计时查询

        case .countdownToDate:
            guard let date = command.date else {
                throw TextAssistantExecutionError.missingDate
            }
            return responseBuilder.countdownToDate(
                targetDate: date,
                referenceDate: referenceDate,
                label: command.matchedDateText
            )

        case .countdownFromDate:
            guard let date = command.date else {
                throw TextAssistantExecutionError.missingDate
            }
            return responseBuilder.countdownFromDate(
                fromDate: date,
                referenceDate: referenceDate,
                label: command.matchedDateText
            )

        // MARK: - 日期计算

        case .dateOffset:
            guard let baseDate = command.date else {
                throw TextAssistantExecutionError.missingDate
            }
            guard let offsetDays = command.offsetDays else {
                throw TextAssistantExecutionError.missingOffsetDays
            }
            return responseBuilder.dateOffsetResult(baseDate: baseDate, offsetDays: offsetDays)

        case .dateDiff:
            guard let fromDate = command.date else {
                throw TextAssistantExecutionError.missingDate
            }
            guard let toDate = command.secondDate else {
                throw TextAssistantExecutionError.missingSecondDate
            }
            return responseBuilder.dateDiffResult(fromDate: fromDate, toDate: toDate)

        case .yearRemaining:
            let ref = command.date ?? referenceDate
            return responseBuilder.yearRemainingResult(referenceDate: ref)

        // MARK: - 节假日扩展

        case .queryNextHoliday:
            if let holiday = holidayDataProvider.nextHoliday(on: referenceDate, calendar: calendar) {
                return responseBuilder.nextHolidayResult(holiday, referenceDate: referenceDate)
            }
            return responseBuilder.nextHolidayNotFound()

        case .queryYearHolidayTotal:
            let ref = command.date ?? referenceDate
            let year = calendar.component(.year, from: ref)
            let total = holidayDataProvider.totalOffDays(inYear: year, calendar: calendar)
            return responseBuilder.yearHolidayTotalResult(
                year: year,
                totalDays: total,
                hasData: holidayDataProvider.hasStaticData(forYear: year)
            )

        case .queryWeekMakeupWork:
            let ref = command.date ?? referenceDate
            let makeupDays = holidayDataProvider.makeupWorkDays(inWeekOf: ref, calendar: calendar)
            return responseBuilder.weekMakeupWorkResult(days: makeupDays, referenceDate: ref)

        // MARK: - 黄历查询

        case .queryAuspiciousDays:
            guard let monthStart = command.date else {
                throw TextAssistantExecutionError.missingDate
            }
            guard let eventRawValue = command.keyword,
                  let eventKind = AlmanacEventKind(rawValue: eventRawValue) else {
                throw TextAssistantExecutionError.missingKeyword
            }
            let year = calendar.component(.year, from: monthStart)
            let month = calendar.component(.month, from: monthStart)
            let days = almanacQueryService.auspiciousDays(inYear: year, month: month, for: eventKind)
            return responseBuilder.auspiciousDaysResult(
                year: year,
                month: month,
                eventKind: eventKind,
                days: days,
                hasData: almanacQueryService.hasData(forYear: year)
            )

        case .queryDayAlmanac:
            guard let date = command.date else {
                throw TextAssistantExecutionError.missingDate
            }
            let year = calendar.component(.year, from: date)
            guard almanacQueryService.hasData(forYear: year) else {
                return responseBuilder.dayAlmanacNotFound(date: date)
            }
            if let result = almanacQueryService.dayAlmanac(for: date) {
                return responseBuilder.dayAlmanacResult(result: result, hasData: true)
            }
            return responseBuilder.dayAlmanacNotFound(date: date)
        }
    }

    func confirm(
        _ action: TextAssistantPendingAction,
        modelContext: ModelContext,
        canPerformProtectedAction: Bool = true
    ) throws -> TextAssistantExecutionResult {
        guard canPerformProtectedAction else {
            throw TextAssistantExecutionError.unauthorized
        }

        switch action {
        case let .addAnniversary(title, date):
            let match = try repository.addAnniversary(
                title: title,
                targetDate: date,
                modelContext: modelContext
            )
            return responseBuilder.added(match: match)

        case let .deleteAnniversary(match):
            let deleted = try repository.deleteAnniversary(id: match.id, modelContext: modelContext)
            return responseBuilder.deleted(match: deleted)

        case let .deleteAllAnniversaries(matches):
            let deleted = try repository.deleteAnniversaries(
                ids: matches.map(\.id),
                modelContext: modelContext
            )
            return responseBuilder.deletedAll(count: deleted.count)

        case .chooseAnniversaryToDelete:
            throw TextAssistantExecutionError.notFound

        case let .editAnniversaryDate(match, newDate):
            let updated = try repository.updateAnniversaryDate(
                id: match.id,
                newDate: newDate,
                modelContext: modelContext
            )
            return responseBuilder.editedDate(match: updated)

        case let .editAnniversaryTitle(match, newTitle):
            let updated = try repository.updateAnniversaryTitle(
                id: match.id,
                newTitle: newTitle,
                modelContext: modelContext
            )
            return responseBuilder.editedTitle(oldTitle: match.title, match: updated)

        case let .pinAnniversary(match):
            let updated = try repository.pinAnniversary(
                id: match.id,
                pinned: true,
                modelContext: modelContext
            )
            return responseBuilder.pinned(match: updated)

        case let .unpinAnniversary(match):
            let updated = try repository.pinAnniversary(
                id: match.id,
                pinned: false,
                modelContext: modelContext
            )
            return responseBuilder.unpinned(match: updated)

        case let .chooseAnniversaryToEdit(_, editKind):
            // 用户需要先从 UI 选择具体条目，这里不应直接执行
            // 实际选择后会触发对应的具体 action
            switch editKind {
            case .date, .title, .pin, .unpin:
                throw TextAssistantExecutionError.notFound
            }
        }
    }

    func confirmationResult(for action: TextAssistantPendingAction) throws -> TextAssistantExecutionResult {
        switch action {
        case .addAnniversary, .deleteAllAnniversaries:
            return .needsConfirmation(title: "确认操作", message: "请确认是否继续。", action: action)
        case let .deleteAnniversary(match):
            return responseBuilder.deleteConfirmation(match: match)
        case let .editAnniversaryDate(match, newDate):
            return responseBuilder.editDateConfirmation(match: match, newDate: newDate)
        case let .editAnniversaryTitle(match, newTitle):
            return responseBuilder.editTitleConfirmation(match: match, newTitle: newTitle)
        case let .pinAnniversary(match):
            return responseBuilder.pinConfirmation(match: match)
        case let .unpinAnniversary(match):
            return responseBuilder.unpinConfirmation(match: match)
        case .chooseAnniversaryToDelete, .chooseAnniversaryToEdit:
            throw TextAssistantExecutionError.notFound
        }
    }
}
