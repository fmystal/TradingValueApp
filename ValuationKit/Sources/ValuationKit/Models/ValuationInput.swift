import Foundation

/// Horizonte histórico seleccionable (RF-02.1).
public enum HistoryHorizon: Int, Codable, CaseIterable, Sendable {
    case fiveYears = 5
    case tenYears = 10

    public var yearCount: Int { rawValue }
}

/// Base del FCF para la proyección (§5.5).
public enum FCFBase: String, Codable, CaseIterable, Sendable {
    case lastYear
    /// Normalización: media de los 3 últimos años, en moneda del año base.
    case averageOfLastThreeYears

    public var alternative: FCFBase {
        switch self {
        case .lastYear: .averageOfLastThreeYears
        case .averageOfLastThreeYears: .lastYear
        }
    }
}

/// Componentes de la tasa de descuento (RF-03.1), en decimal salvo la beta.
public struct CAPMInput: Codable, Hashable, Sendable {
    public var riskFreeRate: Decimal
    public var beta: Decimal
    public var marketRiskPremium: Decimal

    public init(riskFreeRate: Decimal, beta: Decimal, marketRiskPremium: Decimal) {
        self.riskFreeRate = riskFreeRate
        self.beta = beta
        self.marketRiskPremium = marketRiskPremium
    }

    /// r = R_f + β × PRM (§5.4).
    public var discountRate: Decimal {
        DiscountRateCalculator.discountRate(
            riskFreeRate: riskFreeRate,
            beta: beta,
            marketRiskPremium: marketRiskPremium
        )
    }
}

/// Todo lo necesario para valorar una empresa.
///
/// Los valores `…Override` son opcionales: si son `nil`, el motor usa el valor
/// calculado automáticamente (π_e, g y g_∞).
public struct ValuationInput: Codable, Hashable, Sendable {
    public var company: Company
    public var horizon: HistoryHorizon
    /// `nil` mientras el usuario no haya completado R_f, β y PRM.
    public var capm: CAPMInput?
    public var projectionYears: Int
    public var fcfBase: FCFBase
    /// Tope simétrico del g automático.
    public var growthCap: Decimal
    public var expectedInflationOverride: Decimal?
    /// g introducido manualmente (RF-03.3).
    public var growthOverride: Decimal?
    public var terminalGrowthOverride: Decimal?
    public var marketPrice: Decimal?
    public var targetMarginOfSafety: Decimal

    public init(
        company: Company,
        horizon: HistoryHorizon,
        capm: CAPMInput?,
        projectionYears: Int = ValuationRules.defaultProjectionYears,
        fcfBase: FCFBase = ValuationRules.defaultFCFBase,
        growthCap: Decimal = ValuationRules.defaultGrowthCap,
        expectedInflationOverride: Decimal? = nil,
        growthOverride: Decimal? = nil,
        terminalGrowthOverride: Decimal? = nil,
        marketPrice: Decimal? = nil,
        targetMarginOfSafety: Decimal = ValuationRules.defaultTargetMarginOfSafety
    ) {
        self.company = company
        self.horizon = horizon
        self.capm = capm
        self.projectionYears = projectionYears
        self.fcfBase = fcfBase
        self.growthCap = growthCap
        self.expectedInflationOverride = expectedInflationOverride
        self.growthOverride = growthOverride
        self.terminalGrowthOverride = terminalGrowthOverride
        self.marketPrice = marketPrice ?? company.marketPrice
        self.targetMarginOfSafety = targetMarginOfSafety
    }
}
