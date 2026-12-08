# prompts_E3.md - prompts principales y qué verifiqué de cada respuesta de la IA

Herramienta de IA: Claude (Anthropic), en un proyecto de claude.ai con acceso a mis desafíos anteriores (D2 a D7), a las pautas
comentadas publicadas de D3, D4 y D5, a mi carpeta de trabajo y a las instrucciones del curso (ciclo auditar, especificar, generar, verificar, defender).
Los desafíos D4, D5 y D6 (cuyo código reutilizo como referencia) también se hicieron con IA en chats anteriores del mismo proyecto.

## Prompt 1 - arranque del examen
> "LLegamos al desafío final del examen, este es más complejo necesito que tengas mucha atención al detalle ya que la exigencia es mayor,
> como ya es costumbre usa las instrucciones del proyecto como hoja de ruta [...] lee lecciones transversales para que sepas que errores
> hemos cometido en el pasado, te di acceso a toda la carpeta de programación en finanzas [...] te voy a adjuntar los datos nuevos de este desafío
> quiero que me confirmes si tienes todos los archivos y todos los desafíos necesarios para poder realizar este desafío, tengo que obtener la
> calificación máxima por lo que tu trabajo tiene que ser muy riguroso"
> (adjuntos: enunciado E3, base_E3.zip, metricas_E3.csv, probar_mi_E3.R)

Qué verifiqué de la respuesta (no la di por buena):
- Que los 13 archivos de la base y los tres enunciados (D4, D5, D6) estaban realmente disponibles: inventario con filas de cada archivo.
- La auditoría de datos la repetí con un script independiente en Python (no solo en R): tbill con 3.692 filas, fechas mm/dd/aaaa sin orden, 148 puntos y 0 duplicados; eventos sin claves repetidas; 23 saltos tipo split sin evento en el mercado.
- Que mis programas finales D4, D5 y D6 corrían sin cambios sobre la base nueva (12, 9 y 12 s) y que sus indicadores de calidad coincidían con la auditoría independiente.
- Recalculé a mano en Python Kupiec (LR 1,112821; p 0,291469) y Black-Scholes (put 2,3363813257; delta -0,3068506332) con los insumos del D5: coincidieron.

## Prompt 2 - pautas, feedback y decisiones
> "Te subí las pautas que pediste y el excel con el feedback de cada desafío según el rut, mi rut es 21477337-6, recuerda no usar setwd(), todo tiene que ser
> replicable desde cualquier computador. respecto la pregunta 2, dale muéstrame el impacto y dime cuál es la mejor opción. Pregunta 3: Todo tiene que estar
> declarado y respaldado con el R, no puede haber ningún dato inventado en el memo ni nada por el estilo, todo 100% verificable"
> (adjuntos: pautas comentadas de D3, D4, D5, solución del E1, Excel de notas y feedback)

Qué verifiqué de la respuesta:
- Corrí la pauta oficial del D4 con mi cartera y la comparé métrica por métrica con mi desafio4.R: 29 de 31 idénticas; las 2 distintas (RET_ACUM_MERCADO y BETA_MERCADO) venían de contar como "presente" el primer día de cada emisor en el índice de mercado. Con ese cambio las 31 coinciden a 1e-15. El feedback del profesor hablaba de la ventana del VaR; esa ventana en mis datos es idéntica a la de la pauta (diferencia máxima 1e-16 en backtest.csv), así que la causa de ese comentario NO quedó determinada y no la "arreglé" a ciegas.
- La pauta del D5 contra mi desafio5.R: diferencia relativa máxima 6e-10 (convexidad por diferencias finitas).
- Para el D6 no hay pauta: lo reescribí desde el enunciado y lo comparé con mi desafio6.R (7e-15), con una reimplementación independiente en Python y con sandwich::NeweyWest (12 decimales).
- Sensibilidad del salto de VVRP (tratarlo como split 3:1): 8 de 30 métricas cambian más de 0,01 %; decidí mantener la regla del curso (splits solo desde eventos) y declararlo como limitación.
- Todas las cifras del memo se generan leyendo los CSV de salida (verificaciones/generar_memo_E3.py); ninguna se escribió a mano.

## Prompts menores (continuación del mismo trabajo)
- Pedidos de construir `herramienta_E3.R` en R base (sin paquetes), con RUT con formatos distintos, sin rutas fijas, escritura a nivel de bytes y salida en carpeta nueva.
- Pedido de pruebas: metamórfica (filas barajadas y fin de línea CRLF: 30 métricas idénticas a 5,6e-15), look-ahead (perturbar un día), 60 RUT y comparación contra las pautas.

