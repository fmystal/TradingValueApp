import Foundation
import ValuationKit

/// Apartado de la guía de datos (RF-11.3). Funciona sin conexión: todo el contenido está en la app.
struct GuideSection: Hashable {
    let title: LocalizedStringResource
    let body: LocalizedStringResource
}

/// Temas de la guía: uso de la plantilla y una sección por campo.
enum GuideTopic: String, CaseIterable, Identifiable, Hashable {
    // Plantilla
    case templateWorkflow
    case percentages
    case saveAsCSV
    case commonErrors
    // Datos generales
    case ticker
    case name
    case currency
    case unit
    case sharesOutstanding
    case netDebt
    case marketPrice
    // CAPM
    case riskFreeRate
    case beta
    case marketRiskPremium
    // Datos anuales
    case fiscalYear
    case operatingCashFlow
    case capitalExpenditure
    case inflation

    var id: String { rawValue }

    /// Grupos en el orden en que se muestran.
    static let groups: [(title: LocalizedStringResource, topics: [GuideTopic])] = [
        ("Cómo usar la plantilla", [.templateWorkflow, .percentages, .saveAsCSV, .commonErrors]),
        ("Datos generales", [.ticker, .name, .currency, .unit, .sharesOutstanding, .netDebt, .marketPrice]),
        ("Tasa de descuento (CAPM, opcional)", [.riskFreeRate, .beta, .marketRiskPremium]),
        ("Datos anuales", [.fiscalYear, .operatingCashFlow, .capitalExpenditure, .inflation]),
    ]

    /// Sección de la guía de un campo, para los botones ⓘ y "Ver en la guía" (RF-11.4, RF-11.5).
    init?(field: CompanyField) {
        switch field {
        case .formatVersion, .fiscalYears: self = .templateWorkflow
        case .ticker: self = .ticker
        case .name: self = .name
        case .currency: self = .currency
        case .unit: self = .unit
        case .sharesOutstanding: self = .sharesOutstanding
        case .netDebt: self = .netDebt
        case .marketPrice: self = .marketPrice
        case .riskFreeRate: self = .riskFreeRate
        case .beta: self = .beta
        case .marketRiskPremium: self = .marketRiskPremium
        case .year: self = .fiscalYear
        case .operatingCashFlow: self = .operatingCashFlow
        case .capitalExpenditure: self = .capitalExpenditure
        case .inflation: self = .inflation
        }
    }

    var title: LocalizedStringResource {
        switch self {
        case .templateWorkflow: "Descargar, rellenar e importar"
        case .percentages: "Cómo escribir porcentajes y números"
        case .saveAsCSV: "Guardar como CSV"
        case .commonErrors: "Errores frecuentes"
        case .ticker: "Ticker"
        case .name: "Nombre"
        case .currency: "Moneda"
        case .unit: "Escala"
        case .sharesOutstanding: "Acciones en circulación"
        case .netDebt: "Deuda neta"
        case .marketPrice: "Precio de mercado"
        case .riskFreeRate: "Tipo libre de riesgo"
        case .beta: "Beta"
        case .marketRiskPremium: "Prima de riesgo de mercado"
        case .fiscalYear: "Año fiscal"
        case .operatingCashFlow: "Flujo de caja operativo (OCF)"
        case .capitalExpenditure: "CapEx"
        case .inflation: "Inflación anual"
        }
    }

    var systemImage: String {
        switch self {
        case .templateWorkflow: "arrow.down.doc"
        case .percentages: "percent"
        case .saveAsCSV: "square.and.arrow.down"
        case .commonErrors: "exclamationmark.triangle"
        case .ticker: "tag"
        case .name: "textformat"
        case .currency: "eurosign.circle"
        case .unit: "ruler"
        case .sharesOutstanding: "chart.pie"
        case .netDebt: "banknote"
        case .marketPrice: "chart.line.uptrend.xyaxis"
        case .riskFreeRate: "building.columns"
        case .beta: "waveform.path.ecg"
        case .marketRiskPremium: "plus.forwardslash.minus"
        case .fiscalYear: "calendar"
        case .operatingCashFlow: "arrow.down.circle"
        case .capitalExpenditure: "hammer"
        case .inflation: "flame"
        }
    }

