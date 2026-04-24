import SwiftData
import SwiftUI

struct TodayRootView: View {
    @EnvironmentObject private var dependencies: AppDependencies

    @Query private var states: [UserCalendarState]
    @Query(sort: \CalendarBook.sortOrder) private var books: [CalendarBook]
    @Query(sort: \Anniversary.targetDate) private var anniversaries: [Anniversary]
    @Query private var favorites: [FavoriteDay]

    private let calendar = Calendar.appGregorian

    private var snapshot: CalendarDashboardSnapshot {
        dependencies.stateQueryService.makeSnapshot(
            currentDate: dependencies.dateProvider.now(),
            state: states.first,
            books: books
        )
    }

    private var displayContent: TodayDisplayContent {
        TodayDisplayContent.make(for: snapshot.currentDate)
    }

    private var firstPendingDate: Date? {
        guard snapshot.pendingTearCount > 0 else {
            return nil
        }

        return calendar.date(byAdding: .day, value: -(snapshot.pendingTearCount - 1), to: snapshot.currentDate)
    }

    private var featuredAnniversary: Anniversary? {
        let today = calendar.startOfDay(for: snapshot.currentDate)

        return anniversaries.min { lhs, rhs in
            anniversaryScore(for: lhs, today: today) < anniversaryScore(for: rhs, today: today)
        }
    }

    var body: some View {
        AppScaffold {
            todayHeader
            paperCard
        }
    }

