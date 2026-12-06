import Foundation

/// Parámetros resueltos y validados, listos para calcular.
public struct ResolvedParameters: Hashable, Sendable {
    public var capm: CAPMInput
    public var discountRate: Decimal
    public var expectedInflation: Decimal
    public var growth: Decimal
    public var terminalGrowth: Decimal
    public var baseFreeCashFlow: Decimal
    public var baseYear: Int
}

/// Estado del formulario de parámetros: valores calculados en vivo, errores y avisos.
///
/// Se calcula aunque falten datos, para que la UI muestre r, π_e, g y g_∞ en tiempo real.
public struct ValuationPreparation: Hashable, Sendable {
    public var history: [HistoricalYear] = []
    /// r, si están los tres datos CAPM.
    public var discountRate: Decimal?
    public var realDiscountRate: Decimal?
    /// π_e calculada (media del histórico), para el botón "Restablecer".
    public var calculatedExpectedInflation: Decimal?
    /// π_e en uso: la sobrescrita o la calculada.
    public var expectedInflation: Decimal?
    public var growthEstimate: GrowthEstimate?
    /// g en uso: el manual o el automático.
    public var growth: Decimal?
    /// min(π_e, r − 0,5 %).
    public var defaultTerminalGrowth: Decimal?
    /// r − 0,5 %.
    public var maximumTerminalGrowth: Decimal?
    /// g_∞ en uso: el introducido o el por defecto.
    public var terminalGrowth: Decimal?
    public var baseFreeCashFlow: Decimal?
    public var errors: [ValuationError] = []
    public var warnings: [ValuationWarning] = []
    /// Solo si no hay errores.
    public var resolved: ResolvedParameters?

    public var canCalculate: Bool { resolved != nil }
}

/// Punto de entrada del motor de cálculo (RF-04). Determinista y sin dependencias de UI.
public enum ValuationEngine {
    /// Tabla del histórico del horizonte (RF-02.4), o `nil` si no está disponible.
    public static func history(for company: Company, horizon: HistoryHorizon) -> [HistoricalYear]? {
        guard let years = HistorySelector.years(for: horizon, in: company.fiscalYears) else { return nil }
        let realFlows = InflationAdjuster.realFreeCashFlows(years)
        return zip(years, realFlows).map { year, real in
            HistoricalYear(
                year: year.year,
                operatingCashFlow: year.operatingCashFlow,
                capitalExpenditure: abs(year.capitalExpenditure),
                freeCashFlow: year.freeCashFlow,
                inflation: year.inflation,
                realFreeCashFlow: real
            )
        }
    }

    /// Resuelve los valores por defecto y valida todos los parámetros.
    public static func prepare(_ input: ValuationInput) -> ValuationPreparation {
        var preparation = ValuationPreparation()
        var errors: [ValuationError] = []
        var warnings: [ValuationWarning] = []
        resolve(input, into: &preparation, errors: &errors, warnings: &warnings)
        preparation.errors = errors
        preparation.warnings = warnings
        if !errors.isEmpty {
            preparation.resolved = nil
        }
        return preparation
    }

