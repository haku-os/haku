---
date: 2026-12-26
tags: [haku, secretos, chezmoi, duo]
summary: "Cómo opera la suite de secretos age en haku: paquete del dúo, desbloqueo y límites públicos."
---

La suite de secretos vive en el dúo público `haku-os/aur-secrets` + `haku-os/aur-secrets-arch`. chezmoi instala el paquete y, cuando hay una frase o una terminal, corre `aur-secrets unlock`.

## Qué hace el CLI

- `unlock` descifra en memoria volátil y aprovisiona rclone, SSH, `gh`, Honcho, GnuPG y keyrings.
- SSH y `gh` se copian a `/etc/skel`.
- No recrea enlaces de rclone ni carpetas de almacenamiento compartido.
- No aprovisiona Git.
- `lock`, `test` y `rotate` cifran, validan y rotan la frase.

## Cómo operarlo

1. Instalá el dúo con `chezmoi apply` (el catálogo de dúos apunta al paquete `-arch`).
2. En una terminal, desbloqueá: `aur-secrets unlock`.
3. Sin terminal, chezmoi avisa y continúa; no se queda esperando la frase.

La verificación en la PC (rclone y synchub) se hace a mano y no imprime credenciales.

## Qué no se publica

Este texto no enlaza repositorios privados ni rutas del bundle. El bundle cifrado no forma parte de los repos públicos de `haku-os`.
