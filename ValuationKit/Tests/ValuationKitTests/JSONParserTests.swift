import Foundation
import Testing
@testable import ValuationKit

@Suite("Parser JSON")
struct JSONParserTests {
    static let validYears = """
        { "year": 2016, "operatingCashFlow": 5200, "capitalExpenditure": 1500, "inflation": 0.013 },
        { "year": 2017, "operatingCashFlow": 5550, "capitalExpenditure": 1620, "inflation": 0.021 },
        { "year": 2018, "operatingCashFlow": 5810, "capitalExpenditure": 1700, "inflation": 0.019 },
        { "year": 2019, "operatingCashFlow": 6050, "capitalExpenditure": 1750, "inflation": 0.018 },
        { "year": 2020, "operatingCashFlow": 5900, "capitalExpenditure": 1600, "inflation": 0.012 }
        """

    static func companyJSON(
        ticker: String = "ACME",
        shares: String = "1250.5",
        capm: String = #""capm": { "riskFreeRate": 0.042, "beta": 1.15, "marketRiskPremium": 0.055 },"#,
        years: String = validYears
    ) -> String {
        """
        {
          "ticker": "\(ticker)",
          "name": "Acme Corp",
          "currency": "USD",
          "unit": "millions",
          "sharesOutstanding": \(shares),
          "netDebt": 3200.0,
          "marketPrice": 145.30,
          \(capm)
          "fiscalYears": [\(years)]
        }
        """
    }

