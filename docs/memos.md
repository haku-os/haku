# Memos (bitácora)

Guía para escribir una entrada en `vault/memos/`. Aplica **solo a memos**: las
notes y pages tienen otro registro y otro propósito.

Un memo no es un changelog ni un resumen de commits. Es la bitácora de una
sesión: qué entendí, qué cambié en la arquitectura y por qué. Lo va a leer
alguien que no conoce el repo, así que tiene que poder seguir la lógica sin el
inventario de archivos.

## Antes de escribir

- Leer los memos que ya están en `vault/memos/` y seguir su formato y su tono.
- Nombre del archivo = título público: `YYYY-MM-DD sesion-N slug.md`.
- Frontmatter mínimo: `date` (RFC3339), `tags: [bitacora]`, `location`,
  `draft: false`. `draft: true` lo saca del build.

## Audiencia y voz

- Escribir para alguien que no conoce el repo.
- Primera persona, conversacional: como quien le explica a una persona.
- No usar tono de changelog ni de informe automático.

## Qué contar

- El modelo mental: qué es el sistema, qué frontera se movió, qué invariante se
  respetó.
- Por qué el cambio va donde va (el molde, el manifiesto, el hijo, la flota).
- El impacto: qué deja de romperse y en qué máquinas.
- Las regresiones revisadas, si las hubo.

Lo que **no** va:

- El “cómo” de la implementación: comandos, detalles internos, errores crudos.
- Un síntoma puntual, salvo que haga falta para entender el problema.

## Precisión técnica

- Definir el término la primera vez que aparece.
- Citar ADRs o documentación pública cuando la decisión ya está formalizada.
- Si el concepto no es familiar, usar una analogía de ingeniería (por ejemplo,
  manifiesto vs. estado instalado) antes de ir al detalle.

## Privacidad: concepto sí, inventario no

Se puede nombrar la familia o el rol para que se entienda la lógica:

- `HR-*`, `PJ-*`, “el molde”, “el home repo”, “la flota”, “el producto”.

Lo que no va es el nombre exacto del ingrediente:

- Repo, rama, PR, ruta o SHA de algo privado.
- Enlaces a repos o PRs privados.

La prueba: si el nombre se puede reemplazar por un placeholder sin perder la
idea, va placeholder. El lector tiene que quedarse con la **receta mental**, no
con la lista de ingredientes.

Fuentes públicas sí se pueden linkear.

## Estructura

1. Un párrafo de contexto: qué es el sistema y qué hizo esta sesión.
2. Una sección por tema arquitectónico, no una por commit.
3. Un cierre con lo que sigue.

## Flujo de trabajo

1. Borrador en el chat.
2. Aprobación de Roberto.
3. Escribir el archivo en `vault/memos/`.
4. `make build` y previsualizar en local antes de publicar.
5. Commit solo con aprobación.
6. Al publicar: push y merge con squash commit.

## Checklist final

- [ ] ¿Se entiende sin conocer el repo?
- [ ] ¿Explica arquitectura y no pasos?
- [ ] ¿Los nombres privados son conceptos y no identificadores?
- [ ] ¿Los enlaces son solo públicos?
- [ ] ¿Hay una sección por tema y no por commit?
- [ ] ¿Se revisó el build y la vista previa local?
