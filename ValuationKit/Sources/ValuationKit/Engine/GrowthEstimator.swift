import Foundation

/// Crecimiento histórico real y crecimiento nominal proyectado (§5.3).
public enum GrowthEstimator {
    /// Calcula el g automático aplicando, en este orden, la regla alternativa
    /// si el CAGR no está definido y el tope simétrico.
    public static func estimate(
        realFreeCashFlows flows: [Decimal],
        expectedInflation: Decimal,
        cap: Decimal
    ) -> GrowthEstimate {
        let method: GrowthEstimate.Method
        let realGrowth: Decimal
        if let cagr = compoundAnnualGrowth(flows) {
            method = .compoundAnnualGrowth
            realGrowth = cagr
        } else if let average = averageOfAnnualRates(flows) {
            method = .averageOfAnnualRates
            realGrowth = average
        } else {
            return .unavailable
        }

        let nominal = nominalGrowth(realGrowth: realGrowth, expectedInflation: expectedInflation)
        let limit = abs(cap)
        let capped = min(max(nominal, -limit), limit)
        return GrowthEstimate(
            method: method,
            realGrowth: realGrowth,
            uncappedGrowth: nominal,
            growth: capped,
            wasCapped: capped != nominal
        )
    }

    /// `(FCF_real_B / FCF_real_inicial)^(1/(N−1)) − 1`, o `nil` si alguno de los extremos es ≤ 0.
    /// La potencia fraccionaria se calcula con `Double` (§5.9).
    public static func compoundAnnualGrowth(_ flows: [Decimal]) -> Decimal? {
        guard flows.count >= 2, let first = flows.first, let last = flows.last, first > 0, last > 0 else {
            return nil
        }
        let ratio = (last / first).doubleValue
        let rate = Foundation.pow(ratio, 1 / Double(flows.count - 1)) - 1
        return Decimal.fromDouble(rate)
    }

    /// Tasas interanuales `(FCF_t / FCF_{t−1}) − 1` con ambos años > 0.
    public static func validAnnualRates(_ flows: [Decimal]) -> [Decimal] {
        zip(flows, flows.dropFirst()).compactMap { previous, current in
            previous > 0 && current > 0 ? current / previous - 1 : nil
        }
    }

    /// Media de las tasas interanuales válidas, o `nil` si hay menos de 2.
    public static func averageOfAnnualRates(_ flows: [Decimal]) -> Decimal? {
        let rates = validAnnualRates(flows)
        return rates.count >= 2 ? rates.average : nil
    }

    /// Fisher: `g = (1 + g_real) × (1 + π_e) − 1`.
    public static func nominalGrowth(realGrowth: Decimal, expectedInflation: Decimal) -> Decimal {
        (1 + realGrowth) * (1 + expectedInflation) - 1
    }
}
