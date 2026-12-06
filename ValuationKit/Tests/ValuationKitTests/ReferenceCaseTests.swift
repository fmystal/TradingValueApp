import Foundation
import Testing
@testable import ValuationKit

/// Caso de referencia (§5.10). Los valores esperados se han calculado de forma
/// independiente (Python, aritmética decimal de 50 dígitos) con las convenciones de §5.0.
@Suite("Caso de referencia")
struct ReferenceCaseTests {
    let result: ValuationResult

    init() throws {
        result = try ValuationEngine.calculate(Fixtures.referenceInput())
    }

    @Test func valuePerShareMatchesWithinOneCent() {
        #expect(isApproximately(result.valuePerShare, "227.77775905293464", tolerance: "0.01"))
    }

    @Test func intermediateValues() {
        #expect(result.baseYear == 2025)
        #expect(result.discountRate == d("0.09"))
        #expect(result.expectedInflation == d("0.023"))
        #expect(result.expectedInflationIsCalculated)
        #expect(result.terminalGrowth == d("0.023"))
        #expect(isApproximately(result.growthEstimate.realGrowth, "0.06724310496629382", tolerance: "0.000000001"))
        #expect(isApproximately(result.growth, "0.09178969638051858", tolerance: "0.000000001"))
        #expect(isApproximately(result.presentValueOfCashFlows, "5728.13843070926", tolerance: "0.0001"))
        #expect(isApproximately(result.terminalValue, "27002.292618206", tolerance: "0.0001"))
        #expect(isApproximately(result.presentValueOfTerminalValue, "17549.6374745842", tolerance: "0.0001"))
        #expect(isApproximately(result.enterpriseValue, "23277.7759052935", tolerance: "0.0001"))
        #expect(isApproximately(result.equityValue, "22777.7759052935", tolerance: "0.0001"))
    }

    @Test func historyTable() {
        let real = result.history.map(\.realFreeCashFlow)
        #expect(real == [d("878.72184"), d("938.4408"), d("988.38"), d("1071"), d("1140")])
        #expect(result.history.map(\.freeCashFlow) == [800, 880, 950, 1050, 1140].map { Decimal($0) })
    }

    @Test func projectionBreakdown() throws {
        #expect(result.projections.map(\.fiscalYear) == [2026, 2027, 2028, 2029, 2030])
        let first = try #require(result.projections.first)
        #expect(isApproximately(first.freeCashFlow, "1244.640253873", tolerance: "0.000001"))
        #expect(isApproximately(first.discountFactor, "0.917431192660550"))
        #expect(first.presentValue == first.freeCashFlow / d("1.09"))
    }

    @Test func marketComparisonAndWarnings() throws {
        let comparison = try #require(result.marketComparison)
        #expect(isApproximately(comparison.marginOfSafety, "0.648780458932304", tolerance: "0.0000001"))
        #expect(isApproximately(comparison.targetBuyPrice, "170.833319289701", tolerance: "0.01"))
        #expect(comparison.label == .undervalued)
        #expect(isApproximately(result.terminalValueWeight, "0.753922434255987"))
        #expect(result.warnings.contains { if case .terminalValueDominates = $0 { true } else { false } })
        #expect(result.engineVersion == ValuationKit.engineVersion)
    }

    @Test func sensitivityCenterMatchesBaseCase() throws {
        let center = try #require(result.sensitivity.baseCell)
        #expect(center.valuePerShare == result.valuePerShare)
        #expect(center.discountRate == result.discountRate)
        #expect(center.terminalGrowth == result.terminalGrowth)
    }

    @Test func resultSurvivesPersistenceRoundTrip() throws {
        let data = try JSONEncoder().encode(result)
        let decoded = try JSONDecoder().decode(ValuationResult.self, from: data)
        #expect(decoded.valuePerShare.rounded(scale: 10) == result.valuePerShare.rounded(scale: 10))
        #expect(decoded.warnings == result.warnings)
        #expect(decoded.sensitivity.cells.count == 5)
    }
}
