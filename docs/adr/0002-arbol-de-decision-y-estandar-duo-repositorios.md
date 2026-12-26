# ADR 0002: Árbol de decisión y estándar de dúo de repositorios

- **Estado:** Aceptado (vigente; consolidado en `haku-os/haku` como cuaderno canónico según `docs/adr/0001-cuaderno-canonico-unico.md`).
- **Fecha original:** 2026-10-26 (migrado y actualizado a los nombres de `haku-os` el 2026-12-26).
- **Decisor:** Roberto Flores.

## Contexto y problema

En la estación de trabajo, **Pacman es la única puerta legítima hacia `/usr/` y `/usr/lib/systemd/system/`**. Dejar herramientas, scripts, lanzadores o demonios copiados a mano dentro de repositorios de dotfiles o de scripts sueltos provoca conflictos de rebase contra upstreams, permisos inconsistentes y aislamiento por usuario.

Para separar el código fuente agnóstico de los metadatos de distribución de Arch Linux sin improvisar en cada herramienta, hace falta un criterio vinculante que defina cómo estructurar cada paquete en un **dúo de repositorios** y cuándo corresponde un arquetipo u otro.

## Decisión

Todo software o pieza de infraestructura del sistema entra empaquetado mediante un **dúo de repositorios**:

1. **Repositorio de producto (upstream):** código fuente agnóstico, assets, pruebas y `Makefile` con soporte de `DESTDIR`, versionado con tags semánticos (`vX.Y.Z`).
2. **Repositorio de empaquetado Arch (`-arch`):** `PKGBUILD`, `.SRCINFO`, hooks `.install` (si aplican) y pruebas de instalación de paquete.

Cada dúo pertenece a uno de dos arquetipos canónicos:

```mermaid
flowchart TD
    Inicio["Componente a empaquetar para Pacman"] --> Q1{"¿Corre como demonio de fondo,\nwatcher inotify o servicio/timer systemd?"}
    Q1 -- "SÍ" --> ArqB["Arquetipo B (estilo shared_dir / synchub)\nBinarios en /usr/bin + unidades en /usr/lib/systemd/system"]
    Q1 -- "NO" --> ArqA["Arquetipo A (estilo CLI / aplicación)\nBinarios, .desktop, iconos o configs bajo demanda"]
```

- **Arquetipo A (CLI y activos estáticos):** herramientas de terminal, scripts bajo demanda, lanzadores `.desktop`, paquetes de iconos o configuraciones globales sin unidades `systemd`.
- **Arquetipo B (infraestructura y demonios):** servicios persistentes, watchers `inotifywait`, timers periódicos, reglas `udev` o gestión de ACLs con unidades en `/usr/lib/systemd/system/`. Ejemplos canónicos en `haku-os`:
  - Dúo de carpetas compartidas: `haku-os/aur-shared_dir` + `haku-os/aur-shared_dir-arch`
  - Dúo de sincronización: `haku-os/aur-synchub` + `haku-os/aur-synchub-arch`

**Regla de cero sobrediseño:** nunca usar el Arquetipo B para utilidades estáticas o lanzadores que no requieren servicio, timer ni monitoreo continuo bajo `systemd`.

## Consecuencias

- **Paridad multiusuario:** binarios, lanzadores y unidades instalados vía Pacman quedan disponibles para todas las cuentas del sistema en `/usr/`.
- **Dotfiles limpios:** `chezmoi` instala y configura los paquetes y enlaces del usuario sin cargar copias vendorizadas de scripts de sistema.
- **Trazabilidad:** cada cambio del producto pasa por release semántico, `PKGBUILD` con checksums verificados y pruebas reproducibles antes de llegar al sistema.
- La guía operativa paso a paso vive en `vault/notes/Estandar de duo de repositorios.md`.
