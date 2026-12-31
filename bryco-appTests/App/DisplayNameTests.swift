import BryqoDomain
import Foundation
import Testing
@testable import bryco_app

/// The name the learner types stays inside what the cloud rules (firestore.rules) accept.
@MainActor
@Suite("Display name")
struct DisplayNameTests {
    let state = BryqoAppState(inMemory: true)

    @Test("A long name is kept to the length the cloud rules accept")
    func longNameIsCut() {
        let longName = String(repeating: "a", count: 200)

        state.completeOnboarding(displayName: longName, experience: .neverCoded, goal: .solidFoundation, dailyGoal: .regular)

        #expect(state.profile?.displayName.count == DisplayName.maxLength)
    }

    @Test("A name of emoji is cut by Unicode scalars, which is what the cloud rules count")
    func emojiNameFitsTheRules() {
        let family = "👨‍👩‍👧‍👦"   // one character, seven scalars
        let name = DisplayName.limited(String(repeating: family, count: 40))

        #expect(name.unicodeScalars.count <= DisplayName.maxLength)
        #expect(name.count == DisplayName.maxLength / family.unicodeScalars.count)
    }

    @Test("Spaces around the name are trimmed, and a blank name falls back", arguments: [
        ("  Jenni  ", "Jenni"), ("   ", "construtor"),
    ])
    func nameTrimmed(typed: String, expected: String) {
        state.completeOnboarding(displayName: typed, experience: .neverCoded, goal: .solidFoundation, dailyGoal: .regular)

        #expect(state.profile?.displayName == expected)
    }
}
