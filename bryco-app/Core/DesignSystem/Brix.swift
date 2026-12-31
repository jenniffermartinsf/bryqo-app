import SwiftUI

/// Brix's reactions: neutral, cheering a right answer, thinking along after a miss, consoling.
enum BrixMood: String {
    case neutral = "BrixNeutro"
    case happy = "BrixFeliz"
    case thinking = "BrixPensativo"
    case sad = "BrixTriste"
}

/// The mascot. Decorative: whatever it reacts to is always said in text beside it.
struct BrixAvatar: View {
    var mood: BrixMood = .neutral
    var size: CGFloat = 96

    var body: some View {
        Image(decorative: mood.rawValue)
            .resizable()
            .scaledToFit()
            .frame(width: size, height: size)
    }
}

/// Brix speaking: the bubble points at the mascot on its left.
struct BrixSpeechBubble: View {
    let text: String

    var body: some View {
        HStack(spacing: BryqoTheme.Spacing.xs) {
            BrixAvatar(size: 72)
            Text(text)
                .font(.body)
                .foregroundStyle(BryqoTheme.textPrimary)
                .fixedSize(horizontal: false, vertical: true)
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(.vertical, 10)
                .padding(.trailing, BryqoTheme.Spacing.md)
                .padding(.leading, SpeechBubble.tail + BryqoTheme.Spacing.md)
                .background { SpeechBubble().fill(BryqoTheme.surface).stroke(BryqoTheme.border) }
        }
    }
}

private nonisolated struct SpeechBubble: Shape {
    static let tail: CGFloat = 10
    private static let radius: CGFloat = 16

    func path(in rect: CGRect) -> Path {
        let bubble = Path(
            roundedRect: CGRect(x: Self.tail, y: 0, width: rect.width - Self.tail, height: rect.height),
            cornerRadius: Self.radius
        )
        let tip = min(rect.midY, Self.radius + Self.tail * 1.5)
        var tail = Path()
        tail.move(to: CGPoint(x: Self.tail + 1, y: tip - Self.tail))
        tail.addLine(to: CGPoint(x: 0, y: tip))
        tail.addLine(to: CGPoint(x: Self.tail + 1, y: tip + Self.tail))
        tail.closeSubpath()
        return bubble.union(tail)
    }
}

#Preview {
    VStack {
        BrixSpeechBubble(text: "Oi! Eu sou o Brix.")
        HStack {
            BrixAvatar(mood: .happy)
            BrixAvatar(mood: .thinking)
            BrixAvatar(mood: .sad)
        }
    }
    .padding()
    .background(BryqoTheme.background)
}