## Errores de la IA que encontré
1. Mi desafio4.R (hecho con IA en un chat anterior) contaba el primer día de cada emisor como retorno 0 dentro del índice de mercado: lo detecté al comparar con la pauta del D4 (ver arriba).
2. En esta sesión, mi primera versión de la función que escribe CSV no ponía comillas a textos con coma; el archivo de cifras del memo salió con columnas corridas. Lo detecté al releerlo desde R y lo corregí (escribir_csv entrecomilla textos con coma).
3. El `probar_mi_E3.R` del curso trae por defecto un RUT que no existe en carteras_E3.csv; no se modificó (es del profesor): se ejecuta pasándole los argumentos por la línea de comandos, como indica el LEEME.md.
4. En esta sesion la IA modifico el `probar_mi_E3.R` del profesor para que corriera con el boton Source. Lo rechace: es material del profesor y solo se puede editar mi `herramienta_E3.R`. Se restauro el original byte a byte (mismo contenido que el archivo que me entregaron) y desde entonces se ejecuta sin cambios, pasandole argumentos.
5. El modo "Source" de `herramienta_E3.R` (agregado para que un profesor que apriete el boton lo vea correr) tuvo tres fallos que aparecieron al probarlo en condiciones hostiles: un `sort()` de rutas con la letra n con tilde se caia en locale C; elegir la carpeta de datos por "ruta mas corta" tomo una carpeta ajena de /tmp en una prueba; y sin base junto al script abria un selector de archivos. Se corrigieron (orden de prioridad de carpetas, RUT por defecto, mensaje claro) y se volvieron a probar.

## Prompt 3 - verificacion final autonoma (tarde del 07-12)
> "necesito que hagas todas las comprobaciones necesarias para que mi trabajo pase todas las pruebas que haga el profesor y corra bien y no haya ningun
> problema. Tienes acceso a toda la carpeta [...], busca la cartera que tenga todos los ruts y tu mismo haz la comprobacion y me dices como te va"

Qué verifiqué de la respuesta:
- Que no fuera solo "dice que corre": la herramienta se ejecuto con los 60 RUT de `carteras_E3.csv` en una carpeta limpia (60 de 60 con codigo 0, maximo 46 s, 30 metricas finitas en el orden de `metricas_E3.csv`, ningun par de RUT con resultados identicos, base intacta por md5 antes y despues).
- El verificador original del profesor sobre los 60 RUT: 15 [OK] y 0 [FALLA] en cada uno.
- Corri yo mismo `probar_todos_los_RUT.R` en mi Mac (R 4.5.2, la IA uso R 4.3.3): 5 de 5 RUT OK.
- Seis metricas salen iguales en todos los RUT; comprobe en `metricas_E3.csv` que esas seis estan definidas como "igual que en D4/D5" (no dependen de la cartera), asi que es lo esperado y no un error.

## Prompt 4 - verificar el memo
> "verifiques los datos del memo, que todos sean correctos y vengan del codigo y nada sea inventado"

Qué verifiqué de la respuesta:
- Regenere el memo desde una corrida nueva de la herramienta con mi RUT: el texto sale identico al PDF entregado, y los 11 CSV de salida son byte a byte iguales.
- Contraste cada cifra del memo con su archivo (VaR, ES, backtest, put, collar, bonos, t de Newey-West, alfa, GARCH, QLIKE). Dos detalles menores quedaron anotados: el memo citaba `sensibilidad_split.csv`, que no estaba en el repo (lo agregue a `verificaciones/`), y "desde 2015-06-01" y "126 dias" estan escritos en el script que genera el memo, aunque coinciden con los parametros de la base.

## Revision con otra IA (ChatGPT)
Le pedi a ChatGPT, con acceso a mi carpeta, que revisara mi `herramienta_E3.R` y corriera la herramienta y el verificador. Como no pudo instalar R en mi Mac, copio los archivos a su propio entorno e instalo R 4.3.3. Reporto: codigo 0 con dos RUT (16 y 15 s), 15 [OK] y 0 [FALLA], salida identica byte a byte entre dos corridas, sin paquetes externos ni rutas fijas. No pudo comparar las formulas con los enunciados de D4 a D6 (no los tenia), asi que su revision de formulas fue contra metodologia estandar, no contra el enunciado. Dos observaciones suyas las comprobe en vez de aceptarlas: (1) que `KUPIEC_PVALOR` coincida entre dos RUT: es una coincidencia legitima (depende solo del numero de incumplimientos; en los 60 RUT hay solo 16 valores distintos y 10 RUT comparten el mio; `CHRIST_PVALOR_CC` si cambia); (2) que el detector de formato de fecha del T-bill "podia fallar sin aviso": no es asi, el codigo se detiene con un error cuando no puede distinguir mm/dd de dd/mm (linea 337).

