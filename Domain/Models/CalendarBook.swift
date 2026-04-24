import Foundation
import SwiftData

@Model
final class CalendarBook {
    var id: UUID

    @Attribute(.unique)
    var slug: String

    var title: String
    var subtitle: String
    var kindRawValue: String
    var isUnlocked: Bool
    var isPurchased: Bool
    var accentHex: String
    var sortOrder: Int

    init(
        id: UUID = UUID(),
        slug: String,
        title: String,
        subtitle: String,
        kind: CalendarBookKind,
        isUnlocked: Bool,
        isPurchased: Bool,
        accentHex: String,
        sortOrder: Int
    ) {
        self.id = id
        self.slug = slug
        self.title = title
        self.subtitle = subtitle
        self.kindRawValue = kind.rawValue
        self.isUnlocked = isUnlocked
        self.isPurchased = isPurchased
        self.accentHex = accentHex
        self.sortOrder = sortOrder
    }
}

extension CalendarBook {
    var kind: CalendarBookKind {
        CalendarBookKind(rawValue: kindRawValue) ?? .free
    }

    var kindDisplayName: String {
        kind.displayName
    }
}

