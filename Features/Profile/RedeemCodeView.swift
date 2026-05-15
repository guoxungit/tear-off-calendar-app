import SwiftUI

struct RedeemCodeView: View {
    @Environment(\.dismiss) private var dismiss
    @EnvironmentObject private var dependencies: AppDependencies
    @EnvironmentObject private var router: AppRouter
    @EnvironmentObject private var preferencesStore: AppPreferencesStore

    let source: String

    @State private var code = ""
    @State private var isSubmitting = false
    @State private var errorMessage: String?
    @State private var successMessage: String?

    var body: some View {
        NavigationStack {
            AppScaffold {
                AppSectionHeader(
                    "兑换码",
                    subtitle: "如果你手里有一张通行券，就在这里把完整日历带回来。"
                ) {
                    AppBadge("会员入口", tone: .info)
                }

                AppSurfaceCard(background: AppTheme.Colors.card) {
                    VStack(alignment: .leading, spacing: 14) {
                        Text("输入兑换码")
                            .font(AppTheme.Typography.sectionTitle)
                            .foregroundStyle(AppTheme.Colors.textTertiary)

                        TextField("例如：WELCOME-365", text: $code)
                            .textInputAutocapitalization(.characters)
                            .autocorrectionDisabled()
                            .font(AppTheme.Typography.bodyMedium)
                            .foregroundStyle(AppTheme.Colors.textPrimary)
                            .padding(.horizontal, 16)
                            .frame(height: 54)
                            .background(AppTheme.Colors.surfaceSoft, in: RoundedRectangle(cornerRadius: 18, style: .continuous))
                            .overlay(
                                RoundedRectangle(cornerRadius: 18, style: .continuous)
                                    .stroke(AppTheme.Colors.borderSoft, lineWidth: 1)
                            )

                        if let successMessage {
                            messageCard(successMessage, color: AppTheme.Colors.success)
                        } else if let errorMessage {
                            messageCard(errorMessage, color: AppTheme.Colors.warning)
                        }

                        Button {
                            Task {
                                await submitCode()
                            }
                        } label: {
                            Text(isSubmitting ? "正在确认..." : "带回完整日历")
                                .font(.system(size: 15, weight: .semibold))
                                .foregroundStyle(.white)
                                .frame(maxWidth: .infinity)
                                .frame(height: 52)
                                .background(AppTheme.Colors.primary, in: RoundedRectangle(cornerRadius: AppTheme.Metrics.buttonRadius, style: .continuous))
                        }
                        .buttonStyle(.plain)
                        .disabled(isSubmitting)

                        Button("没有兑换码？看看会员") {
                            router.showMembershipPaywall(source: "redeem_code_fallback")
                        }
                        .font(AppTheme.Typography.label)
                        .foregroundStyle(AppTheme.Colors.textSecondary)
                        .disabled(isSubmitting)
                    }
                }

                #if DEBUG
                debugCodesCard
                #endif
            }
            .navigationBarTitleDisplayMode(.inline)
            .onAppear {
                preferencesStore.recordEvent(name: "redeem_code_entry_click", detail: source)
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

    private func messageCard(_ text: String, color: Color) -> some View {
        Text(text)
            .font(AppTheme.Typography.caption)
            .foregroundStyle(color)
            .padding(14)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(color.opacity(0.08), in: RoundedRectangle(cornerRadius: 16, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: 16, style: .continuous)
                    .stroke(color.opacity(0.16), lineWidth: 1)
            )
    }

    private func submitCode() async {
        guard isSubmitting == false else {
            return
        }

        isSubmitting = true
        errorMessage = nil
        successMessage = nil
        preferencesStore.recordEvent(name: "redeem_code_submit", detail: source)
        defer { isSubmitting = false }

        do {
            let result = try await dependencies.redeemCodeService.redeem(
                code: code,
                now: dependencies.dateProvider.now()
            )
            preferencesStore.updateMembershipEntitlement(result.entitlement)
            preferencesStore.recordEvent(name: "redeem_code_success", detail: "redeemed")
            successMessage = "兑换完成，完整日历会陪你到 \(AppDateFormatting.yearMonthDay.string(from: result.entitlement.expireAt ?? dependencies.dateProvider.now()))。"
        } catch let error as RedeemCodeError {
            preferencesStore.recordEvent(name: "redeem_code_fail", detail: error.localizedDescription)
            errorMessage = error.errorDescription ?? RedeemCodeError.unknown.errorDescription
        } catch {
            preferencesStore.recordEvent(name: "redeem_code_fail", detail: error.localizedDescription)
            errorMessage = RedeemCodeError.unknown.errorDescription
        }
    }

    #if DEBUG
    private var debugCodesCard: some View {
        AppSurfaceCard(background: AppTheme.Colors.surfaceSoft, padding: 18, shadowOpacity: 0) {
            VStack(alignment: .leading, spacing: 8) {
                Text("本地测试码")
                    .font(AppTheme.Typography.sectionTitle)
                    .foregroundStyle(AppTheme.Colors.textTertiary)

                Text("成功：`WELCOME-365`、`SPRING-GIFT`、`MONTH-30`")
                    .font(AppTheme.Typography.caption)
                    .foregroundStyle(AppTheme.Colors.textSecondary)

                Text("错误：`USED-CODE`、`EXPIRED-CODE`、`NETWORK-ERROR`")
                    .font(AppTheme.Typography.caption)
                    .foregroundStyle(AppTheme.Colors.textSecondary)
            }
        }
    }
    #endif
}
