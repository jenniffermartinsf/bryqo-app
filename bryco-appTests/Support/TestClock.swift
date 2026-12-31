import Foundation

/// A clock the test moves by hand.
@MainActor
final class TestClock {
    var now = Date(timeIntervalSince1970: 1_782_050_400)

    func advance(days: Int) {
        now = Calendar.current.date(byAdding: .day, value: days, to: now)!
    }
}
