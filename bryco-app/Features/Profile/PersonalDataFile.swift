import CoreTransferable
import Foundation
import UniformTypeIdentifiers

/// The file the person saves wherever they want.
nonisolated struct PersonalDataFile: Transferable, Equatable, Sendable {
    static let name = "bryqo-meus-dados.json"

    let json: Data

    static var transferRepresentation: some TransferRepresentation {
        DataRepresentation(exportedContentType: .json) { $0.json }
            .suggestedFileName(name)
    }
}
