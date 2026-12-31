import BryqoDomain

/// The code being assembled. Everything is a tap: dragging is never needed.
struct Workspace: Equatable {
    static let maxIndent = 4

    let challenge: Challenge
    private(set) var lines: [PlacedBlock] = []
    /// The line the tools change, and the one the next block goes after.
    private(set) var selected: Int?

    init(challenge: Challenge) {
        self.challenge = challenge
    }

    /// Goes back to an unfinished code. One that no longer fits the challenge is dropped.
    init(challenge: Challenge, draft: [PlacedBlock]) {
        self.challenge = challenge
        let fits = draft.allSatisfy { line in
            guard let block = challenge.block(line.blockId), block.gaps.count == line.choices.count else { return false }
            return zip(line.choices, block.gaps).allSatisfy { choice, options in choice.map(options.contains) ?? true }
        }
        if fits { lines = draft }
    }

    func isPlaced(_ blockId: String) -> Bool { lines.contains { $0.blockId == blockId } }

    /// Enters after the selected line, or at the end, already with the likeliest indent.
    mutating func add(_ blockId: String) {
        guard let block = challenge.block(blockId), !isPlaced(blockId) else { return }
        let position = selected.map { $0 + 1 } ?? lines.count
        lines.insert(
            PlacedBlock(blockId, indent: indent(at: position, for: block.text), choices: block.gaps.map { _ in nil }),
            at: position
        )
        if selected != nil { selected = position }
    }

    /// Selecting the same line again clears the selection.
    mutating func select(_ line: Int) {
        selected = line != selected && lines.indices.contains(line) ? line : nil
    }

    mutating func choose(_ value: String, line: Int, gap: Int) {
        guard lines.indices.contains(line), lines[line].choices.indices.contains(gap) else { return }
        lines[line].choices[gap] = value
    }

    func canMove(by offset: Int) -> Bool {
        selected.map { lines.indices.contains($0 + offset) } ?? false
    }

    mutating func move(by offset: Int) {
        guard let selected, canMove(by: offset) else { return }
        lines.swapAt(selected, selected + offset)
        self.selected = selected + offset
    }

    func canIndent(by offset: Int) -> Bool {
        selected.map { (0...Self.maxIndent).contains(lines[$0].indent + offset) } ?? false
    }

    mutating func indent(by offset: Int) {
        guard let selected, canIndent(by: offset) else { return }
        lines[selected].indent += offset
    }

    mutating func remove() {
        guard let selected else { return }
        lines.remove(at: selected)
        self.selected = nil
    }

    private func indent(at position: Int, for text: String) -> Int {
        guard position > 0 else { return 0 }
        let previous = lines[position - 1]
        let before = challenge.block(previous.blockId)?.text ?? ""
        let isElse = text.hasPrefix("senão")
        let indent = if before.hasSuffix(":") {
            isElse ? previous.indent : previous.indent + 1
        } else if before.hasPrefix("devolva") || isElse {
            // After a `devolva` nothing else runs at that level.
            previous.indent - 1
        } else {
            previous.indent
        }
        return min(max(indent, 0), Self.maxIndent)
    }
}
