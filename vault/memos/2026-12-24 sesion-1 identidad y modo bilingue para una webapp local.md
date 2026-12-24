---
date: 2026-12-24T12:43:00-06:00
tags: [bitacora]
location: San Salvador
draft: false
---

El escritorio de la flota integra aplicaciones web locales como lanzadores de
sistema con icono propio en el dock, y gestiona la configuración de usuario de
forma declarativa con chezmoi. Esta sesión incorporó
[torrential](https://github.com/nexxeln/torrential) —un motor local de búsqueda
y reproducción con interfaz web— y resolvió cómo exponerlo como dos
aplicaciones distintas en el escritorio (una priorizando audio en español y
otra en idioma original con subtítulos) sin romper la identidad de ventanas en
Wayland ni introducir deriva en los dotfiles.

## Dos modos de idioma sobre un solo motor sin deriva

**El problema.** Quería alternar rápido entre buscar contenido con audio en
español y caer al audio original con subtítulos en español, pero la
configuración del motor solo admite un idioma preferido a la vez. Si fijaba ese
idioma en una plantilla completa de los dotfiles, cambiar de modo desde el
escritorio dejaba deriva permanente y arriesgaba pisar claves locales de
indexadores que el usuario agregue después.

**La causa.** Al revisar el motor vi que no congela las preferencias al
arrancar: re-lee el archivo de configuración en vivo en cada búsqueda y
reproducción. Además, los subtítulos en línea (vía OpenSubtitles por hash del
archivo) son independientes del idioma de búsqueda y el reproductor web
recuerda en el navegador el último idioma elegido.

**La solución.** En los dotfiles del escritorio dejé la instalación del binario,
el servicio de usuario y la skill de agentes, junto con una convergencia
parcial sobre la configuración: solo asegura las claves estables
(actualizaciones automáticas, reproductor local con preferencias bilingües y
subtítulos en línea) y preserva intactos tanto el idioma activo como los
indexadores locales. Un wrapper ligero recibe el modo deseado, actualiza el
idioma al vuelo sin reiniciar el motor, consulta la URL real al daemon —que
usa el puerto fijo `47919` con respaldo automático a otro puerto libre y
arranca el servicio si estaba detenido— y abre la ventana.

## Identidad única en Wayland para dos webapps locales

**El problema.** Al agregar los dos lanzadores al paquete de webapps del
sistema, ambos abrían con el mismo `App ID` que otra aplicación local que ya
escucha en `127.0.0.1`. Como el dock exige una coincidencia única por
`StartupWMClass`, el emparejamiento se rompía y las ventanas perdían su icono.

**La causa.** En Wayland, Chromium construye el `App ID` de una ventana en modo
`--app` a partir del host, la ruta y el nombre del directorio de perfil: omite
el puerto e ignora `--class=` incluso cuando arranca un proceso aislado.
Intentar diferenciarlos con subdominios `*.localhost` tampoco sirve porque el
motor bloquea cualquier `Host` distinto de `127.0.0.1` o `localhost` con `403`
como protección contra *DNS rebinding*.

**La solución.** El wrapper reescribe la dirección local a `localhost` y lanza
cada modo con un directorio de estado y un nombre de perfil dedicados. Con eso
Chromium emite dos `App ID` distintos y estables (`chrome-localhost__-<perfil>`)
que coinciden uno a uno con cada `.desktop` y con sus iconos PNG diferenciados
en `hicolor`, sin colisionar con otros servicios en `127.0.0.1`. Como beneficio
adicional, cada perfil mantiene su propio `localStorage`, de modo que cada
lanzador recuerda por separado su preferencia de subtítulos.

## Qué queda garantizado

Los perfiles del escritorio reciben el motor, su servicio de usuario, la skill
y el lanzador bilingüe de forma reproducible y sin deriva al alternar de modo.
El paquete de webapps publica ambos accesos con iconos legibles y clases de
ventana únicas para todo el sistema, y tanto el reproductor web como el
reproductor local quedan alineados para alternar entre español e inglés.
