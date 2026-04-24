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

    private var dayContent: DayContent {
        dependencies.dayContentService.makeContent(for: snapshot.currentDate)
    }

    private var firstPendingDate: Date? {
        guard snapshot.pendingTearCount > 0 else {
            return nil
        }

        return calendar.date(byAdding: .day, value: -(snapshot.pendingTearCount - 1), to: snapshot.currentDate)
    }

    private var featuredAnniversary: FeaturedAnniversary? {
        dependencies.featuredAnniversaryService.selectFeaturedAnniversary(
            from: anniversaries,
            on: snapshot.currentDate
        )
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

            foldedCorner
                .padding(.trailing, 34)
                .padding(.top, 14)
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

}
