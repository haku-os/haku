---
date: 2026-12-09T00:19:49-06:00
tags: [bitacora]
location: San Salvador
draft: false
---

Mi setup de editores es un repo de configuración que se aplica en cualquier
máquina de la flota, cuyas raíces compartidas son `/z*` (mismo grupo, mismo ACL,
mismo contenido). Ese repo hablaba un solo idioma: Cursor. Esta sesión lo volvió
multi-editor (VS Code, Cursor y Antigravity) y, de paso, cambió cómo viajan las
extensiones.

## El problema

Instalaba la misma configuración en otro editor y el resultado ya no era el
mismo: atajos que no respondían porque apuntaban a comandos que solo existen en
un fork, claves que yo había cambiado a mano en ese editor y desaparecían, y
extensiones que en un marketplace faltaban o cuyo comando se quedaba colgado
sin decir por qué. Con la conexión de esta zona, además, cada editor repetía la
misma descarga.

## La causa

Dos piezas. Primero, el instalador trataba la configuración del editor como
salida del repo, cuando en realidad es un archivo vivo que el editor también
escribe: ajustes que cambio desde la UI, atajos nuevos. Copiarlo completo es
perder eso. Segundo, el marketplace y su CLI no son el motor: los tres forks
comparten la API de extensiones pero no el catálogo ni el cliente, y uno
directamente se cuelga. Pedirle a cada editor su propia copia repite trabajo y
hereda las fallas de cada uno.

## La solución

**La configuración se fusiona, no se pisa.** El repo aporta lo compartido; el
archivo local conserva lo suyo. Clave por clave: si existe en ambos gana el
repo, y lo que solo está en la máquina se preserva junto con sus comentarios.
Así el editor puede seguir escribiendo en su configuración sin que la próxima
instalación la borre.

**Las extensiones se descargan una vez.** Un VSIX no es más que el paquete de
una extensión: lo que el marketplace entregaría, pero como archivo. Como los
tres editores comparten la API, el mismo archivo sirve para los tres y para
cualquier usuario de la máquina que esté en el grupo compartido. De ahí los dos
escenarios: con conexión normal cada editor usa su marketplace; con internet
lento se descarga una sola vez a la raíz compartida y se instala offline, sin
tocar red ni marketplace.

**La sincronización es una sola.** Un script detecta el editor que tiene
repositorio, alinea su rama con la remota y hace backup antes de traer cambios.

## Qué queda garantizado

La misma configuración (settings, atajos, fuentes) está aplicada en los tres
editores sin claves perdidas, y un mismo VSIX se instala en los tres: probado en
el editor cuyo marketplace se cuelga, donde la instalación local tarda menos de
un segundo. Las extensiones que no existen fuera de un marketplace quedan
documentadas con el reemplazo que trae cada editor.
