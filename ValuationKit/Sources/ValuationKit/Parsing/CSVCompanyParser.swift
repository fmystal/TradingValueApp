import Foundation

/// Parser del CSV pensado para hojas de cálculo (§6.2). Una empresa por fichero.
public struct CSVCompanyParser: Sendable {
    public static let supportedVersion = 1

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
        let text = try Self.decode(data)
        let records = CSVTokenizer.records(in: text)
        guard records.contains(where: { !$0.trimmingCharacters(in: .whitespaces).isEmpty }) else {
            throw .emptyFile
        }
        guard let separator = Self.detectSeparator(in: records) else {
            throw .invalidData([DataIssue(.error, .missingAnnualTable, field: .year)])
        }

        var reader = CSVReader(numbers: CSVNumberParser(decimalSeparator: separator == ";" ? "," : "."))
        for (index, record) in records.enumerated() {
            reader.read(CSVTokenizer.cells(of: record, separator: separator), row: index + 1)
        }
        return try reader.finish()
    }

    // MARK: Codificación

    /// UTF-8 (con o sin BOM) y, si no es válido, Windows-1252.
    static func decode(_ data: Data) throws(ParsingError) -> String {
        let bom: [UInt8] = [0xEF, 0xBB, 0xBF]
        let bytes = data.starts(with: bom) ? Data(data.dropFirst(bom.count)) : data
        if let text = String(data: bytes, encoding: .utf8) {
            return text
        }
        if let text = String(data: bytes, encoding: .windowsCP1252) {
            return text
        }
        throw .unreadableEncoding
    }

    // MARK: Separador

    /// El separador es `;` o `,` y se detecta en la cabecera de la tabla anual,
    /// la fila cuya primera celda es `año`.
    static func detectSeparator(in records: [String]) -> Character? {
        for record in records {
            for separator in [";", ","] as [Character] {
                let cells = trimmedCells(CSVTokenizer.cells(of: record, separator: separator))
                if cells.count >= 4, let first = cells.first, CSVKeys.columns[CSVKeys.normalize(first)] == .year {
                    return separator
                }
            }
        }
        return nil
    }

    /// Celdas sin espacios y sin las celdas vacías finales que añaden las hojas de cálculo.
    static func trimmedCells(_ cells: [String]) -> [String] {
        var result = cells.map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }
        while result.last?.isEmpty == true {
            result.removeLast()
        }
        return result
    }
}

// MARK: - Claves

/// Claves y columnas admitidas, en español y en inglés (JSON).
enum CSVKeys {
    static let general: [String: CompanyField] = [
        "version": .formatVersion, "schemaversion": .formatVersion,
        "ticker": .ticker,
        "nombre": .name, "name": .name,
        "moneda": .currency, "currency": .currency,
        "escala": .unit, "unit": .unit,
        "acciones_en_circulacion": .sharesOutstanding, "sharesoutstanding": .sharesOutstanding,
        "deuda_neta": .netDebt, "netdebt": .netDebt,
        "precio_mercado": .marketPrice, "marketprice": .marketPrice,
        "tipo_libre_riesgo_%": .riskFreeRate, "riskfreerate": .riskFreeRate,
        "beta": .beta,
        "prima_riesgo_mercado_%": .marketRiskPremium, "marketriskpremium": .marketRiskPremium,
    ]

    static let columns: [String: CompanyField] = [
        "ano": .year, "anio": .year, "year": .year,
        "flujo_caja_operativo": .operatingCashFlow, "operatingcashflow": .operatingCashFlow,
        "capex": .capitalExpenditure, "capitalexpenditure": .capitalExpenditure,
        "inflacion_%": .inflation, "inflation": .inflation,
    ]

    static let scales: [String: CurrencyScale] = [
        "unidades": .units, "units": .units,
        "miles": .thousands, "thousands": .thousands,
        "millones": .millions, "millions": .millions,
    ]

