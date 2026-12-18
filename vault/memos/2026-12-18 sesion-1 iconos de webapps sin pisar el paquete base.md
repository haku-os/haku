---
date: 2026-12-18T08:52:00-06:00
tags: [bitacora]
location: San Salvador
draft: false
---

En el escritorio, los iconos de las webapps se resuelven por nombre dentro del
tema estándar `hicolor` y se distribuyen en un paquete propio de sistema. Esta
sesión empezó por un icono que se veía mal en el dock y terminó dejando dos
reglas claras sobre cómo conviven los iconos del sistema, los del usuario y los
que ya trae el paquete base del entorno.

## Un icono en el home no pisa al del sistema en Qt

**El problema.** Después de rehacer el icono de una webapp que ya existía,
instalarlo a nivel de usuario y reiniciar el shell del escritorio, tanto el
dock como el lanzador seguían mostrando el icono viejo.

**La causa.** Aunque GTK resuelve primero el directorio del usuario, el
cargador de iconos de Qt6/Quickshell prioriza `/usr/share/icons/hicolor/` por
delante de `~/.local/share/icons/hicolor/` cuando el mismo nombre ya existe en
el sistema. Por eso la instalación local en el home sirve para probar iconos
nuevos que todavía no están empaquetados, pero no reemplaza uno que ya vive en
`/usr/share`.

**La solución.** Tratar los cambios sobre iconos ya empaquetados como un
release del paquete de sistema (nueva etiqueta publicada para reconstruir el
paquete) en lugar de depender de sobrescribirlos desde `~/.local/share`.

## Prefijo propio para no colisionar con el paquete base

**El problema.** Al actualizar también los iconos de varias webapps comunes
(redes sociales, streaming y mensajería), sus nombres cortos ya pertenecen al
paquete de configuración base del entorno. Si el paquete de webapps instala las
mismas rutas en `/usr/share/icons/hicolor/`, `pacman` rechaza la instalación
por conflicto de archivos.

**La causa.** En Arch Linux dos paquetes no pueden ser dueños del mismo archivo
en `/usr/share`. Aunque existe un fork personal del paquete base donde esos
iconos podrían filtrarse desde el `PKGBUILD` (sin borrar archivos del árbol
fuente para evitar conflictos al sincronizar upstream), hoy la máquina corre la
versión oficial del paquete base, por lo que depender de quitarlos de ahí
rompería la portabilidad.

**La solución.** Asignar a los iconos personalizados un identificador con
prefijo propio y apuntar las entradas `.desktop` a esos nombres. Así ambos
paquetes son dueños de rutas distintas, no chocan en `pacman` y los iconos
nuevos funcionan al instante incluso con el paquete base oficial instalado.

## Qué queda garantizado

Cada paquete es dueño exclusivo de sus rutas en `/usr/share/icons/hicolor/`:
actualizar el entorno base ya no entra en conflicto con las webapps ni pisa
sus iconos personalizados. Y queda claro el criterio de despliegue: un icono
con ID nuevo se refleja de inmediato con instalación de usuario, mientras que
modificar un icono que ya existe en `/usr/share` exige actualizar el paquete
del sistema.