    private static func resolve(
        _ input: ValuationInput,
        into preparation: inout ValuationPreparation,
        errors: inout [ValuationError],
        warnings: inout [ValuationWarning]
    ) {
        // Tasa de descuento (RF-03.1).
        var discountRate: Decimal?
        if let capm = input.capm {
            if !ValuationRules.riskFreeRateRange.contains(capm.riskFreeRate) {
                errors.append(.parameterOutOfRange(.riskFreeRate))
            }
            if !ValuationRules.betaRange.contains(capm.beta) {
                errors.append(.parameterOutOfRange(.beta))
            }
            if !ValuationRules.marketRiskPremiumRange.contains(capm.marketRiskPremium) {
                errors.append(.parameterOutOfRange(.marketRiskPremium))
            }
            if capm.beta < 0 {
                warnings.append(.negativeBeta)
            }
            let rate = capm.discountRate
            if rate <= 0 {
                errors.append(.nonPositiveDiscountRate)
            }
            discountRate = rate
        } else {
            errors.append(.missingDiscountRateInputs)
        }
        preparation.discountRate = discountRate

        // Parámetros independientes del histórico (RF-03.2).
        if !ValuationRules.projectionYearsRange.contains(input.projectionYears) {
            errors.append(.parameterOutOfRange(.projectionYears))
        }
        if !ValuationRules.growthCapRange.contains(input.growthCap) {
            errors.append(.parameterOutOfRange(.growthCap))
        }
        if let price = input.marketPrice, price <= 0 {
            errors.append(.parameterOutOfRange(.marketPrice))
        }
        if !ValuationRules.targetMarginOfSafetyRange.contains(input.targetMarginOfSafety) {
            errors.append(.parameterOutOfRange(.targetMarginOfSafety))
        }
        if input.company.sharesOutstanding <= 0 {
            errors.append(.nonPositiveSharesOutstanding)
        }

        // Histórico (RF-02).
        guard let history = history(for: input.company, horizon: input.horizon) else {
            errors.append(.horizonUnavailable(
                HistorySelector.availability(of: input.horizon, in: input.company.fiscalYears)
            ))
            return
        }
        preparation.history = history
        let realFlows = history.map(\.realFreeCashFlow)

        // Inflación esperada (RF-03.2.1).
        let calculatedInflation = history.map(\.inflation).average ?? 0
        let expectedInflation = input.expectedInflationOverride ?? calculatedInflation
        if input.expectedInflationOverride != nil,
           !ValuationRules.inflationRange.contains(expectedInflation) {
            errors.append(.parameterOutOfRange(.expectedInflation))
        }
        preparation.calculatedExpectedInflation = calculatedInflation
        preparation.expectedInflation = expectedInflation
        if let discountRate {
            preparation.realDiscountRate = DiscountRateCalculator.realDiscountRate(
                nominal: discountRate,
                expectedInflation: expectedInflation
            )
        }

        // Crecimiento (§5.3, RF-03.3).
        let estimate = GrowthEstimator.estimate(
            realFreeCashFlows: realFlows,
            expectedInflation: expectedInflation,
            cap: input.growthCap
        )
        preparation.growthEstimate = estimate
        if estimate.method != .compoundAnnualGrowth {
            warnings.append(.compoundGrowthUndefined(fallback: estimate.method))
        }
        let growth: Decimal?
        if let manual = input.growthOverride {
            if !ValuationRules.growthRange.contains(manual) {
                errors.append(.parameterOutOfRange(.growth))
            }
            if abs(manual) > abs(input.growthCap) {
                warnings.append(.manualGrowthExceedsCap(cap: abs(input.growthCap)))
            }
            growth = manual
        } else if let automatic = estimate.growth {
            if estimate.wasCapped, let original = estimate.uncappedGrowth {
                warnings.append(.growthCapped(original: original, cap: abs(input.growthCap)))
            }
            growth = automatic
        } else {
            errors.append(.manualGrowthRequired)
            growth = nil
        }
        preparation.growth = growth

        // Crecimiento terminal (RF-03.2.3, RF-03.4). Solo tiene sentido con r > 0.
        var terminalGrowth: Decimal?
        if let discountRate, discountRate > 0 {
            let maximum = discountRate - ValuationRules.terminalGrowthSpread
            let defaultTerminal = min(expectedInflation, maximum)
            if input.terminalGrowthOverride == nil, expectedInflation > maximum {
                warnings.append(.terminalGrowthClipped(maximum: maximum))
            }
            let terminal = input.terminalGrowthOverride ?? defaultTerminal
            if terminal < ValuationRules.minimumTerminalGrowth {
                errors.append(.parameterOutOfRange(.terminalGrowth))
            } else if terminal > maximum {
                errors.append(.terminalGrowthTooHigh(maximum: maximum))
            }
            preparation.maximumTerminalGrowth = maximum
            preparation.defaultTerminalGrowth = defaultTerminal
            terminalGrowth = terminal
        }
        preparation.terminalGrowth = terminalGrowth

        // FCF base (§5.5).
        let base = baseFreeCashFlow(realFlows, input.fcfBase)
        preparation.baseFreeCashFlow = base
        if base <= 0 {
            let alternative = input.fcfBase.alternative
            let alternativeIsPositive = baseFreeCashFlow(realFlows, alternative) > 0
            errors.append(.nonPositiveBaseFreeCashFlow(alternativeBase: alternativeIsPositive ? alternative : nil))
        }

        if let capm = input.capm, let discountRate, let growth, let terminalGrowth, let baseYear = history.last?.year {
            preparation.resolved = ResolvedParameters(
                capm: capm,
                discountRate: discountRate,
                expectedInflation: expectedInflation,
                growth: growth,
                terminalGrowth: terminalGrowth,
                baseFreeCashFlow: base,
                baseYear: baseYear
            )
        }
    }

