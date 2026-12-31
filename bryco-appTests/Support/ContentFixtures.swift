import BryqoDomain
import Foundation
@testable import bryco_app

extension BryqoContent {
    static let logicaUnit = allUnits.first { $0.id == "logica-programacao" }!
    static let algoritmosUnit = allUnits.first { $0.id == "algoritmos" }!
}

func encoded(_ catalog: ContentCatalogDTO) -> Data {
    try! JSONEncoder().encode(catalog)
}

func tempCache() -> ContentCache {
    ContentCache(directory: FileManager.default.temporaryDirectory
        .appendingPathComponent("bryqo-content-tests-\(UUID().uuidString)", isDirectory: true))
}

/// A lesson with one valid step, to change one thing at a time.
func lessonDTO(_ id: String = "ok", xpReward: Int = 20, minutes: Int = 4, steps: [StepDTO]? = nil) -> LessonDTO {
    LessonDTO(id: id, title: "T", subtitle: "S", estimatedMinutes: minutes, xpReward: xpReward, materialReward: "M",
              steps: steps ?? [StepDTO(id: "s", kind: "story", title: "t", body: "b")])
}

func catalog(version: Int, title: String = "Do servidor", lessons: [LessonDTO] = [lessonDTO()]) -> ContentCatalogDTO {
    ContentCatalogDTO(version: version, units: [UnitDTO(id: "u", title: title, subtitle: "s", lessons: lessons)])
}
