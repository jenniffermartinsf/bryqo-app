import BryqoDomain
import Foundation
import Testing

@Suite("New version of the app")
struct AppUpdateTests {
    @Test("Versions compare number by number", arguments: [
        ("1.0", "1.1"), ("1.9", "1.10"), ("1.0", "1.0.1"), ("1.9.9", "2"), ("0.9", "1.0"),
    ])
    func order(older: String, newer: String) throws {
        let older = try #require(AppVersion(older))
        let newer = try #require(AppVersion(newer))
        #expect(older < newer)
        #expect(!(newer < older))
    }

    @Test("Zeros at the end change nothing")
    func trailingZeros() throws {
        let short = try #require(AppVersion("1"))
        let long = try #require(AppVersion("1.0.0"))
        #expect(short == long)
        #expect(short.hashValue == long.hashValue)
        #expect(!(short < long))
    }

    @Test("Anything else is not a version", arguments: ["", "1.", ".1", "1..2", "1.0-beta", "v1", "-1", "99999999999999999999"])
    func invalid(text: String) {
        #expect(AppVersion(text) == nil)
    }

    @Test("Offers only a newer version that this iOS can install", arguments: [
        ("1.0", "1.1", "26.5", true),
        ("1.1", "1.1", "26.5", false),
        ("1.2", "1.1", "26.5", false),
        ("1.0", "1.1", "26.4", false),
    ])
    func offer(installed: String, store: String, system: String, expected: Bool) throws {
        let release = StoreRelease(
            version: try #require(AppVersion(store)), minimumSystem: try #require(AppVersion("26.5")),
            storeURL: try #require(URL(string: "https://apps.apple.com/app/id1"))
        )
        let offers = AppUpdateRules.shouldOffer(
            release, installed: try #require(AppVersion(installed)), system: try #require(AppVersion(system))
        )
        #expect(offers == expected)
    }
}
