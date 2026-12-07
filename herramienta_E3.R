# =============================================================================
# FIN443 - E3 Parte B: herramienta de riesgo (datos crudos -> retornos -> riesgo -> cobertura y tasas -> habilidad)
# -----------------------------------------------------------------------------
# Uso:   Rscript herramienta_E3.R <carpeta_datos> <RUT> <carpeta_salida>
#   <carpeta_datos>  carpeta con los 13 archivos de la base (se lee, nunca se modifica)
#   <RUT>            RUT de una cartera de carteras_E3.csv (acepta 21477337-6, 21.477.337-6, 214773376, ...k/K)
#   <carpeta_salida> se crea si no existe; ahi se escribe resultados_E3.csv (30 metricas) y las salidas completas
# Solo R base (>= 4.0). No usa setwd(), ni rutas fijas, ni paquetes externos.
#
# Origen del codigo (declarado tambien en LEEME.md):
#   - Seccion 2 (lector de datos y retornos de D4) y seccion 3 (riesgo y backtest) parten de la
#     "pauta comentada del Desafio 4" publicada por el profesor.
#   - Seccion 4 (curva, bonos, opciones) parte de la "pauta comentada del Desafio 5".
#   - Seccion 5 (habilidad o suerte, GARCH, QLIKE) es propia, escrita desde el enunciado del Desafio 6
#     (no existe pauta publicada del D6).
#   - Cambios sobre las pautas: un solo lector para los tres desafios, se eliminan los argumentos 'error_*' del
#     corrector, collation en "C", escritura de CSV a nivel de bytes, y el RUT se toma de carteras_E3.csv.
# Orden de limpieza (fijo): ordenar -> quitar duplicados (version mas alta) -> vigencia ticker/id -> filas
# posteriores a la salida -> splits/dividendos desde el archivo de eventos -> tipo de cambio (ultimo disponible).
# =============================================================================

METRICAS_E3 <- c("N_DIAS", "RET_ACUM", "VAR_HIST", "ES_HIST", "VAR_NORMAL", "ES_NORMAL", "BT_INCUMPL_HIST",
                 "KUPIEC_PVALOR", "CHRIST_PVALOR_CC", "BETA_MERCADO",
                 "R_T", "Q_DIVIDENDOS", "SIGMA_HIST", "BS_PUT", "PUT_DELTA", "COLLAR_K_CALL", "VALOR_BONOS",
                 "DURACION_MOD", "CONVEXIDAD", "CAMBIO_SHOCK_REAL",
                 "T_CLASICO", "T_NW", "ALFA_ANUAL", "T_ALFA_NW", "GARCH_ALFA", "GARCH_BETA", "QLIKE_HIST",
                 "QLIKE_EWMA", "QLIKE_GARCH", "MEJOR_MODELO")
METRICAS_D4 <- c("VAR_HIST", "ES_HIST", "VAR_NORMAL", "ES_NORMAL", "VAR_RM_SIGUIENTE", "VAR_GARCH_SIGUIENTE",
  "VAR_FHS_SIGUIENTE", "N_DIAS", "RET_ACUM", "BT_N_OBS", "BT_INCUMPL_HIST", "BT_INCUMPL_NORMAL", "BT_INCUMPL_RM",
  "BT_INCUMPL_GARCH", "KUPIEC_LR", "KUPIEC_PVALOR", "CHRIST_LR_IND", "CHRIST_PVALOR_IND", "CHRIST_LR_CC",
  "CHRIST_PVALOR_CC", "KUPIEC_PVALOR_RM", "CHRIST_PVALOR_CC_RM", "KUPIEC_PVALOR_GARCH", "CHRIST_PVALOR_CC_GARCH",
  "BT_N_OBS_FHS", "BT_INCUMPL_FHS", "KUPIEC_PVALOR_FHS", "ES_BT_Z2",
  "RET_ACUM_MERCADO", "BETA_MERCADO", "VAR_HIST_ACTIVO")
METRICAS_D5 <- c("NSS_B0", "NSS_B1", "NSS_B2", "NSS_B3", "NSS_TAU1", "NSS_TAU2", "NSS_RMSE_PB", "R_T",
  "N_DIAS_HIST", "Q_DIVIDENDOS", "SIGMA_HIST", "SIGMA_EWMA", "SIGMA_GARCH_T",
  "BS_PUT", "BS_CALL", "PARIDAD", "BIN_PUT", "MC_PUT", "MC_SE", "PUT_DELTA", "PUT_GAMMA", "PUT_VEGA", "PROB_EJERCICIO",
  "BS_PUT_SIGMA_HIST", "BS_PUT_SIGMA_EWMA", "PERDIDA_MAX_CUBIERTA", "COLLAR_K_CALL",
  "N_BONOS_VIGENTES", "VALOR_BONOS", "DURACION_MOD", "CONVEXIDAD", "DV01",
  "CAMBIO_SHOCK_REAL", "CAMBIO_SHOCK_DURACION", "CAMBIO_SHOCK_DUR_CONV")
CALIDAD_D5 <- c("FILAS_TASAS", "FILAS_VERSION_ANTIGUA", "FILAS_STALE", "TASAS_USADAS", "TASAS_EN_PORCENTAJE",
  "PLAZOS_EN_DIAS", "PLAZOS_EN_MESES", "TASAS_CONTINUAS", "TASAS_EFECTIVAS", "TASAS_NOMINAL_SEMESTRAL", "BONOS_VENCIDOS")
METRICAS_D6 <- c("N_IS", "MEDIA_EXCESO", "T_CLASICO", "NW_LAGS", "T_NW", "ALFA_ANUAL", "BETA", "T_ALFA_CLASICO",
  "T_ALFA_NW", "T_BETA_NW", "GARCH_ALFA", "GARCH_BETA", "GARCH_PERSISTENCIA", "GARCH_VIDA_MEDIA", "GARCH_LOGVER",
  "LOGVER_D4", "LOGVER_RM", "N_OOS", "QLIKE_HIST", "QLIKE_EWMA", "QLIKE_GARCH", "MEJOR_MODELO",
  "INCUMPL_GARCH_OOS", "KUPIEC_PVALOR_GARCH_OOS", "VOL_GARCH_SIGUIENTE")
CALIDAD_D4 <- c("FILAS_SCL", "FILAS_NYC", "DIAS_FONDO", "PARES_DUPLICADOS", "EMISORES_CON_CAMBIO_TICKER",
                "DIAS_FONDO_SIN_TC", "FILAS_POST_SALIDA", "SPLITS_CARTERA", "DIVIDENDOS_CARTERA")
CALIDAD_D6 <- c("FILAS_TBILL", "TBILL_FALTANTES", "DIAS_FONDO_SIN_TBILL", "RF_PROMEDIO_PCT")

# ---- 0. Utilidades -------------------------------------------------------------------------------
# Comparaciones y orden de textos ISO (aaaa-mm-dd) en collation "C": no dependen del idioma del computador.
invisible(try(Sys.setlocale("LC_COLLATE", "C"), silent = TRUE))

