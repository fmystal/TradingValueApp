import SwiftData
import SwiftUI
import ValuationKit

/// Historial de análisis guardados (RF-08.2).
struct SavedAnalysesView: View {
    @Environment(\.modelContext) private var modelContext
    @Query(sort: \SavedAnalysis.createdAt, order: .reverse) private var analyses: [SavedAnalysis]
    @Query private var companies: [StoredCompany]

    var body: some View {
        let existingIDs = Set(companies.map(\.id))

        List {
            ForEach(analyses) { analysis in
                NavigationLink(value: analysis) {
                    SavedAnalysisRow(
                        analysis: analysis,
                        companyWasDeleted: !existingIDs.contains(analysis.companyID)
                    )
                }
            }
            .onDelete { offsets in
                for index in offsets {
                    modelContext.delete(analyses[index])
                }
                try? modelContext.save()
            }
        }
        .navigationTitle("Análisis guardados")
        .navigationDestination(for: SavedAnalysis.self) { analysis in
            SavedAnalysisView(analysis: analysis)
        }
        .overlay {
            if analyses.isEmpty {
                ContentUnavailableView(
                    "Sin análisis guardados",
                    systemImage: "clock.arrow.circlepath",
                    description: Text("Guarda una valoración desde la pantalla de resultado para verla aquí.")
                )
            }
        }
    }
}

/// Fila del historial: empresa, fecha, valor por acción y etiqueta.
private struct SavedAnalysisRow: View {
    let analysis: SavedAnalysis
    let companyWasDeleted: Bool

    var body: some View {
        let result = analysis.result
        let currency = analysis.input?.company.currency ?? ""

        VStack(alignment: .leading, spacing: 4) {
            HStack(alignment: .firstTextBaseline) {
                Text(analysis.ticker)
                    .font(.headline)
                Spacer()
                if let result {
                    Text(result.valuePerShare.currencyText(currency))
                        .font(.headline)
                        .monospacedDigit()
                }
            }
            HStack(spacing: 4) {
                Text(analysis.companyName)
                if companyWasDeleted {
                    Text("(empresa eliminada)")
                        .italic()
                }
            }
            .font(.subheadline)
            .foregroundStyle(.secondary)

            HStack {
                Text(analysis.createdAt.formatted(date: .abbreviated, time: .shortened))
                Spacer()
                if let label = result?.marketComparison?.label {
                    Label {
                        Text(label.title)
                    } icon: {
                        Image(systemName: label.symbol)
                    }
                    .foregroundStyle(label.color)
                }
                if analysis.isOutdated {
                    Image(systemName: "exclamationmark.triangle.fill")
                        .foregroundStyle(.orange)
                        .accessibilityLabel("Versión anterior del motor")
                }
            }
            .font(.caption)
        }
        .accessibilityElement(children: .combine)
    }
}

/// Reabre un análisis guardado tal cual, sin recalcular (RF-08.4).
struct SavedAnalysisView: View {
    let analysis: SavedAnalysis

    var body: some View {
        if let input = analysis.input, let result = analysis.result {
            ValuationResultView(result: result, input: input, source: .saved(analysis))
        } else {
            ContentUnavailableView(
                "No se puede abrir el análisis",
                systemImage: "exclamationmark.triangle",
                description: Text("Los datos guardados están dañados.")
            )
        }
    }
}
