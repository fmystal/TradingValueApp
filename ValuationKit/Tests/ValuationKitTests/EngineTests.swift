import Foundation
import Testing
@testable import ValuationKit

@Suite("Flujo de caja libre e inflación")
struct CashFlowAndInflationTests {
    @Test func freeCashFlowIsOperatingCashFlowMinusCapex() {
        #expect(FreeCashFlowCalculator.freeCashFlow(operatingCashFlow: 100, capitalExpenditure: 30) == 70)
        #expect(fiscalYear(2025, "100", "30", "0").freeCashFlow == 70)
    }

    @Test func negativeCapexIsTakenAsAbsoluteValue() {
        #expect(FreeCashFlowCalculator.freeCashFlow(operatingCashFlow: 100, capitalExpenditure: -30) == 70)
    }

    @Test func realFreeCashFlowsCompoundLaterInflation() {
        let years = [
            fiscalYear(2023, "100", "0", "0.10"),
            fiscalYear(2024, "100", "0", "0.20"),
            fiscalYear(2025, "100", "0", "0.05"),
        ]
        // 2025 no cambia; 2024 × 1,05; 2023 × 1,20 × 1,05.
        #expect(InflationAdjuster.realFreeCashFlows(years) == [d("126"), d("105"), d("100")])
    }

    @Test func expectedInflationIsTheMeanOfTheSelectedHorizon() {
        let input = { (horizon: HistoryHorizon) in
            ValuationInput(company: Fixtures.tenYearCompany, horizon: horizon, capm: Fixtures.referenceCAPM)
        }
        // Inflaciones 1 %…10 %: media de los 10 años = 5,5 %; de los 5 últimos = 8 %.
        #expect(ValuationEngine.prepare(input(.tenYears)).calculatedExpectedInflation == d("0.055"))
        #expect(ValuationEngine.prepare(input(.fiveYears)).calculatedExpectedInflation == d("0.08"))
        #expect(InflationAdjuster.expectedInflation([]) == 0)
    }

    @Test func expectedInflationOverrideIsUsedAndValidated() {
        var input = Fixtures.referenceInput()
        input.expectedInflationOverride = d("0.03")
        let preparation = ValuationEngine.prepare(input)
        #expect(preparation.expectedInflation == d("0.03"))
        #expect(preparation.calculatedExpectedInflation == d("0.023"))

        input.expectedInflationOverride = d("0.11")
        #expect(ValuationEngine.prepare(input).errors.contains(.parameterOutOfRange(.expectedInflation)))
    }
}

@Suite("Crecimiento")
struct GrowthTests {
    @Test(arguments: [2, 5, 10])
    func compoundAnnualGrowth(yearCount: Int) {
        let flows = (0..<yearCount).map { pow(d("1.1"), $0) * 100 }
        #expect(isApproximately(GrowthEstimator.compoundAnnualGrowth(flows), "0.1", tolerance: "0.000000001"))
    }

    @Test func compoundAnnualGrowthOfDecliningFlows() {
        #expect(isApproximately(GrowthEstimator.compoundAnnualGrowth([d("100"), d("81")]), "-0.19"))
    }

    @Test func compoundAnnualGrowthIsUndefinedWithNonPositiveEnds() {
        #expect(GrowthEstimator.compoundAnnualGrowth([d("-50"), d("100")]) == nil)
        #expect(GrowthEstimator.compoundAnnualGrowth([d("100"), d("0")]) == nil)
        #expect(GrowthEstimator.compoundAnnualGrowth([d("100")]) == nil)
    }

    @Test func fallbackUsesAverageOfValidAnnualRates() {
        let flows = [d("-50"), d("100"), d("110"), d("132")]
        #expect(GrowthEstimator.validAnnualRates(flows) == [d("0.1"), d("0.2")])
        let estimate = GrowthEstimator.estimate(realFreeCashFlows: flows, expectedInflation: 0, cap: d("0.5"))
        #expect(estimate.method == .averageOfAnnualRates)
        #expect(estimate.realGrowth == d("0.15"))
        #expect(estimate.growth == d("0.15"))
    }

