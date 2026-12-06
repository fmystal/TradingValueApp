# Trading Value App — Especificación de Requisitos

| Campo | Valor |
|---|---|
| Nombre de la app y del proyecto | **Trading Value App** |
| Versión del documento | 1.6 |
| Fecha | 06/12/2026 |
| Plataforma | iOS — **solo iPhone** |
| Modelo de negocio | **Gratuita** (sin compras in-app ni publicidad) |
| Estado | Requisitos cerrados — listo para implementación |

### Historial de cambios
| Versión | Cambios |
|---|---|
| 1.0 | Borrador inicial. |
| 1.1 | Solo iPhone. Inflación obligatoria por año. El FCF se calcula siempre a partir de OCF − CapEx. Tasa de descuento calculada mediante CAPM (tipo libre de riesgo, beta y prima de mercado), con todos los componentes solicitados al usuario. Modelo de crecimiento de una sola etapa + valor terminal. App gratuita. |
| 1.2 | iOS 18 como versión mínima. Solo en español. Creación y edición manual de empresas incluidas en el MVP. Inflación esperada calculada automáticamente (editable opcionalmente). Todas las preguntas abiertas resueltas. |
| 1.3 | Revisión de coherencia: rango de inflación unificado (−5 % – 50 %); regla única g_∞ ≤ r − 0,5 % y r > 0; celdas no calculables en la matriz de sensibilidad; bloqueo del cálculo con FCF base ≤ 0; regla determinista cuando el CAGR no está definido; margen de seguridad oculto si el valor por acción es ≤ 0; umbrales de valoración definidos; acciones en la misma escala que los importes; Fisher en todos los sitios; tope de crecimiento simétrico solo para el g automático; huecos entre años; identidad de empresas y conflictos de importación; análisis guardados al borrar empresas y al reabrirlos; porcentajes en la UI; notación g_∞; descuento al final de cada año; lista de valores por defecto configurables; escape en la cabecera CSV; notas sobre el SDK, la concurrencia y la App Store. |
| 1.4 | Rango de inflación (anual histórica y esperada) restringido a **−1 % – 10 %**. |
| 1.5 | Nuevo RF-11: plantilla CSV descargable, guía de datos en la app, ayuda en cada campo del editor y enlaces a la guía desde los errores. Nuevo formato CSV pensado para hojas de cálculo (§6.2): claves en español, porcentajes en %, detección automática del separador y de la codificación, y comentarios. El JSON queda como formato técnico. |
| 1.6 | Nombre definitivo de la app y del proyecto: **Trading Value App** (antes "Trending Value"). Se actualizan el target, la plantilla, el UTType y la Fase 0. |

---

## 1. Objetivo

Aplicación nativa para iPhone que calcula el **valor intrínseco por acción** de una empresa cotizada mediante un modelo de **Descuento de Flujos de Caja (DCF)**, a partir de:

- Un histórico de **flujo de caja operativo** y **CapEx** de **5 o 10 años**, a partir del cual la app calcula el flujo de caja libre.
- La **inflación de cada año** del histórico.
- Una **tasa de descuento calculada con CAPM** a partir del tipo libre de riesgo, la beta y la prima de mercado.

La app funciona **100 % offline**: los datos se cargan desde ficheros incluidos en la app o importados por el usuario. No se consulta ninguna API ni ningún proveedor externo.

## 2. Alcance

### 2.1 Incluido (MVP)
- Carga de datos de empresas desde ficheros CSV (plantilla de la app, para el usuario) y JSON (formato técnico).
- Creación y edición manual de empresas desde la app.
- Plantilla CSV descargable y guía para obtener y rellenar los datos.
- Cálculo del FCF anual (OCF − CapEx).
- Selección del horizonte histórico (5 o 10 años).
- Ajuste del histórico por inflación (valores reales).
- Cálculo de la tasa de descuento mediante CAPM.
- DCF de **una etapa** (crecimiento constante) + valor terminal (modelo de Gordon).
- Resultado: valor intrínseco por acción, margen de seguridad y comparación con el precio de mercado.
- Análisis de sensibilidad (tabla de tasa de descuento × crecimiento terminal).
- Gráficos del histórico y de la proyección.
- Persistencia local de los análisis guardados.

### 2.2 Excluido
- Conexión a internet, cotizaciones en tiempo real y APIs financieras.
- Soporte para iPad y Mac.
- Idiomas distintos del español.
- Cuentas de usuario, sincronización y backend.
- Compras in-app, suscripciones y publicidad.
- Modelos de crecimiento en dos o más etapas.
- Cálculo de WACC con coste de la deuda (evolución futura, ver §5.4).
- Otros modelos de valoración (múltiplos, DDM, Graham…).

## 3. Glosario

| Término | Definición |
|---|---|
| **OCF** | Operating Cash Flow: flujo de caja operativo. |
| **CapEx** | Capital Expenditure: inversiones en activos fijos. |
| **FCF** | Free Cash Flow = OCF − CapEx. |
| **CAGR** | Tasa de crecimiento anual compuesta. |
| **CAPM** | Capital Asset Pricing Model. |
| **R_f** | Tipo libre de riesgo (p. ej., bono soberano a 10 años). |
| **β** | Beta de la acción frente al mercado. |
| **PRM** | Prima de riesgo de mercado (rentabilidad del mercado − R_f). |
| **r** | Tasa de descuento resultante (coste del capital propio). |
| **B** | Año base: el año fiscal más reciente del horizonte seleccionado. |
| **π_t** | Inflación del año t (histórica). |
| **π_e** | Inflación esperada para la proyección. |
| **g** | Tasa de crecimiento constante de los FCF durante la proyección. |
| **g_∞** | Tasa de crecimiento perpetuo (valor terminal). |
| **H** | Número de años de proyección. |
| **TV** | Valor terminal. |
| **Deuda neta** | Deuda financiera − Caja y equivalentes. |
| **Margen de seguridad** | (Valor intrínseco − Precio) / Valor intrínseco. |
| **Tope de crecimiento** | Límite absoluto aplicado al g calculado automáticamente (por defecto 15 %). |

---

## 4. Requisitos funcionales

