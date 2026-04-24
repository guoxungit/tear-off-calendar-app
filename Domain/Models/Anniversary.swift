import Foundation
import SwiftData

@Model
final class Anniversary {
    var id: UUID
    var title: String
    var targetDate: Date
    var note: String?
    var isPinned: Bool
    var createdAt: Date

    init(
        id: UUID = UUID(),
        title: String,
        targetDate: Date,
        note: String? = nil,
        isPinned: Bool = false,
        createdAt: Date = .now
    ) {
        self.id = id
        self.title = title
        self.targetDate = targetDate
        self.note = note
        self.isPinned = isPinned
        self.createdAt = createdAt
    }
}

