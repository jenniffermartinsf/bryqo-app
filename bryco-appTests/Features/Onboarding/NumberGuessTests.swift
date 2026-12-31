import BryqoDomain
import Testing
@testable import bryco_app

@Suite("Number guess")
struct NumberGuessTests {
    @Test("Any number from 1 to 100 is found in at most 7 guesses")
    func findsEveryNumber() throws {
        var most = 0
        for secret in 1...100 {
            var game = NumberGuess()
            while !game.isFound {
                let guess = try #require(game.guess)
                game.answer(secret < guess ? .lower : secret > guess ? .higher : .equal)
            }
            #expect(game.guess == secret)
            most = max(most, game.attempts)
        }
        #expect(most == 7)
    }

    @Test("Contradictory answers end the game instead of guessing forever")
    func contradiction() {
        var game = NumberGuess()
        for _ in 0..<20 { game.answer(.lower) }
        #expect(game.isContradictory)
        #expect(game.guess == nil)
        #expect(game.range == nil)
        #expect(game.attempts == 6)
    }

    @Test("The longest game shows the options being halved")
    func longestGame() {
        #expect(NumberGuess.longest.isFound)
        #expect(NumberGuess.longest.optionsPerGuess == [100, 50, 25, 12, 6, 3, 1])
    }
}
