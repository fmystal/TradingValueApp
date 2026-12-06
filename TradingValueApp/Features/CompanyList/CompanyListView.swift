import SwiftData
import SwiftUI
import UniformTypeIdentifiers
import ValuationKit

/// Lista de empresas con búsqueda, importación y alta manual (RF-01.4).
struct CompanyListView: View {
    @Environment(\.modelContext) private var modelContext
    @Query(sort: [SortDescriptor(\StoredCompany.ticker), SortDescriptor(\StoredCompany.name)])
    private var companies: [StoredCompany]

    @State private var searchText = ""
    @State private var isPickingFile = false
    @State private var importer = CompanyImporter()
    @State private var editorRoute: CompanyEditorRoute?

    private var filteredCompanies: [StoredCompany] {
        guard !searchText.isEmpty else { return companies }
        return companies.filter {
            $0.ticker.localizedStandardContains(searchText) || $0.name.localizedStandardContains(searchText)
        }
    }

    var body: some View {
        List {
            ForEach(filteredCompanies) { stored in
                NavigationLink(value: stored) {
                    CompanyRow(stored: stored)
                }
                .swipeActions {
                    if stored.origin.isEditable {
                        Button("Eliminar", systemImage: "trash", role: .destructive) {
                            modelContext.delete(stored)
                        }
                    }
                }
            }
        }
        .navigationTitle("Empresas")
        .navigationDestination(for: StoredCompany.self) { stored in
            CompanyDetailView(stored: stored)
        }
        .searchable(text: $searchText, prompt: "Nombre o ticker")
        .overlay {
            if filteredCompanies.isEmpty, !searchText.isEmpty {
                ContentUnavailableView.search(text: searchText)
            }
        }
        .toolbar {
            ToolbarItem(placement: .primaryAction) {
                Menu("Añadir", systemImage: "plus") {
                    Button("Importar fichero", systemImage: "square.and.arrow.down") {
                        isPickingFile = true
                    }
                    Button("Nueva empresa", systemImage: "square.and.pencil") {
                        editorRoute = .new
                    }
                }
            }
        }
        .fileImporter(
            isPresented: $isPickingFile,
            allowedContentTypes: [.json, .commaSeparatedText, .plainText]
        ) { result in
            Task {
                await importer.importFile(result.map { [$0] }, into: modelContext)
            }
        }
        .overlay {
            if importer.isImporting {
                ProgressView("Importando…")
                    .padding()
                    .background(.regularMaterial, in: .rect(cornerRadius: 12))
            }
        }
        .confirmationDialog(
            conflictTitle,
            isPresented: Binding(get: { importer.conflict != nil }, set: { _ in }),
            titleVisibility: .visible,
            presenting: importer.conflict
        ) { conflict in
            if conflict.replaceable != nil {
                Button("Reemplazar", role: .destructive) { importer.resolve(.replace) }
            }
            Button("Conservar ambas") { importer.resolve(.keepBoth) }
            Button("Cancelar", role: .cancel) { importer.resolve(.cancel) }
        } message: { conflict in
            if conflict.replaceable == nil {
                Text("Coincide con una empresa de ejemplo, que no se puede reemplazar.")
            } else {
                Text("Al reemplazar se sustituyen sus datos.")
            }
        }
        .sheet(item: $importer.report) { report in
            ImportReportView(report: report)
        }
        .sheet(item: $editorRoute) { route in
            CompanyEditorView(route: route)
        }
    }

    private var conflictTitle: String {
        guard let ticker = importer.conflict?.company.ticker else { return "" }
        return String(localized: "Ya existe una empresa con el ticker \(ticker)")
    }
}

/// Fila de la lista: ticker, nombre y origen para distinguir tickers repetidos (RF-01.7.3).
private struct CompanyRow: View {
    let stored: StoredCompany

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            HStack {
                Text(stored.ticker)
                    .font(.headline)
                Spacer()
                Text(stored.origin.label)
                    .font(.caption)
                    .padding(.horizontal, 8)
                    .padding(.vertical, 2)
                    .background(.quaternary, in: .capsule)
            }
            Text(stored.name)
                .font(.subheadline)
                .foregroundStyle(.secondary)
        }
        .accessibilityElement(children: .combine)
    }
}
