import Foundation
import Testing
@testable import ValuationKit

@Suite("Validación de empresas")
struct ValidatorTests {
    static func validDraft() -> CompanyDraft {
        CompanyDraft(
            ticker: " ACME ",
            name: "Acme Corp",
            currency: "usd",
            unit: .millions,
            sharesOutstanding: d("1250.5"),
            netDebt: 3200,
            fiscalYears: (2021...2025).reversed().map {
                FiscalYearDraft(year: $0, operatingCashFlow: 5000, capitalExpenditure: 1500, inflation: d("0.02"))
            }
        )
    }

    func kinds(_ draft: CompanyDraft) -> [DataIssue.Kind] {
        CompanyValidator.validate(draft).issues.map(\.kind)
    }

    @Test func validDraftProducesACompany() throws {
        let validation = CompanyValidator.validate(Self.validDraft())
        let company = try #require(validation.company)
        #expect(validation.issues.isEmpty)
        #expect(company.ticker == "ACME")
        #expect(company.currency == "USD")
        #expect(company.capm == nil)
        #expect(company.fiscalYears.map(\.year) == Array(2021...2025))
    }

    @Test func editingRoundTripsThroughDraft() throws {
        let company = try #require(CompanyValidator.validate(Self.validDraft()).company)
        #expect(CompanyValidator.validate(CompanyDraft(company)).company == company)
    }

    @Test func missingGeneralFields() {
        let validation = CompanyValidator.validate(CompanyDraft(fiscalYears: Self.validDraft().fiscalYears))
        let missing = Set(validation.errors.filter { $0.kind == .missingField }.compactMap(\.field))
        #expect(missing == [.ticker, .name, .currency, .unit, .sharesOutstanding, .netDebt])
        #expect(validation.company == nil)
    }

    @Test func invalidCurrencyAndShares() {
        var draft = Self.validDraft()
        draft.currency = "EURO"
        draft.sharesOutstanding = 0
        draft.marketPrice = -1
        let errors = CompanyValidator.validate(draft).errors
        #expect(errors.contains { $0.kind == .invalidValue && $0.field == .currency })
        #expect(errors.contains { $0.kind == .outOfRange && $0.field == .sharesOutstanding })
        #expect(errors.contains { $0.kind == .outOfRange && $0.field == .marketPrice })
    }

    @Test func partialCapmIsKeptAndRangesAreChecked() throws {
        var draft = Self.validDraft()
        draft.beta = d("1.1")
        let company = try #require(CompanyValidator.validate(draft).company)
        #expect(company.capm == CAPMPreset(beta: d("1.1")))

        draft.riskFreeRate = d("0.25")
        draft.beta = 6
        draft.marketRiskPremium = d("-0.01")
        let fields = CompanyValidator.validate(draft).errors.filter { $0.kind == .outOfRange }.compactMap(\.field)
        #expect(Set(fields) == [.riskFreeRate, .beta, .marketRiskPremium])
    }

    @Test func notEnoughYears() {
        var draft = Self.validDraft()
        draft.fiscalYears.removeFirst()
        #expect(kinds(draft) == [.notEnoughYears(found: 4)])
    }

    @Test func duplicateYear() {
        var draft = Self.validDraft()
        draft.fiscalYears.append(FiscalYearDraft(year: 2025, operatingCashFlow: 1, capitalExpenditure: 1, inflation: 0, row: 20))
        let issue = CompanyValidator.validate(draft).errors.first
        #expect(issue?.kind == .duplicateYear)
        #expect(issue?.year == 2025)
        #expect(issue?.row == 20)
    }

    @Test func gapInRecentYearsIsAnError() {
        var draft = Self.validDraft()
        draft.fiscalYears.removeAll { $0.year == 2023 }
        draft.fiscalYears.append(FiscalYearDraft(year: 2019, operatingCashFlow: 1, capitalExpenditure: 1, inflation: 0))
        #expect(kinds(draft) == [.recentYearsNotConsecutive(missingYear: 2023)])
    }

    @Test func gapInEarlierYearsIsAWarning() throws {
        var draft = Self.validDraft()
        draft.fiscalYears.append(FiscalYearDraft(year: 2018, operatingCashFlow: 1, capitalExpenditure: 1, inflation: 0))
        let validation = CompanyValidator.validate(draft)
        #expect(validation.issues.map(\.kind) == [.earlierYearsGap(missingYear: 2020)])
        #expect(validation.issues.first?.severity == .warning)
        #expect(validation.company != nil)
    }

    @Test func missingYearValues() {
        var draft = Self.validDraft()
        draft.fiscalYears[0] = FiscalYearDraft(year: 2025, row: 7)
        draft.fiscalYears.append(FiscalYearDraft(row: 9))
        let errors = CompanyValidator.validate(draft).errors
        let missing = errors.filter { $0.kind == .missingField }
        #expect(Set(missing.compactMap(\.field)) == [.operatingCashFlow, .capitalExpenditure, .inflation, .year])
        #expect(missing.filter { $0.field == .inflation }.allSatisfy { $0.year == 2025 && $0.row == 7 })
        #expect(missing.contains { $0.field == .year && $0.row == 9 })
    }

    @Test(arguments: [("-0.01", true), ("0.10", true), ("0", true), ("-0.0101", false), ("0.1001", false)])
    func inflationBounds(inflation: String, isValid: Bool) {
        var draft = Self.validDraft()
        draft.fiscalYears[0].inflation = d(inflation)
        #expect((CompanyValidator.validate(draft).company != nil) == isValid)
    }

    @Test func yearOutOfRange() {
        var draft = Self.validDraft()
        draft.fiscalYears.append(FiscalYearDraft(year: 99, operatingCashFlow: 1, capitalExpenditure: 1, inflation: 0))
        #expect(CompanyValidator.validate(draft).errors.contains { $0.kind == .outOfRange && $0.field == .year })
    }

    @Test func negativeCapexIsCorrectedWithAWarning() throws {
        var draft = Self.validDraft()
        draft.fiscalYears[0].capitalExpenditure = -1500
        let validation = CompanyValidator.validate(draft)
        #expect(validation.warnings.map(\.kind) == [.negativeCapitalExpenditureCorrected])
        let company = try #require(validation.company)
        #expect(company.fiscalYears.allSatisfy { $0.capitalExpenditure == 1500 })
    }
}
