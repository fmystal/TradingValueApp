import SwiftUI
import ValuationKit

/// Resultado de la valoración (RF-05).
struct ValuationResultView: View {
    let result: ValuationResult
    let company: Company

    private var caption: String { company.unit.amountsCaption(currency: company.currency) }

    var body: some View {
        List {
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
            valueSection
            discountRateSection
            growthSection
            projectionSection
        }
        .navigationTitle("Resultado")
        .navigationBarTitleDisplayMode(.inline)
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
