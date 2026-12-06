import Foundation
import Testing
@testable import ValuationKit

@Suite("Parser CSV")
struct CSVParserTests {
    /// Filas 1–11 datos generales, 12 vacía, 13 cabecera y 14–18 años.
    static let general = [
        "version;1",
        "ticker;ACME",
        "nombre;Acme Corp",
        "moneda;EUR",
        "escala;millones",
        "acciones_en_circulacion;1250,5",
        "deuda_neta;3200",
        "precio_mercado;14,53",
        "tipo_libre_riesgo_%;3,2",
        "beta;1,15",
        "prima_riesgo_mercado_%;5,5",
        "",
    ]
    static let header = "año;flujo_caja_operativo;capex;inflacion_%"
    static let years = [
        "2021;5200;1500;-0,2",
        "2022;5550;1620;2,0",
        "2023;5810;1700;1,7",
        "2024;6050;1750;0,7",
        "2025;5900;1600;-0,3",
    ]

    static func lines(
        general: [String] = general,
        header: String = header,
        years: [String] = years
    ) -> [String] {
        general + [header] + years
    }

    static func data(_ lines: [String], lineEnding: String = "\n") -> Data {
        Data(lines.joined(separator: lineEnding).utf8)
    }

    func parse(_ lines: [String]) throws(ParsingError) -> Company? {
        try CSVCompanyParser().parseSynchronously(Self.data(lines)).companies.first
    }

    func issues(_ lines: [String]) -> [DataIssue] {
        issues(Self.data(lines))
    }

    func issues(_ data: Data) -> [DataIssue] {
        do {
            return try CSVCompanyParser().parseSynchronously(data).warnings
        } catch {
            if case .invalidData(let issues) = error { return issues }
            return []
        }
    }

    // MARK: Plantilla

    @Test func templateRoundTripsWithoutErrorsOrWarnings() async throws {
        let parsed = try await CSVCompanyParser().parse(CSVTemplate.data)
        #expect(parsed.warnings.isEmpty)
        #expect(parsed.companies == [CSVTemplate.sampleCompany])
        #expect(CSVTemplate.sampleCompany.fiscalYears.count == 10)
    }

    @Test func templateIsSpreadsheetFriendly() throws {
        let data = CSVTemplate.data
        #expect(data.starts(with: [0xEF, 0xBB, 0xBF]))
        let text = try #require(String(data: data.dropFirst(3), encoding: .utf8))
        #expect(text.hasPrefix("# Plantilla Trading Value App."))
        #expect(text.contains("año;flujo_caja_operativo;capex;inflacion_%\r\n2016;5200;1500;-0,2\r\n"))
        #expect(text.contains("acciones_en_circulacion;1250,5"))
        #expect(text.contains("tipo_libre_riesgo_%;3,2"))
        #expect(CSVTemplate.fileName == "plantilla_trading_value.csv")
    }

    @Test func writerRoundTripsAnyCompany() throws {
        var company = CSVTemplate.sampleCompany
        company.name = #"Acme; "La Original""#
        company.marketPrice = nil
        company.capm = nil
        let data = CSVCompanyWriter.data(for: company)
        #expect(try CSVCompanyParser().parseSynchronously(data).companies == [company])
    }

    // MARK: Formatos

    @Test func semicolonWithDecimalComma() throws {
        let company = try #require(try parse(Self.lines()))
        #expect(company.sharesOutstanding == d("1250.5"))
        #expect(company.marketPrice == d("14.53"))
        #expect(company.capm == CAPMPreset(riskFreeRate: d("0.032"), beta: d("1.15"), marketRiskPremium: d("0.055")))
        #expect(company.fiscalYears.first?.inflation == d("-0.002"))
        #expect(company.unit == .millions)
    }

    @Test func commaWithDecimalPoint() throws {
        let lines = Self.lines().map { line in
            line.replacingOccurrences(of: ",", with: ".").replacingOccurrences(of: ";", with: ",")
        }
        let company = try #require(try parse(lines))
        #expect(company.sharesOutstanding == d("1250.5"))
        #expect(company.fiscalYears.first?.inflation == d("-0.002"))
    }

    @Test(arguments: ["\n", "\r\n", "\r"])
    func lineEndings(lineEnding: String) throws {
        let parsed = try CSVCompanyParser().parseSynchronously(Self.data(Self.lines(), lineEnding: lineEnding))
        #expect(parsed.companies.first?.fiscalYears.count == 5)
    }

    @Test func utf8WithBOM() throws {
        let data = Data([0xEF, 0xBB, 0xBF]) + Self.data(Self.lines())
        #expect(try CSVCompanyParser().parseSynchronously(data).companies.first?.ticker == "ACME")
    }

    @Test func windows1252() throws {
        var lines = Self.lines()
        lines[2] = "nombre;Compañía Española"
        let data = try #require(lines.joined(separator: "\r\n").data(using: .windowsCP1252))
        #expect(String(data: data, encoding: .utf8) == nil)
        let company = try CSVCompanyParser().parseSynchronously(data).companies.first
        #expect(company?.name == "Compañía Española")
    }

