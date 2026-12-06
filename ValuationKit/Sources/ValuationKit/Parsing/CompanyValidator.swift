import Foundation

/// Resultado de validar una empresa.
public struct CompanyValidation: Hashable, Sendable {
    /// Solo si no hay ningún error.
    public var company: Company?
    public var issues: [DataIssue]

    public var errors: [DataIssue] { issues.filter { $0.severity == .error } }
    public var warnings: [DataIssue] { issues.filter { $0.severity == .warning } }
}

/// Reglas de validación de §6.3, comunes a la importación y al editor (RF-01.6.4).
///
/// La versión de formato (regla 1), el tamaño del fichero (regla 11) y las reglas
/// propias del CSV (12 y 13) las comprueban los parsers.
public enum CompanyValidator {
    static let isoCurrencyCodes = Set(Locale.Currency.isoCurrencies.map(\.identifier))

    public static func validate(_ draft: CompanyDraft) -> CompanyValidation {
        let ticker = draft.ticker?.trimmingCharacters(in: .whitespacesAndNewlines).nilIfEmpty
        var issues: [DataIssue] = []

        func add(
            _ severity: DataIssue.Severity,
            _ kind: DataIssue.Kind,
            _ field: CompanyField?,
            year: Int? = nil,
            row: Int? = nil
        ) {
            issues.append(DataIssue(severity, kind, field: field, year: year, row: row, ticker: ticker))
        }

        // Datos generales.
        if ticker == nil { add(.error, .missingField, .ticker) }
        let name = draft.name?.trimmingCharacters(in: .whitespacesAndNewlines).nilIfEmpty
        if name == nil { add(.error, .missingField, .name) }

        let currency = draft.currency?.trimmingCharacters(in: .whitespacesAndNewlines).uppercased().nilIfEmpty
        if let currency {
            if !isoCurrencyCodes.contains(currency) { add(.error, .invalidValue, .currency) }
        } else {
            add(.error, .missingField, .currency)
        }
        if draft.unit == nil { add(.error, .missingField, .unit) }

        if let shares = draft.sharesOutstanding {
            if shares <= 0 { add(.error, .outOfRange, .sharesOutstanding) }
        } else {
            add(.error, .missingField, .sharesOutstanding)
        }
        if draft.netDebt == nil { add(.error, .missingField, .netDebt) }
        if let price = draft.marketPrice, price <= 0 { add(.error, .outOfRange, .marketPrice) }

        // CAPM opcional (regla 9).
        if let value = draft.riskFreeRate, !ValuationRules.riskFreeRateRange.contains(value) {
            add(.error, .outOfRange, .riskFreeRate)
        }
        if let value = draft.beta, !ValuationRules.betaRange.contains(value) {
            add(.error, .outOfRange, .beta)
        }
        if let value = draft.marketRiskPremium, !ValuationRules.marketRiskPremiumRange.contains(value) {
            add(.error, .outOfRange, .marketRiskPremium)
        }

        // Años fiscales (reglas 3, 7, 8 y 10).
        var fiscalYears: [FiscalYear] = []
        var seenYears = Set<Int>()
        for draftYear in draft.fiscalYears {
            let row = draftYear.row
            guard let year = draftYear.year else {
                add(.error, .missingField, .year, row: row)
                continue
            }
            guard ValuationRules.fiscalYearRange.contains(year) else {
                add(.error, .outOfRange, .year, year: year, row: row)
                continue
            }
            guard seenYears.insert(year).inserted else {
                add(.error, .duplicateYear, .year, year: year, row: row)
                continue
            }

            let operatingCashFlow = draftYear.operatingCashFlow
            if operatingCashFlow == nil { add(.error, .missingField, .operatingCashFlow, year: year, row: row) }

            var capitalExpenditure = draftYear.capitalExpenditure
            if let capex = capitalExpenditure, capex < 0 {
                add(.warning, .negativeCapitalExpenditureCorrected, .capitalExpenditure, year: year, row: row)
                capitalExpenditure = abs(capex)
            } else if capitalExpenditure == nil {
                add(.error, .missingField, .capitalExpenditure, year: year, row: row)
            }

            let inflation = draftYear.inflation
            if let inflation {
                if !ValuationRules.inflationRange.contains(inflation) {
                    add(.error, .outOfRange, .inflation, year: year, row: row)
                }
            } else {
                add(.error, .missingField, .inflation, year: year, row: row)
            }

            if let operatingCashFlow, let capitalExpenditure, let inflation {
                fiscalYears.append(FiscalYear(
                    year: year,
                    operatingCashFlow: operatingCashFlow,
                    capitalExpenditure: capitalExpenditure,
                    inflation: inflation
                ))
            }
        }

        // Continuidad de los años (reglas 3, 4 y 5).
        if seenYears.count < ValuationRules.minimumFiscalYears {
            add(.error, .notEnoughYears(found: seenYears.count), .fiscalYears)
        } else if case .gap(let missing) = HistorySelector.availability(
            ofLatest: ValuationRules.minimumFiscalYears,
            in: seenYears
        ) {
            add(.error, .recentYearsNotConsecutive(missingYear: missing), .fiscalYears)
        } else if let latest = seenYears.max(), let earliest = seenYears.min() {
            let firstOlderYear = latest - ValuationRules.minimumFiscalYears
            if firstOlderYear >= earliest,
               let missing = stride(from: firstOlderYear, through: earliest, by: -1).first(where: { !seenYears.contains($0) }) {
                add(.warning, .earlierYearsGap(missingYear: missing), .fiscalYears)
            }
        }

        let hasErrors = issues.contains { $0.severity == .error }
        guard !hasErrors,
              let ticker, let name, let currency,
              let unit = draft.unit,
              let shares = draft.sharesOutstanding,
              let netDebt = draft.netDebt
        else {
            return CompanyValidation(company: nil, issues: issues)
        }

        let capm = CAPMPreset(
            riskFreeRate: draft.riskFreeRate,
            beta: draft.beta,
            marketRiskPremium: draft.marketRiskPremium
        )
        let company = Company(
            ticker: ticker,
            name: name,
            currency: currency,
            unit: unit,
            sharesOutstanding: shares,
            netDebt: netDebt,
            marketPrice: draft.marketPrice,
            capm: capm.isEmpty ? nil : capm,
            fiscalYears: fiscalYears
        )
        return CompanyValidation(company: company, issues: issues)
    }

    /// Error si el mismo ticker aparece varias veces en un fichero (RF-01.7.1).
    static func duplicateTickerIssues(in companies: [Company]) -> [DataIssue] {
        var seen = Set<String>()
        var reported = Set<String>()
        var issues: [DataIssue] = []
        for company in companies {
            let key = company.ticker.uppercased()
            if !seen.insert(key).inserted, reported.insert(key).inserted {
                issues.append(DataIssue(.error, .duplicateTicker, field: .ticker, ticker: company.ticker))
            }
        }
        return issues
    }
}

extension String {
    var nilIfEmpty: String? { isEmpty ? nil : self }
}
