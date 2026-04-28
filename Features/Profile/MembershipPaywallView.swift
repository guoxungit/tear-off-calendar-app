import SwiftUI

struct MembershipPaywallView: View {
    @Environment(\.dismiss) private var dismiss
    @EnvironmentObject private var dependencies: AppDependencies
    @EnvironmentObject private var router: AppRouter
    @EnvironmentObject private var membershipStore: MembershipStore
    @EnvironmentObject private var preferencesStore: AppPreferencesStore

    let source: String

    @State private var selectedPlan: MembershipPlan = .yearly
    @State private var hintMessage: String?
    @State private var isSubmitting = false

    private let benefits = [
        MembershipBenefit(
            icon: "hands.sparkles",
            title: "把断掉的日子也补回来",
            body: "不断签也能继续补撕，不会因为忙了几天就失去这本日历的连续感。"
        ),
        MembershipBenefit(
            icon: "calendar.badge.clock",
            title: "把每天的信息看完整",
            body: "完整保留农历、节气、节假日和日历浏览，不只剩下一张孤零零的日期页。"
        ),
        MembershipBenefit(
            icon: "swatchpalette",
            title: "把日历换成你更想留住的样子",
            body: "全部主题外观都能切换，纪念日和提醒也会一起留在你的日常里。"
        )
    ]

