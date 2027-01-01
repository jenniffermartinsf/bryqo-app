import Foundation

/// The version people get from the App Store today.
public struct StoreRelease: Equatable, Sendable {
    public let version: AppVersion
    /// The oldest iOS it installs on.
    public let minimumSystem: AppVersion
    public let storeURL: URL

    public init(version: AppVersion, minimumSystem: AppVersion, storeURL: URL) {
        self.version = version
        self.minimumSystem = minimumSystem
        self.storeURL = storeURL
    }
}

/// When to tell someone that there is a new version.
public enum AppUpdateRules {
    /// Someone whose iOS can't install the new version is never told about it.
    public static func shouldOffer(
        _ release: StoreRelease, installed: AppVersion, system: AppVersion
    ) -> Bool {
        release.version > installed && release.minimumSystem <= system
    }
}
