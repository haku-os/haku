---
date: 2026-12-17T21:45:00-06:00
tags: [bitacora]
location: San Salvador
draft: false
---

Hoy arreglé la instancia de opencode que corre dentro de t3code en mi
estación: es un agente aparte, con su propia cuenta y su propia api key,
separado del opencode que uso yo. Aparecía sin api key, y en el camino
descubrimos que `gh` tampoco veía la sesión de GitHub. Los dos síntomas tenían
la misma forma: piezas del entorno apuntando afuera del árbol aislado.

## El aislamiento viaja en el entorno, no en el binario

**El problema.** La instancia arrancaba pero el modelo quedaba sin credencial:
la entrada de la api key en su entorno estaba vacía. Y `gh`, dentro de esa
misma sesión, decía "no autenticado" aunque el keyring del escritorio tenía el
token y cualquier proceso de la sesión podía leerlo.

**La causa.** El aislamiento se implementa redirigiendo `XDG_CONFIG_HOME` y
`XDG_DATA_HOME` a un árbol propio. Eso funciona, pero el redirigido es global
al proceso: toda herramienta que respete XDG termina buscando su configuración
adentro del árbol aislado. `gh` miraba un directorio que no existía y concluía
"no hay sesión" antes de siquiera consultar el keyring; el keyring nunca fue
el problema. En paralelo, la ruta del binario de opencode había quedado
capturada de adentro del data home aislado (mise también respeta XDG y había
instalado ahí), así que si el data home se limpiaba o se reapuntaba, la
instancia perdía su ejecutable. Y la entrada vacía de la api key terminaba de
dar el síntoma "sin api key".

**La solución.** Separé las capas. Lo que define la cuenta y la credencial es
el entorno: los dos XDG, la api key propia y el contenido de configuración del
harness; eso es lo que hay que mantener siempre completo y coherente. El
binario es solo el programa: la instancia tiene ahora una copia propia dentro
del árbol aislado que el setup crea, repara y actualiza, nunca el ejecutable
compartido, pero tampoco una ruta que pueda desaparecer sin que el setup lo
note. Y para las herramientas que no tienen por qué perder su configuración
por el redirigido, el entorno de la instancia restaura explícitamente
`GH_CONFIG_DIR` y `GIT_CONFIG_GLOBAL` a sus rutas reales; los dotfiles
repiten esas variables en bash, fish, zsh y `environment.d` para que también
valgan en cualquier shell de la flota.

**Qué queda garantizado.** El script de setup tiene un modo `--check` que
verifica la alineación completa: entorno, copia del binario sincronizada,
permisos, configuración aislada y enlace de instrucciones globales; si algo se
desvía, lo reporta en vez de fallar en silencio. La instancia no puede volver a
caer en la configuración del opencode principal sin que eso se vea, y los
tokens siguen viviendo en el keyring, no en archivos.
