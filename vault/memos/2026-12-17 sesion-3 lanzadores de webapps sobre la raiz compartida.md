---
date: 2026-12-17T21:39:00-06:00
tags: [bitacora]
location: San Salvador
draft: false
---

En la flota, las webapps y varias herramientas de terminal se abren desde
entradas `.desktop` instaladas en el home de cada cuenta. Un lanzador no es
más que una línea `Exec`: entrar a un directorio y arrancar la app. Esta
sesión empezó por un aviso de Electron al abrir el escritorio de OpenCode y
terminó en un bug de esos lanzadores: la ruta de trabajo estaba fijada al
home de una sola cuenta.

## La ruta de trabajo no puede ser la de una cuenta

**El problema.** Al abrir OpenCode Desktop desde el menú no pasaba nada
visible. Desde la terminal solo aparecía un aviso de Electron sobre una API
vieja, que no tenía relación con el fallo.

**La causa.** Los lanzadores hacían `cd "$HOME/<carpeta>" && exec …`. Ese
directorio solo existe en algunas cuentas: en las demás el `cd` falla y, por
el `&&`, la app nunca llega a arrancar. El error no se ve porque el lanzador
gráfico no tiene terminal que lo muestre, y el aviso de Electron era ruido
aparte: lo emite la propia app, no el lanzador.

**La solución.** El directorio de trabajo pasa a ser la raíz compartida de
repositorios de la flota (`/z*`), que existe con el mismo contenido y los
mismos permisos en todas las PCs y cuentas. El cambio se hizo en la fuente
que genera los `.desktop` (no editando los archivos instalados), se validó
con el verificador de webapps del repo y se reinstalaron las entradas a
nivel de usuario, que toman prioridad sobre las del sistema.

## Qué queda garantizado

Abrir una webapp o una TUI desde el menú ya no depende de que exista un
directorio en el home de la cuenta que la lanza: todas parten de la misma
raíz compartida. Y un aviso de Electron no vuelve a confundirse con un
lanzador roto: si la ventana no aparece, el problema está en la línea `Exec`,
no en el log de la app.
