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
    @State private var presentedAgreement: MembershipAgreement?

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
            .sheet(item: $presentedAgreement) { agreement in
                MembershipAgreementView(agreement: agreement)
                    .presentationDetents([.large])
                    .presentationDragIndicator(.visible)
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

            HStack(spacing: 4) {
                Text("开通即表示同意")

                Button {
                    presentedAgreement = .member
                } label: {
                    Text("《会员协议》")
                        .foregroundStyle(AppTheme.Colors.textSecondary)
                }
                .buttonStyle(.plain)

                Text("和")

                Button {
                    presentedAgreement = .renewal
                } label: {
                    Text("《续费协议》")
                        .foregroundStyle(AppTheme.Colors.textSecondary)
                }
                .buttonStyle(.plain)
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

private enum MembershipAgreement: String, Identifiable {
    case member
    case renewal

    var id: String {
        rawValue
    }

    var title: String {
        switch self {
        case .member:
            return "可撕日历会员协议"
        case .renewal:
            return "可撕日历续费协议"
        }
    }

    var subtitle: String {
        switch self {
        case .member:
            return "适用于可撕日历会员服务"
        case .renewal:
            return "适用于自动续费订阅服务"
        }
    }

    var sections: [MembershipAgreementSection] {
        switch self {
        case .member:
            return [
                MembershipAgreementSection(
                    title: "1. 服务内容",
                    paragraphs: [
                        "可撕日历会员是面向可撕日历 App 用户提供的付费增值服务。开通后，你可以在会员有效期内使用补撕漏掉的日子、完整日历内容、农历与节假日信息、每日一句与随机表情包留存、自定义个性图标、纪念日和提醒等会员功能。",
                        "会员权益可能因版本迭代、系统限制、数据源更新或运营策略调整而发生变化，实际可用权益以 App 内展示为准。"
                    ]
                ),
                MembershipAgreementSection(
                    title: "2. 开通方式与服务期限",
                    paragraphs: [
                        "你可以通过 App 内购买、兑换码或可撕日历认可的其他方式获得会员资格。会员有效期以购买页面、系统订阅页面或兑换结果展示为准。",
                        "会员资格仅供当前用户个人、非商业用途使用，不得转让、出租、出借、共享、出售或以其他方式提供给他人使用。"
                    ]
                ),
                MembershipAgreementSection(
                    title: "3. 费用与退款",
                    paragraphs: [
                        "会员价格、计费周期、优惠信息以购买页面展示和 Apple 支付确认页为准。不同活动、渠道或订阅周期可能对应不同价格。",
                        "会员服务属于数字化增值服务。除法律法规另有规定、Apple 规则要求或可撕日历确认服务存在重大异常外，已生效的会员服务通常不支持因未使用、误操作或个人原因要求退款。通过 Apple 购买的退款请求需按 Apple 的规则处理。"
                    ]
                ),
                MembershipAgreementSection(
                    title: "4. 使用规则",
                    paragraphs: [
                        "你应以合法、正当的方式使用会员服务，不得通过非官方渠道、系统漏洞、恶意退款、作弊工具或其他不当方式获取会员权益。",
                        "如果发现会员权益存在异常获取、滥用、转售、共享或违反法律法规的情况，可撕日历有权在合理范围内限制、暂停或终止相关会员权益。"
                    ]
                ),
                MembershipAgreementSection(
                    title: "5. 服务变更、中断与终止",
                    paragraphs: [
                        "因系统维护、版本更新、第三方服务、设备系统限制、不可抗力或法律政策变化导致会员功能短暂不可用时，可撕日历会尽力降低影响。",
                        "会员到期、你主动取消订阅、兑换资格失效、违反本协议或法律法规要求时，会员服务可能终止。会员终止后，未解锁的会员功能将不再可用，但不影响已依法产生的权利义务。"
                    ]
                ),
                MembershipAgreementSection(
                    title: "6. 协议更新",
                    paragraphs: [
                        "可撕日历可能根据产品功能、收费规则或法律法规变化更新本协议。更新后的协议将在 App 内展示；你继续使用会员服务，视为接受更新后的协议。"
                    ]
                )
            ]
        case .renewal:
            return [
                MembershipAgreementSection(
                    title: "1. 自动续费服务",
                    paragraphs: [
                        "可撕日历续费服务是指你开通连续订阅会员后，在当前订阅周期到期前，由 Apple 根据其订阅规则从你的 Apple ID 付款方式中扣取下一个订阅周期费用，并自动延长会员有效期。",
                        "自动续费服务属于可撕日历会员服务的一部分。本协议与会员协议共同适用；如关于自动续费的约定存在不一致，以本协议为准。"
                    ]
                ),
                MembershipAgreementSection(
                    title: "2. 费用与扣款",
                    paragraphs: [
                        "订阅价格、计费周期和优惠信息以 App 内购买页面及 Apple 支付确认页展示为准。你确认购买后，费用将通过你的 Apple ID 账户收取。",
                        "连续订阅会按月或按年自动续订。Apple 可能在当前订阅期结束前进行扣费或发送扣费提醒，具体时间以 Apple 订阅规则和系统提示为准。"
                    ]
                ),
                MembershipAgreementSection(
                    title: "3. 取消自动续费",
                    paragraphs: [
                        "如需取消自动续费，请在当前订阅周期结束至少 24 小时前关闭订阅：打开 iPhone「设置」- 点击 Apple ID -「订阅」- 选择「可撕日历」- 取消订阅。",
                        "取消成功后，不会影响你已经付费并处于有效期内的会员服务；会员有效期结束后将不再自动续费。"
                    ]
                ),
                MembershipAgreementSection(
                    title: "4. 未及时取消的处理",
                    paragraphs: [
                        "如果你未在订阅周期结束至少 24 小时前取消自动续费，Apple 可能会按其规则完成下一周期扣款。扣款成功后，会员期限将自动延长。",
                        "因未及时取消自动续费产生的扣款，退款需遵循 Apple 的相关规则处理。"
                    ]
                ),
                MembershipAgreementSection(
                    title: "5. 服务变更",
                    paragraphs: [
                        "可撕日历可能根据业务需要调整会员权益、订阅价格或订阅方案。对于已生效的当前订阅周期，通常不受价格调整影响；续订周期的价格以 Apple 订阅确认信息和系统提示为准。"
                    ]
                )
            ]
        }
    }
}

private struct MembershipAgreementSection: Identifiable {
    let title: String
    let paragraphs: [String]

    var id: String {
        title
    }
}

private struct MembershipAgreementView: View {
    @Environment(\.dismiss) private var dismiss

    let agreement: MembershipAgreement

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 18) {
                    VStack(alignment: .leading, spacing: 8) {
                        Text(agreement.subtitle)
                            .font(AppTheme.Typography.caption)
                            .foregroundStyle(AppTheme.Colors.textTertiary)

                        Text("生效日期：2026年5月5日")
                            .font(AppTheme.Typography.caption)
                            .foregroundStyle(AppTheme.Colors.textTertiary)
                    }

                    ForEach(agreement.sections) { section in
                        VStack(alignment: .leading, spacing: 10) {
                            Text(section.title)
                                .font(.system(size: 17, weight: .semibold))
                                .foregroundStyle(AppTheme.Colors.textPrimary)

                            ForEach(section.paragraphs, id: \.self) { paragraph in
                                Text(paragraph)
                                    .font(AppTheme.Typography.body)
                                    .foregroundStyle(AppTheme.Colors.textSecondary)
                                    .lineSpacing(4)
                            }
                        }
                        .padding(18)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .background(AppTheme.Colors.surface, in: RoundedRectangle(cornerRadius: 22, style: .continuous))
                        .overlay(
                            RoundedRectangle(cornerRadius: 22, style: .continuous)
                                .stroke(AppTheme.Colors.borderSoft, lineWidth: 1)
                        )
                    }
                }
                .padding(.horizontal, 20)
                .padding(.top, 18)
                .padding(.bottom, 28)
            }
            .background(AppTheme.Colors.background.ignoresSafeArea())
            .navigationTitle(agreement.title)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("关闭") {
                        dismiss()
                    }
                    .font(.system(size: 14, weight: .semibold))
                }
            }
        }
    }
}
