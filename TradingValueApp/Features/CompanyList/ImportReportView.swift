import SwiftUI
import ValuationKit

/// Resultado de una importación: empresas importadas, errores y avisos (RF-01.3).
struct ImportReportView: View {
    let report: CompanyImporter.Report
    @Environment(\.dismiss) private var dismiss

    private var errors: [DataIssue] { report.issues.filter { $0.severity == .error } }
    private var warnings: [DataIssue] { report.issues.filter { $0.severity == .warning } }

    var body: some View {
        NavigationStack {
            List {
                Section {
                    if let failure = report.failure {
                        IssueRow(message: failure)
                    } else {
                        Label(
                            String(localized: "\(report.importedCount) empresas importadas"),
                            systemImage: "checkmark.circle.fill"
                        )
                        .foregroundStyle(.green)
                    }
                }

                if !errors.isEmpty {
                    Section("Errores") {
                        ForEach(Array(errors.enumerated()), id: \.offset) { _, issue in
                            IssueRow(message: issue.message, detail: issue.location)
                        }
                    }
                }

                if !warnings.isEmpty {
                    Section("Avisos") {
                        ForEach(Array(warnings.enumerated()), id: \.offset) { _, issue in
                            IssueRow(message: issue.message, detail: issue.location, style: .warning)
                        }
                    }
                }
            }
            .navigationTitle(report.failure == nil ? "Importación completada" : "No se pudo importar")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Aceptar") { dismiss() }
                }
            }
        }
    }
}