### RF-01 Gestión de datos de empresas
- **RF-01.1** La app incluye en el bundle uno o varios ficheros de ejemplo (`companies.json`).
- **RF-01.2** El usuario puede importar ficheros `.json` o `.csv` desde la app Archivos (`fileImporter`). El CSV sigue el formato de la plantilla de la app (§6.2, RF-11.1).
- **RF-01.3** Se valida el fichero (§6.3). Si hay errores, se muestra un mensaje claro que indica el campo, el año y, en CSV, el número de fila afectados, con un enlace a la guía de datos (RF-11.5).
- **RF-01.4** La app lista las empresas disponibles (nombre y ticker) con búsqueda.
- **RF-01.5** El usuario puede eliminar empresas importadas o creadas manualmente. Las del bundle no se pueden eliminar. Al eliminar una empresa, **sus análisis guardados se conservan** (usan su instantánea, RF-01.6.6) y en el historial se marcan como "(empresa eliminada)".
- **RF-01.6** **Creación y edición manual de empresas** (incluido en el MVP):
  - **RF-01.6.1** Formulario "Nueva empresa" con los datos generales: ticker, nombre, moneda (selector ISO 4217), escala (`unidades` / `miles` / `millones`), acciones en circulación, deuda neta y precio de mercado (opcional).
  - **RF-01.6.2** Datos CAPM opcionales para precargar (R_f, β, PRM), con las mismas reglas que RF-03.1.
  - **RF-01.6.3** Tabla editable de años fiscales con OCF, CapEx e inflación por año. Se puede añadir un año (propone automáticamente el siguiente al último) y eliminar años con swipe. El FCF se muestra calculado en cada fila (solo lectura).
  - **RF-01.6.4** Se aplican las mismas reglas de validación que en la importación (§6.3), con validación en línea campo a campo. No se puede guardar una empresa que incumpla una regla de tipo **error**. Las reglas de tipo **aviso** se muestran, pero permiten guardar.
  - **RF-01.6.5** Las empresas importadas y las creadas manualmente se pueden editar. Las del bundle son de solo lectura, pero se pueden **duplicar** para editar la copia. La copia conserva el ticker, recibe el nombre "‹nombre› (copia)" y su origen pasa a ser *manual*.
  - **RF-01.6.6** Si se edita una empresa con análisis guardados, estos conservan una instantánea de los datos usados en su momento, para que el historial no cambie.
  - **RF-01.6.7** Si hay cambios sin guardar, al salir del formulario se pide confirmación para descartarlos.
  - **RF-01.6.8** (Opcional) Exportar una empresa a JSON (formato §6.1) mediante `ShareLink`.
- **RF-01.7** **Identidad y conflictos**:
  - **RF-01.7.1** Cada empresa se identifica internamente con un UUID. El ticker **no** es una clave única dentro de la app; solo debe ser único dentro de un mismo fichero.
  - **RF-01.7.2** Si al importar llega un ticker que ya existe en la app, se muestra un diálogo con las opciones **Reemplazar** (solo si la empresa existente es importada o manual), **Conservar ambas** y **Cancelar**. "Reemplazar" sustituye los datos y mantiene intactos los análisis guardados gracias a sus instantáneas. Si el conflicto es con una empresa del bundle, solo se ofrecen "Conservar ambas" y "Cancelar".
  - **RF-01.7.3** Si una lista contiene varias empresas con el mismo ticker, se distinguen por su origen (ejemplo/importada/manual) y por su nombre.

### RF-02 Selección del histórico
- **RF-02.1** El usuario elige un horizonte histórico de **5 o 10 años**.
- **RF-02.2** El horizonte de N años solo se habilita si existen **los N años más recientes y son consecutivos**. Si no, se deshabilita esa opción y se indica el motivo ("Faltan años" o "Hay un hueco en el año XXXX").
- **RF-02.3** Siempre se usan los **N años más recientes**.
- **RF-02.4** La pantalla de detalle muestra, por año, la siguiente tabla: OCF, CapEx, **FCF calculado**, inflación y **FCF real**.

### RF-03 Parámetros de valoración

#### RF-03.1 Datos obligatorios para la tasa de descuento (CAPM)
La app **debe solicitar al usuario los tres componentes**. Sin ellos no se puede calcular:

| Parámetro | Obligatorio | Rango válido | Ayuda contextual |
|---|---|---|---|
| Tipo libre de riesgo (R_f) | **Sí** | −2 % – 20 % | "Rentabilidad del bono soberano a 10 años de la moneda de la empresa." |
| Beta (β) | **Sí** | −1,0 – 5,0 | "Sensibilidad de la acción frente al mercado. 1 = igual que el mercado." |
| Prima de riesgo de mercado (PRM) | **Sí** | 0 % – 15 % | "Rentabilidad adicional exigida al mercado sobre el activo sin riesgo." |

- Si el fichero incluye estos valores (opcional, §6.1), los campos se **precargan**, pero el usuario debe verlos y puede modificarlos.
- Si el fichero no los incluye, los campos aparecen **vacíos**, sin valores por defecto ocultos, y el botón de cálculo se mantiene deshabilitado hasta completarlos.
- La tasa resultante **r** se muestra en tiempo real junto a los campos.
- **r debe ser > 0**. Si r ≤ 0, el campo se marca en rojo y el cálculo se bloquea.
- Si la beta es negativa, se muestra un aviso (no bloquea el cálculo).

#### RF-03.2 Resto de parámetros

| Parámetro | Por defecto | Rango válido |
|---|---|---|
| Años de proyección (H) | 10 (configurable en Ajustes) | 5 – 10 |
| Inflación esperada (π_e) | **Calculada automáticamente**: media de la inflación del histórico seleccionado (5 o 10 años) | −1 % – 10 % |
| Crecimiento constante (g) | Automático: (1 + CAGR real) × (1 + π_e) − 1 (Fisher, §5.3) | −50 % – 50 %. El g automático se limita a **[−tope, +tope]** (tope configurable, por defecto 15 %) |
| Crecimiento terminal (g_∞) | min(π_e, r − 0,5 %) | −5 % – (r − 0,5 %) |
| Base del FCF | Último año (configurable en Ajustes) | Último año / Media de los 3 últimos años |
| Precio de mercado | Del fichero (opcional) | > 0 |
| Margen de seguridad objetivo | 25 % (configurable en Ajustes) | 0 % – 90 % |

