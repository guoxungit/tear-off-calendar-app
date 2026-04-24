import AudioToolbox
import SwiftData
import SwiftUI
import UIKit

struct TodayRootView: View {
    @Environment(\.modelContext) private var modelContext
    @EnvironmentObject private var dependencies: AppDependencies

    @Query private var states: [UserCalendarState]
    @Query(sort: \CalendarBook.sortOrder) private var books: [CalendarBook]
    @Query(sort: \TearPageRecord.date, order: .forward) private var tearRecords: [TearPageRecord]
    @Query(sort: \Anniversary.targetDate) private var anniversaries: [Anniversary]
    @Query private var favorites: [FavoriteDay]

    @State private var dragTranslation: CGSize = .zero
    @State private var isTearAnimating = false
    @State private var completionMessage: String?
    @State private var actionErrorMessage: String?

    private let calendar = Calendar.appGregorian

    private var snapshot: CalendarDashboardSnapshot {
        dependencies.stateQueryService.makeSnapshot(
            currentDate: dependencies.dateProvider.now(),
            state: states.first,
            books: books
        )
    }

    private var tearFlowSnapshot: TearFlowSnapshot {
        dependencies.tearFlowService.makeSnapshot(
            currentDate: snapshot.currentDate,
            state: states.first
        )
    }

    private var paperDate: Date {
        tearFlowSnapshot.currentPageDate ?? snapshot.currentDate
    }

    private var dayContent: DayContent {
        dependencies.dayContentService.makeContent(for: paperDate)
    }

    private var featuredAnniversary: FeaturedAnniversary? {
        dependencies.featuredAnniversaryService.selectFeaturedAnniversary(
            from: anniversaries,
            on: paperDate
        )
    }

    private var existingTearRecordKeys: Set<String> {
        Set(tearRecords.map(\.dayKey))
    }

    private var tearProgress: Double {
        min(1, (abs(dragTranslation.width) + abs(dragTranslation.height)) / 150)
    }

