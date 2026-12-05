---
date: 2026-12-05T10:20:00-06:00
tags: [bitacora]
location: San Salvador
draft: false
---

Uso un fork personal de [Omarchy](https://omarchy.org): las máquinas de la
flota no hablan con el upstream oficial para paquetes; hablan con un
**repo pacman propio** — el canal personal — que publica el par
`omarchy` / `omarchy-settings` sombreado (mismo nombre que upstream,
`pkgrel` alto) firmado con nuestra clave. La convergencia de toda la
flota es un solo gatillo: `omarchy update`.

Ese diseño tiene tres piezas que hoy importan para entender un fallo
que se veía como “confianza GPG rota” en el update:

## Quién firma qué

Pacman distingue **firma de paquete** y **firma de la base de datos**
del repo (el índice). Firmamos los paquetes siempre: eso es la
confianza real. Firmar también el índice es opcional y, en la
práctica, choca con cómo corre Omarchy: mucho `pacman` de usuario (sin
root) no puede abrir el keyring del sistema. Si el cliente pide o
infiere verificación del índice y la firma del índice está presente,
el proceso sin privilegios falla aunque los paquetes estén bien.

La postura del fork es: **paquetes firmados; índice no exigido en el
cliente**. Así la flota confía en lo que instala, sin depender de que
un proceso no-root lea el keyring global de pacman.

## Un solo stanza, un solo dueño

El bloque del canal personal tiene que existir **una vez** en la
config que ve pacman. Hay dos formas históricas de meterlo: un
archivo Include aparte o un bloque inline que el refresh de Omarchy
inyecta desde un snippet del paquete. Si conviven las dos, pacman
registra la misma base dos veces y cualquier herramienta que asuma
un mapa limpio de repos (por ejemplo el camino AUR del update) se
rompe.

La arquitectura actual deja un dueño claro: el **snippet empaquetado**
más el hook de refresh de pacman. El Include legacy y los hooks
locales que lo reintroducían salen del camino. El paquete de settings
solo siembra hooks en usuarios nuevos; las máquinas ya vivas
necesitan que ese hook llegue al home — eso forma parte del modelo de
distribución, no de un arreglo puntual en una PC.

## El orden del update importa

`omarchy update` no es solo un upgrade de pacman. Después corre
**migraciones** en orden. Algunas esperan a que un paquete aparezca
en el repo (waiters). Si una migración anterior dice “esperá al
próximo update”, **nada de lo que viene después corre** en esa
pasada.

Por eso un cambio de política de firmas o de forma del stanza no
puede vivir *después* de un waiter que, justamente, necesita un
`pacman` limpio para sondear el repo. En el fork esa política vive
*antes* de esos waiters; el sondeo que necesita privilegio usa el
camino con privilegios. Así la flota puede aplicar el modelo de
confianza aunque upstream todavía tenga waiters pendientes.

## Qué ve una máquina de la flota

Tras un `omarchy update` al canal personal actual: un solo bloque del
repo personal, paquetes verificados, sin exigir firma del índice, sin
Include duplicado. Otra PC del mismo fork converge igual — no hay
estado mágico en esta caja. Lo que aún espere paquetes upstream
simplemente se pospone; no deshace el modelo de confianza del canal
personal.
