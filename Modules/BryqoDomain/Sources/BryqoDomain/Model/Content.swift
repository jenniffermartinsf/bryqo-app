/// A unit of the path ("Lógica de programação"), with its lessons in order.
public struct LearningUnit: Identifiable, Equatable, Sendable {
    public let id: String
    public let title: String
    public let subtitle: String
    public let lessons: [Lesson]
    public let track: Track

    public init(id: String, title: String, subtitle: String, lessons: [Lesson], track: Track = .base) {
        self.id = id
        self.title = title
        self.subtitle = subtitle
        self.lessons = lessons
        self.track = track
    }
}

/// A study path, with its own units in order.
public struct Track: Identifiable, Hashable, Sendable {
    public let id: String
    public let title: String
    public let subtitle: String

    public init(id: String, title: String, subtitle: String) {
        self.id = id
        self.title = title
        self.subtitle = subtitle
    }

    /// The track of the units that don't say which one they belong to.
    public static let base = Track(
        id: "base", title: "Base da programação", subtitle: "Do primeiro algoritmo ao banco de dados."
    )
}

public struct Lesson: Identifiable, Hashable, Sendable {
    public let id: String
    public let title: String
    public let subtitle: String
    public let estimatedMinutes: Int
    public let xpReward: Int
    public let materialReward: String
    public let steps: [LessonStep]

    public init(id: String, title: String, subtitle: String, estimatedMinutes: Int, xpReward: Int,
                materialReward: String, steps: [LessonStep]) {
        self.id = id
        self.title = title
        self.subtitle = subtitle
        self.estimatedMinutes = estimatedMinutes
        self.xpReward = xpReward
        self.materialReward = materialReward
        self.steps = steps
    }
}

public struct LessonStep: Identifiable, Hashable, Sendable {
    public let id: String
    public let kind: LessonStepKind
    public let title: String
    public let body: String
    public let exercise: Exercise?
    public let variableTrace: VariableTraceExercise?
    public let binarySearch: BinarySearchExercise?

    public init(id: String, kind: LessonStepKind, title: String, body: String,
                exercise: Exercise? = nil, variableTrace: VariableTraceExercise? = nil,
                binarySearch: BinarySearchExercise? = nil) {
        self.id = id
        self.kind = kind
        self.title = title
        self.body = body
        self.exercise = exercise
        self.variableTrace = variableTrace
        self.binarySearch = binarySearch
    }
}

/// The raw value is the one the content files use.
public enum LessonStepKind: String, Hashable, Sendable {
    case story
    case concept
    case singleChoice
    case trueFalse
    case ordering
    case codeCompletion
    /// "Pense como a máquina": predict variable state line by line.
    case variableTrace
    /// Interactive binary-search playground.
    case binarySearch
    case summary
}

public struct Exercise: Hashable, Sendable {
    public let prompt: String
    public let options: [ExerciseOption]
    public let correctOptionIds: [String]
    public let explanation: String
    public let codeSnippet: CodeSnippet?

    public init(prompt: String, options: [ExerciseOption], correctOptionIds: [String], explanation: String,
                codeSnippet: CodeSnippet? = nil) {
        self.prompt = prompt
        self.options = options
        self.correctOptionIds = correctOptionIds
        self.explanation = explanation
        self.codeSnippet = codeSnippet
    }
}

public struct ExerciseOption: Identifiable, Hashable, Sendable {
    public let id: String
    public let text: String

    public init(id: String, text: String) {
        self.id = id
        self.text = text
    }
}

public struct CodeSnippet: Hashable, Sendable {
    public let code: String
    public let language: CodeLanguage

    public init(code: String, language: CodeLanguage) {
        self.code = code
        self.language = language
    }
}

public enum CodeLanguage: String, Hashable, Sendable {
    case python = "Python"
    case swift = "Swift"
    case javascript = "JavaScript"
    case generic = "Código"
}

/// A pseudocode snippet the learner "executes" in their head, predicting the running state.
public struct VariableTraceExercise: Hashable, Sendable {
    public let intro: String
    public let codeLines: [String]
    public let language: CodeLanguage
    public let steps: [VariableTraceStep]

    public init(intro: String, codeLines: [String], language: CodeLanguage, steps: [VariableTraceStep]) {
        self.intro = intro
        self.codeLines = codeLines
        self.language = language
        self.steps = steps
    }
}

/// One prediction: after a given line runs, what does a variable hold?
public struct VariableTraceStep: Hashable, Sendable {
    /// 0-based index into `codeLines` to spotlight.
    public let highlightedLine: Int
    public let prompt: String
    public let variable: String
    public let options: [String]
    public let correctAnswer: String
    public let explanation: String

    public init(highlightedLine: Int, prompt: String, variable: String, options: [String],
                correctAnswer: String, explanation: String) {
        self.highlightedLine = highlightedLine
        self.prompt = prompt
        self.variable = variable
        self.options = options
        self.correctAnswer = correctAnswer
        self.explanation = explanation
    }
}

public struct BinarySearchExercise: Hashable, Sendable {
    public let intro: String
    /// Sorted ascending.
    public let array: [Int]
    public let target: Int

    public init(intro: String, array: [Int], target: Int) {
        self.intro = intro
        self.array = array
        self.target = target
    }
}
