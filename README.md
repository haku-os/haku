# ハク | haku

ハク | haku — my Arch + niri rice: vault, dotfiles (chezmoi) y TUI.

- `vault/` — the Daybook notebook, published at https://haku.25asab015.workers.dev
- `home/` — dotfiles managed with chezmoi
- `tui/` — the terminal UI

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

# Daybook Vault

Use this template to publish an Obsidian notebook with the [Daybook CLI](https://github.com/StatIndet/daybook).

[![Deploy to Cloudflare](https://deploy.workers.cloudflare.com/button)](https://deploy.workers.cloudflare.com/?url=https://github.com/StatIndet/daybook-vault)

## Write your first page

1. Create a repository from this template and clone it. Open its `vault/` folder in Obsidian.
2. Set your public URL, author name and site name in [daybook.yaml](daybook.yaml).
3. Edit the [Chinese homepage](vault/pages/home.md) and [English homepage](vault/pages/home-en.md). Each has a title, summary and Markdown body.
4. Create `vault/notes/First walk.md` with the content below. The filename becomes the title. Keep it stable after publishing.

```markdown
---
date: 2026-12-04
lang: en_US
tags: [fieldwork]
summary: A walk along the river after rain.
---

The water reached the lower steps this morning.
```

Use `vault/memos/` for short entries and `vault/attachments/` for images. Set `draft: true` to omit an entry from the generated site. See the [frontmatter examples](vault/notes/frontmatter.md).

## Preview locally

Install Node.js 24 or later and run these commands from the repository root in Bash.

```bash
npm ci
npm run build
npx wrangler d1 migrations apply DB --local
npm run dev -- --local
```

Open the address printed by Wrangler. The build installs the CLI pinned in `.daybook-version`, prepares Chromium for social cards, generates `public/` and tests the Worker. On Debian or Ubuntu with missing browser libraries, run `npm run daybook:setup-og -- --user-deps` after CLI setup.

## Publish with Cloudflare Workers Builds

Connect the repository's production branch. Use `npm run build` as the build command and `npm run deploy` as the deploy command. Configure the D1 database bound as `DB` and set its ID in `wrangler.jsonc`. The deploy command applies pending remote migrations before deploying the Worker and static assets.

D1 stores views and likes. The `SITE_PRESENCE` Durable Object counts active connections. The optional contribution calendar uses `GITHUB_CACHE` (KV). To enable daily refreshes, set `vars.GITHUB_USERNAME` to your login, configure a cron trigger and add a matching `::github-contributions{user="your-login" live="true"}` to the homepage.

Comments are disabled by default. To enable GitHub sign-in for comments and likes, configure giscus with your own Discussions repository and category in `daybook.yaml`. Update the privacy text to describe the features you enable.
