# Genera memo_E3.pdf (1 pagina) LEYENDO las cifras de los CSV que escribe la herramienta. Ninguna cifra se escribe a mano.
# Uso: python generar_memo_E3.py <carpeta_salida_de_la_herramienta> <carpeta_sensibilidad> <memo_E3.pdf>
# Dependencias: reportlab (pip install reportlab). Los nombres entre [corchetes] del memo son archivo:metrica de la salida.
import sys, csv, os
from reportlab.lib.pagesizes import letter
from reportlab.platypus import SimpleDocTemplate, Paragraph, Spacer, Table, TableStyle
from reportlab.lib.styles import ParagraphStyle
from reportlab.lib import colors
from reportlab.lib.units import mm
sal, sens, out = sys.argv[1], sys.argv[2], sys.argv[3]
def leer(nombre, col_k, col_v="valor", d=sal):
    with open(os.path.join(d, nombre), newline="") as f:
        return {r[col_k]: r[col_v] for r in csv.DictReader(f)}
R, D4, D5, D6, CM = (leer("resultados_E3.csv", "metrica"), leer("riesgo_D4.csv", "metrica"), leer("resultados_D5.csv", "metrica"),
                     leer("resultados_D6.csv", "metrica"), leer("cifras_memo_E3.csv", "cifra"))
SE = leer("sensibilidad_split.csv", "metrica", "base", sens); SC = leer("sensibilidad_split.csv", "metrica", "con_split", sens)
with open(os.path.join(sal, "saltos_sin_evento_D4.csv"), newline="") as f: SALTOS = list(csv.DictReader(f))
with open(os.path.join(sal, "cartera_usada.csv"), newline="") as f: NCART = len(list(csv.DictReader(f)))
def n(x, d=2): return f"{float(x):.{d}f}".replace(".", ",")
def p(x, d=2): return n(100 * float(x), d) + "%"
def v(m): return float(R[m]) if m in R else None
estilo = ParagraphStyle("b", fontName="Helvetica", fontSize=8.7, leading=10.7, spaceAfter=3)
h = ParagraphStyle("h", parent=estilo, fontName="Helvetica-Bold", fontSize=9.6, leading=11.8, spaceBefore=4, spaceAfter=1.5, textColor=colors.HexColor("#1F3864"))
t = ParagraphStyle("t", parent=estilo, fontName="Helvetica-Bold", fontSize=11.5, leading=13.5, spaceAfter=1)
pie = ParagraphStyle("p", parent=estilo, fontSize=7, leading=8.4, textColor=colors.HexColor("#444444"))
story = []
story.append(Paragraph("Memo al Comité de Inversiones – Riesgo, cobertura y desempeño de la cartera", t))
story.append(Paragraph(f"De: Agustín Faruk Araque Wilhelm (RUT 21477337-6) · FIN443, E3 Parte B · 07-12-2026 · Cartera de {NCART} emisores; {int(v('N_DIAS'))} días de retornos diarios en USD desde 2015-06-01. "
                       "Entre corchetes: archivo:métrica de la salida de la herramienta, de donde sale cada cifra.", estilo))
# 1
story.append(Paragraph("1. ¿Cuánto puede perder en un día y qué modelo de VaR usar?", h))
story.append(Paragraph(f"Con 97,5% de confianza la cartera no debería perder más de <b>{p(v('VAR_HIST'))}</b> en un día [VaR histórico, resultados_E3:VAR_HIST]; cuando se supera, la pérdida media es <b>{p(v('ES_HIST'))}</b> [ES_HIST]. "
    f"Para mañana, los modelos condicionales dan {p(D4['VAR_GARCH_SIGUIENTE'])} (GARCH), {p(D4['VAR_RM_SIGUIENTE'])} (RiskMetrics) y {p(D4['VAR_FHS_SIGUIENTE'])} (FHS) [riesgo_D4:VAR_*_SIGUIENTE]. "
    f"Backtest con ventana móvil de datos anteriores a cada día ({int(float(D4['BT_N_OBS']))} días; se esperan {n(CM['BT_ESPERADOS'],1)} incumplimientos):", estilo))
