import Foundation

/// Cálculo del flujo de caja libre (§5.1).
public enum FreeCashFlowCalculator {
    /// FCF = OCF − CapEx. Un CapEx negativo (convención contable) se toma en valor absoluto.
    public static func freeCashFlow(operatingCashFlow: Decimal, capitalExpenditure: Decimal) -> Decimal {
        operatingCashFlow - abs(capitalExpenditure)
    }
}
