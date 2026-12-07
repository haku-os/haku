---
date: 2026-12-07T11:25:00-06:00
tags: [bitacora]
location: San Salvador
draft: false
---

En la sesión anterior adopté [`kaku-board`](https://github.com/kaku-app/kaku-board) como tablero nativo (Rust + GTK 4 + SQLite WAL) con servidor MCP integrado, pero todo había quedado encerrado en el directorio personal de una sola cuenta. En esta sesión lo convertí en infraestructura compartida de la estación de trabajo: empaquetado como primer hijo compilado de mi plantilla Arch, configurado de forma declarativa para múltiples usuarios sobre una única base SQLite viva, y respaldado entre máquinas con un flujo seguro por volcado SQL.

## Primer paquete compilado en `pj-template-arch`

**El problema.** El binario de `kaku-board` vivía dentro del `$HOME` de un solo usuario (con permisos exclusivos `0700`). Al cambiar a otra cuenta de la misma estación de trabajo, el comando no existía en el `PATH`, la aplicación no aparecía en el lanzador de escritorio y ningún agente MCP podía levantarla sin rutas hardcodeadas a otro usuario.

**La causa.** Había dos huecos en la cadena de distribución. Primero, el instalador Linux del fork solo copiaba archivos hacia el directorio personal del usuario actual y su workflow de release todavía buscaba los nombres de binario e ícono de upstream, además de quedar bloqueado detrás del job de macOS. Segundo, toda la flota de paquetes Arch gobernada por [`pj-template-arch`](https://github.com/robert-flo/pj-template-arch) estaba formada por herramientas de scripts (`arch=('any')`): su workflow diario corría `makepkg --nodeps` dentro de un contenedor limpio sin instalar dependencias de compilación (`makedepends`), por lo que cualquier aplicación compilada en Rust con GTK 4 fallaría automáticamente en CI.

**La solución.** La responsabilidad quedó separada en tres capas limpias:

- En [`kaku-app/kaku-board`](https://github.com/kaku-app/kaku-board), el instalador Linux pasó a respetar `PREFIX` y `DESTDIR` (omitiendo refrescos de caché del host en staging), el job Linux de release se desacopló de macOS empaquetando el binario e íconos del fork, y se publicó el primer tag estable [`v0.1.0`](https://github.com/kaku-app/kaku-board/releases/tag/v0.1.0).
- En [`pj-template-arch`](https://github.com/robert-flo/pj-template-arch), el workflow generado ahora lee los `makedepends` declarados en `.SRCINFO` (limpiando restricciones de versión y reconociendo variantes de arquitectura) e instala solo esas dependencias oficiales antes de compilar, manteniendo intacto el `--nodeps` en `makepkg` y en la prueba de instalación para no romper paquetes que dependen del canal personal.
- Nació [`kaku-board-arch`](https://github.com/robert-flo/kaku-board-arch) en modo dependencia como primer hijo compilado (`x86_64`), instalando binario, entrada `.desktop`, íconos hicolor y licencias bajo `/usr`, y manteniéndose genérico sin fijar rutas específicas de mi máquina.

## Entorno multiusuario, MCP declarativo y base compartida en `/z*`

En mi flota uso la familia `/z*`: varias raíces compartidas entre cuentas y máquinas con el mismo grupo del sistema y ACL por defecto, pensadas para que distintos usuarios lean y escriban sin peleas de permisos.

**El problema.** Tener el ejecutable en `/usr/bin` no bastaba: cada usuario seguía abriendo su propia base SQLite aislada dentro de su `$HOME`, y la configuración del servidor MCP en AGY vivía sin versionar y apuntando a la ruta privada de una sola cuenta.

**La causa.** Tres detalles del modelo de entorno impedían resolverlo con un archivo plano en `$HOME`. Primero, en [`rf-dotfiles`](https://github.com/robert-flo/rf-dotfiles) los perfiles secundarios ignoran el directorio `.config/environment.d/**` por diseño, de modo que una variable declarada solo en el home no llegaría a otras sesiones gráficas. Segundo, versionar un `mcp_config.json` estático pisaría cualquier otro servidor MCP que una cuenta agregue localmente. Tercero, SQLite en modo WAL crea archivos auxiliares (`-wal` y `-shm`) al vuelo: si el directorio compartido no hereda permisos de escritura para el grupo —o si se aloja dentro de una raíz sincronizada en la nube— el segundo usuario choca con errores de permisos o la sincronización en vivo corrompe el diario WAL.

**La solución.** Como el núcleo de `kaku-board` ya respetaba la variable de entorno `OPENBOARD_STORE` (y escribía sus respaldos diarios junto a la base), no hizo falta tocar código Rust. Toda la política específica de mi estación de trabajo quedó en [`rf-dotfiles`](https://github.com/robert-flo/rf-dotfiles):

- **Propagación de `OPENBOARD_STORE`:** adopté el mismo patrón multiusuario que ya uso para variables de sistema —archivo en `/etc/environment.d/` para cubrir todas las sesiones gráficas al iniciar sesión, exportación en bash, fish y zsh para terminales inmediatas, y bloque `env` explícito dentro del servidor MCP para que ningún subproceso dependa de heredar la sesión.
- **MCP declarativo sin pisar locales:** en vez de un archivo estático, un script `modify_` de chezmoi sobre `jq` hace *upsert* únicamente de la entrada del tablero invocando `kaku-board` por `PATH`, preservando el resto de servidores MCP locales y quedando excluido del perfil mínimo upstream.
- **Almacén vivo en `/z*` fuera de nube:** la base actual migró mediante la API de respaldo en línea de SQLite (que consolida transacciones activas sin pérdida) hacia una carpeta propia bajo una raíz compartida `/z*` sin sincronización en la nube, donde el grupo compartido y las ACL por defecto mantienen `-wal` y `-shm` escribibles entre cuentas.

## Sincronizar entre máquinas sin versionar el WAL vivo

**El problema.** Al dejar la base SQLite fuera de carpetas sincronizadas en la nube por seguridad del WAL, hacía falta un mecanismo simple para llevarme el tablero a otra máquina nueva y restaurarlo exactamente donde los paquetes y dotfiles ya lo buscan.

**La causa.** Hacer `git` o `cp` directo sobre un `.sqlite` vivo en modo WAL es frágil: si la aplicación gráfica o un agente MCP están conectados, parte del estado reciente vive en el diario `-wal` y una copia o un `pull` en caliente puede dejar la base inconsistente.

**La solución.** Separé el almacén vivo del historial versionado mediante un repositorio privado en GitHub que guarda únicamente el volcado en texto SQL generado de forma atómica con `.dump`, gobernado por un `Makefile` de trabajo por turnos y un `AGENTS.md` con la receta completa para inicializar una PC nueva. Volcar y subir es seguro incluso con la GUI y los MCP abiertos; bajar verifica antes que no haya procesos usando el almacén, respalda la copia previa, reconstruye el archivo en modo WAL validando integridad y reaplica los permisos de grupo. El historial queda en texto plano con diffs legibles tarea por tarea.

## Qué queda garantizado y qué sigue

Queda instalado el paquete Arch de `kaku-board` en rutas del sistema (con las copias locales viejas retiradas para evitar sombreado), aplicados los dotfiles en más de una cuenta y validada en vivo la escritura concurrente en modo WAL de ida y vuelta entre dos usuarios distintos, además de confirmada la integridad de la base y la carga automática del entorno tras un reinicio en frío por un corte eléctrico. El primer volcado SQL ya quedó sincronizado en el repositorio privado.

Siguen dos pendientes acotados:

- Cargar manualmente los secretos de publicación en [`kaku-board-arch`](https://github.com/robert-flo/kaku-board-arch) para publicar el paquete firmado en el canal `stable` del repositorio personal de pacman y activarlo en el registro de la familia de [`pj-template-arch`](https://github.com/robert-flo/pj-template-arch).
- Más adelante, cuando necesite sincronización automática sin turnos manuales, evaluar replicación continua del WAL (como Litestream hacia almacenamiento de objetos) o exponer `export`/`import` en el CLI del tablero.
