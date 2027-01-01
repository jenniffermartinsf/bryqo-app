import BryqoDomain
import SwiftUI

/// The victory in the valley: the piece this lesson built goes up in the scene, and the numbers below
/// say what was earned.
struct LessonCompletionView: View {
    let outcome: LessonOutcome
    let onContinue: () -> Void
    let onShowValley: () -> Void

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    /// The scene opens as it was before the lesson; then the new piece goes up.
    @State private var isBuilt = false

    private var project: ValleyProject? { isBuilt ? outcome.after : outcome.before }

    var body: some View {
        SceneBeside(isActive: project != nil) {
            if let project { ValleyPanorama(project: project).accessibilityHidden(true) }
        } page: { isBeside in
            page(isBeside: isBeside)
        }
        .overlay(alignment: .top) { ConfettiView() }
        .sensoryFeedback(.success, trigger: isBuilt)
        .task {
            if !reduceMotion { try? await Task.sleep(for: .milliseconds(700)) }
            withAnimation(reduceMotion ? nil : .spring(response: 0.7, dampingFraction: 0.7)) { isBuilt = true }
        }
    }

    private func page(isBeside: Bool) -> some View {
        GeometryReader { proxy in
            let topInset = proxy.safeAreaInsets.top
            let sceneHeight = isBeside ? 0 : ValleyPanorama.height(in: proxy.size, perWidth: 0.95, share: 0.44)
            VStack(spacing: 0) {
                ScrollView {
                    VStack(spacing: BryqoTheme.Spacing.lg) {
                        if !isBeside { scene(topInset: topInset, height: sceneHeight) }
                        VStack(alignment: .leading, spacing: BryqoTheme.Spacing.lg) {
                            milestones
                            VStack(alignment: .leading, spacing: BryqoTheme.Spacing.xs) {
                                if isBeside || showsNameBelow { lessonName }
                                BryqoTopicTitle(title: outcome.title)
                                Text(outcome.message)
                                    .font(.body)
                                    .foregroundStyle(BryqoTheme.textSecondary)
                                    .fixedSize(horizontal: false, vertical: true)
                            }
                            BryqoDivider()
                            BryqoMetricStrip(metrics: metrics)
                            if outcome.hasBuilt, let before = outcome.before, let after = outcome.after {
                                BryqoDivider()
                                WorkGain(name: after.name, before: before.percent, after: after.percent, isBuilt: isBuilt)
                            }
                        }
                        .padding(.horizontal, BryqoTheme.Spacing.xl)
                        .padding(.top, isBeside ? topInset + BryqoTheme.Spacing.xl : 0)
                        .bryqoReadableWidth()
                    }
                    .padding(.bottom, BryqoTheme.Spacing.lg)
                }
                .scrollBounceBehavior(.basedOnSize)
                .ignoresSafeArea(edges: .top)
                .modifier(StatusBarCover(height: topInset, sceneHeight: sceneHeight))
                buttons
            }
        }
    }

    @ViewBuilder
    private func scene(topInset: CGFloat, height: CGFloat) -> some View {
        if let project {
            ValleyPanorama(project: project)
                .frame(height: height)
                .accessibilityElement(children: .ignore)
                .accessibilityAddTraits(.isImage)
                .accessibilityLabel("Cena do vale: \(project.name)")
                .overlay(alignment: .top) {
                    if !showsNameBelow {
                        lessonName
                            .padding(.horizontal, BryqoTheme.Spacing.xl)
                            .padding(.top, topInset + BryqoTheme.Spacing.sm)
                            .bryqoReadableWidth()
                    }
                }
        }
    }

    /// Text this large would cover Brix.
    private var showsNameBelow: Bool { dynamicTypeSize >= .xxxLarge }

    private var lessonName: some View {
        Text(outcome.lesson.title)
            .font(.headline)
            .foregroundStyle(BryqoTheme.textPrimary)
            .fixedSize(horizontal: false, vertical: true)
            .frame(maxWidth: .infinity, alignment: .leading)
    }

    /// The lesson's steps, all done, with a star in the middle that bursts in.
    private var milestones: some View {
        let count = outcome.lesson.steps.count
        return HStack(spacing: BryqoTheme.Spacing.sm) {
            ForEach(0..<count, id: \.self) { index in
                if index > 0 {
                    Capsule().fill(BryqoTheme.primary.opacity(0.6)).frame(maxWidth: 24).frame(height: 2)
                }
                let isStar = index == count / 2
                Image(systemName: isStar ? "star.fill" : "checkmark")
                    .font(.system(size: isStar ? 17 : 12, weight: .heavy))
                    .foregroundStyle(BryqoTheme.onPrimary)
                    .frame(width: isStar ? 36 : 28, height: isStar ? 36 : 28)
                    .background(isStar ? BryqoTheme.sun : BryqoTheme.primary, in: .circle)
                    .background { if isStar { Circle().fill(BryqoTheme.sun.opacity(0.3)).padding(-5) } }
                    .scaleEffect(isBuilt || !isStar ? 1 : 0.3)
            }
        }
        .frame(maxWidth: .infinity)
        .padding(.top, 5)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("\(count) de \(count) etapas concluídas")
    }

    private var metrics: [BryqoMetric] {
        var metrics: [BryqoMetric] = []
        if outcome.xp > 0 {
            metrics.append(BryqoMetric(text: "+\(outcome.xp)", label: "XP ganho", tint: BryqoTheme.sun))
        }
        let questions = outcome.lesson.questionCount
        if questions > 0 {
            metrics.append(BryqoMetric(
                text: "\(outcome.correctCount)/\(questions)", label: questions == 1 ? "acerto" : "acertos",
                tint: BryqoTheme.success
            ))
        }
        metrics.append(BryqoMetric(
            value: outcome.streakDays, label: outcome.streakDays == 1 ? "dia seguido" : "dias seguidos",
            tint: BryqoTheme.coral
        ))
        return metrics
    }

    private var buttons: some View {
        VStack(spacing: BryqoTheme.Spacing.xs) {
            BryqoPrimaryButton(title: "Continuar", action: onContinue)
            BryqoTextButton(title: "Ver meu vale", action: onShowValley)
        }
        .padding(.horizontal, BryqoTheme.Spacing.xl)
        .padding(.top, BryqoTheme.Spacing.sm)
        .bryqoReadableWidth()
    }
}

/// How far the work was and, in amber, what this lesson added.
private struct WorkGain: View {
    let name: String
    let before: Int
    let after: Int
    let isBuilt: Bool

    var body: some View {
        VStack(alignment: .leading, spacing: BryqoTheme.Spacing.sm) {
            BryqoAdaptiveStack(verticalAlignment: .firstTextBaseline, spacing: BryqoTheme.Spacing.sm) {
                Text(name)
                    .font(.headline)
                    .foregroundStyle(BryqoTheme.textPrimary)
                    .frame(maxWidth: .infinity, alignment: .leading)
                Text(verbatim: "\(before)% → \(after)%")
                    .font(.subheadline.monospaced().bold())
                    .foregroundStyle(BryqoTheme.sun)
                    .fixedSize()
            }
            GeometryReader { proxy in
                ZStack(alignment: .leading) {
                    Capsule().fill(BryqoTheme.track)
                    Capsule().fill(BryqoTheme.sun)
                        .frame(width: proxy.size.width * CGFloat(isBuilt ? after : before) / 100)
                    Capsule().fill(BryqoTheme.primary)
                        .frame(width: proxy.size.width * CGFloat(before) / 100)
                }
            }
            .frame(height: 8)
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(name)
        .accessibilityValue("Foi de \(before)% para \(after)%")
    }
}