normalizar_rut <- function(x) {                       # "21.477.337-6", "21477337-6", "214773376", "21072169-k" -> "21477337-6"
  x <- toupper(gsub("[^0-9Kk]", "", x))
  ifelse(nchar(x) < 2, x, paste0(substr(x, 1, nchar(x) - 1), "-", substr(x, nchar(x), nchar(x))))
}
# Escritura a nivel de bytes (no depende del locale ni de write.csv). Numeros con 15 cifras significativas, punto decimal.
escribir_csv <- function(df, ruta) {
  col_txt <- function(v) {
    if (is.numeric(v)) vapply(v, function(z) if (is.na(z)) "NA" else if (is.infinite(z)) { if (z > 0) "Inf" else "-Inf" } else sprintf("%.15g", z), "")
    else { v <- as.character(v); ifelse(grepl("[\",\n]", v), paste0("\"", gsub("\"", "\"\"", v), "\""), v) }   # texto con coma o comillas va entre comillas
  }
  cols <- lapply(df, col_txt)
  lineas <- c(paste(names(df), collapse = ","), do.call(paste, c(unname(cols), sep = ",")))
  con <- file(ruta, "wb"); on.exit(close(con))
  writeBin(charToRaw(paste0(paste(lineas, collapse = "\n"), "\n")), con)
}
exigir_columnas <- function(d, esperado, archivo) {
  if (!identical(names(d), esperado))
    stop(sprintf("%s: se esperaban las columnas (%s) y vienen (%s)", archivo, paste(esperado, collapse = ","), paste(names(d), collapse = ",")))
}

# ---- 1. Cartera del RUT ---------------------------------------------------------------------------
leer_cartera <- function(dir, rut) {
  a <- file.path(dir, "carteras_E3.csv")
  if (!file.exists(a)) stop("No existe carteras_E3.csv en la carpeta de datos: ", dir)
  d <- read.csv(a, colClasses = c("character", "character", "numeric"), strip.white = TRUE)
  exigir_columnas(d, c("rut", "id", "peso"), "carteras_E3.csv")
  r <- normalizar_rut(rut); d$rut_n <- normalizar_rut(d$rut)
  cart <- d[d$rut_n == r, c("id", "peso")]
  if (nrow(cart) == 0) stop(sprintf("El RUT %s no esta en carteras_E3.csv (hay %d RUT distintos)", r, length(unique(d$rut_n))))
  if (anyDuplicated(cart$id)) stop("La cartera del RUT tiene emisores repetidos")
  rownames(cart) <- NULL
  cart
}

# ---- 2. Lector de datos crudos y retornos (pautas D4 y D5) ---------------------------------------
leer_bases <- function(dir) {
  f <- function(a) { p <- file.path(dir, a); if (!file.exists(p)) stop("Falta el archivo ", a, " en ", dir); p }
  mae <- read.csv(f("maestro_emisores.csv"), colClasses = "character")
  scl <- read.table(f("precios_SCL.csv"), sep = ";", dec = ",", header = TRUE, quote = "", comment.char = "",
                    colClasses = c("character", "character", "numeric", "numeric", "integer"))
  nyc <- read.csv(f("precios_NYC.csv"), colClasses = c("character", "character", "numeric", "numeric", "integer"))
  tc  <- read.table(f("tipo_cambio.csv"), sep = ";", dec = ",", header = TRUE, colClasses = c("character", "numeric"))
  eve <- read.csv(f("eventos_corporativos.csv"), colClasses = c("character", "character", "character", "numeric"))
  sal <- read.table(f("salidas_de_bolsa.csv"), sep = ";", dec = ",", header = TRUE, colClasses = c("character", "character", "character", "numeric"))
  exigir_columnas(mae, c("id", "ticker", "bolsa", "moneda", "desde", "hasta"), "maestro_emisores.csv")
  exigir_columnas(scl, c("fecha", "ticker", "cierre", "volumen", "version"), "precios_SCL.csv")
  exigir_columnas(nyc, c("date", "ticker", "close", "volume", "version"), "precios_NYC.csv")
  exigir_columnas(tc, c("fecha", "clp_por_usd"), "tipo_cambio.csv")
  exigir_columnas(eve, c("ticker", "fecha", "tipo", "valor"), "eventos_corporativos.csv")
  exigir_columnas(sal, c("id", "ultimo_dia", "evento", "retorno_final"), "salidas_de_bolsa.csv")
  if (anyDuplicated(mae$ticker)) stop("maestro_emisores.csv: un ticker pertenece a mas de un id (la regla de vigencia no lo soporta)")
  fscl <- as.Date(scl$fecha, "%d/%m/%Y"); ftc <- as.Date(tc$fecha, "%d-%m-%Y")
  if (anyNA(fscl) || anyNA(ftc)) stop("Fechas de precios_SCL o tipo_cambio con formato distinto de dd/mm/aaaa y dd-mm-aaaa")
  if (min(fscl) < as.Date("1900-01-01") || max(fscl) > as.Date("2100-01-01")) stop("precios_SCL: anios fuera de 1900-2100")
  scl$fecha <- format(fscl); tc$fecha <- format(ftc)
  x <- rbind(data.frame(fecha = scl$fecha, ticker = scl$ticker, precio = scl$cierre, version = scl$version, bolsa = "SCL"),
             data.frame(fecha = nyc$date, ticker = nyc$ticker, precio = nyc$close, version = nyc$version, bolsa = "NYC"))
  if (anyNA(x$precio) || any(x$precio <= 0, na.rm = TRUE))             # aviso (no detiene): un precio NA o <= 0 anula el retorno de ese dia y del siguiente
    warning(sum(is.na(x$precio)), " precios NA y ", sum(x$precio <= 0, na.rm = TRUE), " precios <= 0 en las bases: sus retornos quedan como 0 en la cartera", call. = FALSE)
  list(mae = mae, x = x, tc = tc, eve = eve, sal = sal, n_scl = nrow(scl), n_nyc = nrow(nyc),
       FE = sort(unique(x$fecha), method = "radix"))      # FE: dias habiles del fondo (todo el mercado)
}