- **RF-03.2.1** La inflación esperada **no requiere introducción por parte del usuario**: se calcula y se muestra con la etiqueta "Calculada". El usuario puede sobrescribirla de forma opcional y volver al valor calculado con un botón "Restablecer". Se recalcula al cambiar el horizonte (5/10 años).
- **RF-03.2.2** Valores por defecto configurables en Ajustes: **años de proyección**, **margen de seguridad objetivo**, **tope de crecimiento** y **base del FCF**.
- **RF-03.2.3** El valor por defecto de g_∞ se fija en cuanto r está disponible. Si π_e > r − 0,5 %, g_∞ se recorta a r − 0,5 % y se muestra un aviso.
- **RF-03.3** El usuario puede elegir entre el g calculado automáticamente o un g introducido manualmente. Al g manual no se le aplica el tope, pero se muestra un aviso si lo supera.
- **RF-03.4** Validación obligatoria: **g_∞ ≤ r − 0,5 %**. Si no se cumple, el campo se marca en rojo, se muestra un aviso y se bloquea el cálculo.
- **RF-03.5** **Formato de entrada**: en la UI los porcentajes se introducen y se muestran en % (escribir "4,2" significa 4,2 %), con el separador decimal del locale. La beta se introduce como número. En el CSV (plantilla) los porcentajes también van en % (§6.2). En el JSON van en decimal (0.042).

### RF-04 Motor de cálculo
Se implementan las fórmulas del §5. El motor es una capa de dominio pura, sin dependencias de UI, y es determinista. Expone un número de versión (`engineVersion`) que se incrementa cuando cambia cualquier fórmula o regla de cálculo.

### RF-05 Resultados
- **RF-05.1** Se muestra el valor intrínseco por acción, el valor de empresa (EV), el valor del equity, la tasa de descuento (r) con su desglose CAPM y el peso del valor terminal sobre el EV (%).
- **RF-05.2** Si hay precio de mercado **y el valor por acción es > 0**, se muestra el margen de seguridad, el precio de compra objetivo y una etiqueta de valoración (§5.8.1). Si el valor por acción es ≤ 0, estos tres elementos se ocultan.
- **RF-05.3** Desglose año a año: FCF proyectado, factor de descuento y valor presente.
- **RF-05.4** Si el valor terminal supera el 75 % del EV, se muestra una advertencia.
- **RF-05.5** Si el equity es ≤ 0, se muestra el resultado con el aviso "Valor intrínseco negativo o nulo".

### RF-06 Análisis de sensibilidad
- **RF-06.1** Matriz de 5×5 con el valor por acción variando r (±2 puntos, en pasos de 1) y g_∞ (±1 punto, en pasos de 0,5). El resto de parámetros (incluido g) se mantienen fijos. La celda central corresponde al caso base y se resalta.
- **RF-06.2** Una celda es **no calculable** si su r ≤ 0 o si su g_∞ > r − 0,5 %. Estas celdas muestran "—" y tienen la etiqueta de accesibilidad "No calculable".
- **RF-06.3** Si hay precio de mercado, las celdas calculables se colorean con los mismos criterios que la etiqueta de valoración (§5.8.1): verde = Infravalorada, ámbar = Valor razonable, rojo = Sobrevalorada. El color se acompaña de un símbolo para no depender solo del color (RNF-03). Sin precio de mercado, las celdas no se colorean.

### RF-07 Visualización
- **RF-07.1** Gráfico (Swift Charts) de los FCF históricos y los proyectados, diferenciados visualmente.
- **RF-07.2** Gráfico comparativo del FCF nominal frente al FCF real (ajustado por inflación) del histórico.

### RF-08 Persistencia
- **RF-08.1** El usuario puede guardar un análisis: instantánea de la empresa, parámetros (incluidos R_f, β y PRM), resultado, fecha y `engineVersion`.
- **RF-08.2** Historial de análisis guardados, con opción de reabrirlos o eliminarlos.
- **RF-08.3** Los datos se guardan solo en el dispositivo (SwiftData).
- **RF-08.4** Al reabrir un análisis se muestra **exactamente el resultado guardado**, sin recalcular. Si su `engineVersion` es distinta de la actual, se muestra el aviso "Calculado con una versión anterior del motor" y un botón "Recalcular con la versión actual", que genera un **análisis nuevo** sin modificar el original.

### RF-09 Exportación (opcional)
- **RF-09.1** Exportar el resultado como PDF o texto mediante `ShareLink`.

### RF-10 Aviso legal
- **RF-10.1** En el primer arranque y en Ajustes se muestra este aviso: *"Esta aplicación es una herramienta de cálculo educativa y no constituye asesoramiento financiero."* El primer arranque requiere aceptación.

### RF-11 Plantilla y ayuda para introducir datos
- **RF-11.1 Plantilla descargable.** La opción "Descargar plantilla CSV", disponible en el menú "+" de la lista de empresas, en el estado vacío de la lista y en Ajustes, exporta `plantilla_trading_value.csv` mediante `ShareLink` o `fileExporter`. Así se puede guardar en Archivos o abrir en Numbers, Excel o Google Sheets.
  - La plantilla sigue el formato de §6.2, con separador `;`, coma decimal y UTF-8 con BOM, para que se abra correctamente en hojas de cálculo configuradas en español.
  - Viene rellenada con una **empresa ficticia de ejemplo** y 10 años de datos válidos, para que el usuario solo tenga que sobrescribir los valores. Incluye dos filas de comentario (`#`) que remiten a la guía de la app.
  - La plantilla se importa sin errores tal cual se descarga (prueba de ida y vuelta, §11).
