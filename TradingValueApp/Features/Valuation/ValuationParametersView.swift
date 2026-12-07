import SwiftUI
import ValuationKit

/// Parámetros de valoración con la tasa de descuento CAPM obligatoria (RF-03).
struct ValuationParametersView: View {
    /// Entrada y resultado de un cálculo, para navegar al resultado y poder guardarlo.
    private struct Calculation: Hashable {
        let input: ValuationInput
        let result: ValuationResult
    }

    let companyID: UUID
    @State private var model: ValuationParametersModel
    @State private var calculation: Calculation?

    init(company: Company, companyID: UUID, horizon: HistoryHorizon) {
        self.companyID = companyID
        _model = State(initialValue: ValuationParametersModel(company: company, horizon: horizon))
    }

    var body: some View {
        // El motor es rápido (RNF-02): se recalcula en cada cambio para mostrar valores en vivo.
        let preparation = ValuationEngine.prepare(model.input)
        let formErrors = model.formErrors

        Form {
            discountRateSection(preparation, formErrors)
            growthSection(preparation, formErrors)
            projectionSection(preparation, formErrors)
            marketSection(preparation, formErrors)
            messages(.general, preparation, formErrors)

            Section {
                Button {
                    let input = model.input
                    if let result = try? ValuationEngine.calculate(input) {
                        calculation = Calculation(input: input, result: result)
                    }
                } label: {
                    Text("Calcular")
                        .font(.headline)
                        .frame(maxWidth: .infinity)
                }
                .buttonStyle(.borderedProminent)
                .disabled(!preparation.canCalculate || !formErrors.isEmpty)
                .listRowBackground(Color.clear)
                .listRowInsets(EdgeInsets())
            }
        }
        .navigationTitle("Parámetros")
        .navigationBarTitleDisplayMode(.inline)
        .navigationDestination(item: $calculation) { calculation in
            ValuationResultView(
                result: calculation.result,
                input: calculation.input,
                source: .calculated(companyID: companyID)
            )
        }
    }

    // MARK: Secciones

    private func discountRateSection(
        _ preparation: ValuationPreparation,
        _ formErrors: [(ValuationParametersModel.Section, String)]
    ) -> some View {
        Section {
            percentField("Tipo libre de riesgo", text: $model.riskFreeRate)
            numberField("Beta", text: $model.beta)
            percentField("Prima de riesgo de mercado", text: $model.marketRiskPremium)
            LabeledContent {
                if let rate = preparation.discountRate {
                    Text(rate.percentText)
                        .bold()
                        .foregroundStyle(rate > 0 ? Color.primary : Color.red)
                } else {
                    Text("—")
                }
            } label: {
                Text("Tasa de descuento (r)")
                Text("r = R_f + β × PRM")
            }
            messages(.discountRate, preparation, formErrors)
        } header: {
            Text("Tasa de descuento (CAPM)")
        } footer: {
            Text("R_f: rentabilidad del bono soberano a 10 años de la moneda de la empresa. β: sensibilidad de la acción frente al mercado (1 = igual que el mercado). PRM: rentabilidad adicional exigida al mercado sobre el activo sin riesgo.")
        }
    }

    private func growthSection(
        _ preparation: ValuationPreparation,
        _ formErrors: [(ValuationParametersModel.Section, String)]
    ) -> some View {
        Section("Crecimiento") {
            overridableField(
                "Inflación esperada",
                text: $model.expectedInflation,
                placeholder: preparation.calculatedExpectedInflation,
                tag: String(localized: "Calculada")
            )

            Picker("Crecimiento (g)", selection: $model.growthMode) {
                Text("Automático").tag(ValuationParametersModel.GrowthMode.automatic)
                Text("Manual").tag(ValuationParametersModel.GrowthMode.manual)
            }
            .pickerStyle(.segmented)

            if model.growthMode == .manual {
                percentField("Crecimiento manual", text: $model.manualGrowth)
            } else if let growth = preparation.growthEstimate?.growth {
                LabeledContent("Crecimiento automático", value: growth.percentText)
            }

            overridableField(
                "Crecimiento terminal (g∞)",
                text: $model.terminalGrowth,
                placeholder: preparation.defaultTerminalGrowth,
                tag: String(localized: "Por defecto")
            )

            Picker("Base del FCF", selection: $model.fcfBase) {
                ForEach(FCFBase.allCases, id: \.self) { base in
                    Text(base.label).tag(base)
                }
            }
            messages(.growth, preparation, formErrors)
        }
    }

