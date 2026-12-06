import Foundation

/// Disponibilidad de un horizonte histórico (RF-02.2).
public enum HorizonAvailability: Codable, Hashable, Sendable {
    case available
    /// "Faltan años".
    case missingYears
    /// "Hay un hueco en el año XXXX".
    case gap(year: Int)
}

/// Selección de los N años más recientes (RF-02).
public enum HistorySelector {
    public static func availability(of horizon: HistoryHorizon, in fiscalYears: [FiscalYear]) -> HorizonAvailability {
        availability(ofLatest: horizon.yearCount, in: Set(fiscalYears.map(\.year)))
    }

    /// Los N años más recientes deben existir y ser consecutivos. Si falta uno y hay
    /// años anteriores a él, es un hueco; si no, faltan años.
    static func availability(ofLatest count: Int, in years: Set<Int>) -> HorizonAvailability {
        guard let latest = years.max() else { return .missingYears }
        for offset in 0..<count {
            let year = latest - offset
            if !years.contains(year) {
                return years.contains { $0 < year } ? .gap(year: year) : .missingYears
            }
        }
        return .available
    }

    /// Años del horizonte en orden ascendente, o `nil` si no está disponible.
    public static func years(for horizon: HistoryHorizon, in fiscalYears: [FiscalYear]) -> [FiscalYear]? {
        guard availability(of: horizon, in: fiscalYears) == .available,
              let latest = fiscalYears.map(\.year).max()
        else { return nil }

        let first = latest - horizon.yearCount + 1
        var byYear: [Int: FiscalYear] = [:]
        for fiscalYear in fiscalYears where fiscalYear.year >= first && byYear[fiscalYear.year] == nil {
            byYear[fiscalYear.year] = fiscalYear
        }
        return (first...latest).compactMap { byYear[$0] }
    }
}