- **RF-11.2 Formato CSV pensado para hojas de cálculo** (§6.2): claves y cabeceras en español, datos generales en filas `clave;valor`, porcentajes en % (igual que en la UI) y detección automática del separador, el separador decimal y la codificación.
- **RF-11.3 Guía de datos dentro de la app.** Una pantalla "Cómo obtener los datos", que se abre desde el editor, desde Importar y desde Ajustes, y funciona sin conexión. Contiene:
  - **Una sección por campo** con qué es, dónde encontrarlo, en qué signo y escala va, y un ejemplo:
    - **OCF**: estado de flujos de efectivo, "Flujos de efectivo de las actividades de explotación" (en inglés, *Net cash provided by operating activities*).
    - **CapEx**: estado de flujos de efectivo, "Pagos por inversiones en inmovilizado material e intangible" (*Purchases of property and equipment*). Siempre en positivo.
    - **Acciones en circulación**: número de acciones del último informe, preferiblemente diluidas, en la misma escala que los importes.
    - **Deuda neta**: deuda financiera a corto y largo plazo menos caja y equivalentes. Negativa si la empresa tiene más caja que deuda.
    - **Escala**: unidades, miles o millones, tal como aparezcan las cifras en las cuentas anuales. Se aplica a todos los importes y a las acciones.
    - **Inflación anual**: variación **media anual** del IPC del país o zona de la moneda (p. ej., INE en España, Eurostat (IPCA) en la zona euro, BLS (CPI-U) en EE. UU.), en %.
    - **Año fiscal**: el año en que **termina** el ejercicio.
    - **Precio de mercado, R_f, β y PRM**: qué representan y fuentes habituales (cotización, rentabilidad del bono a 10 años, portales financieros y publicaciones de referencia sobre la prima de riesgo).
  - **Formato del fichero**: cómo descargar, rellenar y volver a importar la plantilla, cómo escribir los porcentajes y cómo guardar el CSV desde Numbers y Excel.
  - **Errores frecuentes**: CapEx en negativo, separador de miles, mezclar escalas o meter la inflación en decimal (0,021 en lugar de 2,1).
- **RF-11.4 Ayuda en cada campo del editor.** Todos los campos del editor de empresas (RF-01.6), y no solo los CAPM, tienen un botón ⓘ con una explicación breve y un enlace "Más información" a su sección de la guía.
- **RF-11.5 Errores enlazados a la guía.** Cada error o aviso de importación y de validación del editor incluye un botón "Ver en la guía" que abre la sección del campo afectado.
- **RF-11.6 Estado vacío.** Si no hay empresas importadas ni manuales, la lista muestra un mensaje con tres acciones: *Nueva empresa*, *Descargar plantilla* e *Importar fichero*.

---

## 5. Especificación del modelo de cálculo

### 5.0 Convenciones
- **Descuento al final de cada año** (sin *mid-year convention*).
- El año de proyección t = 1 corresponde al año fiscal B + 1. La valoración se refiere al cierre del año B.
- Todos los importes (OCF, CapEx, deuda neta) y las acciones en circulación están en la misma escala (`unit`), por lo que el valor por acción resultante está en unidades monetarias y es directamente comparable con el precio de mercado.

### 5.1 Flujo de caja libre
El fichero aporta siempre OCF y CapEx por separado. La app calcula:

```
FCF_t = OCF_t − CapEx_t
```

CapEx se expresa en valor positivo en el fichero. Si llega negativo (convención contable), se toma su valor absoluto y se avisa al usuario.

### 5.2 Ajuste del histórico por inflación (FCF real)
Con año base B (el más reciente del horizonte), todos los valores se expresan en moneda constante del año B:

```
FCF_real_t = FCF_t × Π_{k=t+1..B} (1 + π_k)
```

(Se capitaliza cada año hacia el poder adquisitivo de B; el año B no se modifica).

### 5.3 Crecimiento histórico (CAGR real) y crecimiento proyectado
Con N años (inicial = B − N + 1):

```
g_real = (FCF_real_B / FCF_real_inicial)^(1/(N−1)) − 1
g      = (1 + g_real) × (1 + π_e) − 1        (crecimiento nominal, Fisher)
```

Así el crecimiento histórico se separa de la inflación pasada, y en la proyección se reincorpora la inflación esperada.

**Casos límite** (obligatorio gestionarlos, en este orden):
1. Si FCF_real_inicial ≤ 0 o FCF_real_B ≤ 0, el CAGR no está definido. Se informa al usuario y se aplica la regla alternativa:
   - Una **tasa interanual** `(FCF_real_t / FCF_real_{t−1}) − 1` es **válida** si FCF_real_{t−1} > 0 y FCF_real_t > 0.
   - Si hay **al menos 2 tasas válidas**, g_real = **media aritmética** de las tasas válidas, y después se aplica Fisher como en el caso normal.
   - Si hay menos de 2, no hay g automático: se **exige g manual** y el cálculo se bloquea hasta introducirlo.
2. **Tope**: al g nominal automático resultante se le aplica g ∈ [−tope, +tope] (por defecto ±15 %). Si se recorta, se avisa al usuario.

### 5.3.1 Inflación esperada
```
π_e = (Σ_{t ∈ horizonte} π_t) / N
```
Media aritmética de la inflación de los N años seleccionados. Se usa salvo que el usuario la sobrescriba (RF-03.2.1). Como cada π_t está en [−1 %, 10 %] (§6.3), π_e calculada siempre cae dentro de su rango válido.

### 5.4 Tasa de descuento (CAPM)
```
r = R_f + β × PRM        (requisito: r > 0)
```

- r es una tasa **nominal**, coherente con R_f nominal.
- La tasa real se muestra a título informativo: `r_real = (1 + r) / (1 + π_e) − 1`.
- **Nota metodológica**: r es el coste del capital propio. En sentido estricto, el FCF calculado como OCF − CapEx es un flujo para la empresa, y lo más ortodoxo sería descontarlo al WACC. Por decisión de diseño, el MVP usa CAPM. El WACC (añadiendo coste de la deuda y estructura de capital) queda como evolución futura. Esta nota aparecerá en la pantalla "Acerca de la metodología".

### 5.5 Proyección (una etapa, crecimiento constante)
FCF base = último FCF histórico (o la media de los 3 últimos años, si el usuario lo elige: **normalización**).

```
FCF_t = FCF_base × (1 + g)^t        t = 1..H
```

**Si FCF_base ≤ 0, se bloquea el cálculo** con el mensaje "El FCF base es negativo o nulo; el modelo DCF no es aplicable". Si con la otra opción de base el FCF es positivo, se sugiere cambiarla.

### 5.6 Valor presente
```
VP_FCF = Σ_{t=1..H} FCF_t / (1 + r)^t
```

### 5.7 Valor terminal (Gordon)
```
TV    = FCF_H × (1 + g_∞) / (r − g_∞)        (requisito: g_∞ ≤ r − 0,5 %)
VP_TV = TV / (1 + r)^H
```

### 5.8 Valor intrínseco
```
EV               = VP_FCF + VP_TV
Equity           = EV − Deuda neta
Valor/acción     = Equity / Acciones en circulación
Margen seguridad = (Valor/acción − Precio) / Valor/acción      (solo si Valor/acción > 0)
Precio compra    = Valor/acción × (1 − Margen objetivo)         (solo si Valor/acción > 0)
```

