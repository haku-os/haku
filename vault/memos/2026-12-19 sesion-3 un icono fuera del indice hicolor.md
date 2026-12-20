---
date: 2026-12-19T22:51:00-06:00
tags: [bitacora]
location: San Salvador
draft: false
---

El escritorio de la flota resuelve los iconos de las aplicaciones por nombre
dentro del tema `hicolor`. Esta sesión instaló un cliente de escritorio nuevo
desde el manifiesto de paquetes y después el icono no aparecía ni en el
lanzador ni en el dock. El trabajo se hizo sobre las raíces compartidas `/z*`
de la flota: el mismo grupo, el mismo ACL y el mismo contenido en todas las
PCs.

## El manifiesto nombra el paquete real

**El problema.** Había que dejar el cliente instalado de forma reproducible, y
también la biblioteca que Electron usa para el icono de bandeja. El nombre que
pide la aplicación no era el nombre del paquete.

**La causa.** El instalador de chezmoi busca cada entrada del manifiesto como
paquete real. Un *provide* virtual, el nombre con el que un paquete anuncia
que cumple una dependencia, no pasa esa búsqueda y se omite. En esta máquina
`libappindicator-gtk3` es ese *provide*; el paquete que hay que declarar es
`libappindicator`.

**La solución.** Antes de instalar, contrasté el paquete de AUR con el release
público de upstream. Después declaré en el manifiesto el cliente y el nombre
real de la biblioteca, y el apply los instaló. El manifiesto sigue siendo la
única lista: el script no lleva nombres propios.

## Un tamaño que el índice no lista no existe para el tema

**El problema.** La aplicación abría, el `.desktop` pedía el nombre correcto y
el PNG estaba en disco. Aun así, el lanzador y el dock mostraban el icono
genérico.

**La causa.** El paquete instala un solo archivo, de 1024×1024. El índice de
`hicolor` enumera los directorios que el tema tiene permitido buscar, y esa
lista llega hasta 512×512. Un PNG en `1024x1024` queda fuera del índice: GTK
puede saber que el nombre existe y no devolver ningún archivo, y Quickshell
hace lo mismo. Por eso otras aplicaciones que solo traen 512×512 sí se ven.
El dibujo no era el problema: la marca es clara y tiene contraste sobre el
dock oscuro.

Esto no contradice la regla anterior de la bitácora. Cuando el mismo nombre
ya está empaquetado en un tamaño indexado, Qt prefiere el del sistema y una
copia en el home no lo pisa. Acá el sistema no ofrecía ningún tamaño que el
tema pudiera abrir, así que el hueco se podía llenar desde el usuario.

**La solución.** La receta ya la usaba el paquete de webapps: publicar PNG de
256 y 48, tamaños que el índice sí lista. No la copié a ese paquete. El icono
roto venía de una aplicación ajena, y un reparador de todos los `.desktop` no
es trabajo de las webapps. La reparación vive en el apply de chezmoi: en cada
pasada, si un `Icon=` no se resuelve y hay una fuente, se rasterizan esos dos
tamaños en `~/.local/share/icons/hicolor`. Las copias se retiran cuando el
tema ya resuelve el nombre sin ellas o cuando el lanzador desaparece, y no
pisan un PNG del usuario que el apply no escribió. Si algún icono cambió, se
reinicia el shell, porque cachea los iconos al arrancar.

## Qué queda garantizado

Un paquete nuevo entra por el nombre real que `pacman` conoce. Y un icono
instalado solo en un tamaño fuera del índice deja de ser invisible: el apply
le deja los PNG de 256 y 48 que el lanzador y el dock sí pueden resolver. Las
webapps siguen publicando esos dos tamaños por su cuenta; el apply cubre el
resto de las aplicaciones.
