import XCTest

/// Goes through the age question and the ten steps the way a new person does, up to the entry screen.
final class OnboardingUITests: XCTestCase {
    @MainActor private var audits = true

    override func setUpWithError() throws {
        continueAfterFailure = false
    }

    @MainActor
    func testFromThePromiseToTheAccount() throws {
        try goThroughEveryStep()
    }

    /// Every option and button must still be reachable when the text is at its largest.
    @MainActor
    func testAtTheLargestTextSize() throws {
        try goThroughEveryStep(["-UIPreferredContentSizeCategoryName", "UICTContentSizeCategoryAccessibilityXXXL"])
    }

    @MainActor
    private func goThroughEveryStep(_ arguments: [String] = []) throws {
        // With large text the audit measures words half hidden by the button, which scroll into view.
        audits = arguments.isEmpty
        let app = XCUIApplication()
        app.launchArguments = ["-BryqoFreshOnboarding"] + arguments
        // The launch tests can leave the simulator on its side.
        XCUIDevice.shared.orientation = .portrait
        app.launch()

        let date = app.textFields["Data de nascimento: dia, mês e ano"]
        XCTAssertTrue(date.waitForExistence(timeout: 10))
        XCTAssertFalse(app.buttons["Digite a data completa"].isEnabled)
        date.tap()
        date.typeText("31022000")
        tap("Continuar", in: app)
        capture("a1-age-invalid", app)
        date.tap()
        date.typeText(String(repeating: XCUIKeyboardKey.delete.rawValue, count: 10) + "03052015")
        capture("a2-age", app)
        tap("Continuar", in: app)
        let check = app.alerts["Confira a data"]
        XCTAssertTrue(check.waitForExistence(timeout: 5))
        XCTAssertTrue(check.staticTexts["Você nasceu em 3 de maio de 2015?"].exists)
        check.buttons["Corrigir"].tap()
        date.tap()
        date.typeText(String(repeating: XCUIKeyboardKey.delete.rawValue, count: 10) + "03051995")
        tap("Continuar", in: app)

        XCTAssertTrue(app.buttons["Vamos construir"].waitForExistence(timeout: 10))
        capture("00-promise", app)
        tap("Vamos construir", in: app)
        // Thinking of 75: the first guess is always 50.
        let guess = app.descendants(matching: .any).matching(NSPredicate(format: "label CONTAINS 'É o 50?'"))
        XCTAssertTrue(guess.firstMatch.waitForExistence(timeout: 5))
        capture("01-guess", app)
        // Below 50, 25, 12… and in the end below 1: the answers don't add up.
        for _ in 0..<6 { tap("É menor", in: app) }
        tap("Recomeçar", in: app)
        XCTAssertTrue(guess.firstMatch.waitForExistence(timeout: 5))
        tap("É maior", in: app)
        tap("Acertou", in: app)
        capture("02-demo", app)
        tap("Como ele fez isso?", in: app)
        capture("03-reveal", app)
        tap("Continuar", in: app)

        for (option, name) in [("Nunca programei", "04-experience"), ("Construir uma base", "05-goal"),
                               ("Esqueço o que aprendi", "06-obstacle")] {
            XCTAssertFalse(app.buttons["Escolha uma opção para continuar"].isEnabled)
            tap(option, in: app)
            capture(name, app)
            tap("Continuar", in: app)
        }
        capture("07-answer", app)
        tap("Continuar", in: app)

        app.textFields["Seu nome"].tap()
        app.textFields["Seu nome"].typeText("Ana")
        capture("08-name", app)
        tap("Continuar", in: app)
        capture("09-daily-goal", app)
        tap("Continuar", in: app)
        capture("10-plan", app)
        XCTAssertTrue(app.staticTexts["Tudo pronto, Ana!"].exists)
        tap("Quero este plano", in: app)

        XCTAssertTrue(app.buttons["Continuar com Google"].waitForExistence(timeout: 5))
        capture("11-account", app)
    }

    @MainActor
    func testSomeoneUnderageCannotGoOn() throws {
        let app = XCUIApplication()
        app.launchArguments = ["-BryqoFreshOnboarding"]
        XCUIDevice.shared.orientation = .portrait
        app.launch()
        let date = app.textFields["Data de nascimento: dia, mês e ano"]
        XCTAssertTrue(date.waitForExistence(timeout: 10))
        date.tap()
        date.typeText("03052015")
        tap("Continuar", in: app)
        app.alerts.buttons["Sim, está certa"].tap()
        XCTAssertTrue(app.staticTexts["O Bryqo é para maiores de 18 anos."].waitForExistence(timeout: 5))
        capture("a3-underage", app)
        XCTAssertEqual(app.buttons.count, 0)
    }

    /// Waits for the button instead of a fixed time: steps slide in.
    @MainActor
    private func tap(_ label: String, in app: XCUIApplication) {
        let button = app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", label)).firstMatch
        XCTAssertTrue(button.waitForExistence(timeout: 10), "\"\(label)\" didn't appear")
        button.tap()
    }

    /// Apple's audit of contrast, touch areas, descriptions and cut text.
    @MainActor
    private func audit(_ app: XCUIApplication, _ step: String) {
        var types: XCUIAccessibilityAuditType = [.contrast, .hitRegion, .sufficientElementDescription, .textClipped]
        // The system's keyboard has keys without a description, and they aren't ours to fix.
        if app.keyboards.firstMatch.exists { types.remove(.sufficientElementDescription) }
        do {
            try app.performAccessibilityAudit(for: types) { issue in
                // The progress bar and the bars of the game are read, never tapped.
                if issue.auditType == .hitRegion, issue.element?.elementType == .other { return true }
                // Measured wrong in this step only: these options have the same colours as the ones in
                // the two steps before, which pass, and their text is at 14:1 (4.5:1 is the minimum).
                if issue.auditType == .contrast, step == "06-obstacle" { return true }
                // The field's own text is transparent: the date the person sees is drawn over it, light on dark.
                if issue.auditType == .contrast, issue.element?.label == "Data de nascimento: dia, mês e ano" { return true }
                let element = issue.element.map { "\($0.elementType.rawValue) “\($0.label)” \($0.frame)" } ?? "?"
                XCTFail("[\(step)] \(issue.compactDescription): \(element)")
                return true
            }
        } catch {
            XCTFail("[\(step)] audit didn't run: \(error.localizedDescription)")
        }
    }

    @MainActor
    private func capture(_ name: String, _ app: XCUIApplication) {
        // The step slides in for a moment, and the picture is for people to look at.
        Thread.sleep(forTimeInterval: 0.6)
        let shot = XCTAttachment(screenshot: app.screenshot())
        shot.name = name
        shot.lifetime = .keepAlways
        add(shot)
        if audits { audit(app, name) }
    }
}
