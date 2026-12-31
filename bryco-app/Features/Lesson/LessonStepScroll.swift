import SwiftUI

/// A step's content: centred while it fits, scrolling when it doesn't, and shaking at each mistake.
struct LessonStepScroll<Content: View>: View {
    let title: String
    let shakeTrigger: Int
    @ViewBuilder let content: Content

    var body: some View {
        GeometryReader { geometry in
            ScrollView {
                VStack(alignment: .leading, spacing: 14) {
                    Text(title)
                        .font(.title.bold())
                        .foregroundStyle(BryqoTheme.textPrimary)
                        .accessibilityAddTraits(.isHeader)
                    content
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(.horizontal, BryqoTheme.Spacing.xl)
                .padding(.vertical, BryqoTheme.Spacing.lg)
                .modifier(Shake(trigger: shakeTrigger))
                .frame(minHeight: geometry.size.height)
            }
            .scrollBounceBehavior(.basedOnSize)
        }
    }
}

private struct Shake: ViewModifier {
    let trigger: Int

    func body(content: Self.Content) -> some View {
        content.keyframeAnimator(initialValue: CGFloat(0), trigger: trigger) { view, offset in
            view.offset(x: offset)
        } keyframes: { _ in
            LinearKeyframe(8, duration: 0.07)
            LinearKeyframe(-8, duration: 0.07)
            LinearKeyframe(6, duration: 0.07)
            LinearKeyframe(-6, duration: 0.07)
            LinearKeyframe(3, duration: 0.07)
            LinearKeyframe(0, duration: 0.07)
        }
    }
}

/// The question's text.
struct LessonPrompt: View {
    let text: String

    var body: some View {
        Text(text)
            .font(.body)
            .lineSpacing(3)
            .foregroundStyle(BryqoTheme.textPrimary)
            .fixedSize(horizontal: false, vertical: true)
    }
}
