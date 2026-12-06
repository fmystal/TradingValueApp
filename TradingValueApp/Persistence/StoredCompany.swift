import Foundation
import SwiftData
import ValuationKit

/// Origen de una empresa en la app (RF-01.7.3).
enum CompanyOrigin: String, Codable, CaseIterable {
    /// Incluida en el bundle: solo lectura, no se puede eliminar.
    case sample
    case imported
    case manual

    var label: LocalizedStringResource {
        switch self {
        case .sample: "Ejemplo"
        case .imported: "Importada"
        case .manual: "Manual"
        }
    }

    /// Las empresas de ejemplo no se pueden editar ni eliminar (RF-01.5, RF-01.6.5).
    var isEditable: Bool { self != .sample }
}

/// Empresa guardada en el dispositivo.
///
/// Los datos se guardan como JSON de `Company` (la conversión de `Decimal` es exacta);
/// ticker y nombre se duplican para ordenar y buscar.
@Model
final class StoredCompany {
    /// Identidad interna: el ticker no es único dentro de la app (RF-01.7.1).
    @Attribute(.unique) var id: UUID
    var originRawValue: String
    var ticker: String
    var name: String
    var payload: Data
    var createdAt: Date
    var updatedAt: Date

    init(id: UUID = UUID(), origin: CompanyOrigin, company: Company) {
        self.id = id
        self.originRawValue = origin.rawValue
        self.ticker = company.ticker
        self.name = company.name
        self.payload = (try? JSONEncoder().encode(company)) ?? Data()
        self.createdAt = .now
        self.updatedAt = .now
    }

    var origin: CompanyOrigin {
        get { CompanyOrigin(rawValue: originRawValue) ?? .manual }
        set { originRawValue = newValue.rawValue }
    }

    /// `nil` si los datos guardados no se pueden leer.
    var company: Company? {
        try? JSONDecoder().decode(Company.self, from: payload)
    }

    func update(with company: Company) {
        ticker = company.ticker
        name = company.name
        payload = (try? JSONEncoder().encode(company)) ?? payload
        updatedAt = .now
    }
}
