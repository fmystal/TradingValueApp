import Foundation

/// Escribe una empresa en el formato CSV de la plantilla (§6.2): separador `;`,
/// coma decimal, porcentajes en % y UTF-8 con BOM.
public enum CSVCompanyWriter {
    public static func csvString(for company: Company, comments: [String] = []) -> String {
        var lines = comments.map { "# " + $0 }
        lines += [
            row("version", "\(CSVCompanyParser.supportedVersion)"),
            row("ticker", company.ticker),
            row("nombre", company.name),
            row("moneda", company.currency),
            row("escala", scaleName(company.unit)),
            row("acciones_en_circulacion", format(company.sharesOutstanding)),
            row("deuda_neta", format(company.netDebt)),
            row("precio_mercado", company.marketPrice.map(format) ?? ""),
            row("tipo_libre_riesgo_%", company.capm?.riskFreeRate.map(formatPercent) ?? ""),
            row("beta", company.capm?.beta.map(format) ?? ""),
            row("prima_riesgo_mercado_%", company.capm?.marketRiskPremium.map(formatPercent) ?? ""),
            "",
            row("año", "flujo_caja_operativo", "capex", "inflacion_%"),
        ]
        for year in company.fiscalYears.sorted(by: { $0.year < $1.year }) {
            lines.append(row(
                "\(year.year)",
                format(year.operatingCashFlow),
                format(year.capitalExpenditure),
                formatPercent(year.inflation)
            ))
        }
        return lines.joined(separator: "\r\n") + "\r\n"
    }

    /// Fichero listo para abrir en hojas de cálculo configuradas en español.
    public static func data(for company: Company, comments: [String] = []) -> Data {
        Data([0xEF, 0xBB, 0xBF]) + Data(csvString(for: company, comments: comments).utf8)
    }

    static func scaleName(_ scale: CurrencyScale) -> String {
        switch scale {
        case .units: "unidades"
        case .thousands: "miles"
        case .millions: "millones"
        }
    }

    static func format(_ value: Decimal) -> String {
        value.description.replacingOccurrences(of: ".", with: ",")
    }

    static func formatPercent(_ value: Decimal) -> String {
        format(value * 100)
    }

    private static func row(_ cells: String...) -> String {
        cells.map(escape).joined(separator: ";")
    }

    /// RFC 4180: entre comillas si contiene el separador, comillas o saltos de línea.
    static func escape(_ cell: String) -> String {
        guard cell.contains(where: { $0 == ";" || $0 == "\"" || $0.isNewline }) else { return cell }
        return "\"" + cell.replacingOccurrences(of: "\"", with: "\"\"") + "\""
    }
}