# Devuelve, en dias del fondo: retorno total de la cartera (rp), retorno de precio de la cartera (rp_precio)
# y el indice de mercado equiponderado (rm). Reglas del D4: version mas alta, vigencia ticker->id, filas
# posteriores a la salida fuera, tipo de cambio ultimo disponible, splits y dividendos solo del archivo de
# eventos, retorno final de las salidas el primer dia del fondo posterior a ultimo_dia.
construir_series <- function(B, cart) {
  mae <- B$mae; tc <- B$tc; eve <- B$eve; sal <- B$sal; FE <- B$FE; x <- B$x
  if (!all(cart$id %in% mae$id)) stop("La cartera tiene ids que no estan en maestro_emisores.csv: ", paste(setdiff(cart$id, mae$id), collapse = ","))
  x <- x[order(x$fecha, x$ticker, -x$version, method = "radix"), ]     # (a) por fecha y ticker manda la version mas alta
  x <- x[!duplicated(x[, c("fecha", "ticker")]), ]
  a_id <- function(tk, fe) {                                           # (b) ticker -> id segun vigencia del maestro
    m <- match(tk, mae$ticker)
    ifelse(!is.na(m) & fe >= mae$desde[m] & fe <= mae$hasta[m], mae$id[m], NA)
  }
  x$id <- a_id(x$ticker, x$fecha); x <- x[!is.na(x$id), ]             # TODO el mercado: lo necesita el indice
  u <- sal$ultimo_dia[match(x$id, sal$id)]                             # (c) filas despues de la salida oficial: no cuentan
  x <- x[is.na(u) | x$fecha <= u, ]
  tc <- tc[order(tc$fecha, method = "radix"), ]                        # (d) tipo de cambio: el ultimo disponible en o antes
  fx <- function(fe) tc$clp_por_usd[findInterval(as.numeric(as.Date(fe)), as.numeric(as.Date(tc$fecha)))]
  x$fx <- ifelse(x$bolsa == "SCL", fx(x$fecha), 1)
  if (anyNA(x$fx) || any(x$fx <= 0)) stop("Hay filas SCL sin tipo de cambio disponible en o antes de su fecha")
  eve$id <- a_id(eve$ticker, eve$fecha)                                # (e) eventos por ticker vigente
  key <- paste(x$id, x$fecha)
  x$k <- 1; x$D <- 0
  es <- eve[eve$tipo == "SPLIT", ];     x$k[match(paste(es$id, es$fecha), key, 0)] <- es$valor[paste(es$id, es$fecha) %in% key]
  ed <- eve[eve$tipo == "DIVIDENDO", ]; x$D[match(paste(ed$id, ed$fecha), key, 0)] <- ed$valor[paste(ed$id, ed$fecha) %in% key]
  x <- x[order(x$id, x$fecha, method = "radix"), ]; n <- nrow(x)      # (f) retornos entre dos filas consecutivas del mismo emisor
  mismo <- c(FALSE, x$id[-1] == x$id[-n])
  ant <- c(NA, (x$precio / x$fx)[-n])
  rt <- ((x$precio * x$k + x$D) / x$fx) / ant - 1                      # retorno total en USD
  rpr <- (x$precio * x$k / x$fx) / ant - 1                             # retorno de precio en USD (sin dividendos)
  rt[!mismo] <- NA; rpr[!mismo] <- NA                                  # la primera fila de cada emisor no tiene retorno
  llenar <- function(r) {
    R <- matrix(0, length(FE), nrow(cart)); ok <- !is.na(r) & x$id %in% cart$id
    R[cbind(match(x$fecha[ok], FE), match(x$id[ok], cart$id))] <- r[ok]
    for (i in which(sal$id %in% cart$id)) {                            # (g) retorno final de las salidas
      t <- findInterval(as.numeric(as.Date(sal$ultimo_dia[i])), as.numeric(as.Date(FE))) + 1
      if (t <= length(FE)) R[t, match(sal$id[i], cart$id)] <- sal$retorno_final[i]
    }
    as.vector(R %*% cart$peso)
  }
  okr <- !is.na(rt)                                                    # (h) indice de mercado equiponderado: promedio simple de los
  dia <- match(x$fecha[okr], FE)                                       #     emisores CON retorno ese dia (la primera fila de un emisor no cuenta)
  sr <- rowsum(rt[okr], dia, reorder = TRUE); nr <- rowsum(rep(1, sum(okr)), dia, reorder = TRUE)
  S <- numeric(length(FE)); N <- numeric(length(FE)); S[as.integer(rownames(sr))] <- sr; N[as.integer(rownames(nr))] <- nr
  for (i in which(sal$id %in% x$id)) {                                 # el retorno final de quien sale tambien entra al indice
    t <- findInterval(as.numeric(as.Date(sal$ultimo_dia[i])), as.numeric(as.Date(FE))) + 1
    if (t <= length(FE)) { S[t] <- S[t] + sal$retorno_final[i]; N[t] <- N[t] + 1 }
  }
  rm_ <- ifelse(N > 0, S / pmax(N, 1), 0)
  x$r_total <- rt                                                      # para el listado de saltos sin evento
  list(fecha = FE, rp = llenar(rt), rp_precio = llenar(rpr), rm = rm_, x = x)
}

calidad_datos <- function(B, cart) {
  x <- B$x; mae <- B$mae; sal <- B$sal; eve <- B$eve
  FE <- B$FE; u <- unique(x[, c("fecha", "ticker")])
  u$id <- mae$id[match(u$ticker, mae$ticker)]
  ud <- sal$ultimo_dia[match(u$id, sal$id)]
  eve$id <- mae$id[match(eve$ticker, mae$ticker)]
  data.frame(indicador = CALIDAD_D4,
             valor = c(B$n_scl, B$n_nyc, length(FE), sum(duplicated(x[, c("fecha", "ticker")])), sum(table(mae$id) > 1),
                       sum(!(FE %in% B$tc$fecha)), sum(!is.na(ud) & u$fecha > ud),
                       sum(eve$tipo == "SPLIT" & eve$id %in% cart$id), sum(eve$tipo == "DIVIDENDO" & eve$id %in% cart$id)))
}