### 5.8.1 Etiqueta de valoración
Solo se calcula si hay precio de mercado y Valor/acción > 0:

| Condición | Etiqueta | Color en la matriz |
|---|---|---|
| Margen ≥ margen objetivo | **Infravalorada** | Verde |
| 0 ≤ margen < margen objetivo | **Valor razonable** | Ámbar |
| Margen < 0 | **Sobrevalorada** | Rojo |

### 5.9 Precisión numérica
- Los cálculos monetarios se hacen con `Decimal`. Las potencias fraccionarias (CAGR) se calculan con `Double` y se convierten.
- Redondeo de presentación: 2 decimales en importes y 1 decimal en porcentajes.
- Formato con `FormatStyle` según el locale (`.currency(code:)`, `.percent`).

### 5.10 Caso de prueba de referencia
Se incluirá en los tests un caso con resultado calculado a mano (por ejemplo, en una hoja de cálculo) con una tolerancia de ±0,01 por acción, usando las convenciones de §5.0.

---

## 6. Formato de datos

### 6.1 Formato técnico: JSON
Se usa para las empresas de ejemplo del bundle y para exportar e importar empresas entre dispositivos (RF-01.6.8). No está pensado para rellenarse a mano: para eso existe la plantilla CSV (§6.2). Los porcentajes van en decimal.

```json
{
  "schemaVersion": 1,
  "companies": [
    {
      "ticker": "ACME",
      "name": "Acme Corp",
      "currency": "USD",
      "unit": "millions",
      "sharesOutstanding": 1250.5,
      "netDebt": 3200.0,
      "marketPrice": 145.30,
      "capm": {
        "riskFreeRate": 0.042,
        "beta": 1.15,
        "marketRiskPremium": 0.055
      },
      "fiscalYears": [
        { "year": 2016, "operatingCashFlow": 5200, "capitalExpenditure": 1500, "inflation": 0.013 },
        { "year": 2017, "operatingCashFlow": 5550, "capitalExpenditure": 1620, "inflation": 0.021 }
      ]
    }
  ]
}
```

| Campo | Tipo | Obligatorio | Notas |
|---|---|---|---|
| `schemaVersion` | Int | Sí | Permite migraciones futuras. |
| `ticker` | String | Sí | Único por fichero (ver RF-01.7 para conflictos con la app). |
| `name` | String | Sí | |
| `currency` | String ISO 4217 | Sí | |
| `unit` | `units`/`thousands`/`millions` | Sí | Escala común de todos los importes **y** de las acciones en circulación. |
| `sharesOutstanding` | Number | Sí | En la misma escala que `unit`. |
| `netDebt` | Number | Sí | En la misma escala que `unit`. Negativo si es caja neta. |
| `marketPrice` | Number | No | Por acción, en unidades monetarias (no le afecta `unit`). |
| `capm` | Object | No | Solo para precargar el formulario. El usuario siempre debe confirmar los valores. |
| `capm.riskFreeRate` | Number (decimal) | No | 0.042 = 4,2 %. |
| `capm.beta` | Number | No | |
| `capm.marketRiskPremium` | Number (decimal) | No | |
| `fiscalYears[]` | Array | Sí | ≥ 5 elementos. |
| `year` | Int | Sí | Años sin duplicados. |
| `operatingCashFlow` | Number | **Sí** | |
| `capitalExpenditure` | Number | **Sí** | En positivo. |
| `inflation` | Number (decimal) | **Sí** | Inflación de ese año, en [−0,01; 0,10]. |

### 6.2 Formato para hojas de cálculo: CSV (plantilla)
Es el formato de la plantilla que proporciona la app (RF-11.1), pensado para rellenarse en Numbers, Excel o Google Sheets. Contiene una empresa por fichero.

```
# Plantilla Trading Value App. Sustituye los valores de ejemplo por los de tu empresa.
# Instrucciones completas en la app: Ajustes > Cómo obtener los datos.
version;1
ticker;EJEMPLO
nombre;Empresa de Ejemplo S.A.
moneda;EUR
escala;millones
acciones_en_circulacion;1250,5
deuda_neta;3200
precio_mercado;14,53
tipo_libre_riesgo_%;3,2
beta;1,15
prima_riesgo_mercado_%;5,5

año;flujo_caja_operativo;capex;inflacion_%
2016;5200;1500;-0,2
2017;5550;1620;2,0
2018;5810;1700;1,7
```
(La plantilla real incluye 10 años).

| Clave / columna | Obligatorio | Formato | Equivalente JSON |
|---|---|---|---|
| `version` | Sí | Entero (1) | `schemaVersion` |
| `ticker` | Sí | Texto | `ticker` |
| `nombre` | Sí | Texto | `name` |
| `moneda` | Sí | ISO 4217 (EUR, USD…) | `currency` |
| `escala` | Sí | `unidades` / `miles` / `millones` | `unit` |
| `acciones_en_circulacion` | Sí | Número > 0, en la escala | `sharesOutstanding` |
| `deuda_neta` | Sí | Número, en la escala; negativo si es caja neta | `netDebt` |
| `precio_mercado` | No | Número, por acción y en unidades monetarias | `marketPrice` |
| `tipo_libre_riesgo_%` | No | % (3,2 = 3,2 %) | `capm.riskFreeRate` |
| `beta` | No | Número | `capm.beta` |
| `prima_riesgo_mercado_%` | No | % | `capm.marketRiskPremium` |
| `año` | Sí | Año en que termina el ejercicio fiscal | `year` |
| `flujo_caja_operativo` | Sí | Número, en la escala | `operatingCashFlow` |
| `capex` | Sí | Número positivo, en la escala | `capitalExpenditure` |
| `inflacion_%` | Sí | % (2,1 = 2,1 %), en [−1; 10] | `inflation` |

