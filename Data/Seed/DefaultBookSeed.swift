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
            title: "初始化主题",
            subtitle: "浅紫纸感主题，作为首次进入的默认日历本。",
            kind: .free,
            isUnlocked: true,
            isPurchased: true,
            accentHex: "#7E69E7",
            themeKey: "classic-paper",
            productID: nil,
            priceLabel: nil,
            sortOrder: 0
        ),
        DefaultBookSeed(
            slug: "summer-garden",
            title: "夏日主题",
            subtitle: "清透蓝紫的轻盈版本，适合夏日和晴空氛围。",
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
            title: "漫画主题",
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
