import Foundation
@testable import ValuationKit

/// Decimal exacto a partir de texto (los literales decimales pasan por `Double`).
func d(_ string: String) -> Decimal {
    Decimal(string: string, locale: Locale(identifier: "en_US_POSIX")) ?? .nan
}

func fiscalYear(_ year: Int, _ ocf: String, _ capex: String, _ inflation: String) -> FiscalYear {
    FiscalYear(year: year, operatingCashFlow: d(ocf), capitalExpenditure: d(capex), inflation: d(inflation))
}

func makeCompany(
    _ fiscalYears: [FiscalYear],
    shares: String = "100",
    netDebt: String = "500",
    price: String? = "80",
    unit: CurrencyScale = .units
) -> Company {
    Company(
        ticker: "TEST",
        name: "Test S.A.",
        currency: "EUR",
        unit: unit,
        sharesOutstanding: d(shares),
        netDebt: d(netDebt),
        marketPrice: price.map(d),
        fiscalYears: fiscalYears
    )
}

/// Años con un FCF real dado (OCF = FCF, CapEx = 0) y la misma inflación.
func years(from startYear: Int, freeCashFlows: [String], inflation: String = "0.02") -> [FiscalYear] {
    freeCashFlows.enumerated().map { offset, flow in
        fiscalYear(startYear + offset, flow, "0", inflation)
    }
}

func isApproximately(_ value: Decimal?, _ expected: String, tolerance: String = "0.0000001") -> Bool {
    guard let value else { return false }
    return abs(value - d(expected)) <= d(tolerance)
}

enum Fixtures {
    /// Caso de referencia (§5.10), calculado de forma independiente.
    static let referenceCompany = makeCompany([
        fiscalYear(2021, "1000", "200", "0.02"),
        fiscalYear(2022, "1100", "220", "0.03"),
        fiscalYear(2023, "1150", "200", "0.025"),
        fiscalYear(2024, "1300", "250", "0.02"),
        fiscalYear(2025, "1400", "260", "0.02"),
    ])

    static let referenceCAPM = CAPMInput(riskFreeRate: d("0.03"), beta: d("1.2"), marketRiskPremium: d("0.05"))

    static func referenceInput(projectionYears: Int = 5) -> ValuationInput {
        ValuationInput(
            company: referenceCompany,
            horizon: .fiveYears,
            capm: referenceCAPM,
            projectionYears: projectionYears
        )
    }

    /// 10 años consecutivos (2016–2025) con crecimiento suave e inflación creciente (1 %–10 %).
    static let tenYearCompany = makeCompany((0..<10).map { offset in
        fiscalYear(2016 + offset, "\(1000 + offset * 50)", "100", "0.\(String(format: "%02d", offset + 1))")
    })
}
