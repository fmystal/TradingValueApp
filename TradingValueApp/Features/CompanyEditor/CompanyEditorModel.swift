import Foundation
import Observation
import SwiftData
import ValuationKit

/// Cómo se abre el editor.
enum CompanyEditorRoute: Identifiable {
    case new
    case edit(StoredCompany)
    /// Copia editable de otra empresa (RF-01.6.5); se guarda como empresa nueva.
    case duplicate(Company)

    var id: String {
        switch self {
        case .new: "new"
        case .edit(let stored): "edit-\(stored.id)"
        case .duplicate(let company): "duplicate-\(company.ticker)"
        }
    }
}

/// Estado del formulario de empresa con validación en línea (RF-01.6.4).
@Observable
final class CompanyEditorModel {
    /// Valores tal como los escribe el usuario. Los porcentajes van en %.
    struct Fields: Equatable {
        var ticker = ""
        var name = ""
        var currency = "EUR"
        var unit: CurrencyScale = .millions
        var sharesOutstanding = ""
        var netDebt = ""
        var marketPrice = ""
        var riskFreeRate = ""
        var beta = ""
        var marketRiskPremium = ""
        var years: [YearRow] = []
    }

    struct YearRow: Identifiable, Equatable {
        let id = UUID()
        var year = ""
        var operatingCashFlow = ""
        var capitalExpenditure = ""
        var inflation = ""
    }

    var fields: Fields
    let route: CompanyEditorRoute
    private let original: Fields

    init(route: CompanyEditorRoute) {
        self.route = route
        var fields = Fields()
        switch route {
        case .new:
            let lastYear = Calendar.current.component(.year, from: .now) - 1
            fields.years = (lastYear - 4...lastYear).map { YearRow(year: String($0)) }
        case .edit(let stored):
            if let company = stored.company {
                fields = Self.fields(from: company)
            }
        case .duplicate(let company):
            fields = Self.fields(from: company)
            fields.name = String(localized: "\(company.name) (copia)")
        }
        self.fields = fields
        // Una copia sin guardar también cuenta como cambio.
        if case .duplicate = route {
            self.original = Fields()
        } else {
            self.original = fields
        }
    }

    var title: String {
        switch route {
        case .new, .duplicate: String(localized: "Nueva empresa")
        case .edit: String(localized: "Editar empresa")
        }
    }

    var hasChanges: Bool { fields != original }

    // MARK: Validación

    /// Borrador para el validador. `FiscalYearDraft.row` guarda el índice de la fila.
    var draft: CompanyDraft {
        CompanyDraft(
            ticker: fields.ticker,
            name: fields.name,
            currency: fields.currency,
            unit: fields.unit,
            sharesOutstanding: DecimalInput.parse(fields.sharesOutstanding).value,
            netDebt: DecimalInput.parse(fields.netDebt).value,
            marketPrice: DecimalInput.parse(fields.marketPrice).value,
            riskFreeRate: DecimalInput.parsePercent(fields.riskFreeRate).value,
            beta: DecimalInput.parse(fields.beta).value,
            marketRiskPremium: DecimalInput.parsePercent(fields.marketRiskPremium).value,
            fiscalYears: fields.years.enumerated().map { index, row in
                FiscalYearDraft(
                    year: Int(row.year.trimmingCharacters(in: .whitespaces)),
                    operatingCashFlow: DecimalInput.parse(row.operatingCashFlow).value,
                    capitalExpenditure: DecimalInput.parse(row.capitalExpenditure).value,
                    inflation: DecimalInput.parsePercent(row.inflation).value,
                    row: index
                )
            }
        )
    }

    var validation: CompanyValidation { CompanyValidator.validate(draft) }

    var hasInvalidNumbers: Bool {
        let general = [fields.sharesOutstanding, fields.netDebt, fields.marketPrice,
                       fields.riskFreeRate, fields.beta, fields.marketRiskPremium]
        let yearValues = fields.years.flatMap { [$0.operatingCashFlow, $0.capitalExpenditure, $0.inflation] }
        let invalidYear = fields.years.contains { !$0.year.isEmpty && Int($0.year.trimmingCharacters(in: .whitespaces)) == nil }
        return invalidYear || (general + yearValues).contains { DecimalInput.parse($0).isInvalid }
    }

    var canSave: Bool { !hasInvalidNumbers && validation.company != nil }

    /// Mensaje para un campo general.
    func message(for field: CompanyField, issues: [DataIssue]) -> FieldValidation? {
        if let text = text(of: field), DecimalInput.parse(text).isInvalid {
            return FieldValidation(text: String(localized: "Número no válido"), isError: true)
        }
        return issues.first { $0.field == field && $0.row == nil }.map(FieldValidation.init)
    }

