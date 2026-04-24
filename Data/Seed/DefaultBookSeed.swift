import Foundation

struct DefaultBookSeed {
    let slug: String
    let title: String
    let subtitle: String
    let kind: CalendarBookKind
    let isUnlocked: Bool
    let isPurchased: Bool
    let accentHex: String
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

    static let defaults: [DefaultBookSeed] = [
        DefaultBookSeed(
            slug: freeBookSlug,
            title: "素纸",
            subtitle: "默认免费本，保留纸感与留白。",
            kind: .free,
            isUnlocked: true,
            isPurchased: true,
            accentHex: "#2A5DF4",
            sortOrder: 0
        ),
        DefaultBookSeed(
            slug: "ink-garden",
            title: "墨园",
            subtitle: "偏东方气质的付费主题本。",
            kind: .premium,
            isUnlocked: false,
            isPurchased: false,
            accentHex: "#547F6A",
            sortOrder: 1
        ),
        DefaultBookSeed(
            slug: "sunset-letterpress",
            title: "暮色活字",
            subtitle: "偏复古印刷感的付费主题本。",
            kind: .premium,
            isUnlocked: false,
            isPurchased: false,
            accentHex: "#C9893A",
            sortOrder: 2
        ),
        DefaultBookSeed(
            slug: "seasonal-reward",
            title: "四时限定",
            subtitle: "活动兑换本，占位用于后续兑换链路。",
            kind: .eventReward,
            isUnlocked: false,
            isPurchased: false,
            accentHex: "#2E74C9",
            sortOrder: 3
        )
    ]
}
