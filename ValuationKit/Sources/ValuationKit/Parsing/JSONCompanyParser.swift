import Foundation

/// Parser del formato técnico JSON (§6.1). Los porcentajes van en decimal.
public struct JSONCompanyParser: Sendable {
    public static let supportedSchemaVersion = 1

    public init() {}

    /// Lee y valida el fichero fuera del hilo principal.
    @concurrent
    public func parse(_ data: Data) async throws(ParsingError) -> ParsedCompanies {
        try parseSynchronously(data)
    }

    public func parseSynchronously(_ data: Data) throws(ParsingError) -> ParsedCompanies {
        guard data.count <= ValuationRules.maximumFileSize else {
            throw .fileTooLarge(bytes: data.count)
        }
        guard data.contains(where: { !Self.whitespaceBytes.contains($0) }) else {
            throw .emptyFile
        }

        let root: Any
        do {
            root = try JSONSerialization.jsonObject(with: data)
        } catch {
            throw .malformed(detail: error.localizedDescription)
        }
        guard let object = root as? [String: Any] else {
            throw .malformed(detail: "La raíz del JSON debe ser un objeto.")
        }

        var rootReader = JSONFieldReader(object: object, ticker: nil)
        let version = rootReader.integer("schemaVersion", field: .formatVersion)
        guard version == Self.supportedSchemaVersion else {
            let issues = rootReader.issues.isEmpty
                ? [DataIssue(.error, .unsupportedVersion(found: version), field: .formatVersion)]
                : rootReader.issues
            throw .invalidData(issues)
        }

        guard let rawCompanies = object["companies"], !(rawCompanies is NSNull) else {
            throw .invalidData([DataIssue(.error, .noCompanies)])
        }
        guard let companyObjects = rawCompanies as? [Any] else {
            throw .invalidData([DataIssue(.error, .invalidValue)])
        }
        guard !companyObjects.isEmpty else {
            throw .invalidData([DataIssue(.error, .noCompanies)])
        }

        var companies: [Company] = []
        var issues: [DataIssue] = []
        for element in companyObjects {
            guard let companyObject = element as? [String: Any] else {
                issues.append(DataIssue(.error, .invalidValue))
                continue
            }
            let (draft, readIssues) = Self.draft(from: companyObject)
            let validation = CompanyValidator.validate(draft)
            issues += readIssues + Self.removingDuplicates(of: readIssues, from: validation.issues)
            if let company = validation.company, readIssues.isEmpty {
                companies.append(company)
            }
        }
        issues += CompanyValidator.duplicateTickerIssues(in: companies)

        if issues.contains(where: { $0.severity == .error }) {
            throw .invalidData(issues)
        }
        return ParsedCompanies(companies: companies, warnings: issues)
    }

    private static let whitespaceBytes: Set<UInt8> = [0x20, 0x09, 0x0A, 0x0D]

    private static func draft(from object: [String: Any]) -> (CompanyDraft, [DataIssue]) {
        let ticker = object["ticker"] as? String
        var reader = JSONFieldReader(object: object, ticker: ticker)
        var draft = CompanyDraft()
        draft.ticker = reader.string("ticker", field: .ticker)
        draft.name = reader.string("name", field: .name)
        draft.currency = reader.string("currency", field: .currency)
        if let unit = reader.string("unit", field: .unit) {
            draft.unit = CurrencyScale(rawValue: unit)
            if draft.unit == nil { reader.report(.invalidValue, .unit) }
        }
        draft.sharesOutstanding = reader.number("sharesOutstanding", field: .sharesOutstanding)
        draft.netDebt = reader.number("netDebt", field: .netDebt)
        draft.marketPrice = reader.number("marketPrice", field: .marketPrice)

        if let capm = reader.object("capm", field: .riskFreeRate) {
            var capmReader = JSONFieldReader(object: capm, ticker: ticker)
            draft.riskFreeRate = capmReader.number("riskFreeRate", field: .riskFreeRate)
            draft.beta = capmReader.number("beta", field: .beta)
            draft.marketRiskPremium = capmReader.number("marketRiskPremium", field: .marketRiskPremium)
            reader.issues += capmReader.issues
        }

        if let years = reader.array("fiscalYears", field: .fiscalYears) {
            for element in years {
                guard let yearObject = element as? [String: Any] else {
                    reader.report(.invalidValue, .fiscalYears)
                    continue
                }
                var yearReader = JSONFieldReader(object: yearObject, ticker: ticker)
                let year = yearReader.integer("year", field: .year)
                yearReader.year = year
                draft.fiscalYears.append(FiscalYearDraft(
                    year: year,
                    operatingCashFlow: yearReader.number("operatingCashFlow", field: .operatingCashFlow),
                    capitalExpenditure: yearReader.number("capitalExpenditure", field: .capitalExpenditure),
                    inflation: yearReader.number("inflation", field: .inflation)
                ))
                reader.issues += yearReader.issues
            }
        } else if reader.issues.allSatisfy({ $0.field != .fiscalYears }) {
            reader.report(.missingField, .fiscalYears)
        }
        return (draft, reader.issues)
    }

