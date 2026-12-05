---
date: 2026-12-05T15:35:00-06:00
tags: [bitacora]
location: San Salvador
draft: false
---

En la flota, los clones viven en las raíces compartidas `/z*`: un bare central
y worktrees por rama. Eso lo gestiona
[ravn-git-bare-clone](https://github.com/robert-flo/ravn-git-bare-clone)
(`ravn-wt`), y el home repo lo dispara al sincronizar. En esta sesión corrí ese
sync, se cayó por un rename en GitHub, y terminé el día con la herramienta
enseñada a migrar ese caso, empaquetada e instalada en esta PC.

## Cuando `make listo` se rompe por un rename

**El problema.** Desde el Makefile del home repo corrí `make listo` para
actualizar todos los repos del proyecto. Falló a mitad de camino: uno de esos
repos lo había renombrado en GitHub y el sync todavía encontraba un layout a
medias (worktrees con el nombre nuevo, pointer raíz al bare viejo).

**La causa.** El clonador asumía que el nombre en GitHub, el bare y el pointer
del worktrees-root son la misma identidad. Un rename parte eso: a veces solo
queda el pointer raíz stale; a veces bare y carpeta siguen con el nombre viejo.
Ante cualquier desajuste, la herramienta hacía `die` en vez de migrar.

**La solución.** En mi repo público del clonador agregué una migración segura
en el flujo de `clone`/`sync`: detectar el rastro local (y confirmar con GitHub
cuando hace falta), reescribir pointers o mover bare/worktrees solo si el
destino no colisiona, y sin red solo actuar en casos inequívocos. El home repo
no aprende de renames; absorbe el fix la herramienta. Lo publiqué, bumpeé el
paquete Arch, lo instalé acá, y `make listo` volvió a salir limpio — incluido
el repo renombrado.

## Orquestar el fix sin meter el tool en el home repo

**El problema.** El código y el paquete Arch viven fuera de la lista de
miembros del home repo de haku, pero yo orquesto el trabajo desde ahí.

**La causa.** El home repo es la puerta de entrada (tríos, tickets, sync), no
el dueño de cada herramienta de la flota. Meter el clonador como miembro solo
para despachar habría mezclado dominios.

**La solución.** Spec y tickets en el repo del tool (y el ticket de paquete
enlazado); despacho del trío desde el home repo apuntando al clon de trabajo.
Los repos del tool no entraron a la lista de miembros del home.

## Dos repos nuevos en el home repo

Al arrancar la sesión también agregué dos repos a la lista de miembros del
home repo para que el sync los cubra. Eso es independiente del rename: es
ampliar el perímetro del proyecto, no arreglar el clonador.

## Lo que queda

- Bordes del rename (varios candidatos ambiguos, worktrees huérfanos sin bare,
  etc.) quedaron fuera a propósito; no hay ticket abierto.