    var body: some View {
        AppScaffold {
            todayHeader
            tearStatusBanner
            paperCard
            feedbackBanner
            flowFooter
            if tearFlowSnapshot.status == .completedToday {
                nextStepsCard
            }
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

            if tearFlowSnapshot.pendingCount > 1 {
                VStack(spacing: 3) {
                    HStack(spacing: 5) {
                        Image(systemName: "calendar.badge.clock")
                            .font(.system(size: 12, weight: .semibold))
                            .foregroundStyle(AppTheme.Colors.primary)
                        Text("\(tearFlowSnapshot.pendingCount)")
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

    private var tearStatusBanner: some View {
        HStack(spacing: 12) {
            AppBadge(statusTitle, tone: statusTone, icon: statusIcon)

            Text(statusSubtitle)
                .font(.footnote)
                .foregroundStyle(AppTheme.Colors.secondaryText)
                .lineLimit(2)

            Spacer(minLength: 8)

            if let currentPageDate = tearFlowSnapshot.currentPageDate {
                Text(AppDateFormatting.monthDay.string(from: currentPageDate))
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(AppTheme.Colors.ink)
                    .padding(.horizontal, 10)
                    .padding(.vertical, 7)
                    .background(AppTheme.Colors.card, in: Capsule())
            }
        }
        .padding(14)
        .background(AppTheme.Colors.card.opacity(0.78), in: RoundedRectangle(cornerRadius: 14, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 14, style: .continuous)
                .stroke(AppTheme.Colors.outline.opacity(0.56), lineWidth: 1)
        )
    }

    private var paperCard: some View {
        ZStack(alignment: .topTrailing) {
            VStack(spacing: 0) {
                VStack(spacing: 11) {
                    Text(dayContent.yearText)
                        .font(.caption.weight(.medium))
                        .foregroundStyle(AppTheme.Colors.primary)

                    Text(dayContent.monthText)
                        .font(AppTheme.Typography.display(19, weight: .medium))
                        .foregroundStyle(AppTheme.Colors.ink)

                    Text(dayContent.dayNumberText)
                        .font(AppTheme.Typography.display(112, weight: .semibold))
                        .foregroundStyle(AppTheme.Colors.primary)
                        .minimumScaleFactor(0.8)

                    Text(dayContent.weekdayText)
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(AppTheme.Colors.primary)

                    VStack(spacing: 5) {
                        Text(dayContent.lunarText.replacingOccurrences(of: "农历 ", with: ""))
                        Text(dayContent.specialMoment.detail)
                            .lineLimit(2)
                            .multilineTextAlignment(.center)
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
                            Text(dayContent.specialMoment.title)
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
            .offset(
                x: isTearAnimating ? -340 : dragTranslation.width * 0.05,
                y: isTearAnimating ? 26 : dragTranslation.height * 0.03
            )
            .rotationEffect(.degrees(isTearAnimating ? -7 : -tearProgress * 1.8), anchor: .topTrailing)
            .opacity(isTearAnimating ? 0.08 : 1)
            .animation(.spring(response: 0.34, dampingFraction: 0.78), value: dragTranslation)
            .animation(.easeInOut(duration: 0.26), value: isTearAnimating)

            foldedCorner
                .padding(.trailing, 34)
                .padding(.top, 14)
                .offset(
                    x: min(8, max(-112, dragTranslation.width)),
                    y: max(0, min(122, dragTranslation.height))
                )
                .rotationEffect(.degrees(-18 * tearProgress), anchor: .topTrailing)
                .scaleEffect(1 + tearProgress * 0.08, anchor: .topTrailing)
                .opacity(tearFlowSnapshot.canTear ? 1 : 0.45)
                .gesture(tearGesture)
                .accessibilityLabel("拖拽撕下这一页")
        }
    }

    private var almanacPanel: some View {
        HStack(spacing: 0) {
            almanacColumn(icon: "checkmark.circle.fill", title: "宜", text: dayContent.almanac.good)

            Rectangle()
                .fill(AppTheme.Colors.outline.opacity(0.75))
                .frame(width: 1)

            almanacColumn(icon: "xmark.circle.fill", title: "忌", text: dayContent.almanac.avoid)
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
                Text(dayContent.quote.text)
                    .font(.footnote)
                    .foregroundStyle(AppTheme.Colors.secondaryText)

                if let author = dayContent.quote.author {
                    Text("—— \(author)")
                        .font(.caption2)
                        .foregroundStyle(AppTheme.Colors.secondaryText)
                        .frame(maxWidth: .infinity, alignment: .trailing)
                }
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

                    Text(featuredAnniversary?.title ?? "还没有纪念日")
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(AppTheme.Colors.primary)

                    Text(featuredAnniversary?.dateText ?? "添加后会显示最近的主倒数日")
                        .font(.caption2)
                        .foregroundStyle(AppTheme.Colors.secondaryText)
                }

                Spacer()

                Text(featuredAnniversary?.headline ?? "去添加")
                    .font(.caption2.weight(.semibold))
                    .foregroundStyle(AppTheme.Colors.ink)
            }
        }
    }

    @ViewBuilder
    private var flowFooter: some View {
        switch tearFlowSnapshot.status {
        case .completedToday:
            completedFooter
        case .pendingToday, .catchUp:
            pendingFooter
        case .idle, .unavailable:
            unavailableFooter
        }
    }

    @ViewBuilder
    private var feedbackBanner: some View {
        if let completionMessage {
            HStack(spacing: 10) {
                Image(systemName: tearFlowSnapshot.status == .completedToday ? "checkmark.seal.fill" : "arrow.turn.down.right")
                    .font(.system(size: 15, weight: .semibold))
                    .foregroundStyle(AppTheme.Colors.success)

                Text(completionMessage)
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(AppTheme.Colors.ink)

                Spacer()
            }
            .padding(14)
            .background(AppTheme.Colors.success.opacity(0.12), in: RoundedRectangle(cornerRadius: 14, style: .continuous))
        } else if let actionErrorMessage {
            HStack(spacing: 10) {
                Image(systemName: "exclamationmark.triangle.fill")
                    .font(.system(size: 15, weight: .semibold))
                    .foregroundStyle(AppTheme.Colors.warning)

                Text(actionErrorMessage)
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(AppTheme.Colors.ink)

                Spacer()
            }
            .padding(14)
            .background(AppTheme.Colors.warning.opacity(0.12), in: RoundedRectangle(cornerRadius: 14, style: .continuous))
        }
    }

    private var anniversaryBlock: some View {
        Group {
            if let featuredAnniversary {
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

                            Text(featuredAnniversary.supporting)
                                .font(.subheadline)
                                .foregroundStyle(AppTheme.Colors.secondaryText)
                        }

                        Spacer()

                        Text(featuredAnniversary.headline)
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
                Text(pendingFooterTitle)
                    .font(AppTheme.Typography.ui(17, weight: .semibold))
                    .foregroundStyle(AppTheme.Colors.ink)

                Text(pendingFooterSubtitle)
                    .font(.subheadline)
                    .foregroundStyle(AppTheme.Colors.secondaryText)
            }

            Spacer(minLength: 8)

            Button {
                performTearCompletion()
            } label: {
                HStack(spacing: 8) {
                    Image(systemName: "hand.draw.fill")
                        .font(.system(size: 14, weight: .semibold))
                    Text("撕下")
                        .font(.caption.weight(.bold))
                }
                .foregroundStyle(AppTheme.Colors.card)
                .padding(.horizontal, 14)
                .padding(.vertical, 12)
                .background(AppTheme.Colors.ink, in: Capsule())
            }
            .buttonStyle(.plain)
            .disabled(tearFlowSnapshot.canTear == false)
            .opacity(tearFlowSnapshot.canTear ? 1 : 0.45)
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

    private var unavailableFooter: some View {
        HStack(alignment: .center, spacing: 14) {
            VStack(alignment: .leading, spacing: 6) {
                Text("正在准备第一张纸页")
                    .font(AppTheme.Typography.ui(17, weight: .semibold))
                    .foregroundStyle(AppTheme.Colors.ink)

                Text("本地状态初始化后，会从今天开始生成第一张可撕日历。")
                    .font(.subheadline)
                    .foregroundStyle(AppTheme.Colors.secondaryText)
            }

            Spacer(minLength: 8)

            AppBadge("待初始化", tone: .muted, icon: "hourglass")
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

    private var statusTitle: String {
        switch tearFlowSnapshot.status {
        case .completedToday:
            "今日完成"
        case .pendingToday:
            "今日未撕"
        case .catchUp:
            "补撕中"
        case .idle:
            "暂无可撕"
        case .unavailable:
            "初始化中"
        }
    }

    private var statusSubtitle: String {
        switch tearFlowSnapshot.status {
        case .completedToday:
            "今天这一页已经翻过，归档里会保留记录。"
        case .pendingToday:
            "拖拽右上角纸角，亲手完成今天这一页。"
        case .catchUp:
            "先从最早漏掉的这一天开始，连续补撕到今天。"
        case .idle:
            "当前日期还没有进入可撕范围。"
        case .unavailable:
            "正在读取本地日历状态。"
        }
    }

    private var statusTone: AppBadge.Tone {
        switch tearFlowSnapshot.status {
        case .completedToday:
            .success
        case .pendingToday:
            .brand
        case .catchUp:
            .warning
        case .idle, .unavailable:
            .muted
        }
    }

    private var statusIcon: String {
        switch tearFlowSnapshot.status {
        case .completedToday:
            "checkmark.seal.fill"
        case .pendingToday:
            "hand.draw.fill"
        case .catchUp:
            "calendar.badge.clock"
        case .idle:
            "pause.circle"
        case .unavailable:
            "hourglass"
        }
    }

    private var pendingFooterTitle: String {
        if tearFlowSnapshot.status == .catchUp {
            return "补撕 \(dayContent.monthDayText)"
        }

        return "从右上角亲手撕开"
    }

    private var pendingFooterSubtitle: String {
        if tearFlowSnapshot.status == .catchUp {
            return "撕完这一页后会自动露出下一张，直到真正回到今天。"
        }

        return "拖拽卷起的纸角，超过阈值后触发撕裂动画、轻震动和纸张音效。"
    }

    private var tearGesture: some Gesture {
        DragGesture(minimumDistance: 8)
            .onChanged { value in
                guard tearFlowSnapshot.canTear, isTearAnimating == false else {
                    return
                }

                dragTranslation = value.translation
            }
            .onEnded { value in
                guard tearFlowSnapshot.canTear else {
                    resetDrag()
                    return
                }

                if isPastTearThreshold(value.translation) {
                    performTearCompletion()
                } else {
                    resetDrag()
                }
            }
    }

    private func isPastTearThreshold(_ translation: CGSize) -> Bool {
        translation.width < -68
            || translation.height > 82
            || (abs(translation.width) + abs(translation.height)) > 130
    }

    private func performTearCompletion() {
        guard isTearAnimating == false else {
            return
        }

        do {
            let completion = try dependencies.tearFlowService.completeNextPage(
                state: states.first,
                currentDate: snapshot.currentDate,
                existingDayKeys: existingTearRecordKeys,
                tornAt: dependencies.dateProvider.now()
            )
            let record = TearPageRecord(
                date: completion.pageDate,
                tornAt: completion.tornAt,
                source: completion.source,
                calendar: calendar
            )

            modelContext.insert(record)
            try modelContext.save()

            playTearFeedback(isCompletingToday: completion.isCompletingToday)
            showCompletionFeedback(for: completion)
        } catch {
            resetDrag()
            withAnimation(.spring(response: 0.28, dampingFraction: 0.86)) {
                completionMessage = nil
                actionErrorMessage = "这一页暂时不能撕，请稍后再试。"
            }
        }
    }

    private func showCompletionFeedback(for completion: TearCompletion) {
        let message: String
        if completion.isCompletingToday {
            message = "今天已亲手翻过"
        } else {
            message = "已补撕 \(AppDateFormatting.monthDay.string(from: completion.pageDate))，还剩 \(completion.remainingPendingCount) 页"
        }

        withAnimation(.easeInOut(duration: 0.22)) {
            completionMessage = message
            actionErrorMessage = nil
            isTearAnimating = true
        }

        DispatchQueue.main.asyncAfter(deadline: .now() + 0.34) {
            withAnimation(.spring(response: 0.34, dampingFraction: 0.80)) {
                isTearAnimating = false
                dragTranslation = .zero
            }
        }
    }

    private func resetDrag() {
        withAnimation(.spring(response: 0.28, dampingFraction: 0.78)) {
            dragTranslation = .zero
        }
    }

    private func playTearFeedback(isCompletingToday: Bool) {
        let generator = UIImpactFeedbackGenerator(style: isCompletingToday ? .medium : .light)
        generator.prepare()
        generator.impactOccurred()
        AudioServicesPlaySystemSound(1104)
    }
}
