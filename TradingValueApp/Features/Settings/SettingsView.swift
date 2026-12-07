import SwiftUI
import ValuationKit

/// Ajustes: valores por defecto, datos, aviso legal, metodología y versión (§9).
struct SettingsView: View {
    @AppStorage(AppSettings.Key.projectionYears) private var projectionYears = AppSettings.defaultProjectionYears
    @AppStorage(AppSettings.Key.targetMarginPercent) private var targetMarginPercent = AppSettings.defaultTargetMarginPercent
    @AppStorage(AppSettings.Key.growthCapPercent) private var growthCapPercent = AppSettings.defaultGrowthCapPercent
    @AppStorage(AppSettings.Key.fcfBase) private var fcfBase = AppSettings.defaultFCFBase

    var body: some View {
        Form {
            Section {
                Stepper(value: $projectionYears, in: ValuationRules.projectionYearsRange) {
                    LabeledContent("Años de proyección", value: "\(projectionYears)")
                }
                Stepper(value: $targetMarginPercent, in: 0...90, step: 5) {
                    LabeledContent("Margen de seguridad objetivo", value: "\(targetMarginPercent) %")
                }
                Stepper(value: $growthCapPercent, in: 0...50) {
                    LabeledContent("Tope de crecimiento", value: "±\(growthCapPercent) %")
                }
                Picker("Base del FCF", selection: $fcfBase) {
                    ForEach(FCFBase.allCases, id: \.self) { base in
                        Text(base.label).tag(base.rawValue)
                    }
                }
                Button("Restablecer valores por defecto") {
                    AppSettings.resetValuationDefaults()
                    projectionYears = AppSettings.defaultProjectionYears
                    targetMarginPercent = AppSettings.defaultTargetMarginPercent
                    growthCapPercent = AppSettings.defaultGrowthCapPercent
                    fcfBase = AppSettings.defaultFCFBase
                }
            } header: {
                Text("Valores por defecto")
            } footer: {
                Text("Se aplican al abrir el formulario de parámetros; siempre puedes cambiarlos antes de calcular. El tope solo limita el crecimiento calculado automáticamente.")
            }

            Section("Datos") {
                NavigationLink {
                    DataGuideView()
                } label: {
                    Label("Cómo obtener los datos", systemImage: "book")
                }
                TemplateShareLink()
            }

            Section("Información") {
                NavigationLink {
                    LegalNoticeView(requiresAcceptance: false)
                } label: {
                    Label("Aviso legal", systemImage: "exclamationmark.shield")
                }
                NavigationLink {
                    MethodologyView()
                } label: {
                    Label("Acerca de la metodología", systemImage: "function")
                }
                LabeledContent("Versión", value: Self.versionText)
            }
        }
        .navigationTitle("Ajustes")
    }

    private static var versionText: String {
        let info = Bundle.main.infoDictionary
        let version = info?["CFBundleShortVersionString"] as? String ?? "—"
        let build = info?["CFBundleVersion"] as? String ?? "—"
        return String(localized: "\(version) (\(build)) · motor \(ValuationKit.engineVersion)")
    }
}

/// Aviso legal (RF-10). En el primer arranque requiere aceptación.
struct LegalNoticeView: View {
    let requiresAcceptance: Bool
    @AppStorage(AppSettings.Key.hasAcceptedLegalNotice) private var hasAccepted = false

    static let text: LocalizedStringResource = "Esta aplicación es una herramienta de cálculo educativa y no constituye asesoramiento financiero."

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 20) {
                Image(systemName: "exclamationmark.shield")
                    .font(.system(size: 48))
                    .foregroundStyle(Color.accentColor)
                    .accessibilityHidden(true)
                Text("Aviso legal")
                    .font(.largeTitle.bold())
                Text(Self.text)
                    .font(.title3)
                Text("Los resultados dependen por completo de los datos y las hipótesis que introduzcas. Comprueba siempre la información antes de tomar cualquier decisión de inversión.")
                    .foregroundStyle(.secondary)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(24)
        }
        .safeAreaInset(edge: .bottom) {
            if requiresAcceptance {
                Button {
                    hasAccepted = true
                } label: {
                    Text("Acepto")
                        .font(.headline)
                        .frame(maxWidth: .infinity)
                }
                .buttonStyle(.borderedProminent)
                .controlSize(.large)
                .padding(24)
            }
        }
        .navigationBarTitleDisplayMode(.inline)
    }
}

/// Resumen del modelo de cálculo (§5), con la nota metodológica sobre CAPM y WACC (§5.4).
struct MethodologyView: View {
    var body: some View {
        List {
            Section("Flujo de caja libre") {
                Text("FCF = flujo de caja operativo − CapEx. El histórico se expresa en moneda constante del último año aplicando la inflación de cada año.")
            }
            Section("Crecimiento") {
                Text("Se calcula el crecimiento real del FCF (CAGR) y se le suma la inflación esperada mediante la ecuación de Fisher: g = (1 + g real) × (1 + π) − 1. Si el CAGR no está definido, se usa la media de las tasas interanuales válidas. El crecimiento automático se limita al tope configurado en Ajustes.")
            }
            Section("Tasa de descuento") {
                Text("r = tipo libre de riesgo + β × prima de riesgo de mercado (CAPM).")
                Text("Nota: r es el coste del capital propio. En sentido estricto, el FCF calculado como OCF − CapEx es un flujo para la empresa y lo más ortodoxo sería descontarlo al WACC, que incluye el coste de la deuda y la estructura de capital. Por diseño, esta versión usa CAPM; el WACC queda como evolución futura.")
                    .foregroundStyle(.secondary)
            }
            Section("Valoración") {
                Text("Se proyecta el FCF con crecimiento constante durante los años elegidos y se descuenta al final de cada año. El valor terminal sigue el modelo de Gordon: FCF final × (1 + g∞) / (r − g∞), con g∞ ≤ r − 0,5 %.")
                Text("Valor de empresa = valor presente de los flujos + valor presente del valor terminal. Valor del equity = valor de empresa − deuda neta. Valor por acción = equity / acciones en circulación.")
            }
            Section("Margen de seguridad") {
                Text("Margen = (valor por acción − precio) / valor por acción. Infravalorada si el margen alcanza el objetivo, valor razonable si está entre 0 y el objetivo, y sobrevalorada si es negativo.")
            }
        }
        .navigationTitle("Metodología")
        .navigationBarTitleDisplayMode(.inline)
    }
}
