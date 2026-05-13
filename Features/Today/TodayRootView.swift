import AudioToolbox
import SwiftData
import SwiftUI
import UIKit

private enum TearInteractionPhase: Equatable {
    case idle
    case dragging
    case committing
    case settling
}

private struct HorizontalTearGuide: View {
    let progress: Double

    var body: some View {
        GeometryReader { proxy in
            Color.clear
                .overlay(alignment: .center) {
                    tearLine(width: proxy.size.width)
                }
        }
        .frame(maxWidth: .infinity)
        .frame(height: 12)
    }

    private func tearLine(width: CGFloat) -> some View {
        Path { path in
            path.move(to: CGPoint(x: 0, y: 6))
            path.addLine(to: CGPoint(x: width, y: 6))
        }
        .stroke(
            AppTheme.Colors.textTertiary.opacity(0.36 + min(0.16, progress * 0.16)),
            style: StrokeStyle(
                lineWidth: 1.6,
                lineCap: .round,
                dash: [6, 7]
            )
        )
        .shadow(color: AppTheme.Colors.shadow.opacity(0.05), radius: 2, x: 0, y: 1)
    }
}

struct TodayRootView: View {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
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
    @State private var isHintBreathing = false
    @State private var tearPhase: TearInteractionPhase = .idle
    @State private var hasPlayedThresholdFeedback = false
    @State private var actionErrorMessage: String?

    private let calendar = Calendar.appGregorian
    private let tearLineY: CGFloat = 62
    private let holidayDataProvider = HolidayDataProvider()
    private let holidaySuggestionService = HolidaySuggestionService()

