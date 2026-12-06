import Foundation

/// Fila de la tabla del histórico (RF-02.4).
public struct HistoricalYear: Codable, Hashable, Sendable {
    public var year: Int
    public var operatingCashFlow: Decimal
    public var capitalExpenditure: Decimal
    public var freeCashFlow: Decimal
    public var inflation: Decimal
    /// FCF en moneda constante del año base (§5.2).
    public var realFreeCashFlow: Decimal
}

/// Año proyectado del desglose (RF-05.3).
public struct ProjectedYear: Codable, Hashable, Sendable {
    /// t = 1…H.
    public var index: Int
    /// B + t.
    public var fiscalYear: Int
    public var freeCashFlow: Decimal
    /// 1 / (1 + r)^t.
    public var discountFactor: Decimal
    public var presentValue: Decimal
}

/// Etiqueta de valoración (§5.8.1).
public enum ValuationLabel: String, Codable, CaseIterable, Sendable {
    case undervalued
    case fairValue
    case overvalued

    public init(marginOfSafety: Decimal, targetMarginOfSafety: Decimal) {
        if marginOfSafety >= targetMarginOfSafety {
            self = .undervalued
        } else if marginOfSafety >= 0 {
            self = .fairValue
        } else {
            self = .overvalued
        }
    }
}

/// Comparación con el precio de mercado (RF-05.2).
public struct MarketComparison: Codable, Hashable, Sendable {
    public var marketPrice: Decimal
    public var marginOfSafety: Decimal
    public var targetBuyPrice: Decimal
    public var label: ValuationLabel

    /// Devuelve `nil` si no hay precio o si el valor por acción es ≤ 0.
    public static func evaluate(
        valuePerShare: Decimal,
        marketPrice: Decimal?,
        targetMarginOfSafety: Decimal
    ) -> MarketComparison? {
        guard let marketPrice, valuePerShare > 0 else { return nil }
        let margin = (valuePerShare - marketPrice) / valuePerShare
        return MarketComparison(
            marketPrice: marketPrice,
            marginOfSafety: margin,
            targetBuyPrice: valuePerShare * (1 - targetMarginOfSafety),
            label: ValuationLabel(marginOfSafety: margin, targetMarginOfSafety: targetMarginOfSafety)
        )
    }
}

/// Resultado completo de una valoración. Se guarda tal cual en los análisis (RF-08).
public struct ValuationResult: Codable, Hashable, Sendable {
    public var engineVersion: Int
    public var baseYear: Int
    public var history: [HistoricalYear]

    public var capm: CAPMInput
    public var discountRate: Decimal
    /// Solo informativa: (1 + r) / (1 + π_e) − 1.
    public var realDiscountRate: Decimal

    public var expectedInflation: Decimal
    public var expectedInflationIsCalculated: Bool
    public var growthEstimate: GrowthEstimate
    public var growth: Decimal
    public var growthIsManual: Bool
    public var terminalGrowth: Decimal
    public var fcfBase: FCFBase
    public var baseFreeCashFlow: Decimal
    public var projectionYears: Int

    public var projections: [ProjectedYear]
    public var presentValueOfCashFlows: Decimal
    public var terminalValue: Decimal
    public var presentValueOfTerminalValue: Decimal
    public var enterpriseValue: Decimal
    public var netDebt: Decimal
    public var equityValue: Decimal
    public var valuePerShare: Decimal
    /// VP_TV / EV; `nil` si el EV es ≤ 0.
    public var terminalValueWeight: Decimal?

    public var targetMarginOfSafety: Decimal
    public var marketComparison: MarketComparison?
    public var sensitivity: SensitivityMatrix
    public var warnings: [ValuationWarning]
}
