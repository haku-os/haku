---
date: 2026-12-06T14:50:00-06:00
tags: [bitacora]
location: San Salvador
draft: false
---

Llevaba tiempo diseñando un tablero propio para coordinar varios agentes a la
vez sobre mi escritorio de niri. En esta sesión evalué
[`OpenBoard`](https://github.com/igorsyrbu/openboard) sobre Linux, descarté
reescribirlo en web o empezar de cero, traduje mi modelo mental de carriles a
su arquitectura con MCP nativo, y monté una estructura de doble fork para
personalizar mi propia variante sin perder compatibilidad ni red de seguridad
con upstream.

## Adoptar un tablero con MCP nativo en vez de empezar de cero

**El problema.** Cualquier gestor de tareas fracasa por la misma razón: deja de
reflejar la realidad en cuanto el humano tiene que actualizarlo a mano. Yo
estaba por construir una app web propia desde cero para seguir mis carriles de
trabajo, pero eso implicaba semanas de infraestructura antes de validar si mis
agentes podían mantener el tablero vivo en el uso diario.

**La causa.** Estaba pensando primero en la pantalla y después en la puerta de
escritura para los agentes. Al inspeccionar el código de `OpenBoard` —un core
en Rust sobre SQLite en modo WAL con una ventana Linux nativa en GTK 4 pensada
para compositors tiling (~37 MiB de memoria privada y 0 % de CPU en reposo)—
quedó claro que su mayor ventaja no es el Kanban, sino que el mismo binario
actúa a la vez como interfaz gráfica, CLI en JSON y servidor MCP, con recarga
automática en la ventana en menos de un segundo cuando otro proceso escribe.
Reescribir esa UI en React sobre WebKitGTK o Electron solo habría añadido peso
y fricción en Wayland sin resolver el problema central.

**La solución.** Adopté el modelo de `OpenBoard` y traduje mi forma de trabajar
a sus ejes: **Projects** para productos o áreas, **Modules** para unidades de
trabajo o carriles activos con barra de progreso, **Lanes** para distinguir el
backlog frío de lo accionable y en ejecución, y **Labels** para atributos
estables como repositorio, *quick fixes*, agente o escritorio virtual. Para que
clasificar cada petición nueva no siga consumiendo energía mental mía, dejé una
guía de triage
([`.agents/task-triage.md`](https://github.com/kaku-app/kaku-board/blob/master/.agents/task-triage.md))
enlazada desde la guía integrada del propio servidor MCP: así el agente lee el
tablero real y propone proyecto, lane, módulo, etiquetas y ruta de complejidad
antes de crear la tarjeta.

## Doble fork y convivencia en paralelo sobre un solo SQLite

**El problema.** Quería personalizar la aplicación desde el día uno (identidad
propia, logo, guías de triage y futuras mejoras de filtros y MCP), pero el
soporte para Linux todavía vive en un PR abierto aguas arriba. Además, quería
una red de seguridad real: poder correr la versión original y mi fork al mismo
tiempo sobre los mismos datos, de modo que si una personalización mía rompe
algo, siempre pueda abrir upstream sin quedar bloqueado.

**La causa.** Dos restricciones del stack impiden una convivencia ingenua. En
el escritorio, GTK fuerza instancia única por `application_id`: dos ejecutables
con el mismo identificador se enfocan entre sí en lugar de abrir dos ventanas.
En los datos, el core valida `PRAGMA user_version` al abrir la base: si un fork
agrega migraciones propias al esquema oficial, el binario de upstream rechaza
el archivo por considerarlo de una versión más nueva. A eso se suma una regla
de GitHub Actions: un flujo reutilizable alojado en un repositorio privado
personal no puede invocarse desde otra organización.

**La solución.** Separé el problema en dos repositorios públicos con roles
claros. Primero, un fork espejo limpio de upstream
([`kaku-fo_openboard`](https://github.com/robert-flo/kaku-fo_openboard)) que
sigue el patrón de sincronización automática (ADR 0024) para mantener al día la
rama principal oficial y, en paralelo, la rama del PR de Linux. Segundo, el
*shadow fork* público en la organización
([`kaku-board`](https://github.com/kaku-app/kaku-board)), con un workflow de
sincronización autocontenido que se rebasea cada madrugada contra ese espejo.
Al *shadow fork* le di su propia identidad de escritorio (`kaku-board`,
`application_id` y configuración independientes, e ícono propio con refresco
explícito del caché `hicolor` para que el lanzador lo reconozca al instante),
compartiendo exactamente el mismo archivo SQLite y bajo una invariante
estricta: nunca incrementar `user_version` de upstream; cualquier metadato
exclusivo del fork vivirá fuera de sus migraciones o en un archivo paralelo.

## Usar el tablero en vivo como detector de fricciones

**El problema.** Evaluar una herramienta solo leyendo su código esconde los
roces reales del día a día: cómo marca un agente un checklist parcial, cómo se
cierra un módulo al llegar al 100 % o cómo reacciona el resto del entorno al
incorporar repositorios nuevos.

**La causa.** Sin tráfico real, las decisiones de diseño son teoría. Solo al
dejar que un agente opere el tablero vía MCP mientras ejecuta trabajo real
aparecen las carencias que sí importan.

**La solución.** Conecté el servidor MCP en mi entorno y gestioné desde el
tablero todo el arranque de ambos forks y su incorporación al home repo. Ese
recorrido dejó un backlog priorizado con mejoras muy concretas para
`kaku-board` —creación de entidades desde MCP, edición parcial de checklists,
archivo de módulos, etiquetas globales, ordenamiento del backlog por prioridad,
archivo rápido desde el panel y filtros `AND` en etiquetas— y además destapó
dos bugs reales en mis propias herramientas de gestión de worktrees y handoffs,
que quedaron registrados aparte en su proyecto correspondiente.

## Qué queda garantizado y qué sigue

Quedan ambas aplicaciones (`openboard` y `kaku-board`) conviviendo en paralelo
sobre un mismo SQLite en modo WAL, sincronización diaria automática en los dos
forks, el flujo operativo con agentes conectado por MCP y un backlog limpio con
las fricciones reales observadas en esta sesión. Lo que sigue es atacar el
primer bloque de mejoras propias en `kaku-board`, empezando por el archivo de
módulos y la ampliación del contrato MCP.
