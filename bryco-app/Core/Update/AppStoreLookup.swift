import BryqoDomain
import Foundation

/// Asks the App Store's public lookup for the version on sale. It sends only the app's identifier.
struct AppStoreLookup {
    let client: any HTTPClient
    var bundleID = "com.jenniffermartinsf.bryqo"

    /// `nil` when there is no answer: offline, or an app that isn't on the store yet.
    func latestRelease() async -> StoreRelease? {
        var url = URL(string: "https://itunes.apple.com/lookup")!
        // Without the country, the lookup searches only the American store.
        url.append(queryItems: [URLQueryItem(name: "bundleId", value: bundleID), URLQueryItem(name: "country", value: "br")])
        let request = URLRequest(url: url, cachePolicy: .reloadIgnoringLocalCacheData, timeoutInterval: 10)
        guard let (data, response) = try? await client.data(for: request), response.statusCode == 200,
              let app = try? JSONDecoder().decode(Answer.self, from: data).results.first,
              let version = AppVersion(app.version), let minimumSystem = AppVersion(app.minimumOsVersion),
              let storeURL = URL(string: "https://apps.apple.com/app/id\(app.trackId)")
        else { return nil }
        return StoreRelease(version: version, minimumSystem: minimumSystem, storeURL: storeURL)
    }

    private struct Answer: Decodable {
        struct App: Decodable {
            let trackId: Int
            let version: String
            let minimumOsVersion: String
        }

        let results: [App]
    }
}
