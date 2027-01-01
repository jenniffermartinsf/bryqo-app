import BryqoDomain
import SwiftUI

/// The ten steps that end in a personal plan, the same as Android's.
struct OnboardingView: View {
    let appState: BryqoAppState
    /// Opens the entry screen for whoever already has an account; `nil` once signed in.
    var onSignIn: (() -> Void)?

    init(appState: BryqoAppState, suggestedName: String? = nil, onSignIn: (() -> Void)? = nil) {
        self.appState = appState
        self.onSignIn = onSignIn
        _flow = State(initialValue: OnboardingFlow(suggestedName: suggestedName))
    }

    @State private var flow: OnboardingFlow
    @State private var isGoingForward = true
    /// Brings the answers back if the system closes the app in the background.
    @SceneStorage("bryqo.onboarding") private var savedFlow: Data?
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    private var showsSignIn: Bool { flow.step == .promise && onSignIn != nil }

    var body: some View {
        ZStack {
            BryqoTheme.background.ignoresSafeArea()
            SceneBeside(isActive: flow.step == .promise) {
                PromiseStep.scene
            } page: { isBeside in
                page(isBeside: isBeside)
            }
        }
        .sensoryFeedback(trigger: flow.demo) { old, new in
            if new.isFound && !old.isFound { .success }
            else if new.isContradictory && !old.isContradictory { .error }
            else { nil }
        }
        .onAppear(perform: restore)
        .onChange(of: flow) { savedFlow = try? JSONEncoder().encode(flow) }
        .onChange(of: flow.step) { AccessibilityNotification.ScreenChanged().post() }
    }

    private func page(isBeside: Bool) -> some View {
        VStack(spacing: 0) {
            if flow.step != .promise {
                OnboardingTopBar(step: flow.step) { move { $0.goBack() } }
                    .bryqoReadableWidth()
            }

            ZStack {
                content(isBeside: isBeside)
                    .id(flow.step)
                    .transition(transition)
            }
            .frame(maxHeight: .infinity)

            controls
                .padding(.horizontal, BryqoTheme.Spacing.xl)
                .bryqoReadableWidth()
                .padding(.top, BryqoTheme.Spacing.sm)
                .padding(.bottom, showsSignIn ? BryqoTheme.Spacing.sm : BryqoTheme.Spacing.xl)

            if showsSignIn, let onSignIn {
                Button(action: onSignIn) {
                    Text("Já tenho conta")
                        .font(.system(.headline, design: .rounded))
                        .foregroundStyle(BryqoTheme.textSecondary)
                        .frame(maxWidth: .infinity, minHeight: 44)
                        .contentShape(.rect)
                }
                .buttonStyle(PressScaleButtonStyle())
                .padding(.bottom, BryqoTheme.Spacing.sm)
            }
        }
    }

    @ViewBuilder
    private func content(isBeside: Bool) -> some View {
        switch flow.step {
        case .promise: PromiseStep(isBeside: isBeside) { move { $0.skipDemo() } }
        case .demo: DemoStep(demo: flow.demo)
        case .reveal: RevealStep(demo: flow.demo)
        case .experience: ChoiceStep(title: "Qual é o seu nível hoje?", selection: $flow.experience)
        case .goal: ChoiceStep(title: "Qual é o seu objetivo?", selection: $flow.goal)
        case .obstacle: ChoiceStep(title: "O que mais te travou até agora?", selection: $flow.obstacle)
        case .answer: AnswerStep(obstacle: flow.obstacle ?? .notStarted)
        case .name: NameStep(name: $flow.name, onSubmit: goOn)
        case .dailyGoal: DailyGoalStep(selection: $flow.dailyGoal)
        case .plan: PlanStep(flow: flow, plan: flow.plan(units: appState.content.units, today: appState.today))
        }
    }

    @ViewBuilder
    private var controls: some View {
        if flow.step == .demo && !flow.demo.isFound {
            // While they play, the answers take the button's place: one decision at a time.
            DemoControls(
                demo: flow.demo,
                onAnswer: { choice in withAnimation(.easeOut(duration: 0.25)) { flow.answerDemo(choice) } },
                onRestart: { withAnimation(.easeOut(duration: 0.25)) { flow.restartDemo() } }
            )
        } else {
            BryqoPrimaryButton(
                title: flow.buttonTitle,
                state: flow.missing.map { .disabled(missing: $0) } ?? .normal,
                action: goOn
            )
        }
    }

    /// The new step slides in from where it comes from, while the old one
    /// leaves quickly, so their texts don't mix.
    private var transition: AnyTransition {
        let leaving = AnyTransition.opacity.animation(.easeOut(duration: 0.1))
        guard !reduceMotion else { return .asymmetric(insertion: .opacity, removal: leaving) }
        return .asymmetric(
            insertion: .offset(x: isGoingForward ? 90 : -90).combined(with: .opacity),
            removal: leaving
        )
    }

    private func goOn() {
        guard flow.missing == nil else { return }
        if flow.step == .plan { finish() } else { move { $0.advance() } }
    }

    private func move(_ change: (inout OnboardingFlow) -> Void) {
        var next = flow
        change(&next)
        isGoingForward = next.step.number > flow.step.number
        withAnimation(.easeOut(duration: 0.28)) { flow = next }
    }

    private func finish() {
        guard let experience = flow.experience, let goal = flow.goal, let obstacle = flow.obstacle else { return }
        savedFlow = nil
        appState.completeOnboarding(
            displayName: flow.name, experience: experience, goal: goal, obstacle: obstacle, dailyGoal: flow.dailyGoal
        )
    }

    private func restore() {
        guard let savedFlow, let restored = try? JSONDecoder().decode(OnboardingFlow.self, from: savedFlow) else { return }
        flow = restored
    }
}

#Preview {
    OnboardingView(appState: BryqoAppState(inMemory: true), onSignIn: {})
}
