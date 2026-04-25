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
        min(1, (abs(dragTranslation.width) + abs(dragTranslation.height)) / 140)
    }

    private var rewardProgress: Int {
        states.first?.activityBookProgress ?? states.first?.completedPageCount ?? 0
    }

    private var yearMonthText: String {
        let components = calendar.dateComponents([.year, .month], from: paperDate)
        return String(format: "%04d / %02d", components.year ?? 0, components.month ?? 0)
    }

    var body: some View {
        AppScaffold {
            if tearFlowSnapshot.status == .completedToday {
                completedHeader
                completedStateCard
                rewardProgressCard
            } else {
                todayHeader

                if let actionErrorMessage {
                    errorBanner(actionErrorMessage)
                }

                paperCard
            }
        }
    }

    private var todayHeader: some View {
        HStack(alignment: .top) {
            VStack(alignment: .leading, spacing: 4) {
                Text("今天")
                    .font(AppTheme.Typography.pageTitle)
                    .foregroundStyle(AppTheme.Colors.textPrimary)

                Text("亲手撕掉今天，留下这一页")
                    .font(AppTheme.Typography.pageSubtitle)
                    .foregroundStyle(AppTheme.Colors.textTertiary)
            }

            Spacer(minLength: 12)

            AppBadge(statusBadgeTitle, tone: .brand)
        }
    }

    private var completedHeader: some View {
        HStack(alignment: .top) {
            VStack(alignment: .leading, spacing: 4) {
                Text("今天")
                    .font(AppTheme.Typography.pageTitle)
                    .foregroundStyle(AppTheme.Colors.textPrimary)

                Text("这一天已经被你好好留下了")
                    .font(AppTheme.Typography.pageSubtitle)
                    .foregroundStyle(AppTheme.Colors.textTertiary)
            }

            Spacer(minLength: 12)

            AppBadge("今日完成", tone: .brand)
        }
    }

    private var paperCard: some View {
        ZStack(alignment: .topTrailing) {
            RoundedRectangle(cornerRadius: AppTheme.Metrics.paperRadius, style: .continuous)
                .fill(AppTheme.Colors.surfaceSoft)
                .frame(maxWidth: .infinity)
                .offset(y: 10)
                .padding(.horizontal, 20)
                .shadow(color: AppTheme.Colors.shadow.opacity(0.45), radius: 18, x: 0, y: 8)

            RoundedRectangle(cornerRadius: AppTheme.Metrics.paperRadius, style: .continuous)
                .fill(AppTheme.Colors.surfaceSoft.opacity(0.92))
                .frame(maxWidth: .infinity)
                .offset(y: 4)
                .padding(.horizontal, 10)
                .shadow(color: AppTheme.Colors.shadow.opacity(0.24), radius: 12, x: 0, y: 6)

            paperFront
                .offset(
                    x: isTearAnimating ? -220 : dragTranslation.width * 0.12,
                    y: isTearAnimating ? 120 : max(0, dragTranslation.height * 0.08)
                )
                .rotationEffect(.degrees(isTearAnimating ? -8 : -tearProgress * 4), anchor: .topTrailing)
                .scaleEffect(isTearAnimating ? 0.985 : (1 - tearProgress * 0.015), anchor: .topTrailing)
                .opacity(isTearAnimating ? 0.04 : 1)
                .animation(.spring(response: 0.34, dampingFraction: 0.82), value: dragTranslation)
                .animation(.easeInOut(duration: 0.36), value: isTearAnimating)

            TornCorner(size: 52, color: AppTheme.Colors.surfaceSoft)
                .shadow(color: AppTheme.Colors.shadow.opacity(0.34), radius: 12, x: -6, y: 6)
                .padding(.top, 1)
                .offset(
                    x: min(8, max(-88, dragTranslation.width * 0.55)),
                    y: max(0, min(108, dragTranslation.height * 0.68))
                )
                .rotationEffect(.degrees(-14 * tearProgress), anchor: .topTrailing)
                .opacity(tearFlowSnapshot.canTear ? 1 : 0.45)
                .gesture(tearGesture)
                .accessibilityLabel("拖拽右上角撕下这一页")
        }
        .padding(.top, 4)
    }

    private var paperFront: some View {
        VStack(alignment: .center, spacing: 0) {
            Text(yearMonthText)
                .font(AppTheme.Typography.bodyMedium)
                .foregroundStyle(AppTheme.Colors.textTertiary)
                .padding(.top, 4)

            Text(dayContent.dayNumberText)
                .font(AppTheme.Typography.largeDate)
                .foregroundStyle(AppTheme.Colors.textPrimary)
                .tracking(-5)
                .padding(.top, 28)

            Text(dayContent.weekdayText)
                .font(AppTheme.Typography.weekday)
                .foregroundStyle(AppTheme.Colors.textPrimary)
                .padding(.top, 10)

            Text(lunarLine)
                .font(AppTheme.Typography.bodyMedium)
                .foregroundStyle(AppTheme.Colors.textSecondary)
                .padding(.top, 12)

            almanacPanel
                .padding(.top, 28)

            quoteSection
                .padding(.top, 24)

            anniversaryPanel
                .padding(.top, 24)
        }
        .padding(28)
        .frame(maxWidth: .infinity)
        .background(
            RoundedRectangle(cornerRadius: AppTheme.Metrics.paperRadius, style: .continuous)
                .fill(AppTheme.Colors.surface)
                .overlay(PaperGrain(opacity: 0.06))
        )
        .overlay(
            RoundedRectangle(cornerRadius: AppTheme.Metrics.paperRadius, style: .continuous)
                .stroke(AppTheme.Colors.surface.opacity(0.85), lineWidth: 1)
        )
        .shadow(color: AppTheme.Colors.shadow.opacity(0.75), radius: 42, x: 0, y: 18)
    }

    private var almanacPanel: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("简版黄历")
                .font(AppTheme.Typography.sectionTitle)
                .foregroundStyle(AppTheme.Colors.textTertiary)

            HStack(spacing: 8) {
                ForEach(almanacGoodItems, id: \.self) { item in
                    almanacTag(title: item, tone: .brand)
                }

                ForEach(almanacAvoidItems, id: \.self) { item in
                    almanacTag(title: item, tone: .muted)
                }

                Spacer(minLength: 0)
            }
        }
        .padding(16)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(AppTheme.Colors.surfaceSoft, in: RoundedRectangle(cornerRadius: AppTheme.Metrics.innerCardRadius, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: AppTheme.Metrics.innerCardRadius, style: .continuous)
                .stroke(AppTheme.Colors.borderSoft, lineWidth: 1)
        )
    }

    private func almanacTag(title: String, tone: AppBadge.Tone) -> some View {
        AppBadge(title, tone: tone)
    }

    private var quoteSection: some View {
        VStack(alignment: .leading, spacing: 8) {
            Rectangle()
                .fill(AppTheme.Colors.divider)
                .frame(height: 1)

            Text("文案一句")
                .font(AppTheme.Typography.sectionTitle)
                .foregroundStyle(AppTheme.Colors.textTertiary)
                .padding(.top, 12)

            Text(dayContent.quote.text)
                .font(.system(size: 16, weight: .regular))
                .foregroundStyle(AppTheme.Colors.textSecondary)
                .lineSpacing(4)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    @ViewBuilder
    private var anniversaryPanel: some View {
        if let featuredAnniversary {
            HStack(alignment: .bottom) {
                VStack(alignment: .leading, spacing: 4) {
                    Text("主倒数日")
                        .font(AppTheme.Typography.sectionTitle)
                        .foregroundStyle(AppTheme.Colors.textTertiary)

                    Text(featuredAnniversary.title)
                        .font(.system(size: 16, weight: .semibold))
                        .foregroundStyle(AppTheme.Colors.textPrimary)

                    Text(featuredAnniversary.dateText)
                        .font(AppTheme.Typography.caption)
                        .foregroundStyle(AppTheme.Colors.textTertiary)
                }

                Spacer(minLength: 12)

                HStack(alignment: .firstTextBaseline, spacing: 3) {
                    Text(countdownNumber(from: featuredAnniversary.headline))
                        .font(.system(size: 30, weight: .bold))
                    Text("天")
                        .font(AppTheme.Typography.sectionTitle)
                }
                .foregroundStyle(AppTheme.Colors.primary)
            }
            .padding(16)
            .background(
                RoundedRectangle(cornerRadius: AppTheme.Metrics.innerCardRadius, style: .continuous)
                    .fill(AppTheme.Colors.primaryLight.opacity(0.18))
            )
            .overlay(
                RoundedRectangle(cornerRadius: AppTheme.Metrics.innerCardRadius, style: .continuous)
                    .stroke(AppTheme.Colors.primaryLight.opacity(0.22), lineWidth: 1)
            )
        } else {
            HStack {
                VStack(alignment: .leading, spacing: 4) {
                    Text("主倒数日")
                        .font(AppTheme.Typography.sectionTitle)
                        .foregroundStyle(AppTheme.Colors.textTertiary)

                    Text("添加一个重要日子")
                        .font(.system(size: 16, weight: .semibold))
                        .foregroundStyle(AppTheme.Colors.textPrimary)
                }

                Spacer(minLength: 12)

                Button {
                    router.showAnniversaryCenter()
                } label: {
                    Text("去添加")
                        .font(AppTheme.Typography.label)
                        .foregroundStyle(AppTheme.Colors.primary)
                        .padding(.horizontal, 12)
                        .frame(height: 28)
                        .background(AppTheme.Colors.primarySoft, in: Capsule())
                }
                .buttonStyle(.plain)
            }
            .padding(16)
            .background(
                RoundedRectangle(cornerRadius: AppTheme.Metrics.innerCardRadius, style: .continuous)
                    .fill(AppTheme.Colors.primaryLight.opacity(0.18))
            )
            .overlay(
                RoundedRectangle(cornerRadius: AppTheme.Metrics.innerCardRadius, style: .continuous)
                    .stroke(AppTheme.Colors.primaryLight.opacity(0.22), lineWidth: 1)
            )
        }
    }

    private var completedStateCard: some View {
        VStack(spacing: 22) {
            completedConfetti

            Text("今日完成")
                .font(.system(size: 24, weight: .bold))
                .foregroundStyle(AppTheme.Colors.textPrimary)

            Text(completionMessage ?? "你已经坚持了 \(snapshot.completedPageCount) 天")
                .font(AppTheme.Typography.pageSubtitle)
                .foregroundStyle(AppTheme.Colors.textSecondary)
                .multilineTextAlignment(.center)

            ZStack(alignment: .topTrailing) {
                RoundedRectangle(cornerRadius: 22, style: .continuous)
                    .fill(AppTheme.Colors.surfaceSoft)
                    .frame(width: 96, height: 112)
                    .overlay(
                        RoundedRectangle(cornerRadius: 22, style: .continuous)
                            .stroke(AppTheme.Colors.borderSoft, lineWidth: 1)
                    )
                    .overlay(alignment: .topTrailing) {
                        TornCorner(size: 28, color: AppTheme.Colors.surface)
                    }

                Circle()
                    .fill(AppTheme.Colors.primary)
                    .frame(width: 56, height: 56)
                    .overlay {
                        Image(systemName: "checkmark")
                            .font(.system(size: 24, weight: .bold))
                            .foregroundStyle(.white)
                    }
                    .offset(x: 18, y: -12)
            }
            .padding(.trailing, 18)

            Text("“把今天认真过完，就是给时间留下一个清晰的折痕。”")
                .font(AppTheme.Typography.body)
                .foregroundStyle(AppTheme.Colors.textSecondary)
                .multilineTextAlignment(.center)

            Button {
                router.selectedTab = .calendar
            } label: {
                Text("查看日历")
                    .font(.system(size: 15, weight: .semibold))
                    .foregroundStyle(.white)
                    .frame(maxWidth: .infinity)
                    .frame(height: 52)
                    .background(AppTheme.Colors.primary, in: RoundedRectangle(cornerRadius: AppTheme.Metrics.buttonRadius, style: .continuous))
            }
            .buttonStyle(.plain)
        }
        .padding(28)
        .frame(maxWidth: .infinity)
        .background(AppTheme.Colors.surface, in: RoundedRectangle(cornerRadius: AppTheme.Metrics.mainCardRadius, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: AppTheme.Metrics.mainCardRadius, style: .continuous)
                .stroke(AppTheme.Colors.borderSoft, lineWidth: 1)
        )
        .shadow(color: AppTheme.Colors.shadow.opacity(0.95), radius: 32, x: 0, y: 12)
    }

    private var completedConfetti: some View {
        ZStack {
            ForEach(0..<6, id: \.self) { index in
                RoundedRectangle(cornerRadius: 2, style: .continuous)
                    .fill(confettiColor(for: index))
                    .frame(width: 4, height: 4)
                    .rotationEffect(.degrees(Double(index) * 14))
                    .offset(confettiOffset(for: index))
            }
        }
        .frame(height: 18)
    }

    private var rewardProgressCard: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack {
                Text("活动本进度")
                    .font(AppTheme.Typography.sectionTitle)
                    .foregroundStyle(AppTheme.Colors.textTertiary)
                Spacer()
                Text("\(rewardProgress) / 90 页")
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundStyle(AppTheme.Colors.textSecondary)
            }

            GeometryReader { proxy in
                ZStack(alignment: .leading) {
                    Capsule(style: .continuous)
                        .fill(AppTheme.Colors.surfaceMuted)

                    Capsule(style: .continuous)
                        .fill(AppTheme.Colors.primary)
                        .frame(width: proxy.size.width * CGFloat(min(1, Double(rewardProgress) / 90.0)))
                }
            }
            .frame(height: 5)
        }
        .padding(18)
        .background(AppTheme.Colors.surface, in: RoundedRectangle(cornerRadius: AppTheme.Metrics.cardRadius, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: AppTheme.Metrics.cardRadius, style: .continuous)
                .stroke(AppTheme.Colors.borderSoft, lineWidth: 1)
        )
        .shadow(color: AppTheme.Colors.shadow.opacity(0.6), radius: 24, x: 0, y: 10)
    }

    private func errorBanner(_ message: String) -> some View {
        Text(message)
            .font(AppTheme.Typography.caption)
            .foregroundStyle(AppTheme.Colors.danger)
            .padding(.horizontal, 14)
            .padding(.vertical, 12)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(AppTheme.Colors.surface, in: RoundedRectangle(cornerRadius: 18, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: 18, style: .continuous)
                    .stroke(AppTheme.Colors.borderSoft, lineWidth: 1)
            )
    }

    private var statusBadgeTitle: String {
        switch tearFlowSnapshot.status {
        case .completedToday:
            return "今日完成"
        case .catchUp:
            return "待补撕 \(max(1, tearFlowSnapshot.pendingCount)) 页"
        case .pendingToday:
            return "待撕 1 页"
        case .idle:
            return "暂无可撕"
        case .unavailable:
            return "准备中"
        }
    }

    private var lunarLine: String {
        "\(dayContent.lunarText.replacingOccurrences(of: "农历 ", with: "")) · \(dayContent.specialMoment.title)"
    }

    private var almanacGoodItems: [String] {
        splitAlmanac(dayContent.almanac.good, limit: 2)
    }

    private var almanacAvoidItems: [String] {
        splitAlmanac(dayContent.almanac.avoid, limit: 1)
    }

    private func splitAlmanac(_ text: String, limit: Int) -> [String] {
        let parts = text
            .replacingOccurrences(of: "、", with: " ")
            .replacingOccurrences(of: "，", with: " ")
            .replacingOccurrences(of: ",", with: " ")
            .replacingOccurrences(of: "/", with: " ")
            .split(separator: " ")
            .map(String.init)
            .filter { $0.isEmpty == false }

        if parts.isEmpty {
            return [text]
        }

        return Array(parts.prefix(limit))
    }

    private func countdownNumber(from headline: String) -> String {
        let digits = headline.filter(\.isNumber)
        return digits.isEmpty ? "--" : digits
    }

    private func confettiColor(for index: Int) -> Color {
        let palette: [Color] = [
            AppTheme.Colors.primaryLight,
            AppTheme.Colors.textTertiary,
            AppTheme.Colors.primary.opacity(0.22)
        ]
        return palette[index % palette.count].opacity(0.7)
    }

    private func confettiOffset(for index: Int) -> CGSize {
        let offsets: [CGSize] = [
            CGSize(width: -52, height: -2),
            CGSize(width: -28, height: -14),
            CGSize(width: 22, height: -18),
            CGSize(width: 48, height: -6),
            CGSize(width: 30, height: 10),
            CGSize(width: -36, height: 12)
        ]
        return offsets[index % offsets.count]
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
        translation.width < -52
            || translation.height > 66
            || (abs(translation.width) + abs(translation.height)) > 108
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
                actionErrorMessage = "这一页暂时不能撕，请稍后再试。"
            }
        }
    }

    private func showCompletionFeedback(for completion: TearCompletion) {
        completionMessage = completion.isCompletingToday
            ? "你已经坚持了 \(snapshot.completedPageCount + 1) 天"
            : "已补撕 \(AppDateFormatting.monthDay.string(from: completion.pageDate))"

        withAnimation(.easeInOut(duration: 0.22)) {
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
