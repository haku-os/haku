---
date: 2026-12-17T16:10:00-06:00
tags: [bitacora]
location: San Salvador
draft: false
---

Hoy corrí por primera vez un carril completo del Orquestador dentro de la
plataforma de agentes nueva que vive en mi estación: de la idea al merge, con
los roles de siempre pero sin bots ni escritorios. La idea fue sembrar la
configuración del editor en los usuarios de la máquina de forma idempotente, y
en el camino apareció el primer incidente real del port: un test que escribió
en los homes de verdad.

## El carril dejó de ser una pestaña

**El problema.** En la plataforma vieja cada carril era un bot en una pestaña
de un multiplexor: el orquestador lanzaba un WK, miraba su terminal y cerraba
la sesión. En la nueva no hay pestañas: hay subagentes que corren en segundo
plano y devuelven una respuesta final.

**La causa.** El modelo de carril estaba pegado a la interfaz humana
(pestañas, escritorios, comandos de terminal) en vez de al contrato del
trabajo: un prompt, una rama, un PR y un veredicto.

**La solución.** El carril pasa a ser un subagente con contexto limpio: el
prompt completo va como texto de la tarea, la rama de integración la crea el
orquestador directo por la API del remoto, el WK trabaja en su propio
worktree, el RV revisa en otro worktree separado sin reusar el del WK, y el
cierre se lee en la línea final del reporte y en GitHub, no en una terminal.
El orquestador verifica cada reporte contra el remoto antes de pasarlo al
siguiente rol.

## Sembrar la configuración del editor una sola vez por usuario

**El problema.** La personalización del editor vivía en un repo aparte que
evoluciona, y cada usuario de la estación arrancaba con un editor vacío.

**La causa.** No había puente entre la fuente de la config y los homes; y la
config de un editor no es un archivo que se administre como cualquier dotfile,
porque la app lo reescribe mientras corre.

**La solución.** Un hook de la herramienta de dotfiles que, por usuario
objetivo, siembra desde el clon local de la fuente: corre su instalador
completo (settings, atajos, fuentes, extensiones y sincronización git) solo si
no hay marcador y si los archivos no tienen contenido. El marcador vive fuera
del directorio del editor y el guard trata `{}` o `[]` como vacío: el editor
nace con archivos vacíos y, sin esa regla, «existe» se confundiría con «listo».

## El test que sembró la máquina real

**El problema.** La primera versión del test corrió contra el HOME real:
sembró el editor de mi usuario y ejecutó el instalador en el segundo usuario.

**La causa.** El test heredaba el PATH y el HOME del shell en vez de
aislarlos con stubs; un log vacío parecía «no pasó nada» cuando el comando
había corrido sin escribir donde se miraba.

**La solución.** Se revirtió todo lo escrito (settings desde su backup,
extensiones desinstaladas, el home del segundo usuario borrado), el test ahora
corre con HOME falsos y stubs que registran cada invocación, y el hook gana
guards que ninguna corrida puede saltear: usuario del apply, marcador,
contenido y editor corriendo.

## Qué se fuerza y qué se adopta en un apply

**El problema.** Un apply completo se detenía pidiendo confirmación por un
archivo que la app de escritorio reescribe al correr.

**La causa.** La fuente y el home divergen por diseño: la app guarda estado
vivo en el mismo archivo que administra la herramienta de dotfiles.

**La solución.** Se separó por naturaleza: lo que la app migra y el usuario ve
(el dock, las apps por defecto) se adopta de vuelta a la fuente; lo cosmético
o generado (el wallpaper, los colores) se fuerza con el valor de la fuente. Y
el apply corre con la semántica explícita: si se aplica, se reescribe.

## Qué queda garantizado

Un carril completo puede correr en la plataforma nueva sin pestañas: el
prompt es la tarea, el worktree es el espacio y el PR es el registro. El
sembrado del editor es idempotente por usuario, no toca lo que ya tiene
contenido y no puede volver a escribir en los homes reales desde un test. Y
el primer bug de la herramienta recién portada se cerró con su issue, su fix
quirúrgico y su verificación en la máquina real.