# ---- 3. Riesgo y backtest (pauta D4; ventana = los v dias ANTERIORES a t, nunca incluye t) --------
leer_par4 <- function(dir) {
  p <- read.csv(file.path(dir, "parametros_riesgo.csv"), colClasses = c(inicio = "character"))
  exigir_columnas(p, c("alfa", "ventana", "inicio", "lambda", "garch_alfa", "garch_beta"), "parametros_riesgo.csv"); p
}
kupiec_lr <- function(I, alfa) {
  xl <- function(a, p) if (a == 0) 0 else a * log(p)
  T <- length(I); N <- sum(I); p0 <- 1 - alfa
  -2 * (xl(T - N, 1 - p0) + xl(N, p0) - xl(T - N, 1 - N / T) - xl(N, N / T))
}
christoffersen_ind <- function(I) {                          # LR de independencia de Christoffersen (1 gl)
  xl <- function(a, p) if (a == 0) 0 else a * log(p)
  a <- I[-length(I)]; b <- I[-1]
  n00 <- sum(a == 0 & b == 0); n01 <- sum(a == 0 & b == 1); n10 <- sum(a == 1 & b == 0); n11 <- sum(a == 1 & b == 1)
  p01 <- n01 / (n00 + n01); p11 <- if (n10 + n11 > 0) n11 / (n10 + n11) else 0; p1 <- (n01 + n11) / (n00 + n01 + n10 + n11)
  -2 * (xl(n00 + n10, 1 - p1) + xl(n01 + n11, p1) - (xl(n00, 1 - p01) + xl(n01, p01) + xl(n10, 1 - p11) + xl(n11, p11)))
}
riesgo_desde_retornos <- function(fecha, rp, par, rm) {
  alfa <- par$alfa; v <- par$ventana; lam <- par$lambda; ga <- par$garch_alfa; gb <- par$garch_beta
  usar <- fecha >= par$inicio; L <- -rp[usar]; f <- fecha[usar]; n <- length(L); r <- -L; rmu <- rm[usar]
  if (n <= 2 * v + 1) stop("Muy pocos dias desde 'inicio' para la ventana pedida")
  q <- function(x) unname(quantile(x, alfa, type = 7)); z <- qnorm(alfa)
  VH <- q(L); m <- mean(r); s <- sd(L)
  tt <- (v + 1):n; desde <- function(t) (t - v):(t - 1)               # ventana: dias t-v ... t-1
  vh <- vapply(tt, function(t) q(L[desde(t)]), 0)
  eh <- vapply(seq_along(tt), function(j) { x <- L[desde(tt[j])]; mean(x[x >= vh[j]]) }, 0)
  vn <- vapply(tt, function(t) { x <- L[desde(t)]; mean(x) + sd(x) * z }, 0)
  s0 <- var(r[1:v])
  s2 <- numeric(n); s2[v + 1] <- s0                                    # RiskMetrics
  for (t in (v + 2):n) s2[t] <- lam * s2[t - 1] + (1 - lam) * r[t - 1]^2
  g2 <- numeric(n); g2[v + 1] <- s0; om <- (1 - ga - gb) * s0           # GARCH(1,1) con parametros dados
  for (t in (v + 2):n) g2[t] <- om + ga * r[t - 1]^2 + gb * g2[t - 1]
  vr <- z * sqrt(s2[tt]); vg <- z * sqrt(g2[tt])
  s2n <- lam * s2[n] + (1 - lam) * r[n]^2; g2n <- om + ga * r[n]^2 + gb * g2[n]
  e <- rep(NA_real_, n); e[(v + 1):n] <- L[(v + 1):n] / sqrt(s2[(v + 1):n])   # perdidas estandarizadas (FHS)
  t2 <- (2 * v + 1):n
  vf <- vapply(t2, function(t) sqrt(s2[t]) * q(e[(t - v):(t - 1)]), 0)
  VFS <- sqrt(s2n) * q(e[(n - v + 1):n])
  Ih <- as.integer(L[tt] > vh); In <- as.integer(L[tt] > vn); Ir <- as.integer(L[tt] > vr); Ig <- as.integer(L[tt] > vg)
  If <- as.integer(L[t2] > vf)
  kup <- function(I) kupiec_lr(I, alfa)
  ind <- christoffersen_ind
  pv1 <- function(x) 1 - pchisq(x, 1); pv2 <- function(x) 1 - pchisq(x, 2)
  uc <- kup(Ih); li <- ind(Ih)
  Z2 <- sum(L[tt] * Ih / eh) / (length(tt) * (1 - alfa)) - 1
  val <- c(VH, mean(L[L >= VH]), -m + s * z, -m + s * dnorm(z) / (1 - alfa), z * sqrt(s2n), z * sqrt(g2n), VFS,
           n, prod(1 + r) - 1, length(tt), sum(Ih), sum(In), sum(Ir), sum(Ig),
           uc, pv1(uc), li, pv1(li), uc + li, pv2(uc + li),
           pv1(kup(Ir)), pv2(kup(Ir) + ind(Ir)), pv1(kup(Ig)), pv2(kup(Ig) + ind(Ig)),
           length(t2), sum(If), pv1(kup(If)), Z2,
           prod(1 + rmu) - 1, cov(r, rmu) / var(rmu), q(rmu - r))
  bt <- data.frame(fecha = f[tt], perdida = L[tt], var_hist = vh, es_hist = eh, var_normal = vn, var_rm = vr, var_garch = vg,
                   var_fhs = NA_real_, incumpl_hist = Ih, incumpl_normal = In, incumpl_rm = Ir, incumpl_garch = Ig, incumpl_fhs = NA_integer_)
  bt$var_fhs[match(t2, tt)] <- vf; bt$incumpl_fhs[match(t2, tt)] <- If
  list(riesgo = data.frame(metrica = METRICAS_D4, valor = val), backtest = bt)
}

# ---- 4. Cobertura y tasas (pauta D5) ------------------------------------------------------------------
leer_par5 <- function(dir) {
  p <- read.csv(file.path(dir, "parametros_D5.csv"), colClasses = c(fecha_valoracion = "character", inicio = "character"))
  exigir_columnas(p, c("fecha_valoracion", "inicio", "ventana", "lambda", "garch_alfa", "garch_beta", "S0", "k_put", "T",
                       "horizonte_dias", "N_binomial", "n_mc", "semilla_mc", "shock_pb"), "parametros_D5.csv"); p
}
nss_base <- function(m, t1, t2) { f1 <- (1 - exp(-m / t1)) / (m / t1)
  cbind(1, f1, f1 - exp(-m / t1), (1 - exp(-m / t2)) / (m / t2) - exp(-m / t2)) }
curva <- function(dir) {
  d <- read.csv(file.path(dir, "tasas_mercado.csv"), comment.char = "#", stringsAsFactors = FALSE)
  exigir_columnas(d, c("instrumento", "plazo", "unidad", "tasa", "convencion", "estado", "version"), "tasas_mercado.csv")
  filas <- nrow(d)
  d <- d[order(d$instrumento, -d$version), ]; antiguas <- sum(duplicated(d$instrumento)); d <- d[!duplicated(d$instrumento), ]
  stale <- sum(d$estado != "ok"); d <- d[d$estado == "ok", ]
  pct <- d$tasa > 0.3; y <- ifelse(pct, d$tasa / 100, d$tasa)          # % o decimal: ninguna tasa del Tesoro supera 30%
  m <- ifelse(d$unidad == "dias", d$plazo / 365, ifelse(d$unidad == "meses", d$plazo / 12, d$plazo))
  if (!all(d$unidad %in% c("dias", "meses", "anos"))) stop("tasas_mercado.csv: unidad de plazo desconocida")
  if (!all(d$convencion %in% c("continua", "efectiva_anual", "nominal_semestral"))) stop("tasas_mercado.csv: convencion desconocida")
  z <- ifelse(d$convencion == "continua", y, ifelse(d$convencion == "efectiva_anual", log(1 + y), 2 * log(1 + y / 2)))  # la columna manda, no la nota del proveedor
  mejor <- list(sse = Inf)
  for (t1 in seq(0.25, 5, by = 0.25)) for (t2 in seq(5.5, 20, by = 0.5)) {
    X <- nss_base(m, t1, t2); b <- qr.coef(qr(X), z); sse <- sum((z - X %*% b)^2)
    if (sse < mejor$sse - 1e-18) mejor <- list(sse = sse, b = unname(b), t1 = t1, t2 = t2)
  }
  mejor$rmse_pb <- sqrt(mejor$sse / length(z)) * 1e4
  mejor$z <- function(t) as.vector(nss_base(t, mejor$t1, mejor$t2) %*% mejor$b)
  mejor$calidad <- c(filas, antiguas, stale, length(z), sum(pct), sum(d$unidad == "dias"), sum(d$unidad == "meses"),
                     sum(d$convencion == "continua"), sum(d$convencion == "efectiva_anual"), sum(d$convencion == "nominal_semestral"))
  mejor
}
bonos <- function(dir, cv, par) {
  b <- read.csv(file.path(dir, "bonos_fondo.csv"), colClasses = c(bono = "character", vencimiento = "character"))
  exigir_columnas(b, c("bono", "nominal_usd_mm", "cupon_anual_pct", "frecuencia", "vencimiento"), "bonos_fondo.csv")
  fv <- as.Date(par$fecha_valoracion); vig <- as.Date(b$vencimiento) > fv
  flujos <- do.call(rbind, lapply(which(vig), function(i) {
    f <- b$frecuencia[i]; venc <- as.Date(b$vencimiento[i])
    fe <- seq(venc, by = paste0("-", 12 / f, " months"), length.out = 400); fe <- fe[fe > fv]
    cup <- b$nominal_usd_mm[i] * b$cupon_anual_pct[i] / 100 / f
    data.frame(t = as.numeric(fe - fv) / 365, cf = cup + ifelse(fe == venc, b$nominal_usd_mm[i], 0))
  }))
  zt <- cv$z(flujos$t)
  P <- function(s) sum(flujos$cf * exp(-(zt + s) * flujos$t))
  h <- 1e-4; P0 <- P(0); Pu <- P(h); Pd <- P(-h); sh <- par$shock_pb / 1e4
  D <- (Pd - Pu) / (2 * P0 * h); C <- (Pu + Pd - 2 * P0) / (P0 * h^2)
  list(val = c(sum(vig), P0, D, C, (Pd - Pu) / 2, P(sh) / P0 - 1, -D * sh, -D * sh + 0.5 * C * sh^2), vencidos = sum(!vig))
}
bs <- function(S, K, r, q, s, T) { d1 <- (log(S / K) + (r - q + s^2 / 2) * T) / (s * sqrt(T)); d2 <- d1 - s * sqrt(T)
  list(put = K * exp(-r * T) * pnorm(-d2) - S * exp(-q * T) * pnorm(-d1),
       call = S * exp(-q * T) * pnorm(d1) - K * exp(-r * T) * pnorm(d2), d1 = d1, d2 = d2) }
