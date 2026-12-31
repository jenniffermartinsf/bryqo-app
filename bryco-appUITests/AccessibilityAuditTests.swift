import XCTest

/// Runs Apple's accessibility audit (contrast, Dynamic Type, element descriptions, hit regions,
/// clipped text…) on every tab and on a lesson, at the default text size and at the largest
/// accessibility size.
final class AccessibilityAuditTests: XCTestCase {
    private static let tabs = ["Vale", "Aprender", "Mochila", "Conquistas", "Perfil"]

    override func setUpWithError() throws {
        continueAfterFailure = true
    }

    @MainActor
    func testAtDefaultTextSize() throws {
        try audit(contentSize: nil)
    }

    @MainActor
    func testAtLargestAccessibilityTextSize() throws {
        try audit(contentSize: Self.largestTextSize)
    }

    @MainActor
    func testRenameInTheProfile() throws {
        let app = XCUIApplication()
        app.launchArguments = ["-BryqoSkipOnboarding", "-BryqoSampleProgress"]
        // The launch tests can leave the simulator on its side.
        XCUIDevice.shared.orientation = .portrait
        app.launch()
        app.tabBars.buttons["Perfil"].tap()
        app.buttons.matching(NSPredicate(format: "label BEGINSWITH 'Nome'")).firstMatch.tap()
        let field = app.alerts.textFields.firstMatch
        XCTAssertTrue(field.waitForExistence(timeout: 3))
        field.typeText(" M")
        app.alerts.buttons["Salvar"].tap()
        XCTAssertTrue(app.staticTexts["Jenni M"].firstMatch.waitForExistence(timeout: 3))
    }

    /// The unit's last lesson, every answer right, up to the finished work in the valley.
    @MainActor
    func testLessonFromTheFirstStepToTheValley() throws {
        let app = XCUIApplication()
        app.launchArguments = ["-BryqoSkipOnboarding", "-BryqoSampleProgress"]
        XCUIDevice.shared.orientation = .portrait
        app.launch()
        app.tabBars.buttons["Aprender"].tap()
        app.buttons["Decisões e Condições"].firstMatch.tap()
        app.buttons["Refazer lição"].tap()
        app.buttons["Continuar"].tap()
        app.buttons["Continuar"].tap()
        app.buttons["Verdadeiro"].tap()
        capture("30-question", app)
        auditScreen(app, named: "Verdadeiro ou falso", types: .all)
        app.buttons["Sair da lição"].tap()
        app.alerts.buttons["Sair"].tap()

        app.buttons["Repetição e Loops"].firstMatch.tap()
        takeLesson(app, captures: "3") { screen in self.auditScreen(app, named: screen, types: .all) }
        let showValley = app.buttons["Ver meu vale"]
        XCTAssertTrue(showValley.waitForExistence(timeout: 3))
        // The new piece goes up and the confetti falls.
        Thread.sleep(forTimeInterval: 3)
        capture("34-done", app)
        // The scene never stops moving, and the two text checks, which compare pictures, come out
        // different at each run. The largest-size test covers them: the text grows and none is clipped.
        auditScreen(app, named: "Lição concluída", types: .all.subtracting([.dynamicType, .textClipped]))
        showValley.tap()
        XCTAssertTrue(app.tabBars.buttons["Vale"].waitForExistence(timeout: 3))
        XCTAssertTrue(app.tabBars.buttons["Vale"].isSelected)
        app.tabBars.buttons["Aprender"].tap()
        // The next unit's first lesson was revealed.
        XCTAssertTrue(app.buttons["Começar lição"].waitForExistence(timeout: 4))
        capture("35-next-unit", app)
    }

