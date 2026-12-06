/// Motor de valoración DCF de Trading Value App.
///
/// Capa de dominio pura: no importa SwiftUI y es determinista (RF-04).
public enum ValuationKit {
    /// Versión del motor de cálculo. Se incrementa cuando cambia cualquier fórmula
    /// o regla de cálculo, para detectar análisis guardados con otra versión (RF-08.4).
    public static let engineVersion = 1
}
