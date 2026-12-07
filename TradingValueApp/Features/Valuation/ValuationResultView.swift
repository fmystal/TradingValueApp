import SwiftData
import SwiftUI
import ValuationKit

/// Resultado de la valoración (RF-05), recién calculado o reabierto desde el historial (RF-08.4).
struct ValuationResultView: View {
    enum Source {
        /// Recién calculado; se puede guardar.
        case calculated(companyID: UUID)
        /// Reabierto: se muestra exactamente lo guardado, sin recalcular.
        case saved(SavedAnalysis)
    }

    let result: ValuationResult
    let input: ValuationInput
    let source: Source

    @Environment(\.modelContext) private var modelContext
    @State private var savedAnalysis: SavedAnalysis?
    @State private var recalculatedAnalysis: SavedAnalysis?
    @State private var recalculationError: String?

    private var company: Company { input.company }
    private var caption: String { company.unit.amountsCaption(currency: company.currency) }

    var body: some View {
        List {
            if case .saved(let analysis) = source {
                savedSection(analysis)
            }
            headlineSection
            if let comparison = result.marketComparison {
                marketSection(comparison)
            }
            if !result.warnings.isEmpty {
                Section("Avisos") {
                    ForEach(result.warnings, id: \.self) { warning in
                        IssueRow(message: warning.message, style: .warning)
                    }
                }
            }
            chartSection
            sensitivitySection
            valueSection
            discountRateSection
            growthSection
            projectionSection
        }
        .navigationTitle("Resultado")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            if case .calculated(let companyID) = source {
                ToolbarItem(placement: .primaryAction) {
                    if savedAnalysis == nil {
                        Button("Guardar", systemImage: "square.and.arrow.down") {
                            save(companyID: companyID)
                        }
                    } else {
                        Label("Guardado", systemImage: "checkmark.circle.fill")
                            .labelStyle(.titleAndIcon)
                            .foregroundStyle(.green)
                    }
                }
            }
        }
        .navigationDestination(item: $recalculatedAnalysis) { analysis in
            SavedAnalysisView(analysis: analysis)
        }
        .alert(
            "No se puede recalcular",
            isPresented: Binding(get: { recalculationError != nil }, set: { if !$0 { recalculationError = nil } }),
            presenting: recalculationError
        ) { _ in
            Button("Aceptar", role: .cancel) {}
        } message: { message in
            Text(message)
        }
    }

    // MARK: Acciones

    private func save(companyID: UUID) {
        let analysis = SavedAnalysis(companyID: companyID, input: input, result: result)
        modelContext.insert(analysis)
        try? modelContext.save()
        savedAnalysis = analysis
    }

    /// Genera un análisis nuevo con la versión actual del motor; el original no cambia (RF-08.4).
    private func recalculate(_ analysis: SavedAnalysis) {
        do {
            let newResult = try ValuationEngine.calculate(input)
            let newAnalysis = SavedAnalysis(companyID: analysis.companyID, input: input, result: newResult)
            modelContext.insert(newAnalysis)
            try? modelContext.save()
            recalculatedAnalysis = newAnalysis
        } catch {
            recalculationError = error.message
        }
    }

    // MARK: Secciones nuevas

    private func savedSection(_ analysis: SavedAnalysis) -> some View {
        Section {
            LabeledContent("Guardado", value: analysis.createdAt.formatted(date: .abbreviated, time: .shortened))
            if analysis.isOutdated {
                IssueRow(message: String(localized: "Calculado con una versión anterior del motor."), style: .warning)
                Button("Recalcular con la versión actual", systemImage: "arrow.clockwise") {
                    recalculate(analysis)
                }
            }
        }
    }

    private var chartSection: some View {
        Section {
            ProjectionChart(result: result)
                .padding(.vertical, 8)
        } header: {
            Text("Flujo de caja libre")
        } footer: {
            Text("\(caption). Histórico en moneda constante de \(String(result.baseYear)).")
        }
    }

    private var sensitivitySection: some View {
        Section {
            NavigationLink {
                SensitivityView(
                    matrix: result.sensitivity,
                    currency: company.currency,
                    hasMarketPrice: input.marketPrice != nil
                )
            } label: {
                Label("Análisis de sensibilidad", systemImage: "square.grid.3x3")
            }
        }
    }

    // MARK: Secciones

    private var headlineSection: some View {
        Section {
            VStack(spacing: 6) {
                Text("Valor intrínseco por acción")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                Text(result.valuePerShare.currencyText(company.currency))
                    .font(.largeTitle.bold())
                    .monospacedDigit()
                    .minimumScaleFactor(0.5)
                    .lineLimit(1)
                Text("\(company.name) · \(String(result.baseYear))")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
            .frame(maxWidth: .infinity)
            .padding(.vertical, 8)
            .accessibilityElement(children: .combine)
        }
    }

    private func marketSection(_ comparison: MarketComparison) -> some View {
        Section("Comparación con el mercado") {
            LabeledContent("Precio de mercado", value: comparison.marketPrice.currencyText(company.currency))
            LabeledContent("Margen de seguridad", value: comparison.marginOfSafety.percentText)
            LabeledContent(
                "Precio de compra objetivo",
                value: comparison.targetBuyPrice.currencyText(company.currency)
            )
            LabeledContent("Valoración") {
                Label {
                    Text(comparison.label.title)
                } icon: {
                    Image(systemName: comparison.label.symbol)
                }
                .foregroundStyle(comparison.label.color)
                .bold()
            }
        }
    }

    private var valueSection: some View {
        Section {
            LabeledContent("VP de los flujos proyectados", value: result.presentValueOfCashFlows.amountText)
            LabeledContent("VP del valor terminal", value: result.presentValueOfTerminalValue.amountText)
            LabeledContent("Valor de empresa (EV)", value: result.enterpriseValue.amountText)
            LabeledContent("Deuda neta", value: result.netDebt.amountText)
            LabeledContent("Valor del equity", value: result.equityValue.amountText)
            if let weight = result.terminalValueWeight {
                LabeledContent("Peso del valor terminal", value: weight.percentText)
            }
        } header: {
            Text("Valoración")
        } footer: {
            Text(caption)
        }
    }

    private var discountRateSection: some View {
        Section("Tasa de descuento (CAPM)") {
            LabeledContent("Tasa de descuento (r)", value: result.discountRate.percentText)
            LabeledContent("Tipo libre de riesgo", value: result.capm.riskFreeRate.percentText)
            LabeledContent("Beta", value: result.capm.beta.betaText)
            LabeledContent("Prima de riesgo de mercado", value: result.capm.marketRiskPremium.percentText)
            LabeledContent("Tasa real (informativa)", value: result.realDiscountRate.percentText)
        }
    }

    private var growthSection: some View {
        Section("Crecimiento") {
            LabeledContent {
                Text(result.expectedInflation.percentText)
            } label: {
                Text("Inflación esperada")
                Text(result.expectedInflationIsCalculated ? "Calculada" : "Introducida")
            }
            LabeledContent {
                Text(result.growth.percentText)
            } label: {
                Text("Crecimiento (g)")
                Text(result.growthIsManual ? "Manual" : "Automático")
            }
            LabeledContent("Crecimiento terminal (g∞)", value: result.terminalGrowth.percentText)
            LabeledContent {
                Text(result.baseFreeCashFlow.amountText)
            } label: {
                Text("FCF base")
                Text(result.fcfBase.label)
            }
        }
    }

    private var projectionSection: some View {
        Section {
            ForEach(result.projections, id: \.index) { year in
                VStack(alignment: .leading, spacing: 4) {
                    Text(String(year.fiscalYear))
                        .font(.headline)
                    HStack {
                        value("FCF", year.freeCashFlow.amountText)
                        Spacer()
                        value("Factor", year.discountFactor.formatted(.number.precision(.fractionLength(4))))
                        Spacer()
                        value("Valor presente", year.presentValue.amountText)
                    }
                }
                .accessibilityElement(children: .combine)
            }
        } header: {
            Text("Desglose anual")
        } footer: {
            Text(caption)
        }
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
    }
}
