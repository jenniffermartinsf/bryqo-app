import Foundation

/// JSON that remembers the order of the keys, which Foundation's decoders don't.
nonisolated indirect enum OrderedJSON {
    case null
    case bool(Bool)
    /// The number as written, so whole numbers stay whole.
    case number(String)
    case string(String)
    case array([OrderedJSON])
    case object([(key: String, value: OrderedJSON)])

    /// - Parameter validJSON: a text `JSONDecoder` has already accepted: this reader doesn't look
    ///   for mistakes.
    init(validJSON: Data) {
        var reader = Reader(bytes: Array(validJSON))
        self = reader.value()
    }

    var items: [OrderedJSON]? {
        if case .array(let items) = self { items } else { nil }
    }

    subscript(key: String) -> OrderedJSON? {
        guard case .object(let members) = self else { return nil }
        return members.first { $0.key == key }?.value
    }

    private struct Reader {
        let bytes: [UInt8]
        private var position = 0

        init(bytes: [UInt8]) { self.bytes = bytes }

        mutating func value() -> OrderedJSON {
            switch next() {
            case UInt8(ascii: "{"):
                position += 1
                var members: [(key: String, value: OrderedJSON)] = []
                while let first = next(), first != UInt8(ascii: "}") {
                    position += 1
                    let key = string()
                    _ = next()   // the colon
                    position += 1
                    members.append((key, value()))
                }
                position += 1
                return .object(members)
            case UInt8(ascii: "["):
                position += 1
                var items: [OrderedJSON] = []
                while let first = next(), first != UInt8(ascii: "]") {
                    items.append(value())
                }
                position += 1
                return .array(items)
            case UInt8(ascii: "\""):
                position += 1
                return .string(string())
            default:
                return literal()
            }
        }

        /// The first byte that isn't white space or a comma.
        private mutating func next() -> UInt8? {
            while position < bytes.count {
                let byte = bytes[position]
                switch byte {
                case UInt8(ascii: " "), UInt8(ascii: "\n"), UInt8(ascii: "\r"), UInt8(ascii: "\t"), UInt8(ascii: ","):
                    position += 1
                default:
                    return byte
                }
            }
            return nil
        }

        /// The text after an opening quote, up to the closing one.
        private mutating func string() -> String {
            let start = position
            var hasEscapes = false
            while position < bytes.count, bytes[position] != UInt8(ascii: "\"") {
                if bytes[position] == UInt8(ascii: "\\") {
                    hasEscapes = true
                    position += 1
                }
                position += 1
            }
            let content = bytes[start..<min(position, bytes.count)]
            position += 1
            guard hasEscapes else { return String(decoding: content, as: UTF8.self) }
            let quoted = Data([UInt8(ascii: "\"")] + content + [UInt8(ascii: "\"")])
            return (try? JSONDecoder().decode(String.self, from: quoted)) ?? ""
        }

        private mutating func literal() -> OrderedJSON {
            let start = position
            let ends = Set(",]} \n\r\t".utf8)
            while position < bytes.count, !ends.contains(bytes[position]) { position += 1 }
            switch String(decoding: bytes[start..<position], as: UTF8.self) {
            case "true": return .bool(true)
            case "false": return .bool(false)
            case "null": return .null
            case let number: return .number(number)
            }
        }
    }
}