fila = lambda nom, k, kp, cc: [nom, str(int(float(CM[k]))), n(CM[kp], 3), n(CM[cc], 3)]
tab = [["Modelo", "Incumplimientos", "Kupiec (p)", "Christoffersen CC (p)"],
       fila("Normal móvil", "BT_INCUMPL_NORMAL", "KUPIEC_PVALOR_NORMAL", "CHRIST_PVALOR_CC_NORMAL"),
       fila("Histórico móvil", "BT_INCUMPL_HIST", "KUPIEC_PVALOR_HIST", "CHRIST_PVALOR_CC_HIST"),
       fila("GARCH (parámetros dados)", "BT_INCUMPL_GARCH", "KUPIEC_PVALOR_GARCH", "CHRIST_PVALOR_CC_GARCH"),
       fila("RiskMetrics", "BT_INCUMPL_RM", "KUPIEC_PVALOR_RM", "CHRIST_PVALOR_CC_RM")]
T = Table(tab, colWidths=[44*mm, 30*mm, 26*mm, 38*mm], rowHeights=11.5)
T.setStyle(TableStyle([("FONT", (0,0), (-1,-1), "Helvetica", 8), ("FONT", (0,0), (-1,0), "Helvetica-Bold", 8), ("GRID", (0,0), (-1,-1), 0.3, colors.grey),
                       ("BACKGROUND", (0,0), (-1,0), colors.HexColor("#DCE6F1")), ("ALIGN", (1,0), (-1,-1), "CENTER"), ("TOPPADDING", (0,0), (-1,-1), 0.8), ("BOTTOMPADDING", (0,0), (-1,-1), 1.2)]))
story.append(T); story.append(Spacer(1, 2))
rec = {1: "histórico", 2: "normal", 3: "RiskMetrics", 4: "GARCH"}[int(float(CM["MODELO_VAR_RECOMENDADO"]))]
story.append(Paragraph(f"[cifras_memo_E3:BT_INCUMPL_*, KUPIEC_PVALOR_*, CHRIST_PVALOR_CC_*]. <b>Recomiendo el VaR {rec} móvil</b> (regla: entre los modelos que Kupiec no rechaza al 5%, el de mayor p-valor conjunto; es el que más se acerca a lo esperado). "
    f"Ojo: el modelo normal entrega un ES de {p(v('ES_NORMAL'))} contra {p(v('ES_HIST'))} del histórico [ES_NORMAL, ES_HIST], y el test de ES del histórico da Z2 = {n(D4['ES_BT_Z2'],3)} (0 sería exacto; positivo = pérdidas en cola mayores que las previstas) [riesgo_D4:ES_BT_Z2]: "
    "para pérdidas más allá del VaR conviene mirar el ES histórico.", estilo))
# 2
story.append(Paragraph("2. ¿Cubrir la cartera? Pérdida de los bonos si las tasas suben 100 pb", h))
story.append(Paragraph(f"Put protector a 6 meses con strike 97% de S0=100: prima <b>{n(v('BS_PUT'))}</b> por 100 ({n(CM['PRIMA_PUT_PCT_S0'])}% del valor) [BS_PUT], delta {n(v('PUT_DELTA'),3)}, pérdida máxima cubierta {p(D5['PERDIDA_MAX_CUBIERTA'])} [resultados_D5:PERDIDA_MAX_CUBIERTA]. "
    f"Collar de costo cero: la call se vende en <b>{n(v('COLLAR_K_CALL'))}</b>, es decir el alza queda topada en +{n(CM['ALZA_MAX_COLLAR_PCT'])}% [COLLAR_K_CALL]. "
    f"Contra la historia de la propia cartera ({int(float(CM['N_VENTANAS_HIST_HORIZONTE']))} ventanas móviles de 126 días hasta la valoración): el retorno medio de la ventana fue +{n(CM['RET_VENTANA_HORIZONTE_MEDIA_PCT'])}% (el collar renuncia a gran parte de eso), "
    f"el put habría pagado en promedio solo {n(CM['PAGO_PROMEDIO_PUT_HIST_PCT_S0'])} por 100 frente a una prima de {n(v('BS_PUT'))}, y {p(CM['FREC_HIST_VENTANAS_BAJO_STRIKE'],1)} de las ventanas terminó bajo el strike (el modelo asigna {p(D5['PROB_EJERCICIO'],1)} de probabilidad de ejercicio) [cifras_memo_E3:*; resultados_D5:PROB_EJERCICIO]. "
    "<b>Recomendación: no cubrir de forma permanente</b>; el put solo si el comité fija un piso de pérdida semestral (ese piso cuesta la prima citada). Es evidencia dentro de muestra de un período favorable: no es una predicción.", estilo))
