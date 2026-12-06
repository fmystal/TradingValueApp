import Foundation
import ValuationKit

nonisolated extension CompanyField {
    var label: String {
        switch self {
        case .formatVersion: String(localized: "Versión del formato")
        case .ticker: String(localized: "Ticker")
        case .name: String(localized: "Nombre")
        case .currency: String(localized: "Moneda")
        case .unit: String(localized: "Escala")
        case .sharesOutstanding: String(localized: "Acciones en circulación")
        case .netDebt: String(localized: "Deuda neta")
        case .marketPrice: String(localized: "Precio de mercado")
        case .riskFreeRate: String(localized: "Tipo libre de riesgo")
        case .beta: String(localized: "Beta")
        case .marketRiskPremium: String(localized: "Prima de riesgo de mercado")
        case .fiscalYears: String(localized: "Años fiscales")
        case .year: String(localized: "Año")
        case .operatingCashFlow: String(localized: "Flujo de caja operativo")
        case .capitalExpenditure: String(localized: "CapEx")
        case .inflation: String(localized: "Inflación")
        }
    }
}

nonisolated extension DataIssue {
    /// Mensaje breve, sin la ubicación.
    var message: String {
        let field = field?.label ?? String(localized: "Dato")
        switch kind {
        case .unsupportedVersion(let found):
            if let found {
                return String(localized: "Versión de formato \(found) no soportada.")
            }
            return String(localized: "Falta la versión del formato o no es válida.")
        case .missingField:
            return String(localized: "Falta \(field).")
        case .invalidValue:
            return String(localized: "\(field): valor no válido.")
        case .outOfRange:
            return outOfRangeMessage(field)
        case .notEnoughYears(let found):
            return String(localized: "Hacen falta al menos 5 años; hay \(found).")
        case .duplicateYear:
            return String(localized: "Año repetido.")
        case .recentYearsNotConsecutive(let year):
            return String(localized: "Los 5 años más recientes deben ser consecutivos: falta el año \(String(year)).")
        case .earlierYearsGap(let year):
            return String(localized: "Falta el año \(String(year)). El horizonte de 10 años puede no estar disponible.")
        case .negativeCapitalExpenditureCorrected:
            return String(localized: "CapEx negativo: se ha tomado su valor absoluto.")
        case .invalidNumberFormat(let text, let suggestion):
            if let suggestion {
                return String(localized: "\(field): escribe \(suggestion) en lugar de \(text).")
            }
            return String(localized: "\(field): «\(text)» no es un número válido.")
        case .unknownKey(let key):
            return String(localized: "Se ignora la clave o columna desconocida «\(key)».")
        case .unexpectedExtraCells:
            return String(localized: "La fila tiene más celdas que la cabecera. Revisa el separador decimal.")
        case .missingAnnualTable:
            return String(localized: "No se encuentra la tabla anual (la fila que empieza por «año»).")
        case .noCompanies:
            return String(localized: "El fichero no contiene empresas.")
        case .duplicateTicker:
            return String(localized: "El ticker está repetido en el fichero.")
        }
    }

    private func outOfRangeMessage(_ field: String) -> String {
        switch self.field {
        case .inflation: String(localized: "La inflación debe estar entre −1 % y 10 %.")
        case .sharesOutstanding: String(localized: "Las acciones en circulación deben ser mayores que 0.")
        case .marketPrice: String(localized: "El precio de mercado debe ser mayor que 0.")
        case .riskFreeRate: String(localized: "El tipo libre de riesgo debe estar entre −2 % y 20 %.")
        case .beta: String(localized: "La beta debe estar entre −1 y 5.")
        case .marketRiskPremium: String(localized: "La prima de riesgo debe estar entre 0 % y 15 %.")
        case .year: String(localized: "Año fuera de rango.")
        default: String(localized: "\(field): fuera de rango.")
        }
    }

    /// "Año 2023 · fila 16".
    var location: String? {
        var parts: [String] = []
        if let ticker { parts.append(ticker) }
        if let year { parts.append(String(localized: "Año \(String(year))")) }
        if let row { parts.append(String(localized: "fila \(row)")) }
        return parts.isEmpty ? nil : parts.joined(separator: " · ")
    }
}

