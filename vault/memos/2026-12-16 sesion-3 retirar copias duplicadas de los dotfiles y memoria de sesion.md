---
date: 2026-12-16T09:59:00-06:00
tags: [bitacora]
location: San Salvador
draft: false
---

Al cerrar la jornada encontré en mi copia de trabajo de los dotfiles un arreglo a medio subir para un conjunto de scripts de configuración que fallaba por permisos al replicarse hacia una raíz compartida de la familia `/z*`. Antes de empujarlo, comparé su contenido contra los repositorios recién sincronizados en la estación y quedó claro el problema real: los dotfiles guardaban una copia estática paralela y atrasada de un repositorio dedicado que ya vive en la flota. La decisión fue descartar el parche, retirar la copia duplicada de los dotfiles para conservar una sola fuente de verdad y dejar esa regla registrada tanto en la memoria persistente de agentes como en las skills de cierre de sesión.

## El problema

Un hook de chezmoi copiaba un paquete de scripts desde los dotfiles al home del usuario y luego lo replicaba en una raíz compartida para que otros perfiles pudieran usarlo. Cuando otro usuario del mismo grupo ya era dueño del destino, intentar cambiar permisos o propietario durante la copia fallaba con permiso denegado. Había un arreglo listo para esquivar ese error reescribiendo archivos sin tocar permisos, pero al revisarlo apareció una señal más grave: la copia embebida en los dotfiles tenía menos scripts y llevaba retraso frente al repositorio dedicado que mantenía esas mismas utilidades.

## La causa

En esta estación el almacenamiento compartido funciona como una familia de raíces `/z*` comunes a todos los usuarios y máquinas de la flota, con el mismo grupo, las mismas ACL y el mismo contenido. Antes de contar con la sincronización automática de toda la flota en `/z*`, copiar scripts dentro de los dotfiles parecía un atajo cómodo para tenerlos a mano en cada perfil.

Una vez que el repositorio dedicado ya se clona y se mantiene al día solo dentro de la raíz compartida, mantener una segunda copia dentro de los dotfiles rompía la regla de única fuente de verdad: generaba tres copias distintas en disco (el repositorio real, la copia en el home y la réplica en la raíz compartida), introducía deriva silenciosa entre versiones y obligaba a mantener hooks de copia frágiles entre usuarios.

## La solución

### Una sola fuente de verdad fuera de los dotfiles

En lugar de aceptar el parche sobre la copia paralela, se retiraron por completo tanto el directorio estático como su hook de replicación de los dotfiles. El repositorio dedicado que ya sincroniza `ravn-wt` queda como la única fuente de verdad, ejecutado a demanda hasta decidir si en el futuro conviene integrarlo de forma declarativa o mantenerlo opcional fuera de chezmoi.

### Memoria persistente y cierre completo de sesiones largas

Para que este tipo de hallazgo no se repita ni se pierda entre sesiones:

- **Memoria compartida de agentes:** se verificó la conexión activa con Honcho sobre el workspace principal y se registró explícitamente la regla de revisar siempre si ya existe un repositorio dedicado antes de agregar o modificar scripts en los dotfiles, junto con los principios de separación entre motor y configuración y de publicación delegada.
- **Skills de bitácora y notas:** se actualizaron las skills de cierre de sesión para exigir evidencia de toda la conversación completa —contrastada contra la última entrada publicada— en lugar de documentar únicamente el cambio más reciente cuando una sesión larga acumula varias decisiones arquitectónicas.

## Qué queda garantizado

Los dotfiles no mantienen copias paralelas de repositorios que ya viven sincronizados en la familia `/z*`, eliminando de raíz tanto el drift de versiones como los conflictos de permisos al replicar copias innecesarias. Además, la regla queda persistida en el almacén de memoria de los agentes y las futuras entradas de bitácora o notas cubren el arco completo de cada sesión.