opciones <- function(ser, par, r) {
  fv <- par$fecha_valoracion
  usar <- ser$fecha >= par$inicio & ser$fecha <= fv                      # solo informacion hasta la fecha de valoracion
  rp <- ser$rp_precio[usar]                                              # sigma con retornos de PRECIO (el dividendo va en q)
  dv <- (ser$rp - ser$rp_precio)[usar]
  n <- length(rp); v <- par$ventana; lam <- par$lambda; a <- par$garch_alfa; b <- par$garch_beta; h <- par$horizonte_dias
  if (n < v + 2 || n < 252) stop("Muy pocos dias entre 'inicio' y la fecha de valoracion")
  s_hist <- sd(rp[(n - v + 1):n]) * sqrt(252)
  s0 <- var(rp[1:v]); s2 <- g2 <- numeric(n); s2[v + 1] <- g2[v + 1] <- s0; om <- (1 - a - b) * s0
  for (t in (v + 2):n) { s2[t] <- lam * s2[t - 1] + (1 - lam) * rp[t - 1]^2; g2[t] <- om + a * rp[t - 1]^2 + b * g2[t - 1] }
  s2n <- lam * s2[n] + (1 - lam) * rp[n]^2; g2n <- om + a * rp[n]^2 + b * g2[n]
  phi <- a + b; vbar <- s0 + (g2n - s0) * (1 - phi^h) / (h * (1 - phi))
  s_ewma <- sqrt(252 * s2n); s_g <- sqrt(252 * vbar)
  q <- log(1 + sum(dv[(n - 251):n]))
  S <- par$S0; K <- par$k_put * S; T <- par$T; N <- par$N_binomial
  o <- bs(S, K, r, q, s_g, T)
  dt <- T / N; u <- exp(s_g * sqrt(dt)); dd <- 1 / u; p <- (exp((r - q) * dt) - dd) / (u - dd); j <- 0:N
  bin <- exp(-r * T) * sum(dbinom(j, N, p) * pmax(K - S * u^j * dd^(N - j), 0))
  set.seed(par$semilla_mc); Z <- rnorm(par$n_mc / 2); mu <- (r - q - s_g^2 / 2) * T; sT <- s_g * sqrt(T)
  pay <- 0.5 * (pmax(K - S * exp(mu + sT * Z), 0) + pmax(K - S * exp(mu - sT * Z), 0))
  kc <- uniroot(function(k) bs(S, k, r, q, s_g, T)$call - o$put, c(S, 10 * S), tol = 1e-12)$root
  c(n, q, s_hist, s_ewma, s_g,
    o$put, o$call, o$call - o$put - (S * exp(-q * T) - K * exp(-r * T)), bin,
    exp(-r * T) * mean(pay), exp(-r * T) * sd(pay) / sqrt(length(pay)),
    -exp(-q * T) * pnorm(-o$d1), exp(-q * T) * dnorm(o$d1) / (S * s_g * sqrt(T)), S * exp(-q * T) * dnorm(o$d1) * sqrt(T) / 100,
    pnorm(-o$d2), bs(S, K, r, q, s_hist, T)$put, bs(S, K, r, q, s_ewma, T)$put, (S - K + o$put * exp(r * T)) / S, kc)
}
resolver_d5 <- function(dir, ser) {
  par <- leer_par5(dir)
  cv <- curva(dir); r <- cv$z(par$T); bo <- bonos(dir, cv, par)
  val <- c(cv$b, cv$t1, cv$t2, cv$rmse_pb, r, opciones(ser, par, r), bo$val)
  list(resultados = data.frame(metrica = METRICAS_D5, valor = val),
       calidad = data.frame(indicador = CALIDAD_D5, valor = c(cv$calidad, bo$vencidos)))
}

