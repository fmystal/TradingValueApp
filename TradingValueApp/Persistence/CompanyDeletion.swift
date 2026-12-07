import SwiftData

/// Eliminación de empresas (RF-01.5).
enum CompanyDeletion {
    /// Elimina las empresas importadas o manuales; las de ejemplo se ignoran.
    /// Los análisis guardados no dependen de la empresa, así que se conservan.
    static func delete(_ companies: [StoredCompany], in context: ModelContext) {
        for company in companies where company.origin.isEditable {
            context.delete(company)
        }
        try? context.save()
    }
}
