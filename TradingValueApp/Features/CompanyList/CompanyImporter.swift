import Foundation
import Observation
import SwiftData
import ValuationKit

/// Flujo de importación: lectura del fichero, validación y resolución de conflictos de ticker.
@Observable
final class CompanyImporter {
    /// Resumen que se muestra al terminar (correcto o con errores).
    struct Report: Identifiable {
        let id = UUID()
        var importedCount: Int
        /// Error que impide importar; `nil` si la importación ha ido bien.
        var failure: String?
        var issues: [DataIssue]
    }

    /// Empresa cuyo ticker ya existe en la app (RF-01.7.2).
    struct Conflict: Identifiable {
        let id = UUID()
        let company: Company
        /// Empresa importada o manual que se puede reemplazar; `nil` si solo coincide con una de ejemplo.
        let replaceable: StoredCompany?
    }

    enum Resolution {
        case replace
        case keepBoth
        case cancel
    }

    var report: Report?
    var conflict: Conflict?
    private(set) var isImporting = false

    private var pending: [Company] = []
    private var warnings: [DataIssue] = []
    private var importedCount = 0
    private var context: ModelContext?

    func importFile(_ result: Result<[URL], any Error>, into context: ModelContext) async {
        guard case .success(let urls) = result, let url = urls.first else {
            if case .failure(let error) = result {
                report = Report(importedCount: 0, failure: error.localizedDescription, issues: [])
            }
            return
        }

        isImporting = true
        defer { isImporting = false }
        do {
            let data = try await Self.readData(at: url)
            let parsed = if url.pathExtension.lowercased() == "json" {
                try await JSONCompanyParser().parse(data)
            } else {
                try await CSVCompanyParser().parse(data)
            }
            self.context = context
            pending = parsed.companies
            warnings = parsed.warnings
            importedCount = 0
            processPending()
        } catch let error as ParsingError {
            let issues = if case .invalidData(let issues) = error { issues } else { [DataIssue]() }
            report = Report(importedCount: 0, failure: error.message, issues: issues)
        } catch {
            report = Report(importedCount: 0, failure: error.localizedDescription, issues: [])
        }
    }

    func resolve(_ resolution: Resolution) {
        guard let conflict, let context else { return }
        switch resolution {
        case .replace:
            if let existing = conflict.replaceable {
                // Los análisis guardados conservan su instantánea (RF-01.6.6).
                existing.update(with: conflict.company)
                existing.origin = .imported
                importedCount += 1
            }
        case .keepBoth:
            context.insert(StoredCompany(origin: .imported, company: conflict.company))
            importedCount += 1
        case .cancel:
            break
        }
        pending.removeFirst()
        self.conflict = nil

        // Deja que el diálogo actual se cierre antes de presentar el siguiente.
        Task {
            try? await Task.sleep(for: .milliseconds(400))
            processPending()
        }
    }

    private func processPending() {
        guard let context else { return }
        let stored = (try? context.fetch(FetchDescriptor<StoredCompany>())) ?? []

        while let company = pending.first {
            let matches = stored.filter { $0.ticker.caseInsensitiveCompare(company.ticker) == .orderedSame }
            if matches.isEmpty {
                context.insert(StoredCompany(origin: .imported, company: company))
                importedCount += 1
                pending.removeFirst()
            } else {
                conflict = Conflict(company: company, replaceable: matches.first { $0.origin.isEditable })
                return
            }
        }

        try? context.save()
        report = Report(importedCount: importedCount, failure: nil, issues: warnings)
        self.context = nil
    }

    /// Lee el fichero fuera del hilo principal, con acceso al recurso de seguridad de Archivos.
    @concurrent
    private static func readData(at url: URL) async throws -> Data {
        let isAccessing = url.startAccessingSecurityScopedResource()
        defer {
            if isAccessing { url.stopAccessingSecurityScopedResource() }
        }
        if let size = try? url.resourceValues(forKeys: [.fileSizeKey]).fileSize, size > ValuationRules.maximumFileSize {
            throw ParsingError.fileTooLarge(bytes: size)
        }
        return try Data(contentsOf: url)
    }
}
