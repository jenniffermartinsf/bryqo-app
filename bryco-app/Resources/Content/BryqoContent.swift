import BryqoDomain

/// The lessons that come inside the app (`catalog.json` in this folder), for previews and tests.
/// The app itself reads them through `ContentRepository`.
nonisolated enum BryqoContent {
    static let allUnits = LessonCatalog.bundled().units
    static let sampleUnit = allUnits.first { $0.id == "internet-page-delivery" }!
}
