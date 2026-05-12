import Foundation
import SwiftData

@MainActor
struct AnniversaryRepository {
    var calendar: Calendar = .appGregorian

    func addAnniversary(
        title: String,
        targetDate: Date,
        modelContext: ModelContext
    ) throws -> TextAssistantAnniversaryMatch {
        let anniversary = Anniversary(
            title: title,
            targetDate: calendar.startOfDay(for: targetDate)
        )
        modelContext.insert(anniversary)

        do {
            try modelContext.save()
            return TextAssistantAnniversaryMatch(
                id: anniversary.id,
                title: anniversary.title,
                targetDate: anniversary.targetDate
            )
        } catch {
            modelContext.rollback()
            throw TextAssistantExecutionError.saveFailed(error.localizedDescription)
        }
    }

    func findCandidates(
        title: String?,
        date: Date?,
        modelContext: ModelContext
    ) throws -> [TextAssistantAnniversaryMatch] {
        let anniversaries = try sortedAnniversaries(modelContext: modelContext)

        let matches = filterAnniversaries(anniversaries, title: title, date: date, allowsMonthDayFallback: false)
        if matches.isEmpty, date != nil {
            return filterAnniversaries(anniversaries, title: title, date: date, allowsMonthDayFallback: true)
        }
        return matches
    }

    func anniversaries(
        on date: Date,
        modelContext: ModelContext
    ) throws -> [TextAssistantAnniversaryMatch] {
        let anniversaries = try sortedAnniversaries(modelContext: modelContext)
        let exactMatches = filterAnniversaries(anniversaries, title: nil, date: date, allowsMonthDayFallback: false)
        if exactMatches.isEmpty == false {
            return exactMatches
        }
        return filterAnniversaries(anniversaries, title: nil, date: date, allowsMonthDayFallback: true)
    }

    func upcomingAnniversaries(
        from referenceDate: Date,
        limit: Int = 3,
        modelContext: ModelContext
    ) throws -> [TextAssistantAnniversaryMatch] {
        let today = calendar.startOfDay(for: referenceDate)
        return try sortedAnniversaries(modelContext: modelContext)
            .filter { calendar.startOfDay(for: $0.targetDate) >= today }
            .prefix(limit)
            .map(makeMatch)
    }

    func allAnniversaries(modelContext: ModelContext) throws -> [TextAssistantAnniversaryMatch] {
        try sortedAnniversaries(modelContext: modelContext).map(makeMatch)
    }

    func deleteAnniversaries(
        ids: [UUID],
        modelContext: ModelContext
    ) throws -> [TextAssistantAnniversaryMatch] {
        let descriptor = FetchDescriptor<Anniversary>()
        let anniversaries = try modelContext.fetch(descriptor)
            .filter { ids.contains($0.id) }
        let matches = anniversaries.map(makeMatch)

        for anniversary in anniversaries {
            modelContext.delete(anniversary)
        }

        do {
            try modelContext.save()
            return matches
        } catch {
            modelContext.rollback()
            throw TextAssistantExecutionError.saveFailed(error.localizedDescription)
        }
    }

    private func sortedAnniversaries(modelContext: ModelContext) throws -> [Anniversary] {
        let anniversaries = try modelContext.fetch(
            FetchDescriptor<Anniversary>(
                sortBy: [
                    SortDescriptor(\.targetDate),
                    SortDescriptor(\.createdAt)
                ]
            )
        )

        return anniversaries.sorted { lhs, rhs in
            if lhs.isPinned != rhs.isPinned {
                return lhs.isPinned && rhs.isPinned == false
            }

            if lhs.targetDate != rhs.targetDate {
                return lhs.targetDate < rhs.targetDate
            }

            return lhs.createdAt < rhs.createdAt
        }
    }

    private func filterAnniversaries(
        _ anniversaries: [Anniversary],
        title: String?,
        date: Date?,
        allowsMonthDayFallback: Bool
    ) -> [TextAssistantAnniversaryMatch] {
        let normalizedTitle = title.map(normalizedTitle)
        let targetDay = date.map { calendar.startOfDay(for: $0) }

        return anniversaries
            .filter { anniversary in
                let titleMatches: Bool
                if let normalizedTitle {
                    let candidateTitle = self.normalizedTitle(anniversary.title)
                    titleMatches = titleLooselyMatches(candidateTitle: candidateTitle, queryTitle: normalizedTitle)
                } else {
                    titleMatches = true
                }

                let dateMatches: Bool
                if let targetDay {
                    dateMatches = calendar.isDate(anniversary.targetDate, inSameDayAs: targetDay)
                        || (
                            allowsMonthDayFallback
                            && calendar.component(.month, from: anniversary.targetDate) == calendar.component(.month, from: targetDay)
                            && calendar.component(.day, from: anniversary.targetDate) == calendar.component(.day, from: targetDay)
                        )
                } else {
                    dateMatches = true
                }

                return titleMatches && dateMatches
            }
            .map(makeMatch)
    }