# ---- 5. Habilidad o suerte y modelos de volatilidad (propio, desde el enunciado del D6) -----------------
leer_par6 <- function(dir) {
  p <- read.csv(file.path(dir, "parametros_D6.csv"), colClasses = c(inicio = "character", fin_estimacion = "character"))
  exigir_columnas(p, c("inicio", "fin_estimacion", "alfa", "ventana", "lambda", "garch_alfa_d4", "garch_beta_d4"), "parametros_D6.csv"); p
}
# tbill_3m.csv: DATE (mm/dd/aaaa en la base del curso, sin orden), DTB3 (% anual; "." = sin dato).
leer_tbill <- function(dir) {
  d <- read.csv(file.path(dir, "tbill_3m.csv"), colClasses = "character", strip.white = TRUE)
  exigir_columnas(d, c("DATE", "DTB3"), "tbill_3m.csv")
  s <- d$DATE; p <- strsplit(s, "[/-]")
  a <- as.integer(vapply(p, `[`, "", 1)); b <- as.integer(vapply(p, `[`, "", 2)); cc <- vapply(p, `[`, "", 3)
  if (all(nchar(vapply(p, `[`, "", 1)) == 4)) fmt <- "%Y-%m-%d"                               # aaaa-mm-dd o aaaa/mm/dd
  else if (max(a) <= 12 && max(b) > 12) fmt <- "%m-%d-%Y"                                     # mm/dd/aaaa
  else if (max(a) > 12 && max(b) <= 12) fmt <- "%d-%m-%Y"                                     # dd/mm/aaaa
  else stop("tbill_3m.csv: no puedo distinguir mm/dd de dd/mm en las fechas")
  iso <- if (fmt == "%Y-%m-%d") paste(vapply(p, `[`, "", 1), vapply(p, `[`, "", 2), vapply(p, `[`, "", 3), sep = "-")
         else paste(a, b, cc, sep = "-")
  f <- as.Date(iso, format = fmt)
  if (anyNA(f)) stop("tbill_3m.csv: fechas que no se pueden leer con el formato detectado")
  if (min(f) < as.Date("1900-01-01") || max(f) > as.Date("2100-01-01")) stop("tbill_3m.csv: anios fuera de 1900-2100")
  v <- suppressWarnings(as.numeric(gsub(",", ".", d$DTB3, fixed = TRUE)))                    # "." y vacios -> NA
  list(f = f, v = v, filas = nrow(d), faltantes = sum(is.na(v)))
}
tasa_libre <- function(tb, fecha) {                         # rf_t = DTB3/100/252 con la ultima cotizacion valida en o antes de la fecha
  ok <- !is.na(tb$v); f <- tb$f[ok]; v <- tb$v[ok]
  o <- order(f, method = "radix"); f <- f[o]; v <- v[o]
  k <- !duplicated(f, fromLast = TRUE); f <- f[k]; v <- v[k]  # si una fecha viniera repetida, vale la ultima fila del archivo
  fd <- as.Date(fecha); i <- findInterval(as.numeric(fd), as.numeric(f))
  list(rf = ifelse(i > 0, v[pmax(i, 1)] / 100 / 252, NA_real_), mismo_dia = fd %in% f)
}
nw_media <- function(e, L) {                               # varianza de largo plazo de e (media) con Bartlett
  n <- length(e); d <- e - mean(e); g0 <- sum(d * d) / n; V <- g0
  if (L >= 1) for (j in 1:L) V <- V + 2 * (1 - j / (L + 1)) * (sum(d[(j + 1):n] * d[1:(n - j)]) / n)
  V
}
ols_nw <- function(y, xm, L) {
  n <- length(y); X <- cbind(1, xm); XtXi <- solve(crossprod(X)); b <- as.vector(XtXi %*% crossprod(X, y))
  u <- as.vector(y - X %*% b)
  se_c <- sqrt(diag(XtXi) * sum(u^2) / (n - 2))            # error estandar clasico
  Xu <- X * u; Sh <- crossprod(Xu)                         # sum u_t^2 x_t x_t'
  if (L >= 1) for (j in 1:L) { G <- crossprod(Xu[(j + 1):n, , drop = FALSE], Xu[1:(n - j), , drop = FALSE])
    Sh <- Sh + (1 - j / (L + 1)) * (G + t(G)) }            # sin correccion por grados de libertad
  se_n <- sqrt(diag(XtXi %*% Sh %*% XtXi))
  list(b = b, se_c = se_c, se_nw = se_n)
}
garch_ll <- function(r, a, b, s0) {                        # log-verosimilitud normal, media cero, sigma2_1 = s0
  h <- numeric(length(r)); h[1] <- s0; om <- (1 - a - b) * s0
  for (t in seq_along(r)[-1]) h[t] <- om + a * r[t - 1]^2 + b * h[t - 1]
  -0.5 * sum(log(2 * pi) + log(h) + r^2 / h)
}
resolver_d6 <- function(ser, par, tb) {
  usar <- ser$fecha >= par$inicio
  fu <- ser$fecha[usar]; r <- ser$rp[usar]; rmk <- ser$rm[usar]
  tl <- tasa_libre(tb, fu); rf <- tl$rf
  if (anyNA(rf)) stop("Hay dias del fondo desde 'inicio' sin ninguna cotizacion valida de DTB3 en o antes de su fecha")
  is <- fu <= par$fin_estimacion; n <- sum(is)
  v <- par$ventana
  if (n < 30 || n >= length(r) || n < v) stop("Muestra dentro/fuera de muestra inconsistente con fin_estimacion o ventana")
  e <- (r - rf)[is]; em <- (rmk - rf)[is]; ebar <- mean(e)
  # (a) t clasico y t Newey-West de la media del exceso
  L <- floor(4 * (n / 100)^(2 / 9))
  t_cl <- ebar / (sd(e) / sqrt(n)); t_nw <- ebar / sqrt(nw_media(e, L) / n)
  # (b) alfa y beta por MCO, con error estandar clasico y de Newey-West
  fit <- ols_nw(e, em, L)
  # (c) GARCH(1,1) por grilla (log-verosimilitud normal, media cero, sobre r)
  r_is <- r[is]; s0 <- var(r_is)
  ia <- rep(1:30, each = 49); ib <- rep(50:98, times = 30)             # alfa lento, beta rapido: empate -> primero en ese orden
  k <- (ia + ib) <= 99                                                 # alfa + beta < 0,995 (aritmetica entera en centesimas)
  A <- ia[k] / 100; Bt <- ib[k] / 100; K <- length(A)
  h <- rep(s0, K); ll <- numeric(K); omv <- (1 - A - Bt) * s0
  for (t in seq_len(n)) { r2 <- r_is[t]^2; ll <- ll + (log(h) + r2 / h); h <- omv + A * r2 + Bt * h }
  ll <- -0.5 * (n * log(2 * pi) + ll)
  j <- which.max(ll); ga <- A[j]; gb <- Bt[j]; pers <- ga + gb
  ll_d4 <- garch_ll(r_is, par$garch_alfa_d4, par$garch_beta_d4, s0)
  hrm <- numeric(n); hrm[1] <- s0; for (t in 2:n) hrm[t] <- par$lambda * hrm[t - 1] + (1 - par$lambda) * r_is[t - 1]^2
  ll_rm <- -0.5 * sum(log(2 * pi) + log(hrm) + r_is^2 / hrm)
  # (d) validacion fuera de muestra: pronostico de t con informacion hasta t-1; las recursiones parten el primer dia con s0
  N <- length(r); om <- (1 - ga - gb) * s0
  hg <- numeric(N); hg[1] <- s0; he <- numeric(N); he[1] <- s0
  for (t in 2:N) { hg[t] <- om + ga * r[t - 1]^2 + gb * hg[t - 1]; he[t] <- par$lambda * he[t - 1] + (1 - par$lambda) * r[t - 1]^2 }
  oos <- which(!is)
  hh <- vapply(oos, function(t) var(r[(t - v):(t - 1)]), 0)            # ultimos 'ventana' retornos anteriores a t
  ql <- function(hv) mean(log(hv) + r[oos]^2 / hv)
  q_h <- ql(hh); q_e <- ql(he[oos]); q_g <- ql(hg[oos])
  mejor <- which.min(c(q_h, q_e, q_g))
  Ig <- as.integer(-r[oos] > qnorm(par$alfa) * sqrt(hg[oos]))
  kp <- 1 - pchisq(kupiec_lr(Ig, par$alfa), 1)
  vol_sig <- sqrt(252 * (om + ga * r[N]^2 + gb * hg[N]))
  val <- c(n, ebar, t_cl, L, t_nw, 252 * fit$b[1], fit$b[2], fit$b[1] / fit$se_c[1], fit$b[1] / fit$se_nw[1], fit$b[2] / fit$se_nw[2],
           ga, gb, pers, log(0.5) / log(pers), ll[j], ll_d4, ll_rm, length(oos), q_h, q_e, q_g, mejor, sum(Ig), kp, vol_sig)
  fondo_ok <- !tl$mismo_dia                                            # dias del fondo desde inicio sin cotizacion valida ese mismo dia
  cal <- c(tb$filas, tb$faltantes, sum(fondo_ok), mean(rf[is]) * 252 * 100)
  list(resultados = data.frame(metrica = METRICAS_D6, valor = val), calidad = data.frame(indicador = CALIDAD_D6, valor = cal),
       aux = list(ll_grilla = ll, A = A, B = Bt, hg = hg, he = he, hh = hh, rf = rf, e = e, em = em))
}


