import SwiftData
import SwiftUI

struct ThemeCenterView: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var modelContext
    @EnvironmentObject private var dependencies: AppDependencies
    @EnvironmentObject private var router: AppRouter
    @EnvironmentObject private var preferencesStore: AppPreferencesStore

    @Query private var states: [UserCalendarState]
    @Query(sort: \CalendarBook.sortOrder) private var books: [CalendarBook]

    @State private var actionMessage: String?

    private var state: UserCalendarState? { states.first }

    private var membershipSnapshot: MembershipAccessSnapshot {
        preferencesStore.currentMembershipSnapshot(
            now: dependencies.dateProvider.now(),
            accessService: dependencies.membershipAccessService
        )
    }

    var body: some View {
        NavigationStack {
            AppScaffold {
                AppSectionHeader(
                    "外观主题",
                    subtitle: "默认主题免费可用，会员可切换全部主题外观。"
                ) {
                    AppBadge(membershipSnapshot.entitlement.isActive ? "会员已解锁" : "部分锁定", tone: membershipSnapshot.entitlement.isActive ? .success : .warning)
                }

                if let actionMessage {
                    Text(actionMessage)
                        .font(AppTheme.Typography.caption)
                        .foregroundStyle(AppTheme.Colors.textSecondary)
                        .padding(14)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .background(AppTheme.Colors.surfaceSoft, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
                }

                VStack(spacing: 12) {
                    ForEach(books) { book in
                        themeRow(book)
                    }
                }
            }
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("关闭") {
                        dismiss()
                    }
                    .font(.subheadline.weight(.semibold))
                }
            }
        }
    }

    private func themeRow(_ book: CalendarBook) -> some View {
        let isCurrent = state?.selectedBookSlug == book.slug
        let canUse = dependencies.themeAppearanceService.canUse(book: book, membershipSnapshot: membershipSnapshot)

        return Button {
            selectTheme(book)
        } label: {
            HStack(spacing: 14) {
                RoundedRectangle(cornerRadius: 18, style: .continuous)
                    .fill(Color(appHex: book.accentHex) ?? AppTheme.Colors.primary)
                    .frame(width: 56, height: 72)
                    .overlay(alignment: .topTrailing) {
                        TornCorner(size: 20, color: AppTheme.Colors.surfaceSoft)
                    }

                VStack(alignment: .leading, spacing: 6) {
                    HStack(spacing: 8) {
                        Text(book.title)
                            .font(.system(size: 16, weight: .semibold))
                            .foregroundStyle(AppTheme.Colors.textPrimary)

                        if isCurrent {
                            AppBadge("当前使用", tone: .brand)
                        } else if canUse == false {
                            AppBadge("会员专属", tone: .warning)
                        }
                    }

                    Text(book.subtitle)
                        .font(AppTheme.Typography.caption)
                        .foregroundStyle(AppTheme.Colors.textSecondary)

                    Text(dependencies.themeAppearanceService.usageStatusTitle(for: book, membershipSnapshot: membershipSnapshot))
                        .font(AppTheme.Typography.label)
                        .foregroundStyle(canUse ? AppTheme.Colors.primary : AppTheme.Colors.textTertiary)
                }

                Spacer()

                Image(systemName: canUse ? "chevron.right" : "lock.fill")
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundStyle(canUse ? AppTheme.Colors.textTertiary : AppTheme.Colors.warning)
            }
            .padding(16)
            .background(AppTheme.Colors.surface, in: RoundedRectangle(cornerRadius: 22, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: 22, style: .continuous)
                    .stroke(isCurrent ? AppTheme.Colors.primary.opacity(0.25) : AppTheme.Colors.borderSoft, lineWidth: 1)
            )
        }
        .buttonStyle(.plain)
    }

    private func selectTheme(_ book: CalendarBook) {
        guard let state else {
            actionMessage = "主题状态初始化失败，请稍后重试。"
            return
        }

        do {
            try dependencies.themeAppearanceService.selectBook(
                book,
                state: state,
                membershipSnapshot: membershipSnapshot,
                now: dependencies.dateProvider.now()
            )
            try modelContext.save()
            actionMessage = "已切换到\(book.title)。"
            preferencesStore.recordEvent(name: "theme_selected", detail: book.slug)
        } catch let error as ThemeAppearanceError {
            preferencesStore.recordEvent(name: "feature_locked_trigger", detail: "appearance_theme")
            actionMessage = error.errorDescription
            router.showMembershipPaywall(source: "theme_center_locked")
        } catch {
            modelContext.rollback()
            actionMessage = "主题切换失败：\(error.localizedDescription)"
        }
    }
}