**Reglas de lectura:**
- **Estructura**: primero va el bloque de datos generales (filas `clave;valor`) y después la tabla anual, que empieza en la fila cuya primera celda es `año`.
- **Filas y celdas ignoradas**: las filas vacías, las celdas vacías al final de una fila (las hojas de cálculo suelen añadirlas) y las filas cuya primera celda empieza por `#` (comentarios).
- **Claves**: no se distinguen mayúsculas, minúsculas ni tildes (`año`, `ano` y `anio` son equivalentes). También se aceptan las claves en inglés del JSON. Un campo opcional con el valor vacío se considera ausente.
- **Separador de columnas**: se detecta automáticamente en la cabecera de la tabla anual, que debe tener 4 columnas. Puede ser `;` o `,`.
- **Separador decimal**: depende del de columnas. Con `;` se usa coma decimal; con `,`, punto decimal. **No se admiten separadores de miles.** Si un número no cumple esta regla, se rechaza con una sugerencia (p. ej., "Escribe 1250,5 en lugar de 1.250,5").
- **Porcentajes**: las claves y columnas terminadas en `_%` se leen en porcentaje. Se admite el sufijo `%` en la celda ("2,1%" o "2,1 %").
- **Textos**: los que contienen el separador van entre comillas dobles (RFC 4180), como hacen automáticamente las hojas de cálculo.
- **Escala**: también acepta `units` / `thousands` / `millions`.
- **Codificación**: UTF-8, con o sin BOM. Si el fichero no es UTF-8 válido, se intenta leer como Windows-1252 (Excel para Windows). Se aceptan finales de línea CRLF, LF o CR.

### 6.3 Reglas de validación

| # | Regla | Tipo |
|---|---|---|
| 1 | Versión de formato soportada (`schemaVersion` en JSON, `version` en CSV). | Error |
| 2 | Campos obligatorios presentes y con el tipo correcto. | Error |
| 3 | Al menos 5 años, sin años duplicados. | Error |
| 4 | Los **5 años más recientes** son consecutivos. | Error |
| 5 | Hay huecos en años anteriores a esos 5. Se acepta, pero el horizonte de 10 años se deshabilita si no tiene 10 años consecutivos (RF-02.2). | Aviso |
| 6 | `sharesOutstanding` > 0. | Error |
| 7 | Cada año tiene `operatingCashFlow`, `capitalExpenditure` **e** `inflation`. | Error |
| 8 | Las inflaciones están en el rango **[−0,01; 0,10]** (−1 % – 10 %). | Error |
| 9 | Si existe `capm`, sus valores están dentro de los rangos de RF-03.1. | Error |
| 10 | `capitalExpenditure` negativo: se toma su valor absoluto (§5.1). | Aviso |
| 11 | Tamaño máximo del fichero: 5 MB. | Error |
| 12 | CSV: número con separador de miles o con un separador decimal que no corresponde al separador de columnas. | Error |
| 13 | CSV: clave o columna desconocida (se ignora). | Aviso |

Las mismas reglas se aplican en el editor de empresas (RF-01.6.4).

### 6.4 Tipo de documento (opcional)
- Se declara un UTType propio exportado (`com.<bundle>.tradingvalue`, extensión `.tvdata`) que se ajusta a `public.json`, para poder abrir ficheros desde Archivos o AirDrop.

---

## 7. Requisitos no funcionales

| ID | Requisito |
|---|---|
| RNF-01 | **Offline total**: la app no realiza ninguna petición de red. |
| RNF-02 | **Rendimiento**: en el dispositivo de referencia (**iPhone 13, chip A15**), el cálculo completo y la matriz de sensibilidad tardan menos de 50 ms, y el arranque en frío menos de 1 s. |
| RNF-03 | **Accesibilidad**: Dynamic Type, VoiceOver con etiquetas en gráficos (`accessibilityChartDescriptor`) y en la matriz de sensibilidad, contraste AA, información que no dependa solo del color y soporte de Reduce Motion. |
| RNF-04 | **Idioma**: **solo español**. Los textos se guardan igualmente en un String Catalog (`.xcstrings`) para facilitar traducciones futuras. Formatos numéricos y de moneda según el locale del dispositivo. |
| RNF-05 | **Apariencia**: modo claro y oscuro, siguiendo las Human Interface Guidelines. Solo orientación vertical. Al compilar con el SDK de iOS 26 o posterior, la app adopta el diseño **Liquid Glass** en esos sistemas; la UI se verifica también en iOS 18. |
| RNF-06 | **Privacidad**: no se recopilan datos. Se incluye un `PrivacyInfo.xcprivacy` con las *Required Reason APIs* usadas (p. ej., `UserDefaults`). |
| RNF-07 | **Calidad**: cobertura de tests ≥ 90 % en el motor de cálculo y los parsers. |
| RNF-08 | **Robustez**: ningún dato de entrada puede provocar un crash; todos los errores se tipan y se muestran al usuario. |

---

## 8. Requisitos técnicos

| Aspecto | Decisión |
|---|---|
| Lenguaje | Swift 6 (última versión estable de Xcode), con *strict concurrency* activado |
| SDK | El más reciente disponible en la versión estable de Xcode |
| UI | SwiftUI (`NavigationStack`, `Form`, `fileImporter`, `ShareLink`) |
| Estado | Macro `@Observable` (Observation) |
| Persistencia | SwiftData |
| Gráficos | Swift Charts |
| Tests | Swift Testing (`@Test`, `#expect`) para la lógica y XCUITest para la UI |
| Dependencias externas | Ninguna |
| Dispositivo | iPhone (`TARGETED_DEVICE_FAMILY = 1`) |
| Target mínimo | **iOS 18** |
| Idioma de desarrollo | Español (`CFBundleDevelopmentRegion = es`) |
| Documentación de código | DocC en las APIs públicas del motor; comentarios solo donde aporten valor |

### 8.1 Arquitectura

```
TradingValueApp (target de la app; nombre visible: "Trading Value App")
├── App/                 → Punto de entrada, configuración del ModelContainer
├── Features/
│   ├── CompanyList/     → Vista + ViewModel
│   ├── CompanyDetail/   → Histórico (OCF, CapEx, FCF, inflación) y gráficos
│   ├── CompanyEditor/   → Alta, edición y duplicado de empresas
│   ├── Valuation/       → Parámetros (incl. CAPM), resultado y sensibilidad
│   ├── SavedAnalyses/
│   ├── DataGuide/       → Guía de datos y exportación de la plantilla CSV
│   └── Settings/        → Aviso legal, valores por defecto, metodología
├── Persistence/         → Modelos SwiftData
└── Resources/           → companies.json de ejemplo, plantilla_trading_value.csv, xcstrings, assets

ValuationKit (Swift Package local)
├── Models/              → Company, FiscalYear, CAPMInput, ValuationInput, ValuationResult (structs Sendable)
├── Engine/              → FreeCashFlowCalculator, InflationAdjuster, GrowthEstimator,
│                          DiscountRateCalculator (CAPM), DCFCalculator, SensitivityAnalyzer
├── Parsing/             → JSONCompanyParser, CSVCompanyParser (detección de separador,
│                          decimal y codificación), Validator
└── Errors/              → ValuationError, ParsingError (enums tipados)
```

