import BryqoDomain
import Foundation
import Testing
@testable import bryco_app

/// Records sleeps and reported issues so retry behavior can be checked without waiting.
@MainActor
private final class Harness {
    var sleeps: [TimeInterval] = []
    var issues: [ContentIssue] = []
    var clock = Date(timeIntervalSince1970: 1_800_000_000)

    func environment(_ client: FakeHTTPClient, cache: ContentCache = tempCache()) -> ContentEnvironment {
        ContentEnvironment(
            service: ContentService(client: client), cache: cache, retryPolicy: RetryPolicy(jitter: { 1 }),
            sleep: { [weak self] seconds in await MainActor.run { self?.sleeps.append(seconds) } },
            now: { [unowned self] in self.clock },
            report: { [weak self] in self?.issues.append($0) }
        )
    }

    func content(_ client: FakeHTTPClient) -> RemoteContent<LessonCatalog> {
        RemoteContent(environment: environment(client), bundled: { LessonCatalog(catalog(version: 1)) })
    }
}

@MainActor
@Suite("Network error handling")
struct NetworkErrorHandlingTests {

    private let ok = FakeHTTPClient.Reply.response(status: 200, body: encoded(catalog(version: 2)))

    @Test("Backoff doubles each retry and is capped")
    func backoff() {
        let policy = RetryPolicy(maxAttempts: 10, baseDelay: 1, maxDelay: 30, jitter: { 1 })

        #expect((1...6).map { policy.delay(beforeRetry: $0) } == [1, 2, 4, 8, 16, 30])
        #expect(policy.delay(beforeRetry: 1, retryAfter: 12) == 12)
        #expect(policy.delay(beforeRetry: 1, retryAfter: 600) == 30)
    }

    @Test("Jitter spreads the delay around the exponential value")
    func jitter() {
        let low = RetryPolicy(jitter: { 0.8 }).delay(beforeRetry: 3)
        let high = RetryPolicy(jitter: { 1.2 }).delay(beforeRetry: 3)

        #expect(low == 3.2)
        #expect(high == 4.8)
    }

    @Test("A timeout is retried with backoff and then succeeds, with nothing reported")
    func timeoutRecovers() async {
        let harness = Harness()
        let client = FakeHTTPClient(sequence: [.failure(.timedOut), .failure(.timedOut), ok])
        let content = harness.content(client)

        await content.refresh()

        #expect(client.requests.count == 3)
        #expect(harness.sleeps == [1, 2])
        #expect(content.current?.version == 2)
        #expect(content.lastFailure == nil)
        #expect(harness.issues.isEmpty)
    }

    @Test("A 5xx that never recovers stops after the last attempt and is reported once")
    func serverErrorGivesUp() async {
        let harness = Harness()
        let client = FakeHTTPClient(.response(status: 503))
        let content = harness.content(client)

        await content.refresh()

        #expect(client.requests.count == 3)
        #expect(harness.issues == [.fetchFailed(.catalog, .server(status: 503), attempts: 3)])
        #expect(content.current?.version == 1)
    }

    @Test("429 waits for the server's Retry-After")
    func rateLimitHonorsRetryAfter() async {
        let harness = Harness()
        let client = FakeHTTPClient(sequence: [.response(status: 429, headers: ["Retry-After": "7"]), ok])
        let content = harness.content(client)

        await content.refresh()

        #expect(harness.sleeps == [7])
        #expect(content.current?.version == 2)
    }

    @Test("4xx and invalid JSON are never retried, only reported", arguments: [
        (FakeHTTPClient.Reply.response(status: 404), NetworkFailure.client(status: 404)),
        (.response(status: 200, body: Data("{".utf8)), .invalidResponse)
    ])
    func permanentFailuresAreNotRetried(reply: FakeHTTPClient.Reply, failure: NetworkFailure) async {
        let harness = Harness()
        let client = FakeHTTPClient(reply)
        let content = harness.content(client)

        await content.refresh()

        #expect(client.requests.count == 1)
        #expect(harness.sleeps.isEmpty)
        #expect(harness.issues == [.fetchFailed(.catalog, failure, attempts: 1)])
    }

    @Test("Offline is not retried or reported; it waits for the connection to come back")
    func offlineWaitsForConnection() async {
        let harness = Harness()
        let client = FakeHTTPClient(sequence: [.failure(.notConnectedToInternet), ok])
        let content = harness.content(client)

        await content.refresh()
        #expect(client.requests.count == 1)
        #expect(content.isWaitingForConnection)
        #expect(harness.issues.isEmpty)

        await content.connectionRestored()
        #expect(client.requests.count == 2)
        #expect(content.current?.version == 2)
        #expect(!content.isWaitingForConnection)
    }

    @Test("Going back online does nothing when no fetch is waiting")
    func connectionRestoredIsIdleWhenNotWaiting() async {
        let client = FakeHTTPClient(ok)
        let content = Harness().content(client)

        await content.connectionRestored()

        #expect(client.requests.isEmpty)
    }

    @Test("Invalid lessons in a valid catalog are reported by id")
    func droppedLessonsAreReported() async {
        let harness = Harness()
        let dto = catalog(version: 2, lessons: [lessonDTO(), lessonDTO("quebrada", steps: [])])
        let content = harness.content(FakeHTTPClient(.response(status: 200, body: encoded(dto))))

        await content.refresh()

        #expect(harness.issues == [.itemsDropped(.catalog, ["quebrada"])])
        #expect(content.current?.version == 2)
    }

    @Test("The stale-content notice appears only after a week without reaching the server")
    func staleNotice() async {
        let harness = Harness()
        let cache = tempCache()
        func repository(_ client: FakeHTTPClient) -> ContentRepository {
            ContentRepository(environment: harness.environment(client, cache: cache))
        }
        let offline = repository(FakeHTTPClient(.failure(.notConnectedToInternet)))

        #expect(!offline.showsStaleContentNotice)
        harness.clock.addTimeInterval(8 * 24 * 60 * 60)
        #expect(offline.showsStaleContentNotice)

        // Reaching the server once (even a 304) clears it, and the next launch remembers.
        let online = repository(FakeHTTPClient(.response(status: 304)))
        await online.refresh()
        #expect(!online.showsStaleContentNotice)
        #expect(!repository(FakeHTTPClient(.response(status: 304))).showsStaleContentNotice)
    }
}
