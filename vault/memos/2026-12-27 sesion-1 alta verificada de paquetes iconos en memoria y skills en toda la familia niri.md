---
date: 2026-12-27T09:55:00-06:00
tags: [bitacora]
location: San Salvador
draft: false
---

En mi estación con Arch Linux y Niri todos los paquetes del sistema se declaran en un único manifiesto gestionado con Chezmoi, y mis skills de agentes se mantienen sincronizadas desde mi repositorio personal mediante un temporizador de `systemd --user`. En esta sesión, al auditar e instalar una nueva aplicación de escritorio desde AUR, cerré dos huecos de ese flujo: empaqueté el ciclo completo de verificación de paquetes e iconos en una nueva skill reutilizable (`ro-install-pkg`) y extendí la sincronización automática de skills a toda la familia de perfiles Niri, incluido el perfil upstream mínimo.

## El problema

Cada vez que quería sumar una herramienta nueva desde una web, un repositorio de GitHub o AUR, repetía a mano los mismos pasos: revisar si el `PKGBUILD` era confiable, elegir entre variantes que compiten entre sí, editar el manifiesto de paquetes, aplicarlo con Chezmoi sin pisar cambios locales y publicar el cambio.

Al instalar [Alma](https://alma.now/) con ese flujo apareció un segundo síntoma recurrente en el escritorio: aunque el paquete instaló bien su lanzador y sus iconos PNG en `hicolor`, tanto el buscador (Spotlight) como el dock seguían mostrando el icono genérico. Y al convertir el procedimiento en una skill nueva, noté que mis skills globales ni siquiera estaban enlazadas en las tres cuentas de la familia Niri: en las cuentas principales todavía no se había ejecutado el hook y en el perfil upstream mínimo estaba directamente excluido.

## La causa

El fallo del icono no venía del paquete instalado sino del modelo de caché del shell de escritorio (Clavis sobre Quickshell/Qt): el servicio lee y cachea en memoria el índice del tema de iconos al iniciar la sesión. Un paquete recién instalado actualiza los archivos y el caché de iconos en disco, pero un proceso de shell que llevaba horas abierto sigue resolviendo ese nombre contra su copia en memoria y cae al icono genérico hasta reiniciarse. A eso se suman los casos que ya habíamos visto en aplicaciones web y nativas: iconos con tamaños fuera del índice `hicolor`, SVGs con estilos CSS que Qt no dibuja bien, diferencias de mayúsculas en `Icon=` o ventanas cuyo `app_id` de Wayland no coincide de forma única con `StartupWMClass`.

En paralelo, el desajuste de skills en la familia Niri tenía dos orígenes distintos: el perfil upstream mínimo trataba las skills como parte del entorno personal a ignorar, cuando en realidad las skills de agentes son herramientas transversales de trabajo que quiero disponibles incluso en una sesión limpia.

## La solución

### Una skill única para auditar, instalar y dejar listo el icono

Formalicé todo el flujo en una skill invocada a mano (`ro-install-pkg`) dentro de mi catálogo personal de skills. El contrato queda dividido en cinco garantías consecutivas:

- **Auditoría antes de instalar:** parte de una web, un repositorio o una búsqueda, contrasta el origen oficial con todos los candidatos en repositorios oficiales y AUR, verifica hashes SHA-256 contra los digests publicados en GitHub Releases y revisa la higiene del `PKGBUILD` (dependencias acordes a la arquitectura real de la app, `options=('!strip' '!debug')` en binarios precompilados y presencia de enlace ejecutable en `/usr/bin`). En el caso de Alma, eso permitió descartar la variante `-bin` (que arrastraba dependencias obsoletas de Electron como Java y omitía `webkit2gtk-4.1`) en favor del paquete con dependencias nativas reales.
- **Declaración e instalación acotada:** registra el paquete en el manifiesto único de Chezmoi y ejecuta exclusivamente el hook de paquetes, sin tocar archivos de configuración modificados localmente.
- **Verificación de icono y recarga obligatoria del shell:** para cualquier aplicación gráfica, corre el hook de rasterización `hicolor` (PNG de 256 y 48 px), valida contraste sobre dock oscuro y emparejamiento único de ventana contra `DockModel` en un proceso limpio de Quickshell, y reinicia siempre el servicio del shell de escritorio para renovar la caché en memoria.
- **Publicación limpia:** cierra el cambio mediante rama auxiliar, PR y squash merge sobre la rama principal de los dotfiles.

### Sincronización automática de skills en toda la familia Niri

Retiré la exclusión del hook de sincronización de skills en el perfil upstream mínimo dentro de las reglas de ignorado de Chezmoi, dejando afuera únicamente a las cuentas efímeras de invitado y sandbox. A partir de ahí, cada cuenta de la familia Niri mantiene su propio clon sincronizado por un temporizador de `systemd --user` que corre a los dos minutos del arranque y cada quince minutos (con persistencia ante suspensiones), enlazando las skills nuevas y purgando enlaces rotos sin tocar los directorios locales propios de cada cuenta.

## Qué queda garantizado

Incorporar una nueva herramienta de escritorio deja de ser un proceso artesanal: cualquier candidato pasa por verificación de integridad y empaquetado antes de entrar al manifiesto único, ninguna aplicación gráfica recién instalada queda con icono genérico en Spotlight o el dock por caché vieja en memoria, y toda skill nueva que publique llega sola en minutos a los tres perfiles de la familia Niri.
