import Charts
import SwiftUI
import ValuationKit

/// Punto de una serie de FCF para Swift Charts.
struct CashFlowPoint: Identifiable {
    let series: String
    let year: Int
    let value: Double

    var id: String { "\(series)-\(year)" }
}

/// FCF histórico frente a proyectado (RF-07.1). Se distinguen por color, símbolo y trazo.
struct ProjectionChart: View {
    let points: [CashFlowPoint]
    private let historicalSeries = String(localized: "Histórico")
    private let projectedSeries = String(localized: "Proyectado")

    init(result: ValuationResult) {
        let historical = String(localized: "Histórico")
        let projected = String(localized: "Proyectado")
        var points = result.history.map {
            CashFlowPoint(series: historical, year: $0.year, value: $0.realFreeCashFlow.doubleValue)
        }
        // La proyección arranca en el año base para que la línea sea continua.
        points.append(CashFlowPoint(series: projected, year: result.baseYear, value: result.baseFreeCashFlow.doubleValue))
        points += result.projections.map {
            CashFlowPoint(series: projected, year: $0.fiscalYear, value: $0.freeCashFlow.doubleValue)
        }
        self.points = points
    }

    var body: some View {
        Chart(points) { point in
            LineMark(
                x: .value("Año", point.year),
                y: .value("FCF", point.value)
            )
            .foregroundStyle(by: .value("Serie", point.series))
            .symbol(by: .value("Serie", point.series))
            .lineStyle(StrokeStyle(lineWidth: 2, dash: point.series == projectedSeries ? [6, 4] : []))
        }
        .chartForegroundStyleScale([historicalSeries: Color.blue, projectedSeries: Color.green])
        .chartXAxis { yearAxis }
        // Los años no deben empezar en 0, y el FCF se lee mejor sin forzar el 0.
        .chartXScale(domain: .automatic(includesZero: false))
        .chartYScale(domain: .automatic(includesZero: false))
        .frame(height: 220)
        .accessibilityChartDescriptor(self)
    }
}

extension ProjectionChart: AXChartDescriptorRepresentable {
    func makeChartDescriptor() -> AXChartDescriptor {
        CashFlowChartDescriptor.make(
            title: String(localized: "FCF histórico y proyectado"),
            points: points,
            seriesNames: [historicalSeries, projectedSeries]
        )
    }
}

/// FCF nominal frente a real (ajustado por inflación) del histórico (RF-07.2).
struct NominalRealChart: View {
    let points: [CashFlowPoint]
    private let nominalSeries = String(localized: "Nominal")
    private let realSeries = String(localized: "Real")

    init(history: [HistoricalYear]) {
        let nominal = String(localized: "Nominal")
        let real = String(localized: "Real")
        points = history.map { CashFlowPoint(series: nominal, year: $0.year, value: $0.freeCashFlow.doubleValue) }
            + history.map { CashFlowPoint(series: real, year: $0.year, value: $0.realFreeCashFlow.doubleValue) }
    }

    var body: some View {
        Chart(points) { point in
            LineMark(
                x: .value("Año", point.year),
                y: .value("FCF", point.value)
            )
            .foregroundStyle(by: .value("Serie", point.series))
            .symbol(by: .value("Serie", point.series))
            .lineStyle(StrokeStyle(lineWidth: 2, dash: point.series == realSeries ? [6, 4] : []))
        }
        .chartForegroundStyleScale([nominalSeries: Color.orange, realSeries: Color.blue])
        .chartXAxis { yearAxis }
        // Los años no deben empezar en 0, y el FCF se lee mejor sin forzar el 0.
        .chartXScale(domain: .automatic(includesZero: false))
        .chartYScale(domain: .automatic(includesZero: false))
        .frame(height: 200)
        .accessibilityChartDescriptor(self)
    }
}

extension NominalRealChart: AXChartDescriptorRepresentable {
    func makeChartDescriptor() -> AXChartDescriptor {
        CashFlowChartDescriptor.make(
            title: String(localized: "FCF nominal y real"),
            points: points,
            seriesNames: [nominalSeries, realSeries]
        )
    }
}

/// Años sin separador de miles (2025, no 2.025).
@AxisContentBuilder
private var yearAxis: some AxisContent {
    AxisMarks(values: .automatic(desiredCount: 5)) { value in
        AxisGridLine()
        AxisTick()
        AxisValueLabel {
            if let year = value.as(Int.self) {
                Text(String(year))
            }
        }
    }
}

/// Descripción para VoiceOver (Audio Graphs) de los gráficos de FCF (RNF-03).
private enum CashFlowChartDescriptor {
    static func make(title: String, points: [CashFlowPoint], seriesNames: [String]) -> AXChartDescriptor {
        let years = points.map { Double($0.year) }
        let values = points.map(\.value)
        let xAxis = AXNumericDataAxisDescriptor(
            title: String(localized: "Año"),
            range: (years.min() ?? 0)...(years.max() ?? 0),
            gridlinePositions: []
        ) { String(Int($0)) }
        let yAxis = AXNumericDataAxisDescriptor(
            title: String(localized: "Flujo de caja libre"),
            range: (values.min() ?? 0)...(values.max() ?? 0),
            gridlinePositions: []
        ) { $0.formatted(.number.precision(.fractionLength(0))) }
        let series = seriesNames.map { name in
            AXDataSeriesDescriptor(
                name: name,
                isContinuous: true,
                dataPoints: points.filter { $0.series == name }.map {
                    AXDataPoint(x: Double($0.year), y: $0.value)
                }
            )
        }
        return AXChartDescriptor(
            title: title,
            summary: nil,
            xAxis: xAxis,
            yAxis: yAxis,
            additionalAxes: [],
            series: series
        )
    }
}

extension Decimal {
    var doubleValue: Double {
        NSDecimalNumber(decimal: self).doubleValue
    }
}

#Preview {
    let company = CSVTemplate.sampleCompany
    let capm = CAPMInput(
        riskFreeRate: company.capm?.riskFreeRate ?? 0,
        beta: company.capm?.beta ?? 1,
        marketRiskPremium: company.capm?.marketRiskPremium ?? 0
    )
    let input = ValuationInput(company: company, horizon: .tenYears, capm: capm)
    if let result = try? ValuationEngine.calculate(input) {
        List {
            Section("Histórico y proyección") { ProjectionChart(result: result) }
            Section("Nominal y real") { NominalRealChart(history: result.history) }
        }
    }
}
