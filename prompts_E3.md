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
