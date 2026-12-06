import Foundation

/// Tasa de descuento mediante CAPM (§5.4).
public enum DiscountRateCalculator {
    /// r = R_f + β × PRM (tasa nominal).
    public static func discountRate(riskFreeRate: Decimal, beta: Decimal, marketRiskPremium: Decimal) -> Decimal {
        riskFreeRate + beta * marketRiskPremium
    }

    /// Tasa real informativa: (1 + r) / (1 + π_e) − 1. `nil` si π_e = −100 %.
    public static func realDiscountRate(nominal: Decimal, expectedInflation: Decimal) -> Decimal? {
        let divisor = 1 + expectedInflation
        guard divisor != 0 else { return nil }
        return (1 + nominal) / divisor - 1
    }
}
