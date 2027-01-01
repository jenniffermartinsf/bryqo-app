import SwiftUI

/// The onboarding's first screen: Brix in the valley, from edge to edge, and one promise.
struct PromiseStep: View {
    /// The picture is beside the page, on a wide screen.
    var isBeside = false
    /// Goes past the game, straight to the questions.
    let onSkip: () -> Void

    /// The dam nearly done: what the person is about to build.
    private static let project = ValleyProject(
        unitId: "logica-programacao", unitTitle: "", completedLessons: 4, totalLessons: 5, nextLesson: nil
    )

    static var scene: some View {
        ValleyPanorama(project: project)
            .accessibilityElement(children: .ignore)
            .accessibilityAddTraits(.isImage)
            .accessibilityLabel("O Brix no vale, com a barragem quase pronta")
    }

    var body: some View {
        GeometryReader { proxy in
            ScrollView {
                VStack(spacing: 0) {
                    if !isBeside {
                        Self.scene.frame(height: ValleyPanorama.height(in: proxy.size, perWidth: 1.2, share: 0.7))
                    }
                    promise
                        // Over the end of the scene, where it is already dark.
                        .padding(.top, isBeside ? BryqoTheme.Spacing.sm : -BryqoTheme.Spacing.xxl)
                }
            }
            .scrollBounceBehavior(.basedOnSize)
            .ignoresSafeArea(edges: isBeside ? [] : .top)
            .overlay(alignment: .top) { if !isBeside { topBar } }
            .safeAreaInset(edge: .top, spacing: 0) { if isBeside { topBar } }
        }
    }

    private var topBar: some View {
        HStack {
            // The promise, the game and how it works: what "Pular" skips.
            HStack(spacing: 6) {
                ForEach(0..<3, id: \.self) { index in
                    Capsule()
                        .fill(index == 0 ? BryqoTheme.primary : BryqoTheme.stone)
                        .frame(width: index == 0 ? 26 : 9, height: 7)
                }
            }
            .accessibilityElement(children: .ignore)
            .accessibilityLabel("Apresentação, parte 1 de 3")
            Spacer()
            Button(action: onSkip) {
                Text("Pular")
                    .font(.subheadline.bold())
                    .foregroundStyle(BryqoTheme.textPrimary)
                    .frame(minWidth: 44, minHeight: 44)
                    .contentShape(.rect)
            }
            .buttonStyle(PressScaleButtonStyle())
            .accessibilityHint("Vai direto para as perguntas")
        }
        // The bar only has room for so much text.
        .dynamicTypeSize(...DynamicTypeSize.accessibility1)
        .padding(.horizontal, BryqoTheme.Spacing.xl)
        .bryqoReadableWidth()
    }

    private var promise: some View {
        VStack(alignment: .leading, spacing: BryqoTheme.Spacing.md) {
            Text("Olá! Eu sou o Brix.")
                .font(.body)
                .foregroundStyle(BryqoTheme.textPrimary)
            Text("Aprenda a pensar como programador.")
                .bryqoFont(34, relativeTo: .largeTitle, weight: .heavy)
                .foregroundStyle(BryqoTheme.textPrimary)
                // The largest size at which "programador" fits the line without breaking.
                .dynamicTypeSize(...DynamicTypeSize.accessibility2)
                .accessibilityAddTraits(.isHeader)
            Text("Domine lógica, algoritmos e estruturas de dados construindo um vale inteiro, um conceito por dia.")
                .font(.body)
                .foregroundStyle(OnboardingPalette.body)
        }
        .fixedSize(horizontal: false, vertical: true)
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.horizontal, BryqoTheme.Spacing.xl)
        .padding(.bottom, BryqoTheme.Spacing.lg)
        .bryqoReadableWidth()
    }
}

nonisolated enum OnboardingPalette {
    static let body = Color(hex: 0xB5BDB7)
}

#Preview {
    PromiseStep {}
        .background(BryqoTheme.background)
}
