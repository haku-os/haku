---
date: 2026-12-05T21:23:00-06:00
tags: [bitacora]
location: San Salvador
draft: false
---

En los home repos, cada despacho del trío deja una carpeta de handoff bajo
`.trio/`: estado, kickoff y notas del agente. Esa carpeta se supone versionada
en el historial del meta-repo. En esta sesión limpié un fork personal, y al
cerrar oneshots me encontré otra vez con handoffs sin commitear; terminé
enseñándole al tooling del trío a publicarlos por PR automático.

## El handoff que ensucia el árbol

**El problema.** Después de un oneshot o un trío, el home repo quedaba con
carpetas nuevas en `.trio/` sin trackear. Había que abrir un PR aparte solo
para “limpiar” la bitácora del despacho, o dejar el `git status` sucio.

**La causa.** Dos reglas se pisaban. Los prompts pedían commit y push del
meta-repo al cerrar; al mismo tiempo, nada puede ir directo a la rama por
defecto. El agente marcaba el ticket como hecho, limpiaba el worktree del
código, y el handoff se quedaba huérfano en el disco.

**La solución.** En el tooling público del trío agregué un comando de host que
publica **solo** la clave de ese ticket: rama dedicada, PR a la default y
squash merge atado al head, sin revisión humana (es metadata de flota, no
código de producto). El agente lo llama al terminar; el `close` del
orquestador lo reintenta si quedó dirty y, si falla, avisa y cierra igual.
Otras claves WIP no se mezclan. Lo empaqueté en Arch y alineé las reglas del
molde para que dejen de enseñar el “commit a mano” a la default.

## Qué queda

Queda garantizado el carril: handoff → PR chico → historial, sin excepción a
la rama por defecto. Sigue pendiente, en cada máquina, actualizar el paquete
del trío para que el PATH tenga el comando nuevo.
