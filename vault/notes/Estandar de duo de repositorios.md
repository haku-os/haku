---
date: 2026-12-26
tags: [haku, arquitectura, duo-repo, empaquetado, pacman]
summary: Estándar canónico de dúo de repositorios (producto + -arch) y árbol de decisión entre Arquetipo A (CLI/activos) y Arquetipo B (infraestructura/systemd).
---

Este runbook fija el estándar para extraer herramientas, utilidades de terminal, lanzadores y servicios del sistema hacia paquetes Pacman usando un **dúo de repositorios** (decisión formal en `docs/adr/0002-arbol-de-decision-y-estandar-duo-repositorios.md`).

## Principio: una sola puerta a `/usr/`

Ningún binario, demonio ni unidad del sistema se instala copiando archivos sueltos a mano sobre `/usr/local/bin` o `/etc/systemd/system`. Todo software global entra como paquete Pacman compuesto por dos repositorios:

1. **Repositorio de producto (upstream):** código fuente agnóstico, assets, pruebas y `Makefile` compatible con `DESTDIR`, versionado por tags semánticos (`vX.Y.Z`).
2. **Repositorio de distribución Arch (`-arch`):** `PKGBUILD`, `.SRCINFO`, scripts `.install` (cuando el paquete inicializa archivos de `/etc/` sin pisar configuración existente) y pruebas de empaquetado.

## Árbol de decisión canónico

```mermaid
flowchart TD
    Start["Identificar componente a extraer o empaquetar"] --> CheckDaemon{"¿Corre en segundo plano como daemon,\nusa watchers inotify o requiere unidades systemd?"}

    CheckDaemon -- "SÍ" --> ArqB["Arquetipo B: Infraestructura y demonios\n(estilo haku-os/aur-shared_dir)"]
    CheckDaemon -- "NO" --> ArqA["Arquetipo A: Herramientas CLI y aplicaciones\n(ejecución bajo demanda)"]
```

## Comparativa de arquetipos

| Característica | Arquetipo A (CLI y activos estáticos) | Arquetipo B (infraestructura y demonios) |
| --- | --- | --- |
| **Tipo de software** | Binarios CLI/TUI, scripts bajo demanda, entradas `.desktop`, iconos. | Demonios, watchers `inotifywait`, timers periódicos, reglas `udev`, gestión de ACLs. |
| **Tiempo de vida** | Efímero (se invoca, cumple su tarea y termina). | Persistente o periódico bajo `systemd`. |
| **Unidades systemd** | Ninguna. | Obligatorias (`.service`, `.timer`, `.path`) en `/usr/lib/systemd/system/`. |
| **Destinos típicos** | `/usr/bin/`, `/usr/share/applications/`, `/usr/share/icons/` | `/usr/bin/`, `/opt/<paquete>/`, `/usr/lib/systemd/system/`, `/usr/lib/udev/rules.d/` |
| **Ejemplos canónicos** | Utilidades CLI y paquetes de lanzadores. | [haku-os/aur-shared_dir](https://github.com/haku-os/aur-shared_dir) + [haku-os/aur-shared_dir-arch](https://github.com/haku-os/aur-shared_dir-arch); [haku-os/aur-synchub](https://github.com/haku-os/aur-synchub) + [haku-os/aur-synchub-arch](https://github.com/haku-os/aur-synchub-arch). |

> [!CAUTION]
> **Cero sobrediseño:** no usar el Arquetipo B para utilidades estáticas o lanzadores. Si no necesita bucle continuo, `inotifywait` ni supervisión de `systemd`, pertenece al Arquetipo A.

## Procedimiento de extracción paso a paso

```mermaid
sequenceDiagram
    autonumber
    participant Origen as Dotfiles / Scripts viejos
    participant Producto as Repo Producto (upstream)
    participant Arch as Repo Distribución (-arch)
    participant Chezmoi as haku (chezmoi)

    Origen->>Producto: Aislar código fuente, assets y pruebas
    Producto->>Producto: Publicar release semántico (tag vX.Y.Z)
    Producto->>Arch: Fijar pkgver / commit y sha256sums en PKGBUILD
    Arch->>Arch: Validar makepkg y pruebas de instalación
    Arch->>Chezmoi: Instalar paquete desde chezmoi (o Pacman)
    Chezmoi->>Origen: Retirar copias viejas tras verificar pruebas
```

### 1. Repositorio de producto (upstream)
1. Organizar el árbol sin metadatos de Arch (`bin/`, `scripts/`, `systemd/`, `udev/`, `tests/`, `Makefile` con `DESTDIR`).
2. Agregar pruebas reproducibles sobre comportamiento visible.
3. Publicar un tag semántico (`v1.0.0`, `v0.3.3`, etc.).

### 2. Repositorio de empaquetado Arch (`-arch`)
1. Apuntar `PKGBUILD` al tarball del tag o commit fijado con `sha256sums` reales.
2. Instalar ejecutables en `/usr/bin/`, unidades en `/usr/lib/systemd/system/` y reglas udev en `/usr/lib/udev/rules.d/`.
3. Si el paquete entrega archivos editables en `/etc/`, declararlos en `backup=()` y crear valores iniciales en `.install` sin sobrescribir archivos existentes.
4. Regenerar `.SRCINFO` (`makepkg --printsrcinfo > .SRCINFO`) y validar instalación limpia.

### 3. Integración en `haku` y retiro de copias viejas
1. Instalar el paquete desde `haku` (`dotfiles/`) y habilitar sus unidades en el orden correcto.
2. Verificar el comportamiento de extremo a extremo con `scripts/test-chezmoi-slice.sh`.
3. Retirar copias vendorizadas y creadores viejos de los repositorios de origen solo después de que pasen las pruebas.

## Dúos activos en este cuaderno

- **Carpetas compartidas:** [haku-os/aur-shared_dir](https://github.com/haku-os/aur-shared_dir) y [haku-os/aur-shared_dir-arch](https://github.com/haku-os/aur-shared_dir-arch) — detalle operativo en `vault/notes/Carpetas compartidas y synchub.md`.
- **Sincronización y montaje cloud:** [haku-os/aur-synchub](https://github.com/haku-os/aur-synchub) y [haku-os/aur-synchub-arch](https://github.com/haku-os/aur-synchub-arch).