    /// Calcula la valoración completa, incluida la matriz de sensibilidad.
    ///
    /// - Throws: el primer error que bloquea el cálculo. Usa ``prepare(_:)`` para obtenerlos todos.
    public static func calculate(_ input: ValuationInput) throws(ValuationError) -> ValuationResult {
        let preparation = prepare(input)
        guard let parameters = preparation.resolved,
              let estimate = preparation.growthEstimate,
              let calculatedInflation = preparation.calculatedExpectedInflation
        else {
            throw preparation.errors.first ?? .missingDiscountRateInputs
        }

        var warnings = preparation.warnings
        let company = input.company
        let dcf = DCFCalculator.discount(
            baseFreeCashFlow: parameters.baseFreeCashFlow,
            growth: parameters.growth,
            discountRate: parameters.discountRate,
            terminalGrowth: parameters.terminalGrowth,
            projectionYears: input.projectionYears,
            baseYear: parameters.baseYear
        )
        let enterpriseValue = dcf.enterpriseValue
        let equityValue = enterpriseValue - company.netDebt
        let valuePerShare = equityValue / company.sharesOutstanding

        let terminalWeight = enterpriseValue > 0 ? dcf.presentValueOfTerminalValue / enterpriseValue : nil
        if let terminalWeight, terminalWeight > ValuationRules.terminalValueWarningThreshold {
            warnings.append(.terminalValueDominates(weight: terminalWeight))
        }
        if equityValue <= 0 {
            warnings.append(.nonPositiveEquity)
        }

        let sensitivity = SensitivityAnalyzer.analyze(
            baseFreeCashFlow: parameters.baseFreeCashFlow,
            growth: parameters.growth,
            projectionYears: input.projectionYears,
            baseYear: parameters.baseYear,
            discountRate: parameters.discountRate,
            terminalGrowth: parameters.terminalGrowth,
            netDebt: company.netDebt,
            sharesOutstanding: company.sharesOutstanding,
            marketPrice: input.marketPrice,
            targetMarginOfSafety: input.targetMarginOfSafety
        )

        return ValuationResult(
            engineVersion: ValuationKit.engineVersion,
            baseYear: parameters.baseYear,
            history: preparation.history,
            capm: parameters.capm,
            discountRate: parameters.discountRate,
            realDiscountRate: preparation.realDiscountRate ?? 0,
            expectedInflation: parameters.expectedInflation,
            expectedInflationIsCalculated: parameters.expectedInflation == calculatedInflation,
            growthEstimate: estimate,
            growth: parameters.growth,
            growthIsManual: input.growthOverride != nil,
            terminalGrowth: parameters.terminalGrowth,
            fcfBase: input.fcfBase,
            baseFreeCashFlow: parameters.baseFreeCashFlow,
            projectionYears: input.projectionYears,
            projections: dcf.projections,
            presentValueOfCashFlows: dcf.presentValueOfCashFlows,
            terminalValue: dcf.terminalValue,
            presentValueOfTerminalValue: dcf.presentValueOfTerminalValue,
            enterpriseValue: enterpriseValue,
            netDebt: company.netDebt,
            equityValue: equityValue,
            valuePerShare: valuePerShare,
            terminalValueWeight: terminalWeight,
            targetMarginOfSafety: input.targetMarginOfSafety,
            marketComparison: MarketComparison.evaluate(
                valuePerShare: valuePerShare,
                marketPrice: input.marketPrice,
                targetMarginOfSafety: input.targetMarginOfSafety
            ),
            sensitivity: sensitivity,
            warnings: warnings
        )
    }

    /// FCF base en moneda del año base: el último o la media de los 3 últimos (§5.5).
    static func baseFreeCashFlow(_ realFlows: [Decimal], _ base: FCFBase) -> Decimal {
        switch base {
        case .lastYear:
            realFlows.last ?? 0
        case .averageOfLastThreeYears:
            realFlows.suffix(3).average ?? 0
        }
    }
}
