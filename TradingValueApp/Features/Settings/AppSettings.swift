import Foundation
import ValuationKit

/// Valores por defecto configurables en Ajustes (RF-03.2.2), guardados en `UserDefaults`.
///
/// Los porcentajes se guardan como enteros en % para que los controles sean exactos.
enum AppSettings {
    enum Key {
        static let projectionYears = "defaultProjectionYears"
        static let targetMarginPercent = "defaultTargetMarginPercent"
        static let growthCapPercent = "defaultGrowthCapPercent"
        static let fcfBase = "defaultFCFBase"
        static let hasAcceptedLegalNotice = "hasAcceptedLegalNotice"
    }

    static let defaultProjectionYears = ValuationRules.defaultProjectionYears
    static let defaultTargetMarginPercent = 25
    static let defaultGrowthCapPercent = 15
    static let defaultFCFBase = ValuationRules.defaultFCFBase.rawValue

    private static var defaults: UserDefaults { .standard }

    static var projectionYears: Int {
        let value = defaults.object(forKey: Key.projectionYears) as? Int ?? defaultProjectionYears
        return min(max(value, ValuationRules.projectionYearsRange.lowerBound), ValuationRules.projectionYearsRange.upperBound)
    }

    static var targetMarginOfSafety: Decimal {
        let percent = defaults.object(forKey: Key.targetMarginPercent) as? Int ?? defaultTargetMarginPercent
        return Decimal(min(max(percent, 0), 90)) / 100
    }

    static var growthCap: Decimal {
        let percent = defaults.object(forKey: Key.growthCapPercent) as? Int ?? defaultGrowthCapPercent
        return Decimal(min(max(percent, 0), 50)) / 100
    }

    static var fcfBase: FCFBase {
        defaults.string(forKey: Key.fcfBase).flatMap(FCFBase.init(rawValue:)) ?? ValuationRules.defaultFCFBase
    }

    static func resetValuationDefaults() {
        for key in [Key.projectionYears, Key.targetMarginPercent, Key.growthCapPercent, Key.fcfBase] {
            defaults.removeObject(forKey: key)
        }
    }
}
