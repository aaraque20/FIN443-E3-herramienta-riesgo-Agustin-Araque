# Pruebas de propiedades de la herramienta (ver LEEME.md, "Como la verifique").
# Uso: Rscript verificaciones/propiedades.R <carpeta_datos> <RUT>
#   1) Look-ahead D4: perturbar el retorno de un dia k; el VaR del dia k no cambia y el del dia k+1 si (7 posiciones, incl. bordes).
#   2) Look-ahead D6: perturbar r de un dia fuera de muestra; los pronosticos (hist, EWMA, GARCH) de ese dia no cambian, los del siguiente si.
#   3) Newey-West contra sandwich::NeweyWest (solo si el paquete sandwich esta instalado) y L = 0.
a <- commandArgs(TRUE); if (length(a) != 2) stop("Uso: Rscript propiedades.R <carpeta_datos> <RUT>")
ca <- grep("^--file=", commandArgs(FALSE), value = TRUE); aqui <- if (length(ca)) dirname(sub("^--file=", "", ca[1])) else "."
source(file.path(aqui, "..", "herramienta_E3.R"))
res <- ejecutar_E3(a[1], a[2], file.path(tempdir(), "salida_propiedades"), verbose = FALSE); ser <- res$ser
p4 <- leer_par4(a[1]); p6 <- leer_par6(a[1]); tb <- leer_tbill(a[1]); fallas <- 0
chequeo <- function(cond, msg) { cat(if (isTRUE(cond)) "[OK]   " else "[FALLA]", msg, "\n"); if (!isTRUE(cond)) fallas <<- fallas + 1 }
base4 <- riesgo_desde_retornos(ser$fecha, ser$rp, p4, ser$rm)$backtest; v <- p4$ventana; usar <- which(ser$fecha >= p4$inicio)
cols <- c("var_hist", "es_hist", "var_normal", "var_rm", "var_garch")
for (k in c(v + 1, v + 2, v + 50, v + 250, 2 * v + 1, 2 * v + 2, length(usar) - 1)) {
  s2 <- ser$rp; s2[usar[k]] <- s2[usar[k]] - 0.2
  b2 <- riesgo_desde_retornos(ser$fecha, s2, p4, ser$rm)$backtest; i <- k - v
  cambia <- function(j) any(abs(unlist(b2[j, cols]) - unlist(base4[j, cols])) > 1e-14)
  chequeo(!cambia(i) && cambia(i + 1), sprintf("D4 look-ahead: dia %d de la muestra: VaR del dia no cambia y el del dia siguiente si", k))
}
usar6 <- which(ser$fecha >= p6$inicio); n <- sum(ser$fecha[usar6] <= p6$fin_estimacion); a0 <- resolver_d6(ser, p6, tb)$aux
for (j in c(1, 2, 100)) {
  t <- n + j; s2 <- ser; s2$rp[usar6[t]] <- s2$rp[usar6[t]] - 0.2; r2 <- resolver_d6(s2, p6, tb)$aux
  chequeo(r2$hg[t] == a0$hg[t] && r2$he[t] == a0$he[t] && r2$hh[j] == a0$hh[j] && r2$hg[t + 1] != a0$hg[t + 1] && r2$he[t + 1] != a0$he[t + 1] && r2$hh[j + 1] != a0$hh[j + 1],
          sprintf("D6 look-ahead: dia fuera de muestra %d: pronosticos del dia no cambian y los del siguiente si", j))
}
e <- a0$e; em <- a0$em; nn <- length(e); L <- floor(4 * (nn / 100)^(2 / 9)); r6 <- resolver_d6(ser, p6, tb)$resultados
chequeo(abs(mean(e) / sqrt(nw_media(e, 0) / nn) / r6$valor[3] - 1) < 0.01, "Newey-West con L = 0 se acerca al t clasico (<1%)")
if (requireNamespace("sandwich", quietly = TRUE)) {
  fit <- lm(e ~ em); vv <- sandwich::NeweyWest(fit, lag = L, prewhite = FALSE, adjust = FALSE)
  chequeo(abs(coef(fit)[1] / sqrt(vv[1, 1]) / r6$valor[9] - 1) < 1e-9 && abs(coef(fit)[2] / sqrt(vv[2, 2]) / r6$valor[10] - 1) < 1e-9, "t Newey-West de alfa y beta coinciden con sandwich::NeweyWest (1e-9)")
} else cat("[AVISO] sandwich no esta instalado: se omite la comparacion con el paquete (install.packages('sandwich') para correrla)\n")
cat("\nFallas:", fallas, "\n"); if (fallas > 0) quit(status = 1)
