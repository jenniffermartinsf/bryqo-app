import BryqoDomain

extension ChallengeLevel {
    var name: String {
        switch self {
        case .warmUp: "Aquecimento"
        case .base: "Base"
        case .interview: "Entrevista"
        }
    }
}

extension ChallengeTopic {
    var name: String {
        switch self {
        case .conditions: "Condições"
        case .loops: "Laços"
        case .texts: "Textos"
        case .lists: "Listas"
        case .search: "Busca"
        case .sorting: "Ordenação"
        case .stacksAndQueues: "Pilhas e filas"
        case .dictionaries: "Dicionários"
        case .recursion: "Recursão"
        case .booleanLogic: "Lógica booleana"
        }
    }
}

/// What went wrong, in the learner's language.
extension CodeProblem {
    var message: String {
        switch self {
        case .emptyProgram: "Monte o código tocando nos blocos."
        case .emptyGap: "Falta escolher um valor na linha destacada."
        case .emptyBody:
            "Falta uma linha dentro do trecho destacado. Coloque um bloco abaixo dele, com mais recuo."
        case .unexpectedIndent: "A linha destacada está recuada demais."
        case .elseWithoutIf: "Todo senão precisa de um se antes dele, com o mesmo recuo."
        case .unreadable: "Não deu para entender a linha destacada."
        case .notFinished: "Seu código não terminou. O laço tem uma saída?"
        case .tooManyCalls: "A função chamou a si mesma vezes demais. Existe um caso que faz ela parar?"
        case .unknownName(let name): "\(name) ainda não tem valor nesta linha."
        case .outOfRange(size: 0, _, let isText):
            isText ? "O texto está vazio, e você pediu uma letra dele." : "A lista está vazia, e você pediu um item dela."
        case .outOfRange(_, let position, _) where position < 0:
            "As posições começam em 0, e você pediu a posição \(position)."
        case .outOfRange(let size, let position, isText: true):
            "O texto tem \(size) \(size == 1 ? "letra" : "letras") e você pediu a \(position + 1)ª."
        case .outOfRange(let size, let position, isText: false):
            "A lista tem \(size) \(size == 1 ? "item" : "itens") e você pediu o \(position + 1)º."
        case .missingKey(let key): "O dicionário não tem a chave \(key)."
        case .divisionByZero: "Não dá para dividir por zero."
        case .typeMismatch: "Esta conta ou comparação mistura tipos que não combinam, como texto e número."
        case .tooBig: "Um valor cresceu demais. O laço tem uma saída?"
        }
    }
}
