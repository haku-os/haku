---
date: 2026-12-08T10:56:50-06:00
tags: [bitacora]
location: San Salvador
draft: false
---

Mi flota son varias PCs que comparten las raíces `/z*` y convergen igual: pacman
instala el software del sistema y chezmoi aplica los dotfiles de cada usuario.
Las raíces compartidas son un solo almacenamiento visto desde todas las
máquinas (mismo grupo, mismo ACL, mismo contenido): eso da escritura a
cualquier usuario, pero no propiedad; cambiar los permisos de un archivo sigue
exigiendo ser su dueño.

## El resolver prefería una red que no existe

**El problema.** pacman no podía sincronizar sus bases: una descarga moría con
`Resolving timed out after 10000 milliseconds` mientras el resto de los mirrors
iba a velocidad de tortuga.

**La causa.** La red no tiene IPv6 (ni ruta por defecto ni dirección global),
pero el DNS devuelve registros AAAA igual. glibc prefiere IPv6 por defecto, así
que cualquier herramienta que resuelva con `getaddrinfo` (pacman, curl) intenta
primero una dirección inalcanzable y se queda esperando el timeout.

**La solución.** Una sola línea de precedencia en la configuración del resolver
de glibc (`gai.conf`) para preferir IPv4. Vive como dotfile de sistema en
chezmoi: un script idempotente que solo activa esa línea, conserva el resto del
archivo y pide sudo. No toqué pacman ni los repositorios.

## Un paquete instalado no es un paquete servido

**El problema.** El paquete del tablero estaba instalado a mano en la PC, pero
`pacman -S` no lo encontraba: el canal personal no lo servía.

**La causa.** El canal personal se alimenta de un workflow que publica solo
cuando detecta un cambio de versión. Si el `PKGBUILD` ya tenía la versión que se
había compilado a mano, el cron no tenía nada que hacer y nunca publicaba.
Además faltaban los secretos de publicación del repo de empaquetado: la deploy
key con escritura al canal y la clave GPG que firma las bases.

**La solución.** Cargué esos secretos (la clave GPG se sincronizó desde otro
repo de empaquetado que ya publicaba) y forcé una corrida con publicación. El
canal ahora sirve el paquete firmado, y lo declaré en el manifiesto de paquetes
de chezmoi para que cada PC lo reciba al aplicar sus dotfiles.

## Un solo camino de empaquetado

**El problema.** Los paquetes personales vivían en dos lugares a la vez: el
monorepo de empaquetado y repos `-arch` propios, con cinco paquetes duplicados.
Y la plantilla de los `-arch` solo sabía versionar por tags estables: un paquete
rolling que sigue la rama personal de un fork no tenía camino canónico.

**La causa.** Hay dos productores históricos: el monorepo viene del empaquetado
de la distro, y la plantilla se creó después para estandarizar solo el caso
release. El contrato de la plantilla está atado a tags, así que “lo último de
main” no encaja en su modelo de detección de cambios.

**La solución.** Extender la plantilla con un modo de versionado explícito en
`paquete.yml`: `tag` (release, el comportamiento actual) o `commit` (VCS, con
`pkgver` derivado del commit `rN.gSHA`). En modo `commit` la detección de
cambios se hace comparando contra la base de datos del canal, no guardando
estado en el repo: el canal pasa a ser la fuente de verdad de lo publicado. La
rama servida es siempre la `personal` del fork y el espejo de sync queda como
`upstream`, que es la convención ya formalizada (ADR 0024 de la flota, ADR 0012
del molde). La migración es uno por uno y en dos pasos: primero el hijo publica
la versión vigente, después se borra la copia del monorepo. El monorepo queda
solo con el par lockstep del sistema y un paquete de saludo que no migra.
Escribí el spec y lo partí en 14 tickets con edges de dependencia.

## Qué queda garantizado y qué sigue

Queda garantizado que la flota prefiere IPv4 aunque el DNS anuncie IPv6, que el
canal sirve el paquete del tablero y que el manifiesto lo declara, y que el
camino de empaquetado tiene un modo para servir main sin depender de un tag.
Sigue implementar los tickets (la plantilla primero), migrar los cinco
duplicados y el resto de los paquetes personales, y reducir el workflow del
monorepo a lo que de verdad queda ahí.
