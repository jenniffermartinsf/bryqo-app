import Foundation

/// Everything the app keeps about the person, for the copy they ask for. The keys are in Portuguese,
/// the same as in Android's file: it is for the person to read, not only for another program.
nonisolated struct PersonalData: Encodable, Equatable, Sendable {
    struct About: Encodable, Equatable, Sendable {
        var app = "Bryqo"
        let gerado_em: Date
        var observacao = "Este arquivo reúne o que o app guarda neste aparelho e na sua conta. "
            + "Os dados técnicos de acesso são enviados por e-mail: escreva para contato@bryqo.com.br."
    }

    struct Login: Encodable, Equatable, Sendable {
        let codigo: String
        let email: String?
        let nome: String?
        let endereco_da_foto_do_google: URL?
        let criada_em: Date?
        let ultimo_acesso_em: Date?
    }

    struct Choices: Encodable, Equatable, Sendable {
        let nome: String?
        let experiencia: String?
        let objetivo: String?
        let meta_diaria_em_minutos: Int?
        let o_que_mais_travou: String?
        let lembrete_diario: Bool
        let tem_foto_neste_aparelho: Bool
        let foto_guardada_na_conta: Bool
        let comecou_em: Date?
    }

    struct Progress: Encodable, Equatable, Sendable {
        let xp: Int
        let sequencia_em_dias: Int
        let protecoes_de_sequencia: Int
        let coracoes: Int
        let ultimo_dia_de_estudo: String?
        let minutos_estudados_hoje: Int
        let xp_ganho_hoje: Int
        let licoes_concluidas: [String]
        let licoes_sem_erros: Int
        let materiais: [String]
        let conquistas: [String]
        let dias_de_estudo: [String]
        let xp_por_dia: [String: Int]
    }

    struct Lesson: Encodable, Equatable, Sendable {
        let licao: String
        let concluida_em: Date?
        let erros: Int
    }

    struct Review: Encodable, Equatable, Sendable {
        let licao: String
        let repeticoes: Int
        let facilidade: Double
        let intervalo_em_dias: Int
        let ultima_em: Date
        let proxima_em: Date
    }

    struct Answer: Encodable, Equatable, Sendable {
        let pergunta: String
        let licao: String
        let nivel: Int
        let acertou: Bool
        let em: Date
    }

    struct Challenge: Encodable, Equatable, Sendable {
        let desafio: String
        let tentativas_sem_passar: Int
        let resolvido_em: Date?
        let viu_a_solucao_em: Date?
    }

    struct Subscription: Encodable, Equatable, Sendable {
        let plano: String?
        let valida_ate: String?
        let renova_sozinha: Bool
    }

    let sobre: About
    let conta: Login?
    let suas_escolhas: Choices
    let progresso: Progress
    let registro_das_licoes: [Lesson]
    let revisoes: [Review]
    let firmeza_por_fundamento: [String: Int]
    let respostas_dos_treinos: [Answer]
    let treinos_por_dia: [String: Int]
    let desafios: [Challenge]
    /// `nil` without an active one.
    let assinatura: Subscription?

    func json() throws -> Data {
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys, .withoutEscapingSlashes]
        encoder.dateEncodingStrategy = .iso8601
        return try encoder.encode(self)
    }
}