    private var snapshot: CalendarDashboardSnapshot {
        dependencies.stateQueryService.makeSnapshot(
            currentDate: dependencies.currentDate,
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

    private var holidaySuggestion: HolidaySuggestion? {
        holidaySuggestionService.makeSuggestion(
            upcomingHoliday: holidayDataProvider.nextOffDay(on: snapshot.currentDate, calendar: calendar),
            anniversaries: anniversaries,
            currentDate: snapshot.currentDate,
            acceptedDayKey: preferencesStore.acceptedHolidaySuggestionDayKey,
            dismissedDayKey: preferencesStore.dismissedHolidaySuggestionDayKey
        )
    }

    private var existingTearRecordKeys: Set<String> {
        Set(tearRecords.map(\.dayKey))
    }

    private var tearProgress: Double {
        tearProgress(for: dragTranslation)
    }

    private var isTearCommitting: Bool {
        tearPhase == .committing
    }

    private var frontPaperOffset: CGSize {
        if reduceMotion {
            return .zero
        }

        if isTearCommitting {
            return CGSize(width: 0, height: 340)
        }

        return CGSize(
            width: min(18, max(-18, dragTranslation.width * 0.18)),
            height: min(190, max(0, dragTranslation.height * 0.72))
        )
    }

    private var frontPaperScale: CGFloat {
        if reduceMotion {
            return 1
        }

        if isTearCommitting {
            return 0.985
        }

        return 1 - CGFloat(tearProgress) * 0.018
    }

    private var frontPaperOpacity: Double {
        if reduceMotion {
            return isTearCommitting ? 0 : 1
        }

        return isTearCommitting ? 0.02 : 1
    }

    private var frontPaperTopOpacity: Double {
        if reduceMotion {
            return isTearCommitting ? 0 : 1
        }

        return isTearCommitting ? 0 : 1
    }

    private var yearMonthText: String {
        let components = calendar.dateComponents([.year, .month], from: paperDate)
        return String(format: "%04d / %02d", components.year ?? 0, components.month ?? 0)
    }

    private var membershipSnapshot: MembershipAccessSnapshot {
        preferencesStore.currentMembershipSnapshot(
            now: snapshot.currentDate,
            accessService: dependencies.membershipAccessService
        )
    }

    private var canUseTodayTear: Bool {
        dependencies.membershipAccessService.canUseTodayTear(snapshot: membershipSnapshot)
    }

    private var canUseCatchUpTear: Bool {
        dependencies.membershipAccessService.canUseCatchUpTear(snapshot: membershipSnapshot)
    }

    private var canUseEnhancedDateContent: Bool {
        dependencies.membershipAccessService.canUseEnhancedDateContent(snapshot: membershipSnapshot)
    }

    private var canUseAnniversary: Bool {
        dependencies.membershipAccessService.canUseAnniversary(snapshot: membershipSnapshot)
    }

    var body: some View {
        AppScaffold {
            if canUseTodayTear == false {
                lockedHeader
                lockedInfoBar
                lockedStateCard
            } else if tearFlowSnapshot.status == .catchUp && canUseCatchUpTear == false {
                lockedHeader
                lockedInfoBar
                catchUpLockedCard
            } else if tearFlowSnapshot.status == .completedToday {
                completedHeader
                completedStateCard
                completedRewardContent
            } else {
                todayHeader

                if let actionErrorMessage {
                    errorBanner(actionErrorMessage)
                }

                paperCard
                todaySecondaryContent
            }
        }
    }

    private var lockedHeader: some View {
        AppPageHeader(title: "今天", subtitle: "想继续把今天亲手留下来，需要会员陪你往后翻。") {
            AppBadge("已锁定", tone: .warning)
        }
    }

    private var todayHeader: some View {
        AppPageHeader(title: "今天") {
            AppBadge(statusBadgeTitle, tone: .brand)
        }
        .padding(.bottom, -14)
    }

    private var completedHeader: some View {
        AppPageHeader(title: "今天") {
            AppBadge("今日完成", tone: .brand)
        }
        .padding(.bottom, -14)
    }

    private var lockedInfoBar: some View {
        AppInfoBar(
            title: "会员功能",
            subtitle: "开通会员后可使用补撕、纪念日和更多高级功能。",
            tone: .warning
        ) {
            Button {
                router.showMembershipPaywall(source: "today_header_locked")
            } label: {
                Text("查看")
                    .font(AppTheme.Typography.label)
                    .foregroundStyle(AppTheme.Colors.warning)
            }
            .buttonStyle(.plain)
        }
    }

    private var paperCard: some View {
        ZStack(alignment: .topTrailing) {
            stackedPaperLayer(depth: 2)
            stackedPaperLayer(depth: 1)

            paperFront
                .shadow(
                    color: AppTheme.Colors.shadow.opacity(reduceMotion ? 0.75 : 0.75 + tearProgress * 0.24),
                    radius: reduceMotion ? 42 : 42 + tearProgress * 18,
                    x: 0,
                    y: reduceMotion ? 18 : 18 + tearProgress * 8
                )
                .contentShape(RoundedRectangle(cornerRadius: AppTheme.Metrics.paperRadius, style: .continuous))
                .simultaneousGesture(tearGesture)
                .accessibilityLabel("向下拉动撕掉这一页")
                .animation(.interactiveSpring(response: 0.28, dampingFraction: 0.82), value: dragTranslation)
                .animation(.easeOut(duration: reduceMotion ? 0.12 : 0.34), value: tearPhase)

        }
        .padding(.top, 4)
        .onAppear {
            guard tearFlowSnapshot.status != .completedToday else {
                return
            }

            withAnimation(.easeInOut(duration: 1.2).repeatForever(autoreverses: true)) {
                isHintBreathing = true
            }
        }
    }

    private func stackedPaperLayer(depth: Int) -> some View {
        let progress = reduceMotion ? 0 : tearProgress
        let isBackLayer = depth == 2
        let baseInset: CGFloat = isBackLayer ? 22 : 12
        let baseOffsetY: CGFloat = isBackLayer ? 13 : 6
        let revealX = CGFloat(progress) * (isBackLayer ? 18 : 10)
        let revealY = CGFloat(progress) * (isBackLayer ? -4 : -3)
        let rotation = (isBackLayer ? 3.6 : -2.4) + (isBackLayer ? -1.2 : 1.4) * progress
        let opacity = (isBackLayer ? 0.52 : 0.74) + progress * (isBackLayer ? 0.08 : 0.12)

        return RoundedRectangle(cornerRadius: AppTheme.Metrics.paperRadius, style: .continuous)
            .fill(AppTheme.Colors.surfaceSoft.opacity(opacity))
            .overlay(PaperGrain(opacity: isBackLayer ? 0.035 : 0.045))
            .overlay(
                RoundedRectangle(cornerRadius: AppTheme.Metrics.paperRadius, style: .continuous)
                    .stroke(.white.opacity(isBackLayer ? 0.34 : 0.48), lineWidth: 1)
            )
            .frame(maxWidth: .infinity)
            .padding(.horizontal, baseInset)
            .offset(
                x: isTearCommitting ? revealX * 1.4 : revealX,
                y: baseOffsetY + revealY
            )
            .rotationEffect(.degrees(reduceMotion ? 0 : rotation), anchor: .top)
            .scaleEffect(isBackLayer ? 0.976 : 0.988, anchor: .top)
            .shadow(
                color: AppTheme.Colors.shadow.opacity(isBackLayer ? 0.18 : 0.26),
                radius: isBackLayer ? 14 : 18,
                x: 0,
                y: isBackLayer ? 8 : 10
            )
            .animation(.interactiveSpring(response: 0.32, dampingFraction: 0.84), value: dragTranslation)
            .animation(.easeOut(duration: reduceMotion ? 0.12 : 0.28), value: tearPhase)
    }

    private var paperFront: some View {
        ZStack(alignment: .top) {
            paperFrontSheet
                .opacity(0)

            paperFrontSheet
                .mask(alignment: .top) {
                    topTearMask
                }
                .opacity(frontPaperTopOpacity)

            paperFrontSheet
                .mask(alignment: .top) {
                    bottomTearMask
                }
                .offset(frontPaperOffset)
                .scaleEffect(frontPaperScale, anchor: .top)
                .opacity(frontPaperOpacity)
                .shadow(
                    color: AppTheme.Colors.shadow.opacity(0.12 + tearProgress * 0.12),
                    radius: 10 + tearProgress * 12,
                    x: 0,
                    y: 3 + tearProgress * 8
                )

            HorizontalTearGuide(progress: tearProgress)
                .padding(.top, tearLineY)
                .opacity((isHintBreathing ? 1 : 0.82) * (tearFlowSnapshot.canTear ? 1 : 0.45))
        }
    }

    private var paperFrontSheet: some View {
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

            tearHintSection
                .padding(.top, 28)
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
    }

    private var topTearMask: some View {
        VStack(spacing: 0) {
            Rectangle()
                .fill(.white)
                .frame(height: tearLineY + 6)
            Spacer(minLength: 0)
        }
    }

    private var bottomTearMask: some View {
        VStack(spacing: 0) {
            Color.clear
                .frame(height: tearLineY)
            Rectangle()
                .fill(.white)
                .frame(maxHeight: .infinity)
        }
    }

    private var tearHintSection: some View {
        VStack(spacing: 10) {
            HStack(spacing: 8) {
                Image(systemName: "hand.draw")
                    .font(.system(size: 13, weight: .medium))
                    .foregroundStyle(AppTheme.Colors.primary)

                Text("向下轻轻拉掉这一页")
                    .font(AppTheme.Typography.sectionTitle)
                    .foregroundStyle(AppTheme.Colors.textSecondary)
            }

            Text("亲手翻过今天，让这一页真正属于你。")
                .font(AppTheme.Typography.caption)
                .foregroundStyle(AppTheme.Colors.textTertiary)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 16)
        .background(
            RoundedRectangle(cornerRadius: AppTheme.Metrics.innerCardRadius, style: .continuous)
                .fill(AppTheme.Colors.surfaceSoft.opacity(0.82))
        )
        .overlay(
            RoundedRectangle(cornerRadius: AppTheme.Metrics.innerCardRadius, style: .continuous)
                .stroke(AppTheme.Colors.borderSoft, lineWidth: 1)
        )
        .scaleEffect(isHintBreathing ? 1.01 : 0.99)
    }

    private var todaySecondaryContent: some View {
        VStack(spacing: 16) {
            anniversaryPanel
            almanacPanel
        }
    }

    private var almanacPanel: some View {
        AlmanacSummaryCard(
            date: paperDate,
            dayContent: dayContent,
            calendar: calendar,
            isUnlocked: canUseEnhancedDateContent,
            lockedMessage: "会员会把农历、节气和黄历宜忌一起带回来。"
        ) {
            preferencesStore.recordEvent(name: "feature_locked_trigger", detail: "enhanced_content")
            router.showMembershipPaywall(source: "today_locked_inline")
        }
    }

    @ViewBuilder
    private var anniversaryPanel: some View {
        if canUseAnniversary, let featuredAnniversary {
            HStack(alignment: .bottom) {
                VStack(alignment: .leading, spacing: 4) {
                    Text("倒数日")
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
        } else if canUseAnniversary, let holidaySuggestion {
            HStack(alignment: .center, spacing: 12) {
                VStack(alignment: .leading, spacing: 4) {
                    Text("倒数日")
                        .font(AppTheme.Typography.sectionTitle)
                        .foregroundStyle(AppTheme.Colors.textTertiary)

                    Text("下一个假期：\(holidaySuggestion.title)")
                        .font(.system(size: 16, weight: .semibold))
                        .foregroundStyle(AppTheme.Colors.textPrimary)

                    Text("\(AppDateFormatting.yearMonthDay.string(from: holidaySuggestion.targetDate)) \(AppDateFormatting.weekday.string(from: holidaySuggestion.targetDate))")
                        .font(AppTheme.Typography.caption)
                        .foregroundStyle(AppTheme.Colors.textTertiary)
                }

                Spacer(minLength: 8)

                VStack(alignment: .trailing, spacing: 8) {
                    HStack(alignment: .firstTextBaseline, spacing: 3) {
                        Text("\(holidaySuggestion.daysUntil)")
                            .font(.system(size: 26, weight: .bold))
                        Text("天")
                            .font(AppTheme.Typography.label)
                    }
                    .foregroundStyle(AppTheme.Colors.primary)

                    HStack(spacing: 8) {
                        Button {
                            dismissHolidaySuggestion(holidaySuggestion)
                        } label: {
                            Text("不需要")
                                .font(.system(size: 13, weight: .semibold))
                                .foregroundStyle(AppTheme.Colors.textTertiary)
                                .padding(.horizontal, 10)
                                .frame(height: 28)
                                .background(AppTheme.Colors.surfaceSoft, in: Capsule())
                        }
                        .buttonStyle(.plain)

                        Button {
                            addHolidaySuggestion(holidaySuggestion)
                        } label: {
                            Text("添加")
                                .font(AppTheme.Typography.label)
                                .foregroundStyle(AppTheme.Colors.primary)
                                .padding(.horizontal, 12)
                                .frame(height: 28)
                                .background(AppTheme.Colors.primarySoft, in: Capsule())
                        }
                        .buttonStyle(.plain)
                    }
                }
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
        } else if canUseAnniversary {
            HStack {
                VStack(alignment: .leading, spacing: 4) {
                    Text("倒数日")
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
        } else {
            lockedInlineFeature("纪念日提醒会在会员里继续替你记着。")
                .padding(16)
                .frame(maxWidth: .infinity, alignment: .leading)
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

    private func addHolidaySuggestion(_ suggestion: HolidaySuggestion) {
        let anniversary = Anniversary(
            title: suggestion.title,
            targetDate: suggestion.targetDate,
            note: "智能推荐的下一个节假日倒数日，可自行删除。",
            isPinned: false,
            createdAt: dependencies.dateProvider.now()
        )

        modelContext.insert(anniversary)

        do {
            try modelContext.save()
            preferencesStore.acceptHolidaySuggestion(dayKey: suggestion.dayKey)
            preferencesStore.recordEvent(name: "holiday_suggestion_added", detail: suggestion.dayKey)
            actionErrorMessage = nil
        } catch {
            modelContext.rollback()
            actionErrorMessage = "节假日倒数日没有保存成功：\(error.localizedDescription)"
        }
    }

    private func dismissHolidaySuggestion(_ suggestion: HolidaySuggestion) {
        preferencesStore.dismissHolidaySuggestion(dayKey: suggestion.dayKey)
        preferencesStore.recordEvent(name: "holiday_suggestion_dismissed", detail: suggestion.dayKey)
    }

    private var lockedStateCard: some View {
        VStack(alignment: .leading, spacing: 16) {
            Text("这个功能需要会员")
                .font(AppTheme.Typography.cardTitle)
                .foregroundStyle(AppTheme.Colors.textPrimary)

            Text("想继续每天亲手翻过今天，也把完整日历、纪念日和农历节气一起留在身边，可以从这里继续。")
                .font(AppTheme.Typography.body)
                .foregroundStyle(AppTheme.Colors.textSecondary)

            HStack(spacing: 10) {
                Button {
                    preferencesStore.recordEvent(name: "feature_locked_trigger", detail: "basic_today_tear")
                    router.showMembershipPaywall(source: "today_member_locked")
                } label: {
                    Text("继续把日子留下来")
                        .font(.system(size: 15, weight: .semibold))
                        .foregroundStyle(.white)
                        .frame(maxWidth: .infinity)
                        .frame(height: 52)
                        .background(AppTheme.Colors.primary, in: RoundedRectangle(cornerRadius: AppTheme.Metrics.buttonRadius, style: .continuous))
                }
                .buttonStyle(.plain)

                Button("输入兑换码") {
                    router.showRedeemCode(source: "today_member_locked")
                }
                .font(AppTheme.Typography.label)
                .foregroundStyle(AppTheme.Colors.textSecondary)
            }
        }
        .padding(24)
        .background(AppTheme.Colors.surface, in: RoundedRectangle(cornerRadius: AppTheme.Metrics.mainCardRadius, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: AppTheme.Metrics.mainCardRadius, style: .continuous)
                .stroke(AppTheme.Colors.borderSoft, lineWidth: 1)
        )
        .shadow(color: AppTheme.Colors.shadow.opacity(0.85), radius: 28, x: 0, y: 12)
    }

    private var catchUpLockedCard: some View {
        VStack(alignment: .leading, spacing: 16) {
            Text("补撕会留给会员")
                .font(AppTheme.Typography.cardTitle)
                .foregroundStyle(AppTheme.Colors.textPrimary)

            Text("体验期先保留当天这一页。等你准备好了，会员会把漏掉的那些日子也交还给你。")
                .font(AppTheme.Typography.body)
                .foregroundStyle(AppTheme.Colors.textSecondary)

            Button {
                preferencesStore.recordEvent(name: "feature_locked_trigger", detail: "catch_up_tear")
                router.showMembershipPaywall(source: "today_catch_up_locked")
            } label: {
                Text("把补撕带回来")
                    .font(.system(size: 15, weight: .semibold))
                    .foregroundStyle(.white)
                    .frame(maxWidth: .infinity)
                    .frame(height: 52)
                    .background(AppTheme.Colors.primary, in: RoundedRectangle(cornerRadius: AppTheme.Metrics.buttonRadius, style: .continuous))
            }
            .buttonStyle(.plain)
        }
        .padding(24)
        .background(AppTheme.Colors.surface, in: RoundedRectangle(cornerRadius: AppTheme.Metrics.mainCardRadius, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: AppTheme.Metrics.mainCardRadius, style: .continuous)
                .stroke(AppTheme.Colors.borderSoft, lineWidth: 1)
        )
        .shadow(color: AppTheme.Colors.shadow.opacity(0.85), radius: 28, x: 0, y: 12)
    }

    private func lockedInlineFeature(_ text: String) -> some View {
        HStack(spacing: 8) {
            Image(systemName: "lock.fill")
                .font(.system(size: 12, weight: .medium))
                .foregroundStyle(AppTheme.Colors.textTertiary)

            Text(text)
                .font(AppTheme.Typography.caption)
                .foregroundStyle(AppTheme.Colors.textTertiary)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .contentShape(Rectangle())
        .onTapGesture {
            preferencesStore.recordEvent(name: "feature_locked_trigger", detail: "enhanced_content")
            router.showMembershipPaywall(source: "today_locked_inline")
        }
    }

    private var isCompactHeightDevice: Bool {
        UIScreen.main.bounds.height < 700
    }

    /// iPhone 17 Pro (852pt) 等中等屏幕，介于 SE 和 Pro Max 之间
    private var isMediumHeightDevice: Bool {
        let height = UIScreen.main.bounds.height
        return height >= 700 && height < 896
    }

    private var completedCardHeight: CGFloat {
        if isCompactHeightDevice { return 352 }
        if isMediumHeightDevice { return 400 }
        return 452
    }

    private var completedBotanicalHeight: CGFloat {
        if isCompactHeightDevice { return 172 }
        if isMediumHeightDevice { return 195 }
        return 228
    }

    private var completedBotanicalSize: CGSize {
        if isCompactHeightDevice {
            return CGSize(width: 250, height: 165)
        }
        if isMediumHeightDevice {
            return CGSize(width: 285, height: 190)
        }
        return CGSize(width: 330, height: 220)
    }

    private var completedPrimaryButtonHeight: CGFloat {
        if isCompactHeightDevice { return 50 }
        if isMediumHeightDevice { return 52 }
        return 58
    }

    private var completedTopInset: CGFloat {
        if isCompactHeightDevice { return 10 }
        if isMediumHeightDevice { return 14 }
        return 22
    }

    private var completedBottomInset: CGFloat {
        if isCompactHeightDevice { return 14 }
        if isMediumHeightDevice { return 18 }
        return 24
    }

    private var completedHorizontalInset: CGFloat {
        if isCompactHeightDevice { return 20 }
        if isMediumHeightDevice { return 24 }
        return 28
    }

    private var completedSparkleTopLeadingOffset: CGSize {
        if isCompactHeightDevice {
            return CGSize(width: -110, height: -48)
        }
        if isMediumHeightDevice {
            return CGSize(width: -130, height: -55)
        }
        return CGSize(width: -150, height: -62)
    }

    private var completedSparkleBottomTrailingOffset: CGSize {
        if isCompactHeightDevice {
            return CGSize(width: 96, height: 6)
        }
        if isMediumHeightDevice {
            return CGSize(width: 115, height: 10)
        }
        return CGSize(width: 132, height: 12)
    }

    private var completedStateCard: some View {
        ZStack {
            RoundedRectangle(cornerRadius: AppTheme.Metrics.mainCardRadius, style: .continuous)
                .fill(
                    LinearGradient(
                        colors: [
                            AppTheme.Colors.surface,
                            AppTheme.Colors.surface.opacity(0.96),
                            AppTheme.Colors.surfaceSoft.opacity(0.72)
                        ],
                        startPoint: .top,
                        endPoint: .bottom
                    )
                )

            VStack(spacing: isCompactHeightDevice ? 8 : (isMediumHeightDevice ? 10 : 14)) {
                ZStack {
                    RoundedRectangle(cornerRadius: 40, style: .continuous)
                        .fill(
                            RadialGradient(
                                colors: [
                                    Color(red: 0.89, green: 0.96, blue: 0.91).opacity(0.78),
                                    Color(red: 0.98, green: 0.92, blue: 0.78).opacity(0.42),
                                    .clear
                                ],
                                center: .center,
                                startRadius: 12,
                                endRadius: 160
                            )
                        )
                        .accessibilityHidden(true)

                    Image("CompletionBotanical")
                        .resizable()
                        .scaledToFit()
                        .frame(width: completedBotanicalSize.width, height: completedBotanicalSize.height)
                        .shadow(color: AppTheme.Colors.shadow.opacity(0.10), radius: 18, x: 0, y: 14)
                        .accessibilityHidden(true)

                    completionSparkle
                        .offset(
                            x: completedSparkleTopLeadingOffset.width,
                            y: completedSparkleTopLeadingOffset.height
                        )

                    completionSparkle
                        .offset(
                            x: completedSparkleBottomTrailingOffset.width,
                            y: completedSparkleBottomTrailingOffset.height
                        )
                }
                .frame(maxWidth: .infinity)
                .frame(height: completedBotanicalHeight)
                .padding(.top, completedTopInset)

                completionQuotePanel

                Button {
                    router.selectedTab = .calendar
                } label: {
                    Text("查看日历")
                        .font(.system(size: 17, weight: .semibold))
                        .foregroundStyle(.white)
                        .frame(maxWidth: .infinity)
                        .frame(height: completedPrimaryButtonHeight)
                        .background(
                            AppTheme.Colors.primary,
                            in: RoundedRectangle(cornerRadius: AppTheme.Metrics.buttonRadius, style: .continuous)
                        )
                        .shadow(color: AppTheme.Colors.primary.opacity(0.18), radius: 24, x: 0, y: 14)
                }
                .buttonStyle(.plain)
                .padding(.top, 2)
            }
            .padding(.horizontal, completedHorizontalInset)
            .padding(.bottom, completedBottomInset)
            .frame(maxHeight: .infinity, alignment: .top)
        }
        .frame(maxWidth: .infinity)
        .frame(height: completedCardHeight)
        .clipShape(RoundedRectangle(cornerRadius: AppTheme.Metrics.mainCardRadius, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: AppTheme.Metrics.mainCardRadius, style: .continuous)
                .stroke(AppTheme.Colors.borderSoft, lineWidth: 1)
        )
        .shadow(color: AppTheme.Colors.shadow.opacity(0.95), radius: 32, x: 0, y: 12)
    }

    private var completionSparkle: some View {
        Image(systemName: "sparkle")
            .font(.system(size: 13, weight: .bold))
            .foregroundStyle(Color(red: 0.92, green: 0.67, blue: 0.10))
            .accessibilityHidden(true)
    }

    private var completionQuotePanel: some View {
        ZStack(alignment: .topLeading) {
            RoundedRectangle(cornerRadius: 20, style: .continuous)
                .fill(
                    LinearGradient(
                        colors: [
                            Color(red: 1.0, green: 0.99, blue: 0.96).opacity(0.94),
                            Color(red: 1.0, green: 0.95, blue: 0.84).opacity(0.76)
                        ],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    )
                )
                .overlay {
                    RoundedRectangle(cornerRadius: 20, style: .continuous)
                        .stroke(Color(red: 0.90, green: 0.78, blue: 0.55).opacity(0.52), lineWidth: 1)
                }

            Text("“")
                .font(.system(size: 28, weight: .bold))
                .foregroundStyle(Color(red: 0.93, green: 0.67, blue: 0.11))
                .offset(x: 14, y: 11)

            Text("”")
                .font(.system(size: 28, weight: .bold))
                .foregroundStyle(Color(red: 0.93, green: 0.67, blue: 0.11))
                .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .bottomTrailing)
                .padding(.trailing, 18)
                .padding(.bottom, 8)

            VStack(alignment: .leading, spacing: 6) {
                Text("今日一句")
                    .font(.system(size: 13, weight: .bold))
                    .foregroundStyle(AppTheme.Colors.textTertiary)

                Text(dayContent.quote.text)
                    .font(.system(size: 14, weight: .bold))
                    .foregroundStyle(AppTheme.Colors.textSecondary)
                    .lineSpacing(2)
                    .lineLimit(2)
                    .minimumScaleFactor(0.9)
            }
            .padding(.leading, 40)
            .padding(.trailing, 28)
            .padding(.vertical, 14)
        }
        .frame(maxWidth: .infinity)
        .frame(height: isCompactHeightDevice ? 72 : (isMediumHeightDevice ? 76 : 82))
    }

    private var completedRewardContent: some View {
        VStack(alignment: .leading, spacing: 10) {
            anniversaryPanel
            almanacPanel
        }
        .padding(.top, -4)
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
        if canUseEnhancedDateContent {
            return "\(dayContent.lunarText.replacingOccurrences(of: "农历 ", with: "")) · \(dayContent.specialMoment.title)"
        }

        return "这一页先保留基础日期，完整内容会慢一点回来"
    }

    private func countdownNumber(from headline: String) -> String {
        let digits = headline.filter(\.isNumber)
        return digits.isEmpty ? "--" : digits
    }

    private var tearGesture: some Gesture {
        DragGesture(minimumDistance: 8)
            .onChanged { value in
                guard tearFlowSnapshot.canTear, isTearAnimating == false, tearPhase != .committing else {
                    return
                }

                tearPhase = .dragging
                dragTranslation = value.translation

                if hasPlayedThresholdFeedback == false, isPastTearThreshold(value.translation) {
                    hasPlayedThresholdFeedback = true
                    playTearThresholdFeedback()
                }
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
        translation.height > 58 && tearProgress(for: translation) >= 0.38
    }

    private func tearProgress(for translation: CGSize) -> Double {
        let downwardPull = max(0, translation.height)
        let horizontalAssist = max(0, abs(translation.width) - 20) * 0.05
        return min(1, (downwardPull + horizontalAssist) / 150)
    }

    private func performTearCompletion() {
        guard isTearAnimating == false else {
            return
        }

        guard canUseTodayTear else {
            preferencesStore.recordEvent(name: "feature_locked_trigger", detail: "basic_today_tear")
            router.showMembershipPaywall(source: "today_tap_locked")
            return
        }

        if tearFlowSnapshot.status == .catchUp, canUseCatchUpTear == false {
            preferencesStore.recordEvent(name: "feature_locked_trigger", detail: "catch_up_tear")
            router.showMembershipPaywall(source: "today_catch_up_locked")
            return
        }

        withAnimation(.easeOut(duration: reduceMotion ? 0.12 : 0.26)) {
            actionErrorMessage = nil
            tearPhase = .committing
            isTearAnimating = true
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

    private func showCompletionFeedback(for _: TearCompletion) {
        DispatchQueue.main.asyncAfter(deadline: .now() + (reduceMotion ? 0.12 : 0.42)) {
            withAnimation(.spring(response: 0.34, dampingFraction: 0.80)) {
                tearPhase = .settling
                isTearAnimating = false
                dragTranslation = .zero
                hasPlayedThresholdFeedback = false
            }

            DispatchQueue.main.asyncAfter(deadline: .now() + 0.12) {
                tearPhase = .idle
            }
        }
    }

    private func resetDrag() {
        withAnimation(.spring(response: 0.28, dampingFraction: 0.78)) {
            tearPhase = .settling
            dragTranslation = .zero
            hasPlayedThresholdFeedback = false
        }

        DispatchQueue.main.asyncAfter(deadline: .now() + 0.16) {
            if isTearAnimating == false {
                tearPhase = .idle
            }
        }
    }

    private func playTearThresholdFeedback() {
        guard preferencesStore.soundAndHapticsEnabled else {
            return
        }

        let generator = UIImpactFeedbackGenerator(style: .light)
        generator.prepare()
        generator.impactOccurred(intensity: 0.72)
    }

    private func playTearFeedback(isCompletingToday: Bool) {
        guard preferencesStore.soundAndHapticsEnabled else {
            return
        }

        let generator = UIImpactFeedbackGenerator(style: isCompletingToday ? .medium : .light)
        generator.prepare()
        generator.impactOccurred()
        AudioServicesPlaySystemSound(1104)
    }
}
