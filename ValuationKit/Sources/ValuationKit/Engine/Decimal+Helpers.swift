import Foundation

extension Decimal {
    /// Redondeo de presentación (§5.9): 2 decimales en importes, 1 en porcentajes.
    public func rounded(scale: Int, mode: NSDecimalNumber.RoundingMode = .plain) -> Decimal {
        var value = self
        var result = Decimal()
        NSDecimalRound(&result, &value, scale, mode)
        return result
    }

    var doubleValue: Double {
        NSDecimalNumber(decimal: self).doubleValue
    }

    /// Conversión desde `Double` usando su representación más corta, para no arrastrar
    /// dígitos binarios espurios (0,1 → 0,1 y no 0,1000000000000000055…).
    static func fromDouble(_ value: Double) -> Decimal? {
        guard value.isFinite else { return nil }
        return Decimal(string: "\(value)", locale: .posix)
    }
}

extension Locale {
    static let posix = Locale(identifier: "en_US_POSIX")
}

extension Collection where Element == Decimal {
    var average: Decimal? {
        isEmpty ? nil : reduce(0, +) / Decimal(count)
    }
}
