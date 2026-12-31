import BryqoDomain

enum ChallengeFixtures {
    /// The bigger of two numbers.
    static func biggest(extra: [CodeBlock] = []) -> Challenge {
        Challenge(
            id: "c", title: "O maior", level: .warmUp, topic: .conditions, lessonIds: [], statement: "",
            function: FunctionSignature(name: "maior", parameters: ["a", "b"]),
            blocks: [
                CodeBlock(id: "if", text: "se a ___ b:", gaps: [["<", ">"]]), CodeBlock(id: "a", text: "devolva a"),
                CodeBlock(id: "b", text: "devolva b"), CodeBlock(id: "sum", text: "x = a + b"),
            ] + extra,
            cases: [], solution: [], hint: "", explanation: "", python: ""
        )
    }
}
