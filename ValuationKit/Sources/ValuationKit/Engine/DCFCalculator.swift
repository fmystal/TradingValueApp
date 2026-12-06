import Foundation

/// Salida del descuento de flujos.
public struct DCFOutput: Hashable, Sendable {
    public var projections: [ProjectedYear]
    public var presentValueOfCashFlows: Decimal
    public var terminalValue: Decimal
    public var presentValueOfTerminalValue: Decimal

    /// EV = VP_FCF + VP_TV.
    public var enterpriseValue: Decimal {
        presentValueOfCashFlows + presentValueOfTerminalValue
    }
}

/// DCF de una etapa con valor terminal de Gordon (§5.5–§5.8).
///
/// No valida los parámetros: quien lo llama garantiza r > 0 y g_∞ ≤ r − 0,5 %.
public enum DCFCalculator {
    /// Proyecta `FCF_t = FCF_base × (1 + g)^t` y descuenta al final de cada año (§5.0).
    public static func discount(
        baseFreeCashFlow: Decimal,
        growth: Decimal,
        discountRate: Decimal,
        terminalGrowth: Decimal,
        projectionYears: Int,
        baseYear: Int
    ) -> DCFOutput {
        var projections: [ProjectedYear] = []
        var cashFlow = baseFreeCashFlow
        var compoundRate: Decimal = 1
        var presentValueSum: Decimal = 0

        for t in stride(from: 1, through: projectionYears, by: 1) {
            cashFlow *= 1 + growth
            compoundRate *= 1 + discountRate
            let presentValue = cashFlow / compoundRate
            presentValueSum += presentValue
            projections.append(ProjectedYear(
                index: t,
                fiscalYear: baseYear + t,
                freeCashFlow: cashFlow,
                discountFactor: 1 / compoundRate,
                presentValue: presentValue
            ))
        }

        let terminalValue = cashFlow * (1 + terminalGrowth) / (discountRate - terminalGrowth)
        return DCFOutput(
            projections: projections,
            presentValueOfCashFlows: presentValueSum,
            terminalValue: terminalValue,
            presentValueOfTerminalValue: terminalValue / compoundRate
        )
    }

    /// Valor por acción = (EV − Deuda neta) / Acciones.
    public static func valuePerShare(enterpriseValue: Decimal, netDebt: Decimal, sharesOutstanding: Decimal) -> Decimal {
        (enterpriseValue - netDebt) / sharesOutstanding
    }
}
