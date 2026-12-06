import Foundation
import Observation
import ValuationKit

/// Estado del formulario de parámetros (RF-03). Los porcentajes se escriben en %.
@Observable
final class ValuationParametersModel {
    enum GrowthMode: Hashable {
        case automatic
        case manual
    }

    /// Sección del formulario en la que se muestra cada error.
    enum Section {
        case discountRate
        case growth
        case projection
        case market
        case general
    }

    let company: Company
    let horizon: HistoryHorizon

    var riskFreeRate: String
    var beta: String
    var marketRiskPremium: String
    var projectionYears = ValuationRules.defaultProjectionYears
    var fcfBase = ValuationRules.defaultFCFBase
    /// Vacío = inflación calculada (RF-03.2.1).
    var expectedInflation = ""
    var growthMode = GrowthMode.automatic
    var manualGrowth = ""
    /// Vacío = g_∞ por defecto.
    var terminalGrowth = ""
    var marketPrice: String
    var targetMarginOfSafety = DecimalInput.text(ValuationRules.defaultTargetMarginOfSafety, percent: true)

    init(company: Company, horizon: HistoryHorizon) {
        self.company = company
        self.horizon = horizon
        // RF-03.1: se precargan si vienen en los datos; si no, quedan vacíos.
        riskFreeRate = DecimalInput.text(company.capm?.riskFreeRate, percent: true)
        beta = DecimalInput.text(company.capm?.beta)
        marketRiskPremium = DecimalInput.text(company.capm?.marketRiskPremium, percent: true)
        marketPrice = DecimalInput.text(company.marketPrice)
    }

    // MARK: Entrada para el motor

    var capm: CAPMInput? {
        guard let riskFree = DecimalInput.parsePercent(riskFreeRate).value,
              let beta = DecimalInput.parse(beta).value,
              let premium = DecimalInput.parsePercent(marketRiskPremium).value
        else { return nil }
        return CAPMInput(riskFreeRate: riskFree, beta: beta, marketRiskPremium: premium)
    }

    var input: ValuationInput {
        var input = ValuationInput(
            company: company,
            horizon: horizon,
            capm: capm,
            projectionYears: projectionYears,
            fcfBase: fcfBase,
            expectedInflationOverride: DecimalInput.parsePercent(expectedInflation).value,
            growthOverride: growthMode == .manual ? DecimalInput.parsePercent(manualGrowth).value : nil,
            terminalGrowthOverride: DecimalInput.parsePercent(terminalGrowth).value,
            targetMarginOfSafety: DecimalInput.parsePercent(targetMarginOfSafety).value
                ?? ValuationRules.defaultTargetMarginOfSafety
        )
        // Un precio vacío significa "sin precio", no el del fichero.
        input.marketPrice = DecimalInput.parse(marketPrice).value
        return input
    }

    /// Errores propios del formulario: números mal escritos o campos obligatorios vacíos.
    var formErrors: [(Section, String)] {
        var errors: [(Section, String)] = []
        let invalid = String(localized: "no es un número válido")
        let checks: [(String, Section, String)] = [
            (riskFreeRate, .discountRate, String(localized: "Tipo libre de riesgo")),
            (beta, .discountRate, String(localized: "Beta")),
            (marketRiskPremium, .discountRate, String(localized: "Prima de riesgo")),
            (expectedInflation, .growth, String(localized: "Inflación esperada")),
            (manualGrowth, .growth, String(localized: "Crecimiento manual")),
            (terminalGrowth, .growth, String(localized: "Crecimiento terminal")),
            (marketPrice, .market, String(localized: "Precio de mercado")),
            (targetMarginOfSafety, .market, String(localized: "Margen de seguridad objetivo")),
        ]
        for (text, section, name) in checks where DecimalInput.parse(text).isInvalid {
            errors.append((section, "\(name): \(invalid)."))
        }
        if growthMode == .manual, DecimalInput.parse(manualGrowth) == .empty {
            errors.append((.growth, String(localized: "Introduce el crecimiento manual.")))
        }
        if DecimalInput.parse(targetMarginOfSafety) == .empty {
            errors.append((.market, String(localized: "Introduce el margen de seguridad objetivo.")))
        }
        return errors
    }

    // MARK: Validación

    static func section(of error: ValuationError) -> Section {
        switch error {
        case .missingDiscountRateInputs, .nonPositiveDiscountRate:
            .discountRate
        case .terminalGrowthTooHigh, .manualGrowthRequired, .nonPositiveBaseFreeCashFlow:
            .growth
        case .parameterOutOfRange(let parameter):
            switch parameter {
            case .riskFreeRate, .beta, .marketRiskPremium: .discountRate
            case .expectedInflation, .growth, .growthCap, .terminalGrowth: .growth
            case .projectionYears: .projection
            case .marketPrice, .targetMarginOfSafety: .market
            }
        case .horizonUnavailable, .nonPositiveSharesOutstanding:
            .general
        }
    }

    static func section(of warning: ValuationWarning) -> Section {
        switch warning {
        case .negativeBeta: .discountRate
        default: .growth
        }
    }
}
