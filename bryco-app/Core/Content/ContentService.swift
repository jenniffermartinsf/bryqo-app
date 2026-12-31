import Foundation

/// What fetching a content file produced.
nonisolated enum ContentFetchResult: Equatable, Sendable {
    /// A new file arrived (status 200), with its ETag for the next request.
    case updated(Data, etag: String?)
    /// The server confirmed nothing changed since `etag` (status 304).
    case notModified
}

/// Downloads the content files. Pure request/response handling; caching and fallback live in
/// `RemoteContent`.
struct ContentService {
    static let baseURL = URL(string: "https://raw.githubusercontent.com/jenniffermartinsf/bryqo-android-app/main/core/data/src/main/assets/")!

    let client: any HTTPClient
    var baseURL: URL = ContentService.baseURL
    var timeout: TimeInterval = 10

    func fetch(_ file: ContentFile, ifNoneMatch etag: String?) async throws(NetworkFailure) -> ContentFetchResult {
        var request = URLRequest(url: baseURL.appending(path: file.name), cachePolicy: .reloadIgnoringLocalCacheData,
                                 timeoutInterval: timeout)
        request.setValue("application/json", forHTTPHeaderField: "Accept")
        if let etag {
            request.setValue(etag, forHTTPHeaderField: "If-None-Match")
        }

        let data: Data
        let response: HTTPURLResponse
        do {
            (data, response) = try await client.data(for: request)
        } catch let error as URLError {
            throw .from(urlError: error.code)
        } catch {
            throw .server(status: 0)
        }

        switch response.statusCode {
        case 200:
            return .updated(data, etag: response.value(forHTTPHeaderField: "ETag"))
        case 304:
            return .notModified
        default:
            throw .from(
                status: response.statusCode,
                retryAfter: NetworkFailure.retryAfter(header: response.value(forHTTPHeaderField: "Retry-After"))
            )
        }
    }
}
