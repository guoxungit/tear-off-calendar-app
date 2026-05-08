import Foundation
import SwiftData

@MainActor
struct TextAssistantExecutor {
    var calendar: Calendar = .appGregorian
    var holidayDataProvider = HolidayDataProvider()
    var repository = AnniversaryRepository()
    var responseBuilder = TextAssistantResponseBuilder()

    func execute(
        _ command: ParsedTextAssistantCommand,
        modelContext: ModelContext
    ) throws -> TextAssistantExecutionResult {
        switch command.kind {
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
            let referenceDate = command.date ?? Date()
            let matches = try repository.upcomingAnniversaries(
                from: referenceDate,
                modelContext: modelContext
            )
            return responseBuilder.recentAnniversaries(matches)

        case .queryAllAnniversaries:
            let matches = try repository.allAnniversaries(modelContext: modelContext)
            return responseBuilder.allAnniversaries(matches)
        }
    }

    func confirm(
        _ action: TextAssistantPendingAction,
        modelContext: ModelContext
    ) throws -> TextAssistantExecutionResult {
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
        }
    }
}
