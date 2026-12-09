---
date: 2026-12-08T23:57:17-06:00
tags: [bitacora]
location: San Salvador
draft: false
---

Mi flota son varias PCs que comparten las raíces `/z*` y convergen igual: pacman
instala el software del sistema y chezmoi aplica los dotfiles de cada usuario.
Esta sesión fue en una máquina con una conexión lenta que se corta todo el
tiempo: la actualización del sistema no terminaba nunca y había que retomarla
una y otra vez. Los scripts que armé viven en una raíz compartida, así que
cualquier máquina de la flota puede correrlos.

## Actualizar de a un paquete rompe la transacción

**El problema.** `pacman -Syu` se cortaba a mitad de la descarga y perdía lo
bajado. Como paliativo probé instalar paquete por paquete, y apareció otra clase
de fallo: paquetes que dependen de la versión exacta de una librería compartida
—un gestor de ventanas y su toolkit, por ejemplo— no se pueden actualizar de a
uno.

**La causa.** La resolución de dependencias es global sobre la transacción. Si
la partís, cada paquete se resuelve contra el estado actual y cualquier par que
deba subir de versión junto queda en un callejón sin salida. A eso se suma que
una descarga cortada descarta el archivo parcial: reintentar un paquete grande
desde cero es lo peor que se puede hacer con una conexión mala.

**La solución.** Separar descarga de instalación. Se descarga toda la
transacción junta (`pacman -Suw`), lo que conserva la coherencia global, y cada
reintento aprovecha el cache: pacman salta lo que ya está bajado. Solo cuando
está todo, se instala desde el cache sin tocar la red. Nunca se instala una
transacción a medias. Encima van hasta veinte reintentos de descarga y tres
pasadas completas: un corte de red es reintentable, un conflicto de transacción
no lo es y se abandona temprano.

## Terminar sin apagar: el resultado se anuncia

**El problema.** Una corrida desatendida termina y no hay nadie mirando la
pantalla; quería saber si quedó todo o cuántos paquetes quedaron pendientes.

**La causa.** Apagar la máquina no es el resultado que quiero: pierdo el estado
visible y la sesión que puedo necesitar para decidir cómo seguir. El canal
natural es la notificación del escritorio más un sonido.

**La solución.** Al terminar, el script anuncia el resultado con
`notify-send` y reproduce un sonido de freedesktop. El detalle de
arquitectura: un proceso desacoplado no siempre tiene el bus de sesión en su
entorno, así que antes de notificar se apunta al bus del usuario; el sonido se
resuelve con fallbacks entre los reproductores disponibles. El apagado quedó
como opción explícita, no como comportamiento por defecto.

## Qué queda garantizado y qué sigue

Queda garantizado que un corte no deja la transacción a medias, que los
reintentos no rebajan lo ya descargado y que el final de una corrida
desatendida se anuncia en el escritorio con sonido. Sigue correr las pasadas
restantes y revisar la lista de pendientes que deja el propio script.
