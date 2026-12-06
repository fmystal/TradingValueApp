import Foundation

/// Problema detectado al validar datos de empresa (§6.3), en la importación o en el editor.
public struct DataIssue: Hashable, Sendable {
    public enum Severity: Hashable, Sendable {
        case error
        case warning
    }

    public enum Kind: Hashable, Sendable {
        /// Regla 1. `found` es `nil` si falta la versión.
        case unsupportedVersion(found: Int?)
        /// Reglas 2 y 7.
        case missingField
        /// Regla 2: tipo incorrecto o valor no reconocido (p. ej., moneda o escala).
        case invalidValue
        /// Reglas 6, 8, 9 y años o precios fuera de rango.
        case outOfRange
        /// Regla 3.
        case notEnoughYears(found: Int)
        /// Regla 3.
        case duplicateYear
        /// Regla 4.
        case recentYearsNotConsecutive(missingYear: Int)
        /// Regla 5 (aviso).
        case earlierYearsGap(missingYear: Int)
        /// Regla 10 (aviso): se toma el valor absoluto.
        case negativeCapitalExpenditureCorrected
        /// Regla 12 (CSV). `suggestion` es el número bien escrito, si se puede deducir.
        case invalidNumberFormat(text: String, suggestion: String?)
        /// Regla 13 (CSV, aviso): se ignora.
        case unknownKey(String)
        /// CSV: una fila tiene más celdas que la cabecera (suele indicar un separador decimal incorrecto).
        case unexpectedExtraCells
        /// CSV: no se encuentra la fila de cabecera de la tabla anual.
        case missingAnnualTable
        /// JSON: el fichero no contiene empresas.
        case noCompanies
        /// El ticker se repite dentro del mismo fichero.
        case duplicateTicker
    }

    public var severity: Severity
    public var kind: Kind
    /// Campo afectado, para abrir su sección de la guía.
    public var field: CompanyField?
    public var year: Int?
    /// Fila del CSV (empezando en 1).
    public var row: Int?
    /// Empresa afectada, en ficheros con varias empresas.
    public var ticker: String?

    public init(
        _ severity: Severity,
        _ kind: Kind,
        field: CompanyField? = nil,
        year: Int? = nil,
        row: Int? = nil,
        ticker: String? = nil
    ) {
        self.severity = severity
        self.kind = kind
        self.field = field
        self.year = year
        self.row = row
        self.ticker = ticker
    }
}

/// Error al importar un fichero de empresas.
public enum ParsingError: Error, Hashable, Sendable {
    /// Regla 11: más de 5 MB.
    case fileTooLarge(bytes: Int)
    case emptyFile
    /// No es UTF-8 ni Windows-1252.
    case unreadableEncoding
    /// JSON mal formado.
    case malformed(detail: String)
    /// Hay al menos un error de validación. Incluye también los avisos.
    case invalidData([DataIssue])
}

/// Resultado de una importación correcta.
public struct ParsedCompanies: Hashable, Sendable {
    public var companies: [Company]
    public var warnings: [DataIssue]
}
