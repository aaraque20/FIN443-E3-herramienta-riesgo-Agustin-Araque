# probar_todos_los_RUT.R  -- prueba propia (NO es el verificador del profesor)
# Corre la herramienta con cada RUT de carteras_E3.csv y revisa las salidas.
#
# Con RStudio: abra este archivo y apriete Source (prueba 5 RUT, ~2 min).
# Con Terminal (desde la carpeta que contiene herramienta_E3.R):
#   Rscript verificaciones/probar_todos_los_RUT.R <carpeta_base> [n_ruts]
# Ejemplos:
#   Rscript verificaciones/probar_todos_los_RUT.R base_E3        # todos los RUT (~10-20 min)
#   Rscript verificaciones/probar_todos_los_RUT.R base_E3 5      # solo 5 RUT (~2 min)
# Solo R base; no modifica la base; escribe en una carpeta temporal.

a <- commandArgs(trailingOnly = TRUE)

# --- ubicar este script (Rscript o Source) ---------------------------------
dir_este <- local({
  f <- sub("^--file=", "", grep("^--file=", commandArgs(FALSE), value = TRUE))
  if (!length(f)) f <- tryCatch(sys.frame(1)$ofile, error = function(e) NULL)
  if (length(f) && !is.null(f)) dirname(normalizePath(f, mustWork = FALSE)) else getwd()
})
# --- herramienta_E3.R: carpeta actual, o la carpeta de arriba de este script ---
herr <- NA_character_
for (c1 in c(file.path(getwd(), "herramienta_E3.R"), file.path(dir_este, "herramienta_E3.R"),
             file.path(dirname(dir_este), "herramienta_E3.R")))
  if (file.exists(c1)) { herr <- normalizePath(c1); break }
if (is.na(herr)) stop("No encuentro herramienta_E3.R (corra desde su carpeta o deje este script en verificaciones/)")
# --- carpeta de la base: argumento 1, o busqueda automatica ----------------
if (length(a) >= 1) {
  base <- normalizePath(a[1], mustWork = TRUE)
} else {
  d0 <- dirname(herr); base <- NA_character_
  for (c1 in c(getwd(), file.path(getwd(), "base_E3"), d0, file.path(d0, "base_E3"), file.path(dirname(d0), "base_E3")))
    if (file.exists(file.path(c1, "carteras_E3.csv"))) { base <- normalizePath(c1); break }
  if (is.na(base)) stop("No encuentro carteras_E3.csv. Indique la carpeta: Rscript verificaciones/probar_todos_los_RUT.R <carpeta_base> [n_ruts]")
}
ruts <- unique(read.csv(file.path(base, "carteras_E3.csv"), stringsAsFactors = FALSE)$rut)
# --- cuantos RUT: argumento 2; sin argumentos (Source) prueba 5 -------------
n <- if (length(a) >= 2) as.integer(a[2]) else if (length(a) == 0) 5L else length(ruts)
ruts <- head(ruts, n)
rscript <- file.path(R.home("bin"), "Rscript")
tmp <- tempfile("todos_"); dir.create(tmp)
cat("Probando", length(ruts), "RUT con", R.version.string, "\n")

res <- list(); mal <- 0L
for (r in ruts) {
  out <- file.path(tmp, r)
  t0 <- Sys.time()
  ec <- suppressWarnings(system2(rscript, c(shQuote(herr), shQuote(base), r, shQuote(out)),
                                 stdout = FALSE, stderr = FALSE))
  seg <- as.numeric(difftime(Sys.time(), t0, units = "secs"))
  f <- file.path(out, "resultados_E3.csv")
  ok <- identical(ec, 0L) && file.exists(f)
  if (ok) {
    x <- read.csv(f, stringsAsFactors = FALSE)
    ok <- identical(names(x), c("metrica", "valor")) && nrow(x) == 30 &&
          is.numeric(x$valor) && all(is.finite(x$valor))
    if (ok) res[[r]] <- x$valor
  }
  if (!ok) mal <- mal + 1L
  cat(sprintf("%-12s %s  (%.0f s)\n", r, if (ok) "OK   " else "FALLA", seg))
}
if (length(res) > 1) {
  A <- do.call(rbind, res)
  cat("\nFilas de resultados repetidas entre RUT distintos:", sum(duplicated(A)), "(debe ser 0)\n")
  if (sum(duplicated(A)) > 0) mal <- mal + 1L
}
cat("\nRESUMEN:", length(ruts) - mal, "OK de", length(ruts), "|", mal, "con problemas\n")
unlink(tmp, recursive = TRUE)
if (!interactive()) quit(status = if (mal == 0L) 0L else 1L)
