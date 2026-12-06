import Foundation

/// Ajuste del histórico por inflación (§5.2) e inflación esperada (§5.3.1).
public enum InflationAdjuster {
    /// FCF reales en moneda constante del último año (B):
    /// `FCF_real_t = FCF_t × Π_{k=t+1..B} (1 + π_k)`.
    ///
    /// - Parameter fiscalYears: años consecutivos en orden ascendente.
    public static func realFreeCashFlows(_ fiscalYears: [FiscalYear]) -> [Decimal] {
        var result = [Decimal](repeating: 0, count: fiscalYears.count)
        var factor: Decimal = 1
        for index in fiscalYears.indices.reversed() {
            result[index] = fiscalYears[index].freeCashFlow * factor
            factor *= 1 + fiscalYears[index].inflation
        }
        return result
    }

    /// π_e: media aritmética de la inflación de los años seleccionados.
    public static func expectedInflation(_ fiscalYears: [FiscalYear]) -> Decimal {
        fiscalYears.map(\.inflation).average ?? 0
    }
}
