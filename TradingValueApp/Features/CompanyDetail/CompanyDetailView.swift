import SwiftData
import SwiftUI
import ValuationKit

/// Detalle de una empresa: datos generales, horizonte e histórico (RF-02).
struct CompanyDetailView: View {
    let stored: StoredCompany
    @Environment(\.modelContext) private var modelContext
    @Environment(\.dismiss) private var dismiss
    @State private var horizon: HistoryHorizon?
    @State private var editorRoute: CompanyEditorRoute?
    @State private var isConfirmingDeletion = false

    var body: some View {
        Group {
            if let company = stored.company {
                content(company)
            } else {
                ContentUnavailableView(
                    "No se pueden leer los datos",
                    systemImage: "exclamationmark.triangle",
                    description: Text("Los datos guardados de esta empresa están dañados.")
                )
            }
        }
        .navigationTitle(stored.ticker)
        .toolbar {
            if let company = stored.company {
                ToolbarItem(placement: .primaryAction) {
                    if stored.origin.isEditable {
                        Button("Editar") { editorRoute = .edit(stored) }
                    } else {
                        Button("Duplicar") { editorRoute = .duplicate(company) }
                    }
                }
            }
        }
        .sheet(item: $editorRoute) { route in
            CompanyEditorView(route: route)
        }
        .confirmationDialog(
            String(localized: "¿Eliminar «\(stored.ticker)»?"),
            isPresented: $isConfirmingDeletion,
            titleVisibility: .visible
        ) {
            Button("Eliminar", role: .destructive) { deleteCompany() }
            Button("Cancelar", role: .cancel) {}
        } message: {
            Text("Sus análisis guardados se conservarán en el historial.")
        }
    }

    /// Cierra el detalle y después elimina, para no mostrar un objeto ya borrado.
    private func deleteCompany() {
        let company = stored
        let context = modelContext
        dismiss()
        Task {
            try? await Task.sleep(for: .milliseconds(450))
            CompanyDeletion.delete([company], in: context)
        }
    }

    private func content(_ company: Company) -> some View {
        let availableHorizons = HistoryHorizon.allCases.filter {
            HistorySelector.availability(of: $0, in: company.fiscalYears) == .available
        }
        let selected = horizon.flatMap { availableHorizons.contains($0) ? $0 : nil }
            ?? availableHorizons.last
        let history = selected.flatMap { ValuationEngine.history(for: company, horizon: $0) } ?? []

        return List {
            generalSection(company)
            horizonSection(company, available: availableHorizons, selected: selected)

            if let selected, !history.isEmpty {
                Section {
                    NavigationLink {
                        ValuationParametersView(company: company, companyID: stored.id, horizon: selected)
                    } label: {
                        Label("Valorar", systemImage: "function")
                            .font(.headline)
                    }
                }
                growthSection(history)
                Section {
                    NominalRealChart(history: history)
                        .padding(.vertical, 8)
                } header: {
                    Text("FCF nominal y real")
                } footer: {
                    Text("El FCF real expresa cada año en moneda constante de \(String(history.last?.year ?? 0)).")
                }
                historySection(company, history: history)
            }

            if stored.origin.isEditable {
                Section {
                    Button("Eliminar empresa", systemImage: "trash", role: .destructive) {
                        isConfirmingDeletion = true
                    }
                } footer: {
                    Text("Sus análisis guardados se conservarán en el historial.")
                }
            }
        }
    }

    // MARK: Secciones

    private func generalSection(_ company: Company) -> some View {
        Section("Datos generales") {
            LabeledContent("Nombre", value: company.name)
            LabeledContent("Origen") { Text(stored.origin.label) }
            LabeledContent("Moneda", value: company.currency)
            LabeledContent("Escala") { Text(company.unit.label) }
            LabeledContent("Acciones en circulación", value: company.sharesOutstanding.amountText)
            LabeledContent("Deuda neta", value: company.netDebt.amountText)
            if let price = company.marketPrice {
                LabeledContent("Precio de mercado", value: price.currencyText(company.currency))
            }
        }
    }

    private func horizonSection(
        _ company: Company,
        available: [HistoryHorizon],
        selected: HistoryHorizon?
    ) -> some View {
        Section {
            if available.count > 1 {
                Picker("Horizonte histórico", selection: Binding(
                    get: { selected ?? .fiveYears },
                    set: { horizon = $0 }
                )) {
                    ForEach(available, id: \.self) { option in
                        Text(option.label).tag(option)
                    }
                }
                .pickerStyle(.segmented)
            } else if let selected {
                LabeledContent("Horizonte histórico") { Text(selected.label) }
            }
        } header: {
            Text("Horizonte histórico")
        } footer: {
            // RF-02.2: se explica por qué un horizonte no está disponible.
            ForEach(HistoryHorizon.allCases.filter { !available.contains($0) }, id: \.self) { option in
                Text("\(Text(option.label)) no disponible: \(unavailableReason(option, company))")
            }
        }
    }

    private func growthSection(_ history: [HistoricalYear]) -> some View {
        let realFlows = history.map(\.realFreeCashFlow)
        return Section("Crecimiento histórico") {
            if let cagr = GrowthEstimator.compoundAnnualGrowth(realFlows) {
                LabeledContent("CAGR real del FCF", value: cagr.percentText)
            } else if let average = GrowthEstimator.averageOfAnnualRates(realFlows) {
                LabeledContent("Media de tasas interanuales", value: average.percentText)
                FieldMessage(text: String(localized: "CAGR no definido: el FCF real inicial o final es ≤ 0."), isError: false)
            } else {
                FieldMessage(text: String(localized: "No se puede calcular el crecimiento: habrá que introducirlo manualmente."), isError: false)
            }
            LabeledContent(
                "Inflación media",
                value: (history.map(\.inflation).reduce(0, +) / Decimal(history.count)).percentText
            )
        }
    }

    private func historySection(_ company: Company, history: [HistoricalYear]) -> some View {
        Section {
            ForEach(history.reversed(), id: \.year) { year in
                HistoryYearRow(year: year)
            }
        } header: {
            Text("Histórico")
        } footer: {
            Text("\(company.unit.amountsCaption(currency: company.currency)). FCF real en moneda constante de \(String(history.last?.year ?? 0)).")
        }
    }

    private func unavailableReason(_ horizon: HistoryHorizon, _ company: Company) -> String {
        switch HistorySelector.availability(of: horizon, in: company.fiscalYears) {
        case .gap(let year): String(localized: "hay un hueco en el año \(String(year))")
        case .missingYears, .available: String(localized: "faltan años")
        }
    }
}

/// Fila del histórico: OCF, CapEx, FCF, inflación y FCF real (RF-02.4).
private struct HistoryYearRow: View {
    let year: HistoricalYear

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(String(year.year))
                .font(.headline)
            // Columnas de igual ancho para que se alineen entre filas.
            HStack(alignment: .top) {
                value("OCF", year.operatingCashFlow.amountText)
                value("CapEx", year.capitalExpenditure.amountText)
                value("Inflación", year.inflation.percentText)
            }
            HStack(alignment: .top) {
                value("FCF", year.freeCashFlow.amountText)
                value("FCF real", year.realFreeCashFlow.amountText)
                Color.clear.frame(maxWidth: .infinity, maxHeight: 0)
            }
        }
        .accessibilityElement(children: .combine)
    }

    private func value(_ title: LocalizedStringKey, _ text: String) -> some View {
        VStack(alignment: .leading, spacing: 1) {
            Text(title)
                .font(.caption)
                .foregroundStyle(.secondary)
            Text(text)
                .font(.subheadline)
                .monospacedDigit()
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}