    /// Sin distinguir mayúsculas, minúsculas ni tildes (`año` = `ano`).
    static func normalize(_ key: String) -> String {
        key.trimmingCharacters(in: .whitespacesAndNewlines)
            .folding(options: [.caseInsensitive, .diacriticInsensitive], locale: .posix)
            .lowercased()
    }

    /// Las claves terminadas en `_%` se leen en porcentaje.
    static func isPercent(_ normalizedKey: String) -> Bool {
        normalizedKey.hasSuffix("_%")
    }
}

// MARK: - Lectura fila a fila

private struct CSVReader {
    private struct Column {
        let field: CompanyField
        let isPercent: Bool
    }

    let numbers: CSVNumberParser
    private var draft = CompanyDraft()
    private var version: Int?
    private var versionWasInvalid = false
    private var columns: [Int: Column]?
    private var headerRow: Int?
    /// Número de celdas de la cabecera, incluidas las columnas desconocidas.
    private var headerWidth = 0
    private var issues: [DataIssue] = []
    /// Fila de cada dato general, para añadirla a los errores del validador.
    private var generalRows: [CompanyField: Int] = [:]
    /// Campos con formato incorrecto, para no informar además de que faltan.
    private var rejected = Set<FieldLocation>()

    private struct FieldLocation: Hashable {
        let field: CompanyField?
        let row: Int?
    }

    init(numbers: CSVNumberParser) {
        self.numbers = numbers
    }

    mutating func read(_ rawCells: [String], row: Int) {
        let cells = CSVCompanyParser.trimmedCells(rawCells)
        guard let first = cells.first, !first.hasPrefix("#") else { return }

        if let columns {
            readYear(cells, columns: columns, row: row)
        } else if CSVKeys.columns[CSVKeys.normalize(first)] == .year {
            readHeader(cells, row: row)
        } else {
            readGeneral(cells, row: row)
        }
    }

    private mutating func readHeader(_ cells: [String], row: Int) {
        var columns: [Int: Column] = [:]
        for (index, cell) in cells.enumerated() {
            let key = CSVKeys.normalize(cell)
            if let field = CSVKeys.columns[key], !columns.values.contains(where: { $0.field == field }) {
                columns[index] = Column(field: field, isPercent: CSVKeys.isPercent(key))
            } else {
                issues.append(DataIssue(.warning, .unknownKey(cell), row: row))
            }
        }
        for field in [CompanyField.operatingCashFlow, .capitalExpenditure, .inflation]
        where !columns.values.contains(where: { $0.field == field }) {
            issues.append(DataIssue(.error, .missingField, field: field, row: row))
        }
        self.columns = columns
        headerRow = row
        headerWidth = cells.count
    }

    private mutating func readGeneral(_ cells: [String], row: Int) {
        let key = CSVKeys.normalize(cells[0])
        guard let field = CSVKeys.general[key] else {
            issues.append(DataIssue(.warning, .unknownKey(cells[0]), row: row))
            return
        }
        generalRows[field] = row
        let value = cells.count > 1 ? cells[1] : ""

        switch field {
        case .formatVersion:
            switch numbers.parse(value, allowsPercentSuffix: false) {
            case .value(let number) where number == number.rounded(scale: 0):
                version = NSDecimalNumber(decimal: number).intValue
            case .empty:
                version = nil
            default:
                versionWasInvalid = true
                issues.append(DataIssue(.error, .unsupportedVersion(found: nil), field: field, row: row))
            }
        case .ticker:
            draft.ticker = value.nilIfEmpty
        case .name:
            draft.name = value.nilIfEmpty
        case .currency:
            draft.currency = value.nilIfEmpty
        case .unit:
            guard !value.isEmpty else { return }
            if let scale = CSVKeys.scales[CSVKeys.normalize(value)] {
                draft.unit = scale
            } else {
                reject(.invalidValue, field: field, row: row)
            }
        case .sharesOutstanding:
            draft.sharesOutstanding = number(value, field: field, isPercent: false, row: row)
        case .netDebt:
            draft.netDebt = number(value, field: field, isPercent: false, row: row)
        case .marketPrice:
            draft.marketPrice = number(value, field: field, isPercent: false, row: row)
        case .riskFreeRate:
            draft.riskFreeRate = number(value, field: field, isPercent: CSVKeys.isPercent(key), row: row)
        case .beta:
            draft.beta = number(value, field: field, isPercent: false, row: row)
        case .marketRiskPremium:
            draft.marketRiskPremium = number(value, field: field, isPercent: CSVKeys.isPercent(key), row: row)
        default:
            break
        }
    }

