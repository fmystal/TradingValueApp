import Foundation
import SwiftData
import ValuationKit

/// Análisis guardado (RF-08.1).
///
/// Guarda una instantánea completa de la entrada (empresa, parámetros y CAPM) y del resultado,
/// de modo que editar o eliminar la empresa no cambia el historial (RF-01.5, RF-01.6.6).
@Model
final class SavedAnalysis {
    @Attribute(.unique) var id: UUID
    /// Empresa de la que procede; puede haberse eliminado después.
    var companyID: UUID
    var ticker: String
    var companyName: String
    var createdAt: Date
    var engineVersion: Int
    var inputPayload: Data
    var resultPayload: Data

    init(companyID: UUID, input: ValuationInput, result: ValuationResult) {
        self.id = UUID()
        self.companyID = companyID
        self.ticker = input.company.ticker
        self.companyName = input.company.name
        self.createdAt = .now
        self.engineVersion = result.engineVersion
        self.inputPayload = (try? JSONEncoder().encode(input)) ?? Data()
        self.resultPayload = (try? JSONEncoder().encode(result)) ?? Data()
    }

    var input: ValuationInput? {
        try? JSONDecoder().decode(ValuationInput.self, from: inputPayload)
    }

    /// Resultado tal como se guardó: al reabrirlo no se recalcula (RF-08.4).
    var result: ValuationResult? {
        try? JSONDecoder().decode(ValuationResult.self, from: resultPayload)
    }

    /// Calculado con una versión anterior del motor.
    var isOutdated: Bool {
        engineVersion != ValuationKit.engineVersion
    }
}
