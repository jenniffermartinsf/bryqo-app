import BryqoDomain
import Foundation
import Observation

/// Knows whether the App Store has a newer version to offer. It offers each time the app is opened;
/// after an answer, going to another app and back doesn't repeat it. Whoever never closes the app
/// sees it again the next day.
@Observable
final class AppUpdateModel {
    private(set) var offer: StoreRelease?

    /// `nil` in tests and samples, which never reach the store.
    @ObservationIgnored private let lookup: AppStoreLookup?
    @ObservationIgnored private let installed: AppVersion?
    @ObservationIgnored private let system: AppVersion?
    @ObservationIgnored private let now: () -> Date
    @ObservationIgnored private var isChecking = false
    @ObservationIgnored private var answeredOn: CalendarDay?

    init(
        lookup: AppStoreLookup?,
        installed: AppVersion? = .installed,
        system: AppVersion? = .system,
        now: @escaping () -> Date
    ) {
        self.lookup = lookup
        self.installed = installed
        self.system = system
        self.now = now
    }

    /// When the app opens or comes back. A failed check says nothing: the next opening tries again.
    func check() async {
        guard let lookup, let installed, let system, offer == nil, !isChecking, answeredOn != today else { return }
        isChecking = true
        defer { isChecking = false }
        guard let release = await lookup.latestRelease(),
              AppUpdateRules.shouldOffer(release, installed: installed, system: system) else { return }
        offer = release
    }

    /// To update now or to leave it for later.
    func wasAnswered() {
        answeredOn = today
        offer = nil
    }

    private var today: CalendarDay { CalendarDay(now(), in: .current) }

    #if DEBUG
    /// Screenshots and UI tests.
    func offerSample() { offer = .sample }
    #endif
}

private extension AppVersion {
    static var installed: AppVersion? {
        (Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String).flatMap(AppVersion.init)
    }

    static var system: AppVersion? {
        let version = ProcessInfo.processInfo.operatingSystemVersion
        return AppVersion("\(version.majorVersion).\(version.minorVersion).\(version.patchVersion)")
    }
}

#if DEBUG
extension StoreRelease {
    static let sample = StoreRelease(
        version: AppVersion("1.1")!, minimumSystem: AppVersion("26.5")!,
        storeURL: URL(string: "https://apps.apple.com/br/")!
    )
}
#endif
