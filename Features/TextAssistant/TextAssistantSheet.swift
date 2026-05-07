import SwiftData
import SwiftUI

struct TextAssistantSheet: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var modelContext
    @EnvironmentObject private var dependencies: AppDependencies
    @EnvironmentObject private var preferencesStore: AppPreferencesStore
    @EnvironmentObject private var router: AppRouter

    @FocusState private var isInputFocused: Bool

    @State private var commandText = ""
    @State private var parsedCommand: ParsedTextAssistantCommand?
    @State private var result: TextAssistantExecutionResult?
    @State private var pendingAction: TextAssistantPendingAction?
    @State private var errorMessage: String?

    private let parser = TextAssistantIntentParser()
    private let executor = TextAssistantExecutor()

    var body: some View {
        NavigationStack {
            AppScaffold {
                VStack(alignment: .leading, spacing: 16) {
                    headerCard

                    if canUseTextAssistant {
                        inputCard

                        if let result {
                            resultCard(result)
                        }

                        if let parsedCommand {
                            parsedCommandCard(parsedCommand)
                        }

                        if let errorMessage {
                            errorCard(errorMessage)
                        }

                        sampleCommands
                    } else {
                        lockedCard
                    }
                }
            }
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("关闭") {
                        dismiss()
                    }
                    .font(AppTheme.Typography.bodyMedium)
                }
            }
        }
        .presentationDetents([.large])
        .presentationDragIndicator(.visible)
        .presentationBackground(AppTheme.Colors.background)
        .onAppear {
            isInputFocused = canUseTextAssistant
        }
    }

    private var membershipSnapshot: MembershipAccessSnapshot {
        preferencesStore.currentMembershipSnapshot(
            now: dependencies.currentDate,
            accessService: dependencies.membershipAccessService
        )
    }

    private var canUseTextAssistant: Bool {
        dependencies.membershipAccessService.canUseTextAssistant(snapshot: membershipSnapshot)
    }

    private var headerCard: some View {
        AppSurfaceCard(background: AppTheme.Colors.surface, padding: 18, shadowOpacity: 0.5, shadowRadius: 18, shadowYOffset: 8) {
            VStack(alignment: .leading, spacing: 8) {
                HStack {
                    AppBadge("文字助手", tone: .info, icon: "sparkles")
                    Spacer()
                    AppBadge("本地解析", tone: .muted)
                }

                Text("小日历助手")
                    .font(.system(size: 24, weight: .semibold))
                    .foregroundStyle(AppTheme.Colors.textPrimary)

                Text("输入一句中文，我会在本地帮你添加纪念日、删除纪念日、查询星期或节假日。")
                    .font(AppTheme.Typography.caption)
                    .foregroundStyle(AppTheme.Colors.textSecondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
    }

    private var lockedCard: some View {
        AppSurfaceCard(background: AppTheme.Colors.surface, padding: 18, shadowOpacity: 0.45, shadowRadius: 16, shadowYOffset: 8) {
            VStack(alignment: .leading, spacing: 14) {
                AppBadge("会员功能", tone: .warning, icon: "lock.fill")

                Text("开通会员后使用小日历助手")
                    .font(AppTheme.Typography.cardTitle)
                    .foregroundStyle(AppTheme.Colors.textPrimary)

                Text("助手会在本地帮你添加、查询和删除纪念日，也能识别节假日倒数日。")
                    .font(AppTheme.Typography.bodyMedium)
                    .foregroundStyle(AppTheme.Colors.textSecondary)
                    .fixedSize(horizontal: false, vertical: true)

                Button {
                    router.showMembershipPaywall(source: "text_assistant_locked")
                } label: {
                    Text("开通会员")
                        .font(AppTheme.Typography.bodyMedium)
                        .foregroundStyle(.white)
                        .frame(maxWidth: .infinity)
                        .frame(height: 48)
                        .background(AppTheme.Colors.primary, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
                }
                .buttonStyle(.plain)
            }
        }
    }

    private var inputCard: some View {
        AppSurfaceCard(background: AppTheme.Colors.surface, padding: 14, shadowOpacity: 0.35, shadowRadius: 14, shadowYOffset: 6) {
            VStack(alignment: .leading, spacing: 12) {
                TextField("例如：帮我添加 6月27日 结婚纪念日", text: $commandText)
                    .font(AppTheme.Typography.body)
                    .foregroundStyle(AppTheme.Colors.textPrimary)
                    .lineLimit(1)
                    .focused($isInputFocused)
                    .submitLabel(.send)
                    .onSubmit(sendCommand)

                HStack(spacing: 10) {
                    Button("清空") {
                        reset()
                    }
                    .font(AppTheme.Typography.label)
                    .foregroundStyle(AppTheme.Colors.textSecondary)
                    .frame(height: 38)
                    .padding(.horizontal, 14)
                    .background(AppTheme.Colors.surfaceSoft, in: Capsule())
                    .buttonStyle(.plain)

                    Spacer()

                    Button {
                        sendCommand()
                    } label: {
                        Text("发送")
                            .font(AppTheme.Typography.bodyMedium)
                            .foregroundStyle(.white)
                            .frame(height: 42)
                            .padding(.horizontal, 24)
                            .background(
                                AppTheme.Colors.primary,
                                in: RoundedRectangle(cornerRadius: 16, style: .continuous)
                            )
                    }
                    .disabled(commandText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                    .opacity(commandText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty ? 0.45 : 1)
                    .buttonStyle(.plain)
                }
            }
        }
    }

    private func parsedCommandCard(_ command: ParsedTextAssistantCommand) -> some View {
        AppSurfaceCard(background: AppTheme.Colors.surfaceSoft, padding: 16, shadowOpacity: 0.18, shadowRadius: 10, shadowYOffset: 4) {
            VStack(alignment: .leading, spacing: 10) {
                Text("已识别")
                    .font(AppTheme.Typography.sectionTitle)
                    .foregroundStyle(AppTheme.Colors.textTertiary)

                HStack(spacing: 8) {
                    AppBadge(command.kind.displayName, tone: .brand)

                    if command.requiresConfirmation {
                        AppBadge("需要确认", tone: .warning)
                    }
                }

                VStack(alignment: .leading, spacing: 6) {
                    if let title = command.title {
                        assistantInfoRow(title: "名称", value: title)
                    }

                    if let date = command.date {
                        assistantInfoRow(title: "日期", value: AppDateFormatting.yearMonthDay.string(from: date))
                    }
                }
            }
        }
    }

    private func resultCard(_ result: TextAssistantExecutionResult) -> some View {
        AppSurfaceCard(background: AppTheme.Colors.surface, padding: 18, shadowOpacity: 0.45, shadowRadius: 16, shadowYOffset: 8) {
            VStack(alignment: .leading, spacing: 14) {
                switch result {
                case let .message(title, message):
                    resultHeader(title: title, icon: "checkmark.circle.fill", tone: .success)
                    Text(message)
                        .font(AppTheme.Typography.bodyMedium)
                        .foregroundStyle(AppTheme.Colors.textSecondary)
                        .fixedSize(horizontal: false, vertical: true)

                case let .needsConfirmation(title, message, action):
                    resultHeader(title: title, icon: "questionmark.circle.fill", tone: .warning)
                    Text(message)
                        .font(AppTheme.Typography.bodyMedium)
                        .foregroundStyle(AppTheme.Colors.textSecondary)
                        .fixedSize(horizontal: false, vertical: true)

                    confirmationContent(for: action)
                }
            }
        }
    }

    private func resultHeader(title: String, icon: String, tone: AppBadge.Tone) -> some View {
        HStack(spacing: 8) {
            Image(systemName: icon)
                .font(.system(size: 18, weight: .semibold))
            Text(title)
                .font(AppTheme.Typography.cardTitle)
        }
        .foregroundStyle(tone.foreground)
    }

    @ViewBuilder
    private func confirmationContent(for action: TextAssistantPendingAction) -> some View {
        switch action {
        case .addAnniversary, .deleteAnniversary, .deleteAllAnniversaries:
            HStack(spacing: 10) {
                Button("取消") {
                    pendingAction = nil
                    result = nil
                }
                .font(AppTheme.Typography.bodyMedium)
                .foregroundStyle(AppTheme.Colors.textSecondary)
                .frame(maxWidth: .infinity)
                .frame(height: 46)
                .background(AppTheme.Colors.surfaceSoft, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
                .buttonStyle(.plain)

                Button("确认") {
                    confirm(action)
                }
                .font(AppTheme.Typography.bodyMedium)
                .foregroundStyle(.white)
                .frame(maxWidth: .infinity)
                .frame(height: 46)
                .background(AppTheme.Colors.primary, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
                .buttonStyle(.plain)
            }

        case let .chooseAnniversaryToDelete(matches):
            VStack(spacing: 8) {
                ForEach(matches) { match in
                    Button {
                        confirm(.deleteAnniversary(match: match))
                    } label: {
                        HStack {
                            VStack(alignment: .leading, spacing: 4) {
                                Text(match.title)
                                    .font(AppTheme.Typography.bodyMedium)
                                    .foregroundStyle(AppTheme.Colors.textPrimary)
                                Text(AppDateFormatting.yearMonthDay.string(from: match.targetDate))
                                    .font(AppTheme.Typography.caption)
                                    .foregroundStyle(AppTheme.Colors.textTertiary)
                            }

                            Spacer()

                            Text("删除")
                                .font(AppTheme.Typography.label)
                                .foregroundStyle(AppTheme.Colors.danger)
                        }
                        .padding(12)
                        .background(AppTheme.Colors.surfaceSoft, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
                    }
                    .buttonStyle(.plain)
                }
            }
        }
    }

    private func errorCard(_ message: String) -> some View {
        AppSurfaceCard(background: AppTheme.Colors.surface, padding: 14, shadowOpacity: 0.25, shadowRadius: 10, shadowYOffset: 4) {
            HStack(alignment: .top, spacing: 10) {
                Image(systemName: "exclamationmark.triangle.fill")
                    .font(.system(size: 16, weight: .semibold))
                    .foregroundStyle(AppTheme.Colors.danger)

                Text(message)
                    .font(AppTheme.Typography.bodyMedium)
                    .foregroundStyle(AppTheme.Colors.textSecondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
    }

    private var sampleCommands: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("可以这样说")
                .font(AppTheme.Typography.sectionTitle)
                .foregroundStyle(AppTheme.Colors.textTertiary)

            FlowLayout(spacing: 8, rowSpacing: 8) {
                ForEach(sampleTexts, id: \.self) { sample in
                    Button(sample) {
                        sendCommand(sample)
                    }
                    .font(AppTheme.Typography.label)
                    .foregroundStyle(AppTheme.Colors.textSecondary)
                    .padding(.horizontal, 12)
                    .frame(height: 30)
                    .background(AppTheme.Colors.surface, in: Capsule())
                    .buttonStyle(.plain)
                }
            }
        }
    }

    private func assistantInfoRow(title: String, value: String) -> some View {
        HStack(spacing: 8) {
            Text(title)
                .font(AppTheme.Typography.label)
                .foregroundStyle(AppTheme.Colors.textTertiary)
                .frame(width: 38, alignment: .leading)

            Text(value)
                .font(AppTheme.Typography.caption)
                .foregroundStyle(AppTheme.Colors.textSecondary)
        }
    }

    private func sendCommand() {
        sendCommand(commandText)
    }

    private func sendCommand(_ text: String) {
        guard canUseTextAssistant else {
            isInputFocused = false
            router.showMembershipPaywall(source: "text_assistant_send")
            return
        }

        commandText = text
        isInputFocused = false

        do {
            let command = try parser.parse(text, referenceDate: dependencies.currentDate)
            let executionResult = try executor.execute(command, modelContext: modelContext)
            parsedCommand = command
            result = executionResult
            errorMessage = nil

            if case let .needsConfirmation(_, _, action) = executionResult {
                pendingAction = action
            } else {
                pendingAction = nil
            }
        } catch {
            parsedCommand = nil
            result = nil
            pendingAction = nil
            errorMessage = error.localizedDescription
        }
    }

    private func confirm(_ action: TextAssistantPendingAction) {
        do {
            result = try executor.confirm(action, modelContext: modelContext)
            pendingAction = nil
            errorMessage = nil
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    private func reset() {
        commandText = ""
        parsedCommand = nil
        result = nil
        pendingAction = nil
        errorMessage = nil
        isInputFocused = true
    }

    private let sampleTexts = [
        "添加端午节纪念日",
        "帮我添加 6月27日 结婚纪念日",
        "查询全部纪念日",
        "删除全部纪念日",
        "删除 6月27日 婚礼",
        "6月27日是什么日子",
        "最近有什么纪念日",
        "2026年6月27日是星期几",
        "国庆放几天"
    ]
}

private struct FlowLayout: Layout {
    var spacing: CGFloat = 8
    var rowSpacing: CGFloat = 8

    func sizeThatFits(
        proposal: ProposedViewSize,
        subviews: Subviews,
        cache: inout ()
    ) -> CGSize {
        let width = proposal.width ?? 0
        let rows = rows(in: width, subviews: subviews)
        let height = rows.reduce(CGFloat.zero) { partial, row in
            partial + row.height
        } + CGFloat(max(0, rows.count - 1)) * rowSpacing
        return CGSize(width: width, height: height)
    }

    func placeSubviews(
        in bounds: CGRect,
        proposal: ProposedViewSize,
        subviews: Subviews,
        cache: inout ()
    ) {
        var origin = bounds.origin

        for row in rows(in: bounds.width, subviews: subviews) {
            origin.x = bounds.minX

            for item in row.items {
                let size = item.size
                item.subview.place(
                    at: origin,
                    proposal: ProposedViewSize(size)
                )
                origin.x += size.width + spacing
            }

            origin.y += row.height + rowSpacing
        }
    }

    private func rows(in width: CGFloat, subviews: Subviews) -> [FlowLayoutRow] {
        var rows: [FlowLayoutRow] = []
        var currentItems: [FlowLayoutItem] = []
        var currentWidth: CGFloat = 0
        var currentHeight: CGFloat = 0

        for subview in subviews {
            let size = subview.sizeThatFits(.unspecified)
            let proposedWidth = currentItems.isEmpty ? size.width : currentWidth + spacing + size.width

            if proposedWidth > width, currentItems.isEmpty == false {
                rows.append(FlowLayoutRow(items: currentItems, height: currentHeight))
                currentItems = [FlowLayoutItem(subview: subview, size: size)]
                currentWidth = size.width
                currentHeight = size.height
            } else {
                currentItems.append(FlowLayoutItem(subview: subview, size: size))
                currentWidth = proposedWidth
                currentHeight = max(currentHeight, size.height)
            }
        }

        if currentItems.isEmpty == false {
            rows.append(FlowLayoutRow(items: currentItems, height: currentHeight))
        }

        return rows
    }
}

private struct FlowLayoutRow {
    let items: [FlowLayoutItem]
    let height: CGFloat
}

private struct FlowLayoutItem {
    let subview: LayoutSubview
    let size: CGSize
}
