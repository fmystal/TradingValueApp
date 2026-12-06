import Foundation

/// Plantilla CSV descargable (RF-11.1), rellenada con una empresa ficticia de ejemplo.
public enum CSVTemplate {
    public static let fileName = "plantilla_trading_value.csv"

    public static let comments = [
        "Plantilla Trading Value App. Sustituye los valores de ejemplo por los de tu empresa.",
        "Instrucciones completas en la app: Ajustes > Cómo obtener los datos.",
    ]

    /// Empresa ficticia con 10 años de datos válidos.
    public static let sampleCompany = Company(
        ticker: "EJEMPLO",
        name: "Empresa de Ejemplo S.A.",
        currency: "EUR",
        unit: .millions,
        sharesOutstanding: decimal("1250.5"),
        netDebt: 3200,
        marketPrice: decimal("14.53"),
        capm: CAPMPreset(
            riskFreeRate: decimal("0.032"),
            beta: decimal("1.15"),
            marketRiskPremium: decimal("0.055")
        ),
        fiscalYears: [
            FiscalYear(year: 2016, operatingCashFlow: 5200, capitalExpenditure: 1500, inflation: decimal("-0.002")),
            FiscalYear(year: 2017, operatingCashFlow: 5550, capitalExpenditure: 1620, inflation: decimal("0.02")),
            FiscalYear(year: 2018, operatingCashFlow: 5810, capitalExpenditure: 1700, inflation: decimal("0.017")),
            FiscalYear(year: 2019, operatingCashFlow: 6050, capitalExpenditure: 1750, inflation: decimal("0.007")),
            FiscalYear(year: 2020, operatingCashFlow: 5900, capitalExpenditure: 1600, inflation: decimal("-0.003")),
            FiscalYear(year: 2021, operatingCashFlow: 6400, capitalExpenditure: 1800, inflation: decimal("0.031")),
            FiscalYear(year: 2022, operatingCashFlow: 6900, capitalExpenditure: 1950, inflation: decimal("0.084")),
            FiscalYear(year: 2023, operatingCashFlow: 7300, capitalExpenditure: 2050, inflation: decimal("0.035")),
            FiscalYear(year: 2024, operatingCashFlow: 7650, capitalExpenditure: 2100, inflation: decimal("0.028")),
            FiscalYear(year: 2025, operatingCashFlow: 8000, capitalExpenditure: 2200, inflation: decimal("0.027")),
        ]
    )

    /// Contenido del fichero `plantilla_trading_value.csv`.
    public static var data: Data {
        CSVCompanyWriter.data(for: sampleCompany, comments: comments)
    }

    private static func decimal(_ string: String) -> Decimal {
        Decimal(string: string, locale: .posix) ?? 0
    }
}
