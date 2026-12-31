import BryqoDomain
import CoreTransferable
import Foundation
import UniformTypeIdentifiers

/// A copy of the progress for the person to keep. The keys are in Portuguese, as in Android's file:
/// it is for them to read, not only for another program.
nonisolated struct ProgressExport: Codable, Equatable, Sendable {
    struct Review: Codable, Equatable, Sendable {
        let licao: String
        let proxima_revisao: Date
        let memoria: Int
    }

    let nome: String?
    let comecou_em: Date?
    let meta_diaria_em_minutos: Int?
    let xp: Int
    let dias_seguidos: Int
    let licoes_concluidas: [String]
    let conquistas: [String]
    let materiais: [String]
    let dias_de_estudo: [String]
    let revisoes: [Review]

    init(state: UserState, reviews: [ReviewState], lessonTitle: (String) -> String?) {
        let progress = state.progress
        nome = state.profile?.displayName
        comecou_em = state.profile?.accountCreatedDate
        meta_diaria_em_minutos = state.profile?.dailyGoalMinutes
        xp = progress.xp
        dias_seguidos = progress.streakDays
        licoes_concluidas = progress.completedLessonIds.map { lessonTitle($0) ?? $0 }.sorted()
        conquistas = Achievement.all.filter { progress.earnedAchievementIds.contains($0.id) }.map(\.title)
        materiais = progress.earnedMaterials
        dias_de_estudo = progress.activityDates.sorted().map(\.iso)
        revisoes = reviews.sorted { $0.nextReviewAt < $1.nextReviewAt }.map {
            Review(licao: lessonTitle($0.lessonId) ?? $0.lessonId, proxima_revisao: $0.nextReviewAt, memoria: $0.memoryStrength)
        }
    }

    func json() throws -> Data {
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys, .withoutEscapingSlashes]
        encoder.dateEncodingStrategy = .iso8601
        return try encoder.encode(self)
    }
}

nonisolated extension ProgressExport: Transferable {
    static var transferRepresentation: some TransferRepresentation {
        DataRepresentation(exportedContentType: .json) { try $0.json() }
            .suggestedFileName("bryqo-meu-progresso.json")
    }
}
