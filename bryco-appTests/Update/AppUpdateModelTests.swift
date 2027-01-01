import BryqoDomain
import Foundation
import Testing
@testable import bryco_app

@MainActor
@Suite("New version on the App Store")
struct AppUpdateModelTests {
    private let clock = TestClock()

    @Test("A newer version is offered, with the link to its page")
    func newerVersion() async throws {
        let client = FakeHTTPClient(.store(version: "1.1"))
        let model = makeModel(client)
        await model.check()
        #expect(model.offer?.version == AppVersion("1.1"))
        #expect(model.offer?.storeURL == URL(string: "https://apps.apple.com/app/id123"))
        let url = try #require(client.requests.first?.url?.absoluteString)
        #expect(url == "https://itunes.apple.com/lookup?bundleId=com.jenniffermartinsf.bryqo&country=br")
    }

    @Test("Nothing to offer, and nothing breaks", arguments: [
        FakeHTTPClient.Reply.store(version: "1.0"),
        .store(version: "1.1", minimumSystem: "99.0"),
        .response(status: 200, body: Data(#"{"resultCount":0,"results":[]}"#.utf8)),
        .response(status: 200, body: Data("oops".utf8)),
        .response(status: 503),
        .failure(.notConnectedToInternet),
    ])
    func noOffer(reply: FakeHTTPClient.Reply) async {
        let model = makeModel(FakeHTTPClient(reply))
        await model.check()
        #expect(model.offer == nil)
    }

    @Test("After an answer, coming back to the app that day doesn't repeat it; the next day does")
    func answered() async {
        let client = FakeHTTPClient(.store(version: "1.1"))
        let model = makeModel(client)
        await model.check()
        model.wasAnswered()
        #expect(model.offer == nil)

        await model.check()
        #expect(model.offer == nil)
        #expect(client.requests.count == 1)

        clock.advance(days: 1)
        await model.check()
        #expect(model.offer != nil)
    }

    @Test("Opening the app again offers it again")
    func reopened() async {
        let client = FakeHTTPClient(.store(version: "1.1"))
        let model = makeModel(client)
        await model.check()
        model.wasAnswered()

        let reopened = makeModel(client)
        await reopened.check()
        #expect(reopened.offer != nil)
    }

    @Test("A check that failed is made again on the next opening")
    func retries() async {
        let model = makeModel(FakeHTTPClient(sequence: [.failure(.timedOut), .store(version: "1.1")]))
        await model.check()
        #expect(model.offer == nil)
        await model.check()
        #expect(model.offer != nil)
    }

    @Test("This build knows its own version and its iOS")
    func realVersions() async {
        let model = AppUpdateModel(
            lookup: AppStoreLookup(client: FakeHTTPClient(.store(version: "999"))), now: { clock.now }
        )
        await model.check()
        #expect(model.offer != nil)
    }

    private func makeModel(_ client: FakeHTTPClient) -> AppUpdateModel {
        AppUpdateModel(
            lookup: AppStoreLookup(client: client), installed: AppVersion("1.0"), system: AppVersion("26.5"),
            now: { clock.now }
        )
    }
}

private extension FakeHTTPClient.Reply {
    static func store(version: String, minimumSystem: String = "26.5") -> Self {
        .response(status: 200, body: Data("""
        {"resultCount":1,"results":[{"trackId":123,"version":"\(version)","minimumOsVersion":"\(minimumSystem)"}]}
        """.utf8))
    }
}
