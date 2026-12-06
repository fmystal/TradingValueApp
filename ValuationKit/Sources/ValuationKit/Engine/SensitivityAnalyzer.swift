import Foundation

/// Análisis de sensibilidad r × g_∞ (RF-06).
public enum SensitivityAnalyzer {
    /// ±2 puntos en pasos de 1.
    public static let discountRateOffsets: [Decimal] = [-2, -1, 0, 1, 2].map { Decimal($0) / 100 }
    /// ±1 punto en pasos de 0,5.
    public static let terminalGrowthOffsets: [Decimal] = [-10, -5, 0, 5, 10].map { Decimal($0) / 1000 }

    /// Calcula la matriz manteniendo fijos el resto de parámetros (incluido g).
    public static func analyze(
        baseFreeCashFlow: Decimal,
        growth: Decimal,
        projectionYears: Int,
        baseYear: Int,
        discountRate: Decimal,
        terminalGrowth: Decimal,
        netDebt: Decimal,
        sharesOutstanding: Decimal,
        marketPrice: Decimal?,
        targetMarginOfSafety: Decimal
    ) -> SensitivityMatrix {
        let rates = discountRateOffsets.map { discountRate + $0 }
        let terminalRates = terminalGrowthOffsets.map { terminalGrowth + $0 }

        let cells = rates.map { rate in
            terminalRates.map { terminal -> SensitivityCell in
                guard rate > 0, terminal <= rate - ValuationRules.terminalGrowthSpread else {
                    return SensitivityCell(discountRate: rate, terminalGrowth: terminal, valuePerShare: nil, label: nil)
                }
                let dcf = DCFCalculator.discount(
                    baseFreeCashFlow: baseFreeCashFlow,
                    growth: growth,
                    discountRate: rate,
                    terminalGrowth: terminal,
                    projectionYears: projectionYears,
                    baseYear: baseYear
                )
                let value = DCFCalculator.valuePerShare(
                    enterpriseValue: dcf.enterpriseValue,
                    netDebt: netDebt,
                    sharesOutstanding: sharesOutstanding
                )
                let label = MarketComparison.evaluate(
                    valuePerShare: value,
                    marketPrice: marketPrice,
                    targetMarginOfSafety: targetMarginOfSafety
                )?.label
                return SensitivityCell(discountRate: rate, terminalGrowth: terminal, valuePerShare: value, label: label)
            }
        }
        return SensitivityMatrix(discountRates: rates, terminalGrowthRates: terminalRates, cells: cells)
    }
}
