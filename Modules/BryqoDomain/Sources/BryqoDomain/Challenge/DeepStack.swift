import Foundation

/// Runs recursive work on a thread with room for it.
///
/// A program may nest up to `Interpreter.maxCalls` calls, and each one uses several frames here.
/// The threads Swift tasks run on have only 512 KB of stack: without this, a challenge that calls
/// itself forever would crash the app instead of ending as `CodeProblem.tooManyCalls`.
enum DeepStack {
    private static let size = 8 * 1024 * 1024

    static func run<Result: Sendable>(_ work: @escaping @Sendable () -> Result) async -> Result {
        await withCheckedContinuation { continuation in
            let thread = Thread { continuation.resume(returning: work()) }
            thread.stackSize = size
            thread.qualityOfService = .userInitiated
            thread.start()
        }
    }
}