# ---- 6. Cifras del memo y avisos de calidad (todo se calcula aqui; nada se escribe a mano en el memo) --------------
saltos_sin_evento <- function(ser, cart, par4, umbral = 0.30) {   # retornos individuales |r|>umbral de la cartera sin split en el archivo de eventos
  x <- ser$x; x <- x[x$id %in% cart$id & !is.na(x$r_total) & x$fecha >= par4$inicio & abs(x$r_total) > umbral & x$k == 1, ]
  data.frame(id = x$id, ticker = x$ticker, fecha = x$fecha, retorno = x$r_total, peso = cart$peso[match(x$id, cart$id)],
             aporte_cartera = x$r_total * cart$peso[match(x$id, cart$id)], razon_precio_previo = 1 / (1 + x$r_total))
}
cifras_memo <- function(carpeta_datos, ser, r4, r5, r6) {
  g4 <- function(m) r4$riesgo$valor[r4$riesgo$metrica == m]; g5 <- function(m) r5$resultados$valor[r5$resultados$metrica == m]
  g6 <- function(m) r6$resultados$valor[r6$resultados$metrica == m]
  p4 <- leer_par4(carpeta_datos); p5 <- leer_par5(carpeta_datos); p6 <- leer_par6(carpeta_datos)
  bt <- r4$backtest; nb <- nrow(bt); alfa <- p4$alfa
  cf <- list()
  add <- function(nombre, valor, origen) cf[[length(cf) + 1]] <<- data.frame(cifra = nombre, valor = valor, origen = origen)
  # (1) perdida diaria y modelo de VaR segun backtest
  modelos <- c("hist", "normal", "rm", "garch")
  for (m in modelos) {
    I <- bt[[paste0("incumpl_", m)]]; lr <- kupiec_lr(I, alfa)
    add(paste0("BT_INCUMPL_", toupper(m)), sum(I), paste0("backtest_D4.csv: suma de incumpl_", m))
    add(paste0("KUPIEC_PVALOR_", toupper(m)), 1 - pchisq(lr, 1), paste0("kupiec_lr(incumpl_", m, ", alfa)"))
    add(paste0("CHRIST_PVALOR_CC_", toupper(m)), 1 - pchisq(lr + christoffersen_ind(I), 2), paste0("kupiec + christoffersen_ind(incumpl_", m, ")"))
  }
  If <- bt$incumpl_fhs[!is.na(bt$incumpl_fhs)]
  add("CHRIST_PVALOR_CC_FHS", 1 - pchisq(kupiec_lr(If, alfa) + christoffersen_ind(If), 2), "kupiec + christoffersen_ind(incumpl_fhs)")
  add("BT_ESPERADOS", nb * (1 - alfa), "BT_N_OBS * (1 - alfa)")
  add("BT_ESPERADOS_FHS", length(If) * (1 - alfa), "BT_N_OBS_FHS * (1 - alfa)")
  cc <- c(HIST = 1 - pchisq(kupiec_lr(bt$incumpl_hist, alfa) + christoffersen_ind(bt$incumpl_hist), 2),
          NORMAL = 1 - pchisq(kupiec_lr(bt$incumpl_normal, alfa) + christoffersen_ind(bt$incumpl_normal), 2),
          RM = g4("CHRIST_PVALOR_CC_RM"), GARCH = g4("CHRIST_PVALOR_CC_GARCH"))
  ku <- c(HIST = g4("KUPIEC_PVALOR"), NORMAL = 1 - pchisq(kupiec_lr(bt$incumpl_normal, alfa), 1), RM = g4("KUPIEC_PVALOR_RM"), GARCH = g4("KUPIEC_PVALOR_GARCH"))
  elegibles <- names(cc)[ku > 0.05]                                    # regla: Kupiec no rechaza al 5% y, entre ellos, el mayor p-valor conjunto (CC)
  rec <- if (length(elegibles)) elegibles[which.max(cc[elegibles])] else NA_character_
  add("MODELO_VAR_RECOMENDADO", match(rec, c("HIST", "NORMAL", "RM", "GARCH")), "1=HIST; 2=NORMAL; 3=RM; 4=GARCH. Regla: mayor p-valor CC entre los modelos con Kupiec > 0,05")
  # (2) cobertura y bonos
  S0 <- p5$S0
  add("PRIMA_PUT_PCT_S0", 100 * g5("BS_PUT") / S0, "100 * BS_PUT / S0 (resultados_D5.csv)")
  add("ALZA_MAX_COLLAR_PCT", 100 * (g5("COLLAR_K_CALL") / S0 - 1), "100 * (COLLAR_K_CALL / S0 - 1)")
  add("PERDIDA_BONOS_USD_MM", g5("VALOR_BONOS") * -g5("CAMBIO_SHOCK_REAL"), "VALOR_BONOS * -CAMBIO_SHOCK_REAL (resultados_D5.csv)")
  usar <- ser$fecha >= p5$inicio & ser$fecha <= p5$fecha_valoracion; rpx <- ser$rp_precio[usar]; h <- p5$horizonte_dias; nn <- length(rpx)
  cum <- vapply(1:(nn - h + 1), function(i) prod(1 + rpx[i:(i + h - 1)]) - 1, 0)
  add("FREC_HIST_VENTANAS_BAJO_STRIKE", mean(cum < p5$k_put - 1), "fraccion de ventanas moviles de horizonte_dias con retorno de precio < k_put - 1")
  add("N_VENTANAS_HIST_HORIZONTE", length(cum), "ventanas moviles de horizonte_dias entre inicio y fecha_valoracion")
  add("PAGO_PROMEDIO_PUT_HIST_PCT_S0", 100 * mean(pmax(p5$k_put - (1 + cum), 0)), "100 * media de max(k_put - (1 + retorno de la ventana), 0) en las ventanas moviles (sin descontar)")
  add("RET_VENTANA_HORIZONTE_MEDIA_PCT", 100 * mean(cum), "media de los retornos de precio de las ventanas moviles")
  # (3) habilidad o suerte
  add("EXCESO_ANUAL_PCT", 100 * 252 * g6("MEDIA_EXCESO"), "100 * 252 * MEDIA_EXCESO (resultados_D6.csv)")
  add("ALFA_ANUAL_PCT", 100 * g6("ALFA_ANUAL"), "100 * ALFA_ANUAL (resultados_D6.csv)")
  add("T_CRITICO_5PCT", qnorm(0.975), "qnorm(0,975)")
  invisible(do.call(rbind, cf))
}

