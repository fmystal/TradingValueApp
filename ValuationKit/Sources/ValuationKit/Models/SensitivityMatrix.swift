import Foundation

/// Celda de la matriz de sensibilidad (RF-06).
public struct SensitivityCell: Codable, Hashable, Sendable {
    public var discountRate: Decimal
    public var terminalGrowth: Decimal
    /// `nil` si la celda no es calculable (r ≤ 0 o g_∞ > r − 0,5 %).
    public var valuePerShare: Decimal?
    /// Solo si hay precio de mercado y el valor por acción es > 0.
    public var label: ValuationLabel?

    public var isCalculable: Bool { valuePerShare != nil }
}

/// Matriz 5×5: filas = tasa de descuento, columnas = crecimiento terminal.
public struct SensitivityMatrix: Codable, Hashable, Sendable {
    public var discountRates: [Decimal]
    public var terminalGrowthRates: [Decimal]
    /// `cells[fila][columna]`.
    public var cells: [[SensitivityCell]]

    /// Índice de la fila y la columna del caso base.
    public var centerIndex: Int { discountRates.count / 2 }

    public var baseCell: SensitivityCell? {
        guard cells.indices.contains(centerIndex), cells[centerIndex].indices.contains(centerIndex) else {
            return nil
        }
        return cells[centerIndex][centerIndex]
    }
}
