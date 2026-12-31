import Testing
@testable import bryco_app

@Suite("Code that runs on the first screen")
struct CodeFrameTests {
    @Test("Each number is read, then compared, and the biggest one wins")
    func run() {
        let frames = CodeFrame.run(over: [3, 8, 5])
        #expect(frames.map(\.line) == [0, 1, 2, 1, 2, 1, 2, 3, 3, 3, 3])
        #expect(frames.map(\.biggest) == [0, 0, 3, 3, 8, 8, 8, 8, 8, 8, 8])
    }
}
