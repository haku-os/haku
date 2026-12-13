---
date: 2026-12-12T20:45:24-06:00
tags: [bitacora]
location: San Salvador
draft: false
---

En esta estación los dotfiles de cada usuario salen de una sola fuente, aplicada con chezmoi. Quería instalar una herramienta de Node con `npm -g` y el sistema me lo negó. La decisión de esta sesión es que, en mis perfiles niri, ese comando escribe en el home y no en el árbol del sistema.

## El problema

`npm -g` intentaba crear el paquete dentro de los módulos globales del sistema. Ese directorio es de root. El usuario no puede crear carpetas ahí, así que la instalación se rechaza con permiso denegado. Pasaba en el uso diario y también en la cuenta que corre la variante upstream usable. La de prueba recibe la misma regla; en esta máquina esa cuenta no está creada.

## La causa

El npm que trae Arch toma como prefix el lugar donde está instalado Node, que es `/usr`. Todo `npm -g` hereda ese destino, da igual desde qué terminal se lance.

El prefix de usuario ya existía, pero solo en zsh. En estos perfiles la sesión interactiva es fish, y fish no leía esa variable. Peor: la variante upstream usable no recibe la configuración común de fish. Un arreglo puesto solo ahí no le llega. La variante upstream pura sí debe seguir sin esa configuración, y por eso queda fuera de la regla.

## La solución

Chezmoi es el dueño del destino. Un `~/.npmrc` fija el prefix en un directorio de paquetes globales dentro del home, `~/.npm-global`. Npm lo lee en cada invocación, aunque la terminal ya estuviera abierta y aunque fish no haya cargado nada.

El `bin` de ese directorio entra al PATH por bash y por un fragmento chico de fish. En la variante upstream usable, chezmoi sigue ignorando el resto de fish y reincorpora solo ese fragmento. La sesión gráfica hereda la misma variable al volver a entrar. Zsh ya apuntaba al mismo sitio; quedó alineado, no duplicado con otro destino.

Eso ya está aplicado en las dos cuentas que existen aquí, y la fuente quedó mergeada. El próximo apply de la flota no lo pisa: lo vuelve a escribir.

Queda garantizado que `npm -g`, en el perfil de todos los días, en el de prueba y en la variante upstream usable, instala en el home sin root. La variante upstream pura no entra en esa regla.