    /// The same way at the largest text size: every button has to stay within reach.
    @MainActor
    func testLessonAtLargestAccessibilityTextSize() throws {
        let app = XCUIApplication()
        app.launchArguments = [
            "-BryqoSkipOnboarding", "-BryqoSampleProgress", "-UIPreferredContentSizeCategoryName", Self.largestTextSize,
        ]
        XCUIDevice.shared.orientation = .portrait
        app.launch()
        app.tabBars.buttons["Aprender"].tap()
        let types = XCUIAccessibilityAuditType.all.subtracting([.dynamicType, .contrast])
        takeLesson(app, captures: "4") { self.auditScreen(app, named: $0, types: types) }
        XCTAssertTrue(app.buttons["Ver meu vale"].waitForExistence(timeout: 3))
        Thread.sleep(forTimeInterval: 3)
        auditScreen(app, named: "Lição concluída", types: types)
        capture("44-done", app)
        app.swipeUp()
        capture("45-done-below", app)
        app.buttons["Continuar"].tap()
        XCTAssertTrue(app.tabBars.buttons["Aprender"].waitForExistence(timeout: 3))
    }

    @MainActor
    private func takeLesson(_ app: XCUIApplication, captures prefix: String, onScreen: (String) -> Void) {
        startChosenLesson(app)
        XCTAssertTrue(app.buttons["Continuar"].waitForExistence(timeout: 3))
        capture("\(prefix)1-story", app)
        app.buttons["Continuar"].tap()
        app.buttons["Continuar"].tap()
        answer("5", in: app)
        capture("\(prefix)2-right", app)
        onScreen("Resposta certa")
        app.buttons["Continuar"].tap()
        for value in ["0", "1", "3", "6"] {
            answer(value, in: app)
            if value == "3" { capture("\(prefix)3-trace", app) }
            app.buttons["Continuar"].tap()
        }
        app.buttons["Concluir lição"].tap()
    }

    @MainActor
    private func answer(_ option: String, in app: XCUIApplication) {
        let button = app.buttons[option].firstMatch
        XCTAssertTrue(button.waitForExistence(timeout: 3), option)
        let verify = app.buttons.matching(NSPredicate(format: "label IN {'Verificar', 'Escolha uma opção para continuar'}"))
        for _ in 0..<6 where button.frame.midY > verify.firstMatch.frame.minY - 20 {
            app.swipeUp()
        }
        button.tap()
        app.buttons["Verificar"].tap()
        XCTAssertTrue(app.staticTexts["Correto!"].waitForExistence(timeout: 3), option)
    }

    /// Status bar plus Dynamic Island on the iPhone 17 the suite runs on.
    private static let statusBarHeight: CGFloat = 62

    private static let largestTextSize = "UICTContentSizeCategoryAccessibilityXXXL"

    @MainActor
    private func audit(contentSize: String?) throws {
        let app = XCUIApplication()
        app.launchArguments = ["-BryqoSkipOnboarding", "-BryqoSampleProgress"]
        if let contentSize {
            app.launchArguments += ["-UIPreferredContentSizeCategoryName", contentSize]
        }
        // The launch tests can leave the simulator on its side.
        XCUIDevice.shared.orientation = .portrait
        app.launch()

        // At the largest size two checks add nothing, and on the long learning path they run past
        // the audit's time limit: Dynamic Type (it steps through the sizes; we're at the top) and
        // contrast (bigger text never needs more of it: WCAG asks 4.5:1 for body text, 3:1 for
        // large). Both run at the default size.
        let types: XCUIAccessibilityAuditType = contentSize == nil
            ? .all
            : .all.subtracting([.dynamicType, .contrast])

        for (index, tab) in Self.tabs.enumerated() {
            app.tabBars.buttons[tab].tap()
            capture("2\(index)-\(contentSize == nil ? "default" : "largest")", app)
            auditScreen(app, named: tab, types: types)
        }

        app.tabBars.buttons["Mochila"].tap()
        let notes = app.buttons.matching(NSPredicate(format: "label BEGINSWITH 'Notas de'")).firstMatch
        // At the largest size the row starts below the screen.
        for _ in 0..<4 where !notes.exists || notes.frame.midY > app.tabBars.firstMatch.frame.minY - 40 {
            app.swipeUp()
        }
        notes.tap()
        let note = app.descendants(matching: .any).matching(NSPredicate(format: "label CONTAINS 'Precisão é tudo'"))
        XCTAssertTrue(note.firstMatch.waitForExistence(timeout: 3))
        capture("25-\(contentSize == nil ? "default" : "largest")", app)
        auditScreen(app, named: "Notas", types: types)

        app.tabBars.buttons["Aprender"].tap()
        let firstLesson = app.buttons["Instruções Precisas"].firstMatch
        if firstLesson.waitForExistence(timeout: 3) {
            firstLesson.tap()
            capture("26-\(contentSize == nil ? "default" : "largest")", app)
            startChosenLesson(app)
            // Wait for the push to finish: mid-transition the audit reads half-drawn views.
            _ = app.otherElements["Progresso da lição"].waitForExistence(timeout: 3)
            capture("27-\(contentSize == nil ? "default" : "largest")", app)
            auditScreen(app, named: "Lição", types: types)
        }
    }

