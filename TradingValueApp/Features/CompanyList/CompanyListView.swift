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
    @State private var editMode = EditMode.inactive
    @State private var selection = Set<UUID>()
    /// Empresas pendientes de confirmar su eliminación.
    @State private var pendingDeletion: [StoredCompany] = []

    private var filteredCompanies: [StoredCompany] {
        guard !searchText.isEmpty else { return companies }
        return companies.filter {
            $0.ticker.localizedStandardContains(searchText) || $0.name.localizedStandardContains(searchText)
        }
    }

    private var selectedCompanies: [StoredCompany] {
        companies.filter { selection.contains($0.id) && $0.origin.isEditable }
    }

    var body: some View {
        List(selection: $selection) {
            ForEach(filteredCompanies) { stored in
                NavigationLink(value: stored) {
                    CompanyRow(stored: stored)
                }
                // Las empresas de ejemplo no se pueden eliminar (RF-01.5).
                .selectionDisabled(!stored.origin.isEditable)
                .swipeActions {
                    if stored.origin.isEditable {
                        Button("Eliminar", systemImage: "trash", role: .destructive) {
                            pendingDeletion = [stored]
                        }
                    }
                }
            }
        }
        .environment(\.editMode, $editMode)
        .navigationTitle("Empresas")
        // Todos los destinos por valor se declaran aquí, en la raíz de la pila: un
        // `navigationDestination` dentro de una pantalla apilada no se registra de forma
        // fiable y SwiftUI muestra una pantalla vacía con un aviso.
        .navigationDestination(for: StoredCompany.self) { stored in
            CompanyDetailView(stored: stored)
        }
        .navigationDestination(for: AppRoute.self) { route in
            switch route {
            case .savedAnalyses: SavedAnalysesView()
            }
        }
        .navigationDestination(for: SavedAnalysis.self) { analysis in
            SavedAnalysisView(analysis: analysis)
        }
        .searchable(text: $searchText, prompt: "Nombre o ticker")
        .overlay {
            if filteredCompanies.isEmpty, !searchText.isEmpty {
                ContentUnavailableView.search(text: searchText)
            }
        }
        .toolbar {
            ToolbarItem(placement: .topBarLeading) {
                NavigationLink(value: AppRoute.savedAnalyses) {
                    Label("Análisis guardados", systemImage: "clock.arrow.circlepath")
                }
            }
            ToolbarItem(placement: .primaryAction) {
                Menu("Añadir", systemImage: "plus") {
                    Button("Importar fichero", systemImage: "square.and.arrow.down") {
                        isPickingFile = true
                    }
                    Button("Nueva empresa", systemImage: "square.and.pencil") {
                        editorRoute = .new
                    }
                }
                .disabled(editMode.isEditing)
            }
            ToolbarItem(placement: .primaryAction) {
                Button(editMode.isEditing ? "OK" : "Editar") {
                    withAnimation {
                        editMode = editMode.isEditing ? .inactive : .active
                        selection.removeAll()
                    }
                }
            }
            if editMode.isEditing {
                ToolbarItem(placement: .bottomBar) {
                    Button(role: .destructive) {
                        pendingDeletion = selectedCompanies
                    } label: {
                        Text(selectedCompanies.isEmpty
                             ? String(localized: "Selecciona empresas importadas o manuales")
                             : String(localized: "Eliminar (\(selectedCompanies.count))"))
                    }
                    .disabled(selectedCompanies.isEmpty)
                }
            }
        }
        .confirmationDialog(
            deletionTitle,
            isPresented: Binding(get: { !pendingDeletion.isEmpty }, set: { if !$0 { pendingDeletion = [] } }),
            titleVisibility: .visible
        ) {
            Button("Eliminar", role: .destructive) {
                CompanyDeletion.delete(pendingDeletion, in: modelContext)
                pendingDeletion = []
                selection.removeAll()
                editMode = .inactive
            }
            Button("Cancelar", role: .cancel) {
                pendingDeletion = []
            }
        } message: {
            Text("Sus análisis guardados se conservarán en el historial.")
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

    private var deletionTitle: String {
        if pendingDeletion.count == 1, let company = pendingDeletion.first {
            return String(localized: "¿Eliminar «\(company.ticker)»?")
        }
        return String(localized: "¿Eliminar \(pendingDeletion.count) empresas?")
    }

    private var conflictTitle: String {
        guard let ticker = importer.conflict?.company.ticker else { return "" }
        return String(localized: "Ya existe una empresa con el ticker \(ticker)")
    }
}

/// Pantallas de la pila de navegación que no dependen de un modelo.
enum AppRoute: Hashable {
    case savedAnalyses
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
