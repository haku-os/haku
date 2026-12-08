---
date: 2026-12-08T01:02:00-06:00
tags: [bitacora]
location: San Salvador
draft: false
---

Empecé la sesión queriendo aprender un proyecto a fondo y terminé armando un
tutor que puede estudiar varios repos a la vez y adaptarse a mi flujo. El
resultado no fue una app nueva, sino una forma de separar lo que sé de las
máquinas y cuentas donde lo uso.

## El tutor dejó de pertenecer a un repo y a un usuario

**El problema.** El tutor había nacido pegado a un único checkout y a mi
`$HOME`: servía mientras trabajara en esa máquina, con esa cuenta y ese clon. Al
día siguiente podía estar con otra cuenta u otra PC y no tenía ni los prompts ni
el estado de lo que ya había leído.

**La causa.** Estaba mezclando tres cosas en un mismo lugar: el conocimiento
(prompts), la configuración de la herramienta (agentes y comandos) y los
repositorios que quería estudiar. La config de OpenCode es por usuario, no por
proyecto, y los repos pueden ser compartidos entre máquinas; al tratarlas como
una sola unidad, cualquier cambio de usuario rompía todo.

**La solución.** Separé el tutor en tres capas:

- una unidad portable con un manifiesto de repos, los prompts y un instalador;
- los checkouts en una raíz compartida de la flota;
- la configuración de OpenCode enlazada por usuario desde `$HOME/.config`, y el
  estado de lectura también por usuario.

Así el conocimiento se comparte, el código se comparte, pero la sesión es de
quien la abre. `make install` clona lo que falte y deja la herramienta lista
para preguntar; no instala los proyectos.

## El registro se ancla a lo que ya vi, no al reloj

**El problema.** Un digest de «últimas 24 horas» miente en cuanto te saltás un
día, leés dos veces la misma ventana o volvés después de una semana. En un repo
que se mueve decenas de veces al día, la ventana correcta no es de tiempo: es
desde la última conversación.

**La causa.** El estado del lector no existía. El script no sabía qué había
visto yo ya, así que usaba el reloj como sustituto.

**La solución.** Un registro por usuario con el último commit visto de cada
repo. El script compara contra eso y, cuando no hay registro (usuario nuevo),
cae al reloj de 24 horas y lo dice. Al terminar de explicar se marca el nuevo
punto de partida; también se puede marcar a mano.

El registro fuente es JSON y el historial legible es markdown: el markdown se
lee, el JSON se interpreta sin ambigüedad. Si el markdown fuera la fuente,
cualquier prosa o edición lo rompería.

## La rama se declara por repo

**El problema.** «La rama principal» no significa lo mismo en cada proyecto: en
uno es lo que se libera (cada push publica), en otro es simplemente donde caen
los PR mergeados, y en un tercero puede ser la vista previa. Seguir la rama
equivocada era estudiar el pasado o estudiar lo inestable.

**La causa.** Asumí que «default» era igual a «lo que quiero seguir».

**La solución.** El manifiesto declara rama por repo. Donde hay releases, sigue
la rama de release; donde no, la de integración. Cambiar de canal es cambiar una
línea del manifiesto, no la lógica del tutor.

## Los permisos no son todo o nada

**El problema.** Un agente de solo lectura no podía guardar un plan ni ayudarme a
crear un lanzador; uno con acceso total podía tocar los checkouts que solo quería
observar.

**La causa.** Lo planteé como «qué herramientas le doy» en vez de «cuál es la
frontera».

**La solución.** La frontera es: **upstream, no; mi máquina, sí.** Los checkouts
compartidos quedan sin permiso de edición; el resto del sistema y el shell quedan
abiertos para que pueda crear un `.desktop`, tocar una config o una API key
cuando se lo pido. Se lanza con `--auto` para que no pregunte por cada permiso.
Lo que el shell puede hacer en las rutas compartidas es todavía una regla del
prompt, no un sandbox: eso es lo próximo.

## Qué queda y qué sigue

Queda garantizado: agregar un repo es una entrada en el manifiesto; cada usuario
tiene su config y su historial; los checkouts compartidos no se editan desde las
herramientas. Sigue: crear un repositorio `-arch` y distribuirlo vía `pacman`.