- Se usa el patrón **MVVM** con ViewModels `@Observable` y `@MainActor`.
- `ValuationKit` no importa SwiftUI. Es lógica pura y testeable.
- Los parsers son `async` y se ejecutan fuera del hilo principal.
- **Concurrencia**: el target de la app usa *default actor isolation = MainActor* (valor por defecto en los proyectos nuevos de Xcode). En `ValuationKit`, los tipos son `Sendable` y no tienen aislamiento de actor (`nonisolated`), y los parsers se marcan `@concurrent` para que se ejecuten realmente fuera del MainActor.

---

## 9. Pantallas y flujo

```
[Aviso legal (1ª vez)] → [Lista de empresas] → [Detalle empresa] → [Parámetros] → [Resultado]
                              │                                                    ├─ Sensibilidad
                              ├─ Importar fichero        └─ Editar / Duplicar      ├─ Guardar
                              ├─ Nueva empresa (editor)                            │
                              ├─ Descargar plantilla CSV                           └─ Compartir
                              └─ [Análisis guardados]  [Ajustes]  [Guía de datos]
```
La **Guía de datos** se abre desde el editor (botones ⓘ), desde Importar, desde los mensajes de error y desde Ajustes.

| Pantalla | Contenido clave |
|---|---|
| Lista de empresas | Búsqueda, origen (ejemplo/importada/manual), menú "+" con *Importar fichero*, *Nueva empresa* y *Descargar plantilla CSV*, swipe para borrar, diálogo de conflicto de ticker (RF-01.7.2), estado vacío con las tres acciones (RF-11.6) |
| Editor de empresa | Secciones: datos generales, CAPM (opcional), años fiscales (tabla editable con FCF calculado). Botón ⓘ en cada campo (RF-11.4). Botones Guardar/Cancelar y validación en línea con enlace a la guía |
| Guía de datos | Secciones por campo, formato del fichero y errores frecuentes (RF-11.3). Permite abrir directamente una sección concreta |
| Detalle | Botón *Editar* (o *Duplicar* si es del bundle), datos generales, tabla anual (OCF, CapEx, FCF, inflación, FCF real), gráficos, selector 5/10 años, CAGR real |
| Parámetros | `Form` con una sección **"Tasa de descuento (CAPM)"** con R_f, β y PRM obligatorios, que muestra r calculada en vivo; sección de crecimiento (π_e calculada con opción de sobrescribir, g, g_∞); sección de mercado (precio, margen objetivo). Porcentajes en %. Validación en línea |
| Resultado | Valor/acción destacado, precio, margen de seguridad y etiqueta (si Valor/acción > 0), r con su desglose, desglose anual, aviso de TV, gráfico de proyección |
| Sensibilidad | Matriz 5×5 con colores y símbolos; celda central resaltada; celdas no calculables con "—" |
| Guardados | Lista por fecha y empresa; marca "(empresa eliminada)"; aviso de versión anterior del motor |
| Ajustes | Valores por defecto (años de proyección, margen objetivo, tope de crecimiento, base del FCF), "Cómo obtener los datos", "Descargar plantilla CSV", aviso legal, "Acerca de la metodología", versión |

---

## 10. Gestión de errores (mensajes al usuario)

| Situación | Comportamiento |
|---|---|
| Fichero con JSON mal formado | Alerta: "El fichero no tiene un formato válido" + detalle |
| Falta OCF, CapEx o inflación en algún año | Error de importación indicando el año, el campo y (en CSV) la fila, con botón "Ver en la guía" |
| CSV: número con separador de miles o decimal incorrecto | Error indicando la fila y la celda, con un ejemplo del formato correcto y botón "Ver en la guía" |
| CSV: clave o columna desconocida | Aviso; se ignora y la importación continúa |
| Faltan años o hay huecos | Si afecta a los 5 años más recientes: error. Si no: se deshabilita el horizonte afectado, con explicación |
| Ticker ya existente al importar | Diálogo Reemplazar / Conservar ambas / Cancelar (RF-01.7.2) |
| Falta algún dato CAPM | Campo marcado como obligatorio y botón de cálculo deshabilitado |
| r ≤ 0 | Campo en rojo y botón de cálculo deshabilitado |
| g_∞ > r − 0,5 % | Campo en rojo y botón de cálculo deshabilitado |
| π_e por defecto > r − 0,5 % | g_∞ se recorta a r − 0,5 % y se avisa |
| CAGR no definido (FCF real inicial o final ≤ 0) | Aviso; se usa la media de tasas interanuales válidas o se exige g manual (§5.3) |
| g automático recortado por el tope | Aviso |
| FCF base ≤ 0 | Cálculo bloqueado; se sugiere cambiar la base si la alternativa es positiva |
| Editor: dato inválido o año duplicado | Mensaje bajo el campo con enlace a la guía y botón Guardar deshabilitado |
| Editor: salir con cambios sin guardar | Diálogo de confirmación para descartar |
| Equity ≤ 0 | Se muestra el resultado con el aviso "Valor intrínseco negativo o nulo"; se ocultan el margen, el precio de compra y la etiqueta |
| Análisis guardado con otra `engineVersion` | Aviso y botón "Recalcular con la versión actual" (RF-08.4) |

---

## 11. Pruebas

