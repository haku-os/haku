---
date: 2026-12-09T22:37:29-06:00
tags: [bitacora]
location: San Salvador
draft: false
---

Mi setup de editores es un repo de configuración que se aplica en cualquier
máquina de la flota, cuyas raíces compartidas son `/z*` (mismo grupo, mismo ACL,
mismo contenido). Hasta ahora el mismo trabajo vivía en dos editores con dos
verdades distintas: uno con la configuración vieja y enorme, otro con una
minimalista. Esta sesión eligió una sola verdad, reordenó el documento para que
se pueda leer y auditar, y reconcilió la configuración antigua por partes sin
perder nada.

## El problema

No sabía cuál configuración era la buena. El editor "de pruebas" tenía el
volcado acumulado de años (más de nueve mil líneas), el de producción una
versión recortada, y las listas de extensiones de cada uno ya no coincidían con
lo que los ajustes esperaban: decenas de claves apuntaban a extensiones que ya
no existían y el editor las marcaba como desconocidas. Peor: mientras yo
editaba el archivo por fuera, el editor lo reescribió desde su copia en memoria
y toda la reorganización desapareció de golpe.

## La causa

Dos ideas de arquitectura. Primero, el archivo de settings no es salida
generada ni entrada pura: es un documento compartido con **varios
escritores** (la UI del editor, el sync y las ediciones externas), y el último
que escribe impone una foto completa, sin fusionar. Cualquier mejora externa se
puede perder si el editor guarda desde un modelo viejo. Segundo, el documento
había crecido como vertedero: ajustes del core mezclados con los de cada
extensión, sin orden ni secciones. Sin estructura no hay forma de responder la
única pregunta que importa antes de tocar nada: "¿se perdió algo?".

Las extensiones eran la capa oculta: una clave solo existe si la extensión que
la declara está instalada, y viceversa.

## La solución

**Una sola fuente y dos roles.** El repo es la verdad; el editor estable es
producción y el editor de pruebas es laboratorio. La sincronización va en una
sola dirección (repo → editores): lo que se experimenta en el laboratorio se
reconcilia a mano y nunca se sube solo.

**El documento se reorganiza, no se reescribe a ojo.** Pasó de 2155 a unas
1300 líneas organizadas en secciones temáticas con índice (apariencia, editor,
terminal, git, lenguajes, extensiones, seguridad, datos voluminosos, anexo de
descartes). Cada valor y cada comentario inline viajó con su clave. La
verificación no fue visual: igualdad semántica del JSON completo, inventario de
todas las hojas, multiset de valores, orden de los arrays y un inventario de
comentarios comparado fragmento a fragmento contra el archivo original.

**La configuración se reconcilia por slices.** Cada rango se clasifica clave
por clave: nueva, duplicada igual o conflicto. Los conflictos se deciden uno a
uno y nada se aplica en silencio; lo que se omite queda documentado con el
motivo (extensiones que no existen, modelos de IA retirados, rutas de otra
máquina).

**Los puntos peligrosos se marcan con checkpoints.** Antes de cada paso
destructivo se versiona un backup con nombre descriptivo, y los hitos se marcan
con tags. Si el editor vuelve a sobrescribir el archivo, se reconstruye desde el
checkpoint más la diferencia conocida.

**Lo que no tiene dueño se depura.** Una extensión cuyo namespace no declara
nada, o una clave que ninguna extensión reconoce, se elimina; se prefiere un
listado pequeño y coherente a uno grande e inerte.

## Qué queda garantizado

La configuración está consolidada en un documento con índice, auditado dos
veces contra dos checkpoints independientes: mismas 300 claves, mismos valores,
mismo orden de arrays y cero comentarios perdidos. Cada diferencia restante con
el archivo original es una decisión explícita, no un accidente. El repo es la
fuente de verdad, y si el editor la pisa otra vez, hay de dónde reconstruirla.
