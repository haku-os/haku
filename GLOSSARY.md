# haku

Cuaderno canónico del ecosistema personal de estación de trabajo y desarrollo agéntico.

## Language

**haku-os**:
Organización del entorno de escritorio y experiencia de usuario personal (compositor, Quickshell, dotfiles, wallpapers y sistema base).
_Avoid_: escritorio Kaku, rice suelto

**kaku-app**:
Organización del flujo de desarrollo agéntico (tableros, multiplexores y herramientas de orquestación) que opera sobre **haku-os**.
_Avoid_: KAKU-OS

**Cuaderno canónico**:
Este repositorio (`haku-os/haku`), fuente única de **Memos**, **Runbooks** y **Notas** para **haku-os** y **kaku-app**.
_Avoid_: vaults separados por organización, documentación dispersa

**Memo**:
Entrada cronológica en `vault/memos/` que registra el problema, la causa en arquitectura y la decisión de una sesión de trabajo.
_Avoid_: changelog, tutorial, runbook

**Runbook**:
Documento vivo en `vault/notes/` que describe la arquitectura, topología, procedimiento reproducible y verificación de un subsistema de **haku-os** o **kaku-app**, y se actualiza en sitio conforme cambia el sistema.
_Avoid_: nota fechada, diario de sesión

**Nota**:
Guía en `vault/notes/` orientada a un lector externo o a una máquina limpia (instalación, onboarding o funcionalidad lista para usar).
_Avoid_: bitácora interna

**MOC**:
Mapa de contenido (*Map of Content*) en `vault/notes/` que agrupa y enlaza los **Runbooks** de un área mediante un diagrama de topología y navegación.
_Avoid_: índice rígido pre-creado
