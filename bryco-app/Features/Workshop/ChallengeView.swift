import BryqoDomain
import SwiftUI

/// A challenge from the statement to the solution. Leaving keeps the code for later.
struct ChallengeView: View {
    let onClose: () -> Void
    /// Only at the end of a training.
    let onSkip: (() -> Void)?
    let onFinish: (ChallengeOutcome, Int) -> Void

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var model: ChallengeModel
    @State private var panelHeight: CGFloat = 0

    init(
        appState: BryqoAppState, challengeId: String, onClose: @escaping () -> Void,
        onSkip: (() -> Void)? = nil, onFinish: @escaping (ChallengeOutcome, Int) -> Void
    ) {
        self.onClose = onClose
        self.onSkip = onSkip
        self.onFinish = onFinish
        _model = State(wrappedValue: ChallengeModel(appState: appState, challengeId: challengeId))
    }

    var body: some View {
        ZStack {
            BryqoTheme.background.ignoresSafeArea()
            switch model.phase {
            case .loading:
                ProgressView()
            case .unavailable:
                PracticeUnavailable(
                    title: "Desafio fechado",
                    message: "Ele abre quando você concluir as lições que ensinam o que ele usa.",
                    onClose: onSkip ?? onClose
                )
            case .building:
                if let workspace = model.workspace { building(workspace) }
            case .done(let result):
                ChallengeDoneView(result: result) { onFinish(result.outcome, result.xp) }
            }
        }
        .toolbar(.hidden, for: .navigationBar)
        .navigationBarBackButtonHidden()
        .task { await model.open() }
    }

    private func building(_ workspace: Workspace) -> some View {
        GeometryReader { screen in
            VStack(spacing: 0) {
                topBar
                ScrollViewReader { proxy in
                    ScrollView {
                        VStack(alignment: .leading, spacing: BryqoTheme.Spacing.xl) {
                            statement(workspace.challenge)
                            CodeEditor(workspace: workspace, problemLine: model.problemLine) { model.edit($0) }
                            VStack(alignment: .leading, spacing: BryqoTheme.Spacing.md) {
                                BryqoSectionTitle(title: "Blocos")
                                BlockTray(blocks: model.tray, workspace: workspace) { id in model.edit { $0.add(id) } }
                            }
                        }
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .padding(.horizontal, BryqoTheme.Spacing.xl)
                        .padding(.vertical, BryqoTheme.Spacing.lg)
                        .animation(reduceMotion ? nil : .snappy(duration: 0.25), value: workspace)
                    }
                    .onChange(of: model.runResult) {
                        guard let line = model.problemLine else { return }
                        withAnimation(reduceMotion ? nil : .easeOut) {
                            proxy.scrollTo(CodeEditor.lineId(line), anchor: .center)
                        }
                    }
                }
                bottomBar(workspace.challenge, maxPanelHeight: screen.size.height * 0.4)
            }
            .bryqoReadableWidth()
        }
        .sensoryFeedback(.selection, trigger: workspace.lines)
        .sensoryFeedback(trigger: model.runResult) { _, result in result == nil ? nil : .error }
    }

    private var topBar: some View {
        HStack {
            BryqoCloseButton(label: "Sair do desafio", action: onClose)
            Spacer()
            if let onSkip {
                Button("Pular desafio", action: onSkip)
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(BryqoTheme.textSecondary)
                    .frame(minHeight: 44)
            }
        }
        .padding(.horizontal, BryqoTheme.Spacing.xl)
        .padding(.vertical, BryqoTheme.Spacing.xs)
    }

    private func statement(_ challenge: Challenge) -> some View {
        VStack(alignment: .leading, spacing: BryqoTheme.Spacing.md) {
            Text("\(challenge.level.name), \(challenge.topic.name)")
                .font(.subheadline)
                .foregroundStyle(BryqoTheme.textSecondary)
            BryqoTopicTitle(title: challenge.title, size: 26)
            ForEach(challenge.statement.split(separator: "\n\n"), id: \.self) { paragraph in
                Text(paragraph)
                    .font(.body)
                    .foregroundStyle(BryqoTheme.textPrimary)
                    .fixedSize(horizontal: false, vertical: true)
            }
            if let example = challenge.cases.first {
                let call = challenge.function.call(with: example.arguments)
                Text("Exemplo: \(Text("\(call) → \(example.expected.formatted)").font(.subheadline.monospaced()))")
                    .font(.subheadline)
                    .foregroundStyle(BryqoTheme.textSecondary)
                    .fixedSize(horizontal: false, vertical: true)
                    .accessibilityLabel("Exemplo: \(call) devolve \(example.expected.formatted)")
            }
        }
    }

    private func bottomBar(_ challenge: Challenge, maxPanelHeight: CGFloat) -> some View {
        VStack(spacing: BryqoTheme.Spacing.md) {
            if let result = model.runResult {
                ScrollView {
                    RunResultPanel(
                        result: result, challenge: challenge, hint: model.isHintVisible ? challenge.hint : nil,
                        canSeeHint: model.canSeeHint, canSeeSolution: model.canSeeSolution,
                        onHint: model.showHint, onReveal: model.reveal
                    )
                    .onGeometryChange(for: CGFloat.self, of: \.size.height) { panelHeight = $0 }
                }
                .scrollBounceBehavior(.basedOnSize)
                .frame(height: min(panelHeight, maxPanelHeight))
            }
            BryqoPrimaryButton(title: "Executar", state: model.isRunning ? .loading : .normal) {
                Task { await model.run() }
            }
        }
        .padding(.horizontal, BryqoTheme.Spacing.xl)
        .padding(.vertical, BryqoTheme.Spacing.md)
        .background(alignment: .top) { BryqoDivider() }
        // The code scrolls: it's the one to give up room.
        .layoutPriority(1)
    }
}