    @Test func fallbackNeedsAtLeastTwoValidRates() {
        let flows = [d("-50"), d("100"), d("110"), d("-5")]
        #expect(GrowthEstimator.averageOfAnnualRates(flows) == nil)
        let estimate = GrowthEstimator.estimate(realFreeCashFlows: flows, expectedInflation: 0, cap: d("0.15"))
        #expect(estimate == .unavailable)
    }

    @Test func fisherCombinesRealGrowthAndExpectedInflation() {
        #expect(GrowthEstimator.nominalGrowth(realGrowth: d("0.05"), expectedInflation: d("0.02")) == d("0.071"))
    }

    @Test func capIsSymmetric() {
        let up = GrowthEstimator.estimate(realFreeCashFlows: [d("100"), d("200")], expectedInflation: 0, cap: d("0.15"))
        #expect(up.growth == d("0.15"))
        #expect(up.uncappedGrowth == d("1"))
        #expect(up.wasCapped)

        let down = GrowthEstimator.estimate(realFreeCashFlows: [d("100"), d("10")], expectedInflation: 0, cap: d("0.15"))
        #expect(down.growth == d("-0.15"))
        #expect(down.wasCapped)

        let inside = GrowthEstimator.estimate(realFreeCashFlows: [d("100"), d("110")], expectedInflation: 0, cap: d("0.15"))
        #expect(!inside.wasCapped)
    }

    @Test func cappedAutomaticGrowthIsReported() {
        let company = makeCompany(years(from: 2021, freeCashFlows: ["100", "200", "400", "800", "1600"]))
        let preparation = ValuationEngine.prepare(
            ValuationInput(company: company, horizon: .fiveYears, capm: Fixtures.referenceCAPM)
        )
        #expect(preparation.growth == d("0.15"))
        #expect(preparation.warnings.contains { if case .growthCapped(_, let cap) = $0 { cap == d("0.15") } else { false } })
    }

    @Test func undefinedCagrIsReportedAndUsesFallback() {
        let company = makeCompany(years(from: 2021, freeCashFlows: ["-100", "100", "110", "121", "133.1"], inflation: "0"))
        let preparation = ValuationEngine.prepare(
            ValuationInput(company: company, horizon: .fiveYears, capm: Fixtures.referenceCAPM)
        )
        #expect(preparation.warnings.contains(.compoundGrowthUndefined(fallback: .averageOfAnnualRates)))
        #expect(isApproximately(preparation.growth, "0.1"))
        #expect(preparation.canCalculate)
    }

    @Test func manualGrowthIsRequiredWithoutValidRates() throws {
        let company = makeCompany(years(from: 2021, freeCashFlows: ["-10", "100", "-10", "-10", "100"], inflation: "0"))
        var input = ValuationInput(company: company, horizon: .fiveYears, capm: Fixtures.referenceCAPM)
        #expect(ValuationEngine.prepare(input).errors == [.manualGrowthRequired])
        #expect(throws: ValuationError.manualGrowthRequired) { try ValuationEngine.calculate(input) }

        input.growthOverride = d("0.03")
        let result = try ValuationEngine.calculate(input)
        #expect(result.growth == d("0.03"))
        #expect(result.growthIsManual)
        #expect(result.warnings.contains(.compoundGrowthUndefined(fallback: .unavailable)))
    }

    @Test func manualGrowthIsNotCappedButWarns() {
        var input = Fixtures.referenceInput()
        input.growthOverride = d("0.2")
        let preparation = ValuationEngine.prepare(input)
        #expect(preparation.growth == d("0.2"))
        #expect(preparation.warnings.contains(.manualGrowthExceedsCap(cap: d("0.15"))))
        #expect(preparation.canCalculate)

        input.growthOverride = d("0.51")
        #expect(ValuationEngine.prepare(input).errors.contains(.parameterOutOfRange(.growth)))
    }
}

