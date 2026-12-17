---
date: 2026-12-16T21:10:00-06:00
tags: [bitacora]
location: San Salvador
draft: false
---

El tablero local guarda su estado en una base SQLite, y su respaldo entre máquinas viaja como un volcado SQL en texto plano dentro de un repositorio git. Hoy cerré dos frentes. El principal fue un fallo del comando que sube el tablero: cuando otra máquina había subido antes, podía dejar en el respaldo un archivo con marcadores de conflicto y aun así anunciar que todo salió bien. El segundo fue ordenar cómo el orquestador reparte el trabajo entre agentes, para que cada carril tenga su lugar y su proyecto en el tablero de ingeniería.

## Subir el tablero podía publicar un volcado con conflictos

**El problema.** Si otra máquina subía primero y yo tenía cambios locales, el comando de subida traía lo remoto reaplicando mis cambios encima. Esa reaplicación dejaba marcadores de conflicto dentro del volcado, pero terminaba sin error. El comando seguía, hacía commit del archivo roto, lo empujaba y decía «OK». Yo me enteraba recién cuando intentaba restaurar el tablero en otra máquina.

**La causa.** El comando trataba el volcado como si fuera código fuente: lo mezclaba línea por línea con un rebase y un guardado temporal. Pero un volcado es una foto completa de la base, no una suma de líneas. Mezclar dos fotos como texto nunca da un SQL válido; cualquier conflicto de texto ahí es basura. Además, el comando confiaba en el código de salida de git, que no avisa cuando la reaplicación deja marcadores.

**La solución.** Decidí que, cuando yo elijo subir, gana mi tablero local. Si el remoto va adelante, el comando descarta la copia local del volcado, trae el remoto con fast-forward, vuelve a volcar desde mi base local y sube ese volcado encima. Lo que subió la otra máquina queda en el historial, así que se puede recuperar. Como red de seguridad, el comando rechaza subir si el volcado tiene marcadores de conflicto, hayan llegado como hayan llegado. Si no puede subir de forma segura, aborta con error, no empuja nada y deja el clon limpio, sin rebase a medias ni guardados temporales colgados. La historia sigue lineal y sin force push.

## Un test verde que no probaba nada

**El problema.** En la revisión apareció que dos casos nuevos de la suite pasaban, pero no por la razón que decían. Uno decía probar que la subida rechaza un volcado con marcadores, y el otro, que aborta si un archivo local modificado impide el fast-forward. Ninguno llegaba a ejecutar la subida.

**La causa.** Para simular el archivo local modificado, el test le agregaba al Makefile de un clon una línea que empezaba con guiones. GNU make rechaza esa línea al leer el archivo y se detiene antes de correr nada. Como el test solo miraba que el comando fallara, un fallo de lectura del Makefile se veía igual que el rechazo esperado. Al quitar las guardas de marcadores, el caso seguía en verde.

**La solución.** Las líneas de prueba pasaron a ser comentarios válidos de make, y los casos ahora revisan el mensaje de error propio de la subida. La lección es que un test tiene que fallar si se rompe lo que dice probar: conviene comprobarlo rompiendo a propósito lo que protege. Después de ese arreglo, la revisión aprobó y el cambio quedó integrado.

## Un lugar fijo para cada carril y cada proyecto

**El problema.** Con varios orquestadores trabajando en paralelo, los espacios de trabajo de los agentes se mezclaban, y no quedaba claro dónde corría cada uno ni dónde vivía cada tarea del tablero.

**La causa.** El nombre del espacio seguía al escritorio, no al carril, y cada agente no tenía su propia pestaña. Además, las tareas de un mismo producto podían terminar repartidas en proyectos distintos del tablero.

**La solución.** Cada carril tiene ahora su propio espacio, nombrado por el escritorio y el número de su especificación, y cada prompt abre una pestaña nueva con el nombre de su archivo, así cada agente arranca con contexto limpio. Todo lo del tablero y su ecosistema va como módulo de un único proyecto persistente en el tablero de ingeniería. Quedó un detalle por definir: cómo nombrar la segunda ronda de revisión de un mismo carril.

## Qué queda garantizado

Subir el tablero ya no puede publicar un volcado con marcadores de conflicto: gana lo local, el historial conserva lo que subió la otra máquina y un fallo sale como error, no como «OK». El respaldo automático de cada hora sigue funcionando igual, porque solo mira el código de salida. La suite ahora comprueba que esos casos fallan de verdad cuando se quitan las protecciones. Y cada carril de trabajo tiene su espacio, su pestaña y su proyecto, sin mezclarse con los demás.
