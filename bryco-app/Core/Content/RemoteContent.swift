import Foundation
import Observation

/// One content file, offline-first: it starts with what is already on the device and only
/// replaces it when a valid, newer file arrives from the network.
///
/// Failures are handled by kind, never shown as "error loading":
/// - offline: no retry now; `connectionRestored()` fetches again when the network is back
/// - timeout, 5xx, 429: retried with exponential backoff (and Retry-After)
/// - 4xx, invalid JSON: not retried; reported to the team, like dropped items
@Observable
final class RemoteContent<Content: VersionedContent> {
    /// `nil` until it's loaded from the device: only the catalog is needed as the app opens.
    private(set) var current: Content?
    private(set) var lastFailure: NetworkFailure?
    /// True after an offline failure, until the connection returns and a refresh succeeds.
    private(set) var isWaitingForConnection = false

    @ObservationIgnored private let environment: ContentEnvironment
    @ObservationIgnored private let bundled: @Sendable () -> Content
    @ObservationIgnored private var isRefreshing = false

    init(environment: ContentEnvironment, bundled: @escaping @Sendable () -> Content = { Content.bundled() }) {
        self.environment = environment
        self.bundled = bundled
    }

    /// Reads the file on this thread, for the content the first screen needs.
    func loadNow() -> Content {
        let content = current ?? Content.newestLocal(in: environment.cache, bundled: bundled())
        current = content
        return content
    }

    func load() async -> Content {
        if let current { return current }
        let loaded = await Self.readLocal(environment.cache, bundled)
        // Another call may have finished first, maybe with a newer download.
        if let current { return current }
        current = loaded
        return loaded
    }

    /// Asks the server for a newer file, retrying transient failures. Safe to call often: it sends
    /// the last ETag, so an unchanged file costs one tiny 304 response.
    /// - Returns: whether the server answered.
    @discardableResult
    func refresh() async -> Bool {
        guard !isRefreshing else { return false }
        isRefreshing = true
        defer { isRefreshing = false }
        _ = await load()

        var attempt = 1
        while true {
            do {
                try await fetch()
                lastFailure = nil
                isWaitingForConnection = false
                return true
            } catch {
                lastFailure = error
                if error == .offline {
                    isWaitingForConnection = true
                    return false
                }
                guard error.isRetryable, attempt < environment.retryPolicy.maxAttempts, !Task.isCancelled else {
                    if error.needsReporting {
                        environment.report(.fetchFailed(Content.file, error, attempts: attempt))
                    }
                    return false
                }
                let retryAfter: TimeInterval? = if case .rateLimited(let seconds) = error { seconds } else { nil }
                do {
                    try await environment.sleep(environment.retryPolicy.delay(beforeRetry: attempt, retryAfter: retryAfter))
                } catch {
                    return false   // cancelled while waiting
                }
                attempt += 1
            }
        }
    }

    /// Called when the device goes back online. Refreshes only if an offline failure left the
    /// content waiting, so a flapping connection doesn't trigger extra requests.
    func connectionRestored() async -> Bool {
        guard isWaitingForConnection else { return false }
        return await refresh()
    }

    private func fetch() async throws(NetworkFailure) {
        let result = try await environment.service.fetch(Content.file, ifNoneMatch: environment.cache.etag(Content.file))
        guard case .updated(let json, let etag) = result else { return }
        guard let content = await Self.decode(json) else { throw .invalidResponse }
        if !content.droppedIds.isEmpty {
            environment.report(.itemsDropped(Content.file, content.droppedIds))
        }
        // Never go back to older content, and never replace lessons with nothing.
        guard !content.isEmpty, content.version >= current?.version ?? 0 else { return }
        environment.cache.save(json, etag: etag, for: Content.file)
        current = content
    }

    @concurrent
    private nonisolated static func readLocal(_ cache: ContentCache, _ bundled: @Sendable () -> Content) async -> Content {
        Content.newestLocal(in: cache, bundled: bundled())
    }

    @concurrent
    private nonisolated static func decode(_ json: Data) async -> Content? {
        try? Content(json: json)
    }
}

/// What the content files share: the server, the cache and how to wait and report.
struct ContentEnvironment {
    var service = ContentService(client: URLSessionHTTPClient())
    var cache = ContentCache.applicationSupport
    var retryPolicy = RetryPolicy()
    var sleep: @Sendable (TimeInterval) async throws -> Void = { try await Task.sleep(for: .seconds($0)) }
    var now: () -> Date = Date.init
    var report: (ContentIssue) -> Void = BryqoAnalytics.recordContentIssue
}
