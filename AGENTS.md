# AGENTS.md — haku

Guía para agentes que trabajan este repo. Si Roberto dice «leé el AGENTS.md y vamos con X, Y, Z», usá esta ficha como catálogo: elegí las secciones pedidas, no improvisés features que no estén acá.

## Qué es este repo

- Org / repo: `haku-os/haku`
- Rama por defecto: `master` (nunca `main`)
- Sitio público: https://haku.25asab015.workers.dev (aterriza en `/en_US/`)
- Stack del notebook: [Daybook](https://github.com/StatIndet/daybook) + vault Obsidian en `vault/` + Worker Cloudflare (`worker/`, `wrangler.jsonc`)
- Esqueletos iniciales: `cli/`, `dotfiles/`, `home/` (chezmoi) y `tui/`; esta ficha gobierna el **vault / sitio del cuaderno**
- CLI fijado en `.daybook-version` (ej. `v2026.12.04`); binario local en `./.daybook/bin/daybook` tras `make install`
- La rama `upstream` espeja [StatIndet/daybook-vault](https://github.com/StatIndet/daybook-vault) `main`; un workflow diario rebasea `master` sobre ese espejo. El home del template upstream **no** trae cards de repos ni calendario: eso se agrega en el vault de haku

## Rol y alcance

`haku-os/haku` es el **Cuaderno canónico** de toda la estación de trabajo: abarca tanto `haku-os` (entorno de escritorio y UX) como `kaku-app` (flujo de desarrollo agéntico que opera sobre `haku-os`).

- Vocabulario canónico: [`GLOSSARY.md`](./GLOSSARY.md) · Decisión: [`docs/adr/0001-cuaderno-canonico-unico.md`](./docs/adr/0001-cuaderno-canonico-unico.md).
- **`vault/memos/`**: **Memos** (diario cronológico de sesiones). Regla en [`docs/memos.md`](./docs/memos.md); skill `/ro-to-memo` en [`robert-flo/skills`](https://github.com/robert-flo/skills).
- **`vault/notes/`**: **Runbooks** vivos de arquitectura y operación (actualizados *in place*, con Mermaid, MOCs y verificación; skill `/ro-to-runbook`) y **Notas** customer-facing para una máquina limpia (skill `/ro-to-note`).
- **Sin jerarquía rígida pre-fijada:** carpetas y MOCs nacen orgánicamente conforme se documenta cada subsistema.
- **Privacidad (repo público):** enlazar únicamente repositorios y recursos públicos; nunca nombrar ni enlazar repositorios privados, inventarios internos ni secretos.

## Cómo pedirle trabajo a un agente (menú mental)

Roberto puede pedir combos así. Cada ítem apunta a una sección de abajo:

| Clave corta | Qué es | Dónde se toca |
| --- | --- | --- |
| `contribuciones` / `calendario` | Heatmap de GitHub | `vault/pages/home.md` + `home-en.md` (+ Worker ya listo) |
| `cards` / `repos` / `github cards` | Tarjetas de repositorios en el home | mismos `home*.md` con `::github{repo="…"}` |
| `avatar` | Avatar de GitHub en memos / OG | `daybook.yaml` → `github.username` |
| `about` | Página About | `vault/pages/about.md` + `about-en.md` |
| `pinned` | Fijar notes/memos en sus listados | frontmatter `pinned: true` en el `.md` |
| `giscus` / `comentarios` | Comentarios + login GitHub para likes | `daybook.yaml` `comment:` + repo Discussions |
| `stats` | Vistas / online / likes | ya `stats.enabled: true`; Worker + D1 |
| `embeds` | YouTube, Bilibili, Spotify, etc. | shortcodes `::…{}` en pages/notes/memos |
| `contenido` | Texto, links, callouts, galleries | Markdown del home / notes / memos |
| `runbook` / `nota` | Runbook vivo de arquitectura o guía en `vault/notes/` | `vault/notes/*.md` + `/ro-to-runbook` o `/ro-to-note` |
| `memo` / `bitacora` | Entrada en la timeline de memos | `vault/memos/*.md` + `docs/memos.md` |

Ejemplo de pedido: «leé AGENTS.md y vamos con cards (haku, haku-arch) y avatar».

## Estado actual de haku (no inventar lo contrario)

- Home y About EN/ES: alineados al **Cuaderno canónico** (`haku-os` + `kaku-app`) + `::github-contributions{user="robert-flo" live="true"}` (calendario visible)
- Notas publicadas: `vault/notes/Hola haku.md` (los runbooks y MOCs crecen orgánicamente; demos del starter borrados)
- Memos: bitácora activa en `vault/memos/` (tag `#bitacora`; regla en `docs/memos.md`)
- `wrangler.jsonc`: `vars.GITHUB_USERNAME = "robert-flo"`, binding `GITHUB_CACHE`, cron horario para refrescar contribuciones
- `daybook.yaml`: `stats.enabled: true`, `comment.enabled: false`, **sin** `github.username` todavía
- No hay cards `::github{…}` en el home todavía
- Desarrollo local: `make doctor` → `make install` → `make og` (en Arch **sin** `OG_FLAGS=--user-deps`; ese flag pide `apt-get`) → `make build` → `make dev` → http://localhost:8787/en_US/

## Páginas del vault

| Archivo | Ruta publicada |
| --- | --- |
| `vault/pages/home.md` | `/` (edición primaria; hoy zh_CN del template Daybook) |
| `vault/pages/home-en.md` | `/en_US/` |
| `vault/pages/about.md` | About primaria |
| `vault/pages/about-en.md` | `/en_US/about/` |

Frontmatter típico de page: `title`, `summary`, `date` (y `lang` en About). El body es Markdown. **Cualquier cambio de home hay que hacerlo en `home.md` y `home-en.md`** (salvo que Roberto pida solo un idioma).

Notas: `vault/notes/*.md` → `/notes/…` y `/en_US/notes/…`  
Memos: `vault/memos/*.md` → timeline `/memos/` (no van al Archivo)  
Attachments: `vault/attachments/`

## Shortcodes leaf (`::nombre{attrs}`) — catálogo completo

Deben ir **en su propia línea** (pueden ir varios seguidos). Sintaxis verificada contra Daybook `internal/markdown/embeds.go` + tests (`TestToHTMLWithLeafEmbeds`) y build local de haku.

### Ya usado en haku: calendario de contribuciones

No es el mismo parser que `::github{repo=…}`; es un shortcode aparte documentado en el README de Daybook.

```markdown
::github-contributions{user="robert-flo"}
::github-contributions{user="robert-flo" live="true"}
```

- Sin `live`: snapshot al `make build` / `daybook build`
- Con `live="true"`: el browser pega a `GET /api/github-contributions?user=robert-flo` en el origen del blog y actualiza si el KV tiene datos más nuevos
- Requisitos Worker (ya cumplidos en haku): `vars.GITHUB_USERNAME`, KV `GITHUB_CACHE`, cron en `wrangler.jsonc`
- Vale en homepage, About, note o memo
- Referencia visual viva: https://daybook.page/en_US/ (calendario de StatIndet)

### Cards de repositorios GitHub («repos fijados» del home)

Esto es lo que se ve en daybook.page debajo de «On GitHub, I mainly maintain…»: **no** son los pinned repos del perfil de GitHub.com; son embeds del vault.

```markdown
::github{repo="haku-os/haku"}
::github{repo="haku-os/haku-arch"}
```

- Atributo obligatorio: `repo="owner/name"`
- El build escribe un `<a class="gc-container" data-repo="owner/name">…</a>`
- En el browser, `embeds.js` llama `https://api.github.com/repos/owner/name` y rellena descripción, stars, forks y license (cache en `sessionStorage`)
- Varias cards seguidas quedan una tras otra; conviene un párrafo de contexto encima (como en daybook.page)
- **No** uses HTML crudo con `gc-container`: el sanitizer lo limpia. **No** uses `::github-card` ni un link Markdown suelto: no se convierten en card

Ejemplo de bloque home (EN):

```markdown
On GitHub I keep the haku-os repos:

::github{repo="haku-os/haku"}
::github{repo="haku-os/haku-arch"}
```

### Otros embeds (mismo estilo `::…{}`)

| Shortcode | Atributos | Notas |
| --- | --- | --- |
| `::youtube{id="…"}` | `id` = 11 chars YouTube | iframe `youtube-nocookie.com` |
| `::bilibili{id="BV…"}` | `id` = `BV` + 10 chars | player.bilibili.com |
| `::spotify{url="https://open.spotify.com/…"}` | `url` https de track/album/playlist/artist/episode/show | embed oficial |
| `::codepen{url="https://codepen.io/user/pen/slug"}` | `url` de un pen | tab result |
| `::tweet{url="https://x.com/user/status/…"}` | `url` de status (también twitter.com) | widget tweet |
| `::image{url="…" …}` | `url`, opcionales `alt`, `caption`, `width`, `align` (`left`/`center`/`right`) | remoto http(s) |
| `::video{url="…" …}` | `url`, opc. `caption`, `width`, `height`, `align`, `poster`, `autoplay`, `muted`, `loop` | |
| `::audio{url="…" …}` | `url`, opc. `caption`, `width`, `align`, `autoplay`, `muted`, `loop` | |
| `::pdf{url="…" …}` | `url`, opc. `caption`, `width`, `height`, `align` | |
| `::music{url="…" …}` | `url`, opc. `title`, `artist`, `cover`, `loop` | player propio Daybook; metadatos en build |

Ejemplos canónicos (tests Daybook):

```markdown
::youtube{id="9pP0pIgP2kE"}
::bilibili{id="BV1sK4y1Z7KG"}
::spotify{url="https://open.spotify.com/track/0HYAsQwJIO6FLqpyTeD3l6"}
::codepen{url="https://codepen.io/jh3y/pen/NWdNMBJ"}
::tweet{url="https://x.com/hachi_08/status/1906456524337123549"}
::music{url="https://example.com/audio.mp3" title="Test Song"}
::image{url="https://static.daybook.page/picture/shelby.jpg" width="720" align="center" caption="Remote image"}
```

Markdown extendido útil en notes (no son leaf embeds `::`): callouts `> [!NOTE]` / `:::warning`, fold `:::fold[title]`, gallery `:::gallery`, KaTeX, Mermaid, embeds Obsidian de adjuntos. Ver demos en la rama `upstream` bajo `vault/notes/examples/` si hace falta copiar sintaxis (no reintroducir demos al sitio salvo pedido).

## Config en `daybook.yaml` (fuera del Markdown del home)

### Avatar de GitHub (`avatar`)

```yaml
github:
  username: "robert-flo"
```

- Alimenta avatar en timeline/detalle de memos y en social cards OG
- `username: ""` deja avatar vacío
- La sección vieja `profile.author.avatar` ya no se usa
- **Distinto** de `wrangler.jsonc` → `vars.GITHUB_USERNAME` (eso es para el calendario/API del Worker; ya está en `robert-flo`)

### Stats (ya activo)

```yaml
stats:
  enabled: true
```

Con el Worker: vistas (`POST /api/hit`), presencia (Durable Object), likes (necesitan sesión GitHub vía giscus cuando los comentarios están configurados). Footer del home muestra views / viewing / likes según página.

### Comentarios giscus (`giscus`)

Hoy `comment.enabled: false`. Para activar:

1. Repo público con Discussions + app [giscus](https://giscus.app)
2. En `daybook.yaml`:

```yaml
comment:
  enabled: true
  provider: giscus
  giscus:
    repo: OWNER/REPO
    repoId: …
    category: …
    categoryId: …
```

3. `giscus.json` en ese repo con origins de prod y local (`https://haku.25asab015.workers.dev`, `http://localhost:8787`, etc.)
4. Actualizar `privacy.text` EN/ES para mencionar login GitHub, likes y comentarios
5. Por artículo: `comment: false` en frontmatter omite el widget

### SEO / privacidad opcionales

```yaml
seo:
  pages:
    notes: { description: { zh_CN: "", en_US: "" } }
    archive: { description: { zh_CN: "", en_US: "" } }
    graph: { description: { zh_CN: "", en_US: "" } }
    memos: { description: { zh_CN: "", en_US: "" } }
    calendar: { description: { zh_CN: "", en_US: "" } }
    tag: { description: { zh_CN: "", en_US: "" } }
privacy:
  text:
    zh_CN: "…"
    en_US: "…"
```

## Frontmatter de notes y memos

- El **filename** (sin `.md`) es el título público de la note; no uses `title` frontmatter como fuente de verdad
- `date` obligatorio (`YYYY-MM-DD` o RFC3339)
- `draft: true` saca la entrada del build
- `pinned: true` fija la note arriba en Notas (estrella) o el memo arriba en la timeline; `pinned: false` o omitir = normal
- Memos: `tags`, `location`, `updated` opcionales; no van al Archivo
- Notes: `tags`, `summary`, `lang`, `updated`, etc.

## Runbooks y Notas (`vault/notes/`)

- **Runbooks** de arquitectura y operación (Mermaid, MOCs, verificación) y **Notas** customer-facing siguen las skills `/ro-to-runbook` y `/ro-to-note` en [`robert-flo/skills`](https://github.com/robert-flo/skills).
- El **filename** (sin `.md`) es el título público y la ruta relativa bajo `vault/notes/` es la URL permanente: actualizá *in place*, sin renombrar ni duplicar por fecha.
- Usá wikilinks `[[...]]` (compatibles con Obsidian y `/graph`); nunca URIs `obsidian://`.

## Memos (bitácora)

Scope: solo `vault/memos/`. Antes de escribir, leé `docs/memos.md` y los memos
existentes: la regla completa (audiencia, voz, privacidad, flujo) vive ahí.
Resumen:

- Explicá la arquitectura, no el “cómo” de los cambios.
- Concepto sí («el almacenamiento compartido», «el plano de control», «el molde», «la flota»); inventario no (repo, rama, PR, ruta o SHA exactos de algo privado).
- Borrador en el chat → aprobación → archivo → `make build` → preview local →
  commit.
- Al publicar: push y merge con squash commit.

## Verificación local (obligatoria tras cambiar home/embeds)

```bash
make build          # 0 errores; WARN viejos de demos ya no aplican
make test           # worker + runtime
make dev            # http://localhost:8787/en_US/
```

Comprobar a mano o con `curl`:

- Calendario: `<figure class="github-contributions" data-calendar-user="robert-flo">`
- Card: `<a … class="no-heti gc-container" … data-repo="owner/name">`
- API contribuciones (prod ya responde; local KV puede ir 503 hasta que el cron/local cache tenga datos — el snapshot del build igual se ve)

En Omarchy/Arch: `make og` **sin** `--user-deps`.

## Git / PRs en este repo

- Nunca commits directos a `master`
- Worktree con `ravn-wt` (`issue/<n>-<slug>` o rama de spec)
- PR a `master`, squash merge con `gh pr merge <N> --squash --delete-branch --match-head-commit <sha>`
- Commits sin trailers `Co-authored-by` ni atribución a agentes
- Identidad: `Roberto Flores <25asab015@ujmd.edu.sv>`

## Fuentes de verdad externas

- Vocabulario y decisión del cuaderno único: [`GLOSSARY.md`](./GLOSSARY.md) · [`docs/adr/0001-cuaderno-canonico-unico.md`](./docs/adr/0001-cuaderno-canonico-unico.md) · [`docs/memos.md`](./docs/memos.md)
- Skills de documentación (`/ro-to-memo`, `/ro-to-runbook`, `/ro-to-note`): https://github.com/robert-flo/skills
- Daybook CLI / docs: https://github.com/StatIndet/daybook (README + `internal/markdown/embeds.go`)
- Template vault: https://github.com/StatIndet/daybook-vault (rama local `upstream`)
- Ejemplo vivo de home con calendario + cards: https://daybook.page/en_US/
- Make/README de haku: targets `doctor`, `install`, `og`, `build`, `dev`, `up`, `test`, `verify`, `deploy`

## Qué no hacer

- No reintroducir demos Shakespeare / katex / markdown-extended salvo pedido explícito
- No editar `daybook.yaml` / Worker «de paso» si el pedido es solo Markdown del home
- No confundir `::github{repo=…}` (card) con `::github-contributions{user=…}` (calendario) ni con `github.username` en YAML (avatar)
- No asumir que el home del `upstream` trae repos fijados: hay que agregarlos en haku
- No commitear `public/`, `.daybook/`, ni caches de Playwright
