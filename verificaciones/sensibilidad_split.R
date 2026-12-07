# Sensibilidad: que pasa con las 30 metricas si un salto de precio SIN evento se trata como split.
# Uso: Rscript verificaciones/sensibilidad_split.R <carpeta_datos> <RUT> <TICKER> <aaaa-mm-dd> <factor> <carpeta_salida>
#   (el factor es el del archivo de eventos: 3 = split 3:1). No modifica la carpeta de datos: trabaja en una copia temporal.
a <- commandArgs(TRUE); if (length(a) != 6) stop("Uso: Rscript sensibilidad_split.R <datos> <RUT> <TICKER> <aaaa-mm-dd> <factor> <salida>")
ca <- grep("^--file=", commandArgs(FALSE), value = TRUE); aqui <- if (length(ca)) dirname(sub("^--file=", "", ca[1])) else "."
source(file.path(aqui, "..", "herramienta_E3.R"))
base <- ejecutar_E3(a[1], a[2], file.path(a[6], "base"), verbose = FALSE)
tmp <- file.path(tempdir(), "datos_sens"); dir.create(tmp, recursive = TRUE)
file.copy(list.files(a[1], full.names = TRUE), tmp)
ev <- file.path(tmp, "eventos_corporativos.csv"); d <- read.csv(ev, colClasses = "character")
d <- rbind(d, data.frame(ticker = a[3], fecha = a[4], tipo = "SPLIT", valor = a[5])); d <- d[order(d$fecha, d$ticker, method = "radix"), ]
escribir_csv(d, ev)
alt <- ejecutar_E3(tmp, a[2], file.path(a[6], "con_split"), verbose = FALSE)
m <- data.frame(metrica = base$out$metrica, base = base$out$valor, con_split = alt$out$valor)
m$cambio_rel_pct <- 100 * (m$con_split - m$base) / abs(m$base); m$supera_tolerancia_0_01pct <- abs(m$cambio_rel_pct) > 0.01
escribir_csv(m, file.path(a[6], "sensibilidad_split.csv"))
cat("Metricas que cambian mas de 0,01%:", sum(m$supera_tolerancia_0_01pct), "de", nrow(m), "\n"); print(m[m$supera_tolerancia_0_01pct, ], digits = 8, row.names = FALSE)
