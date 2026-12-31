import Foundation

/// The last valid download of each content file, its ETag and check dates, kept on disk for
/// offline launches.
nonisolated struct ContentCache: Sendable {
    let directory: URL

    static var applicationSupport: ContentCache {
        let base = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0]
        return ContentCache(directory: base.appendingPathComponent("RemoteContent", isDirectory: true))
    }

    private var lastCheckURL: URL { directory.appendingPathComponent("last-check") }
    private var firstLaunchURL: URL { directory.appendingPathComponent("first-launch") }

    private func jsonURL(_ file: ContentFile) -> URL { directory.appendingPathComponent(file.name) }
    private func etagURL(_ file: ContentFile) -> URL { directory.appendingPathComponent("\(file.rawValue).etag") }

    func load(_ file: ContentFile) -> Data? {
        try? Data(contentsOf: jsonURL(file))
    }

    func etag(_ file: ContentFile) -> String? {
        try? String(contentsOf: etagURL(file), encoding: .utf8)
    }

    func save(_ json: Data, etag: String?, for file: ContentFile) {
        do {
            // Without the old ETag first: if the app closes in the middle, the next launch
            // downloads again instead of trusting an ETag from another file.
            try? FileManager.default.removeItem(at: etagURL(file))
            try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
            try json.write(to: jsonURL(file), options: .atomic)
            try etag?.write(to: etagURL(file), atomically: true, encoding: .utf8)
        } catch {
            // A failed cache write only means the next launch uses older content.
        }
    }

    // MARK: - Dates

    var lastSuccessfulCheck: Date? { readDate(lastCheckURL) }

    func saveLastSuccessfulCheck(_ date: Date) {
        writeDate(date, to: lastCheckURL)
    }

    /// The first time content was loaded on this device; written once.
    func firstLaunch(default date: Date) -> Date {
        if let stored = readDate(firstLaunchURL) { return stored }
        writeDate(date, to: firstLaunchURL)
        return date
    }

    private func readDate(_ url: URL) -> Date? {
        guard let text = try? String(contentsOf: url, encoding: .utf8),
              let seconds = TimeInterval(text.trimmingCharacters(in: .whitespacesAndNewlines)) else { return nil }
        return Date(timeIntervalSince1970: seconds)
    }

    private func writeDate(_ date: Date, to url: URL) {
        try? FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        try? String(date.timeIntervalSince1970).write(to: url, atomically: true, encoding: .utf8)
    }
}
