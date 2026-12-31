import Foundation

public enum DisplayName {
    /// The Firestore rules reject longer names, which would stop the whole backup.
    public static let maxLength = 40
    public static let fallback = "construtor"

    /// The trimmed, limited name, or the fallback when nothing is left.
    public static func sanitize(_ name: String) -> String {
        let result = limited(name.trimmingCharacters(in: .whitespacesAndNewlines))
        return result.isEmpty ? fallback : result
    }

    /// At most `maxLength` Unicode scalars, which is what the rules count, without cutting an
    /// emoji in half: one of them can be several scalars.
    public static func limited(_ name: String) -> String {
        var result = ""
        var count = 0
        for character in name {
            count += character.unicodeScalars.count
            guard count <= maxLength else { break }
            result.append(character)
        }
        return result
    }
}
