---
date: 2026-12-05T15:40:00-06:00
tags: [bitacora]
location: San Salvador
draft: false
---

Tengo un fork personal de un repo de skills de agentes, un repo personal de
paquetes pacman para mi desktop, y una flota de PCs que converge por pacman.
En esta sesión agregué una skill que escribe esta bitácora, la publiqué por PR
a la rama de trabajo del fork, y después actualicé esta PC.

## La skill que escribe la bitácora

**El problema.** Al cerrar una sesión, el memo se escribía de memoria y salía un
changelog, no una bitácora: pasos, comandos, nada de arquitectura.

**La causa.** No había un flujo único. Cada agente inventaba formato y ubicación,
y la guía de memos del vault quedaba como un documento que nadie leía en el
momento justo.

**La solución.** Una skill de invocación manual (solo `/`, nunca automática) que:
lee la guía de memos completa, junta la evidencia de la sesión (git log/diff de
los repos tocados, PRs e issues, la conversación solo para la meta original),
escribe la entrada siguiendo la guía tal cual, y reporta la ruta. La guía sigue
siendo la fuente de verdad: la skill no duplica formato. Queda registrada en el
README de productividad con la invocación implícita desactivada y un changeset
patch. El CI de frontmatter pasó.

## El fork de skills y su sincronización

**El problema.** El worktree local estaba divergido: no podía hacer pull.

**La causa.** El fork sincroniza desde upstream y rebasea su rama de trabajo; el
clon local conserva los commits viejos con SHAs que ya no existen en remoto.

**La solución.** Respaldo de la rama local y reset a la remota antes de trabajar.
El trabajo del día va por PRs a la rama de trabajo, nunca a upstream.

## El deploy pacman

**El problema.** Quería la versión nueva del par `omarchy`/`omarchy-settings` en
las PCs.

**La causa.** El repo personal sombrea al oficial con `pkgrel` 99+, y otra
máquina de la flota ya había publicado un par más nuevo que lo instalado acá.
Disparar otro release habría sido redundante: mismo contenido, build largo.

**La solución.** No disparé el release. Actualicé esta PC con el entrypoint
oficial de Omarchy (`omarchy update`), que es el único gatillo de distribución y
bloquea pacman directo. El par quedó en la versión publicada.

## Lo que queda

- El release automático del fork de skills no puede abrir su PR de versión:
  GitHub no permite a Actions crear PRs en ese repo. Falta habilitarlo o usar
  un PAT.
- Una migración del monitor de bloqueo pre-suspensión no aplicó porque su unidad
  no está cargada en la sesión; `omarchy-migrate` la reintenta y debería
  resolverse en el próximo login.
- La skill nueva no estaba instalada en esta PC: no corría el mecanismo de sync.
  Al final de la sesión se instaló el timer de sync de skills y quedó enlazada
  como el resto.
