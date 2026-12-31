import SwiftUI

/// One moment of the run: the line being executed and what `maior` is worth then.
nonisolated struct CodeFrame: Equatable {
    let line: Int
    let biggest: Int

    /// The real run of the code on screen, line by line. The result stays longer than the rest.
    static func run(over numbers: [Int]) -> [CodeFrame] {
        var biggest = 0
        var frames = [CodeFrame(line: 0, biggest: biggest)]
        for number in numbers {
            frames.append(CodeFrame(line: 1, biggest: biggest))
            biggest = max(biggest, number)
            frames.append(CodeFrame(line: 2, biggest: biggest))
        }
        return frames + Array(repeating: CodeFrame(line: 3, biggest: biggest), count: 4)
    }
}

/// A short piece of code that runs in a loop. With Reduce Motion it shows only the result.
struct RunningCode: View {
    private static let numbers = [3, 8, 5]
    private static let frames = CodeFrame.run(over: numbers)
    private static let lines = [
        "maior = 0",
        "para cada n em \(numbers):",
        "  se n > maior: maior = n",
        "devolva maior",
    ]

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var position = 0

    private var frame: CodeFrame {
        reduceMotion ? Self.frames[Self.frames.count - 1] : Self.frames[position]
    }

    var body: some View {
        let shape = RoundedRectangle(cornerRadius: 12)
        VStack(alignment: .leading, spacing: 0) {
            ForEach(Self.lines.indices, id: \.self) { index in
                let isActive = index == frame.line
                Text(verbatim: Self.lines[index])
                    .foregroundStyle(isActive ? BryqoTheme.textPrimary : BryqoTheme.textSecondary)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(.horizontal, 12)
                    .padding(.vertical, 1.5)
                    .background(isActive ? BryqoTheme.optionSelected : .clear)
            }
            PromiseColors.insetBorder
                .frame(height: 1)
                .padding(.vertical, 6)
            Text(verbatim: "maior = \(frame.biggest)")
                .foregroundStyle(BryqoTheme.primary)
                .padding(.horizontal, 12)
        }
        .font(.system(.caption, design: .monospaced))
        .multilineTextAlignment(.leading)
        .padding(.vertical, 8)
        .background(BryqoTheme.option, in: shape)
        .overlay { shape.strokeBorder(PromiseColors.insetBorder) }
        .accessibilityElement()
        .accessibilityLabel("Exemplo de código em execução: entre 3, 8 e 5, ele encontra o maior número, 8.")
        .task(id: reduceMotion) {
            guard !reduceMotion else { return }
            while (try? await Task.sleep(for: .milliseconds(650))) != nil {
                position = (position + 1) % Self.frames.count
            }
        }
    }
}

#Preview {
    RunningCode()
        .padding()
        .background(BryqoTheme.background)
}
