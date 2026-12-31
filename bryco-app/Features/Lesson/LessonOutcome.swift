import BryqoDomain

/// What a finished lesson changed, for its last screen.
struct LessonOutcome: Equatable {
    let lesson: Lesson
    let mode: LessonMode
    /// 0 when the lesson had already been finished, or after a review with mistakes.
    let xp: Int
    let correctCount: Int
    let streakDays: Int
    /// The valley's work this lesson belongs to, before and after it.
    let before: ValleyProject?
    let after: ValleyProject?

    /// The lesson put a new piece in the valley.
    var hasBuilt: Bool { before != after }

    var title: String { mode == .review ? "Revisão concluída!" : "Lição concluída!" }

    var message: String {
        if hasBuilt, let after { return "Novo bloco adicionado \(after.nameWithTo)." }
        return mode == .review ? "A base do seu vale ficou mais firme." : "Mais uma volta para fixar o que você já sabia."
    }
}
