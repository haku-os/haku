---
date: 2026-12-08T08:00:00-06:00
tags: [bitacora]
location: San Salvador
draft: false
---

Mi tablero local ([`kaku-board`](https://github.com/kaku-app/kaku-board), Rust + GTK 4 + SQLite en WAL) se respalda entre máquinas guardando solo un volcado SQL en texto plano dentro de un repositorio privado, sobre las raíces compartidas `/z*` de la flota. En esta sesión descubrí que ese respaldo era incompleto: podía restaurar todos los datos y aun así dejar la aplicación inutilizable.

## El volcado guardaba el esquema pero no su versión

**El problema.** Al reconstruir el tablero en una PC nueva, la base quedaba con todas sus tablas y tareas, pero `kaku-board` fallaba al abrirla con `table project already exists`. La aplicación no podía arrancar aunque los datos estuvieran ahí.

**La causa.** SQLite numera su esquema con `PRAGMA user_version`, y la aplicación usa ese número para saber qué migraciones ya corrieron. El volcado se hacía con `.dump`, que exporta el esquema y los datos pero **no** ese metadato. La base restaurada tenía el esquema de la última migración con versión `0`: `kaku-board` la veía como una base vacía e intentaba crear desde cero tablas que ya existían. El respaldo era consistente, pero no suficiente para reconstruir una base operable.

**La solución.** El volcado canónico ahora agrega `PRAGMA user_version` leído del almacén vivo al final del SQL. Todos los caminos que producen o comparan volcados usan ese mismo formato, así que subir, ver diferencias y sincronizar ven exactamente lo mismo. Además puse dos guardas: subir rechaza un almacén con versión `0` para no propagar una base rota, y bajar rechaza un volcado sin versión en vez de restaurar algo que romperá la app. El volcado actual se corrigió con la versión que ya correspondía a su esquema.

## Qué queda garantizado y qué sigue

Queda garantizado que el viaje de ida y vuelta entre máquinas preserva esquema, datos y versión: la app abre la base restaurada sin repetir migraciones. Lo verifiqué reconstruyendo el almacén, ejecutando la consulta del tablero, comprobando integridad y WAL, y extendiendo la suite de pruebas para que falle si la versión se pierde. Sigue que, cuando `kaku-board` agregue una migración nueva, el número suba solo con el próximo volcado: el flujo ya no depende de recordar actualizarlo a mano.
