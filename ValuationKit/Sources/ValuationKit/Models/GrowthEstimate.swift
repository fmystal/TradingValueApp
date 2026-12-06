import Foundation

/// Crecimiento calculado automáticamente a partir del histórico (§5.3).
public struct GrowthEstimate: Codable, Hashable, Sendable {
    public enum Method: String, Codable, Sendable {
        /// CAGR real entre el primer y el último año.
        case compoundAnnualGrowth
        /// CAGR no definido: media de las tasas interanuales válidas.
        case averageOfAnnualRates
        /// Menos de 2 tasas válidas: hace falta un g manual.
        case unavailable
    }

    public var method: Method
    public var realGrowth: Decimal?
    /// g nominal (Fisher) antes de aplicar el tope.
    public var uncappedGrowth: Decimal?
    /// g nominal ya limitado a [−tope, +tope].
    public var growth: Decimal?
    public var wasCapped: Bool

    public static let unavailable = GrowthEstimate(
        method: .unavailable,
        realGrowth: nil,
        uncappedGrowth: nil,
        growth: nil,
        wasCapped: false
    )
}
