import Foundation

/// Parámetros de valoración con rango válido (RF-03).
public enum ValuationParameter: String, Codable, CaseIterable, Sendable {
    case riskFreeRate
    case beta
    case marketRiskPremium
    case projectionYears
    case expectedInflation
    case growth
    case growthCap
    case terminalGrowth
    case marketPrice
    case targetMarginOfSafety
}

/// Situaciones que bloquean el cálculo (§10).
public enum ValuationError: Error, Hashable, Sendable {
    /// El horizonte elegido no tiene sus N años más recientes consecutivos (RF-02.2).
    case horizonUnavailable(HorizonAvailability)
    case nonPositiveSharesOutstanding
    /// Falta alguno de R_f, β o PRM.
    case missingDiscountRateInputs
    case parameterOutOfRange(ValuationParameter)
    /// r ≤ 0.
    case nonPositiveDiscountRate
    /// g_∞ > r − 0,5 %.
    case terminalGrowthTooHigh(maximum: Decimal)
    /// CAGR no definido y menos de 2 tasas interanuales válidas (§5.3).
    case manualGrowthRequired
    /// FCF base ≤ 0. `alternativeBase` indica la otra base si con ella el FCF es positivo.
    case nonPositiveBaseFreeCashFlow(alternativeBase: FCFBase?)
}

/// Avisos que no bloquean el cálculo.
public enum ValuationWarning: Codable, Hashable, Sendable {
    case negativeBeta
    /// FCF real inicial o final ≤ 0: se aplica la regla alternativa indicada.
    case compoundGrowthUndefined(fallback: GrowthEstimate.Method)
    /// El g automático se ha recortado al tope.
    case growthCapped(original: Decimal, cap: Decimal)
    /// El g manual supera el tope (no se recorta).
    case manualGrowthExceedsCap(cap: Decimal)
    /// π_e > r − 0,5 %: el g_∞ por defecto se recorta.
    case terminalGrowthClipped(maximum: Decimal)
    /// El valor terminal supera el 75 % del EV.
    case terminalValueDominates(weight: Decimal)
    /// Equity ≤ 0: "Valor intrínseco negativo o nulo".
    case nonPositiveEquity
}