    static func file(_ companies: String..., version: String = "1") -> Data {
        Data(#"{ "schemaVersion": \#(version), "companies": [\#(companies.joined(separator: ","))] }"#.utf8)
    }

    func issues(_ data: Data) -> [DataIssue] {
        do {
            _ = try JSONCompanyParser().parseSynchronously(data)
            return []
        } catch {
            if case .invalidData(let issues) = error { return issues }
            return []
        }
    }

    @Test func parsesTheSpecificationExampleExactly() async throws {
        let parsed = try await JSONCompanyParser().parse(Self.file(Self.companyJSON()))
        let company = try #require(parsed.companies.first)
        #expect(parsed.warnings.isEmpty)
        #expect(company.ticker == "ACME")
        #expect(company.unit == .millions)
        #expect(company.sharesOutstanding == d("1250.5"))
        #expect(company.marketPrice == d("145.3"))
        #expect(company.capm == CAPMPreset(riskFreeRate: d("0.042"), beta: d("1.15"), marketRiskPremium: d("0.055")))
        #expect(company.fiscalYears.first?.inflation == d("0.013"))
        #expect(company.fiscalYears.count == 5)
    }

    @Test func decimalsAreReadExactly() throws {
        let json = Self.companyJSON()
            .replacingOccurrences(of: "145.30", with: "9.8")
            .replacingOccurrences(of: "3200.0", with: "-0.07")
        let company = try #require(try JSONCompanyParser().parseSynchronously(Self.file(json)).companies.first)
        #expect(company.marketPrice == d("9.8"))
        #expect(company.netDebt == d("-0.07"))
        #expect(company.fiscalYears.first?.operatingCashFlow == 5200)
    }

    @Test func fileErrors() {
        let parser = JSONCompanyParser()
        #expect(throws: ParsingError.emptyFile) { try parser.parseSynchronously(Data()) }
        #expect(throws: ParsingError.emptyFile) { try parser.parseSynchronously(Data("  \n".utf8)) }
        let large = Data(count: ValuationRules.maximumFileSize + 1)
        #expect(throws: ParsingError.fileTooLarge(bytes: large.count)) { try parser.parseSynchronously(large) }
        #expect {
            try parser.parseSynchronously(Data("{ \"schemaVersion\": 1, ".utf8))
        } throws: { error in
            if case ParsingError.malformed = error { true } else { false }
        }
        #expect {
            try parser.parseSynchronously(Data("[1, 2]".utf8))
        } throws: { error in
            if case ParsingError.malformed = error { true } else { false }
        }
    }

    @Test func schemaVersion() {
        #expect(issues(Self.file(Self.companyJSON(), version: "2")).map(\.kind) == [.unsupportedVersion(found: 2)])
        #expect(issues(Data(#"{ "companies": [] }"#.utf8)).map(\.kind) == [.unsupportedVersion(found: nil)])
        #expect(issues(Data(#"{ "schemaVersion": "1" }"#.utf8)).map(\.kind) == [.invalidValue])
    }

    @Test func emptyOrInvalidCompanyList() {
        #expect(issues(Data(#"{ "schemaVersion": 1 }"#.utf8)).map(\.kind) == [.noCompanies])
        #expect(issues(Data(#"{ "schemaVersion": 1, "companies": [] }"#.utf8)).map(\.kind) == [.noCompanies])
        #expect(issues(Data(#"{ "schemaVersion": 1, "companies": {} }"#.utf8)).map(\.kind) == [.invalidValue])
        #expect(issues(Data(#"{ "schemaVersion": 1, "companies": [3] }"#.utf8)).map(\.kind) == [.invalidValue])
    }

    @Test func missingInflationReportsYearAndField() {
        let years = Self.validYears.replacingOccurrences(of: #", "inflation": 0.019"#, with: "")
        let found = issues(Self.file(Self.companyJSON(years: years)))
        #expect(found.count == 1)
        #expect(found.first?.kind == .missingField)
        #expect(found.first?.field == .inflation)
        #expect(found.first?.year == 2018)
        #expect(found.first?.ticker == "ACME")
    }

    @Test func wrongTypesAreReportedOnce() {
        let found = issues(Self.file(Self.companyJSON(shares: #""mucho""#)))
        #expect(found.map(\.kind) == [.invalidValue])
        #expect(found.first?.field == .sharesOutstanding)

        let boolean = issues(Self.file(Self.companyJSON(shares: "true")))
        #expect(boolean.map(\.kind) == [.invalidValue])

        let fractionalYear = Self.validYears.replacingOccurrences(of: "2016", with: "2016.5")
        #expect(issues(Self.file(Self.companyJSON(years: fractionalYear))).contains { $0.field == .year })
    }

    @Test func invalidStructures() {
        let notObject = issues(Self.file(Self.companyJSON(capm: #""capm": 3,"#)))
        #expect(notObject.contains { $0.kind == .invalidValue && $0.field == .riskFreeRate })

        let yearsNotArray = issues(Self.file(Self.companyJSON(years: "").replacingOccurrences(of: "[]", with: "3")))
        #expect(yearsNotArray.contains { $0.kind == .invalidValue && $0.field == .fiscalYears })

        let yearNotObject = issues(Self.file(Self.companyJSON(years: Self.validYears + ", 7")))
        #expect(yearNotObject.contains { $0.kind == .invalidValue && $0.field == .fiscalYears })

        let badUnit = Self.companyJSON().replacingOccurrences(of: "\"millions\"", with: "\"billions\"")
        #expect(issues(Self.file(badUnit)).contains { $0.kind == .invalidValue && $0.field == .unit })
    }

    @Test func missingFiscalYears() {
        let json = Self.companyJSON().replacingOccurrences(of: #""fiscalYears": ["#, with: #""otherKey": ["#)
        #expect(issues(Self.file(json)).contains { $0.kind == .missingField && $0.field == .fiscalYears })
    }

    @Test func duplicateYearsAndGaps() {
        let duplicated = Self.validYears.replacingOccurrences(of: "2017", with: "2016")
        #expect(issues(Self.file(Self.companyJSON(years: duplicated))).contains { $0.kind == .duplicateYear })

        let recentGap = Self.validYears.replacingOccurrences(of: "2018", with: "2014")
        #expect(issues(Self.file(Self.companyJSON(years: recentGap))).map(\.kind) == [.recentYearsNotConsecutive(missingYear: 2018)])
    }

    @Test func earlierGapIsAWarning() throws {
        let years = Self.validYears + #", { "year": 2014, "operatingCashFlow": 5000, "capitalExpenditure": 1400, "inflation": 0.01 }"#
        let parsed = try JSONCompanyParser().parseSynchronously(Self.file(Self.companyJSON(years: years)))
        #expect(parsed.warnings.map(\.kind) == [.earlierYearsGap(missingYear: 2015)])
        #expect(parsed.companies.first?.fiscalYears.count == 6)
    }

    @Test(arguments: [("-0.01", true), ("0.10", true), ("-0.011", false), ("0.101", false)])
    func inflationBounds(inflation: String, isValid: Bool) {
        let years = Self.validYears.replacingOccurrences(of: "0.013", with: inflation)
        #expect(issues(Self.file(Self.companyJSON(years: years))).isEmpty == isValid)
    }

    @Test func partialAndOutOfRangeCapm() throws {
        let partial = try JSONCompanyParser().parseSynchronously(
            Self.file(Self.companyJSON(capm: #""capm": { "beta": 0.9 },"#))
        )
        #expect(partial.companies.first?.capm == CAPMPreset(beta: d("0.9")))

        let outOfRange = issues(Self.file(Self.companyJSON(capm: #""capm": { "beta": 5.5 },"#)))
        #expect(outOfRange.contains { $0.kind == .outOfRange && $0.field == .beta })
    }

    @Test func duplicateTickerInFile() {
        let found = issues(Self.file(Self.companyJSON(), Self.companyJSON(ticker: "acme")))
        #expect(found.map(\.kind) == [.duplicateTicker])
    }

    @Test func severalCompanies() throws {
        let parsed = try JSONCompanyParser().parseSynchronously(Self.file(Self.companyJSON(), Self.companyJSON(ticker: "OTRA")))
        #expect(parsed.companies.map(\.ticker) == ["ACME", "OTRA"])
    }
}
