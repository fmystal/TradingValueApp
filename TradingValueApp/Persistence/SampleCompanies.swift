import CryptoKit
import Foundation
import OSLog
import SwiftData
import ValuationKit

/// Empresas de ejemplo incluidas en el bundle (`companies.json`, RF-01.1).
enum SampleCompanies {
    private static let logger = Logger(subsystem: "TradingValueApp", category: "SampleCompanies")

    /// Sincroniza las empresas de ejemplo con el bundle: las añade, las actualiza y
    /// elimina las que ya no existen. Su UUID se deriva del ticker para que sea estable.
    static func synchronize(in context: ModelContext) {
        let bundled: [Company]
        do {
            bundled = try load()
        } catch {
            logger.error("No se pudieron cargar las empresas de ejemplo: \(String(describing: error))")
            return
        }

        let sampleOrigin = CompanyOrigin.sample.rawValue
        let descriptor = FetchDescriptor<StoredCompany>(predicate: #Predicate { $0.originRawValue == sampleOrigin })
        let existing = (try? context.fetch(descriptor)) ?? []
        var existingByID = Dictionary(existing.map { ($0.id, $0) }, uniquingKeysWith: { first, _ in first })

        for company in bundled {
            let id = identifier(for: company.ticker)
            if let stored = existingByID.removeValue(forKey: id) {
                if stored.company != company {
                    stored.update(with: company)
                }
            } else {
                context.insert(StoredCompany(id: id, origin: .sample, company: company))
            }
        }
        for obsolete in existingByID.values {
            context.delete(obsolete)
        }
        try? context.save()
    }

    static func load() throws -> [Company] {
        guard let url = Bundle.main.url(forResource: "companies", withExtension: "json") else { return [] }
        let data = try Data(contentsOf: url)
        return try JSONCompanyParser().parseSynchronously(data).companies
    }

    /// UUID determinista (estilo v3, MD5) a partir del ticker.
    static func identifier(for ticker: String) -> UUID {
        var bytes = Array(Insecure.MD5.hash(data: Data("sample:\(ticker.uppercased())".utf8)))
        bytes[6] = (bytes[6] & 0x0F) | 0x30
        bytes[8] = (bytes[8] & 0x3F) | 0x80
        return UUID(uuid: (
            bytes[0], bytes[1], bytes[2], bytes[3], bytes[4], bytes[5], bytes[6], bytes[7],
            bytes[8], bytes[9], bytes[10], bytes[11], bytes[12], bytes[13], bytes[14], bytes[15]
        ))
    }
}
