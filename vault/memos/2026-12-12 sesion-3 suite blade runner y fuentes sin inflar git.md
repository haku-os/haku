---
date: 2026-12-12T11:00:00-06:00
tags: [bitacora]
location: San Salvador
draft: false
---

Mi estación de trabajo y el resto de mis PCs comparten la misma configuración de
usuario renderizada con Chezmoi: terminales, editores, utilidades de consola y
manifiesto de paquetes salen de una sola fuente de verdad. Hoy unifiqué toda la
flota bajo la estética neon-noir de
[Blade Runner](https://github.com/alibi85/blade-runner.nvim) y resolví cómo
distribuir familias de fuentes pesadas desde GitHub sin inflar git ni frenar
cada sincronización.

## El problema: un tema que depende de cómo renderiza cada herramienta

Quería adoptar el tema Blade Runner en todo mi flujo diario —Ghostty, Kitty,
Helix, lazygit, fzf, delta, btop, bat, Zed, los editores basados en VS Code y
Obsidian— conservando el efecto de brillo neón selectivo donde la plataforma lo
permite y sin perder la capacidad de volver atrás si algo no convencía al
probarlo en pantalla.

El primer obstáculo apareció antes del tema: la fuente compañera
([Meslo Glow](https://github.com/alibi85/meslo-glow)) pesa unos 25 MB
comprimida y 30 MB descomprimida. Meterla directo en el repositorio de dotfiles
inflaría todos los clones para siempre, pero descargarla a ciegas en cada apply
completo haría lento e inestable cualquier sincronización.

## La causa: tres motores distintos detrás de un mismo "glow"

Al mirar cómo funciona el brillo en cada capa, el modelo quedó claro:

- **En Ghostty**, el glow lo produce un par de shaders GLSL de dos pasadas que
  inspeccionan cada píxel para confirmar que el fondo es exactamente `#141A28`.
  Si la ventana tiene transparencia (`background-opacity < 1`), Ghostty
  premultiplica el fondo, deja de coincidir con `#141A28` y el shader se apaga
  por completo. Lo mismo ocurre en sentido inverso con las herramientas que
  corren dentro: si `BAT_THEME=ansi` tapa el tema real de `bat`, o si `delta`
  usa una paleta de sintaxis distinta, los tokens no emiten los colores exactos
  que disparan el halo.
- **En Kitty y en [Zed](https://github.com/alibi85/blade-runner-zed) sobre
  Linux**, no existe shader de bloom y el brillo óptico embebido en los bitmaps
  `sbix` de Meslo Glow solo lo tiñe CoreText en macOS; FreeType en Linux dibuja
  los contornos vectoriales estándar. Ahí el valor no es el halo, sino tener los
  16 colores ANSI diferenciados y superficies de alto contraste.
- **En [Obsidian](https://github.com/alibi85/blade-runner-obsidian)**, el glow
  es CSS nativo (`theme.css`), así que funciona igual en Linux que en macOS y
  vive aislado por vault.

## La solución: respaldos previos, contratos por capa y fuente bajo demanda

### 1. Fuentes pesadas por `HEAD`, no versionadas en git

En lugar de versionar los ~30 MB de Meslo Glow ni usar un archivo externo
síncrono que bloquee `chezmoi diff` y los tests offline, la instalación vive en
un hook `run_onchange_after` idempotente. En cada corrida consulta solo las
cabeceras `HEAD` del último release de GitHub y compara la URL de versión
resuelta contra un marcador local `.release-id`. Si no hay release nuevo, sale
en milisegundos sin descargar nada; si hay actualización, reemplaza los archivos
de forma atómica y refresca `fc-cache`; si falla la red cuando ya está
instalada, conserva la copia local sin romper el apply. Quedó cubierto con
pruebas automatizadas sin red.

### 2. Migración herramienta por herramienta con respaldo versionado

Antes de tocar cada herramienta guardé una copia íntegra de su configuración
previa en una carpeta de respaldos ignorada por Chezmoi (versionada en git, sin
ensuciar el home). Sobre esa base:

- **Ghostty** quedó con fondo opaco (`1`) para habilitar el bloom GPU, los dos
  shaders templated con `BLOOM_SCALE = 0.7` en pantallas Linux 1x y `1.0` en
  macOS Retina, y `font-size = 12` para hacer más visible el halo en 1080p. Tras
  probar Meslo Glow en vivo, volví a `OpenMono Nerd` como fuente principal y
  dejé Meslo Glow comentada como alternativa.
- **Herramientas de terminal** (Helix, lazygit, fzf, delta, btop y bat) pasaron
  a la misma paleta exacta. En `git`/`delta`, en vez de sobrescribir el archivo
  de configuración completo, un script `modify_` de Chezmoi inyecta solo el
  include del tema y las opciones de `delta`, preservando identidad, firma SSH y
  ajustes locales. Para `bat`, un hook `run_onchange_after` reconstruye la caché
  de temas cuando cambia el `.tmTheme`, y el contrato de polaridad de terminal
  actualizó `BAT_THEME` y el `syntax-theme` de `delta`/`lazygit` a `Blade Runner`
  en modo oscuro, manteniendo `ansi` para el modo claro.
- **Kitty** adoptó la paleta completa de 16 colores ANSI y el fondo opaco
  `#141A28` (tras comparar en vivo contra transparencia `0.82` con blur, ganando
  legibilidad), conservando su fuente previa `JetBrainsMono Nerd Font` y
  desacoplándose de los colores derivados del wallpaper.
- **Zed, editores VS Code y Obsidian** completaron la consistencia: tema JSON
  local en Zed con su terminal integrada alineada, la extensión
  `alibi85.blade-runner-glow` sumada al catálogo común multi-editor (disponible
  tanto en Marketplace como en Open VSX y cacheada como VSIX compartido), y
  **Blade Runner Noir** activado en el vault de notas de Obsidian.

Un detalle menor que salió al aplicar Ghostty desde un entorno no interactivo:
si `/usr/sbin` aparece antes que `/usr/bin` en `PATH`, `lookPath "fish"`
resuelve `/usr/sbin/fish` (que en Arch es un enlace a `bin`, pero no figura en
`/etc/shells` y genera drift falso en sesiones interactivas). Reaplicar con
`/usr/bin` primero mantuvo la ruta canónica `/usr/bin/fish`.

## Qué queda garantizado

Todas las PCs de la flota reciben la fuente Meslo Glow sin engordar el
repositorio git y con re-aplicaciones instantáneas, y toda la cadena de trabajo
—terminales, editores, diffs, buscadores, monitor de sistema y notas— comparte
la misma paleta Blade Runner con respaldos claros para revertir cualquier pieza
de forma independiente.