story.append(Paragraph(f"Cartera de bonos: {n(v('VALOR_BONOS'))} USD mm, duración modificada {n(v('DURACION_MOD'))}, convexidad {n(v('CONVEXIDAD'),1)} [VALOR_BONOS, DURACION_MOD, CONVEXIDAD]. "
    f"Con +100 pb en toda la curva, la revaluación completa da <b>{p(v('CAMBIO_SHOCK_REAL'))}</b>, es decir una pérdida de <b>{n(CM['PERDIDA_BONOS_USD_MM'])} USD mm</b> [CAMBIO_SHOCK_REAL; cifras_memo_E3:PERDIDA_BONOS_USD_MM]; "
    f"la duración sola daría {p(D5['CAMBIO_SHOCK_DURACION'])} y con convexidad {p(D5['CAMBIO_SHOCK_DUR_CONV'])} [resultados_D5].", estilo))
# 3
story.append(Paragraph("3. ¿Habilidad o suerte? ¿Qué modelo de volatilidad pronostica mejor?", h))
story.append(Paragraph(f"El exceso de retorno sobre la T-bill es {n(CM['EXCESO_ANUAL_PCT'])}% anual y es significativo: t clásico {n(v('T_CLASICO'))}, t Newey-West {n(v('T_NW'))} (rezagos={int(float(D6['NW_LAGS']))}) frente a {n(CM['T_CRITICO_5PCT'])} [T_CLASICO, T_NW, resultados_D6:NW_LAGS]. "
    f"Pero el alfa anual es {n(CM['ALFA_ANUAL_PCT'])}% con t Newey-West {n(v('T_ALFA_NW'))} (clásico {n(D6['T_ALFA_CLASICO'])}) y la beta {n(D6['BETA'],3)} (t NW {n(D6['T_BETA_NW'],1)}) [ALFA_ANUAL, T_ALFA_NW; resultados_D6:BETA]: "
    "<b>el retorno es compensación por exponerse al mercado, no hay evidencia de habilidad</b> (alfa indistinguible de cero). "
    f"Volatilidad: el GARCH estimado tiene parámetro ARCH α = {n(v('GARCH_ALFA'))} (borde inferior de la grilla: efecto ARCH débil), β = {n(v('GARCH_BETA'))}, persistencia {n(D6['GARCH_PERSISTENCIA'])} y vida media {n(D6['GARCH_VIDA_MEDIA'])} días. "
    f"Fuera de muestra ({int(float(D6['N_OOS']))} días) el QLIKE es {n(v('QLIKE_HIST'),4)} (histórica), {n(v('QLIKE_GARCH'),4)} (GARCH) y {n(v('QLIKE_EWMA'),4)} (RiskMetrics); menor es mejor, así que <b>pronostica mejor la varianza histórica</b> [QLIKE_*, MEJOR_MODELO={int(v('MEJOR_MODELO'))}].", estilo))
# 4
s0 = SALTOS[0]
ch = lambda m: (float(SC[m]) / float(SE[m]) - 1) * 100
story.append(Paragraph("4. Una limitación de la herramienta", h))
story.append(Paragraph(f"Aplica la regla del curso: los splits salen solo de eventos_corporativos.csv. {s0['ticker']} cae {p(abs(float(s0['retorno'])),1)} el {s0['fecha']} sin evento (precio previo/precio = {n(s0['razon_precio_previo'],2)}, compatible con un split 3:1) y pesa {p(s0['peso'])} de la cartera; "
    f"se trata como pérdida real [saltos_sin_evento_D4.csv]. No hay acciones en circulación para distinguir split de caída. Si fuera split, el retorno acumulado pasaría de {n(SE['RET_ACUM'])} a {n(SC['RET_ACUM'])}, la prima del put de {n(SE['BS_PUT'])} a {n(SC['BS_PUT'])} "
    f"y el ES histórico cambiaría {n(ch('ES_HIST'),1)}% [sensibilidad_split.csv]; la herramienta no corrige esto sola.", estilo))
story.append(Paragraph("Reproducible: Rscript herramienta_E3.R &lt;datos&gt; 21477337-6 &lt;salida&gt;; este PDF lo genera verificaciones/generar_memo_E3.py desde los CSV de salida. Código con apoyo de IA; ver LEEME.md y prompts_E3.md.", pie))
doc = SimpleDocTemplate(out, pagesize=letter, leftMargin=14*mm, rightMargin=14*mm, topMargin=10*mm, bottomMargin=9*mm,
                        title="Memo E3 - Riesgo, cobertura y desempeno de la cartera", author="Agustin Faruk Araque Wilhelm")
doc.build(story)