    private func projectionSection(
        _ preparation: ValuationPreparation,
        _ formErrors: [(ValuationParametersModel.Section, String)]
    ) -> some View {
        Section("Proyección") {
            Stepper(value: $model.projectionYears, in: ValuationRules.projectionYearsRange) {
                LabeledContent("Años de proyección", value: "\(model.projectionYears)")
            }
            messages(.projection, preparation, formErrors)
        }
    }

    private func marketSection(
        _ preparation: ValuationPreparation,
        _ formErrors: [(ValuationParametersModel.Section, String)]
    ) -> some View {
        Section {
            LabeledContent("Precio de mercado") {
                TextField("Opcional", text: $model.marketPrice)
                    .keyboardType(.decimalPad)
                    .multilineTextAlignment(.trailing)
            }
            percentField("Margen de seguridad objetivo", text: $model.targetMarginOfSafety)
            messages(.market, preparation, formErrors)
        } header: {
            Text("Mercado")
        } footer: {
            Text("Precio por acción en \(model.company.currency).")
        }
    }

    // MARK: Componentes

    private func percentField(_ title: LocalizedStringKey, text: Binding<String>) -> some View {
        LabeledContent(title) {
            HStack(spacing: 4) {
                TextField("Obligatorio", text: text)
                    .keyboardType(.numbersAndPunctuation)
                    .multilineTextAlignment(.trailing)
                Text("%")
                    .foregroundStyle(.secondary)
            }
        }
    }

    private func numberField(_ title: LocalizedStringKey, text: Binding<String>) -> some View {
        LabeledContent(title) {
            TextField("Obligatorio", text: text)
                .keyboardType(.numbersAndPunctuation)
                .multilineTextAlignment(.trailing)
        }
    }

    /// Campo con valor calculado que el usuario puede sobrescribir y restablecer (RF-03.2.1).
    private func overridableField(
        _ title: LocalizedStringKey,
        text: Binding<String>,
        placeholder: Decimal?,
        tag: String
    ) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            LabeledContent(title) {
                HStack(spacing: 4) {
                    TextField(
                        DecimalInput.text(placeholder, percent: true),
                        text: text
                    )
                    .keyboardType(.numbersAndPunctuation)
                    .multilineTextAlignment(.trailing)
                    Text("%")
                        .foregroundStyle(.secondary)
                }
            }
            if text.wrappedValue.isEmpty {
                Text(tag)
                    .font(.caption)
                    .foregroundStyle(.secondary)
            } else {
                Button("Restablecer", systemImage: "arrow.uturn.backward") {
                    text.wrappedValue = ""
                }
                .font(.caption)
                .buttonStyle(.borderless)
            }
        }
    }

    /// Errores y avisos de una sección.
    @ViewBuilder
    private func messages(
        _ section: ValuationParametersModel.Section,
        _ preparation: ValuationPreparation,
        _ formErrors: [(ValuationParametersModel.Section, String)]
    ) -> some View {
        ForEach(formErrors.filter { $0.0 == section }.map(\.1), id: \.self) { message in
            FieldMessage(text: message)
        }
        ForEach(preparation.errors.filter { ValuationParametersModel.section(of: $0) == section }, id: \.self) { error in
            FieldMessage(text: error.message)
        }
        ForEach(preparation.warnings.filter { ValuationParametersModel.section(of: $0) == section }, id: \.self) { warning in
            IssueRow(message: warning.message, style: .warning)
        }
    }
}