    private var todayHeader: some View {
        HStack(alignment: .top) {
            HStack(alignment: .firstTextBaseline, spacing: 6) {
                Text("今天")
                    .font(AppTheme.Typography.display(27, weight: .semibold))
                    .foregroundStyle(AppTheme.Colors.ink)

                Circle()
                    .fill(AppTheme.Colors.primary)
                    .frame(width: 4, height: 4)
            }

            Spacer()

            if snapshot.pendingTearCount > 1 {
                VStack(spacing: 3) {
                    HStack(spacing: 5) {
                        Image(systemName: "calendar.badge.clock")
                            .font(.system(size: 12, weight: .semibold))
                            .foregroundStyle(AppTheme.Colors.primary)
                        Text("\(snapshot.pendingTearCount)")
                            .font(.subheadline.weight(.semibold))
                            .foregroundStyle(AppTheme.Colors.ink)
                    }

                    Text("页待补撕")
                        .font(.caption2)
                        .foregroundStyle(AppTheme.Colors.secondaryText)
                }
                .padding(.horizontal, 12)
                .padding(.vertical, 8)
                .background(AppTheme.Colors.card, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
                .overlay(
                    RoundedRectangle(cornerRadius: 14, style: .continuous)
                        .stroke(AppTheme.Colors.outline.opacity(0.65), lineWidth: 1)
                )
            }
        }
        .padding(.top, 2)
    }

    private var paperCard: some View {
        ZStack(alignment: .topTrailing) {
            VStack(spacing: 0) {
                VStack(spacing: 11) {
                    Text("二零二六年")
                        .font(.caption.weight(.medium))
                        .foregroundStyle(AppTheme.Colors.primary)

                    Text("四月")
                        .font(AppTheme.Typography.display(19, weight: .medium))
                        .foregroundStyle(AppTheme.Colors.ink)

                    Text(displayContent.dayNumber)
                        .font(AppTheme.Typography.display(112, weight: .semibold))
                        .foregroundStyle(AppTheme.Colors.primary)
                        .minimumScaleFactor(0.8)

                    Text("星期五")
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(AppTheme.Colors.primary)

                    VStack(spacing: 5) {
                        Text(displayContent.lunarText.replacingOccurrences(of: "农历 ", with: ""))
                        Text("清明后第9天")
                    }
                    .font(.footnote)
                    .foregroundStyle(AppTheme.Colors.secondaryText)

                    HStack {
                        Rectangle()
                            .fill(AppTheme.Colors.outline.opacity(0.8))
                            .frame(height: 1)
                        HStack(spacing: 5) {
                            Image(systemName: "drop.fill")
                                .font(.system(size: 10))
                            Text("谷雨")
                                .font(.footnote.weight(.semibold))
                        }
                        .foregroundStyle(AppTheme.Colors.primary)
                        Rectangle()
                            .fill(AppTheme.Colors.outline.opacity(0.8))
                            .frame(height: 1)
                    }
                    .padding(.vertical, 3)

                    almanacPanel
                    quotePanel
                    eventPanel
                }
                .padding(.horizontal, 26)
                .padding(.top, 38)
                .padding(.bottom, 22)
            }
            .frame(maxWidth: .infinity)
            .background(
                RoundedRectangle(cornerRadius: 10, style: .continuous)
                    .fill(AppTheme.Colors.paper)
                    .overlay(PaperGrain(opacity: 0.32))
            )
            .overlay(
                RoundedRectangle(cornerRadius: 10, style: .continuous)
                    .stroke(AppTheme.Colors.outline.opacity(0.65), lineWidth: 1)
            )
            .shadow(color: AppTheme.Colors.shadow.opacity(0.36), radius: 24, x: 0, y: 18)
            .padding(.horizontal, 14)
            .padding(.top, 18)

            foldedCorner
                .padding(.trailing, 34)
                .padding(.top, 14)
        }
    }

    private var almanacPanel: some View {
        HStack(spacing: 0) {
            almanacColumn(icon: "checkmark.circle.fill", title: "宜", text: "出行 祭祀\n沐浴 理发")

            Rectangle()
                .fill(AppTheme.Colors.outline.opacity(0.75))
                .frame(width: 1)

            almanacColumn(icon: "xmark.circle.fill", title: "忌", text: "开市 入宅\n动土 安葬")
        }
        .frame(height: 58)
        .background(AppTheme.Colors.card.opacity(0.66), in: RoundedRectangle(cornerRadius: 8, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 8, style: .continuous)
                .stroke(AppTheme.Colors.outline.opacity(0.55), lineWidth: 1)
        )
    }

    private func almanacColumn(icon: String, title: String, text: String) -> some View {
        HStack(spacing: 9) {
            Image(systemName: icon)
                .font(.system(size: 19, weight: .semibold))
                .foregroundStyle(title == "宜" ? AppTheme.Colors.primary : AppTheme.Colors.ink)

            VStack(alignment: .leading, spacing: 3) {
                Text(title)
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(AppTheme.Colors.ink)

                Text(text)
                    .font(.caption2)
                    .lineSpacing(2)
                    .foregroundStyle(AppTheme.Colors.secondaryText)
            }
        }
        .frame(maxWidth: .infinity)
    }

    private var quotePanel: some View {
        HStack(alignment: .top, spacing: 10) {
            Text("“")
                .font(AppTheme.Typography.display(28, weight: .bold))
                .foregroundStyle(AppTheme.Colors.tertiaryText.opacity(0.45))

            VStack(alignment: .leading, spacing: 4) {
                Text("生活明朗，万物可爱，人间值得。")
                    .font(.footnote)
                    .foregroundStyle(AppTheme.Colors.secondaryText)

                Text("—— 汪曾祺")
                    .font(.caption2)
                    .foregroundStyle(AppTheme.Colors.secondaryText)
                    .frame(maxWidth: .infinity, alignment: .trailing)
            }
        }
        .padding(.top, 4)
    }

    private var eventPanel: some View {
        VStack(spacing: 10) {
            Rectangle()
                .fill(AppTheme.Colors.outline.opacity(0.65))
                .frame(height: 1)

            HStack(alignment: .bottom) {
                VStack(alignment: .leading, spacing: 5) {
                    Text("下个纪念日")
                        .font(.caption2.weight(.semibold))
                        .foregroundStyle(AppTheme.Colors.secondaryText)

                    Text(featuredAnniversary?.title ?? "母亲节")
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(AppTheme.Colors.primary)

                    Text("2026年5月10日 星期日")
                        .font(.caption2)
                        .foregroundStyle(AppTheme.Colors.secondaryText)
                }

                Spacer()

                Text(featuredAnniversary.map { anniversaryCountText(for: $0).headline } ?? "还有 13 天")
                    .font(.caption2.weight(.semibold))
                    .foregroundStyle(AppTheme.Colors.ink)
            }
        }
    }

    private var anniversaryBlock: some View {
        Group {
            if let featuredAnniversary {
                let countdown = anniversaryCountText(for: featuredAnniversary)

                VStack(alignment: .leading, spacing: 10) {
                    Text("主倒数日")
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(AppTheme.Colors.tertiaryText)
                        .textCase(.uppercase)

                    HStack(alignment: .bottom, spacing: 10) {
                        VStack(alignment: .leading, spacing: 6) {
                            Text(featuredAnniversary.title)
                                .font(AppTheme.Typography.ui(22, weight: .bold))
                                .foregroundStyle(AppTheme.Colors.ink)

                            Text(countdown.supporting)
                                .font(.subheadline)
                                .foregroundStyle(AppTheme.Colors.secondaryText)
                        }

                        Spacer()

                        Text(countdown.headline)
                            .font(AppTheme.Typography.ui(18, weight: .bold))
                            .foregroundStyle(AppTheme.Colors.primaryDeep)
                            .padding(.horizontal, 14)
                            .padding(.vertical, 10)
                            .background(AppTheme.Colors.primary.opacity(0.12), in: Capsule())
                    }
                }
            } else {
                VStack(alignment: .leading, spacing: 10) {
                    Text("主倒数日")
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(AppTheme.Colors.tertiaryText)
                        .textCase(.uppercase)

                    Text("添加第一个纪念日，让今天除了日期之外，还有一个与你有关的期待。")
                        .font(.subheadline)
                        .foregroundStyle(AppTheme.Colors.secondaryText)

                    AppBadge("去添加纪念日", tone: .info, icon: "plus.circle")
                }
            }
        }
    }

    private var nextStepsCard: some View {
        AppSurfaceCard(background: AppTheme.Colors.card) {
            VStack(alignment: .leading, spacing: 16) {
                AppSectionHeader(
                    "今日之后",
                    subtitle: snapshot.isTodayCompleted
                        ? "今天这一页已经翻过，接下来可以把它收藏起来，或者回看最近的归档。"
                        : "完成今天这一页后，这里会接住收藏、归档和活动本进度。"
                ) {
                    AppBadge(snapshot.isTodayCompleted ? "已解锁" : "待解锁", tone: snapshot.isTodayCompleted ? .success : .muted)
                }

                VStack(spacing: 10) {
                    followUpRow(
                        icon: snapshot.isTodayCompleted ? "heart.fill" : "heart",
                        title: "收藏今天",
                        subtitle: snapshot.isTodayCompleted ? "把今天放进收藏夹，留住当下的手感。" : "完成撕页后，可把今天加入收藏。",
                        tone: .warning
                    )
                    followUpRow(
                        icon: "tray.full",
                        title: "查看归档",
                        subtitle: "最近翻过的纸页都会在归档里排好，方便回看。",
                        tone: .info
                    )
                    followUpRow(
                        icon: "gift",
                        title: "活动本进度",
                        subtitle: "累计完成 \(snapshot.activityBookProgress) 页，满 90 页可兑换「四时限定」。",
                        tone: .success
                    )
                }
            }
        }
    }

    private var pendingFooter: some View {
        HStack(alignment: .center, spacing: 14) {
            VStack(alignment: .leading, spacing: 6) {
                Text("从右上角亲手撕开")
                    .font(AppTheme.Typography.ui(17, weight: .semibold))
                    .foregroundStyle(AppTheme.Colors.ink)

                Text("拖拽卷起的纸角，超过阈值后触发撕裂动画、轻震动和纸张音效。")
                    .font(.subheadline)
                    .foregroundStyle(AppTheme.Colors.secondaryText)
            }

            Spacer(minLength: 8)

            HStack(spacing: 8) {
                Image(systemName: "hand.draw.fill")
                    .font(.system(size: 14, weight: .semibold))
                Text("开始")
                    .font(.caption.weight(.bold))
            }
            .foregroundStyle(AppTheme.Colors.card)
            .padding(.horizontal, 14)
            .padding(.vertical, 12)
            .background(AppTheme.Colors.ink, in: Capsule())
        }
        .padding(.horizontal, 24)
        .padding(.vertical, 18)
        .background(AppTheme.Colors.card)
    }

    private var completedFooter: some View {
        HStack(alignment: .center, spacing: 14) {
            VStack(alignment: .leading, spacing: 6) {
                Text("今天已亲手翻过")
                    .font(AppTheme.Typography.ui(17, weight: .semibold))
                    .foregroundStyle(AppTheme.Colors.ink)

                Text("接下来可以收藏今天、查看归档，或者继续看看活动本兑换进度。")
                    .font(.subheadline)
                    .foregroundStyle(AppTheme.Colors.secondaryText)
            }

            Spacer(minLength: 8)

            HStack(spacing: 8) {
                Image(systemName: "heart.fill")
                    .font(.system(size: 13, weight: .semibold))
                Text("收藏")
                    .font(.caption.weight(.bold))
            }
            .foregroundStyle(AppTheme.Colors.card)
            .padding(.horizontal, 14)
            .padding(.vertical, 12)
            .background(AppTheme.Colors.ink, in: Capsule())
        }
        .padding(.horizontal, 24)
        .padding(.vertical, 18)
        .background(AppTheme.Colors.card)
    }

    private var foldedCorner: some View {
        ZStack(alignment: .topTrailing) {
            Path { path in
                path.move(to: CGPoint(x: 0, y: 0))
                path.addLine(to: CGPoint(x: 78, y: 0))
                path.addLine(to: CGPoint(x: 78, y: 78))
                path.closeSubpath()
            }
            .fill(
                LinearGradient(
                    colors: [
                        AppTheme.Colors.card,
                        AppTheme.Colors.paperShadow.opacity(0.90)
                    ],
                    startPoint: .topLeading,
                    endPoint: .bottomTrailing
                )
            )
            .frame(width: 78, height: 78)
            .shadow(color: AppTheme.Colors.shadow.opacity(0.55), radius: 12, x: -6, y: 8)

            Path { path in
                path.move(to: CGPoint(x: 0, y: 0))
                path.addLine(to: CGPoint(x: 58, y: 0))
                path.addLine(to: CGPoint(x: 58, y: 58))
                path.closeSubpath()
            }
            .fill(AppTheme.Colors.card.opacity(0.54))
            .frame(width: 58, height: 58)
        }
    }

    private func detailRow(icon: String, text: String) -> some View {
        HStack(alignment: .top, spacing: 10) {
            Image(systemName: icon)
                .font(.system(size: 14, weight: .semibold))
                .foregroundStyle(AppTheme.Colors.primary)
                .frame(width: 18, height: 18)

            Text(text)
                .font(.subheadline)
                .foregroundStyle(AppTheme.Colors.secondaryText)
                .fixedSize(horizontal: false, vertical: true)
        }
    }

    private func metricTile(title: String, value: String, footnote: String, tone: AppBadge.Tone) -> some View {
        AppSurfaceCard(background: AppTheme.Colors.card, padding: 16) {
            VStack(alignment: .leading, spacing: 10) {
                AppBadge(title, tone: tone)

                Text(value)
                    .font(AppTheme.Typography.ui(28, weight: .bold))
                    .foregroundStyle(AppTheme.Colors.ink)

                Text(footnote)
                    .font(.footnote)
                    .foregroundStyle(AppTheme.Colors.secondaryText)
                    .lineLimit(2)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        }
    }

    private func followUpRow(icon: String, title: String, subtitle: String, tone: AppBadge.Tone) -> some View {
        HStack(alignment: .top, spacing: 12) {
            Image(systemName: icon)
                .font(.system(size: 15, weight: .semibold))
                .foregroundStyle(AppTheme.Colors.primary)
                .frame(width: 34, height: 34)
                .background(AppTheme.Colors.primary.opacity(0.12), in: Circle())

            VStack(alignment: .leading, spacing: 4) {
                Text(title)
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(AppTheme.Colors.ink)

                Text(subtitle)
                    .font(.footnote)
                    .foregroundStyle(AppTheme.Colors.secondaryText)
            }

            Spacer(minLength: 8)

            AppBadge(title, tone: tone)
        }
        .padding(14)
        .background(AppTheme.Colors.paper, in: RoundedRectangle(cornerRadius: AppTheme.Metrics.compactRadius, style: .continuous))
        .overlay(alignment: .trailing) {
            Capsule(style: .continuous)
                .fill(AppTheme.Colors.primary.opacity(0.12))
                .frame(width: 4)
                .padding(.vertical, 14)
                .padding(.trailing, 10)
        }
    }

    private func anniversaryScore(for anniversary: Anniversary, today: Date) -> Int {
        let distance = abs(calendar.dateComponents([.day], from: today, to: calendar.startOfDay(for: anniversary.targetDate)).day ?? 0)
        return distance - (anniversary.isPinned ? 3_000 : 0)
    }

    private func anniversaryCountText(for anniversary: Anniversary) -> AnniversaryText {
        let targetDate = calendar.startOfDay(for: anniversary.targetDate)
        let delta = calendar.dateComponents([.day], from: calendar.startOfDay(for: snapshot.currentDate), to: targetDate).day ?? 0

        if delta >= 0 {
            return AnniversaryText(
                headline: "还有 \(delta) 天",
                supporting: "目标日是 \(AppDateFormatting.yearMonthDay.string(from: targetDate))"
            )
        }

        return AnniversaryText(
            headline: "已过 \(abs(delta)) 天",
            supporting: "最近一次是 \(AppDateFormatting.yearMonthDay.string(from: targetDate))"
        )
    }
}

private struct AnniversaryText {
    let headline: String
    let supporting: String
}

private struct TodayDisplayContent {
    let dayNumber: String
    let weekday: String
    let monthYear: String
    let lunarText: String
    let festivalText: String
    let goodThing: String
    let avoidThing: String
    let quote: String

    private static let lunarMonthNames = [
        "正月", "二月", "三月", "四月", "五月", "六月",
        "七月", "八月", "九月", "十月", "冬月", "腊月"
    ]

    private static let lunarDayNames = [
        "初一", "初二", "初三", "初四", "初五", "初六", "初七", "初八", "初九", "初十",
        "十一", "十二", "十三", "十四", "十五", "十六", "十七", "十八", "十九", "二十",
        "廿一", "廿二", "廿三", "廿四", "廿五", "廿六", "廿七", "廿八", "廿九", "三十"
    ]

    private static let quotes = [
        "把今天慢慢翻过去，明天才会长出新的一页。",
        "日历不是催促，而是提醒你认真经过。",
        "把普通的一天过出手感，生活就会有纸的温度。",
        "愿你撕开的不只是日期，还有一点点迟疑。",
        "再平常的日子，被认真对待以后都会发光。",
        "把今天收好，明天会更轻一点。",
        "生活不是赶路，是一页一页地翻到自己喜欢的样子。"
    ]

    private static let seasonalCopy = [
        1: "岁首宜立心愿，也宜把步子放稳。",
        2: "春意开始松动，适合给生活一点期待。",
        3: "春深一寸，纸页也该翻得更轻一点。",
        4: "暮春留白，适合把心事写得更轻。",
        5: "风已暖，今天适合认真喜欢眼前的事。",
        6: "梅雨将至，把日子过得干净一点。",
        7: "盛夏需要仪式感，也需要一点静气。",
        8: "暑气渐退，适合把心慢慢收回来。",
        9: "入秋以后，日子会变得更有层次。",
        10: "秋光最适合归档，也最适合重新开始。",
        11: "天色更早合上，也更适合写下纪念。",
        12: "年末的每一页，都值得亲手保存。"
    ]

    private static let almanacPairs = [
        ("留白", "把今天拖成明天"),
        ("整理桌面", "无意识滑动"),
        ("记下心情", "略过身边的小事"),
        ("认真吃饭", "把时间过得太快"),
        ("打开窗户", "心不在焉"),
        ("给人回应", "把喜欢搁置"),
        ("轻轻补撕", "匆忙结尾")
    ]

    static func make(for date: Date) -> TodayDisplayContent {
        let gregorian = Calendar.appGregorian
        let chinese = Calendar(identifier: .chinese)
        let components = gregorian.dateComponents([.year, .month, .day], from: date)
        let weekdayText = AppDateFormatting.weekday.string(from: date)
        let monthText = AppDateFormatting.monthYear.string(from: date)
        let dayNumber = String(components.day ?? 0)
        let lunar = lunarText(for: date, calendar: chinese)
        let festivalText = festival(for: date, gregorian: gregorian, chinese: chinese)
        let weekdayIndex = max(0, min(almanacPairs.count - 1, (gregorian.component(.weekday, from: date) + 5) % 7))
        let quoteIndex = max(0, (gregorian.ordinality(of: .day, in: .year, for: date) ?? 1) % quotes.count)

        return TodayDisplayContent(
            dayNumber: dayNumber,
            weekday: weekdayText,
            monthYear: monthText,
            lunarText: lunar,
            festivalText: festivalText,
            goodThing: almanacPairs[weekdayIndex].0,
            avoidThing: almanacPairs[weekdayIndex].1,
            quote: quotes[quoteIndex]
        )
    }

    private static func lunarText(for date: Date, calendar: Calendar) -> String {
        let components = calendar.dateComponents([.month, .day, .isLeapMonth], from: date)
        let monthIndex = max(1, min(12, components.month ?? 1)) - 1
        let dayIndex = max(1, min(30, components.day ?? 1)) - 1
        let monthName = lunarMonthNames[monthIndex]
        let leapPrefix = (components.isLeapMonth ?? false) ? "闰" : ""

        return "农历 \(leapPrefix)\(monthName)\(lunarDayNames[dayIndex])"
    }

    private static func festival(
        for date: Date,
        gregorian: Calendar,
        chinese: Calendar
    ) -> String {
        let solar = gregorian.dateComponents([.month, .day], from: date)
        let lunar = chinese.dateComponents([.month, .day], from: date)

        let solarKey = String(format: "%02d-%02d", solar.month ?? 0, solar.day ?? 0)
        let lunarKey = String(format: "%02d-%02d", lunar.month ?? 0, lunar.day ?? 0)

        let solarFestivals = [
            "01-01": "元旦",
            "02-14": "情人节",
            "05-01": "劳动节",
            "10-01": "国庆节"
        ]
        let lunarFestivals = [
            "01-01": "春节",
            "01-15": "元宵",
            "05-05": "端午",
            "07-07": "七夕",
            "08-15": "中秋",
            "09-09": "重阳",
            "12-08": "腊八"
        ]

        if let festival = solarFestivals[solarKey] ?? lunarFestivals[lunarKey] {
            return "节日 · \(festival)"
        }

        let month = solar.month ?? 1
        return "节气位 · \(seasonalCopy[month] ?? "今天适合把生活过得有一点仪式感。")"
    }
}
