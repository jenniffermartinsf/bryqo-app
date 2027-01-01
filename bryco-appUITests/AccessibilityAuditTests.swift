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

    @MainActor
    func testDeleteAccountAtDefaultTextSize() throws {
        deleteAccount(contentSize: nil, captures: "7", types: .all)
    }

    @MainActor
    func testDeleteAccountAtLargestAccessibilityTextSize() throws {
        deleteAccount(
            contentSize: Self.largestTextSize, captures: "8",
            types: XCUIAccessibilityAuditType.all.subtracting([.dynamicType, .contrast])
        )
    }

    /// With the made-up account: a wrong password, the right one, and holding the button to the end.
    @MainActor
    private func deleteAccount(contentSize: String?, captures prefix: String, types: XCUIAccessibilityAuditType) {
        let app = XCUIApplication()
        app.launchArguments = ["-BryqoSkipOnboarding", "-BryqoSampleProgress", "-BryqoStillScene"]
        if let contentSize { app.launchArguments += ["-UIPreferredContentSizeCategoryName", contentSize] }
        XCUIDevice.shared.orientation = .portrait
        app.launch()
        app.tabBars.buttons["Perfil"].tap()
        tapRow("Excluir conta", in: app, capturing: "\(prefix)0-profile")

        let password = app.secureTextFields["Digite sua senha para confirmar"]
        XCTAssertTrue(password.waitForExistence(timeout: 3))
        capture("\(prefix)1-identity", app)
        auditScreen(app, named: "Excluir conta", types: types)
        for (text, shot) in [("errada", "2-wrong"), ("certa", "3-final")] {
            for _ in 0..<4 where !password.isHittable { app.swipeUp() }
            password.tap()
            password.typeText(text + "\n")
            Thread.sleep(forTimeInterval: 1)
            capture("\(prefix)\(shot)", app)
        }
        auditScreen(app, named: "Excluir para sempre", types: types)
        let hold = app.buttons["Excluir para sempre"]
        for _ in 0..<6 where !hold.isHittable { app.swipeUp() }
        // Letting go early deletes nothing.
        hold.press(forDuration: 0.5)
        XCTAssertTrue(hold.exists)
        hold.press(forDuration: 2.2)
        XCTAssertTrue(app.textFields["Data de nascimento: dia, mês e ano"].waitForExistence(timeout: 8))
        capture("\(prefix)4-deleted", app)
    }

    @MainActor
    func testPaywallAtDefaultTextSize() throws {
        paywall(contentSize: nil, captures: "9", types: .all)
    }

    @MainActor
    func testPaywallAtLargestAccessibilityTextSize() throws {
        paywall(
            contentSize: Self.largestTextSize, captures: "10",
            types: XCUIAccessibilityAuditType.all.subtracting([.dynamicType, .contrast])
        )
    }

    /// With the made-up store: the account is within reach, and buying opens the app.
    @MainActor
    private func paywall(contentSize: String?, captures prefix: String, types: XCUIAccessibilityAuditType) {
        let app = XCUIApplication()
        app.launchArguments = [
            "-BryqoSkipOnboarding", "-BryqoSampleProgress", "-BryqoStillScene", "-BryqoSubscription", "inactive",
        ]
        if let contentSize { app.launchArguments += ["-UIPreferredContentSizeCategoryName", contentSize] }
        XCUIDevice.shared.orientation = .portrait
        app.launch()
        let subscribe = app.buttons.matching(NSPredicate(format: "label BEGINSWITH 'Assinar por'")).firstMatch
        XCTAssertTrue(subscribe.waitForExistence(timeout: 5))
        XCTAssertFalse(app.tabBars.firstMatch.exists)
        Thread.sleep(forTimeInterval: 3)
        capture("\(prefix)0-paywall", app)
        auditScreen(app, named: "Paywall", types: types)

        let account = app.buttons["Minha conta"]
        for _ in 0..<8 where !account.exists || account.frame.midY > subscribe.frame.minY - 20 { app.swipeUp() }
        capture("\(prefix)1-paywall-end", app)
        auditScreen(app, named: "Fim do paywall", types: types)
        // The Dynamic Type audit goes back to the top.
        for _ in 0..<8 where account.frame.midY > subscribe.frame.minY - 20 { app.swipeUp() }
        account.tap()
        let signOut = app.buttons["Sair da conta"]
        XCTAssertTrue(signOut.waitForExistence(timeout: 3))
        capture("\(prefix)2-account", app)
        auditScreen(app, named: "Minha conta", types: types)
        for _ in 0..<8 where !app.buttons["Excluir conta"].isHittable { app.swipeUp() }
        XCTAssertTrue(app.buttons["Excluir conta"].isHittable)
        app.navigationBars.buttons.firstMatch.tap()

        let monthly = app.buttons.matching(NSPredicate(format: "label BEGINSWITH 'Mensal'")).firstMatch
        XCTAssertTrue(monthly.waitForExistence(timeout: 3))
        for _ in 0..<8 where monthly.frame.midY < 130 { app.swipeDown() }
        monthly.tap()
        XCTAssertTrue(subscribe.label.hasSuffix("/mês"))
        subscribe.tap()
        XCTAssertTrue(app.buttons["Assinatura ativa!"].waitForExistence(timeout: 5))
        XCTAssertTrue(app.tabBars.buttons["Vale"].waitForExistence(timeout: 5))
        app.tabBars.buttons["Perfil"].firstMatch.tap()
        let plan = app.descendants(matching: .any).matching(NSPredicate(format: "label CONTAINS 'Plano mensal'"))
        XCTAssertTrue(plan.firstMatch.waitForExistence(timeout: 3))
        for _ in 0..<8 where plan.firstMatch.frame.midY > app.frame.midY { app.swipeUp() }
        capture("\(prefix)3-subscribed", app)
    }

    /// The unit's last lesson, every answer right, up to the finished work in the valley.
    @MainActor
    func testLessonFromTheFirstStepToTheValley() throws {
        let app = XCUIApplication()
        app.launchArguments = ["-BryqoSkipOnboarding", "-BryqoSampleProgress", "-BryqoStillScene"]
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
        auditScreen(app, named: "Lição concluída", types: .all)
        showValley.tap()
        XCTAssertTrue(app.tabBars.buttons["Vale"].waitForExistence(timeout: 3))
        XCTAssertTrue(app.tabBars.buttons["Vale"].isSelected)
        app.tabBars.buttons["Aprender"].tap()
        // The next unit's first lesson was revealed.
        XCTAssertTrue(app.buttons["Começar lição"].waitForExistence(timeout: 4))
        capture("35-next-unit", app)
    }

    @MainActor
    func testReminderOfferAfterALesson() throws {
        reminderOffer(contentSize: nil, captures: "8", types: .all.subtracting(.textClipped))
    }

    @MainActor
    func testReminderOfferAtLargestAccessibilityTextSize() throws {
        reminderOffer(
            contentSize: Self.largestTextSize, captures: "9",
            types: XCUIAccessibilityAuditType.all.subtracting([.dynamicType, .contrast, .textClipped])
        )
    }

    /// After the first lesson that keeps a streak, the reminder is offered once, and "Agora não" goes on.
    /// The clipping audit stays out: in a sheet as tall as its content it reports every text, even the
    /// ones the captures show whole. At the largest size the offer scrolls down to its last button.
    @MainActor
    private func reminderOffer(contentSize: String?, captures prefix: String, types: XCUIAccessibilityAuditType) {
        let app = XCUIApplication()
        app.launchArguments = [
            "-BryqoSkipOnboarding", "-BryqoSampleProgress", "-BryqoStillScene", "-BryqoReminderOffer",
        ]
        if let contentSize { app.launchArguments += ["-UIPreferredContentSizeCategoryName", contentSize] }
        XCUIDevice.shared.orientation = .portrait
        app.launch()
        app.tabBars.buttons["Aprender"].tap()
        if contentSize == nil { app.buttons["Repetição e Loops"].firstMatch.tap() }
        takeLesson(app, captures: prefix) { _ in }
        XCTAssertTrue(app.buttons["Ver meu vale"].waitForExistence(timeout: 3))
        app.buttons["Continuar"].tap()
        XCTAssertTrue(app.staticTexts["Quer que o Brix te lembre?"].waitForExistence(timeout: 3))
        Thread.sleep(forTimeInterval: 1)
        capture("\(prefix)4-reminder", app)
        auditScreen(app, named: "Oferta do lembrete", types: types)
        let later = app.buttons["Agora não"]
        for _ in 0..<4 where !later.isHittable { app.swipeUp() }
        capture("\(prefix)5-reminder-below", app)
        later.tap()
        XCTAssertTrue(app.tabBars.buttons["Aprender"].waitForExistence(timeout: 3))
    }

    /// The new version is offered on opening, and "Agora não" leaves the person where they were.
    @MainActor
    func testUpdateOffer() throws {
        updateOffer(
            contentSize: nil, capture: "96-update",
            // It also reports the dimmed text behind the sheet, which VoiceOver rightly can't reach.
            types: XCUIAccessibilityAuditType.all.subtracting([.textClipped, .elementDetection])
        )
    }

    @MainActor
    func testUpdateOfferAtLargestAccessibilityTextSize() throws {
        updateOffer(
            contentSize: Self.largestTextSize, capture: "97-update-large",
            types: XCUIAccessibilityAuditType.all.subtracting([.dynamicType, .contrast, .textClipped])
        )
    }

    @MainActor
    private func updateOffer(contentSize: String?, capture name: String, types: XCUIAccessibilityAuditType) {
        let app = XCUIApplication()
        app.launchArguments = [
            "-BryqoSkipOnboarding", "-BryqoSampleProgress", "-BryqoStillScene", "-BryqoUpdateOffer",
        ]
        if let contentSize { app.launchArguments += ["-UIPreferredContentSizeCategoryName", contentSize] }
        XCUIDevice.shared.orientation = .portrait
        app.launch()
        XCTAssertTrue(app.staticTexts["Tem versão nova do Bryqo"].waitForExistence(timeout: 10))
        Thread.sleep(forTimeInterval: 1)
        capture(name, app)
        auditScreen(app, named: "Versão nova", types: types)
        let later = app.buttons["Agora não"]
        for _ in 0..<4 where !later.isHittable { app.swipeUp() }
        capture("\(name)-below", app)
        later.tap()
        XCTAssertTrue(app.staticTexts["Tem versão nova do Bryqo"].waitForNonExistence(timeout: 3))
        XCTAssertTrue(app.tabBars.buttons["Aprender"].isHittable)
    }

    /// The same way at the largest text size: every button has to stay within reach.
    @MainActor
    func testLessonAtLargestAccessibilityTextSize() throws {
        let app = XCUIApplication()
        app.launchArguments = [
            "-BryqoSkipOnboarding", "-BryqoSampleProgress", "-BryqoStillScene", "-UIPreferredContentSizeCategoryName", Self.largestTextSize,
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
    func testPracticeAtDefaultTextSize() throws {
        practice(contentSize: nil, captures: "5", types: .all)
    }

    @MainActor
    func testPracticeAtLargestAccessibilityTextSize() throws {
        practice(
            contentSize: Self.largestTextSize, captures: "6",
            types: XCUIAccessibilityAuditType.all.subtracting([.dynamicType, .contrast])
        )
    }

    /// The training up to its last screen, then a challenge solved in the workshop and the reviews.
    @MainActor
    private func practice(contentSize: String?, captures prefix: String, types: XCUIAccessibilityAuditType) {
        let app = XCUIApplication()
        app.launchArguments = ["-BryqoSkipOnboarding", "-BryqoSampleProgress", "-BryqoStillScene"]
        if let contentSize { app.launchArguments += ["-UIPreferredContentSizeCategoryName", contentSize] }
        XCUIDevice.shared.orientation = .portrait
        app.launch()
        app.tabBars.buttons["Vale"].tap()
        tapRow("Treino do dia", in: app, capturing: "\(prefix)0-valley")
        for question in 1...4 {
            let verify = app.buttons["Escolha uma opção para continuar"]
            XCTAssertTrue(verify.waitForExistence(timeout: 4))
            if question == 1 {
                capture("\(prefix)1-question", app)
                auditScreen(app, named: "Pergunta", types: types)
            }
            // Any option will do: a mistake costs nothing.
            let options = app.scrollViews.firstMatch.buttons
            let option = options.element(boundBy: 0)
            for _ in 0..<6 where option.frame.midY > verify.frame.minY - 20 { app.swipeUp() }
            option.tap()
            app.buttons["Verificar"].tap()
            let next = app.buttons["Continuar"]
            XCTAssertTrue(next.waitForExistence(timeout: 3))
            if question == 1 { capture("\(prefix)2-answer", app) }
            next.tap()
        }
        let skip = app.buttons["Pular desafio"]
        XCTAssertTrue(skip.waitForExistence(timeout: 3))
        skip.tap()
        XCTAssertTrue(app.buttons["Treinar mais"].waitForExistence(timeout: 3))
        capture("\(prefix)3-training-done", app)
        auditScreen(app, named: "Treino concluído", types: types)
        app.buttons["Voltar"].tap()

        app.tabBars.buttons["Aprender"].tap()
        tapRow("Oficina do Brix", in: app, capturing: "\(prefix)4-learn")
        XCTAssertTrue(app.staticTexts["Oficina do Brix"].waitForExistence(timeout: 3))
        capture("\(prefix)5-workshop", app)
        auditScreen(app, named: "Oficina", types: types)
        tapRow("Par ou ímpar", in: app)
        let run = app.buttons["Executar"]
        XCTAssertTrue(run.waitForExistence(timeout: 3))
        capture("\(prefix)6-challenge", app)
        auditScreen(app, named: "Desafio", types: types)
        for block in ["se número % 2 == lacuna:", "devolva verdadeiro", "devolva falso"] {
            tapBlock(block, in: app, above: run)
        }
        run.tap()
        XCTAssertTrue(app.descendants(matching: .any)["run-result"].firstMatch.waitForExistence(timeout: 3))
        capture("\(prefix)7-not-ready", app)
        auditScreen(app, named: "Código incompleto", types: types)
        let gap = app.buttons["Lacuna vazia. Toque para escolher."]
        for _ in 0..<6 where gap.frame.midY < 130 { app.swipeDown() }
        gap.tap()
        app.buttons["0"].tap()
        run.tap()
        XCTAssertTrue(app.staticTexts["Seu código funciona!"].waitForExistence(timeout: 4))
        capture("\(prefix)8-solved", app)
        auditScreen(app, named: "Desafio resolvido", types: types)
        app.buttons["Concluir"].tap()
        XCTAssertTrue(app.staticTexts["1 de 40 desafios resolvidos"].waitForExistence(timeout: 3))
        // Lets the challenge finish going back into its row.
        Thread.sleep(forTimeInterval: 1)

        app.open(URL(string: "bryqo://review")!)
        XCTAssertTrue(app.staticTexts["Revisões"].waitForExistence(timeout: 5))
        capture("\(prefix)9-reviews", app)
        auditScreen(app, named: "Revisões", types: types)
    }

    /// Finds a row that may start below the screen.
    @MainActor
    private func tapRow(_ title: String, in app: XCUIApplication, capturing name: String? = nil) {
        let row = app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", title)).firstMatch
        _ = row.waitForExistence(timeout: 3)
        for _ in 0..<10 where !row.exists || row.frame.midY > app.frame.maxY - 130 { app.swipeUp() }
        if let name { capture(name, app) }
        row.tap()
    }

    /// The tray is below the code, which grows with each block.
    @MainActor
    private func tapBlock(_ label: String, in app: XCUIApplication, above bar: XCUIElement) {
        let block = app.buttons[label].firstMatch
        for _ in 0..<8 where !block.exists || block.frame.midY > bar.frame.minY - 20 { app.swipeUp() }
        block.tap()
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
