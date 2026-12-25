---
date: 2026-12-25T12:17:00-06:00
tags: [bitacora]
location: San Salvador
draft: false
---

El ecosistema personal de GitHub concentra cerca de doscientos repositorios
repartidos entre la cuenta raíz, organizaciones de producto y forks de prueba.
Esta sesión cerró la migración inicial hacia una organización puente temporal
para depurar todo desde cero, consolidó un único cuaderno canónico para toda la
estación de trabajo y destrabó la sincronización diaria del sitio público
([haku-os/haku](https://github.com/haku-os/haku)) con su plantilla upstream.

## Una organización puente temporal para empezar de cero sin romper el plano de control

**El problema.** Los repositorios acumulados durante varios años convivían en
las mismas cuentas que los proyectos activos, mezclando experimentos, forks
históricos y herramientas en producción. Sin una frontera visible entre lo
pendiente y lo depurado, cualquier intento de limpieza en sitio dejaba dudas
sobre qué estaba validado y qué seguía ahí solo por inercia.

**La causa.** Dos decisiones previas habían dificultado el orden: mantener todo
en las cuentas permanentes impedía ver el trabajo pendiente de un vistazo, y
crear organizaciones permanentes atadas a un año calendario mezclaría una ola de
limpieza con la arquitectura de dominios. Al mismo tiempo, mover el 100 % del
inventario a ciegas rompería el plano de control que coordina la migración, sus
dependencias en vivo referenciadas por URL y los perfiles de organización
(`*/.github`), además de provocar colisiones de nombre entre repositorios
propios y forks.

**La solución.** Separé las organizaciones permanentes por dominio —una para
escritorio y experiencia de usuario (`haku-os`), otra para el flujo agéntico
(`kaku-app`) y la cuenta raíz reservada para el perfil y repositorios genéricos
ya depurados— y concentré todo el inventario pendiente en una organización
puente temporal (formalizado en ADR 0001). Antes de mover nada, las exclusiones
protegidas (el perfil personal, los perfiles `*/.github`, el plano de control y
sus dependencias en vivo durante el traslado) y el único renombre necesario por
colisión quedaron en una fuente declarativa de reglas compartida entre el
preflight de solo lectura y el traslado por lotes. Así se transfirieron los 184
repositorios candidatos sin pérdida de historial ni colisiones, dejando una
bitácora única de origen y destino.

## Un único cuaderno canónico para toda la estación de trabajo

**El problema.** Tener un cuaderno independiente en cada organización
fragmentaba la documentación operativa de una misma PC y favorecía vaults
paralelos que quedaban desactualizados apenas cambiaba la infraestructura.

**La causa.** El escritorio y la capa agéntica operan como dos niveles de la
misma estación de trabajo; dividir notas, guías y memos por organización obliga
a duplicar contexto o a mantener dos sitios y flujos de publicación distintos.

**La solución.** Consolidé [haku-os/haku](https://github.com/haku-os/haku) como
el único cuaderno canónico del ecosistema (ADR 0002), graduándolo primero desde
la organización puente de vuelta a `haku-os`. Cualquier otro vault heredado
permanece en la organización puente únicamente como fuente para rescatar notas
vigentes antes de retirarse, nunca como sitio independiente.

## Sincronización diaria con el upstream sin perder el aterrizaje en inglés

**El problema.** El flujo automático que mantiene al día el cuaderno con su
plantilla pública ([daybook-vault](https://github.com/StatIndet/daybook-vault))
llevaba semanas fallando en cada corrida programada, dejando congelada la rama
espejo y acumulando divergencia respecto al upstream.

**La causa.** El repositorio no es un fork nativo de GitHub sino un espejo que
rebasea la rama principal sobre el upstream cada día. Cuando el upstream agregó
el endpoint de conteo de comentarios en el mismo punto del despachador del
Worker donde el sitio redirige la raíz hacia la edición en inglés, el rebase
automático se detuvo por conflicto; como el workflow solo publica el espejo si
el rebase termina limpio, ambos quedaron bloqueados.

**La solución.** Con un respaldo publicado de la rama principal antes de tocar
el historial, rebaseé los commits propios sobre la punta actual del upstream
conservando ambas rutas en el despachador del Worker —el conteo de comentarios y
la redirección a `/en_US/`— y avancé la rama espejo en fast-forward. Tras
validar el build completo con pruebas del Worker y de runtime, el workflow de
sincronización volvió a correr en verde y el sitio en producción siguió
respondiendo normalmente.

## Qué queda garantizado

La organización puente refleja de forma automática todo lo que falta por
depurar: cuando llegue a cero se elimina, sin arrastrar organizaciones ligadas a
un año. El plano de control y los perfiles de organización siguen intactos, la
documentación operativa converge en un solo cuaderno canónico ya graduado en
`haku-os`, y su sincronización diaria con el upstream vuelve a operar sin
intervención manual.