    var body: some View {
        NavigationStack {
            AppScaffold {
                VStack(alignment: .leading, spacing: 18) {
                    AppBadge("会员中心", tone: .brand)

                    Text("把每天都过成一页值得留下的日历。")
                        .font(AppTheme.Typography.pageTitle)
                        .foregroundStyle(AppTheme.Colors.textPrimary)

                    Text("会员不只是多几个功能，而是把补撕、完整农历节气和全部主题外观一起还给你。")
                        .font(AppTheme.Typography.pageSubtitle)
                        .foregroundStyle(AppTheme.Colors.textTertiary)

                    if let hintMessage {
                        Text(hintMessage)
                            .font(AppTheme.Typography.caption)
                            .foregroundStyle(AppTheme.Colors.textSecondary)
                            .padding(14)
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .background(AppTheme.Colors.surfaceSoft, in: RoundedRectangle(cornerRadius: 18, style: .continuous))
                    }

                    VStack(alignment: .leading, spacing: 12) {
                        Text("你会得到的完整体验")
                            .font(AppTheme.Typography.sectionTitle)
                            .foregroundStyle(AppTheme.Colors.textTertiary)

                        ForEach(benefits, id: \.title) { benefit in
                            benefitCard(benefit)
                        }
                    }

                    VStack(spacing: 10) {
                        planCard(
                            plan: .monthly,
                            title: "月会员",
                            price: monthlyPriceText,
                            subtitle: "先按月继续用，适合短期体验"
                        )
                        planCard(
                            plan: .yearly,
                            title: "年会员",
                            price: yearlyPriceText,
                            subtitle: "把一年四季都留在这本日历里",
                            highlight: true
                        )
                    }

                    Button {
                        Task {
                            await purchaseSelectedPlan()
                        }
                    } label: {
                        Text(isSubmitting ? "处理中..." : (selectedPlan == .monthly ? "开通月会员" : "开通年会员"))
                            .font(.system(size: 15, weight: .semibold))
                            .foregroundStyle(.white)
                            .frame(maxWidth: .infinity)
                            .frame(height: 52)
                            .background(AppTheme.Colors.primary, in: RoundedRectangle(cornerRadius: AppTheme.Metrics.buttonRadius, style: .continuous))
                    }
                    .buttonStyle(.plain)
                    .disabled(isSubmitting)

                    HStack(spacing: 16) {
                        Button("输入兑换码") {
                            router.showRedeemCode(source: "paywall_\(source)")
                        }
                        .font(.system(size: 12, weight: .medium))
                        .foregroundStyle(AppTheme.Colors.textTertiary)

                        Spacer()

                        Button("恢复购买") {
                            Task {
                                await restorePurchases()
                            }
                        }
                        .font(.system(size: 12, weight: .medium))
                        .foregroundStyle(AppTheme.Colors.textTertiary)
                        .disabled(isSubmitting)
                    }
                    .padding(.horizontal, 4)

                    Text("会员支持自动续费，可在系统订阅设置中随时关闭。继续即代表你同意会员服务条款与隐私说明。")
                        .font(AppTheme.Typography.caption)
                        .foregroundStyle(AppTheme.Colors.textTertiary)
                        .lineSpacing(3)
                }

                Color.clear.frame(height: 12)
            }
            .navigationBarTitleDisplayMode(.inline)
            .onAppear {
                preferencesStore.recordEvent(name: "paywall_view", detail: source)
                if membershipStore.productsByPlan.isEmpty {
                    Task {
                        await membershipStore.prepare()
                    }
                }
            }
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("关闭") {
                        dismiss()
                    }
                    .font(.system(size: 15, weight: .semibold))
                }
            }
        }
    }

    private func planCard(
        plan: MembershipPlan,
        title: String,
        price: String,
        subtitle: String,
        highlight: Bool = false
    ) -> some View {
        let isSelected = selectedPlan == plan
        let isRecommended = highlight

        return Button {
            selectedPlan = plan
        } label: {
            HStack {
                VStack(alignment: .leading, spacing: 4) {
                    HStack(spacing: 6) {
                        Text(title)
                            .font(.system(size: 16, weight: .semibold))
                            .foregroundStyle(AppTheme.Colors.textPrimary)

                        if highlight {
                            AppBadge("推荐", tone: .warning)
                        }
                    }

                    Text(price)
                        .font(.system(size: isRecommended ? 20 : 18, weight: .bold))
                        .foregroundStyle(isRecommended ? AppTheme.Colors.primary : AppTheme.Colors.textPrimary)

                    Text(subtitle)
                        .font(AppTheme.Typography.caption)
                        .foregroundStyle(isRecommended ? AppTheme.Colors.textSecondary : AppTheme.Colors.textTertiary)
                }

                Spacer()

                Circle()
                    .stroke(isSelected ? AppTheme.Colors.primary : AppTheme.Colors.borderSoft, lineWidth: 2)
                    .frame(width: 22, height: 22)
                    .overlay {
                        if isSelected {
                            Circle()
                                .fill(AppTheme.Colors.primary)
                                .frame(width: 10, height: 10)
                        }
                    }
            }
            .padding(18)
            .background(planCardBackground(isRecommended: isRecommended, isSelected: isSelected), in: RoundedRectangle(cornerRadius: 20, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: 20, style: .continuous)
                    .stroke(planCardBorderColor(isRecommended: isRecommended, isSelected: isSelected), lineWidth: isRecommended ? 1.8 : 1.2)
            )
            .shadow(
                color: isRecommended ? AppTheme.Colors.primary.opacity(isSelected ? 0.12 : 0.08) : .clear,
                radius: isRecommended ? 18 : 0,
                x: 0,
                y: isRecommended ? 10 : 0
            )
        }
        .buttonStyle(.plain)
    }

    private func planCardBackground(isRecommended: Bool, isSelected: Bool) -> some ShapeStyle {
        if isRecommended {
            return AnyShapeStyle(
                LinearGradient(
                    colors: [
                        AppTheme.Colors.primarySoft.opacity(isSelected ? 1 : 0.82),
                        AppTheme.Colors.surface
                    ],
                    startPoint: .topLeading,
                    endPoint: .bottomTrailing
                )
            )
        }

        return AnyShapeStyle(AppTheme.Colors.surface)
    }

    private func planCardBorderColor(isRecommended: Bool, isSelected: Bool) -> Color {
        if isSelected {
            return AppTheme.Colors.primary
        }

        if isRecommended {
            return AppTheme.Colors.primary.opacity(0.28)
        }

        return AppTheme.Colors.borderSoft
    }

    private func benefitCard(_ benefit: MembershipBenefit) -> some View {
        HStack(alignment: .top, spacing: 12) {
            Circle()
                .fill(AppTheme.Colors.primarySoft)
                .frame(width: 34, height: 34)
                .overlay {
                    Image(systemName: benefit.icon)
                        .font(.system(size: 15, weight: .semibold))
                        .foregroundStyle(AppTheme.Colors.primary)
                }

            VStack(alignment: .leading, spacing: 4) {
                Text(benefit.title)
                    .font(.system(size: 15, weight: .semibold))
                    .foregroundStyle(AppTheme.Colors.textPrimary)

                Text(benefit.body)
                    .font(AppTheme.Typography.caption)
                    .foregroundStyle(AppTheme.Colors.textSecondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
        .padding(16)
        .background(AppTheme.Colors.surfaceSoft, in: RoundedRectangle(cornerRadius: 20, style: .continuous))
    }

    private var monthlyPriceText: String {
        "\(membershipStore.displayPrice(for: .monthly, fallback: "¥4.9")) / 月"
    }

    private var yearlyPriceText: String {
        "\(membershipStore.displayPrice(for: .yearly, fallback: "¥49.9")) / 年"
    }

    private func purchaseSelectedPlan() async {
        guard isSubmitting == false else {
            return
        }

        isSubmitting = true
        defer { isSubmitting = false }

        let eventName = selectedPlan == .monthly ? "paywall_click_monthly" : "paywall_click_yearly"
        preferencesStore.recordEvent(name: eventName, detail: source)

        let purchased = await membershipStore.purchase(
            plan: selectedPlan,
            now: dependencies.dateProvider.now(),
            preferencesStore: preferencesStore
        )

        if purchased {
            preferencesStore.recordEvent(name: "membership_purchase_success", detail: selectedPlan.rawValue)
            hintMessage = "这本日历已经完整交还给你了。"
        } else {
            preferencesStore.recordEvent(name: "membership_purchase_fail", detail: selectedPlan.rawValue)
            hintMessage = membershipStore.lastErrorMessage ?? "这次没有顺利打开，稍后再试一次。"
        }
    }

    private func restorePurchases() async {
        guard isSubmitting == false else {
            return
        }

        isSubmitting = true
        defer { isSubmitting = false }

        preferencesStore.recordEvent(name: "restore_purchase_click", detail: source)

        let restored = await membershipStore.restorePurchases(
            now: dependencies.dateProvider.now(),
            preferencesStore: preferencesStore
        )

        if restored {
            preferencesStore.recordEvent(name: "restore_purchase_success", detail: source)
            hintMessage = "之前留下的会员权益已经回来了。"
        } else {
            hintMessage = membershipStore.lastErrorMessage ?? "暂时还没有找到可带回来的会员记录。"
        }
    }
}

private struct MembershipBenefit {
    let icon: String
    let title: String
    let body: String
}
