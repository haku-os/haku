---
date: 2026-12-26
tags: [haku, google-dev, android, duo]
summary: Integración declarativa de la Suite Google Dev en haku mediante el dúo google-dev.
---

# Suite Google Dev

Integración declarativa de la Suite Google Dev en `haku` mediante el dúo `haku-os/aur-google-dev` (`google-dev >= 0.1.0-1`).

## Arquitectura

| Capa | Fuente | Responsabilidad |
| --- | --- | --- |
| Paquetes de terceros | `dotfiles/.chezmoidata/packages.json` | JDK 21/17, Kotlin, Gradle, `android-tools`, `android-udev`, `android-sdk-cmdline-tools-latest`, `android-studio-canary`, `antigravity`, `antigravity-ide`, `google-cloud-cli`, `firebase-tools-bin`, Chrome (4 canales) |
| Carpetas y permisos | `shared_dir` (`storage.yaml`) | `/opt/android-sdk`, `/z/android-projects`, variables globales de Android (`ANDROID_HOME`, `ANDROID_USER_HOME`, `ANDROID_PROJECTS_DIR`) y watchers ACL |
| Configuración de sistema y respaldo | `google-dev` (`duos.yaml` + `google-dev.yaml`) | `/usr/bin/google-dev-setup` y `/usr/bin/rf-android-backup` |
| Orquestación | `dotfiles/.chezmoiscripts/20-google-dev/run_onchange_after_40-setup-google-dev.sh.tmpl` | Invoca `google-dev-setup` solo cuando cambia `google-dev.yaml` |

## Componentes cubiertos

- **Ecosistema Antigravity**: Antigravity 2.0, Antigravity IDE, CLI (`agy`); el Python SDK (`google-antigravity`) es opcional y solo se intenta instalar si `python-pip` está disponible.
- **Desarrollo Android y Compose**: Android Studio Canary (BYOA), Java 21 LTS por defecto (con JDK 17 disponible), Kotlin CLI, Gradle, `platform-tools`, `platforms;android-35` y `build-tools;35.0.0` en `/opt/android-sdk`.
- **Hardware y grupos**: grupo `adbusers` y membresía `kvm,adbusers` para usuarios no-root de `wheel`; verificación de aceleración `/dev/kvm` para emuladores AVD.
- **Cloud, Firebase y navegador**: `gcloud`, `firebase` y symlink global `/usr/local/bin/google-chrome -> /usr/bin/google-chrome-stable`.
- **Respaldo Android verificado (`rf-android-backup`)**: copia o `--move` verificado byte-a-byte vía ADB (Wi-Fi, Tailscale o USB) para fotos, videos y WhatsApp/Business multi-perfil.

## Diagnóstico y pruebas

```bash
google-dev-setup --check
rf-android-backup --help
bash scripts/test-google-dev-slice.sh
```

`google-dev-setup` nunca ejecuta `chmod -R g+rwX` ni crea `/z*` o `/opt/android-sdk`; las ACLs compartidas siguen bajo `shared_dir`.
