import SwiftData
import SwiftUI

struct AnniversaryCenterView: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var modelContext
    @EnvironmentObject private var preferencesStore: AppPreferencesStore

    @Query(sort: \Anniversary.targetDate) private var anniversaries: [Anniversary]

    @State private var editorDraft = AnniversaryDraft()
    @State private var editingAnniversary: Anniversary?
    @State private var isShowingEditor = false

    private let calendar = Calendar.appGregorian

    var body: some View {
        NavigationStack {
            AppScaffold {
                AppSectionHeader(
                    "纪念日",
                    subtitle: anniversaries.isEmpty
                        ? "还没有添加纪念日。"
                        : "先保留最重要的几件事，日历会替你持续提醒。"
                ) {
                    AppBadge("\(anniversaries.count) 个", tone: .muted, icon: "calendar")
                }

                if anniversaries.isEmpty {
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
                ToolbarItem(placement: .topBarLeading) {
                    Button("新增") {
                        editorDraft = AnniversaryDraft()
                        editingAnniversary = nil
                        isShowingEditor = true
                    }
                    .font(.subheadline.weight(.semibold))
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
        }
    }

    private var emptyState: some View {
        AppSurfaceCard {
            Text("把重要日期先收进来，今天页会自动显示最近的主倒数日。")
                .font(.subheadline)
                .foregroundStyle(AppTheme.Colors.secondaryText)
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
                            editorDraft = AnniversaryDraft(from: anniversary)
                            editingAnniversary = anniversary
                            isShowingEditor = true
                        }

                        Button("删除", role: .destructive) {
                            modelContext.delete(anniversary)
                            try? modelContext.save()
                        }
                    } label: {
                        Image(systemName: "ellipsis.circle")
                            .font(.system(size: 18, weight: .medium))
                            .foregroundStyle(AppTheme.Colors.secondaryText)
                    }
                }
            }
        }
    }

    private var anniversaryEditorSheet: some View {
        NavigationStack {
            AppScaffold {
                VStack(spacing: 14) {
                    TextField("纪念日标题", text: $editorDraft.title)
                        .textFieldStyle(.roundedBorder)

                    DatePicker("日期", selection: $editorDraft.targetDate, displayedComponents: .date)
                        .datePickerStyle(.graphical)

                    Toggle("设为主倒数日", isOn: $editorDraft.isPinned)
                        .tint(AppTheme.Colors.primary)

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
            from: calendar.startOfDay(for: .now),
            to: calendar.startOfDay(for: targetDate)
        ).day ?? 0
    }

    private func saveDraft() {
        if editorDraft.isPinned {
            anniversaries.filter { $0.id != editingAnniversary?.id }.forEach { $0.isPinned = false }
        }

        if let editingAnniversary {
            editingAnniversary.title = editorDraft.title.trimmingCharacters(in: .whitespacesAndNewlines)
            editingAnniversary.targetDate = editorDraft.targetDate
            editingAnniversary.note = editorDraft.note.isEmpty ? nil : editorDraft.note
            editingAnniversary.isPinned = editorDraft.isPinned
        } else {
            let anniversary = Anniversary(
                title: editorDraft.title.trimmingCharacters(in: .whitespacesAndNewlines),
                targetDate: editorDraft.targetDate,
                note: editorDraft.note.isEmpty ? nil : editorDraft.note,
                isPinned: editorDraft.isPinned
            )
            modelContext.insert(anniversary)
            preferencesStore.recordEvent(name: "anniversary_added", detail: anniversary.title)
        }

        try? modelContext.save()
        isShowingEditor = false
    }
}

private struct AnniversaryDraft {
    var title: String = ""
    var targetDate: Date = .now
    var note: String = ""
    var isPinned: Bool = false

    init() {}

    init(from anniversary: Anniversary) {
        self.title = anniversary.title
        self.targetDate = anniversary.targetDate
        self.note = anniversary.note ?? ""
        self.isPinned = anniversary.isPinned
    }
}