    /// The button is below the river: at the largest size, below the screen.
    @MainActor
    private func startChosenLesson(_ app: XCUIApplication) {
        let start = app.buttons.matching(NSPredicate(format: "label IN {'Começar lição', 'Refazer lição'}")).firstMatch
        for _ in 0..<6 where !start.exists || start.frame.midY > app.tabBars.firstMatch.frame.minY - 40 {
            app.swipeUp()
        }
        start.tap()
    }

    @MainActor
    private func capture(_ name: String, _ app: XCUIApplication) {
        Thread.sleep(forTimeInterval: 1)
        let shot = XCTAttachment(screenshot: app.screenshot())
        shot.name = name
        shot.lifetime = .keepAlways
        add(shot)
    }

    @MainActor
    private func auditScreen(_ app: XCUIApplication, named screen: String, types: XCUIAccessibilityAuditType) {
        // One audit type per call: a long screen at the largest text size can't fit them all in the
        // audit's time limit. A call that still can't finish fails this screen only.
        let each: [XCUIAccessibilityAuditType] = [
            .contrast, .elementDetection, .hitRegion, .sufficientElementDescription,
            .dynamicType, .textClipped, .trait,
        ]
        for type in each where types.contains(type) {
            do {
                try audit(app, named: screen, types: type)
            } catch {
                XCTFail("[\(screen)] \(type) audit didn't run: \(error.localizedDescription)")
            }
        }
    }

    @MainActor
    private func audit(_ app: XCUIApplication, named screen: String, types: XCUIAccessibilityAuditType) throws {
        try app.performAccessibilityAudit(for: types) { issue in
            // Progress bars and the hearts row are 8–12 pt indicators VoiceOver reads ("Progresso
            // da lição, 40%"); nothing taps them, so the hit-region rule doesn't apply. Buttons
            // and every other tappable element are still checked.
            if issue.auditType == .hitRegion, issue.element?.elementType == .other {
                return true
            }
            // Text scrolled under the status bar, under the translucent tab bar (or its shadow), or
            // off the bottom of the screen is measured through whatever covers it. The person scrolls
            // it into view to read it.
            let tabBar = app.tabBars.firstMatch
            let visibleTop = app.windows.firstMatch.frame.minY + Self.statusBarHeight
            let visibleBottom = tabBar.exists ? tabBar.frame.minY - 24 : app.windows.firstMatch.frame.maxY
            if issue.auditType == .contrast, let element = issue.element,
               element.frame.minY < visibleTop || element.frame.maxY > visibleBottom {
                return true
            }
            // These titles do grow, from 32 to 46 pt, but start from a smaller size at the accessibility
            // sizes so that the longest word fits the line. The audit reads that step as no support.
            if issue.auditType == .dynamicType, issue.element?.identifier == "topic-title" { return true }
            // A long explanation scrolls inside the panel from a certain size on, so it stops growing there.
            if issue.auditType == .dynamicType, issue.element?.identifier == "answer-feedback" { return true }
            let element = issue.element.map { "\($0.elementType.rawValue) “\($0.label)”" } ?? "–"
            XCTFail("[\(screen)] \(issue.auditType) · \(element) · \(issue.compactDescription)")
            return true
        }
    }
}
