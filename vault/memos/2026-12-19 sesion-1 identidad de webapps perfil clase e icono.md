---
date: 2026-12-19T19:40:00-06:00
tags: [bitacora]
location: San Salvador
draft: false
---

Las webapps del escritorio de la flota son entradas `.desktop` que abren un
navegador en modo aplicación. Detrás hay un modelo de identidad que esta sesión
tuvo que hacer explícito: la misma URL puede representar cuentas distintas y el
dock necesita distinguirlas. El trabajo se hizo sobre las raíces compartidas
`/z*` de la flota, que son el mismo grupo, el mismo ACL y el mismo contenido en
todas las PCs.

## Perfil, clase e icono son tres nombres distintos

**El problema.** Al duplicar el lanzador de un servicio para entrar con otra
cuenta, la copia abría la misma sesión que la original, y el dock mostraba
ambas ventanas bajo el mismo icono.

**La causa.** En los navegadores basados en Chromium conviven tres capas que es
fácil confundir:

- el **perfil** (`--user-data-dir` o el directorio propio de cada canal) guarda
  cookies y sesión: dos ventanas del mismo perfil son la misma cuenta;
- la **clase de ventana** (`--class`) solo bautiza la ventana; el dock la usa
  para asociarla a una entrada `.desktop`, pero no aísla nada;
- el **nombre del icono** es un espacio global que Qt resuelve primero en el
  sistema y después en el home.

**La solución.** Una cuenta por canal de navegador. Cada canal tiene su propio
perfil, así que las sesiones quedan separadas sin configuración extra. Cuando
varios canales comparten el mismo prefijo de App ID (por ejemplo Chrome beta,
canary y unstable), el lanzador fija una `--class` explícita y declara esa misma
clase en `StartupWMClass`; el dock exige coincidencia única y dos entradas con
la misma clase devuelven `null`.

Para dos cuentas del mismo servicio en el mismo navegador no alcanza con
duplicar el `.desktop`: hace falta un segundo perfil y una segunda clase. Con
nueve canales ya hay nueve sesiones disponibles, así que el perfil extra solo
se necesita cuando se quieren más cuentas que canales. El precio es inherente
al aislamiento: cada perfil se loguea una vez, y no hay forma de tener cuentas
separadas compartiendo el mismo almacén de cookies.

## El icono empaquetado se cambia con un release

**El problema.** El icono nuevo de una webapp existente seguía sin verse
después de reinstalarlo en el home y reiniciar el shell.

**La causa.** Es la regla que ya quedó documentada en la bitácora: para un
mismo nombre, Qt6/Quickshell resuelve antes `/usr/share/icons/hicolor` que
`~/.local/share/icons/hicolor`. La copia local sirve para iconos nuevos, no
para reemplazar uno que ya vive en el paquete.

**La solución.** Tratar el cambio como release del paquete del sistema:
etiqueta nueva, actualización del empaquetado y reinstalación. La alternativa de
renombrar el icono para esquivar la colisión se evaluó y se descartó porque
obliga a mantener un nombre artificial para siempre. Cuando la marca ya tiene
un icono en el tema, conviene reutilizarlo en vez de inventar otro nombre.

## Qué queda garantizado

Cada lanzador representa una cuenta y una ventana identificables: el perfil
separa la sesión, la clase separa el dock y el nombre del icono decide qué PNG
se ve. Varias cuentas pueden estar abiertas a la vez sin pisarse, y un cambio de
icono ya empaquetado sigue el camino del release en lugar de una copia local
que nunca va a ganar.