# ---- 7. Programa principal ------------------------------------------------------------------------------
ejecutar_E3 <- function(carpeta_datos, rut, carpeta_salida, verbose = TRUE) {
  say <- function(...) if (verbose) cat(format(Sys.time(), "%H:%M:%S"), "-", ..., "\n")
  t0 <- Sys.time()
  if (!dir.exists(carpeta_datos)) stop("No existe la carpeta de datos: ", carpeta_datos)
  req <- c("maestro_emisores.csv", "precios_SCL.csv", "precios_NYC.csv", "tipo_cambio.csv", "eventos_corporativos.csv", "salidas_de_bolsa.csv",
           "parametros_riesgo.csv", "tasas_mercado.csv", "bonos_fondo.csv", "parametros_D5.csv", "tbill_3m.csv", "parametros_D6.csv", "carteras_E3.csv")
  falt <- req[!file.exists(file.path(carpeta_datos, req))]
  if (length(falt)) stop("En la carpeta de datos '", carpeta_datos, "' faltan: ", paste(falt, collapse = ", "),
                         ". Los 13 archivos de la base deben estar directamente dentro de esa carpeta (no en una subcarpeta).")
  say("RUT:", normalizar_rut(rut))
  cart <- leer_cartera(carpeta_datos, rut)
  say("Cartera:", nrow(cart), "emisores, suma de pesos =", format(sum(cart$peso), digits = 10))
  B <- leer_bases(carpeta_datos); say("Bases leidas:", B$n_scl, "filas SCL,", B$n_nyc, "filas NYC")
  ser <- construir_series(B, cart); say("Series de retornos listas:", length(ser$fecha), "dias del fondo")
  p4 <- leer_par4(carpeta_datos); r4 <- riesgo_desde_retornos(ser$fecha, ser$rp, p4, ser$rm); say("D4 listo")
  r5 <- resolver_d5(carpeta_datos, ser); say("D5 listo")
  r6 <- resolver_d6(ser, leer_par6(carpeta_datos), leer_tbill(carpeta_datos)); say("D6 listo")
  todo <- rbind(r4$riesgo, r5$resultados, r6$resultados)
  pick <- function(nm, df) df$valor[match(nm, df$metrica)]
  src <- c(rep("D4", 10), rep("D5", 10), rep("D6", 10))
  val <- vapply(seq_along(METRICAS_E3), function(i) pick(METRICAS_E3[i], list(D4 = r4$riesgo, D5 = r5$resultados, D6 = r6$resultados)[[src[i]]]), 0)
  out <- data.frame(metrica = METRICAS_E3, valor = val)
  if (any(!is.finite(out$valor))) warning("Metricas no finitas: ", paste(out$metrica[!is.finite(out$valor)], collapse = ","))
  dir.create(carpeta_salida, showWarnings = FALSE, recursive = TRUE)
  if (!dir.exists(carpeta_salida)) stop("No pude crear la carpeta de salida: ", carpeta_salida)
  escribir_csv(out, file.path(carpeta_salida, "resultados_E3.csv"))
  escribir_csv(r4$riesgo, file.path(carpeta_salida, "riesgo_D4.csv")); escribir_csv(r4$backtest, file.path(carpeta_salida, "backtest_D4.csv"))
  escribir_csv(calidad_datos(B, cart), file.path(carpeta_salida, "calidad_datos_D4.csv"))
  escribir_csv(r5$resultados, file.path(carpeta_salida, "resultados_D5.csv")); escribir_csv(r5$calidad, file.path(carpeta_salida, "calidad_tasas_D5.csv"))
  escribir_csv(r6$resultados, file.path(carpeta_salida, "resultados_D6.csv")); escribir_csv(r6$calidad, file.path(carpeta_salida, "calidad_D6.csv"))
  escribir_csv(cart, file.path(carpeta_salida, "cartera_usada.csv"))
  escribir_csv(saltos_sin_evento(ser, cart, p4), file.path(carpeta_salida, "saltos_sin_evento_D4.csv"))
  escribir_csv(cifras_memo(carpeta_datos, ser, r4, r5, r6), file.path(carpeta_salida, "cifras_memo_E3.csv"))
  say("Listo en", format(round(as.numeric(difftime(Sys.time(), t0, units = "secs")), 1)), "s ->", file.path(carpeta_salida, "resultados_E3.csv"))
  invisible(list(out = out, r4 = r4, r5 = r5, r6 = r6, ser = ser, cart = cart, B = B))
}

# ---- 8. Puntos de entrada: (a) Rscript con 3 argumentos; (b) boton "Source" de RStudio / source() (corre solo, sin preguntar) -----------
dir_script <- function() {                                  # carpeta de este script, sin setwd() ni rutas fijas
  for (f in sys.frames()) if (is.environment(f) && !is.null(f$ofile)) return(dirname(normalizePath(f$ofile, mustWork = FALSE)))
  a <- grep("^--file=", commandArgs(FALSE), value = TRUE)
  if (length(a)) return(dirname(normalizePath(gsub("~+~", " ", sub("^--file=", "", a[1]), fixed = TRUE), mustWork = FALSE)))
  getwd()
}
RUT_POR_DEFECTO <- "21477337-6"                          # RUT del autor (solo para el modo Source); con Rscript el RUT siempre se pasa como argumento
modo_fuente <- function() {                                 # con Source: busca la base, pide el RUT y escribe en 'salida' junto al script
  opcion <- function(n) {                                   # se puede fijar de antemano con una variable E3_DATOS / E3_RUT / E3_SALIDA o una variable de entorno
    if (exists(n, envir = globalenv(), inherits = FALSE)) return(as.character(get(n, envir = globalenv())))
    v <- Sys.getenv(n); if (nzchar(v)) v else NA_character_
  }
  aqui <- dir_script(); datos <- opcion("E3_DATOS")
  if (is.na(datos)) {                                       # carpeta con carteras_E3.csv: junto al script, dentro de el (1-2 niveles) o junto a su carpeta
    raices <- unique(normalizePath(c(aqui, dirname(aqui), if (normalizePath(getwd(), mustWork = FALSE) != normalizePath("~", mustWork = FALSE)) getwd()), mustWork = FALSE))
    cand <- unique(unlist(lapply(raices, function(r) {         # orden de prioridad: primero la carpeta del script y lo que tiene dentro, despues lo de al lado, al final la carpeta actual
      n1 <- list.dirs(r, recursive = FALSE); c(r, n1, unlist(lapply(n1, list.dirs, recursive = FALSE)))
    })))
    cand <- cand[file.exists(file.path(cand, "carteras_E3.csv")) & file.exists(file.path(cand, "maestro_emisores.csv"))]
    if (length(cand)) { datos <- cand[1]; if (length(cand) > 1) message("Hay ", length(cand), " carpetas con la base; se usa la primera encontrada: ", datos) }
    else if (interactive()) {
      message("No encontre la carpeta de datos junto al script. Elija cualquier archivo DENTRO de la carpeta con los 13 archivos de la base.")
      datos <- dirname(file.choose())
    } else stop("No encuentro la carpeta de datos (con carteras_E3.csv). Defina E3_DATOS o use: Rscript herramienta_E3.R <carpeta_datos> <RUT> <carpeta_salida>")
  }
  rut <- opcion("E3_RUT")
  if (is.na(rut)) rut <- RUT_POR_DEFECTO                    # con Source corre de inmediato con este RUT; para otro: E3_RUT <- "12345678-9" antes de Source
  salida <- opcion("E3_SALIDA"); if (is.na(salida)) salida <- file.path(aqui, "salida")
  message("Datos: ", datos, "\nRUT: ", rut, "\nSalida: ", salida)
  res <- ejecutar_E3(datos, rut, salida)
  print(res$out, digits = 8, row.names = FALSE)
  assign("E3_resultado", res, envir = globalenv())          # por si se quiere inspeccionar despues desde la consola
  invisible(res)
}
.e3_args <- commandArgs(trailingOnly = TRUE)
if (sys.nframe() == 0L && length(.e3_args) == 3L) {         # (a) Rscript herramienta_E3.R <carpeta_datos> <RUT> <carpeta_salida>
  res <- ejecutar_E3(.e3_args[1], .e3_args[2], .e3_args[3])
  print(res$out, digits = 8, row.names = FALSE)
} else if (interactive() || nzchar(Sys.getenv("E3_AUTO"))) {  # (b) boton Source de RStudio o source() desde la consola
  modo_fuente()
} else if (sys.nframe() == 0L) {
  stop("Uso: Rscript herramienta_E3.R <carpeta_datos> <RUT> <carpeta_salida>")
}