@Suite("Tasa de descuento y crecimiento terminal")
struct DiscountRateTests {
    @Test func capmDiscountRate() {
        #expect(Fixtures.referenceCAPM.discountRate == d("0.09"))
        #expect(isApproximately(
            DiscountRateCalculator.realDiscountRate(nominal: d("0.09"), expectedInflation: d("0.02")),
            "0.068627450980392"
        ))
        #expect(DiscountRateCalculator.realDiscountRate(nominal: d("0.09"), expectedInflation: -1) == nil)
    }

    @Test func nonPositiveDiscountRateBlocksAndNegativeBetaWarns() {
        var input = Fixtures.referenceInput()
        input.capm = CAPMInput(riskFreeRate: 0, beta: -1, marketRiskPremium: d("0.05"))
        let preparation = ValuationEngine.prepare(input)
        #expect(preparation.discountRate == d("-0.05"))
        #expect(preparation.errors.contains(.nonPositiveDiscountRate))
        #expect(preparation.warnings.contains(.negativeBeta))
        #expect(preparation.terminalGrowth == nil)
        #expect(!preparation.canCalculate)
    }

    @Test func capmComponentsOutOfRange() {
        var input = Fixtures.referenceInput()
        input.capm = CAPMInput(riskFreeRate: d("0.21"), beta: 6, marketRiskPremium: d("0.16"))
        let errors = ValuationEngine.prepare(input).errors
        #expect(errors.contains(.parameterOutOfRange(.riskFreeRate)))
        #expect(errors.contains(.parameterOutOfRange(.beta)))
        #expect(errors.contains(.parameterOutOfRange(.marketRiskPremium)))
    }

    @Test func missingCapmBlocksButKeepsLiveValues() {
        var input = Fixtures.referenceInput()
        input.capm = nil
        let preparation = ValuationEngine.prepare(input)
        #expect(preparation.errors == [.missingDiscountRateInputs])
        #expect(preparation.expectedInflation == d("0.023"))
        #expect(preparation.growth != nil)
        #expect(preparation.discountRate == nil)
        #expect(throws: ValuationError.missingDiscountRateInputs) { try ValuationEngine.calculate(input) }
    }

    @Test func defaultTerminalGrowthIsClippedToDiscountRateMinusSpread() {
        let company = makeCompany(years(from: 2021, freeCashFlows: ["100", "105", "110", "116", "122"], inflation: "0.08"))
        let capm = CAPMInput(riskFreeRate: d("0.03"), beta: d("0.5"), marketRiskPremium: d("0.05"))
        let preparation = ValuationEngine.prepare(ValuationInput(company: company, horizon: .fiveYears, capm: capm))
        #expect(preparation.maximumTerminalGrowth == d("0.05"))
        #expect(preparation.terminalGrowth == d("0.05"))
        #expect(preparation.warnings.contains(.terminalGrowthClipped(maximum: d("0.05"))))
        #expect(preparation.canCalculate)
    }

    @Test func terminalGrowthLimits() {
        var input = Fixtures.referenceInput()
        input.terminalGrowthOverride = d("0.085")
        #expect(ValuationEngine.prepare(input).canCalculate)

        input.terminalGrowthOverride = d("0.0851")
        #expect(ValuationEngine.prepare(input).errors == [.terminalGrowthTooHigh(maximum: d("0.085"))])

        input.terminalGrowthOverride = d("-0.0501")
        #expect(ValuationEngine.prepare(input).errors == [.parameterOutOfRange(.terminalGrowth)])
    }
}

@Suite("Valoración")
struct ValuationTests {
    @Test func nonPositiveBaseSuggestsTheAlternative() {
        let company = makeCompany(years(from: 2021, freeCashFlows: ["1000", "1000", "1000", "1000", "-100"], inflation: "0"))
        var input = ValuationInput(company: company, horizon: .fiveYears, capm: Fixtures.referenceCAPM, growthOverride: d("0.02"))
        #expect(ValuationEngine.prepare(input).errors == [.nonPositiveBaseFreeCashFlow(alternativeBase: .averageOfLastThreeYears)])

        input.fcfBase = .averageOfLastThreeYears
        let preparation = ValuationEngine.prepare(input)
        #expect(isApproximately(preparation.baseFreeCashFlow, "633.333333333333"))
        #expect(preparation.canCalculate)
    }

