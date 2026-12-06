import Foundation
import SwiftUI
import ValuationKit

/// Formatos de presentación (§5.9): 2 decimales en importes y 1 en porcentajes, según el locale.
nonisolated extension Decimal {
    /// Importe en la escala de la empresa (sin símbolo de moneda).
    var amountText: String {
        formatted(.number.precision(.fractionLength(2)))
    }

    var percentText: String {
        formatted(.percent.precision(.fractionLength(1)))
    }

    /// Valor por acción o precio, en unidades monetarias.
    func currencyText(_ code: String) -> String {
        formatted(.currency(code: code).precision(.fractionLength(2)))
    }

    var betaText: String {
        formatted(.number.precision(.fractionLength(0...2)))
    }
}

extension CurrencyScale {
    var label: LocalizedStringResource {
        switch self {
        case .units: "Unidades"
        case .thousands: "Miles"
        case .millions: "Millones"
        }
    }

    /// "Importes en millones de EUR".
    func amountsCaption(currency: String) -> String {
        switch self {
        case .units: String(localized: "Importes en \(currency)")
        case .thousands: String(localized: "Importes en miles de \(currency)")
        case .millions: String(localized: "Importes en millones de \(currency)")
        }
    }
}

extension FCFBase {
    var label: LocalizedStringResource {
        switch self {
        case .lastYear: "Último año"
        case .averageOfLastThreeYears: "Media de los 3 últimos años"
        }
    }
}

extension HistoryHorizon {
    var label: LocalizedStringResource {
        switch self {
        case .fiveYears: "5 años"
        case .tenYears: "10 años"
        }
    }
}

extension ValuationLabel {
    var title: LocalizedStringResource {
        switch self {
        case .undervalued: "Infravalorada"
        case .fairValue: "Valor razonable"
        case .overvalued: "Sobrevalorada"
        }
    }

    /// Símbolo para no depender solo del color (RNF-03).
    var symbol: String {
        switch self {
        case .undervalued: "arrow.down.circle.fill"
        case .fairValue: "equal.circle.fill"
        case .overvalued: "arrow.up.circle.fill"
        }
    }

    var color: Color {
        switch self {
        case .undervalued: .green
        case .fairValue: .orange
        case .overvalued: .red
        }
    }
}