    /// Evita informar "falta el campo" de un valor que ya se ha rechazado por tener un tipo incorrecto.
    private static func removingDuplicates(of readIssues: [DataIssue], from issues: [DataIssue]) -> [DataIssue] {
        issues.filter { issue in
            guard issue.kind == .missingField else { return true }
            return !readIssues.contains { $0.field == issue.field && $0.year == issue.year }
        }
    }
}

/// Lectura tipada de los campos de un objeto JSON, acumulando errores de tipo.
private struct JSONFieldReader {
    let object: [String: Any]
    let ticker: String?
    var year: Int?
    var issues: [DataIssue] = []

    init(object: [String: Any], ticker: String?) {
        self.object = object
        self.ticker = ticker
    }

    mutating func report(_ kind: DataIssue.Kind, _ field: CompanyField) {
        issues.append(DataIssue(.error, kind, field: field, year: year, ticker: ticker))
    }

    private func value(_ key: String) -> Any? {
        guard let value = object[key], !(value is NSNull) else { return nil }
        return value
    }

    mutating func string(_ key: String, field: CompanyField) -> String? {
        guard let raw = value(key) else { return nil }
        guard let string = raw as? String else {
            report(.invalidValue, field)
            return nil
        }
        return string
    }

    mutating func number(_ key: String, field: CompanyField) -> Decimal? {
        guard let raw = value(key) else { return nil }
        guard let number = raw as? NSNumber,
              CFGetTypeID(number) != CFBooleanGetTypeID(),
              let decimal = Self.decimal(from: number),
              !decimal.isNaN
        else {
            report(.invalidValue, field)
            return nil
        }
        return decimal
    }

    /// `NSNumber.stringValue` usa 17 dígitos (9.8 → "9.800000000000001"); con `Double`
    /// se usa su representación más corta, que es la que aparece en el fichero.
    private static func decimal(from number: NSNumber) -> Decimal? {
        if let decimalNumber = number as? NSDecimalNumber {
            return decimalNumber.decimalValue
        }
        if CFNumberIsFloatType(number) {
            return Decimal.fromDouble(number.doubleValue)
        }
        return Decimal(number.int64Value)
    }

    mutating func integer(_ key: String, field: CompanyField) -> Int? {
        guard let decimal = number(key, field: field) else { return nil }
        guard decimal == decimal.rounded(scale: 0), abs(decimal) < 1_000_000_000 else {
            report(.invalidValue, field)
            return nil
        }
        return NSDecimalNumber(decimal: decimal).intValue
    }

    mutating func object(_ key: String, field: CompanyField) -> [String: Any]? {
        guard let raw = value(key) else { return nil }
        guard let object = raw as? [String: Any] else {
            report(.invalidValue, field)
            return nil
        }
        return object
    }

    mutating func array(_ key: String, field: CompanyField) -> [Any]? {
        guard let raw = value(key) else { return nil }
        guard let array = raw as? [Any] else {
            report(.invalidValue, field)
            return nil
        }
        return array
    }
}
