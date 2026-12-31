import BryqoDomain
import SwiftUI

/// A block's code, word by word, so that a long line wraps instead of leaving the screen. Each gap is
/// whatever `gap` draws. Goes inside a `WrapLayout`.
struct CodeWords<Gap: View>: View {
    let block: CodeBlock
    @ViewBuilder let gap: (Int) -> Gap

    var body: some View {
        ForEach(block.parts.indices, id: \.self) { part in
            if part > 0 { gap(part - 1) }
            ForEach(Array(CodeHighlighter.pseudocode.words(block.parts[part]).enumerated()), id: \.offset) { word in
                // Read as a whole line, by the button that holds it.
                Text(word.element).accessibilityHidden(true)
            }
        }
    }
}

extension CodeHighlighter {
    /// The highlighted code split after each space. The spaces don't break, so they keep their width.
    func words(_ code: String) -> [AttributedString] {
        var words: [AttributedString] = []
        var isWordOpen = false
        for token in tokens(for: code) {
            for match in token.text.matches(of: /[^ ]* |[^ ]+/) {
                let piece = match.output
                var text = AttributedString(piece.replacing(" ", with: "\u{00A0}"))
                text.foregroundColor = UIColor(token.kind.color)
                if isWordOpen { words[words.count - 1] += text } else { words.append(text) }
                isWordOpen = !piece.hasSuffix(" ")
            }
        }
        return words
    }
}