    /// Explicación breve para la ayuda del editor.
    var summary: LocalizedStringResource {
        switch self {
        case .templateWorkflow:
            "La plantilla es un fichero CSV con una empresa ficticia de ejemplo. Sustituye sus valores por los de tu empresa y vuelve a importarla."
        case .percentages:
            "Los porcentajes se escriben en %: 2,1 significa 2,1 %. No uses separadores de miles."
        case .saveAsCSV:
            "Después de editarla en Numbers, Excel o Google Sheets, guarda la plantilla en formato CSV."
        case .commonErrors:
            "CapEx en negativo, separadores de miles, escalas mezcladas o inflación en decimal son los fallos más habituales."
        case .ticker:
            "Código con el que cotiza la empresa en bolsa."
        case .name:
            "Nombre de la empresa, tal como quieras verlo en la app."
        case .currency:
            "Moneda en la que presenta sus cuentas, con su código de tres letras (EUR, USD…)."
        case .unit:
            "Unidades, miles o millones, tal como aparezcan las cifras en las cuentas anuales. Se aplica a todos los importes y a las acciones."
        case .sharesOutstanding:
            "Número de acciones del último informe, preferiblemente diluidas, en la misma escala que los importes."
        case .netDebt:
            "Deuda financiera a corto y largo plazo menos caja y equivalentes. Negativa si la empresa tiene más caja que deuda."
        case .marketPrice:
            "Cotización de una acción, en unidades monetarias. Es opcional: sin ella no se calcula el margen de seguridad."
        case .riskFreeRate:
            "Rentabilidad del bono soberano a 10 años de la moneda de la empresa, en %."
        case .beta:
            "Sensibilidad de la acción frente al mercado. 1 = se mueve igual que el mercado."
        case .marketRiskPremium:
            "Rentabilidad adicional que se exige al mercado de acciones sobre el activo sin riesgo, en %."
        case .fiscalYear:
            "Año en que termina el ejercicio fiscal. Hacen falta al menos 5 años y los 5 más recientes deben ser consecutivos."
        case .operatingCashFlow:
            "Flujos de efectivo de las actividades de explotación, del estado de flujos de efectivo."
        case .capitalExpenditure:
            "Pagos por inversiones en inmovilizado material e intangible. Siempre en positivo."
        case .inflation:
            "Variación media anual del IPC del país o zona de la moneda, en %."
        }
    }