    @Test func nonPositiveBaseWithoutAlternative() {
        let company = makeCompany(years(from: 2021, freeCashFlows: ["1000", "1000", "-500", "-500", "-100"], inflation: "0"))
        let input = ValuationInput(company: company, horizon: .fiveYears, capm: Fixtures.referenceCAPM, growthOverride: d("0.02"))
        #expect(throws: ValuationError.nonPositiveBaseFreeCashFlow(alternativeBase: nil)) {
            try ValuationEngine.calculate(input)
        }
    }

    @Test func otherParametersOutOfRange() {
        var input = Fixtures.referenceInput(projectionYears: 4)
        input.growthCap = d("0.6")
        input.marketPrice = 0
        input.targetMarginOfSafety = d("0.91")
        input.company.sharesOutstanding = 0
        let errors = ValuationEngine.prepare(input).errors
        #expect(errors.contains(.parameterOutOfRange(.projectionYears)))
        #expect(errors.contains(.parameterOutOfRange(.growthCap)))
        #expect(errors.contains(.parameterOutOfRange(.marketPrice)))
        #expect(errors.contains(.parameterOutOfRange(.targetMarginOfSafety)))
        #expect(errors.contains(.nonPositiveSharesOutstanding))
    }

    @Test func nonPositiveEquityHidesMarketComparison() throws {
        var input = Fixtures.referenceInput()
        input.company.netDebt = 1_000_000
        let result = try ValuationEngine.calculate(input)
        #expect(result.valuePerShare < 0)
        #expect(result.warnings.contains(.nonPositiveEquity))
        #expect(result.marketComparison == nil)
    }

    @Test func noMarketPriceMeansNoComparison() throws {
        var input = Fixtures.referenceInput()
        input.marketPrice = nil
        let result = try ValuationEngine.calculate(input)
        #expect(result.marketComparison == nil)
        #expect(result.sensitivity.cells.joined().allSatisfy { $0.label == nil })
    }

    @Test func valuePerShareDoesNotDependOnScale() throws {
        var input = Fixtures.referenceInput()
        let inUnits = try ValuationEngine.calculate(input).valuePerShare
        input.company.unit = .millions
        #expect(try ValuationEngine.calculate(input).valuePerShare == inUnits)
    }

    @Test func calculationIsDeterministic() throws {
        let input = Fixtures.referenceInput()
        #expect(try ValuationEngine.calculate(input) == ValuationEngine.calculate(input))
    }

    @Test func tenYearHorizonUsesTenYears() throws {
        let result = try ValuationEngine.calculate(
            ValuationInput(company: Fixtures.tenYearCompany, horizon: .tenYears, capm: Fixtures.referenceCAPM)
        )
        #expect(result.history.count == 10)
        #expect(result.projections.count == 10)
    }

    @Test(arguments: [
        ("0.25", ValuationLabel.undervalued),
        ("0.3", .undervalued),
        ("0.2499", .fairValue),
        ("0", .fairValue),
        ("-0.0001", .overvalued),
    ])
    func labelThresholds(margin: String, expected: ValuationLabel) {
        #expect(ValuationLabel(marginOfSafety: d(margin), targetMarginOfSafety: d("0.25")) == expected)
    }

    @Test func marketComparisonRequiresPriceAndPositiveValue() throws {
        #expect(MarketComparison.evaluate(valuePerShare: 0, marketPrice: 10, targetMarginOfSafety: d("0.25")) == nil)
        #expect(MarketComparison.evaluate(valuePerShare: 10, marketPrice: nil, targetMarginOfSafety: d("0.25")) == nil)
        let comparison = try #require(
            MarketComparison.evaluate(valuePerShare: 100, marketPrice: 80, targetMarginOfSafety: d("0.25"))
        )
        #expect(comparison.marginOfSafety == d("0.2"))
        #expect(comparison.targetBuyPrice == 75)
        #expect(comparison.label == .fairValue)
    }

    @Test func presentationRounding() {
        #expect(d("2.345").rounded(scale: 2) == d("2.35"))
        #expect(d("-2.345").rounded(scale: 2) == d("-2.35"))
        #expect(d("2.344").rounded(scale: 2) == d("2.34"))
        // Porcentajes con 1 decimal: 0,0456 → 4,6 %.
        #expect(d("0.0456").rounded(scale: 3) == d("0.046"))
    }

    @Test func projectionWithZeroYearsDoesNotCrash() {
        let output = DCFCalculator.discount(
            baseFreeCashFlow: 100, growth: 0, discountRate: d("0.1"), terminalGrowth: 0, projectionYears: 0, baseYear: 2025
        )
        #expect(output.projections.isEmpty)
        #expect(output.terminalValue == 1000)
    }
}