    @Test func percentagesWithAndWithoutSuffix() throws {
        var lines = Self.lines()
        lines[8] = "tipo_libre_riesgo_%;3,2%"
        lines[10] = "prima_riesgo_mercado_%;5,5 %"
        let company = try #require(try parse(lines))
        #expect(company.capm?.riskFreeRate == d("0.032"))
        #expect(company.capm?.marketRiskPremium == d("0.055"))
    }

    @Test func keysWithoutAccentsAndInEnglish() throws {
        let general = [
            "schemaVersion;1", "TICKER;ACME", "Name;Acme Corp", "currency;EUR", "unit;millions",
            "sharesOutstanding;1250,5", "netDebt;-100", "marketPrice;", "riskFreeRate;0,032",
            "Beta;1,15", "marketRiskPremium;0,055",
        ]
        let company = try #require(try parse(Self.lines(
            general: general,
            header: "Year;operatingCashFlow;capitalExpenditure;inflation",
            years: ["2021;5200;1500;-0,002", "2022;5550;1620;0,02", "2023;5810;1700;0,017",
                    "2024;6050;1750;0,007", "2025;5900;1600;-0,003"]
        )))
        // Sin `_%`, los valores se leen en decimal.
        #expect(company.capm?.riskFreeRate == d("0.032"))
        #expect(company.fiscalYears[1].inflation == d("0.02"))
        #expect(company.netDebt == -100)
        #expect(company.marketPrice == nil)

        for yearKey in ["ano", "anio", "AÑO"] {
            #expect(try parse(Self.lines(header: Self.header.replacingOccurrences(of: "año", with: yearKey))) != nil)
        }
    }

    @Test func commentsBlankRowsAndTrailingCells() throws {
        var lines = ["# Comentario; con separador", ";;;", ""]
        lines += Self.general.map { $0.isEmpty ? $0 : $0 + ";;" }
        lines += [Self.header + ";;", "# otro comentario"]
        lines += Self.years.map { $0 + ";" }
        let parsed = try CSVCompanyParser().parseSynchronously(Self.data(lines))
        #expect(parsed.warnings.isEmpty)
        #expect(parsed.companies.first?.fiscalYears.count == 5)
    }

    @Test func quotedText() throws {
        var lines = Self.lines()
        lines[2] = #"nombre;"Acme; ""Corp"" S.A.""#
        let company = try #require(try parse(lines))
        #expect(company.name == #"Acme; "Corp" S.A."#)
    }

    @Test func unicodeMinusSign() throws {
        var lines = Self.lines()
        lines[6] = "deuda_neta;\u{2212}150,5"
        #expect(try parse(lines)?.netDebt == d("-150.5"))
    }

    // MARK: Errores y avisos

    @Test func thousandsSeparatorIsRejectedWithSuggestion() {
        var lines = Self.lines()
        lines[5] = "acciones_en_circulacion;1.250,5"
        let issue = issues(lines).first
        #expect(issue?.kind == .invalidNumberFormat(text: "1.250,5", suggestion: "1250,5"))
        #expect(issue?.field == .sharesOutstanding)
        #expect(issue?.row == 6)
        #expect(issues(lines).count == 1)
    }

    @Test func wrongDecimalSeparatorInATableCell() {
        var lines = Self.lines()
        lines[13] = "2021;5200.5;1500;-0,2"
        let found = issues(lines)
        #expect(found.map(\.kind) == [.invalidNumberFormat(text: "5200.5", suggestion: "5200,5")])
        #expect(found.first?.row == 14)
        #expect(found.first?.year == 2021)
        #expect(found.first?.field == .operatingCashFlow)
    }

    @Test(arguments: [
        ("1.250", "1250"),
        ("1 250,5", "1250,5"),
        ("1.250.000", "1250000"),
        ("12.5", "12,5"),
        ("abc", nil),
    ] as [(String, String?)])
    func numberSuggestions(text: String, suggestion: String?) {
        let parser = CSVNumberParser(decimalSeparator: ",")
        #expect(parser.parse(text, allowsPercentSuffix: false) == .invalid(suggestion: suggestion))
    }

    @Test func numberParserAcceptedForms() {
        let parser = CSVNumberParser(decimalSeparator: ",")
        #expect(parser.parse("+12", allowsPercentSuffix: false) == .value(12))
        #expect(parser.parse(",5", allowsPercentSuffix: false) == .value(d("0.5")))
        #expect(parser.parse("  ", allowsPercentSuffix: false) == .empty)
        #expect(parser.parse("5%", allowsPercentSuffix: false) == .invalid(suggestion: nil))
        #expect(parser.parse("5,", allowsPercentSuffix: false) == .invalid(suggestion: nil))
        #expect(parser.parse("-", allowsPercentSuffix: false) == .invalid(suggestion: nil))
    }

    @Test func missingInflationReportsRow() {
        var lines = Self.lines()
        lines[15] = "2023;5810;1700;"
        let found = issues(lines)
        #expect(found.map(\.kind) == [.missingField])
        #expect(found.first?.field == .inflation)
        #expect(found.first?.row == 16)
        #expect(found.first?.year == 2023)
    }

    @Test func inflationOutOfRangeReportsRow() {
        var lines = Self.lines()
        lines[17] = "2025;5900;1600;10,5"
        let found = issues(lines)
        #expect(found.map(\.kind) == [.outOfRange])
        #expect(found.first?.row == 18)
    }

    @Test func inflationLimitsAreValid() throws {
        var lines = Self.lines()
        lines[13] = "2021;5200;1500;-1"
        lines[14] = "2022;5550;1620;10"
        #expect(try parse(lines)?.fiscalYears.prefix(2).map(\.inflation) == [d("-0.01"), d("0.1")])
    }

    @Test func negativeCapexWarning() throws {
        var lines = Self.lines()
        lines[13] = "2021;5200;-1500;-0,2"
        let parsed = try CSVCompanyParser().parseSynchronously(Self.data(lines))
        #expect(parsed.warnings.map(\.kind) == [.negativeCapitalExpenditureCorrected])
        #expect(parsed.warnings.first?.row == 14)
        #expect(parsed.companies.first?.fiscalYears.first?.capitalExpenditure == 1500)
    }

    @Test func unknownKeysAndColumnsAreIgnoredWithWarning() throws {
        var lines = Self.lines(header: Self.header + ";notas", years: Self.years.map { $0 + ";texto" })
        lines.insert("sector;Industria", at: 1)
        let parsed = try CSVCompanyParser().parseSynchronously(Self.data(lines))
        #expect(parsed.warnings.map(\.kind) == [.unknownKey("sector"), .unknownKey("notas")])
        #expect(parsed.warnings.first?.row == 2)
    }

    @Test func extraCellsUsuallyMeanAWrongDecimalSeparator() {
        let lines = Self.lines().map { line in
            line.replacingOccurrences(of: ";", with: ",")
        }
        // Con `,` como separador, "1250,5" ocupa dos celdas.
        #expect(issues(lines).contains { $0.kind == .unexpectedExtraCells })
    }

    @Test func versionErrors() {
        var lines = Self.lines()
        lines[0] = "version;2"
        #expect(issues(lines).map(\.kind) == [.unsupportedVersion(found: 2)])
        lines[0] = "version;uno"
        #expect(issues(lines).map(\.kind) == [.unsupportedVersion(found: nil)])
        lines.removeFirst()
        #expect(issues(lines).map(\.kind) == [.unsupportedVersion(found: nil)])
    }

    @Test func invalidScaleAndMissingFields() {
        var lines = Self.lines()
        lines[4] = "escala;billones"
        lines[1] = "ticker;"
        let found = issues(lines)
        #expect(found.contains { $0.kind == .invalidValue && $0.field == .unit && $0.row == 5 })
        #expect(found.contains { $0.kind == .missingField && $0.field == .ticker })
        #expect(!found.contains { $0.kind == .missingField && $0.field == .unit })
    }

    @Test func invalidYearCell() {
        var lines = Self.lines()
        lines[13] = "dos mil;5200;1500;-0,2"
        #expect(issues(lines).contains { $0.kind == .invalidValue && $0.field == .year && $0.row == 14 })
    }

    @Test func headerWithoutRequiredColumns() {
        let lines = Self.lines(header: "año;flujo_caja_operativo;capex;otra", years: Self.years)
        #expect(issues(lines).contains { $0.kind == .missingField && $0.field == .inflation && $0.row == 13 })
    }

    @Test func fileErrors() {
        let parser = CSVCompanyParser()
        #expect(throws: ParsingError.emptyFile) { try parser.parseSynchronously(Data()) }
        #expect(throws: ParsingError.emptyFile) { try parser.parseSynchronously(Data("\n \n".utf8)) }
        let large = Data(count: ValuationRules.maximumFileSize + 1)
        #expect(throws: ParsingError.fileTooLarge(bytes: large.count)) { try parser.parseSynchronously(large) }
        #expect(issues(Self.data(Self.general)).map(\.kind) == [.missingAnnualTable])
        #expect(throws: ParsingError.unreadableEncoding) { try CSVCompanyParser.decode(Data([0x81, 0x8D, 0xFF])) }
    }

    @Test func tokenizerKeepsLineBreaksInsideQuotes() {
        let records = CSVTokenizer.records(in: "a;\"b\nc\"\r\nd;e")
        #expect(records == ["a;\"b\nc\"", "d;e"])
        #expect(CSVTokenizer.cells(of: records[0], separator: ";") == ["a", "b\nc"])
    }
}
