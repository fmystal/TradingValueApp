import SwiftUI
import ValuationKit

/// Matriz de sensibilidad r × g∞ (RF-06).
struct SensitivityView: View {
    let matrix: SensitivityMatrix
    let currency: String
    let hasMarketPrice: Bool

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 20) {
                Text("Valor por acción (\(currency)) al variar la tasa de descuento (filas) y el crecimiento terminal (columnas). El resto de parámetros, incluido el crecimiento g, no cambia.")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)

                ScrollView(.horizontal) {
                    grid
                        .padding(.vertical, 2)
                }

                legend
            }
            .padding()
        }
        .navigationTitle("Sensibilidad")
        .navigationBarTitleDisplayMode(.inline)
    }

    private var grid: some View {
        Grid(horizontalSpacing: 4, verticalSpacing: 4) {
            GridRow {
                VStack(spacing: 0) {
                    Text("r ↓")
                    Text("g∞ →")
                }
                .font(.caption2.bold())
                .foregroundStyle(.secondary)
                .accessibilityHidden(true)

                ForEach(matrix.terminalGrowthRates.indices, id: \.self) { column in
                    header(matrix.terminalGrowthRates[column].percentText, isBase: column == matrix.centerIndex)
                        .accessibilityLabel(Text("Crecimiento terminal \(matrix.terminalGrowthRates[column].percentText)"))
                }
            }
            ForEach(matrix.cells.indices, id: \.self) { row in
                GridRow {
                    header(matrix.discountRates[row].percentText, isBase: row == matrix.centerIndex)
                        .accessibilityLabel(Text("Tasa de descuento \(matrix.discountRates[row].percentText)"))
                    ForEach(matrix.cells[row].indices, id: \.self) { column in
                        SensitivityCellView(
                            cell: matrix.cells[row][column],
                            isBase: row == matrix.centerIndex && column == matrix.centerIndex
                        )
                    }
                }
            }
        }
    }

    private func header(_ text: String, isBase: Bool) -> some View {
        Text(text)
            .font(.caption.bold())
            .monospacedDigit()
            .foregroundStyle(isBase ? Color.accentColor : Color.secondary)
            .frame(minWidth: 44, minHeight: 32)
    }

    @ViewBuilder
    private var legend: some View {
        VStack(alignment: .leading, spacing: 8) {
            if hasMarketPrice {
                ForEach(ValuationLabel.allCases, id: \.self) { label in
                    Label {
                        Text(label.title)
                    } icon: {
                        Image(systemName: label.symbol)
                            .foregroundStyle(label.color)
                    }
                }
            } else {
                Text("Sin precio de mercado, las celdas no se colorean.")
            }
            Label("No calculable (r ≤ 0 o g∞ > r − 0,5 %)", systemImage: "minus")
            Label("Caso base", systemImage: "square.dashed")
                .foregroundStyle(Color.accentColor)
        }
        .font(.footnote)
    }
}

/// Celda de la matriz: color y símbolo para no depender solo del color (RF-06.3, RNF-03).
private struct SensitivityCellView: View {
    let cell: SensitivityCell
    let isBase: Bool

    var body: some View {
        VStack(spacing: 2) {
            if let value = cell.valuePerShare {
                Text(value.formatted(.number.precision(.fractionLength(2))))
                    .font(.caption.monospacedDigit())
                    .lineLimit(1)
                    .minimumScaleFactor(0.7)
                if let label = cell.label {
                    Image(systemName: label.symbol)
                        .font(.caption2)
                        .foregroundStyle(label.color)
                }
            } else {
                Text("—")
                    .foregroundStyle(.secondary)
            }
        }
        .frame(minWidth: 54, minHeight: 46)
        .padding(.horizontal, 2)
        .background(background, in: .rect(cornerRadius: 6))
        .overlay {
            if isBase {
                RoundedRectangle(cornerRadius: 6)
                    .strokeBorder(Color.accentColor, style: StrokeStyle(lineWidth: 2, dash: [4, 2]))
            }
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(accessibilityText)
    }

    private var background: Color {
        if let label = cell.label {
            label.color.opacity(0.18)
        } else {
            Color.secondary.opacity(0.1)
        }
    }

    private var accessibilityText: Text {
        let position = Text("r \(cell.discountRate.percentText), g∞ \(cell.terminalGrowth.percentText)")
        guard let value = cell.valuePerShare else {
            return Text("\(position): No calculable")
        }
        let base = isBase ? Text(", caso base") : Text("")
        if let label = cell.label {
            return Text("\(position): \(value.amountText), \(Text(label.title))\(base)")
        }
        return Text("\(position): \(value.amountText)\(base)")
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
        NavigationStack {
            SensitivityView(matrix: result.sensitivity, currency: company.currency, hasMarketPrice: true)
        }
    }
}
