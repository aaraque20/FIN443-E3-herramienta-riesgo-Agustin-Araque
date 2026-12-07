# Herramienta de riesgo E3 (FIN443, UAI) - de datos crudos a riesgo, cobertura y habilidad

Un solo comando lee las bases crudas de dos bolsas (Santiago en CLP y Nueva York en USD), arma la cartera de un RUT y entrega
30 métricas: riesgo y backtest del VaR (D4), cobertura con opciones y riesgo de tasas (D5) y habilidad o suerte con GARCH (D6).

## Inicio rápido (3 pasos, sin instalar paquetes)
1. Tenga **R** instalado (gratis en https://cran.r-project.org; con eso viene el programa `Rscript`).
2. Descomprima la base del examen (los 13 archivos `.csv`) en **cualquier carpeta**; los archivos deben quedar directamente dentro de ella, no en una subcarpeta.
3. Abra una terminal (Terminal en Mac; "Símbolo del sistema" o PowerShell en Windows) en la carpeta de este repositorio y escriba, cambiando `RUTA_DE_LA_BASE` por la carpeta del paso 2 y `RUT` por el RUT de la cartera (con o sin puntos):
```
Rscript herramienta_E3.R RUTA_DE_LA_BASE RUT salida
```
Al terminar (unos 20 segundos) el resultado está en `salida/resultados_E3.csv`. Si algo falla, el mensaje de error dice qué archivo o qué dato falta. Si la terminal responde que no reconoce `Rscript`, escriba la ruta completa de `Rscript` (en Windows suele ser `"C:\Program Files\R\R-x.y.z\bin\Rscript.exe"`). No se probó en Windows.

## Qué preguntas responde
1. **¿Cuánto puede perder la cartera en un día y qué modelo de VaR conviene?** VaR y ES histórico y normal, backtest (Kupiec y Christoffersen) de cuatro modelos.
2. **¿Conviene cubrirla y cuánto pierden los bonos si las tasas suben?** Curva Nelson-Siegel-Svensson, put protector por Black-Scholes (con binomial y Monte Carlo como control), collar de costo cero, duración, convexidad y shock de +100 pb.
3. **¿El retorno es habilidad o suerte, y qué modelo de volatilidad pronostica mejor?** t clásico y t Newey-West, alfa y beta, GARCH(1,1) por grilla y QLIKE fuera de muestra.

## Qué necesita (instalación)
- **R** (probado con R 4.3.3). **Solo R base**: no hay que instalar ningún paquete.
- Opcional, solo para las verificaciones: Python 3.8+ con `pandas numpy scipy reportlab` (`pip install pandas numpy scipy reportlab`) y el paquete de R `sandwich` (`install.packages("sandwich")`).

## Dónde poner los datos
Descomprima `base_E3.zip` en una carpeta cualquiera (por ejemplo `base_E3/`) de modo que los 13 archivos queden directamente dentro:
`maestro_emisores.csv, precios_SCL.csv, precios_NYC.csv, tipo_cambio.csv, eventos_corporativos.csv, salidas_de_bolsa.csv, parametros_riesgo.csv, tasas_mercado.csv, bonos_fondo.csv, parametros_D5.csv, tbill_3m.csv, parametros_D6.csv, carteras_E3.csv`.
Los datos del curso **no** están en este repositorio y la herramienta nunca los modifica.

## El comando exacto
```
Rscript herramienta_E3.R <carpeta_datos> <RUT> <carpeta_salida>
```
Ejemplo (desde la carpeta del repositorio, con los datos en `base_E3/`):
```
Rscript herramienta_E3.R base_E3 21477337-6 salida
```
**Alternativa en RStudio (botón Source):** con `base_E3/` (los 13 archivos de la base) dentro de la misma carpeta que `herramienta_E3.R`, abra el script y presione **Source**: corre de inmediato, sin preguntar nada, con el RUT del autor (21477337-6) y escribe todo en `salida/` junto al script. Sin `setwd()`. Para otro RUT, antes de Source escriba en la consola `E3_RUT <- "RUT-DV"`; también existen `E3_DATOS` y `E3_SALIDA` para otras carpetas. Si no hay `base_E3/` junto al script, busca una carpeta que tenga `carteras_E3.csv` y `maestro_emisores.csv` (un nivel más adentro o junto a la carpeta del script) y, si no la encuentra, abre un selector de archivos: elija cualquiera dentro de la carpeta de datos. Al terminar queda el objeto `E3_resultado` en la consola. Con `Rscript` y tres argumentos el comportamiento es el de siempre.

El RUT puede escribirse `21477337-6`, `21.477.337-6` o `214773376` (la `K` en mayúscula o minúscula). La carpeta de salida se crea si no existe. No usa `setwd()` ni rutas del computador.
Tarda unos 20 s (medido: 20 s en un contenedor de 2 núcleos; hasta 77 s con dos corridas simultáneas).

## Qué archivos produce (en `<carpeta_salida>`)
| Archivo | Contenido |
|---|---|
| `resultados_E3.csv` | **Las 30 métricas** (`metrica,valor`), en el orden de `metricas_E3.csv`, punto decimal, fracciones (no %) |
| `riesgo_D4.csv`, `backtest_D4.csv`, `calidad_datos_D4.csv` | Las 31 métricas del D4, el backtest día a día y 9 indicadores de calidad de los datos |
| `resultados_D5.csv`, `calidad_tasas_D5.csv` | Las 35 métricas del D5 y 11 indicadores de calidad de las tasas |
| `resultados_D6.csv`, `calidad_D6.csv` | Las 25 métricas del D6 y 4 indicadores de calidad del archivo de la T-bill |
| `cartera_usada.csv` | La cartera del RUT (id, peso) |
| `saltos_sin_evento_D4.csv` | Retornos individuales de la cartera con \|r\| > 30 % sin split en el archivo de eventos (aviso de calidad) |
| `cifras_memo_E3.csv` | Cifras derivadas que usa el memo, cada una con la fórmula que la produjo |

## Reglas de los datos que implementa (orden fijo)
1. Se lee todo como texto y se valida la cabecera de cada archivo; si cambia, se detiene con un mensaje claro. Fechas: SCL `dd/mm/aaaa`, tipo de cambio `dd-mm-aaaa`, NYC `aaaa-mm-dd`, T-bill `mm/dd/aaaa` (se detecta el formato y se exige año entre 1900 y 2100).
2. Ordenar y quitar duplicados: por (fecha, ticker) manda la **versión más alta**.
3. Ticker a emisor según la **vigencia** (`desde`/`hasta`) del maestro (hay 24 emisores con cambio de ticker).
4. Se descartan las filas posteriores a `ultimo_dia` de una salida de bolsa; el `retorno_final` se asigna al primer día del fondo posterior a `ultimo_dia`.
5. Splits y dividendos **solo** desde `eventos_corporativos.csv`. Tipo de cambio: el último disponible en o antes de la fecha.
6. Retorno total en USD `((P*k + D)/X) / (P'/X') - 1`; la primera fila de cada emisor no tiene retorno (tampoco cuenta en el índice de mercado).
7. Curva: se queda con la versión más alta de cada instrumento, descarta las tasas no `ok`, convierte % a decimal, plazos a años y **convención por la columna `convencion`** (la nota del proveedor al inicio de `tasas_mercado.csv` dice "todo continua" y es falsa).
8. T-bill: `DTB3` en % anual, `.` = sin dato, archivo sin orden; para cada día del fondo se usa la última cotización válida en o antes de esa fecha, `rf = DTB3/100/252`.

## Mapa de las 30 métricas
| Métricas | Función (en `herramienta_E3.R`) |
|---|---|
| N_DIAS, RET_ACUM, VAR_HIST, ES_HIST, VAR_NORMAL, ES_NORMAL, BT_INCUMPL_HIST, KUPIEC_PVALOR, CHRIST_PVALOR_CC, BETA_MERCADO | `riesgo_desde_retornos` (con `construir_series`) |
| R_T, Q_DIVIDENDOS, SIGMA_HIST, BS_PUT, PUT_DELTA, COLLAR_K_CALL | `curva`, `opciones` |
| VALOR_BONOS, DURACION_MOD, CONVEXIDAD, CAMBIO_SHOCK_REAL | `bonos` |
| T_CLASICO, T_NW, ALFA_ANUAL, T_ALFA_NW, GARCH_ALFA, GARCH_BETA, QLIKE_HIST, QLIKE_EWMA, QLIKE_GARCH, MEJOR_MODELO | `resolver_d6` (`nw_media`, `ols_nw`, grilla GARCH) |

## Cómo la verifiqué (con números)
Cifras de la cartera 21477337-6; los scripts están en `verificaciones/`.
- **Contra las pautas publicadas** (D4 y D5, mismos parámetros): 20 métricas D4+D5 en 10 RUT distintos (incluidos dos con dígito K y varios con 4 o 5 salidas de bolsa y varios splits): diferencia relativa máxima **0** (idénticas).
- **Reimplementación independiente en Python** (`independiente.py`, no usa nada de la herramienta): series de retornos con diferencia máxima 1e-16 y 20 métricas D4+D6 con diferencia relativa máxima 8,7e-14 (4 RUT; en los otros tres, 6,2e-15, 4,6e-14 y 5,4e-14).
- **D6 contra mi D6 anterior** (data.table): 7e-15. **Newey-West contra `sandwich::NeweyWest`** (sin prewhitening ni corrección de grados de libertad): t de alfa, de beta y de la media coinciden a 1e-9; con L = 0 el t Newey-West queda a 0,03 % del clásico.
- **Look-ahead** (`propiedades.R`): al perturbar el retorno de un día, el VaR de ese día no cambia y el del día siguiente sí, en 7 posiciones (incluido el primer día con ventana completa y el penúltimo de la muestra); en el D6 los pronósticos histórico, RiskMetrics y GARCH de un día fuera de muestra no cambian y los del día siguiente sí (3 posiciones).
- **Source de RStudio simulado** (`source()` desde otro directorio de trabajo, ruta con espacios y eñe, base junto a la carpeta del script o dentro de ella, RUT por defecto sin escribir nada): `resultados_E3.csv` idéntico byte a byte al de `Rscript`. No se probó dentro de la interfaz de RStudio.
- **Prueba metamórfica**: mismos datos con las filas de todos los archivos barajadas y tres archivos con fin de línea CRLF: las 30 métricas coinciden a 5,6e-15; RUT escrito de tres formas, ruta con espacios y eñe: salida idéntica byte a byte; la carpeta de datos no se modifica (md5 antes y después).
- **60 RUT** de `carteras_E3.csv`: los 60 terminan sin error, con 30 métricas finitas, y cumplen las propiedades de `probar_mi_E3.R`. Se repite con `Rscript verificaciones/probar_todos_los_RUT.R base_E3` (script propio; con un segundo argumento, p. ej. `... base_E3 5`, prueba solo los primeros 5 RUT). Resultado: 60 de 60 OK, 15 `[OK]` y 0 `[FALLA]` del verificador del curso en cada uno de los 60 RUT, y ningún par de RUT con resultados idénticos.
- **Sensibilidad** (`sensibilidad_split.R`): ver Limitaciones.
- **`probar_mi_E3.R` del curso, sin modificar** (`verificaciones/probar_mi_E3.R`, idéntico al publicado): se ejecuta con los argumentos de abajo; con dos RUT distintos de `carteras_E3.csv` da 15 `[OK]` y 0 `[FALLA]` en cada uno. Sus valores por defecto (`../base_E3`, RUT `21234567-8`) no sirven con esta estructura de carpetas ni con la base del examen (ese RUT no está en `carteras_E3.csv`), por eso se pasan los argumentos: `Rscript verificaciones/probar_mi_E3.R "Rscript herramienta_E3.R" base_E3 21477337-6`.

## Limitaciones
- **Saltos de precio sin evento.** Aplica la regla del curso (splits solo desde el archivo de eventos). Algunos saltos son compatibles con un split pero no figuran (en la cartera 21477337-6, VVRP el 10-07-2015: -66,9 %, razón 3,02). Sin acciones en circulación no se puede distinguir split de caída real. Si se tratara como split 3:1 cambiarían 8 de las 30 métricas más de 0,01 % (p. ej. RET_ACUM de 3,46 a 3,64 y BS_PUT de 2,34 a 2,27). `saltos_sin_evento_D4.csv` los lista para cada cartera.
- **No hay pauta publicada del D6**: la referencia es mi lectura del enunciado, verificada con dos implementaciones independientes de esa misma lectura, no contra la solución del profesor.
- **GARCH en el borde de la grilla**: en 53 de las 60 carteras el alfa óptimo es 0,01 (el mínimo de la grilla), señal de un efecto ARCH débil; con otros datos la grilla fija (alfa 0,01-0,30; beta 0,50-0,98) puede ser estrecha.
- Espera los formatos del curso. Si cambia una cabecera, un año fuera de 1900-2100 o un formato de fecha ambiguo, se detiene con un mensaje en vez de adivinar. Un ticker repetido en el maestro, un emisor de la cartera ausente del maestro o días sin tipo de cambio o sin tasa libre de riesgo también detienen la ejecución.
- **Precios NA o <= 0**: la base del curso no tiene ninguno (0 y 0), pero si llegaran, el retorno de ese día y del siguiente de ese emisor queda en 0 en la cartera (no se rellena ni se une el movimiento). La herramienta lo avisa por consola con un `warning` y sigue. Probado inyectando un NA en un precio de NYC: RET_ACUM cambia 0,06 % y ALFA_ANUAL 0,6 %.
- Backtest del VaR a 97,5 % con un solo conjunto de parámetros; el memo es evidencia dentro de muestra y no una predicción. Probado con R 4.3.3 en Linux; no se probó en Windows ni en otras versiones de R.

## Qué hice con IA y de dónde sale el código
- Todo el código fue escrito con apoyo de Claude (Anthropic); los prompts y qué verifiqué de cada respuesta están en `prompts_E3.md`.
- Las secciones 2 y 3 del script (lector de datos, retornos, riesgo y backtest) parten de la **pauta comentada del Desafío 4** y la sección 4 (curva, bonos, opciones) de la **pauta comentada del Desafío 5**, ambas publicadas por el profesor. Cambios: un solo lector para los tres desafíos, sin los argumentos `error_*` del corrector, collation `C`, validación de cabeceras, escritura de CSV a nivel de bytes, y la cartera se toma de `carteras_E3.csv`.
- La sección 5 (habilidad o suerte, GARCH, QLIKE) es propia, escrita desde el enunciado del D6.
- Mi `desafio4.R` anterior tenía un error (contaba el primer día de cada emisor como retorno 0 en el índice de mercado) que se encontró comparando con la pauta; esta herramienta ya no lo tiene.
