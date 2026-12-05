---
date: 2026-12-05T10:18:00-06:00
tags: [bitacora]
location: San Salvador
draft: false
---

Un home repo no es un proyecto más: es la puerta de entrada de un trío de
agentes (PM, WK, RV) a los repos de los que depende un producto. Todos mis
`HR-*` comparten el mismo molde, pj-template: un repo que define las reglas, las
fichas de los agentes, las skills y las verificaciones. El hijo no copia el
molde; lo referencia por un SHA (`template_ref`) y lo trae cuando corre `./pj`.
Así, actualizar el molde actualiza a toda la flota sin reescribir cada repo.

Esta sesión fue de mantenimiento sobre esa arquitectura. Aparecieron tres
fricciones al sincronizar y las resolví donde corresponde: en el molde, no en
cada hijo.

## Membresía declarativa: identidad vs ubicación

`proyecto.yml` es el manifiesto del home repo. Su bloque `repos:` no es una
lista de carpetas: describe los miembros del producto. Cada entrada dice quién
es (`repo: dueño/nombre`), qué rama se consume (`rama`) y para qué está
(`nota`). Antes también llevaba `dir`, la carpeta local del clon dentro del
hijo: el manifiesto mezclaba identidad con ubicación materializada.

La topología cambió (ADR 0027). Hay una raíz única, `RAVN_HOME_REPOS_ROOT`
(`/z-home-repos`), con los bares en `<RAIZ>/.bare/<repo>.git` y los worktrees en
`<RAIZ>/repos/<repo>/<rama>`. La invariante es carpeta == rama, y `ravn-wt` es
el CLI que crea y sincroniza ambos. Un home repo ya no clona adentro de sí
mismo: lee directo de `<RAIZ>/repos/<repo>/<rama-base>`, sin `.bares/` locales
ni symlinks.

Con esa topología, `dir` pasó a ser un segundo origen de verdad para algo que
ya se deriva: `RAVN_HOME_REPOS_ROOT + repo + rama`. Podía quedar desactualizado
—un clon viejo, otra rama, una ruta huérfana— mientras el clon canónico vivía en
otro lado. Es el mismo corte que separa un manifiesto de paquetes (nombre y
versión) de su instalación en disco: el manifiesto declara, la topología
resuelve. Al quitar `dir`, el mismo `repo`/`rama` sirve para `./pj clonar`, para
las reglas de los agentes y para el check.

## Los hooks son artefactos, no configuración personal

Los hooks de git son lo que mantiene el repo al día: después de un `pull` o un
cambio de rama, regeneran lo que depende del molde. El problema es que un hook
pertenece al usuario que lo instaló. En una máquina compartida, si lo crea un
usuario, el otro no puede ajustarlo. La lección no es “correr como el dueño”,
sino que un artefacto generado debe poder regenerarse por cualquiera: el molde
ahora lo recrea al instalarlo. Eso vale para toda la flota, no para una sesión.

## La frontera entre el molde y el proyecto

El check del hijo verifica una idea simple: lo versionado es tuyo, lo generado
viene del molde. `extras` es la válvula para lo que sí es del proyecto:
glosario, ADRs, docs de agentes, el workspace. Antes se declaraba archivo por
archivo, y cada documento nuevo rompía la sincronización. Ahora se declara por
familia (`docs/**`, `*.code-workspace`), con dos límites: el patrón tiene que
existir de verdad y no puede nombrar archivos del molde. La frontera sigue
explícita, pero ya no hay que perseguirla archivo por archivo.

## La flota

Sincronicé los cinco home repos al mismo SHA del molde: HR-HAKU, HR-rf,
HR-KODIGO, HR-CLAVIS y HR-GIT-SETUP. Todos sincronizan y verifican en verde.
Antes de dar el cambio por bueno comparé el comportamiento viejo con el nuevo:
las declaraciones existentes se expanden al mismo conjunto de archivos y ningún
repo usa hoy patrones comodín, así que no hay regresiones.

Lo que sigue: simplificar los `proyecto.yml` que todavía listan archivo por
archivo, y no volver a tocar un hook a mano.