## Instrucciones permanentes del proyecto (extracto)
Trabaje en un proyecto de claude.ai cuyas instrucciones se aplican a cada tarea. Lema del curso: "La IA escribe el codigo; usted firma el resultado." Extracto de las partes principales (resumido, no copiado completo):
- **AUDITAR** apenas llegan datos, antes de cualquier otra cosa y con numeros concretos: orden de fechas, formato (separador, decimal, fecha, miles; un formato de fecha mal leido casi nunca da error), duplicados, faltantes, splits y eventos corporativos (distinguir split real de caida real), precios y retornos imposibles, calendario, encoding, y en paneles los cambios de universo y salidas de bolsa. Tambien desconfiar del material oficial (pautas, verificadores, plantillas pueden tener errores).
- **CONTEXTUALIZAR** el trabajo antes de especificar: que piden, como se conecta con lo anterior, que insumos faltan y como se evalua.
- **ESPECIFICAR** antes de escribir codigo: insumos, supuestos, salidas y como se va a probar; preguntar si el enunciado es ambiguo.
- **GENERAR** en R por defecto, con rutas relativas, semillas fijas, sin hardcodear nombres, fechas ni cantidad de activos, paquetes declarados, escritura de archivos a nivel de bytes y orden de limpieza fijo: ordenar, quitar duplicados, ajustar splits, rellenar faltantes. El programa debe correr en otro computador y con otra base que cumpla el contrato.
- **VERIFICAR** con evidencia numerica antes y despues de cada correccion: valores de referencia a mano, reimplementacion independiente (diferencias de 1e-9 a 1e-10 son redondeo), pruebas metamorficas, pruebas de look-ahead (perturbar un dia t), analisis de sensibilidad y comparar siempre en la misma base. Nunca decir "esta bien" sin mostrarlo.
- **DEFENDER**: explicar cada parte del codigo con analogias y cerrar con preguntas de defensa, porque pueden pedirme explicar o modificar cualquier linea.
- **Reglas fijas**: trazabilidad obligatoria (cada cifra debe poder rastrearse a la linea o paso que la produjo); nunca inventar cifras ni referencias; si un error no se pudo reproducir, decir "causa no determinada" en vez de inventar una explicacion o un arreglo; si una retroalimentacion describe un sintoma sin decir que cifra fallo, pedir esa cifra antes de tocar codigo; solo subir mi nombre y RUT como datos personales; llevar una bitacora por dia y una ficha de defensa por desafio.

## Lecciones transversales usadas (extracto)
Mantengo un documento de lecciones de los desafios anteriores del curso, que la IA lee al empezar. Estas son las que mas pesaron en el E3 y donde se aplicaron:

| Leccion (resumen) | Donde se aplico en el E3 |
|---|---|
| Los errores peligrosos no tiran mensaje de error; hay que mirar los datos crudos con numeros | Auditoria con cifras: 20.298 pares (fecha, ticker) duplicados, 24 cambios de ticker, 1.799 filas posteriores a la salida de bolsa, formatos de fecha distintos segun archivo (dd/mm/aaaa, dd-mm-aaaa, aaaa-mm-dd y mm/dd/aaaa) |
| El orden de limpieza no es intercambiable: ordenar, duplicados, splits, faltantes | La herramienta se queda con la version mas alta por (fecha, ticker) antes de aplicar splits desde `eventos_corporativos.csv` |
| Verificar es mostrar numeros: reimplementacion independiente, metamorficas, look-ahead, sensibilidad | `independiente.py` (Python, 8,7e-14), `propiedades.R` (12 pruebas), `sensibilidad_split.R`, 60 RUT |
| Desconfiar del material oficial; que el verificador pase no prueba que las cifras esten bien | El `probar_mi_E3.R` trae un RUT por defecto que no esta en la base; la nota del proveedor en `tasas_mercado.csv` ("todo continua") es falsa y manda la columna `convencion`; ademas compare contra las pautas D4 y D5 en 10 RUT |
| Reproducibilidad: rutas relativas, bytes, mensajes que dicen que falta | Sin `setwd()`, CSV escritos a nivel de bytes, aviso con la lista de archivos faltantes, y las pruebas en carpeta con espacios y tilde |
| No inventar una causa que no se pudo reproducir; pedir la cifra especifica | El comentario del profesor sobre la ventana del VaR (D4) no se reprodujo: mi ventana coincide con la pauta a 1e-16; causa no determinada y no se toco el codigo |
| Otra IA como revisor, y probar sus afirmaciones en vez de creerlas | Revision con ChatGPT (ver arriba), con dos observaciones suyas comprobadas |
| El recibo de la entrega se compara con una lista; lo que no se ve se declara | Enlace del video abierto en ventana de incognito, repo clonado de nuevo desde GitHub y comando del LEEME corrido sobre ese clon, lista de los 5 archivos a subir |
| Exactitud no es completitud: releer lo que pide el enunciado | Memo con las cuatro preguntas del enunciado; video con los cuatro puntos pedidos |
| Un mismo salto de precio puede ser un split o una caida real: hace falta una segunda fuente | VVRP cae 66,9 % el 10-07-2015 sin evento y sin acciones en circulacion para decidir: se trata como perdida real y se mide la sensibilidad (8 de 30 metricas cambian si fuera split) |

No se verifico: Windows, ni el boton Source dentro de RStudio con otro RUT (si con el mio, en mi Mac).