nonisolated extension ParsingError {
    var message: String {
        switch self {
        case .fileTooLarge:
            String(localized: "El fichero supera el tamaño máximo de 5 MB.")
        case .emptyFile:
            String(localized: "El fichero está vacío.")
        case .unreadableEncoding:
            String(localized: "No se puede leer el texto del fichero. Guárdalo como UTF-8.")
        case .malformed(let detail):
            String(localized: "El fichero no tiene un formato válido. \(detail)")
        case .invalidData:
            String(localized: "El fichero contiene errores.")
        }
    }
}

nonisolated extension ValuationError {
    var message: String {
        switch self {
        case .horizonUnavailable(let availability):
            switch availability {
            case .gap(let year): String(localized: "Hay un hueco en el año \(String(year)).")
            case .missingYears, .available: String(localized: "Faltan años para este horizonte.")
            }
        case .nonPositiveSharesOutstanding:
            String(localized: "Las acciones en circulación deben ser mayores que 0.")
        case .missingDiscountRateInputs:
            String(localized: "Introduce el tipo libre de riesgo, la beta y la prima de riesgo de mercado.")
        case .parameterOutOfRange(let parameter):
            parameter.rangeMessage
        case .nonPositiveDiscountRate:
            String(localized: "La tasa de descuento debe ser mayor que 0.")
        case .terminalGrowthTooHigh(let maximum):
            String(localized: "El crecimiento terminal no puede superar r − 0,5 % (\(maximum.percentText)).")
        case .manualGrowthRequired:
            String(localized: "No se puede calcular el crecimiento a partir del histórico: introdúcelo manualmente.")
        case .nonPositiveBaseFreeCashFlow(let alternative):
            if alternative == .averageOfLastThreeYears {
                String(localized: "El FCF base es negativo o nulo; el modelo DCF no es aplicable. Prueba con la media de los 3 últimos años.")
            } else if alternative == .lastYear {
                String(localized: "El FCF base es negativo o nulo; el modelo DCF no es aplicable. Prueba con el último año.")
            } else {
                String(localized: "El FCF base es negativo o nulo; el modelo DCF no es aplicable.")
            }
        }
    }
}

nonisolated extension ValuationParameter {
    var rangeMessage: String {
        switch self {
        case .riskFreeRate: String(localized: "El tipo libre de riesgo debe estar entre −2 % y 20 %.")
        case .beta: String(localized: "La beta debe estar entre −1 y 5.")
        case .marketRiskPremium: String(localized: "La prima de riesgo debe estar entre 0 % y 15 %.")
        case .projectionYears: String(localized: "Los años de proyección deben estar entre 5 y 10.")
        case .expectedInflation: String(localized: "La inflación esperada debe estar entre −1 % y 10 %.")
        case .growth: String(localized: "El crecimiento debe estar entre −50 % y 50 %.")
        case .growthCap: String(localized: "El tope de crecimiento debe estar entre 0 % y 50 %.")
        case .terminalGrowth: String(localized: "El crecimiento terminal no puede ser inferior a −5 %.")
        case .marketPrice: String(localized: "El precio de mercado debe ser mayor que 0.")
        case .targetMarginOfSafety: String(localized: "El margen de seguridad objetivo debe estar entre 0 % y 90 %.")
        }
    }
}

nonisolated extension ValuationWarning {
    var message: String {
        switch self {
        case .negativeBeta:
            String(localized: "Beta negativa: la acción se movería en sentido contrario al mercado.")
        case .compoundGrowthUndefined(let fallback):
            switch fallback {
            case .averageOfAnnualRates:
                String(localized: "El CAGR no está definido (FCF real inicial o final ≤ 0): se usa la media de las tasas interanuales válidas.")
            default:
                String(localized: "El CAGR no está definido (FCF real inicial o final ≤ 0) y no hay suficientes tasas interanuales válidas.")
            }
        case .growthCapped(let original, let cap):
            String(localized: "El crecimiento calculado (\(original.percentText)) se ha limitado al tope de ±\(cap.percentText).")
        case .manualGrowthExceedsCap(let cap):
            String(localized: "El crecimiento manual supera el tope de ±\(cap.percentText).")
        case .terminalGrowthClipped(let maximum):
            String(localized: "La inflación esperada supera r − 0,5 %: el crecimiento terminal se ha limitado a \(maximum.percentText).")
        case .terminalValueDominates(let weight):
            String(localized: "El valor terminal supone el \(weight.percentText) del valor de empresa: el resultado depende mucho de las hipótesis a largo plazo.")
        case .nonPositiveEquity:
            String(localized: "Valor intrínseco negativo o nulo.")
        }
    }
}
