import AudioToolbox
import SwiftData
import SwiftUI
import UIKit

struct TodayRootView: View {
    @Environment(\.modelContext) private var modelContext
    @EnvironmentObject private var dependencies: AppDependencies
    @EnvironmentObject private var router: AppRouter
    @EnvironmentObject private var preferencesStore: AppPreferencesStore

    @Query private var states: [UserCalendarState]
    @Query(sort: \CalendarBook.sortOrder) private var books: [CalendarBook]
    @Query(sort: \TearPageRecord.date, order: .forward) private var tearRecords: [TearPageRecord]
    @Query(sort: \Anniversary.targetDate) private var anniversaries: [Anniversary]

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

    private var currentBook: CalendarBook? {
        dependencies.bookLibraryService.currentBook(state: states.first, books: books)
    }

    private var currentTheme: BookVisualTheme {
        BookVisualTheme.make(for: currentBook)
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
            paperCard
            feedbackBanner
            onboardingPromptCard
            flowFooter
        }
    }

    private var todayHeader: some View {
        HStack(alignment: .top) {
            HStack(alignment: .firstTextBaseline, spacing: 6) {
                Text("今天")
                    .font(AppTheme.Typography.display(27, weight: .semibold))
                    .foregroundStyle(AppTheme.Colors.ink)

                Circle()
                    .fill(currentTheme.accent)
                    .frame(width: 4, height: 4)
            }

            Spacer()

            headerStatusBlock
        }
        .padding(.top, -6)
    }

    private var headerStatusBlock: some View {
        VStack(alignment: .trailing, spacing: 5) {
            AppBadge(statusTitle, tone: statusTone, icon: statusIcon)

            if let bookTitle = currentBook?.title {
                Text(bookTitle)
                    .font(.caption2.weight(.semibold))
                    .foregroundStyle(currentTheme.accent)
            }

            if tearFlowSnapshot.pendingCount > 1 {
                Text("\(tearFlowSnapshot.pendingCount) 页待补撕")
                    .font(.caption2.weight(.semibold))
                    .foregroundStyle(AppTheme.Colors.secondaryText)
            } else if let currentPageDate = tearFlowSnapshot.currentPageDate {
                Text(AppDateFormatting.monthDay.string(from: currentPageDate))
                    .font(.caption2.weight(.semibold))
                    .foregroundStyle(AppTheme.Colors.secondaryText)
            } else {
                Text(statusSubtitle)
                    .font(.caption2.weight(.semibold))
                    .foregroundStyle(AppTheme.Colors.secondaryText)
                    .lineLimit(1)
            }
        }
        .frame(maxWidth: 128, alignment: .trailing)
        .accessibilityElement(children: .combine)
    }

    private var paperStatusStrip: some View {
        HStack(spacing: 8) {
            Image(systemName: statusIcon)
                .font(.system(size: 12, weight: .semibold))
                .foregroundStyle(statusToneColor)

            Text(statusSubtitle)
                .font(.caption)
                .foregroundStyle(AppTheme.Colors.secondaryText)
                .lineLimit(2)

            Spacer(minLength: 0)
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 9)
        .background(AppTheme.Colors.card.opacity(0.68), in: RoundedRectangle(cornerRadius: 10, style: .continuous))
    }

    private var paperCard: some View {
        ZStack(alignment: .topTrailing) {
            VStack(spacing: 0) {
                VStack(spacing: 11) {
                    Text(dayContent.yearText)
                        .font(.caption.weight(.medium))
                        .foregroundStyle(currentTheme.accent)

                    Text(dayContent.monthText)
                        .font(AppTheme.Typography.display(19, weight: .medium))
                        .foregroundStyle(currentTheme.ink)

                    Text(dayContent.dayNumberText)
                        .font(AppTheme.Typography.display(112, weight: .semibold))
                        .foregroundStyle(currentTheme.accent)
                        .minimumScaleFactor(0.8)

                    Text(dayContent.weekdayText)
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(currentTheme.accent)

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
                            Image(systemName: currentTheme.ornament)
                                .font(.system(size: 10))
                            Text(dayContent.specialMoment.title)
                                .font(.footnote.weight(.semibold))
                        }
                        .foregroundStyle(currentTheme.accent)
                        Rectangle()
                            .fill(AppTheme.Colors.outline.opacity(0.8))
                            .frame(height: 1)
                    }
                    .padding(.vertical, 3)

                    almanacPanel
                    quotePanel
                    eventPanel
                    paperStatusStrip
                }
                .padding(.horizontal, 26)
                .padding(.top, 38)
                .padding(.bottom, 22)
            }
            .frame(maxWidth: .infinity)
            .background(
                RoundedRectangle(cornerRadius: 10, style: .continuous)
                    .fill(AppTheme.Colors.paper)
                    .overlay(alignment: .top) {
                        RoundedRectangle(cornerRadius: 10, style: .continuous)
                            .fill(currentTheme.headerGradient)
                            .frame(height: 92)
                    }
                    .overlay(PaperGrain(opacity: 0.32))
            )
            .overlay(
                RoundedRectangle(cornerRadius: 10, style: .continuous)
                    .stroke(AppTheme.Colors.outline.opacity(0.65), lineWidth: 1)
            )
            .overlay(alignment: .topLeading) {
                HStack(spacing: 8) {
                    Image(systemName: currentTheme.ornament)
                    Text("从这里开始撕")
                }
                .font(.caption.weight(.semibold))
                .foregroundStyle(currentTheme.accent)
                .padding(.horizontal, 12)
                .padding(.vertical, 8)
                .background(AppTheme.Colors.card.opacity(0.92), in: Capsule())
                .padding(.top, 14)
                .padding(.leading, 26)
                .opacity(preferencesStore.onboardingStage == .tearGuide && (states.first?.completedPageCount ?? 0) == 0 ? 1 : 0)
            }
            .overlay(alignment: .bottomTrailing) {
                Image(systemName: currentTheme.ornament)
                    .font(.system(size: 42, weight: .light))
                    .foregroundStyle(currentTheme.quoteAccent.opacity(0.55))
                    .padding(.trailing, 26)
                    .padding(.bottom, 28)
            }
            .shadow(color: AppTheme.Colors.shadow.opacity(0.36), radius: 24, x: 0, y: 18)
            .padding(.horizontal, 14)
            .padding(.top, 2)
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
                .foregroundStyle(title == "宜" ? currentTheme.accent : currentTheme.ink)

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
                .foregroundStyle(currentTheme.quoteAccent.opacity(0.6))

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
                        .foregroundStyle(currentTheme.accent)

                    Text(featuredAnniversary?.dateText ?? "添加后会显示最近的主倒数日")
                        .font(.caption2)
                        .foregroundStyle(AppTheme.Colors.secondaryText)
                }

                Spacer()

                Text(featuredAnniversary?.headline ?? "去添加")
                    .font(.caption2.weight(.semibold))
                    .foregroundStyle(currentTheme.ink)
            }
        }
    }

    @ViewBuilder
    private var onboardingPromptCard: some View {
        switch preferencesStore.onboardingStage {
        case .anniversaryPrompt:
            AppSurfaceCard(background: AppTheme.Colors.card, padding: 16) {
                VStack(alignment: .leading, spacing: 10) {
                    Text("首次撕页完成")
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(currentTheme.ink)

                    Text("下一步把一个重要纪念日加进来，今天页就能自动显示主倒数日。")
                        .font(.footnote)
                        .foregroundStyle(AppTheme.Colors.secondaryText)

                    HStack {
                        Button("稍后") {
                            preferencesStore.completeAnniversaryPrompt()
                        }
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(AppTheme.Colors.secondaryText)

                        Spacer()

                        Button("去添加") {
                            preferencesStore.completeAnniversaryPrompt()
                            router.showAnniversaryCenter()
                        }
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(AppTheme.Colors.card)
                        .padding(.horizontal, 14)
                        .padding(.vertical, 10)
                        .background(AppTheme.Colors.ink, in: Capsule())
                    }
                }
            }
        case .reminderPrompt:
            AppSurfaceCard(background: AppTheme.Colors.card, padding: 16) {
                VStack(alignment: .leading, spacing: 10) {
                    Text("再补一个提醒")
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(currentTheme.ink)

                    Text("给每天固定一个提醒时间，避免忘掉今天这一页。")
                        .font(.footnote)
                        .foregroundStyle(AppTheme.Colors.secondaryText)

                    HStack {
                        Button("稍后") {
                            preferencesStore.completeReminderPrompt()
                        }
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(AppTheme.Colors.secondaryText)

                        Spacer()

                        Button("开启提醒") {
                            Task {
                                await preferencesStore.updateReminder(
                                    enabled: true,
                                    hour: preferencesStore.reminderHour,
                                    minute: preferencesStore.reminderMinute
                                )
                                preferencesStore.completeReminderPrompt()
                            }
                        }
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(AppTheme.Colors.card)
                        .padding(.horizontal, 14)
                        .padding(.vertical, 10)
                        .background(AppTheme.Colors.ink, in: Capsule())
                    }
                }
            }
        default:
            EmptyView()
        }
    }

    @ViewBuilder
    private var flowFooter: some View {
        switch tearFlowSnapshot.status {
        case .completedToday:
            EmptyView()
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
            "今天这一页已经翻过，明天会露出新的下一页。"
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
            currentTheme.badgeTone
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

    private var statusToneColor: Color {
        switch tearFlowSnapshot.status {
        case .completedToday:
            AppTheme.Colors.success
        case .pendingToday:
            currentTheme.accent
        case .catchUp:
            AppTheme.Colors.warning
        case .idle, .unavailable:
            AppTheme.Colors.tertiaryText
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

            if let state = states.first, state.completedPageCount == 1 {
                preferencesStore.recordEvent(name: "first_tear", detail: AppDateFormatting.monthDay.string(from: completion.pageDate))
                preferencesStore.advanceAfterFirstTear()
            }

            if completion.isCompletingToday {
                preferencesStore.recordEvent(name: "today_completed", detail: AppDateFormatting.monthDay.string(from: completion.pageDate))
            }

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
            message = "今日完成"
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
