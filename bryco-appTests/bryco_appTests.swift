//
//  bryco_appTests.swift
//  bryco-appTests
//
//  Created by Jenniffer Martins on 15/07/26.
//

import BryqoDomain
import Testing
import SwiftUI
@testable import bryco_app

@MainActor
struct bryco_appTests {

    @Test func completingLessonAwardsXpOnce() {
        let state = BryqoAppState(inMemory: true)
        let lesson = BryqoContent.sampleUnit.lessons[0]

        state.completeLesson(lesson)
        state.completeLesson(lesson)

        #expect(state.progress.completedLessonIds == [lesson.id])
        #expect(state.progress.xp == lesson.xpReward)
    }

    @Test func lessonsUnlockSequentially() {
        let state = BryqoAppState(inMemory: true)
        let unit = BryqoContent.sampleUnit

        #expect(state.canStartLesson(unit.lessons[0], in: unit))
        #expect(!state.canStartLesson(unit.lessons[1], in: unit))

        state.completeLesson(unit.lessons[0])

        #expect(state.canStartLesson(unit.lessons[1], in: unit))
    }

    @Test func onboardingStoresProfile() {
        let state = BryqoAppState(inMemory: true)

        state.completeOnboarding(
            displayName: "Jenniffer",
            experience: .learning,
            goal: .solidFoundation,
            dailyGoal: .regular
        )

        #expect(state.hasCompletedOnboarding)
        #expect(state.profile?.displayName == "Jenniffer")
        #expect(state.profile?.dailyGoalMinutes == 10)
    }

}
