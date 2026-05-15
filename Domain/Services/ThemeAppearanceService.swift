import Foundation

enum ThemeAppearanceError: LocalizedError, Equatable {
    case themeRequiresMembership

    var errorDescription: String? {
        switch self {
        case .themeRequiresMembership:
            return "开通会员后可切换更多日历主题。"
        }
    }
}

@MainActor
struct ThemeAppearanceService {
    func currentBook(
        state: UserCalendarState?,
        books: [CalendarBook],
        membershipSnapshot: MembershipAccessSnapshot
    ) -> CalendarBook? {
        if let slug = state?.selectedBookSlug,
           let selectedBook = books.first(where: { $0.slug == slug }),
           canUse(book: selectedBook, membershipSnapshot: membershipSnapshot) {
            return selectedBook
        }

        return books.first(where: { $0.slug == DefaultBookSeed.freeBookSlug }) ?? books.first
    }

    func canUse(book: CalendarBook, membershipSnapshot: MembershipAccessSnapshot) -> Bool {
        if book.slug == DefaultBookSeed.freeBookSlug {
            return true
        }

        return membershipSnapshot.entitlement.isActive(on: membershipSnapshot.currentDate)
    }

    func usageStatusTitle(for book: CalendarBook, membershipSnapshot: MembershipAccessSnapshot) -> String {
        if book.slug == DefaultBookSeed.freeBookSlug {
            return "当前默认主题"
        }

        return canUse(book: book, membershipSnapshot: membershipSnapshot) ? "会员可用" : "会员专属"
    }

    func selectBook(
        _ book: CalendarBook,
        state: UserCalendarState,
        membershipSnapshot: MembershipAccessSnapshot,
        now: Date
    ) throws {
        guard canUse(book: book, membershipSnapshot: membershipSnapshot) else {
            throw ThemeAppearanceError.themeRequiresMembership
        }

        state.selectedBookSlug = book.slug
        state.updatedAt = now
    }
}
