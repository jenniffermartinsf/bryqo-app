import Foundation
import Testing
@testable import bryco_app

@MainActor
@Suite("Content service")
struct ContentServiceTests {

    @Test("Each file is fetched by its name, with the ETag kept", arguments: ContentFile.allCases)
    func okResponse(file: ContentFile) async throws {
        let client = FakeHTTPClient(.response(status: 200, body: Data("{}".utf8), headers: ["ETag": "\"v2\""]))
        let result = try await ContentService(client: client).fetch(file, ifNoneMatch: nil)

        #expect(result == .updated(Data("{}".utf8), etag: "\"v2\""))
        #expect(client.requests.first?.url?.lastPathComponent == file.name)
    }

    @Test("The last ETag is sent, and 304 means nothing to download")
    func notModified() async throws {
        let client = FakeHTTPClient(.response(status: 304))
        let result = try await ContentService(client: client).fetch(.catalog, ifNoneMatch: "\"v2\"")

        #expect(result == .notModified)
        #expect(client.requests.first?.value(forHTTPHeaderField: "If-None-Match") == "\"v2\"")
    }

    @Test("Each failure is classified by what to do about it", arguments: [
        (FakeHTTPClient.Reply.response(status: 500), NetworkFailure.server(status: 500)),
        (.response(status: 503), .server(status: 503)),
        (.response(status: 408), .server(status: 408)),
        (.response(status: 429, headers: ["Retry-After": "12"]), .rateLimited(retryAfter: 12)),
        (.response(status: 404), .client(status: 404)),
        (.response(status: 403), .client(status: 403)),
        (.failure(.notConnectedToInternet), .offline),
        (.failure(.networkConnectionLost), .offline),
        (.failure(.timedOut), .timeout)
    ])
    func errors(reply: FakeHTTPClient.Reply, expected: NetworkFailure) async {
        await #expect(throws: expected) {
            try await ContentService(client: FakeHTTPClient(reply)).fetch(.catalog, ifNoneMatch: nil)
        }
    }
}
