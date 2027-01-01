/// A version such as `1.4.2`, compared number by number: 1.10 comes after 1.9, and 1.0 is 1.0.0.
public struct AppVersion: Comparable, Hashable, Sendable, CustomStringConvertible {
    public let description: String
    private let numbers: [Int]

    /// `nil` for anything that isn't numbers between dots.
    public init?(_ text: String) {
        let parts = text.split(separator: ".", omittingEmptySubsequences: false)
        let numbers = parts.compactMap { part in
            part.allSatisfy { $0.isASCII && $0.isNumber } ? Int(part) : nil
        }
        guard numbers.count == parts.count else { return nil }
        description = text
        self.numbers = Array(numbers.reversed().drop { $0 == 0 }.reversed())
    }

    public static func == (left: AppVersion, right: AppVersion) -> Bool { left.numbers == right.numbers }

    public static func < (left: AppVersion, right: AppVersion) -> Bool {
        left.numbers.lexicographicallyPrecedes(right.numbers)
    }

    public func hash(into hasher: inout Hasher) { hasher.combine(numbers) }
}
