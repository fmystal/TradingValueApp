import Foundation

/// Escala común de todos los importes y de las acciones en circulación.
public enum CurrencyScale: String, Codable, CaseIterable, Sendable {
    case units
    case thousands
    case millions
}

/// Datos de un año fiscal del histórico.
public struct FiscalYear: Codable, Hashable, Sendable {
    /// Año en que termina el ejercicio fiscal.
    public var year: Int
    public var operatingCashFlow: Decimal
    /// CapEx en positivo.
    public var capitalExpenditure: Decimal
    /// Inflación del año en decimal (0,021 = 2,1 %).
    public var inflation: Decimal

    public init(year: Int, operatingCashFlow: Decimal, capitalExpenditure: Decimal, inflation: Decimal) {
        self.year = year
        self.operatingCashFlow = operatingCashFlow
        self.capitalExpenditure = capitalExpenditure
        self.inflation = inflation
    }

    /// FCF = OCF − CapEx (§5.1).
    public var freeCashFlow: Decimal {
        FreeCashFlowCalculator.freeCashFlow(
            operatingCashFlow: operatingCashFlow,
            capitalExpenditure: capitalExpenditure
        )
    }
}

/// Valores CAPM opcionales para precargar el formulario de parámetros.
public struct CAPMPreset: Codable, Hashable, Sendable {
    public var riskFreeRate: Decimal?
    public var beta: Decimal?
    public var marketRiskPremium: Decimal?

    public init(riskFreeRate: Decimal? = nil, beta: Decimal? = nil, marketRiskPremium: Decimal? = nil) {
        self.riskFreeRate = riskFreeRate
        self.beta = beta
        self.marketRiskPremium = marketRiskPremium
    }

    public var isEmpty: Bool {
        riskFreeRate == nil && beta == nil && marketRiskPremium == nil
    }
}

/// Empresa con su histórico, ya validada.
///
/// La identidad (UUID) y el origen (ejemplo, importada o manual) los gestiona la app.
public struct Company: Codable, Hashable, Sendable {
    public var ticker: String
    public var name: String
    /// Código ISO 4217.
    public var currency: String
    public var unit: CurrencyScale
    /// En la misma escala que `unit`.
    public var sharesOutstanding: Decimal
    /// En la misma escala que `unit`. Negativa si es caja neta.
    public var netDebt: Decimal
    /// Por acción, en unidades monetarias (no le afecta `unit`).
    public var marketPrice: Decimal?
    public var capm: CAPMPreset?
    /// Años fiscales ordenados de forma ascendente.
    public var fiscalYears: [FiscalYear]

    public init(
        ticker: String,
        name: String,
        currency: String,
        unit: CurrencyScale,
        sharesOutstanding: Decimal,
        netDebt: Decimal,
        marketPrice: Decimal? = nil,
        capm: CAPMPreset? = nil,
        fiscalYears: [FiscalYear]
    ) {
        self.ticker = ticker
        self.name = name
        self.currency = currency
        self.unit = unit
        self.sharesOutstanding = sharesOutstanding
        self.netDebt = netDebt
        self.marketPrice = marketPrice
        self.capm = capm
        self.fiscalYears = fiscalYears.sorted { $0.year < $1.year }
    }
}
