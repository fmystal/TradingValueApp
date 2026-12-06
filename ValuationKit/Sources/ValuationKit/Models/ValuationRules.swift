import Foundation

/// Rangos válidos y valores por defecto de los parámetros (RF-03, §6.3).
///
/// Todos los porcentajes se expresan en decimal (0,042 = 4,2 %).
public enum ValuationRules {
    // MARK: CAPM (RF-03.1)

    public static let riskFreeRateRange: ClosedRange<Decimal> = percent(-2)...percent(20)
    public static let betaRange: ClosedRange<Decimal> = -1...5
    public static let marketRiskPremiumRange: ClosedRange<Decimal> = 0...percent(15)

    // MARK: Resto de parámetros (RF-03.2)

    /// Rango de la inflación anual histórica y de la esperada.
    public static let inflationRange: ClosedRange<Decimal> = percent(-1)...percent(10)
    public static let growthRange: ClosedRange<Decimal> = percent(-50)...percent(50)
    public static let growthCapRange: ClosedRange<Decimal> = 0...percent(50)
    public static let minimumTerminalGrowth: Decimal = percent(-5)
    /// Diferencia mínima entre r y g_∞: g_∞ ≤ r − 0,5 %.
    public static let terminalGrowthSpread: Decimal = Decimal(5) / 1000
    public static let projectionYearsRange: ClosedRange<Int> = 5...10
    public static let targetMarginOfSafetyRange: ClosedRange<Decimal> = 0...percent(90)
    /// Peso del valor terminal sobre el EV a partir del cual se avisa (RF-05.4).
    public static let terminalValueWarningThreshold: Decimal = percent(75)

    // MARK: Datos de empresa (§6.3)

    public static let minimumFiscalYears = 5
    public static let fiscalYearRange: ClosedRange<Int> = 1900...2200
    public static let maximumFileSize = 5 * 1024 * 1024

    // MARK: Valores por defecto configurables en Ajustes (RF-03.2.2)

    public static let defaultProjectionYears = 10
    public static let defaultGrowthCap: Decimal = percent(15)
    public static let defaultTargetMarginOfSafety: Decimal = percent(25)
    public static let defaultFCFBase = FCFBase.lastYear

    /// Construye porcentajes exactos; los literales decimales de `Decimal` pasan por `Double`.
    static func percent(_ value: Int) -> Decimal {
        Decimal(value) / 100
    }
}