@Suite("Horizonte histórico")
struct HorizonTests {
    @Test func completeTenYears() {
        let years = Fixtures.tenYearCompany.fiscalYears
        #expect(HistorySelector.availability(of: .tenYears, in: years) == .available)
        #expect(HistorySelector.years(for: .fiveYears, in: years)?.map(\.year) == Array(2021...2025))
    }

    @Test func gapDisablesTenYears() {
        let years = Fixtures.tenYearCompany.fiscalYears.filter { $0.year != 2019 }
        #expect(HistorySelector.availability(of: .tenYears, in: years) == .gap(year: 2019))
        #expect(HistorySelector.availability(of: .fiveYears, in: years) == .available)
        #expect(HistorySelector.years(for: .tenYears, in: years) == nil)
    }

    @Test func missingYearsDisablesTenYears() throws {
        #expect(HistorySelector.availability(of: .tenYears, in: Fixtures.referenceCompany.fiscalYears) == .missingYears)
        #expect(HistorySelector.availability(of: .fiveYears, in: []) == .missingYears)

        let input = ValuationInput(company: Fixtures.referenceCompany, horizon: .tenYears, capm: Fixtures.referenceCAPM)
        #expect(throws: ValuationError.horizonUnavailable(.missingYears)) { try ValuationEngine.calculate(input) }
        #expect(ValuationEngine.history(for: Fixtures.referenceCompany, horizon: .tenYears) == nil)
    }
}

@Suite("Sensibilidad")
struct SensitivityTests {
    @Test func matrixVariesRateAndTerminalGrowth() throws {
        let result = try ValuationEngine.calculate(Fixtures.referenceInput())
        let matrix = result.sensitivity
        #expect(matrix.discountRates == ["0.07", "0.08", "0.09", "0.1", "0.11"].map(d))
        #expect(matrix.terminalGrowthRates == ["0.013", "0.018", "0.023", "0.028", "0.033"].map(d))
        #expect(matrix.cells.count == 5)
        #expect(matrix.cells.allSatisfy { $0.count == 5 })
        #expect(matrix.cells.joined().allSatisfy { $0.isCalculable })
        // A mayor r, menor valor; a mayor g_∞, mayor valor.
        let center = try #require(matrix.baseCell?.valuePerShare)
        #expect(try #require(matrix.cells[0][2].valuePerShare) > center)
        #expect(try #require(matrix.cells[2][4].valuePerShare) > center)
        #expect(matrix.cells[2][2].label == .undervalued)
    }

    @Test func cellsOutsideTheModelAreNotCalculable() {
        let matrix = SensitivityAnalyzer.analyze(
            baseFreeCashFlow: 100,
            growth: d("0.02"),
            projectionYears: 5,
            baseYear: 2025,
            discountRate: d("0.015"),
            terminalGrowth: 0,
            netDebt: 0,
            sharesOutstanding: 10,
            marketPrice: 50,
            targetMarginOfSafety: d("0.25")
        )
        // Fila r = −0,5 %: ninguna calculable.
        #expect(matrix.cells[0].allSatisfy { !$0.isCalculable && $0.label == nil })
        // Fila r = 0,5 %: solo g_∞ ≤ 0.
        #expect(matrix.cells[1].map(\.isCalculable) == [true, true, true, false, false])
        // Fila r = 1,5 %: g_∞ máximo 1 %, todas calculables.
        #expect(matrix.cells[2].allSatisfy { $0.isCalculable })
        #expect(matrix.cells[4].allSatisfy { $0.isCalculable })
        #expect(matrix.cells[4].allSatisfy { $0.label != nil })
    }
}
