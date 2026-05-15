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
            now: dependencies.currentDate,
            accessService: dependencies.membershipAccessService
        )
    }

    private var hasFullAccess: Bool {
        dependencies.membershipAccessService.hasFullAccess(snapshot: membershipSnapshot)
    }

    var body: some View {
        NavigationStack {
            AppScaffold {
                AppSectionHeader(
                    "外观主题",
                    subtitle: "每一本都不只是换颜色，也是在换今天这页的纸感、角标和气氛。"
                ) {
                    AppBadge(hasFullAccess ? "全部可用" : "部分未打开", tone: hasFullAccess ? .success : .warning)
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
        let theme = BookVisualTheme.make(for: book)

        return Button {
            selectTheme(book)
        } label: {
            HStack(spacing: 14) {
                bookPreview(book, theme: theme, isCurrent: isCurrent)

                VStack(alignment: .leading, spacing: 6) {
                    HStack(spacing: 8) {
                        Text(book.title)
                            .font(.system(size: 16, weight: .semibold))
                            .foregroundStyle(AppTheme.Colors.textPrimary)

                        if isCurrent {
                            AppBadge("当前使用", tone: .brand)
                        } else if canUse == false {
                            AppBadge("等待会员", tone: .warning)
                        }
                    }

                    Text(book.subtitle)
                        .font(AppTheme.Typography.caption)
                        .foregroundStyle(AppTheme.Colors.textSecondary)
                        .fixedSize(horizontal: false, vertical: true)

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

    private func bookPreview(_ book: CalendarBook, theme: BookVisualTheme, isCurrent: Bool) -> some View {
        let accent = theme.accent
        let themeKey = DefaultBookSeed.seed(for: book.slug)?.themeKey ?? "classic-paper"

        return ZStack(alignment: .topTrailing) {
            RoundedRectangle(cornerRadius: 22, style: .continuous)
                .fill(theme.headerGradient)
                .overlay(
                    RoundedRectangle(cornerRadius: 22, style: .continuous)
                        .stroke(isCurrent ? accent.opacity(0.45) : AppTheme.Colors.borderSoft, lineWidth: 1)
                )

            TornCorner(size: 24, color: theme.secondaryAccent.opacity(0.42))
                .padding(1)

            previewContent(themeKey: themeKey, theme: theme)
                .padding(12)
                .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        }
        .frame(width: 72, height: 92)
    }

    @ViewBuilder
    private func previewContent(themeKey: String, theme: BookVisualTheme) -> some View {
        switch themeKey {
        case "summer-garden":
            VStack(alignment: .leading, spacing: 7) {
                HStack(spacing: 6) {
                    Image(systemName: "cloud.fill")
                        .font(.system(size: 9, weight: .semibold))
                        .foregroundStyle(theme.accent.opacity(0.78))

                    Text("盛夏")
                        .font(.system(size: 8, weight: .medium))
                        .foregroundStyle(theme.accent.opacity(0.82))
                }

                Text("25")
                    .font(.system(size: 28, weight: .bold))
                    .foregroundStyle(theme.ink)

                HStack(spacing: 5) {
                    ForEach(0..<4, id: \.self) { index in
                        Capsule(style: .continuous)
                            .fill(index == 1 ? theme.accent : theme.secondaryAccent.opacity(0.75))
                            .frame(width: index == 1 ? 10 : 6, height: 6)
                    }
                }

                RoundedRectangle(cornerRadius: 4, style: .continuous)
                    .fill(theme.accent.opacity(0.18))
                    .frame(width: 34, height: 9)
            }

        case "comic-notebook":
            VStack(alignment: .leading, spacing: 6) {
                Text("25")
                    .font(.system(size: 28, weight: .black))
                    .foregroundStyle(theme.ink)

                Rectangle()
                    .fill(theme.ink.opacity(0.18))
                    .frame(width: 30, height: 1)

                HStack(spacing: 4) {
                    ForEach(0..<5, id: \.self) { index in
                        Circle()
                            .stroke(theme.ink.opacity(index == 2 ? 0.9 : 0.25), lineWidth: 1)
                            .frame(width: 6, height: 6)
                    }
                }

                Text("漫画页")
                    .font(.system(size: 8, weight: .medium))
                    .foregroundStyle(theme.ink.opacity(0.74))
            }

        case "seasonal-reward":
            VStack(alignment: .leading, spacing: 7) {
                HStack(spacing: 5) {
                    Image(systemName: "sparkles")
                        .font(.system(size: 8, weight: .semibold))
                        .foregroundStyle(theme.accent)

                    Text("限定")
                        .font(.system(size: 8, weight: .semibold))
                        .foregroundStyle(theme.accent)
                }

                RoundedRectangle(cornerRadius: 10, style: .continuous)
                    .fill(theme.accent.opacity(0.16))
                    .frame(width: 38, height: 18)
                    .overlay {
                        Text("90")
                            .font(.system(size: 12, weight: .bold))
                            .foregroundStyle(theme.accent)
                    }

                HStack(spacing: 4) {
                    ForEach(0..<3, id: \.self) { _ in
                        RoundedRectangle(cornerRadius: 2, style: .continuous)
                            .fill(theme.secondaryAccent)
                            .frame(width: 10, height: 10)
                    }
                }

                Text("四时")
                    .font(.system(size: 9, weight: .medium))
                    .foregroundStyle(theme.ink.opacity(0.74))
            }

        default:
            VStack(alignment: .leading, spacing: 8) {
                Text("25")
                    .font(.system(size: 30, weight: .bold))
                    .foregroundStyle(theme.ink)

                HStack(spacing: 6) {
                    ForEach(0..<4, id: \.self) { index in
                        Circle()
                            .fill(index == 2 ? theme.accent : theme.secondaryAccent.opacity(0.72))
                            .frame(width: 6, height: 6)
                    }
                }

                RoundedRectangle(cornerRadius: 2, style: .continuous)
                    .fill(theme.accent.opacity(0.92))
                    .frame(width: 20, height: 4)
            }
        }
    }

    private func selectTheme(_ book: CalendarBook) {
        guard let state else {
            actionMessage = "主题还没准备好，稍后再试一次。"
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
            actionMessage = "已经换成 \(book.title)。"
            preferencesStore.recordEvent(name: "theme_selected", detail: book.slug)
        } catch let error as ThemeAppearanceError {
            preferencesStore.recordEvent(name: "feature_locked_trigger", detail: "appearance_theme")
            actionMessage = error.errorDescription
            router.showMembershipPaywall(source: "theme_center_locked")
        } catch {
            modelContext.rollback()
            actionMessage = "这次没有换成功：\(error.localizedDescription)"
        }
    }
}
