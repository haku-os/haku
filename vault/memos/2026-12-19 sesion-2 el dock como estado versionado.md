---
date: 2026-12-19T19:50:00-06:00
tags: [bitacora]
location: San Salvador
draft: false
---

Los dotfiles de la flota se manejan con chezmoi desde una raíz compartida
(`/z*`: mismo grupo, mismo ACL y mismo contenido en todas las PCs). El dock del
escritorio guarda su disposición en un JSON que el propio shell reescribe
mientras se usa: es estado de usuario, no configuración estática. Esta sesión lo
llevó de vuelta al repo y lo dejó reproducible.

## El estado vivo también es fuente

**El problema.** El dock se reordena y se ancla a mano, y esos cambios viven
solo en el home. Al querer versionarlos, el archivo del repo ya no coincidía con
el real, y no había forma de saber qué se perdería al aplicar.

**La causa.** Hay dos copias del mismo estado: la viva, que el shell reescribe,
y la del repo, que chezmoi aplica. Un apply completo toma la del repo y pisa la
viva; por eso el repo además tenía deriva en otros archivos ajenos al dock.

**La solución.** Se trabajó en un worktree aparte, se copió el JSON vivo sobre la
plantilla de chezmoi conservando la expresión que resuelve el home
(`{{ .chezmoi.homeDir }}` para la carpeta de descargas), y se verificó que la
plantilla renderizada fuera idéntica al archivo real antes de commitear. El
merge fue normal; el deploy se hizo aplicando solo ese destino con chezmoi, no
el apply completo, justamente para no pisar la deriva local ajena a este cambio.
La segunda actualización (anclar dos lanzadores nuevos) siguió el mismo
procedimiento sobre el worktree existente.

## Qué queda garantizado

La disposición del dock es reproducible desde el repo y aplicarla no toca otros
archivos del home. El procedimiento para el próximo cambio queda fijado: diff
contra la plantilla, copiar el estado vivo, validar el render, commit, merge y
apply dirigido.