    /// Mensajes de una fila de años.
    func messages(forRow index: Int, issues: [DataIssue]) -> [FieldValidation] {
        guard fields.years.indices.contains(index) else { return [] }
        let row = fields.years[index]
        var messages: [FieldValidation] = []
        if !row.year.isEmpty, Int(row.year.trimmingCharacters(in: .whitespaces)) == nil {
            messages.append(FieldValidation(text: String(localized: "Año no válido"), isError: true))
        }
        let numbers: [(String, CompanyField)] = [
            (row.operatingCashFlow, .operatingCashFlow),
            (row.capitalExpenditure, .capitalExpenditure),
            (row.inflation, .inflation),
        ]
        var invalidFields = Set<CompanyField>()
        for (text, field) in numbers where DecimalInput.parse(text).isInvalid {
            invalidFields.insert(field)
            messages.append(FieldValidation(text: String(localized: "\(field.label): número no válido"), isError: true))
        }
        messages += issues
            .filter { $0.row == index && !($0.kind == .missingField && invalidFields.contains($0.field ?? .year)) }
            .map(FieldValidation.init)
        return messages
    }

    /// Problemas del conjunto de años (número mínimo, huecos).
    func yearsMessages(issues: [DataIssue]) -> [FieldValidation] {
        issues.filter { $0.field == .fiscalYears }.map(FieldValidation.init)
    }

    private func text(of field: CompanyField) -> String? {
        switch field {
        case .sharesOutstanding: fields.sharesOutstanding
        case .netDebt: fields.netDebt
        case .marketPrice: fields.marketPrice
        case .riskFreeRate: fields.riskFreeRate
        case .beta: fields.beta
        case .marketRiskPremium: fields.marketRiskPremium
        default: nil
        }
    }

    // MARK: Acciones

    /// Añade el año siguiente al último (RF-01.6.3).
    func addYear() {
        let latest = fields.years.compactMap { Int($0.year.trimmingCharacters(in: .whitespaces)) }.max()
        let next = latest.map { $0 + 1 } ?? Calendar.current.component(.year, from: .now) - 1
        fields.years.append(YearRow(year: String(next)))
    }

    func deleteYears(at offsets: IndexSet) {
        for index in offsets.sorted(by: >) {
            fields.years.remove(at: index)
        }
    }

    /// FCF de la fila, si OCF y CapEx son válidos.
    func freeCashFlow(for row: YearRow) -> Decimal? {
        guard let ocf = DecimalInput.parse(row.operatingCashFlow).value,
              let capex = DecimalInput.parse(row.capitalExpenditure).value
        else { return nil }
        return FreeCashFlowCalculator.freeCashFlow(operatingCashFlow: ocf, capitalExpenditure: capex)
    }

    @discardableResult
    func save(in context: ModelContext) -> Bool {
        guard !hasInvalidNumbers, let company = validation.company else { return false }
        switch route {
        case .edit(let stored):
            stored.update(with: company)
        case .new, .duplicate:
            context.insert(StoredCompany(origin: .manual, company: company))
        }
        try? context.save()
        return true
    }

    private static func fields(from company: Company) -> Fields {
        Fields(
            ticker: company.ticker,
            name: company.name,
            currency: company.currency,
            unit: company.unit,
            sharesOutstanding: DecimalInput.text(company.sharesOutstanding),
            netDebt: DecimalInput.text(company.netDebt),
            marketPrice: DecimalInput.text(company.marketPrice),
            riskFreeRate: DecimalInput.text(company.capm?.riskFreeRate, percent: true),
            beta: DecimalInput.text(company.capm?.beta),
            marketRiskPremium: DecimalInput.text(company.capm?.marketRiskPremium, percent: true),
            years: company.fiscalYears.map { year in
                YearRow(
                    year: String(year.year),
                    operatingCashFlow: DecimalInput.text(year.operatingCashFlow),
                    capitalExpenditure: DecimalInput.text(year.capitalExpenditure),
                    inflation: DecimalInput.text(year.inflation, percent: true)
                )
            }
        )
    }
}

/// Mensaje de validación de un campo. Los datos que faltan se muestran como información
/// para no llenar de rojo un formulario recién abierto.
struct FieldValidation: Hashable {
    let text: String
    let isError: Bool

    init(text: String, isError: Bool) {
        self.text = text
        self.isError = isError
    }

    init(_ issue: DataIssue) {
        text = issue.message
        isError = issue.severity == .error && issue.kind != .missingField
    }
}
