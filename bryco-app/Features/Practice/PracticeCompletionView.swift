import BryqoDomain
import SwiftUI

struct PracticeCompletionView: View {
    let outcome: PracticeOutcome
    let onClose: () -> Void
    let onTrainMore: () -> Void
    let onReadLesson: (Lesson) -> Void

    @State private var cheers = 0

    private var wentWell: Bool { outcome.correctCount * 2 >= outcome.questionCount }

    var body: some View {
        VStack(spacing: 0) {
            ScrollView {
                VStack(alignment: .leading, spacing: BryqoTheme.Spacing.xl) {
                    LivingBrix(mood: wentWell ? .happy : .thinking, size: 168, hop: 0, cheers: cheers)
                        .frame(maxWidth: .infinity)
                        .padding(.top, BryqoTheme.Spacing.xxxl)
                    VStack(alignment: .leading, spacing: BryqoTheme.Spacing.xs) {
                        BryqoTopicTitle(title: outcome.title)
                        Text(outcome.message)
                            .font(.body)
                            .foregroundStyle(BryqoTheme.textSecondary)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                    BryqoDivider()
                    BryqoMetricStrip(metrics: outcome.metrics)
                    if !outcome.firmed.isEmpty {
                        VStack(spacing: 0) {
                            ForEach(outcome.firmed, id: \.self) { concept in
                                BryqoDivider()
                                BryqoRow(
                                    title: "Base mais firme",
                                    detail: "\(concept.lessonTitle) firmou o nível \(concept.level.name)."
                                ) {
                                    Image(systemName: "checkmark.seal.fill")
                                        .font(.title2)
                                        .foregroundStyle(BryqoTheme.success)
                                        .accessibilityHidden(true)
                                }
                                .accessibilityElement(children: .combine)
                            }
                        }
                    }
                }
                .padding(.horizontal, BryqoTheme.Spacing.xl)
                .padding(.bottom, BryqoTheme.Spacing.lg)
                .bryqoReadableWidth()
            }
            .scrollBounceBehavior(.basedOnSize)
            VStack(spacing: BryqoTheme.Spacing.xs) {
                BryqoPrimaryButton(title: "Voltar", action: onClose)
                if let lesson = outcome.reviewedLesson {
                    BryqoTextButton(title: "Reler a lição") { onReadLesson(lesson) }
                } else {
                    BryqoTextButton(title: "Treinar mais", action: onTrainMore)
                }
            }
            .padding(.horizontal, BryqoTheme.Spacing.xl)
            .padding(.top, BryqoTheme.Spacing.sm)
            .bryqoReadableWidth()
        }
        .sensoryFeedback(.success, trigger: cheers)
        .onAppear { if wentWell { cheers += 1 } }
    }
}