    private mutating func readYear(_ cells: [String], columns: [Int: Column], row: Int) {
        var fiscalYear = FiscalYearDraft(row: row)
        if let yearIndex = columns.first(where: { $0.value.field == .year })?.key, yearIndex < cells.count {
            switch numbers.parse(cells[yearIndex], allowsPercentSuffix: false) {
            case .value(let number) where number == number.rounded(scale: 0) && abs(number) < 100_000:
                fiscalYear.year = NSDecimalNumber(decimal: number).intValue
            case .empty:
                break
            default:
                reject(.invalidValue, field: .year, row: row)
            }
        }

        for (index, column) in columns where column.field != .year && index < cells.count {
            let value = number(cells[index], field: column.field, isPercent: column.isPercent, row: row, year: fiscalYear.year)
            switch column.field {
            case .operatingCashFlow: fiscalYear.operatingCashFlow = value
            case .capitalExpenditure: fiscalYear.capitalExpenditure = value
            case .inflation: fiscalYear.inflation = value
            default: break
            }
        }

        if cells.count > headerWidth, cells[headerWidth...].contains(where: { !$0.isEmpty }) {
            issues.append(DataIssue(.error, .unexpectedExtraCells, year: fiscalYear.year, row: row))
        }
        draft.fiscalYears.append(fiscalYear)
    }

    private mutating func number(
        _ text: String,
        field: CompanyField,
        isPercent: Bool,
        row: Int,
        year: Int? = nil
    ) -> Decimal? {
        switch numbers.parse(text, allowsPercentSuffix: isPercent) {
        case .empty:
            return nil
        case .value(let value):
            return isPercent ? value / 100 : value
        case .invalid(let suggestion):
            reject(.invalidNumberFormat(text: text, suggestion: suggestion), field: field, row: row, year: year)
            return nil
        }
    }

    private mutating func reject(_ kind: DataIssue.Kind, field: CompanyField, row: Int, year: Int? = nil) {
        issues.append(DataIssue(.error, kind, field: field, year: year, row: row))
        rejected.insert(FieldLocation(field: field, row: row))
    }

    mutating func finish() throws(ParsingError) -> ParsedCompanies {
        if headerRow == nil {
            issues.append(DataIssue(.error, .missingAnnualTable, field: .year))
        }
        if !versionWasInvalid, version != CSVCompanyParser.supportedVersion {
            issues.append(DataIssue(
                .error,
                .unsupportedVersion(found: version),
                field: .formatVersion,
                row: generalRows[.formatVersion]
            ))
        }

        let validation = CompanyValidator.validate(draft)
        let ticker = draft.ticker
        for var issue in validation.issues {
            if issue.row == nil, let field = issue.field {
                issue.row = generalRows[field]
            }
            if issue.kind == .missingField, rejected.contains(FieldLocation(field: issue.field, row: issue.row)) {
                continue
            }
            issues.append(issue)
        }
        issues = issues.map { issue in
            var issue = issue
            issue.ticker = issue.ticker ?? ticker
            return issue
        }

        guard let company = validation.company, !issues.contains(where: { $0.severity == .error }) else {
            throw .invalidData(issues)
        }
        return ParsedCompanies(companies: [company], warnings: issues)
    }
}
