import Foundation

/// Campos de una empresa. Sirven para localizar errores y enlazar con la guía de datos (RF-11.5).
public enum CompanyField: String, Codable, CaseIterable, Sendable {
    case formatVersion
    case ticker
    case name
    case currency
    case unit
    case sharesOutstanding
    case netDebt
    case marketPrice
    case riskFreeRate
    case beta
    case marketRiskPremium
    case fiscalYears
    case year
    case operatingCashFlow
    case capitalExpenditure
    case inflation
}

/// Año fiscal sin validar, tal como llega del fichero o del editor.
public struct FiscalYearDraft: Hashable, Sendable {
    public var year: Int?
    public var operatingCashFlow: Decimal?
    public var capitalExpenditure: Decimal?
    public var inflation: Decimal?
    /// Fila del CSV de la que procede, para los mensajes de error.
    public var row: Int?

    public init(
        year: Int? = nil,
        operatingCashFlow: Decimal? = nil,
        capitalExpenditure: Decimal? = nil,
        inflation: Decimal? = nil,
        row: Int? = nil
    ) {
        self.year = year
        self.operatingCashFlow = operatingCashFlow
        self.capitalExpenditure = capitalExpenditure
        self.inflation = inflation
        self.row = row
    }

    public init(_ fiscalYear: FiscalYear) {
        self.init(
            year: fiscalYear.year,
            operatingCashFlow: fiscalYear.operatingCashFlow,
            capitalExpenditure: fiscalYear.capitalExpenditure,
            inflation: fiscalYear.inflation
        )
    }
}

/// Empresa sin validar. La usan los parsers y el editor de empresas (RF-01.6.4),
/// de modo que ambos aplican exactamente las mismas reglas (`CompanyValidator`).
public struct CompanyDraft: Hashable, Sendable {
    public var ticker: String?
    public var name: String?
    public var currency: String?
    public var unit: CurrencyScale?
    public var sharesOutstanding: Decimal?
    public var netDebt: Decimal?
    public var marketPrice: Decimal?
    public var riskFreeRate: Decimal?
    public var beta: Decimal?
    public var marketRiskPremium: Decimal?
    public var fiscalYears: [FiscalYearDraft]

    public init(
        ticker: String? = nil,
        name: String? = nil,
        currency: String? = nil,
        unit: CurrencyScale? = nil,
        sharesOutstanding: Decimal? = nil,
        netDebt: Decimal? = nil,
        marketPrice: Decimal? = nil,
        riskFreeRate: Decimal? = nil,
        beta: Decimal? = nil,
        marketRiskPremium: Decimal? = nil,
        fiscalYears: [FiscalYearDraft] = []
    ) {
        self.ticker = ticker
        self.name = name
        self.currency = currency
        self.unit = unit
        self.sharesOutstanding = sharesOutstanding
        self.netDebt = netDebt
        self.marketPrice = marketPrice
        self.riskFreeRate = riskFreeRate
        self.beta = beta
        self.marketRiskPremium = marketRiskPremium
        self.fiscalYears = fiscalYears
    }

    public init(_ company: Company) {
        self.init(
            ticker: company.ticker,
            name: company.name,
            currency: company.currency,
            unit: company.unit,
            sharesOutstanding: company.sharesOutstanding,
            netDebt: company.netDebt,
            marketPrice: company.marketPrice,
            riskFreeRate: company.capm?.riskFreeRate,
            beta: company.capm?.beta,
            marketRiskPremium: company.capm?.marketRiskPremium,
            fiscalYears: company.fiscalYears.map(FiscalYearDraft.init)
        )
    }
}
