---
date: 2026-12-10T14:37:03-06:00
tags: [bitacora]
location: San Salvador
draft: false
---

Mi setup de escritorio se aplica con chezmoi sobre varias cuentas de una misma
estación: cada usuario recibe una copia renderizada del mismo repo, y las raíces
compartidas `/z*` guardan la fuente. Todo lo que un perfil usa debería nacer en
el repo, no en lo que se hizo a mano en un momento dado. Esta sesión sumó un
reproductor de música a la flota y le dio un atajo de teclado.

## El problema

Quería abrir el reproductor de música con Super+Alt+6, igual que ya abro el
gestor de archivos, el navegador, las notas, el correo y el reproductor de video
con Super+Alt+1..5. Instalarlo a mano en mi máquina habría funcionado hasta el
siguiente apply, o hasta el siguiente equipo; y editar el atajo directamente en
el archivo vivo de Niri habría durado hasta que chezmoi lo volviera a generar.

## La causa

Son dos capas con dueños distintos. Los paquetes no los instala un script con
su propia lista: los declara un manifiesto único, y el instalador solo se
dispara cuando cambia el hash de ese manifiesto. Por eso agregar software es
editar un dato, no código. El atajo, en cambio, vive en la configuración de Niri
que chezmoi renderiza desde la configuración personal del perfil; el archivo del
home es salida, no fuente. Tocar cualquiera de las dos capas en el lugar
equivocado deja una instalación que existe hasta el próximo apply.

## La solución

Declaré el paquete en el arreglo de AUR del manifiesto único y cablé
`Mod+Alt+6` en la configuración personal de Niri, junto a los lanzadores 1..5 del
dock (`Mod` es la tecla Super), extendiendo el comentario del dock a 1..6. El
atajo lanza el binario del reproductor; la instalación la resuelve el próximo
apply al detectar el hash nuevo. Antes de publicar verifiqué que el paquete
exista en AUR, que el binario se llame como lo invoca el atajo, y que el bind
parseara como KDL válido con `niri validate`.

## Qué queda garantizado

Un solo lugar donde declarar paquetes y un solo lugar donde declarar atajos.
Cualquier cuenta de la flota que aplique el repo recibe el reproductor y el
atajo sin pasos manuales, y el gesto queda consistente: Super+Alt+N abre la
N-ésima aplicación del dock.