    var sections: [GuideSection] {
        switch self {
        case .templateWorkflow:
            [
                GuideSection(title: "1. Descarga la plantilla", body: "En la pestaña Plantillas, toca «Descargar plantilla» y guárdala en Archivos o ábrela directamente en Numbers, Excel o Google Sheets."),
                GuideSection(title: "2. Sustituye los datos de ejemplo", body: "La plantilla trae una empresa ficticia con 10 años de datos válidos. Cambia los valores de la segunda columna en el bloque de datos generales y las cifras de la tabla anual. No cambies los nombres de la primera columna ni la fila de cabecera que empieza por «año»."),
                GuideSection(title: "3. Ajusta los años", body: "Puedes añadir o quitar filas de años. Necesitas al menos 5 años; los 5 más recientes deben ser consecutivos. Para usar el horizonte de 10 años, los 10 más recientes deben serlo también."),
                GuideSection(title: "4. Guarda como CSV", body: "Guarda el fichero en formato CSV (consulta «Guardar como CSV»)."),
                GuideSection(title: "5. Importa la plantilla", body: "En la pestaña Empresas, toca «+» › «Importar fichero» y elige el CSV. Si algo no es correcto, la app te indica la fila y el campo, con un enlace a esta guía."),
                GuideSection(title: "Filas de comentario", body: "Las filas que empiezan por # son comentarios y se ignoran. Las filas y las celdas vacías también se ignoran."),
            ]
        case .percentages:
            [
                GuideSection(title: "Porcentajes", body: "Escribe los porcentajes en %, igual que en la app: 2,1 significa 2,1 %. También se acepta 2,1% o 2,1 %. No escribas 0,021."),
                GuideSection(title: "Separador decimal", body: "Si las columnas se separan con punto y coma (;), usa coma decimal: 1250,5. Si se separan con coma (,), usa punto decimal: 1250.5. La app detecta el separador automáticamente."),
                GuideSection(title: "Sin separadores de miles", body: "Escribe 1250,5 y no 1.250,5. Si encuentra un separador de miles, la app rechaza el número y te propone cómo escribirlo."),
                GuideSection(title: "Negativos", body: "Usa el signo menos: −150 o -150. Solo la deuda neta, la beta, el tipo libre de riesgo, el flujo de caja operativo y la inflación pueden ser negativos."),
            ]
        case .saveAsCSV:
            [
                GuideSection(title: "Numbers", body: "Archivo › Exportar a › CSV. En las opciones avanzadas elige la codificación Unicode (UTF-8)."),
                GuideSection(title: "Excel", body: "Archivo › Guardar como y elige el formato «CSV UTF-8 (delimitado por comas)». Con la configuración regional en español, Excel separa las columnas con punto y coma, que es lo que espera la plantilla."),
                GuideSection(title: "Google Sheets", body: "Archivo › Descargar › Valores separados por comas (.csv)."),
                GuideSection(title: "Codificación", body: "La app lee UTF-8, con o sin BOM, y también Windows-1252 (el formato habitual de Excel para Windows), por lo que las tildes y la ñ se conservan."),
            ]
        case .commonErrors:
            [
                GuideSection(title: "CapEx en negativo", body: "En el estado de flujos de efectivo el CapEx aparece como salida (negativo). En la plantilla escríbelo en positivo. Si llega en negativo, la app toma su valor absoluto y te avisa."),
                GuideSection(title: "Separador de miles", body: "1.250,5 no es válido: escribe 1250,5."),
                GuideSection(title: "Mezclar escalas", body: "Todos los importes y las acciones en circulación deben estar en la misma escala (unidades, miles o millones). El precio de mercado va siempre en unidades monetarias."),
                GuideSection(title: "Inflación en decimal", body: "Escribe 2,1 para un 2,1 %, no 0,021. La inflación debe estar entre −1 % y 10 %."),
                GuideSection(title: "Años con huecos", body: "Los 5 años más recientes deben ser consecutivos. Un hueco en años anteriores solo impide usar el horizonte de 10 años."),
                GuideSection(title: "Claves modificadas", body: "No cambies los nombres de la primera columna (ticker, nombre, moneda…) ni la cabecera de la tabla anual. Las claves desconocidas se ignoran con un aviso."),
            ]
        case .ticker:
            [
                GuideSection(title: "Dónde encontrarlo", body: "En la web de la bolsa, de tu bróker o de cualquier portal financiero, junto al nombre de la empresa."),
                GuideSection(title: "Ejemplo", body: "ITX, SAN, AAPL."),
            ]
        case .name:
            [
                GuideSection(title: "Ejemplo", body: "Empresa de Ejemplo S.A. Si el nombre contiene punto y coma, la hoja de cálculo lo pondrá entre comillas automáticamente."),
            ]
        case .currency:
            [
                GuideSection(title: "Dónde encontrarla", body: "En la portada o en las notas de las cuentas anuales («cifras expresadas en millones de euros»)."),
                GuideSection(title: "Formato", body: "Código ISO 4217 de tres letras."),
                GuideSection(title: "Ejemplo", body: "EUR, USD, GBP."),
            ]
        case .unit:
            [
                GuideSection(title: "Valores admitidos", body: "unidades, miles o millones (también units, thousands o millions)."),
                GuideSection(title: "Importante", body: "La escala se aplica a todos los importes (flujo de caja operativo, CapEx y deuda neta) y también a las acciones en circulación. Así, el valor por acción resultante es directamente comparable con el precio de mercado."),
                GuideSection(title: "Ejemplo", body: "Si las cuentas dicen «en millones de euros», escribe millones y expresa también las acciones en millones."),
            ]
        case .sharesOutstanding:
            [
                GuideSection(title: "Dónde encontrarlas", body: "En la cuenta de resultados, junto al beneficio por acción («número medio ponderado de acciones diluidas»), o en la información para accionistas del último informe."),
                GuideSection(title: "Formato", body: "Número mayor que 0, en la misma escala que los importes."),
                GuideSection(title: "Ejemplo", body: "1250,5 (millones de acciones)."),
            ]
        case .netDebt:
            [
                GuideSection(title: "Cómo calcularla", body: "Deuda financiera a corto plazo + deuda financiera a largo plazo − caja y equivalentes. Todos los datos están en el balance."),
                GuideSection(title: "Signo", body: "Negativa si la empresa tiene más caja que deuda (caja neta)."),
                GuideSection(title: "Ejemplo", body: "3200 o −1200."),
            ]
        case .marketPrice:
            [
                GuideSection(title: "Dónde encontrarlo", body: "Cotización actual en la web de la bolsa o de tu bróker."),
                GuideSection(title: "Formato", body: "Por acción y en unidades monetarias: no le afecta la escala. Es opcional y se puede cambiar al valorar."),
                GuideSection(title: "Ejemplo", body: "14,53."),
            ]
        case .riskFreeRate:
            [
                GuideSection(title: "Dónde encontrarlo", body: "Rentabilidad del bono a 10 años del Estado en la moneda de la empresa: por ejemplo, el bono español o el alemán para el euro, o el bono del Tesoro de EE. UU. para el dólar. Aparece en los portales financieros y en las webs de los bancos centrales."),
                GuideSection(title: "Formato", body: "En %, entre −2 % y 20 %."),
                GuideSection(title: "Ejemplo", body: "3,2."),
            ]
        case .beta:
            [
                GuideSection(title: "Dónde encontrarla", body: "En los portales financieros, en la ficha de la acción. Puede variar según el periodo y el índice de referencia usados."),
                GuideSection(title: "Formato", body: "Número entre −1 y 5. Una beta negativa es poco habitual y la app te avisará."),
                GuideSection(title: "Ejemplo", body: "1,15."),
            ]
        case .marketRiskPremium:
            [
                GuideSection(title: "Dónde encontrarla", body: "En publicaciones de referencia que la estiman cada año, como las bases de datos del profesor Aswath Damodaran o las encuestas del profesor Pablo Fernández (IESE)."),
                GuideSection(title: "Formato", body: "En %, entre 0 % y 15 %."),
                GuideSection(title: "Ejemplo", body: "5,5."),
            ]
        case .fiscalYear:
            [
                GuideSection(title: "Qué año escribir", body: "El año en que termina el ejercicio. Si el ejercicio va de julio de 2024 a junio de 2025, escribe 2025."),
                GuideSection(title: "Cuántos años", body: "Al menos 5, con los 5 más recientes consecutivos. Con 10 consecutivos podrás usar el horizonte de 10 años."),
            ]
        case .operatingCashFlow:
            [
                GuideSection(title: "Dónde encontrarlo", body: "En el estado de flujos de efectivo: «Flujos de efectivo de las actividades de explotación» (en inglés, Net cash provided by operating activities)."),
                GuideSection(title: "Formato", body: "En la escala elegida. Puede ser negativo."),
                GuideSection(title: "Ejemplo", body: "5200."),
            ]
        case .capitalExpenditure:
            [
                GuideSection(title: "Dónde encontrarlo", body: "En el estado de flujos de efectivo, dentro de las actividades de inversión: «Pagos por inversiones en inmovilizado material e intangible» (en inglés, Purchases of property and equipment)."),
                GuideSection(title: "Formato", body: "Siempre en positivo y en la escala elegida. La app calcula el flujo de caja libre como OCF − CapEx."),
                GuideSection(title: "Ejemplo", body: "1500."),
            ]
        case .inflation:
            [
                GuideSection(title: "Dónde encontrarla", body: "Variación media anual del IPC del país o zona de la moneda: INE en España, Eurostat (IPCA) en la zona euro o BLS (CPI-U) en EE. UU."),
                GuideSection(title: "Formato", body: "En %, entre −1 % y 10 %. Usa la media anual, no la variación de diciembre a diciembre."),
                GuideSection(title: "Ejemplo", body: "2,1."),
            ]
        }
    }
}