- **Unitarias (ValuationKit)**: FCF (OCF − CapEx, CapEx negativo), ajuste por inflación, media de inflación esperada (5 y 10 años), CAGR real (casos normales, negativos y N = 5/10), regla alternativa con tasas interanuales válidas (≥ 2 y < 2), tope simétrico del g automático, Fisher, CAPM (incluido r ≤ 0), recorte del g_∞ por defecto, Gordon, VP, bloqueo con FCF base ≤ 0, umbrales de la etiqueta de valoración, sensibilidad (incluidas celdas no calculables), independencia de la escala (`unit` no altera el valor por acción) y redondeos.
- **Parsers**: ficheros válidos, campos ausentes (incluida la inflación), tipos erróneos, años duplicados, huecos en los 5 años más recientes (error) y en años anteriores (aviso), inflación fuera de [−0,01; 0,10] (incluidos los límites exactos −0,01 y 0,10 como válidos), CSV con BOM, CSV con separador `;` y coma decimal, CSV con `,` y punto decimal, números con separador de miles (error), porcentajes con y sin sufijo `%`, claves con y sin tilde y en inglés, filas de comentario y celdas vacías al final, textos entre comillas, CSV en Windows-1252, finales de línea CRLF/LF/CR, claves desconocidas (aviso), **ida y vuelta de la plantilla** (la plantilla del bundle se importa sin errores ni avisos), fichero vacío, bloque `capm` parcial o fuera de rango, ticker duplicado dentro del fichero.
- **Caso de referencia**: resultado verificado externamente (§5.10).
- **UI**: flujo completo de importar → introducir CAPM → calcular → guardar; botón deshabilitado sin datos CAPM; crear empresa manual → calcular; editar empresa con análisis guardados (la instantánea no cambia); duplicar empresa del bundle; conflicto de ticker al importar; eliminar empresa con análisis guardados (se conservan); reabrir un análisis guardado; descargar la plantilla desde el menú "+", el estado vacío y Ajustes; abrir la guía desde un botón ⓘ del editor y desde un error de importación (abre la sección correcta).
- **Accesibilidad**: auditoría con Accessibility Inspector.

---

## 12. Requisitos para publicar en la App Store

- [ ] Apple Developer Program activo.
- [ ] Bundle ID y nombre de app disponibles en App Store Connect.
- [ ] Precio: **Gratuita** (nivel 0). Sin StoreKit ni compras in-app.
- [ ] Ficha de la tienda (nombre, subtítulo, descripción, palabras clave y capturas) en **español**.
- [ ] Disponibilidad: solo iPhone, iOS 18 o superior. Desmarcar la disponibilidad en Mac con Apple Silicon y en Apple Vision si no se desea.
- [ ] Icono de la app (formato actual de Xcode, con variantes clara, oscura y tintada).
- [ ] `PrivacyInfo.xcprivacy` completo; etiqueta de privacidad: **"Datos no recopilados"**.
- [ ] URL de política de privacidad (obligatoria aunque no se recojan datos).
- [ ] Aviso de "no es asesoramiento financiero" visible en la app y en la descripción.
- [ ] Categoría: *Finanzas*. Clasificación de edad: la mínima según el cuestionario actual de App Store Connect.
- [ ] Capturas de pantalla para los tamaños de iPhone requeridos.
- [ ] Declaración de cifrado: solo cifrado exento (`ITSAppUsesNonExemptEncryption = NO`).
- [ ] **Declaración de estado de comerciante (DSA)** en App Store Connect, necesaria para distribuir en la Unión Europea.
- [ ] (Opcional) **Etiquetas de accesibilidad** (*Accessibility Nutrition Labels*) en App Store Connect, coherentes con RNF-03.
- [ ] Cumplimiento de la Guideline 4.2 (funcionalidad mínima): lo cubren la sensibilidad, los gráficos, el ajuste por inflación y el historial.
- [ ] Pruebas con TestFlight antes del envío.

---

## 13. Decisiones tomadas y preguntas abiertas

### 13.1 Decisiones confirmadas
| # | Tema | Decisión |
|---|---|---|
| 1 | Dispositivos | Solo iPhone |
| 2 | Inflación | Dato obligatorio para cada año del histórico, en [−1 %, 10 %] |
| 3 | Flujo de caja | El fichero trae OCF y CapEx por separado; la app calcula el FCF |
| 4 | Tasa de descuento | CAPM: R_f + β × PRM, con los tres datos solicitados obligatoriamente; r > 0 |
| 5 | Crecimiento | Una etapa (g constante) + valor terminal; g nominal mediante Fisher |
| 6 | Monetización | Gratuita |
| 7 | Versión mínima | iOS 18 |
| 8 | Idioma | Solo español |
| 9 | Edición manual | Crear, editar y duplicar empresas en el MVP |
| 10 | Inflación esperada | Calculada automáticamente (media del histórico); el usuario puede sobrescribirla opcionalmente |
| 11 | Crecimiento terminal | g_∞ ≤ r − 0,5 %; por defecto min(π_e, r − 0,5 %) |
| 12 | FCF base ≤ 0 | Se bloquea el cálculo |
| 13 | Escalas | Importes y acciones comparten la escala `unit`; el precio de mercado va en unidades |
| 14 | Tope de crecimiento | Simétrico (±15 % por defecto), solo para el g automático |
| 15 | Identidad de empresas | UUID interno; los conflictos de ticker se resuelven con un diálogo |
| 16 | Análisis guardados | Se conservan al borrar la empresa; al reabrirlos se muestra el resultado guardado |
| 17 | Descuento | Al final de cada año; t = 1 corresponde a B + 1 |
| 18 | Introducción de datos | El usuario introduce los datos con el editor de la app o con la plantilla CSV que proporciona la app; en ambos casos cuenta con una guía integrada |
| 19 | Formatos de fichero | CSV (plantilla) para el usuario, con porcentajes en % y separadores detectados automáticamente; JSON como formato técnico |

### 13.2 Pendientes
No hay preguntas abiertas. Los requisitos quedan listos para iniciar la implementación.

---

## 14. Hoja de ruta propuesta

| Fase | Contenido |
|---|---|
| 0 | Configuración del proyecto: renombrarlo a **Trading Value App** (proyecto `Trading Value App.xcodeproj`, target y módulo `TradingValueApp`, `CFBundleDisplayName` = "Trading Value App"), ajustar los *build settings* (§8) y crear el paquete local `ValuationKit` |
| 1 | `ValuationKit`: modelos, cálculo de FCF, inflación, CAPM, motor DCF, parsers (incluido el CSV de la plantilla), fichero de plantilla y tests |
| 2 | UI: lista, detalle, editor de empresas, parámetros (con CAPM) y resultado |
| 3 | Sensibilidad, gráficos y persistencia |
| 4 | Accesibilidad, textos en español, aviso legal, Ajustes, guía de datos, ayuda en el editor y descarga de la plantilla |
| 5 | Preparación para la App Store y TestFlight |
