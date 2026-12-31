/// A pseudocode value as the content writes it and as the results come out. While a program runs,
/// lists and dictionaries are shared between variables: see `RuntimeValue`.
public enum CodeValue: Hashable, Sendable {
    case whole(Int)
    /// Only with a real decimal part: 5.0 becomes `whole`. Create it with `number(_:)`.
    case decimal(Double)
    case text(String)
    case bool(Bool)
    case items([CodeValue])
    case table(CodeTable)
    /// What a function returns when it ends without `devolva`.
    case nothing

    private static let exactLimit = 9_007_199_254_740_992.0

    public static func number(_ value: Double) -> CodeValue {
        value.rounded(.towardZero) == value && abs(value) <= exactLimit ? .whole(Int(value)) : .decimal(value)
    }

    /// How the person would write the value.
    public var formatted: String {
        switch self {
        case .whole(let value): String(value)
        case .decimal(let value): String(value)
        case .text(let value): "\"\(value)\""
        case .bool(let value): value ? "verdadeiro" : "falso"
        case .items(let items): "[\(items.map(\.formatted).joined(separator: ", "))]"
        case .table(let table):
            "{\(table.entries.map { "\($0.key.formatted): \($0.value.formatted)" }.joined(separator: ", "))}"
        case .nothing: "nada"
        }
    }
}

/// A dictionary that remembers the order of its keys, as in Python. The order shows on screen but
/// doesn't count when comparing.
public struct CodeTable: Hashable, Sendable {
    public struct Entry: Hashable, Sendable {
        public let key: CodeValue
        public let value: CodeValue

        public init(key: CodeValue, value: CodeValue) {
            self.key = key
            self.value = value
        }
    }

    public let entries: [Entry]

    public init(_ entries: [Entry]) { self.entries = entries }

    public static func == (left: CodeTable, right: CodeTable) -> Bool { Set(left.entries) == Set(right.entries) }

    public func hash(into hasher: inout Hasher) { hasher.combine(Set(entries)) }
}
