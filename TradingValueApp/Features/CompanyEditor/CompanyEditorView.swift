import SwiftData
import SwiftUI
import ValuationKit

/// Alta, edición y duplicado de empresas (RF-01.6).
struct CompanyEditorView: View {
    @Environment(\.modelContext) private var modelContext
    @Environment(\.dismiss) private var dismiss
    @State private var model: CompanyEditorModel
    @State private var isConfirmingDiscard = false

    init(route: CompanyEditorRoute) {
        _model = State(initialValue: CompanyEditorModel(route: route))
    }

    var body: some View {
        // Se valida una sola vez por actualización del cuerpo.
        let issues = model.validation.issues

        NavigationStack {
            Form {
                generalSection(issues)
                capmSection(issues)
                yearsSection(issues)
            }
            .navigationTitle(model.title)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancelar") {
                        if model.hasChanges {
                            isConfirmingDiscard = true
                        } else {
                            dismiss()
                        }
                    }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Guardar") {
                        if model.save(in: modelContext) {
                            dismiss()
                        }
                    }
                    .disabled(!model.canSave)
                }
            }
            .confirmationDialog(
                "¿Descartar los cambios?",
                isPresented: $isConfirmingDiscard,
                titleVisibility: .visible
            ) {
                Button("Descartar cambios", role: .destructive) { dismiss() }
                Button("Seguir editando", role: .cancel) {}
            }
            .interactiveDismissDisabled(model.hasChanges)
        }
    }

    // MARK: Secciones

    private func generalSection(_ issues: [DataIssue]) -> some View {
        Section("Datos generales") {
            field(.ticker, issues) {
                TextField("Ticker", text: $model.fields.ticker)
                    .textInputAutocapitalization(.characters)
                    .autocorrectionDisabled()
            }
            field(.name, issues) {
                TextField("Nombre", text: $model.fields.name)
            }
            field(.currency, issues) {
                Picker("Moneda", selection: $model.fields.currency) {
                    ForEach(CurrencyCodes.all, id: \.self) { code in
                        Text(CurrencyCodes.label(for: code)).tag(code)
                    }
                }
                .pickerStyle(.navigationLink)
            }
            Picker("Escala", selection: $model.fields.unit) {
                ForEach(CurrencyScale.allCases, id: \.self) { scale in
                    Text(scale.label).tag(scale)
                }
            }
            field(.sharesOutstanding, issues) {
                numberField("Acciones en circulación", text: $model.fields.sharesOutstanding, signed: false)
            }
            field(.netDebt, issues) {
                numberField("Deuda neta", text: $model.fields.netDebt, signed: true)
            }
            field(.marketPrice, issues) {
                numberField("Precio de mercado (opcional)", text: $model.fields.marketPrice, signed: false)
            }
        }
    }

    private func capmSection(_ issues: [DataIssue]) -> some View {
        Section {
            field(.riskFreeRate, issues) {
                numberField("Tipo libre de riesgo (%)", text: $model.fields.riskFreeRate, signed: true)
            }
            field(.beta, issues) {
                numberField("Beta", text: $model.fields.beta, signed: true)
            }
            field(.marketRiskPremium, issues) {
                numberField("Prima de riesgo de mercado (%)", text: $model.fields.marketRiskPremium, signed: false)
            }
        } header: {
            Text("CAPM (opcional)")
        } footer: {
            Text("Si los rellenas, se precargan al valorar. Siempre podrás revisarlos antes de calcular.")
        }
    }

    private func yearsSection(_ issues: [DataIssue]) -> some View {
        Section {
            ForEach($model.fields.years) { $row in
                let index = model.fields.years.firstIndex { $0.id == row.id } ?? 0
                YearRowEditor(
                    row: $row,
                    freeCashFlow: model.freeCashFlow(for: row),
                    messages: model.messages(forRow: index, issues: issues)
                )
            }
            .onDelete { model.deleteYears(at: $0) }

            Button("Añadir año", systemImage: "plus.circle") {
                model.addYear()
            }
            ForEach(model.yearsMessages(issues: issues), id: \.self) { message in
                FieldMessage(text: message.text, isError: message.isError)
            }
        } header: {
            Text("Años fiscales")
        } footer: {
            Text("Importes en la escala elegida. CapEx en positivo. Inflación media anual en %. Desliza para eliminar un año.")
        }
    }

    // MARK: Componentes

    private func field(
        _ field: CompanyField,
        _ issues: [DataIssue],
        @ViewBuilder content: () -> some View
    ) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            content()
            if let message = model.message(for: field, issues: issues) {
                FieldMessage(text: message.text, isError: message.isError)
            }
        }
    }

    private func numberField(_ title: LocalizedStringKey, text: Binding<String>, signed: Bool) -> some View {
        TextField(title, text: text)
            .keyboardType(signed ? .numbersAndPunctuation : .decimalPad)
    }
}

/// Fila editable de un año fiscal, con el FCF calculado en solo lectura.
private struct YearRowEditor: View {
    @Binding var row: CompanyEditorModel.YearRow
    let freeCashFlow: Decimal?
    let messages: [FieldValidation]

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            TextField("Año", text: $row.year)
                .keyboardType(.numberPad)
                .font(.headline)
            Grid(alignment: .leading, horizontalSpacing: 12, verticalSpacing: 6) {
                GridRow {
                    labeled("Flujo operativo", text: $row.operatingCashFlow)
                    labeled("CapEx", text: $row.capitalExpenditure)
                }
                GridRow {
                    labeled("Inflación (%)", text: $row.inflation)
                    VStack(alignment: .leading, spacing: 2) {
                        Text("FCF")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                        Text(freeCashFlow?.amountText ?? "—")
                            .monospacedDigit()
                    }
                    .accessibilityElement(children: .combine)
                }
            }
            ForEach(messages, id: \.self) { message in
                FieldMessage(text: message.text, isError: message.isError)
            }
        }
        .padding(.vertical, 4)
    }

    private func labeled(_ title: LocalizedStringKey, text: Binding<String>) -> some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(title)
                .font(.caption)
                .foregroundStyle(.secondary)
            TextField(title, text: text)
                .keyboardType(.numbersAndPunctuation)
                .textFieldStyle(.roundedBorder)
                .accessibilityLabel(Text(title))
        }
    }
}

/// Códigos ISO 4217 para el selector de moneda.
enum CurrencyCodes {
    static let all: [String] = Locale.Currency.isoCurrencies
        .map(\.identifier)
        .filter { Locale.current.localizedString(forCurrencyCode: $0) != nil }
        .sorted()

    static func label(for code: String) -> String {
        if let name = Locale.current.localizedString(forCurrencyCode: code) {
            return "\(code) — \(name)"
        }
        return code
    }
}
