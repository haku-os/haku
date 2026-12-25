# ハク | haku

ハク | haku — **Cuaderno canónico** de mi estación de trabajo ([haku-os](https://github.com/haku-os)) y mi flujo de desarrollo agéntico ([kaku-app](https://github.com/kaku-app)), publicado en https://haku.25asab015.workers.dev.

- `vault/notes/` — **Runbooks** vivos de arquitectura y operación, **MOCs** y **Notas** (guías)
- `vault/memos/` — **Memos** (diario cronológico de sesiones de ingeniería)
- `GLOSSARY.md` y `docs/adr/0001-cuaderno-canonico-unico.md` — vocabulario y decisión del cuaderno único
- `cli/`, `dotfiles/`, `home/`, `tui/` — esqueletos iniciales de espacio de trabajo (el desarrollo activo de este repo se centra en el vault y el sitio)

## How the site is built and kept in sync

The site is a [Daybook](https://github.com/StatIndet/daybook) vault. Cloudflare Workers Builds builds `master` (`npm run build`) and deploys the Worker (`npm run deploy`).

This repo is not a GitHub fork. The `upstream` branch mirrors [StatIndet/daybook-vault](https://github.com/StatIndet/daybook-vault) `main`, and `.github/workflows/sync-personal-fork.yml` rebases `master` onto it every day at 04:00 (America/El_Salvador). When the rebase conflicts, nothing is pushed and an issue is opened.

The interface ships in Chinese and English only, so the site lands on the English edition at `/en_US/`.

## Desarrollo

El desarrollo local va por Make, con rutas relativas al repo. Si estás trabajando en un fork del CLI, podés apuntar `DAYBOOK` a ese binario.

De un clone fresco al sitio en el browser:

```bash
make doctor                         # revisa Node, npm, wrangler, chezmoi y el CLI
make install                        # npm ci y el CLI fijado en .daybook-version
make og OG_FLAGS=--user-deps        # Playwright y Chromium
make build                          # daybook build (VERBOSE=1 para más detalle)
make dev                            # wrangler dev: Worker completo, stats y likes
```

`make dev` sirve el `public/` compilado (binding `ASSETS` en `wrangler.jsonc`) en [http://localhost:8787/en_US/](http://localhost:8787/en_US/). El puerto 8787 es el de wrangler; el Worker redirige `/` a la edición en inglés. `make up` corre esos cinco pasos en orden y abre el mismo URL (salta `install` y `og` si ya están listos).

Sin el Worker, `make serve` previsualiza el sitio estático en [http://localhost:1313](http://localhost:1313) (`ADDR=host:puerto` para cambiarlo).

Antes de un PR: `make test` (worker y runtime) o `make verify` (build + test).

Otros targets: `make version`, `make clean` (borra `public/`), `make migrate CONFIRM=1` y `make deploy CONFIRM=1`. Estos dos últimos tocan el D1 y el Worker en producción, así que piden `CONFIRM=1`.


---

Basado en el template [StatIndet/daybook-vault](https://github.com/StatIndet/daybook-vault).
