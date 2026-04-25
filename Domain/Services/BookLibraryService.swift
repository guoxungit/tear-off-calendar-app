import Foundation

struct BookRewardStatus {
    let progress: Int
    let total: Int
    let remaining: Int
    let canRedeem: Bool
    let isRedeemed: Bool
}

enum BookLibraryError: LocalizedError {
    case bookLocked
    case rewardNotReady
    case rewardAlreadyRedeemed

    var errorDescription: String? {
        switch self {
        case .bookLocked:
            return "当前日历本还没有解锁。"
        case .rewardNotReady:
            return "累计完成 90 页后才能兑换活动本。"
        case .rewardAlreadyRedeemed:
            return "活动本已经兑换过了。"
        }
    }
}

@MainActor
struct BookLibraryService {
    let rewardThreshold: Int

    init(rewardThreshold: Int = 90) {
        self.rewardThreshold = rewardThreshold
    }

    func currentBook(state: UserCalendarState?, books: [CalendarBook]) -> CalendarBook? {
        if let slug = state?.selectedBookSlug {
            return books.first(where: { $0.slug == slug })
        }

        return books.first(where: { $0.isUnlocked }) ?? books.first
    }

    func rewardStatus(state: UserCalendarState?, rewardBook: CalendarBook?) -> BookRewardStatus {
        let completed = state?.completedPageCount ?? 0
        let progress = min(completed, rewardThreshold)
        let isRedeemed = rewardBook?.isUnlocked ?? false

        return BookRewardStatus(
            progress: progress,
            total: rewardThreshold,
            remaining: max(0, rewardThreshold - progress),
            canRedeem: progress >= rewardThreshold && isRedeemed == false,
            isRedeemed: isRedeemed
        )
    }

    func usageStatusTitle(for book: CalendarBook) -> String {
        if book.isUnlocked == false {
            switch book.kind {
            case .free:
                return "未解锁"
            case .premium:
                return "待购买"
            case .eventReward:
                return "待兑换"
            }
        }

        switch book.kind {
        case .free:
            return "免费使用中"
        case .premium:
            return "已解锁"
        case .eventReward:
            return "活动本已解锁"
        }
    }

    func selectBook(_ book: CalendarBook, state: UserCalendarState, now: Date) throws {
        guard book.isUnlocked else {
            throw BookLibraryError.bookLocked
        }

        state.selectedBookSlug = book.slug
        state.updatedAt = now
    }

    func redeemRewardBook(
        rewardBook: CalendarBook,
        state: UserCalendarState,
        now: Date
    ) throws {
        let status = rewardStatus(state: state, rewardBook: rewardBook)
        guard status.isRedeemed == false else {
            throw BookLibraryError.rewardAlreadyRedeemed
        }

        guard status.canRedeem else {
            throw BookLibraryError.rewardNotReady
        }

        rewardBook.isUnlocked = true
        rewardBook.isPurchased = false
        state.updatedAt = now
    }
}