    func deleteAnniversary(
        id: UUID,
        modelContext: ModelContext
    ) throws -> TextAssistantAnniversaryMatch {
        let descriptor = FetchDescriptor<Anniversary>()
        guard let anniversary = try modelContext.fetch(descriptor).first(where: { $0.id == id }) else {
            throw TextAssistantExecutionError.notFound
        }

        let match = TextAssistantAnniversaryMatch(
            id: anniversary.id,
            title: anniversary.title,
            targetDate: anniversary.targetDate
        )
        modelContext.delete(anniversary)

        do {
            try modelContext.save()
            return match
        } catch {
            modelContext.rollback()
            throw TextAssistantExecutionError.saveFailed(error.localizedDescription)
        }
    }

    // MARK: - 编辑

    func updateAnniversaryDate(
        id: UUID,
        newDate: Date,
        modelContext: ModelContext
    ) throws -> TextAssistantAnniversaryMatch {
        let descriptor = FetchDescriptor<Anniversary>()
        guard let anniversary = try modelContext.fetch(descriptor).first(where: { $0.id == id }) else {
            throw TextAssistantExecutionError.notFound
        }
        anniversary.targetDate = calendar.startOfDay(for: newDate)
        do {
            try modelContext.save()
            return makeMatch(anniversary)
        } catch {
            modelContext.rollback()
            throw TextAssistantExecutionError.saveFailed(error.localizedDescription)
        }
    }

    func updateAnniversaryTitle(
        id: UUID,
        newTitle: String,
        modelContext: ModelContext
    ) throws -> TextAssistantAnniversaryMatch {
        let descriptor = FetchDescriptor<Anniversary>()
        guard let anniversary = try modelContext.fetch(descriptor).first(where: { $0.id == id }) else {
            throw TextAssistantExecutionError.notFound
        }
        anniversary.title = newTitle
        do {
            try modelContext.save()
            return makeMatch(anniversary)
        } catch {
            modelContext.rollback()
            throw TextAssistantExecutionError.saveFailed(error.localizedDescription)
        }
    }

    // MARK: - 置顶

    func pinAnniversary(
        id: UUID,
        pinned: Bool,
        modelContext: ModelContext
    ) throws -> TextAssistantAnniversaryMatch {
        let descriptor = FetchDescriptor<Anniversary>()
        guard let anniversary = try modelContext.fetch(descriptor).first(where: { $0.id == id }) else {
            throw TextAssistantExecutionError.notFound
        }
        anniversary.isPinned = pinned
        do {
            try modelContext.save()
            return makeMatch(anniversary)
        } catch {
            modelContext.rollback()
            throw TextAssistantExecutionError.saveFailed(error.localizedDescription)
        }
    }

    // MARK: - 搜索

    func searchAnniversaries(
        keyword: String,
        modelContext: ModelContext
    ) throws -> [TextAssistantAnniversaryMatch] {
        let normalized = normalizedTitle(keyword)
        return try sortedAnniversaries(modelContext: modelContext)
            .filter { anniversary in
                let candidateTitle = normalizedTitle(anniversary.title)
                return candidateTitle.contains(normalized) || normalized.contains(candidateTitle)
            }
            .map(makeMatch)
    }

    private func normalizedTitle(_ title: String) -> String {
        title
            .trimmingCharacters(in: .whitespacesAndNewlines)
            .replacingOccurrences(of: " ", with: "")
            .replacingOccurrences(of: "的", with: "")
    }

    private func titleLooselyMatches(candidateTitle: String, queryTitle: String) -> Bool {
        let candidateVariants = titleVariants(candidateTitle)
        let queryVariants = titleVariants(queryTitle)

        for candidate in candidateVariants {
            for query in queryVariants where query.isEmpty == false {
                if candidate == query || candidate.contains(query) || query.contains(candidate) {
                    return true
                }
            }
        }
        return false
    }

    private func titleVariants(_ title: String) -> Set<String> {
        let suffixes = ["纪念日", "生日", "日", "节", "提醒", "日程"]
        var variants: Set<String> = [title]
        for suffix in suffixes where title.hasSuffix(suffix) {
            let variant = String(title.dropLast(suffix.count))
            if variant.isEmpty == false {
                variants.insert(variant)
            }
        }
        return variants
    }

    private func makeMatch(_ anniversary: Anniversary) -> TextAssistantAnniversaryMatch {
        TextAssistantAnniversaryMatch(
            id: anniversary.id,
            title: anniversary.title,
            targetDate: anniversary.targetDate
        )
    }
}
