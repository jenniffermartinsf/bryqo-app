import BryqoDomain
import Foundation
import Testing
@testable import bryco_app

@MainActor
@Suite("Remote content")
struct RemoteContentTests {
    /// What came inside the app, at version 1.
    private nonisolated static let bundled = LessonCatalog(catalog(version: 1, title: "Do app"))

    private func makeContent(_ client: FakeHTTPClient, cache: ContentCache = tempCache()) -> RemoteContent<LessonCatalog> {
        RemoteContent(
            environment: ContentEnvironment(
                service: ContentService(client: client), cache: cache, sleep: { _ in }, report: { _ in }
            ),
            bundled: { Self.bundled }
        )
    }

    @Test("Starts with the bundled content before any network call")
    func startsWithBundled() {
        let client = FakeHTTPClient(.failure(.notConnectedToInternet))

        #expect(makeContent(client).loadNow() == Self.bundled)
        #expect(client.requests.isEmpty)
    }

    @Test("A newer file replaces the content and is cached for the next launch")
    func newerFile() async {
        let cache = tempCache()
        let content = makeContent(
            FakeHTTPClient(.response(status: 200, body: encoded(catalog(version: 2)), headers: ["ETag": "\"v2\""])),
            cache: cache
        )
        await content.refresh()

        #expect(content.current?.version == 2)
        #expect(content.current?.units.first?.title == "Do servidor")

        // Next launch, offline: the cached file is used and the ETag is sent.
        let offline = FakeHTTPClient(.failure(.notConnectedToInternet))
        let relaunched = makeContent(offline, cache: cache)
        #expect(relaunched.loadNow().units.first?.title == "Do servidor")
        await relaunched.refresh()
        #expect(offline.requests.first?.value(forHTTPHeaderField: "If-None-Match") == "\"v2\"")
    }

    @Test("Offline or a broken server keeps the current content", arguments: [
        FakeHTTPClient.Reply.failure(.notConnectedToInternet),
        .response(status: 503),
        .response(status: 200, body: Data("{".utf8))
    ])
    func failureKeepsContent(reply: FakeHTTPClient.Reply) async {
        let content = makeContent(FakeHTTPClient(reply))
        await content.refresh()

        #expect(content.current == Self.bundled)
        #expect(content.lastFailure != nil)
    }

    @Test("An older file, or one with nothing valid, is ignored", arguments: [
        catalog(version: 0), ContentCatalogDTO(version: 9, units: []),
    ])
    func olderOrEmpty(dto: ContentCatalogDTO) async {
        let content = makeContent(FakeHTTPClient(.response(status: 200, body: encoded(dto))))
        await content.refresh()

        #expect(content.current == Self.bundled)
    }

    @Test("A cache older than the app's own copy, or unreadable, is ignored", arguments: [
        encoded(catalog(version: 0)), Data("{".utf8),
    ])
    func staleCache(json: Data) {
        let cache = tempCache()
        cache.save(json, etag: nil, for: .catalog)

        #expect(makeContent(FakeHTTPClient(.response(status: 304)), cache: cache).loadNow() == Self.bundled)
    }

    @Test("The repository loads the three files from the app")
    func repository() async {
        let repository = ContentRepository(environment: ContentEnvironment(cache: tempCache()))

        #expect(repository.units.count == 25)
        #expect(await repository.questions().count == 425)
        #expect(await repository.challenges().count == 40)
    }
}
