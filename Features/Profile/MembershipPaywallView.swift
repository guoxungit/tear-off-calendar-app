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
        "不限天数使用每日撕页",
        "解锁补撕、月视图和年视图",
        "解锁农历、节气、传统节日、简版黄历",
        "解锁纪念日 / 倒数日管理",
        "解锁全部主题外观和后续高级功能"
    ]

    var body: some View {
        NavigationStack {
            AppScaffold {
                VStack(alignment: .leading, spacing: 18) {
                    AppBadge("会员中心", tone: .brand)

                    Text("开通会员，解锁完整可撕日历")
                        .font(AppTheme.Typography.pageTitle)
                        .foregroundStyle(AppTheme.Colors.textPrimary)

                    Text("每天撕一页，把日子过得更有仪式感。")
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
                        Text("会员权益")
                            .font(AppTheme.Typography.sectionTitle)
                            .foregroundStyle(AppTheme.Colors.textTertiary)

                        ForEach(benefits, id: \.self) { benefit in
                            HStack(alignment: .top, spacing: 10) {
                                Image(systemName: "checkmark.circle.fill")
                                    .font(.system(size: 16, weight: .medium))
                                    .foregroundStyle(AppTheme.Colors.primary)

                                Text(benefit)
                                    .font(AppTheme.Typography.body)
                                    .foregroundStyle(AppTheme.Colors.textPrimary)
                            }
                        }
                    }

                    VStack(spacing: 10) {
                        planCard(
                            plan: .monthly,
                            title: "月会员",
                            price: monthlyPriceText,
                            subtitle: "灵活体验"
                        )
                        planCard(
                            plan: .yearly,
                            title: "年会员",
                            price: yearlyPriceText,
                            subtitle: "推荐，约 ¥4.16 / 月",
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

                    HStack {
                        Button("已有兑换码？立即兑换") {
                            router.showRedeemCode(source: "paywall_\(source)")
                        }
                        .font(AppTheme.Typography.label)
                        .foregroundStyle(AppTheme.Colors.primary)

                        Spacer()

                        Button("恢复购买") {
                            Task {
                                await restorePurchases()
                            }
                        }
                        .font(AppTheme.Typography.label)
                        .foregroundStyle(AppTheme.Colors.textSecondary)
                        .disabled(isSubmitting)
                    }

                    Text("入口来源：\(source)")
                        .font(AppTheme.Typography.caption)
                        .foregroundStyle(AppTheme.Colors.textTertiary)

                    VStack(alignment: .leading, spacing: 6) {
                        Text("自动续费说明")
                            .font(AppTheme.Typography.sectionTitle)
                            .foregroundStyle(AppTheme.Colors.textTertiary)

                        Text("订阅将在到期前自动续费，可在系统订阅设置中随时关闭。继续即代表你同意会员服务条款与隐私说明。")
                            .font(AppTheme.Typography.caption)
                            .foregroundStyle(AppTheme.Colors.textSecondary)
                            .lineSpacing(3)
                    }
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
                        .font(.system(size: 18, weight: .bold))
                        .foregroundStyle(AppTheme.Colors.textPrimary)

                    Text(subtitle)
                        .font(AppTheme.Typography.caption)
                        .foregroundStyle(AppTheme.Colors.textTertiary)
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
            .background(AppTheme.Colors.surface, in: RoundedRectangle(cornerRadius: 20, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: 20, style: .continuous)
                    .stroke(isSelected ? AppTheme.Colors.primary : AppTheme.Colors.borderSoft, lineWidth: 1.5)
            )
        }
        .buttonStyle(.plain)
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
            hintMessage = "会员已开通，完整功能已解锁。"
        } else {
            preferencesStore.recordEvent(name: "membership_purchase_fail", detail: selectedPlan.rawValue)
            hintMessage = membershipStore.lastErrorMessage ?? "开通失败，请稍后重试。"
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
            hintMessage = "已恢复会员权益。"
        } else {
            hintMessage = membershipStore.lastErrorMessage ?? "没有可恢复的会员记录。"
        }
    }
}
