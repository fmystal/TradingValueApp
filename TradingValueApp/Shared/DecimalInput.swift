import Foundation

/// Lectura y escritura de números introducidos por el usuario (RF-03.5).
///
/// Se usa el separador decimal del locale; los porcentajes se escriben en % ("4,2" = 4,2 %).
nonisolated enum DecimalInput {
    enum Parsed: Equatable {
        case empty
        case value(Decimal)
        case invalid
    }

    static func parse(_ text: String, locale: Locale = .current) -> Parsed {
        var string = text.trimmingCharacters(in: .whitespacesAndNewlines)
        if string.hasSuffix("%") {
            string.removeLast()
            string = string.trimmingCharacters(in: .whitespaces)
        }
        guard !string.isEmpty else { return .empty }
        string = string.replacingOccurrences(of: "\u{2212}", with: "-")

        let separator = locale.decimalSeparator ?? "."
        var normalized = string.replacingOccurrences(of: separator, with: ".")
        // Si el usuario escribe el otro separador (p. ej., "4.2" en español) y no hay ambigüedad, se acepta.
        if separator != ".", !string.contains(separator), string.filter({ $0 == "." }).count == 1 {
            normalized = string
        }

        guard isPlainNumber(normalized),
              let value = Decimal(string: normalized, locale: Locale(identifier: "en_US_POSIX"))
        else { return .invalid }
        return .value(value)
    }

    /// Valor de un porcentaje escrito en % (4,2 → 0,042).
    static func parsePercent(_ text: String, locale: Locale = .current) -> Parsed {
        if case .value(let value) = parse(text, locale: locale) {
            return .value(value / 100)
        }
        return parse(text, locale: locale)
    }

    /// Texto editable para un valor, sin separadores de miles.
    static func text(_ value: Decimal?, percent: Bool = false, locale: Locale = .current) -> String {
        guard let value else { return "" }
        let shown = percent ? value * 100 : value
        return shown.formatted(.number.grouping(.never).precision(.fractionLength(0...10)).locale(locale))
    }

    /// `[signo]dígitos[.dígitos]`.
    private static func isPlainNumber(_ string: String) -> Bool {
        var body = Substring(string)
        if body.first == "-" || body.first == "+" {
            body = body.dropFirst()
        }
        let parts = body.split(separator: ".", omittingEmptySubsequences: false)
        guard parts.count <= 2, !body.isEmpty, body != "." else { return false }
        return parts.allSatisfy { $0.allSatisfy { $0.isASCII && $0.isNumber } }
            && (parts.count == 1 || !parts[1].isEmpty)
    }
}

nonisolated extension DecimalInput.Parsed {
    var value: Decimal? {
        if case .value(let value) = self { value } else { nil }
    }

    var isInvalid: Bool { self == .invalid }
}
