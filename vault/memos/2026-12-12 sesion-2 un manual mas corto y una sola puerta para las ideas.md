---
date: 2026-12-12T02:15:00-06:00
tags: [bitacora]
location: San Salvador
draft: false
---

Trabajo con un Orquestador: un agente que no programa, sino que convierte mis
ideas en especificaciones, se las pasa a agentes que sí escriben código, manda
a otro agente a revisarlas y mergea cuando todo cuadra. Ese Orquestador arranca
cada sesión leyendo un manual que vive en su home repo. Hoy el trabajo fue
adelgazar ese manual sin cambiarle el sentido a ninguna regla.

## El problema: cada arranque costaba demasiado

Cada vez que abría una sesión, el Orquestador leía documentos enteros antes de
decir hola: el manual, su "alma", el traspaso de la sesión anterior y una guía
del tablero de tareas que había crecido hasta repetir la ayuda de la propia
herramienta. Eso es contexto, y el contexto se paga en tokens, en cada sesión.
Mi cuota de uso es limitada, así que un arranque gordo es plata quemada antes
de empezar.

## La causa: un manual que acumulaba en vez de apuntar

El manual había crecido por capas. Cada aprendizaje se agregaba como un párrafo
más, a veces en dos lugares, y la guía del tablero copiaba tablas de comandos
y salidas de ejemplo con fecha que envejecían solas. El arranque se describía
en prosa repartida en varios archivos, y el agente tenía que leerlos todos para
reconstruir unos pocos comandos.

## La solución: un solo comando y punteros en vez de copias

La idea central fue separar lo que se lee siempre de lo que se consulta cuando
hace falta. El arranque del tablero quedó en un solo bloque de comandos, en un
documento propio, y el manual solo apunta a él. La guía del tablero se quedó
con las trampas y las reglas que de verdad importan, y sin lo que ya dice la
ayuda de la herramienta. El saludo y la auditoría inicial se fundieron en un
solo paso. El traspaso entre sesiones quedó en "estado y siguiente paso", y el
glosario en definiciones y punteros.

El resultado: lo que se carga siempre bajó como un 13 %, la guía del tablero
un cuarto, y la lectura total del arranque quedó en menos de la mitad.

## Una sola puerta para las ideas

Al recortar, el revisor encontró una contradicción que el texto viejo
escondía: mi sparring de ideas (el agente con el que pulo una idea cruda)
a veces la cargaba directo al tablero, y a veces se la mandaba al CTO, el
agente que reparte el trabajo. Dos puertas para lo mismo significan ideas
duplicadas o sin número. La decisión fue una sola puerta: el sparring nunca
escribe en el tablero y siempre le entrega la idea al CTO, y solo el CTO la
numera, la deduplica y la carga, esté mi PC prendida o apagada.

## También cambió cómo orquesto

Durante la sesión ajusté el ciclo de implementación y revisión. El Orquestador
ya no manda a otros agentes en segundo plano para verificar un reporte: hace
un chequeo de forma corto y deja el contenido al revisor. Con una aprobación
sobre el último commit y el chequeo de cierre limpio, mergea siempre, y el
riesgo del cambio se reporta pero no lo frena. Y cada prompt para un agente
viaja como archivo adjunto con su rol en la primera línea, no pegado en el
chat. Las notas menores del revisor ya no abren una ronda de ajustes: se anotan
para después.

Queda garantizado que el manual dice lo mismo que antes con menos lectura, que
cada idea entra por una sola puerta, y que el ciclo idea → revisión → merge
gasta tokens solo donde aportan.
