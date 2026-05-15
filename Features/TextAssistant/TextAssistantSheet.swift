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
    @State private var suggestions: [String] = []
    @State private var recentCommands: [String] = []
    @State private var suggestionRefreshToken = 0

    private let parser = TextAssistantIntentParser()
    private let executor = TextAssistantExecutor()
    private let contentMaxWidth: CGFloat = 370
    private let suggestionsRecentKey = "TextAssistant.recentCommands"
    private let maxRecentCount = 3
    private let suggestionCount = 5

    var body: some View {
        NavigationStack {
            ZStack {
                assistantBackground

                ScrollView {
                    assistantContent
                }
                .scrollIndicators(.hidden)
            }
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button {
                        dismiss()
                    } label: {
                        Image(systemName: "xmark")
                            .font(.system(size: 15, weight: .medium))
                            .foregroundStyle(AppTheme.Colors.textPrimary)
                            .frame(width: 40, height: 40)
                            .background(.white.opacity(0.82), in: Circle())
                            .overlay(
                                Circle()
                                    .stroke(.white.opacity(0.9), lineWidth: 1)
                            )
                            .shadow(color: .black.opacity(0.08), radius: 18, y: 10)
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel("关闭")
                }
            }
        }
        .presentationDetents([.large])
        .presentationDragIndicator(.visible)
        .presentationBackground(AppTheme.Colors.background)
        .onAppear {
            isInputFocused = canUseTextAssistant
            if suggestions.isEmpty {
                suggestions = pickSuggestions()
            }
            recentCommands = loadRecentCommands()
        }
    }

    private var assistantContent: some View {
        VStack(alignment: .leading, spacing: 22) {
            headerCard

            if canUseTextAssistant {
                VStack(alignment: .leading, spacing: 16) {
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
                }
            } else {
                lockedCard
            }
        }
        .frame(maxWidth: contentMaxWidth)
        .padding(.horizontal, 38)
        .frame(maxWidth: .infinity)
        .padding(.top, 0)
        .padding(.bottom, 38)
    }

    private var assistantBackground: some View {
        ZStack(alignment: .top) {
            Color(red: 0.972, green: 0.966, blue: 0.944)

            Image("TextAssistantBackground")
                .resizable()
                .scaledToFit()
                .frame(maxWidth: .infinity, alignment: .top)
                .frame(height: 430)
                .offset(y: -40)
                .opacity(0.92)

            LinearGradient(
                colors: [
                    .white.opacity(0.42),
                    .white.opacity(0.08),
                    Color(red: 0.972, green: 0.966, blue: 0.944).opacity(0.95)
                ],
                startPoint: .top,
                endPoint: .bottom
            )
            .frame(height: 520)
        }
        .ignoresSafeArea()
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
        Color.clear
        .frame(maxWidth: .infinity)
        .frame(height: 170)
    }

    private var lockedCard: some View {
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
                    .frame(height: 50)
                    .background(AppTheme.Colors.primary, in: RoundedRectangle(cornerRadius: 18, style: .continuous))
            }
            .buttonStyle(.plain)
        }
        .padding(20)
        .background(assistantGlass(cornerRadius: 30))
    }

    private var inputCard: some View {
        VStack(alignment: .leading, spacing: 10) {
            TextField("输入想问或想做的事...", text: $commandText)
                .font(.system(size: 16, weight: .regular))
                .foregroundStyle(AppTheme.Colors.textPrimary)
                .lineLimit(1)
                .focused($isInputFocused)
                .submitLabel(.send)
                .onSubmit(sendCommand)

            HStack(spacing: 10) {
                Button {
                    reset()
                } label: {
                    Text("清空")
                        .font(AppTheme.Typography.label)
                        .foregroundStyle(AppTheme.Colors.textSecondary)
                        .frame(height: 30)
                        .padding(.horizontal, 14)
                        .background(.white.opacity(0.58), in: Capsule())
                        .contentShape(Capsule())
                }
                .buttonStyle(.plain)

                Spacer()

                Button {
                    sendCommand()
                } label: {
                    Image(systemName: "arrow.up")
                        .font(.system(size: 17, weight: .bold))
                        .foregroundStyle(.white)
                        .frame(width: 40, height: 40)
                        .background(
                            LinearGradient(
                                colors: [
                                    AppTheme.Colors.primary.opacity(0.64),
                                    AppTheme.Colors.primary
                                ],
                                startPoint: .topLeading,
                                endPoint: .bottomTrailing
                            ),
                            in: Circle()
                        )
                        .shadow(color: AppTheme.Colors.primary.opacity(0.22), radius: 16, y: 8)
                }
                .disabled(commandText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                .opacity(commandText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty ? 0.45 : 1)
                .buttonStyle(.plain)
                .accessibilityLabel("发送")
            }
        }
        .padding(.horizontal, 22)
        .padding(.vertical, 14)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(assistantGlass(cornerRadius: 22))
    }

    private func parsedCommandCard(_ command: ParsedTextAssistantCommand) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("已识别")
                .font(AppTheme.Typography.sectionTitle)
                .foregroundStyle(AppTheme.Colors.textTertiary)

            HStack(spacing: 8) {
                AppBadge(command.kind.displayName, tone: .brand)

                if command.requiresConfirmation {
                    AppBadge("需要确认", tone: .warning)
                }
            }

            VStack(alignment: .leading, spacing: 8) {
                if let title = command.title {
                    assistantInfoRow(title: "名称", value: title)
                }

                if let date = command.date {
                    assistantInfoRow(title: "日期", value: AppDateFormatting.yearMonthDay.string(from: date))
                }
            }
            .padding(14)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(.white.opacity(0.58), in: RoundedRectangle(cornerRadius: 18, style: .continuous))
        }
        .padding(20)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(assistantGlass(cornerRadius: 30))
    }

    private func resultCard(_ result: TextAssistantExecutionResult) -> some View {
        VStack(alignment: .leading, spacing: 14) {
            switch result {
            case let .message(title, message):
                resultHeader(title: title, icon: "checkmark.circle.fill", tone: .success)
                Text(message)
                    .font(.system(size: 15, weight: .regular))
                    .foregroundStyle(AppTheme.Colors.textSecondary)
                    .fixedSize(horizontal: false, vertical: true)

            case let .needsConfirmation(title, message, action):
                resultHeader(title: title, icon: "questionmark.circle.fill", tone: .warning)
                Text(message)
                    .font(.system(size: 15, weight: .regular))
                    .foregroundStyle(AppTheme.Colors.textSecondary)
                    .fixedSize(horizontal: false, vertical: true)

                confirmationContent(for: action)
            }
        }
        .padding(20)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(assistantGlass(cornerRadius: 30))
    }

    private func resultHeader(title: String, icon: String, tone: AppBadge.Tone) -> some View {
        HStack(spacing: 10) {
            Image(systemName: icon)
                .font(.system(size: 18, weight: .semibold))
                .foregroundStyle(tone.foreground)

            Text(title)
                .font(.system(size: 20, weight: .semibold))
                .foregroundStyle(AppTheme.Colors.textPrimary)
        }
    }

    @ViewBuilder
    private func confirmationContent(for action: TextAssistantPendingAction) -> some View {
        switch action {
        case .addAnniversary, .deleteAnniversary, .deleteAllAnniversaries,
             .editAnniversaryDate, .editAnniversaryTitle, .pinAnniversary, .unpinAnniversary:
            HStack(spacing: 10) {
                Button {
                    pendingAction = nil
                    result = nil
                } label: {
                    Text("取消")
                        .font(.system(size: 16, weight: .semibold))
                        .foregroundStyle(AppTheme.Colors.textSecondary)
                        .frame(maxWidth: .infinity)
                        .frame(height: 40)
                        .background(.white.opacity(0.62), in: RoundedRectangle(cornerRadius: 16, style: .continuous))
                        .contentShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
                }
                .buttonStyle(.plain)

                Button {
                    confirm(action)
                } label: {
                    Text("确认")
                        .font(.system(size: 16, weight: .semibold))
                        .foregroundStyle(.white)
                        .frame(maxWidth: .infinity)
                        .frame(height: 40)
                        .background(AppTheme.Colors.primary, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
                        .contentShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
                }
                .buttonStyle(.plain)
            }

        case let .chooseAnniversaryToDelete(matches):
            VStack(spacing: 8) {
                ForEach(matches) { match in
                    Button {
                        prepareConfirmation(.deleteAnniversary(match: match))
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
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .background(.white.opacity(0.62), in: RoundedRectangle(cornerRadius: 14, style: .continuous))
                        .contentShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
                    }
                    .buttonStyle(.plain)
                }
            }

        case let .chooseAnniversaryToEdit(matches, editKind):
            VStack(spacing: 8) {
                ForEach(matches) { match in
                    Button {
                        let specificAction: TextAssistantPendingAction
                        switch editKind {
                        case let .date(newDate):
                            specificAction = .editAnniversaryDate(match: match, newDate: newDate)
                        case let .title(newTitle):
                            specificAction = .editAnniversaryTitle(match: match, newTitle: newTitle)
                        case .pin:
                            specificAction = .pinAnniversary(match: match)
                        case .unpin:
                            specificAction = .unpinAnniversary(match: match)
                        }
                        prepareConfirmation(specificAction)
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
                            Text("选择")
                                .font(AppTheme.Typography.label)
                                .foregroundStyle(AppTheme.Colors.primary)
                        }
                        .padding(12)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .background(.white.opacity(0.62), in: RoundedRectangle(cornerRadius: 14, style: .continuous))
                        .contentShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
                    }
                    .buttonStyle(.plain)
                }
            }
        }
    }

    private func errorCard(_ message: String) -> some View {
        HStack(alignment: .top, spacing: 10) {
            Image(systemName: "exclamationmark.triangle.fill")
                .font(.system(size: 16, weight: .semibold))
                .foregroundStyle(AppTheme.Colors.danger)

            Text(message)
                .font(AppTheme.Typography.bodyMedium)
                .foregroundStyle(AppTheme.Colors.textSecondary)
                .fixedSize(horizontal: false, vertical: true)
        }
        .padding(16)
        .background(assistantGlass(cornerRadius: 22))
    }

    private var sampleCommands: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack(alignment: .center, spacing: 8) {
                Text("你可以这样问")
                    .font(.system(size: 15, weight: .medium))
                    .foregroundStyle(AppTheme.Colors.textSecondary)

                Spacer()

                Button {
                    refreshSuggestions()
                } label: {
                    HStack(spacing: 4) {
                        Image(systemName: "arrow.triangle.2.circlepath")
                            .font(.system(size: 12, weight: .medium))
                        Text("换一批")
                            .font(.system(size: 13, weight: .regular))
                    }
                    .foregroundStyle(AppTheme.Colors.textTertiary)
                    .padding(.horizontal, 10)
                    .frame(height: 28)
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
            }

            FlowLayout(spacing: 8, rowSpacing: 8) {
                ForEach(suggestions, id: \.self) { sample in
                    SuggestionChip(text: sample) {
                        sendCommand(sample)
                    }
                }
            }
            .id(suggestionRefreshToken)
            .transition(.opacity)
            .animation(.easeInOut(duration: 0.22), value: suggestionRefreshToken)

            if recentCommands.isEmpty == false {
                recentSection
                    .padding(.top, 4)
            }
        }
    }

    private var recentSection: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("最近使用")
                .font(.system(size: 12, weight: .regular))
                .foregroundStyle(AppTheme.Colors.textTertiary)

            VStack(alignment: .leading, spacing: 6) {
                ForEach(recentCommands, id: \.self) { command in
                    Button {
                        sendCommand(command)
                    } label: {
                        HStack(spacing: 6) {
                            Image(systemName: "clock")
                                .font(.system(size: 11, weight: .regular))
                                .foregroundStyle(AppTheme.Colors.textTertiary.opacity(0.7))
                            Text(command)
                                .font(.system(size: 13, weight: .regular))
                                .foregroundStyle(AppTheme.Colors.textTertiary)
                                .lineLimit(1)
                        }
                        .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                }
            }
        }
    }

    private func assistantGlass(cornerRadius: CGFloat) -> some View {
        RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
            .fill(.white.opacity(0.86))
            .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: cornerRadius, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                    .stroke(.white.opacity(0.95), lineWidth: 1)
            )
            .shadow(color: .black.opacity(0.05), radius: 24, y: 14)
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
            let executionResult = try executor.execute(
                command,
                modelContext: modelContext,
                referenceDate: dependencies.currentDate
            )
            parsedCommand = command
            result = executionResult
            errorMessage = nil

            if case let .needsConfirmation(_, _, action) = executionResult {
                pendingAction = action
            } else {
                pendingAction = nil
            }

            recordRecentCommand(text)
        } catch {
            parsedCommand = nil
            result = nil
            pendingAction = nil
            errorMessage = error.localizedDescription
        }
    }

    private func confirm(_ action: TextAssistantPendingAction) {
        do {
            result = try executor.confirm(
                action,
                modelContext: modelContext,
                canPerformProtectedAction: canUseTextAssistant
            )
            pendingAction = nil
            errorMessage = nil
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    private func prepareConfirmation(_ action: TextAssistantPendingAction) {
        do {
            result = try executor.confirmationResult(for: action)
            pendingAction = action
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

    // MARK: - 推荐池（按优先级分层）

    /// 高优先级：高频能力（添加纪念日 / 查询节假日 / 黄历吉日 / 日期计算）
    private let highPrioritySuggestions: [String] = [
        "帮我添加7月18日搬家纪念日",
        "添加端午节纪念日",
        "本月适合结婚的日子",
        "下个月适合搬家的吉日",
        "端午节放几天",
        "距离国庆节还有几天",
        "今年还剩多少天",
        "6月27日加30天是哪天"
    ]

    /// 中优先级：修改/删除/查询
    private let mediumPrioritySuggestions: [String] = [
        "把结婚纪念日改为7月1日",
        "把结婚纪念日改名为周年纪念",
        "删除 9月12日 生日",
        "最近有什么纪念日",
        "查询全部纪念日",
        "2026年11月11日是星期几",
        "8月8日是什么日子",
        "5月12日适合做什么"
    ]

    /// 低优先级：搜索/置顶/调休
    private let lowPrioritySuggestions: [String] = [
        "搜索包含生日的纪念日",
        "置顶宝宝生日",
        "这周有没有调休",
        "下一个节假日是什么时候",
        "今年一共放几天假"
    ]

    /// 按 3 : 2 : 1 比例从三档池子里抽样
    private func pickSuggestions() -> [String] {
        var picks: [String] = []

        let highTake = 3
        let mediumTake = 2
        let lowTake = max(0, suggestionCount - highTake - mediumTake)

        picks.append(contentsOf: highPrioritySuggestions.shuffled().prefix(highTake))
        picks.append(contentsOf: mediumPrioritySuggestions.shuffled().prefix(mediumTake))
        if lowTake > 0 {
            picks.append(contentsOf: lowPrioritySuggestions.shuffled().prefix(lowTake))
        }

        var seen = Set<String>()
        return picks.filter { seen.insert($0).inserted }
    }

    private func refreshSuggestions() {
        var next = pickSuggestions()
        var attempts = 0
        // 最多重试 5 次，确保与当前展示内容不完全相同
        while attempts < 5 && Set(next) == Set(suggestions) {
            next = pickSuggestions()
            attempts += 1
        }
        withAnimation(.easeInOut(duration: 0.22)) {
            suggestions = next
            suggestionRefreshToken += 1
        }
    }

    // MARK: - 最近使用

    private func loadRecentCommands() -> [String] {
        let defaults = UserDefaults.standard
        let stored = defaults.stringArray(forKey: suggestionsRecentKey) ?? []
        return Array(stored.prefix(maxRecentCount))
    }

    private func recordRecentCommand(_ text: String) {
        let trimmed = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard trimmed.isEmpty == false else { return }

        var updated = loadRecentCommands()
        updated.removeAll { $0 == trimmed }
        updated.insert(trimmed, at: 0)
        updated = Array(updated.prefix(maxRecentCount))

        UserDefaults.standard.set(updated, forKey: suggestionsRecentKey)
        recentCommands = updated
    }
}

private struct SuggestionChip: View {
    let text: String
    let action: () -> Void

    @State private var isPressed: Bool = false

    var body: some View {
        Button(action: action) {
            Text(text)
                .font(.system(size: 15, weight: .medium))
                .foregroundStyle(AppTheme.Colors.textSecondary)
                .lineLimit(1)
                .padding(.horizontal, 16)
                .padding(.vertical, 12)
                .background(Color.white, in: Capsule())
                .overlay(
                    Capsule()
                        .stroke(Color(white: 0.953), lineWidth: 1)
                )
                .shadow(color: .black.opacity(0.025), radius: 6, y: 2)
                .scaleEffect(isPressed ? 0.96 : 1)
                .animation(.easeOut(duration: 0.15), value: isPressed)
                .contentShape(Capsule())
        }
        .buttonStyle(.plain)
        .simultaneousGesture(
            DragGesture(minimumDistance: 0)
                .onChanged { _ in isPressed = true }
                .onEnded { _ in isPressed = false }
        )
    }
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
