import Foundation
import Synchronization
@testable import bryco_app

/// Answers requests with canned responses, in order (the last one repeats), and records them.
/// Sendable through a lock, since the client may be called from any isolation.
final class FakeHTTPClient: HTTPClient {
    enum Reply: Sendable {
        case response(status: Int, body: Data = Data(), headers: [String: String] = [:])
        case failure(URLError.Code)
    }

    private struct State {
        var replies: [Reply]
        var requests: [URLRequest] = []
    }

    private let state: Mutex<State>

    var requests: [URLRequest] { state.withLock { $0.requests } }

    init(_ reply: Reply) { state = Mutex(State(replies: [reply])) }
    init(sequence: [Reply]) { state = Mutex(State(replies: sequence)) }

    func data(for request: URLRequest) async throws -> (Data, HTTPURLResponse) {
        let reply = state.withLock { state in
            state.requests.append(request)
            return state.replies.count > 1 ? state.replies.removeFirst() : state.replies[0]
        }
        switch reply {
        case .failure(let code):
            throw URLError(code)
        case .response(let status, let body, let headers):
            let response = HTTPURLResponse(url: request.url!, statusCode: status, httpVersion: "HTTP/1.1", headerFields: headers)!
            return (body, response)
        }
    }
}
