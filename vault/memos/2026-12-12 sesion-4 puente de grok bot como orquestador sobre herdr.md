---
date: 2026-12-12T14:25:00-06:00
tags: [bitacora]
location: San Salvador
draft: false
---

Mi entorno de trabajo con agentes de código corre sobre **Herdr App** (una
interfaz gráfica que organiza sesiones de agentes como una bandeja de entrada) y
`hc` (`herdr-core`, el motor de terminales persistentes que los mantiene vivos en
segundo plano). Hoy aterrizamos la arquitectura para que
[Grok Bot](https://x.ai/bot) —los asistentes en la nube siempre encendidos de
xAI— deje de ser una ventana aparte desde la que copio y pego prompts a mano y
se convierta en el orquestador directo de mis agentes en toda la red local.

## El problema: un protocolo de chat sin puente hacia afuera

Al revisar la documentación de
[herdr-chats](https://github.com/iurysza/herdr-chats) —el módulo que dibuja
conversaciones uno a uno dentro de Herdr App— aparecía soporte nativo para
hilos de **Grok Bot** (con su propio ícono y badges en la bandeja de entrada).
A primera vista parecía que ya existía un conector listo para hablar con Grok
desde el terminal, pero en la práctica todavía tenía que copiar cada prompt a
mano desde el navegador y pegarlo en el agente local.

Además, aunque `hc` ya permite inyectar texto en cualquier terminal vivo y
vincular varias máquinas sobre SSH, sus comandos no estaban documentados de
forma centralizada ni existía un comando estable para que procesos externos
(servicios del sistema, webhooks o bots remotos) hablaran con los agentes sin
depender del `PATH` de una sesión interactiva.

## La causa: el interfono estaba instalado, pero faltaba el cable a la calle

Una analogía simple aclara por qué existía esa confusión: `herdr-chats` solo
instala el **interfono dentro de casa**, no el **cable telefónico hacia
afuera**. Cuando verificamos todos los repositorios públicos del autor original,
confirmamos que los scripts `grokbot-bridge` y `grokbot-send` que menciona su
documentación son privados de su entorno en macOS; lo único público es la
convención de formato (`[grokbot task <id>] ...`) que permite registrar ambos
lados de una charla en el historial local.

A nivel de modelo, el puente tiene dos capas completamente distintas:

1. **La capa local (entrega y trazabilidad):** inyectar una orden en un agente
   vivo con `hc`, evitar que se confunda con una charla interna entre agentes y
   registrar entrada y salida bajo un mismo identificador de tarea en el panel
   de chats.
2. **La capa externa (transporte con Grok Bot):** Grok Bot no expone una API
   REST tradicional para chatear con sus asistentes; sus dos mecanismos
   oficiales de integración son los **conectores MCP remotos** (sobre Streamable
   HTTP) para que Grok invoque herramientas en nuestra red, y los **Routine
   Webhooks** (peticiones HTTPS autenticadas) para devolver resultados o
   despertar una rutina en la nube.

## La solución: receptor local en producción y arquitectura Linux-first en PRD

Separamos el problema en dos decisiones: dejar resuelta hoy la capa local y
formalizar la arquitectura completa del orquestador antes de construir el
servidor remoto.

### 1. El enchufe local (`kaku-herdr-bot`)

En el paquete público [kaku-herdr](https://github.com/kaku-app/kaku-herdr)
(`v0.4.0`) añadí un comando único de sistema (`kaku-herdr-bot`) que encapsula
`hc send` y el registrador de hilos de `herdr-chats`. Resuelve dos detalles
sutiles de diseño: invoca directamente el shim instalado en `/usr/share/` —de
modo que funciona igual desde un servicio del sistema, un cron o SSH sin
depender del `PATH` de usuario— y limpia la variable de terminal activo al
enviar para que toda orden externa quede clasificada como bot.

Probado en vivo sobre un agente real, el circuito completo cerró sin fricción:
una orden enviada desde fuera aterrizó en el agente, abrió el hilo con el ícono
nativo de Grok Bot en Herdr Chats y recibió la respuesta correlacionada por su
identificador de tarea.

### 2. Arquitectura del orquestador multi-PC sobre referencias abiertas

Antes de diseñar el puente remoto desde cero, analizamos cuatro implementaciones
abiertas de la comunidad para separar qué funciona de verdad en Linux y qué
depende de macOS:

- [Qovery `grokbot-bridge`](https://grokbotbridge.qovery.com/) (MIT, gratis o
  autoalojable): puente MCP con invitaciones, mensajes efímeros en memoria,
  defensa contra inyección de prompts y cifrado de extremo a extremo. Es el
  candidato principal para evaluar como transporte MCP antes de mantener un
  relay propio.
- [`ramarivera/grok-bot-bridge`](https://github.com/ramarivera/grok-bot-bridge):
  demuestra el patrón bidireccional usando únicamente webhooks oficiales y
  correlación concurrente por identificador de ejecución, sin depender de apps
  de escritorio.
- [`runesleo/grok-bot-bridge`](https://github.com/runesleo/grok-bot-bridge):
  aporta una regla indispensable de confiabilidad: un registro local de
  idempotencia que impide reenviar a ciegas la misma tarea tras un timeout y
  aisla los secretos en un archivo dedicado con permisos estrictos.
- [`TheSethRose/grokbot-bridge`](https://github.com/TheSethRose/grokbot-bridge):
  su base depende de la app de escritorio en macOS —por lo que no sirve como
  motor en Arch Linux—, pero su conjunto de verbos (`ask`, `send`, `wait`,
  `read`, `watch`) y la confirmación explícita en acciones destructivas marcan
  una buena referencia de ergonomía.

Con esas piezas quedó formalizado un PRD en el repositorio del cuaderno de
`kaku-app` con una arquitectura **100 % Linux-first**:

- **Un solo hub para toda la red:** en lugar de exponer un servidor por máquina,
  un único servicio MCP en la estación principal se apoya en la malla SSH
  nativa de `hc machine` para ver y delegar trabajo a agentes en cualquier PC
  de la red.
- **Bidireccional sin apps de macOS:** la entrada desde Grok Bot llega por MCP
  remoto (evaluando Qovery o túnel seguro hacia `kaku-herdr-mcp`) y la salida
  vuelve por el Routine Webhook oficial con ledger de idempotencia.
- **Control humano intacto:** toda orden automática exige que el agente esté
  libre (`--if idle`), bloquea shells crudos por defecto y escala al humano
  cuando un agente queda en estado `blocked` esperando aprobación o revisión.

## Qué queda garantizado

El receptor local ya vive instalado y probado por `pacman` en la estación, con
su guía publicada en el cuaderno de `kaku-app`, y la hoja de ruta técnica —tanto
para documentar a fondo cada uno de los cuatro repositorios del ecosistema y
`hc`, como para levantar el puente MCP de Grok Bot de extremo a extremo— quedó
cerrada en un PRD único listo para ejecutarse por fases en la próxima sesión.
