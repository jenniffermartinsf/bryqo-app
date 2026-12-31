//
//  bryco_appUITestsLaunchTests.swift
//  bryco-appUITests
//
//  Created by Jenniffer Martins on 15/07/26.
//

import XCTest

final class bryco_appUITestsLaunchTests: XCTestCase {

    override class var runsForEachTargetApplicationUIConfiguration: Bool {
        true
    }

    override func setUpWithError() throws {
        continueAfterFailure = false
    }

    @MainActor
    func testLaunch() throws {
        let app = XCUIApplication()
        app.launch()

        // Insert steps here to perform after app launch but before taking a screenshot,
        // such as logging into a test account or navigating somewhere in the app
        // XCUIAutomation Documentation
        // https://developer.apple.com/documentation/xcuiautomation

        let attachment = XCTAttachment(screenshot: app.screenshot())
        attachment.name = "Launch Screen"
        attachment.lifetime = .keepAlways
        add(attachment)
    }

    @MainActor
    func testSplashGivesWayToTheApp() throws {
        let app = XCUIApplication()
        app.launch()

        // The splash hides the app from VoiceOver while it covers it, so finding a button to tap
        // means it is gone. (It can't be checked while on screen: XCTest waits for it to settle.)
        // Whatever comes first (onboarding, sign in or the tabs), there is something to tap.
        XCTAssertTrue(app.buttons.firstMatch.waitForExistence(timeout: 5))
        XCTAssertTrue(app.buttons.firstMatch.isHittable)
    }
}
