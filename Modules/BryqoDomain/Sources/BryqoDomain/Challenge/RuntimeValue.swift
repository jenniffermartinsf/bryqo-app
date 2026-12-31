/// A value while the program runs. Lists and dictionaries are classes on purpose: two variables
/// can hold the same list, as in Python.
enum RuntimeValue {
    case whole(Int)
    case decimal(Double)
    case text(String)
    case bool(Bool)
    case items(ItemList)
    case table(Table)
    case nothing

    final class ItemList {
        var items: [RuntimeValue]
        init(_ items: [RuntimeValue]) { self.items = items }
    }

    /// Keeps the keys in the order they arrived.
    final class Table {
        private(set) var keys: [Key] = []
        private var values: [Key: RuntimeValue] = [:]

        var count: Int { keys.count }

        subscript(key: Key) -> RuntimeValue? { values[key] }

        func set(_ value: RuntimeValue, for key: Key) {
            if values.updateValue(value, forKey: key) == nil { keys.append(key) }
        }
    }

    /// Only numbers, texts and true/false can be keys.
    enum Key: Hashable {
        case whole(Int)
        case decimal(Double)
        case text(String)
        case bool(Bool)

        var value: RuntimeValue {
            switch self {
            case .whole(let value): .whole(value)
            case .decimal(let value): .decimal(value)
            case .text(let value): .text(value)
            case .bool(let value): .bool(value)
            }
        }
    }

    static func number(_ value: Double) -> RuntimeValue {
        if case .whole(let whole) = CodeValue.number(value) { .whole(whole) } else { .decimal(value) }
    }

    /// `nil` for lists, dictionaries and nothing.
    var key: Key? {
        switch self {
        case .whole(let value): .whole(value)
        case .decimal(let value): .decimal(value)
        case .text(let value): .text(value)
        case .bool(let value): .bool(value)
        case .items, .table, .nothing: nil
        }
    }
}
