import SwiftData
import SwiftUI

struct AnniversaryCenterView: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var modelContext
    @EnvironmentObject private var dependencies: AppDependencies
    @EnvironmentObject private var preferencesStore: AppPreferencesStore
    @EnvironmentObject private var router: AppRouter

    @Query(sort: \Anniversary.targetDate) private var anniversaries: [Anniversary]

    @State private var editorDraft = AnniversaryDraft()
    @State private var editingAnniversary: Anniversary?
    @State private var isShowingEditor = false
    @State private var isShowingTextAssistant = false
    @State private var actionErrorMessage: String?
    @State private var pendingDeleteAnniversary: Anniversary?

    private let calendar = Calendar.appGregorian

    private var currentDate: Date {
        calendar.startOfDay(for: dependencies.currentDate)
    }

    private var membershipSnapshot: MembershipAccessSnapshot {
        preferencesStore.currentMembershipSnapshot(
            now: currentDate,
            accessService: dependencies.membershipAccessService
        )
    }

    private var canUseAnniversary: Bool {
        dependencies.membershipAccessService.canUseAnniversary(snapshot: membershipSnapshot)
    }

    var body: some View {
        NavigationStack {
            AppScaffold {
                AppSectionHeader(
                    "纪念日",
                    subtitle: anniversaries.isEmpty
                        ? "先写下一个值得等的日子。"
                        : "先保留最重要的几件事，日历会替你持续提醒。"
                ) {
                    AppBadge("\(anniversaries.count) 个", tone: .muted, icon: "calendar")
                }

                if let actionErrorMessage {
                    errorBanner(actionErrorMessage)
                }

                if canUseAnniversary == false {
                    lockedState
                } else if anniversaries.isEmpty {
                    emptyState
                } else {
                    VStack(spacing: 10) {
                        ForEach(anniversaries) { anniversary in
                            anniversaryCard(anniversary)
                        }
                    }
                }
            }
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                if canUseAnniversary {
                    ToolbarItemGroup(placement: .topBarLeading) {
                        Button {
                            isShowingTextAssistant = true
                        } label: {
                            HStack(spacing: 4) {
                                Image(systemName: "face.smiling")
                                Text("助手")
                            }
                        }
                        .font(.subheadline.weight(.semibold))

                        Button("新增") {
                            editorDraft = AnniversaryDraft(targetDate: dependencies.dateProvider.now())
                            editingAnniversary = nil
                            isShowingEditor = true
                        }
                        .font(.subheadline.weight(.semibold))
                    }
                }

                ToolbarItem(placement: .topBarTrailing) {
                    Button("关闭") {
                        dismiss()
                    }
                    .font(.subheadline.weight(.semibold))
                }
            }
            .sheet(isPresented: $isShowingEditor) {
                anniversaryEditorSheet
            }
            .sheet(isPresented: $isShowingTextAssistant) {
                TextAssistantSheet()
            }
            .alert(
                "删除纪念日？",
                isPresented: Binding(
                    get: { pendingDeleteAnniversary != nil },
                    set: { isPresented in
                        if isPresented == false {
                            pendingDeleteAnniversary = nil
                        }
                    }
                )
            ) {
                Button("取消", role: .cancel) {
                    pendingDeleteAnniversary = nil
                }

                Button("删除", role: .destructive) {
                    if let pendingDeleteAnniversary {
                        deleteAnniversary(pendingDeleteAnniversary)
                    }
                    pendingDeleteAnniversary = nil
                }
            } message: {
                Text("删除后不会再出现在今日页和日历中。")
            }
        }
    }

    private var emptyState: some View {
        AppSurfaceCard {
            Text("把重要日期先收进来，今天页会自动显示最近的倒数日。")
                .font(.subheadline)
                .foregroundStyle(AppTheme.Colors.secondaryText)
        }
    }

    private var lockedState: some View {
        AppSurfaceCard {
            VStack(alignment: .leading, spacing: 14) {
                AppBadge("会员功能", tone: .warning, icon: "lock.fill")

                Text("开通会员后管理纪念日")
                    .font(AppTheme.Typography.cardTitle)
                    .foregroundStyle(AppTheme.Colors.textPrimary)

                Text("纪念日会出现在今日页和日历里，也可以交给小日历助手本地处理。")
                    .font(AppTheme.Typography.bodyMedium)
                    .foregroundStyle(AppTheme.Colors.textSecondary)

                Button {
                    router.showMembershipPaywall(source: "anniversary_center_locked")
                } label: {
                    Text("开通会员")
                        .font(.system(size: 15, weight: .semibold))
                        .foregroundStyle(.white)
                        .frame(maxWidth: .infinity)
                        .frame(height: 46)
                        .background(AppTheme.Colors.primary, in: RoundedRectangle(cornerRadius: AppTheme.Metrics.buttonRadius, style: .continuous))
                }
                .buttonStyle(.plain)
            }
        }
    }

    private func anniversaryCard(_ anniversary: Anniversary) -> some View {
        let delta = dayDelta(to: anniversary.targetDate)

        return AppSurfaceCard(background: AppTheme.Colors.card, padding: 16) {
            HStack(alignment: .top, spacing: 14) {
                Image(systemName: anniversary.isPinned ? "pin.fill" : "calendar")
                    .font(.system(size: 16, weight: .semibold))
                    .foregroundStyle(AppTheme.Colors.primary)
                    .frame(width: 30, height: 30)
                    .background(AppTheme.Colors.primary.opacity(0.10), in: Circle())

                VStack(alignment: .leading, spacing: 6) {
                    Text(anniversary.title)
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(AppTheme.Colors.ink)

                    Text(AppDateFormatting.yearMonthDay.string(from: anniversary.targetDate))
                        .font(.caption)
                        .foregroundStyle(AppTheme.Colors.secondaryText)
                }

                Spacer(minLength: 12)

                VStack(alignment: .trailing, spacing: 8) {
                    Text(delta >= 0 ? "还有 \(delta) 天" : "已过去 \(abs(delta)) 天")
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(AppTheme.Colors.secondaryText)

                    Menu {
                        Button("编辑") {
                            openEditor(for: anniversary)
                        }

                        Button("删除", role: .destructive) {
                            pendingDeleteAnniversary = anniversary
                        }
                    } label: {
                        Image(systemName: "ellipsis.circle")
                            .font(.system(size: 18, weight: .medium))
                            .foregroundStyle(AppTheme.Colors.secondaryText)
                            .frame(width: 32, height: 32)
                            .contentShape(Rectangle())
                    }
                    .menuStyle(.borderlessButton)
                }
            }
        }
        .contentShape(Rectangle())
        .onTapGesture {
            openEditor(for: anniversary)
        }
        .accessibilityElement(children: .combine)
        .accessibilityLabel(Text("\(anniversary.title)，\(AppDateFormatting.yearMonthDay.string(from: anniversary.targetDate))"))
        .accessibilityAddTraits(.isButton)
        .accessibilityHint(Text("双击进入编辑页面"))
    }

    private func openEditor(for anniversary: Anniversary) {
        guard canUseAnniversary else {
            actionErrorMessage = "纪念日管理需要会员权限。"
            router.showMembershipPaywall(source: "anniversary_center_edit_locked")
            return
        }

        editorDraft = AnniversaryDraft(from: anniversary)
        editingAnniversary = anniversary
        isShowingEditor = true
    }

    private var anniversaryEditorSheet: some View {
        NavigationStack {
            AppScaffold {
                VStack(spacing: 14) {
                    TextField("纪念日标题", text: $editorDraft.title)
                        .textFieldStyle(.roundedBorder)

                    DatePicker("日期", selection: $editorDraft.targetDate, displayedComponents: .date)
                        .datePickerStyle(.graphical)

                    TextField("备注（可选）", text: $editorDraft.note, axis: .vertical)
                        .textFieldStyle(.roundedBorder)
                }
            }
            .navigationTitle(editingAnniversary == nil ? "新增纪念日" : "编辑纪念日")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button("取消") {
                        isShowingEditor = false
                    }
                }

                ToolbarItem(placement: .topBarTrailing) {
                    Button("保存") {
                        saveDraft()
                    }
                    .disabled(editorDraft.title.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                }
            }
        }
    }

    private func dayDelta(to targetDate: Date) -> Int {
        calendar.dateComponents(
            [.day],
            from: currentDate,
            to: calendar.startOfDay(for: targetDate)
        ).day ?? 0
    }

    private func deleteAnniversary(_ anniversary: Anniversary) {
        guard canUseAnniversary else {
            actionErrorMessage = "纪念日管理需要会员权限。"
            router.showMembershipPaywall(source: "anniversary_center_delete_locked")
            return
        }

        modelContext.delete(anniversary)

        do {
            try modelContext.save()
            actionErrorMessage = nil
        } catch {
            modelContext.rollback()
            actionErrorMessage = "这次没有删掉：\(error.localizedDescription)"
        }
    }

    private func saveDraft() {
        guard canUseAnniversary else {
            actionErrorMessage = "纪念日管理需要会员权限。"
            router.showMembershipPaywall(source: "anniversary_center_save_locked")
            isShowingEditor = false
            return
        }

        let trimmedTitle = editorDraft.title.trimmingCharacters(in: .whitespacesAndNewlines)
        let note = editorDraft.note.isEmpty ? nil : editorDraft.note
        let addedEventTitle: String?

        if let editingAnniversary {
            editingAnniversary.title = trimmedTitle
            editingAnniversary.targetDate = editorDraft.targetDate
            editingAnniversary.note = note
            addedEventTitle = nil
        } else {
            let anniversary = Anniversary(
                title: trimmedTitle,
                targetDate: editorDraft.targetDate,
                note: note
            )
            modelContext.insert(anniversary)
            addedEventTitle = anniversary.title
        }

        do {
            try modelContext.save()
            if let addedEventTitle {
                preferencesStore.recordEvent(name: "anniversary_added", detail: addedEventTitle)
            }
            actionErrorMessage = nil
            isShowingEditor = false
        } catch {
            modelContext.rollback()
            actionErrorMessage = "这次没有保存好：\(error.localizedDescription)"
        }
    }

    private func errorBanner(_ message: String) -> some View {
        Text(message)
            .font(.footnote.weight(.semibold))
            .foregroundStyle(AppTheme.Colors.ink)
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(.horizontal, 14)
            .padding(.vertical, 12)
            .background(AppTheme.Colors.card, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
            .overlay(alignment: .leading) {
                Rectangle()
                    .fill(AppTheme.Colors.error)
                    .frame(width: 4)
                    .clipShape(RoundedRectangle(cornerRadius: 4, style: .continuous))
            }
    }
}

private struct AnniversaryDraft {
    var title: String = ""
    var targetDate: Date
    var note: String = ""

    init(targetDate: Date = .now) {
        self.targetDate = targetDate
    }

    init(from anniversary: Anniversary) {
        self.title = anniversary.title
        self.targetDate = anniversary.targetDate
        self.note = anniversary.note ?? ""
    }
}
