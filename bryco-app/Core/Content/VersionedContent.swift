import Foundation

/// The content files. The same name is used inside the app, in the cache and on the server, which
/// is the Android app's repository: one push updates the lessons on both platforms.
nonisolated enum ContentFile: String, CaseIterable, Sendable {
    case catalog, exercises, challenges

    var name: String { "\(rawValue).json" }
}

/// A content file, decoded and validated. Broken items are left out and listed in `droppedIds`:
/// one bad lesson on the server never takes the whole app down.
nonisolated protocol VersionedContent: Equatable, Sendable {
    static var file: ContentFile { get }
    /// Goes up with every change, so an older cached file never replaces a newer one.
    var version: Int { get }
    var isEmpty: Bool { get }
    var droppedIds: [String] { get }

    init(json: Data) throws
}

nonisolated extension VersionedContent {
    /// The copy that comes inside the app. Tests make sure it's there and readable.
    static func bundled() -> Self {
        let url = Bundle.main.url(forResource: file.rawValue, withExtension: "json")!
        return try! Self(json: Data(contentsOf: url))
    }

    /// The last download, or the bundled copy when there's none or the app came with a newer one.
    static func newestLocal(in cache: ContentCache, bundled: Self) -> Self {
        guard let data = cache.load(file), let cached = try? Self(json: data),
              !cached.isEmpty, cached.version >= bundled.version else { return bundled }
        return cached
    }
}
