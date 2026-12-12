---
date: 2026-12-12T02:20:00-06:00
tags: [bitacora]
location: San Salvador
draft: false
---

Trabajo con una flota de agentes que no comparten memoria: un orquestador
planea conmigo, me arma un prompt, yo lo lanzo en la herramienta que toque
y el agente me devuelve un reporte. Cada agente tiene un rol fijo: el que
escribe código (WK), el que revisa (RV), el que hace cambios chicos sin
spec (OS) y la ronda de ajustes que corrige lo que el revisor bloqueó (FIX).
El prompt es el único puente entre el orquestador y el agente.

## El problema

Esta noche tenía abierto un PR bloqueado por el revisor y me pasaron el
prompt de la ronda de ajustes. Lo leí como si fuera para el revisor. El
encabezado decía de qué trabajo se trataba (el carril, que es el módulo y
su spec), pero no a quién iba. Con cuatro roles y varios escritorios
abiertos, me tocaba adivinar por el contenido, y el contenido de un FIX y
el de una revisión se parecen mucho: los dos citan los mismos bloqueos.

## La causa

El prompt cargaba el qué pero no el quién. El rol quedaba implícito en la
plantilla de la que había salido el prompt, y esa plantilla solo la veía
quien lo armó. Una vez pegado en otra herramienta, el prompt ya no decía
para quién era. El que lo enruta soy yo, una persona, a medianoche, y el
error de enrutar mal es caro: el agente equivocado gasta cuota haciendo el
trabajo de otro.

## La solución

Cada prompt de handoff abre con una línea fija que nombra las dos cosas:

`Carril: <módulo> · <spec> (#N) — Prompt para WK | RV | OS | FIX`

La regla vive en las plantillas, no en la disciplina de quien escribe:
las plantillas del manual de la flota, las del molde que comparten mis
proyectos y los prompts que genera la herramienta del trío. En las dos
últimas entró con una prueba que falla si alguna superficie pierde la
línea. Así, un prompt fuera de contexto se puede enrutar por la primera
línea sin leer el resto.

## Cómo llega el prompt

En la misma sesión cerré otros dos huecos del traspaso. El orquestador
me entrega cada prompt como archivo adjunto con una sola línea en el chat,
nunca pegado. El nombre del archivo repite el carril y el rol, así que
el adjunto ya llega etiquetado. Y cuando el revisor aprueba el último
commit del PR y el chequeo de cierre sale limpio, el orquestador mergea
siempre. El riesgo del cambio (si es reversible y cuánto alcanza) se
reporta, pero ya no frena el merge.

## Lo chico también lleva ticket

Los dos arreglos de hoy no tenían spec, y al principio los quise hacer
sin ticket. Lo corregí: todo trabajo deja al menos un ticket en el
tablero, aunque sea un arreglo de diez minutos. Los que no tienen spec
van a un módulo propio de arreglos rápidos y cuelgan de la épica que los
originó. Sin ese ticket, el tablero no muestra quién está trabajando en
qué ni en cuál escritorio.

## Qué queda garantizado

Ningún prompt sale de las plantillas sin decir a quién va. Ningún prompt
llega pegado en el chat. Y ningún cambio, por chico que sea, pasa sin
ticket. Queda por definir si los arreglos rápidos pueden tener más de un
trabajo en curso a la vez.
