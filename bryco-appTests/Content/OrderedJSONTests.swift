import Foundation
import Testing
@testable import bryco_app

@MainActor
@Suite("Ordered JSON")
struct OrderedJSONTests {

    @Test("Keys keep the order they were written in")
    func keyOrder() {
        guard case .object(let members) = OrderedJSON(validJSON: Data(#"{"b": 1, "a": {}, "c": []}"#.utf8)) else {
            Issue.record("not an object")
            return
        }
        #expect(members.map(\.key) == ["b", "a", "c"])
    }

    @Test("Escaped text is read like any JSON reader does", arguments: [
        (#""simples""#, "simples"), (#""aspas \" e barra \\""#, #"aspas " e barra \"#),
        (#""linha\nnova""#, "linha\nnova"), (#""\u00e7\u00e3o""#, "ção"), (#""😀""#, "😀"), (#""""#, ""),
    ])
    func texts(json: String, expected: String) {
        guard case .string(let text) = OrderedJSON(validJSON: Data(json.utf8)) else {
            Issue.record("not a text")
            return
        }
        #expect(text == expected)
    }

    @Test("Numbers keep how they were written")
    func numbers() {
        let items = OrderedJSON(validJSON: Data("[1, -2, 3.0, 1e3]".utf8)).items ?? []
        let numbers = items.compactMap { if case .number(let text) = $0 { text } else { nil } }

        #expect(numbers == ["1", "-2", "3.0", "1e3"])
    }
}
