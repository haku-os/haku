# Memos (bitácora)

Guía para escribir una entrada en `vault/memos/`. Aplica **solo a memos**: las
notes y pages tienen otro registro y otro propósito.

Un memo no es un changelog ni un tutorial. Es la bitácora de una sesión: lo que
entendí, lo que cambié en la arquitectura y por qué.

## La prueba del jefe

Imaginá que tu jefe se para al lado de tu escritorio y pregunta “¿qué estás
haciendo?”. El memo tiene que contestar eso en tres movimientos:

1. **El problema.** Qué se veía mal, concreto y observable: “no podía escribir
   en una carpeta compartida aunque pertenezco al grupo que tiene permiso”.
2. **La causa.** Por qué pasaba, a nivel de modelo. No “falló el comando”:
   “el ACL tenía la entrada correcta pero el mask la recortaba”.
3. **La solución.** Qué decisión se tomó y dónde vive. No los 60 pasos: la idea
   que resuelve el problema y por qué se resolvió ahí.

El jefe tiene que poder entenderlo y contarlo después. Ni teoría vaga, ni el
diff.

## Contexto compartido: la familia `/z*`

Si el memo toca el almacenamiento compartido, explicá el modelo antes del caso:
son varias raíces (`/z*`) compartidas entre todas las PCs de la flota, con el
mismo grupo, el mismo ACL y el mismo contenido. Esa familia es un concepto, no
un inventario: nunca listes qué repos o datos viven dentro de cada raíz.

## Audiencia y voz

- Escribir para alguien que no conoce el repo.
- Primera persona, conversacional: como quien le explica a una persona.
- Precisión de ingeniería: definir el término la primera vez, citar el ADR si
  la decisión ya está formalizada, usar una analogía antes del detalle.

## Privacidad: concepto sí, inventario no

Se puede nombrar la familia o el rol: `HR-*`, `PJ-*`, “el molde”, “el home
repo”, “la flota”, “las raíces compartidas”.

No va el nombre exacto del ingrediente: repo, rama, PR, ruta o SHA de algo
privado. Tampoco enlaces a repos o PRs privados.

La prueba: si el nombre se puede reemplazar por un placeholder sin perder la
idea, va placeholder. El lector tiene que quedarse con la receta mental, no con
la lista de ingredientes. Fuentes públicas sí se pueden linkear.

## Formato

- Nombre del archivo = título público: `YYYY-MM-DD sesion-N slug.md`.
- Frontmatter mínimo: `date` (RFC3339), `tags: [bitacora]`, `location`,
  `draft: false`. `draft: true` lo saca del build.

## Estructura

1. Un párrafo de contexto: qué es el sistema y qué pasó.
2. El problema, concreto.
3. La causa, en términos de arquitectura.
4. La solución: la decisión y dónde vive.
5. Qué queda garantizado.

Una sección por tema arquitectónico, nunca una por commit.

El memo gira alrededor de una sola idea: la decisión que cambió el modelo. Si
la sesión tuvo varias decisiones independientes, cada una tiene su sección,
pero el título y el arranque nombran la principal.

No cerrar con una lista de pendientes: el memo registra lo entendido y lo
decidido, no un plan. Si algo queda abierto, que sea una línea de contexto y no
un checklist que haga parecer el trabajo incompleto.

## Qué no contar

- Los pasos de implementación: comandos, errores crudos, archivos uno por uno.
- Un síntoma puntual, salvo que haga falta para entender el problema.
- El inventario de repos, ramas o rutas privadas.

## Flujo de trabajo

1. Borrador en el chat.
2. Aprobación de Roberto.
3. Escribir el archivo en `vault/memos/`.
4. `make build` y previsualizar en local antes de publicar.
5. Commit solo con aprobación.
6. Al publicar: push y merge con squash commit.

## Checklist final

- [ ] ¿Se entiende cuál fue el problema, por qué pasó y cómo se resolvió?
- [ ] ¿Explica la arquitectura y no los pasos?
- [ ] ¿Si toca `/z*`, está explicado como familia compartida y no como inventario?
- [ ] ¿Los nombres privados son conceptos y no identificadores?
- [ ] ¿Los enlaces son solo públicos?
- [ ] ¿Hay una sección por tema y no por commit?
- [ ] ¿Se revisó el build y la vista previa local?
