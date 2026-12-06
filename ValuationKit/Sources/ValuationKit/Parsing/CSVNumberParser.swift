import Foundation

/// Lectura de números del CSV (§6.2): el separador decimal depende del de columnas
/// y no se admiten separadores de miles.
struct CSVNumberParser {
    enum Result: Equatable {
        case empty
        case value(Decimal)
        case invalid(suggestion: String?)
    }

    let decimalSeparator: Character

    private var otherSeparator: Character {
        decimalSeparator == "," ? "." : ","
    }

    func parse(_ text: String, allowsPercentSuffix: Bool) -> Result {
        var string = text.trimmingCharacters(in: .whitespacesAndNewlines)
        if allowsPercentSuffix, string.hasSuffix("%") {
            string.removeLast()
            string = string.trimmingCharacters(in: .whitespaces)
        }
        guard !string.isEmpty else { return .empty }

        // Signo menos tipográfico (U+2212), que algunas hojas de cálculo exportan.
        string = string.replacingOccurrences(of: "\u{2212}", with: "-")
        if let value = decimal(from: string) {
            return .value(value)
        }
        return .invalid(suggestion: suggestion(for: string))
    }

    /// Acepta `[signo]dígitos[separador dígitos]`.
    private func decimal(from string: String) -> Decimal? {
        var body = Substring(string)
        var sign = ""
        if let first = body.first, first == "-" || first == "+" {
            sign = first == "-" ? "-" : ""
            body = body.dropFirst()
        }
        let parts = body.split(separator: decimalSeparator, maxSplits: 1, omittingEmptySubsequences: false)
        guard let integerPart = parts.first,
              parts.allSatisfy({ $0.allSatisfy(\.isASCIIDigit) }),
              !(integerPart.isEmpty && parts.count == 1),
              parts.count == 1 || !parts[1].isEmpty
        else { return nil }

        let fraction = parts.count == 2 ? "." + parts[1] : ""
        let integer = integerPart.isEmpty ? "0" : String(integerPart)
        return Decimal(string: sign + integer + fraction, locale: .posix)
    }

    /// Propone el número sin separadores de miles y con el separador decimal correcto.
    private func suggestion(for string: String) -> String? {
        var candidate = string.filter { !$0.isWhitespace && $0 != "'" }
        let decimalCount = candidate.filter { $0 == decimalSeparator }.count
        let otherCount = candidate.filter { $0 == otherSeparator }.count

        if otherCount > 0, decimalCount > 0 {
            // "1.250,5" con coma decimal: el punto es separador de miles.
            candidate.removeAll { $0 == otherSeparator }
        } else if otherCount > 1 {
            candidate.removeAll { $0 == otherSeparator }
        } else if otherCount == 1 {
            let digitsAfter = candidate.split(separator: otherSeparator).last?.count ?? 0
            if digitsAfter == 3 {
                // "1.250": probablemente separador de miles.
                candidate.removeAll { $0 == otherSeparator }
            } else {
                // "1250.5" con coma decimal: separador decimal incorrecto.
                candidate = String(candidate.map { $0 == otherSeparator ? decimalSeparator : $0 })
            }
        }
        guard candidate != string, decimal(from: candidate) != nil else { return nil }
        return candidate
    }
}

private extension Character {
    var isASCIIDigit: Bool { isASCII && isNumber }
}
