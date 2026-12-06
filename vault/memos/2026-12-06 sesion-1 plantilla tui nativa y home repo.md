---
date: 2026-12-06T01:30:00-06:00
tags: [bitacora]
location: San Salvador
draft: false
---

Mis herramientas de terminal siempre estuvieron escritas en Bash. En esta sesión
evalué dar el salto a interfaces interactivas modernas en TypeScript, validé un
flujo compilado a binario nativo sobre un par de pantallas reales, y terminé
formalizando tanto la plantilla padre para toda mi familia de TUIs como el home
repo desde donde voy a orquestar las migraciones una por una.

## De scripts en Bash a TUIs nativas con un solo lenguaje visual

**El problema.** Prototipar interfaces de terminal en Bash es lento y frágil
(escapes ANSI, cajas a mano y pruebas a ojo). Pero cambiar a un framework
moderno sin un estándar compartido traía otro riesgo igual de malo: pedirle a
distintos agentes que construyan o migren apps y terminar con un diseño, una
estructura de carpetas y un manejo de errores diferente en cada repositorio.

**La causa.** Faltaban dos piezas de arquitectura. Primero, un stack que dejara
iterar y probar pantallas sin terminal real, pero entregara ejecutables ligeros
sin exigir Node.js instalado en producción. Segundo, una frontera explícita
entre el lenguaje común (paleta adaptable a tema claro/oscuro, tarjetas,
atajos, compilación nativa y contrato para agentes) y el dominio propio de cada
herramienta (su catálogo declarativo y sus comandos).

**La solución.** Adopté [`tui`](https://tui-sdk.dev/) junto con `scriptc`
(TypeScript en desarrollo, pruebas *headless* con `createTestApp`, control
estructurado para agentes vía MCP y compilación a binarios nativos de ~2–3 MB
que arrancan en milisegundos). Para que ninguna app derive en un diseño
distinto, creé la plantilla padre pública en modo dependencia
([`pj-template-tui`](https://github.com/robert-flo/pj-template-tui)), usando el
mismo patrón que ya maduré en el molde de agentes: cada hijo versiona solo su
manifiesto, su catálogo declarativo de comandos y sus módulos de dominio; el
kit visual, el shell dual (TUI interactiva sin argumentos / CLI plana para
scripts y CI), las guías de diseño y los checks de compilación estática se
generan desde un SHA fijado y se propagan por PR.

## Orquestar la migración sin tocar herramientas en producción

**El problema.** Migrar herramientas de uso diario directamente sobre su rama
principal arriesga romper el flujo de trabajo, y además convivía un home repo
anterior cuyo propósito quedaba solapado con este nuevo frente de migración.

**La causa.** No había un punto único de entrada dedicado a evolucionar la
plantilla TUI y coordinar las migraciones de forma aislada, y retirar el home
repo viejo a destiempo habría dejado alertas falsas en los flujos automáticos de
vigilancia y sincronización de la familia.

**La solución.** Levanté un nuevo home repo (`HR-*`) dedicado a mantener la
plantilla TUI y despachar las migraciones una por una, con una regla fija: toda
herramienta existente arranca su migración en una rama dedicada (`rewrite`) y
no toca producción hasta pasar el gate completo del binario nativo. También
dejé documentada la gestión de secretos propia de esta familia, separada del
circuito de empaquetado Arch. Para cerrar limpio, retiré el home repo anterior
del registro de la familia antes de eliminarlo y actualicé la documentación de
topología para reflejar el relevo.

## Qué queda

Queda validado de punta a punta el molde TUI —esquema, generación idempotente,
pruebas *headless* y de agente, compilación estática al 100% y salida limpia en
PTY— junto con el home repo ya sincronizado y listo para despachar trabajo.
Sigue completar el onboarding del nuevo home repo y correr la migración piloto
completa de la primera herramienta para confirmar que el método aguanta un caso
real de principio a fin.
