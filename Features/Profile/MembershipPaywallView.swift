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
        MembershipBenefit(icon: "checkmark", title: "补撕漏掉的日子"),
        MembershipBenefit(icon: "checkmark", title: "完整日历、农历、节假日"),
        MembershipBenefit(icon: "checkmark", title: "每日一句和随机表情包留存"),
        MembershipBenefit(icon: "checkmark", title: "自定义个性图标"),
        MembershipBenefit(icon: "checkmark", title: "纪念日和提醒")
    ]

    var body: some View {
        NavigationStack {
            ZStack {
                AppTheme.Colors.background
                    .ignoresSafeArea()

                ScrollView {
                    VStack(alignment: .leading, spacing: 24) {
                        heroSection
                        benefitsSection
                        plansSection

                        if let hintMessage {
                            hintBanner(hintMessage)
                        }

                        Color.clear.frame(height: 120)
                    }
                    .padding(.horizontal, 24)
                    .padding(.top, 24)
                }
                .scrollIndicators(.hidden)
            }
            .safeAreaInset(edge: .bottom) {
                bottomPurchaseBar
            }
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button {
                        dismiss()
                    } label: {
                        Image(systemName: "xmark")
                            .font(.system(size: 13, weight: .semibold))
                            .foregroundStyle(AppTheme.Colors.textSecondary)
                            .frame(width: 34, height: 34)
                            .background(AppTheme.Colors.surface, in: Circle())
                            .overlay(
                                Circle()
                                    .stroke(AppTheme.Colors.borderSoft, lineWidth: 1)
                            )
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel("关闭")
                }
            }
            .onAppear {
                preferencesStore.recordEvent(name: "paywall_view", detail: source)
                if membershipStore.productsByPlan.isEmpty {
                    Task {
                        await membershipStore.prepare()
                    }
                }
            }
        }
    }

    private var heroSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            AppBadge("可撕日历会员", tone: .brand)

            Text("解锁完整日历体验")
                .font(.system(size: 32, weight: .bold))
                .foregroundStyle(AppTheme.Colors.textPrimary)
                .tracking(-0.8)

            Text("补撕、完整日历内容、每日一句、随机表情包留存、个性图标和纪念日提醒，一次打开。")
                .font(.system(size: 16, weight: .regular))
                .foregroundStyle(AppTheme.Colors.textSecondary)
                .lineSpacing(3)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.top, 8)
    }

    private var benefitsSection: some View {
        VStack(alignment: .leading, spacing: 13) {
            ForEach(benefits, id: \.title) { benefit in
                HStack(spacing: 12) {
                    Image(systemName: benefit.icon)
                        .font(.system(size: 12, weight: .bold))
                        .foregroundStyle(.white)
                        .frame(width: 22, height: 22)
                        .background(AppTheme.Colors.primary, in: Circle())

                    Text(benefit.title)
                        .font(.system(size: 16, weight: .medium))
                        .foregroundStyle(AppTheme.Colors.textPrimary)
                }
            }
        }
        .padding(18)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(AppTheme.Colors.surface, in: RoundedRectangle(cornerRadius: 24, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 24, style: .continuous)
                .stroke(AppTheme.Colors.borderSoft, lineWidth: 1)
        )
    }

    private var plansSection: some View {
        VStack(spacing: 12) {
            planOption(
                plan: .yearly,
                title: "年会员",
                price: yearlyPriceText,
                subtitle: "折合约 ¥2.4 / 月",
                badge: "推荐"
            )

            planOption(
                plan: .monthly,
                title: "月会员",
                price: monthlyPriceText,
                subtitle: "按月续费，可随时取消"
            )
        }
    }

    private func planOption(
        plan: MembershipPlan,
        title: String,
        price: String,
        subtitle: String,
        badge: String? = nil
    ) -> some View {
        let isSelected = selectedPlan == plan

        return Button {
            withAnimation(.spring(response: 0.22, dampingFraction: 0.82)) {
                selectedPlan = plan
            }
        } label: {
            HStack(spacing: 14) {
                VStack(alignment: .leading, spacing: 7) {
                    HStack(spacing: 8) {
                        Text(title)
                            .font(.system(size: 17, weight: .semibold))
                            .foregroundStyle(AppTheme.Colors.textPrimary)

                        if let badge {
                            Text(badge)
                                .font(.system(size: 11, weight: .semibold))
                                .foregroundStyle(AppTheme.Colors.primary)
                                .padding(.horizontal, 8)
                                .frame(height: 22)
                                .background(AppTheme.Colors.primarySoft, in: Capsule())
                        }
                    }

                    Text(subtitle)
                        .font(AppTheme.Typography.caption)
                        .foregroundStyle(AppTheme.Colors.textTertiary)
                }

                Spacer()

                VStack(alignment: .trailing, spacing: 8) {
                    Text(price)
                        .font(.system(size: 18, weight: .bold))
                        .foregroundStyle(AppTheme.Colors.textPrimary)

                    selectionMark(isSelected: isSelected)
                }
            }
            .padding(18)
            .background(
                RoundedRectangle(cornerRadius: 24, style: .continuous)
                    .fill(isSelected ? AppTheme.Colors.surface : AppTheme.Colors.surfaceSoft)
            )
            .overlay(
                RoundedRectangle(cornerRadius: 24, style: .continuous)
                    .stroke(isSelected ? AppTheme.Colors.primary : AppTheme.Colors.borderSoft, lineWidth: isSelected ? 2 : 1)
            )
            .shadow(color: AppTheme.Colors.shadow.opacity(isSelected ? 0.7 : 0.18), radius: isSelected ? 22 : 10, x: 0, y: isSelected ? 10 : 4)
        }
        .buttonStyle(.plain)
        .accessibilityLabel("\(title)，\(price)")
    }

    private func selectionMark(isSelected: Bool) -> some View {
        ZStack {
            Circle()
                .stroke(isSelected ? AppTheme.Colors.primary : AppTheme.Colors.textTertiary.opacity(0.35), lineWidth: 2)
                .frame(width: 22, height: 22)

            if isSelected {
                Circle()
                    .fill(AppTheme.Colors.primary)
                    .frame(width: 12, height: 12)
                    .transition(.scale.combined(with: .opacity))
            }
        }
    }

    private var bottomPurchaseBar: some View {
        VStack(spacing: 12) {
            Button {
                Task {
                    await purchaseSelectedPlan()
                }
            } label: {
                HStack(spacing: 8) {
                    if isSubmitting {
                        ProgressView()
                            .tint(.white)
                    }

                    Text(isSubmitting ? "处理中..." : primaryActionTitle)
                        .font(.system(size: 16, weight: .semibold))
                }
                .foregroundStyle(.white)
                .frame(maxWidth: .infinity)
                .frame(height: 54)
                .background(AppTheme.Colors.primary, in: RoundedRectangle(cornerRadius: 20, style: .continuous))
            }
            .buttonStyle(.plain)
            .disabled(isSubmitting)

            HStack(spacing: 18) {
                Button("恢复购买") {
                    Task {
                        await restorePurchases()
                    }
                }
                .disabled(isSubmitting)

                Button("兑换码") {
                    router.showRedeemCode(source: "paywall_\(source)")
                }

                Text("自动续费，可在系统设置取消")
            }
            .font(.system(size: 11, weight: .medium))
            .foregroundStyle(AppTheme.Colors.textTertiary)
        }
        .padding(.horizontal, 24)
        .padding(.top, 14)
        .padding(.bottom, 10)
        .background(.ultraThinMaterial)
    }

    private func hintBanner(_ text: String) -> some View {
        Text(text)
            .font(AppTheme.Typography.caption)
            .foregroundStyle(AppTheme.Colors.textSecondary)
            .padding(14)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(AppTheme.Colors.surface, in: RoundedRectangle(cornerRadius: 18, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: 18, style: .continuous)
                    .stroke(AppTheme.Colors.borderSoft, lineWidth: 1)
            )
    }

    private var primaryActionTitle: String {
        selectedPlan == .monthly ? "继续开通月会员" : "继续开通年会员"
    }

    private var monthlyPriceText: String {
        "\(membershipStore.displayPrice(for: .monthly, fallback: "¥3")) / 月"
    }

    private var yearlyPriceText: String {
        "\(membershipStore.displayPrice(for: .yearly, fallback: "¥28.9")) / 年"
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
            hintMessage = "会员已开通，完整日历体验已解锁。"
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
            hintMessage = "之前的会员权益已恢复。"
        } else {
            hintMessage = membershipStore.lastErrorMessage ?? "暂时没有找到可恢复的会员记录。"
        }
    }
}

private struct MembershipBenefit {
    let icon: String
    let title: String
}
