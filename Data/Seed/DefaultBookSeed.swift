import Foundation

struct DefaultBookSeed {
    let slug: String
    let title: String
    let subtitle: String
    let kind: CalendarBookKind
    let isUnlocked: Bool
    let isPurchased: Bool
    let accentHex: String
    let themeKey: String
    let productID: String?
    let priceLabel: String?
    let sortOrder: Int

    func makeModel() -> CalendarBook {
        CalendarBook(
            slug: slug,
            title: title,
            subtitle: subtitle,
            kind: kind,
            isUnlocked: isUnlocked,
            isPurchased: isPurchased,
            accentHex: accentHex,
            sortOrder: sortOrder
        )
    }
}

extension DefaultBookSeed {
    static let freeBookSlug = "classic-paper"
    static let rewardBookSlug = "seasonal-reward"

    static let defaults: [DefaultBookSeed] = [
        DefaultBookSeed(
            slug: freeBookSlug,
            title: "素纸",
            subtitle: "默认免费本，保留纸感与留白。",
            kind: .free,
            isUnlocked: true,
            isPurchased: true,
            accentHex: "#2A5DF4",
            themeKey: "classic-paper",
            productID: nil,
            priceLabel: nil,
            sortOrder: 0
        ),
        DefaultBookSeed(
            slug: "summer-garden",
            title: "夏日浮光",
            subtitle: "浅紫纸感主题，来自高保真稿的第一套视觉。",
            kind: .premium,
            isUnlocked: false,
            isPurchased: false,
            accentHex: "#7E69E7",
            themeKey: "summer-garden",
            productID: "com.guozhaoqi.tearoffcalendar.book.summer",
            priceLabel: "¥12",
            sortOrder: 1
        ),
        DefaultBookSeed(
            slug: "comic-notebook",
            title: "漫画手札",
            subtitle: "黑白线稿主题，保留手绘和漫画页质感。",
            kind: .premium,
            isUnlocked: false,
            isPurchased: false,
            accentHex: "#1A1A1A",
            themeKey: "comic-notebook",
            productID: "com.guozhaoqi.tearoffcalendar.book.comic",
            priceLabel: "¥18",
            sortOrder: 2
        ),
        DefaultBookSeed(
            slug: rewardBookSlug,
            title: "四时限定",
            subtitle: "活动兑换本，占位用于后续兑换链路。",
            kind: .eventReward,
            isUnlocked: false,
            isPurchased: false,
            accentHex: "#2E74C9",
            themeKey: "seasonal-reward",
            productID: nil,
            priceLabel: nil,
            sortOrder: 3
        )
    ]

    static func seed(for slug: String?) -> DefaultBookSeed? {
        guard let slug else {
            return nil
        }

        return defaults.first(where: { $0.slug == slug })
    }
}
