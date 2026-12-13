---
date: 2026-12-12T20:40:00-06:00
tags: [bitacora]
location: San Salvador
draft: false
---

El agente de código de esta máquina ya puede hablar con Vercel, pero Vercel
todavía no es un proyecto mío. Hoy dejé el CLI, la guía del agente y el
servidor MCP compartido en el alcance de usuario. Un proyecto se vincula el día
que haya que desplegar algo.

## El alta es del agente, no de un sitio

Quería el agente listo para Vercel: el comando en el PATH, la guía que el
agente consulta, y una conexión al MCP oficial para proyectos, deploys y logs.
La guía de alta lo dice así a propósito. Instalar la herramienta no crea un
proyecto ni lo enlaza a una carpeta.

El primer intento de instalar el CLI chocó con el prefix del npm del sistema.
Ese prefix vive donde el usuario no puede crear directorios, así que la
escritura se rechaza. El CLI que quedó en uso está en el binario de usuario, no
en el del sistema. La sesión quedó autenticada.

La guía del agente entró como plugin de usuario y quedó habilitada en la
configuración del agente. El MCP apunta al endpoint compartido
`https://mcp.vercel.com`, también en esa configuración de usuario. El servidor
arranca y pide inicio de sesión. Esa firma no la puede completar un comando
suelto: la guarda el servicio de fondo de la sesión, así que se hace desde
`/mcps` dentro del agente. Hasta esa firma, el agente tiene el enchufe puesto y
todavía no la luz.

En el home repo hay, sin commit y sin aplicar, otra convención: que los
`npm -g` futuros caigan en un prefix de usuario distinto del que usé para este
CLI. Son dos destinos. El que está en marcha hoy es el binario de usuario.

Queda garantizado el alta del agente: CLI autenticado, plugin de usuario
encendido, MCP compartido en la configuración de usuario, y ningún proyecto
vinculado. La firma del MCP sigue siendo el clic dentro de la sesión.

## La fila de estado aparece cuando el script imprime

Al abrir el agente, la fila de estado de abajo no estaba. La configuración ya
apuntaba al script correcto y el script, con una entrada de prueba, sí
escribía una línea. La fila no es un ajuste aparte: es la salida estándar de
ese script. El programa que dibuja la pantalla la reserva solo cuando el script
imprimió algo. Si la salida llega vacía, o el proceso muere antes de imprimir,
no hay fila.

El script pregunta la cuota antes de imprimir. Esa consulta es la que tarda.
Hasta que una corrida termina y deja caché, la pantalla no tiene texto que
poner. Cuando la caché existe, las actualizaciones de la sesión leen eso y
pintan enseguida. La fila que se ve ahora es esa: directorio, rama, modelo y lo
que queda de cuota, encima de los atajos.

No cambié el script. Queda entendido el modelo: la fila es la impresión del
script, y la primera impresión espera a la cuota.
