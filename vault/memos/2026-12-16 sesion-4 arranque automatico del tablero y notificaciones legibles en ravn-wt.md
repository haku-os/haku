---
date: 2026-12-16T09:55:00-06:00
tags: [bitacora]
location: San Salvador
draft: false
---

En esta estación el almacenamiento compartido funciona como una familia de raíces `/z*` comunes a todos los usuarios y máquinas de la flota, con el mismo grupo, las mismas ACL por defecto y el mismo contenido. Ahí conviven tanto la copia local de los repositorios gestionados con `ravn-wt` como el almacén SQLite del tablero local (`kaku-board`), que se respalda entre máquinas como un volcado SQL en texto plano. En esta sesión cerré dos huecos de ese arranque automático: que el aprovisionamiento con `chezmoi` deje el tablero ya levantado con su base de datos desde el primer inicio, y que las notificaciones de sincronización de `ravn-wt` digan qué repositorios cambiaron en lugar de mostrar solo contadores.

## El tablero nacía instalado pero sin su base de datos

**El problema.** Al aprovisionar una máquina nueva, los dotfiles ya instalaban los paquetes del tablero, configuraban la variable de entorno hacia el almacén compartido y dejaban conectado el servidor MCP. Sin embargo, la base de datos SQLite seguía sin existir hasta que alguien clonaba o ubicaba a mano el repositorio de respaldo del tablero y ejecutaba su instalación. La pieza aparecía lista en los menús y en los agentes, pero arrancaba vacía.

**La causa.** Había una brecha de orden y de responsabilidad entre tres pasos independientes. Primero, los paquetes del tablero se instalan en la fase previa del aprovisionamiento, mientras que la sincronización masiva de repositorios con `ravn-wt` arranca de forma asíncrona en segundo plano: no se podía asumir que el respaldo ya estuviera en disco en el instante en que terminaba de aplicarse la configuración. Segundo, el target de instalación del respaldo reconstruye el almacén sobrescribiendo el archivo local y exige que ningún proceso esté usando la base; invocarlo ciegamente en cada reaplicación de dotfiles habría pisado cambios locales no subidos o fallado cada vez que la aplicación o el MCP estuvieran abiertos.

**La solución.** Sumé un paso en la fase posterior de `chezmoi` —garantizando que corra siempre después de instalar los paquetes del tablero y de preparar el entorno de sincronización de repositorios— con una regla de idempotencia estricta:

- Si el almacén compartido ya existe y tiene contenido, el paso no toca nada y sale limpio. El flujo diario de subir o bajar cambios entre máquinas sigue siendo explícito para no arriesgar trabajo local.
- Si el almacén todavía no existe, verifica que las herramientas necesarias y los permisos sobre la raíz compartida estén listos, localiza el worktree del respaldo y, si la sincronización en segundo plano aún no lo clonó, lo clona directamente con `ravn-wt` antes de invocar la reconstrucción del almacén en modo WAL con sus permisos de grupo y ACLs.
- El paso queda fuera de los perfiles upstream puros y de los usuarios efímeros, igual que el resto de la integración del tablero.

## Notificaciones de `ravn-wt` con nombres y respeto al silencio en pruebas

**El problema.** Al ejecutar la validación del sincronizador apareció una notificación de escritorio que solo decía cuántos repositorios se habían clonado y actualizado, pero no cuáles. En una flota grande, un aviso que dice «Clonados: 1» obliga a ir al archivo de log para saber qué pasó; además, ese aviso puntual no debía haber salido porque venía de una prueba aislada ejecutada con notificaciones desactivadas por entorno.

**La causa.** Dos decisiones en el módulo de sincronización de `ravn-wt`. Por un lado, el recolector de resultados ya recibía el identificador de cada repositorio junto con sus contadores, pero lo descartaba al armar el resumen enviado al escritorio. Por otro, el orden de precedencia cargaba primero la variable de entorno para silenciar avisos y después leía el archivo de configuración del usuario, de modo que tener las notificaciones activas en la configuración pisaba el silencio explícito del entorno.

**La solución.** Moví la mejora directamente al paquete de `ravn-wt`:

- El resumen de notificación conserva la línea de totales y añade debajo, solo para las categorías con movimiento (clonados, actualizados en fast-forward, renombrados, sucios, divergidos o con error), los nombres concretos ordenados y acotados a cinco elementos por categoría con un indicador de excedente para mantener el aviso legible.
- La variable de entorno que desactiva notificaciones pasó a tener prioridad sobre la bandera del archivo de configuración, de forma que las corridas silenciosas y las pruebas en sandbox nunca contaminen el escritorio.

El cambio quedó liberado en una nueva versión del paquete y desplegado en la estación.

## Qué queda garantizado

Aprovisionar una máquina nueva desde los dotfiles deja el tablero local usable de inmediato con su base reconstruida, íntegra y compartida por grupo y ACLs, sin depender de pasos manuales ni de que la sincronización en segundo plano haya terminado antes; al mismo tiempo, reaplicar dotfiles sobre una máquina ya en uso jamás sobrescribe cambios locales ni choca con sesiones abiertas del tablero. Y cuando `ravn-wt` sincroniza la flota, cada notificación muestra de un vistazo exactamente qué repositorios cambiaron, mientras que las pruebas automatizadas corren en silencio sin disparar avisos falsos.
