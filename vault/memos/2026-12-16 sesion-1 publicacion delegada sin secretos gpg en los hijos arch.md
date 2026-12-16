---
date: 2026-12-16T07:35:00-06:00
tags: [bitacora]
location: San Salvador
draft: false
---

En esta estación los paquetes propios de Arch se distribuyen a toda la flota desde un solo canal personal de pacman, alimentado por una familia de repositorios hijos `*-arch` que nacen de un molde común. Al verificar por qué faltaban herramientas declaradas en el manifiesto de chezmoi, quedó expuesto un problema de diseño más profundo: cada repositorio hijo guardaba su propia copia de la llave privada GPG y de la llave SSH para publicar al canal. La decisión de esta sesión fue delegar la publicación y centralizar la firma en el repositorio del canal personal (formalizado como ADR 0007 en el molde y ADR-014 en la documentación de arquitectura), eliminando las credenciales sensibles de toda la familia de hijos.

## El problema

Al aplicar los dotfiles en una cuenta nueva, varios paquetes propios esperados no se instalaban porque nunca habían llegado al canal personal o estaban declarados con nombres que no correspondían a paquetes reales de pacman. Además, dar de alta cualquier repositorio hijo `*-arch` nuevo obligaba a cargar manualmente secretos de firma GPG y despliegue SSH en cada repositorio de la familia. Con más de diez hijos activos, rotar una llave implicaba tocar decenas de secretos repartidos y multiplicaba la superficie de exposición.

## La causa

El molde de empaquetado asumía que cada hijo `*-arch` era responsable de publicar directamente sobre el canal personal: compilaba el paquete, lo firmaba con una copia propia de la clave GPG privada y empujaba los artefactos por SSH.

Al mismo tiempo, el canal personal ya tenía su propio flujo central de sincronización, compilación, firma y publicación hacia Pages. Mantener la publicación directa en cada hijo duplicaba ese camino y obligaba a replicar credenciales críticas en repositorios que solo necesitan mantener su `PKGBUILD` y probar que compila. En paralelo, el manifiesto único de paquetes de chezmoi arrastraba entradas históricas que no existían en pacman y un paquete con sufijo desalineado respecto al publicado.

## La solución

### Una sola puerta de firma y publicación (ADR 0007 / ADR-014)

Se invirtió la responsabilidad en el molde de los repositorios `*-arch`:

- **Los hijos solo empaquetan y verifican:** actualizan su `PKGBUILD` y `.SRCINFO` ante cada release upstream, compilan en contenedor, ejecutan pruebas de instalación y, en lugar de firmar o subir binarios, disparan una señal al flujo de sincronización del canal personal usando únicamente el token de orquestación del molde.
- **El canal personal es el único dueño de la firma GPG y del release:** recoge los `PKGBUILD` declarados, compila, firma con una única llave GPG central, publica en Pages y valida el índice resultante.

El cambio se propagó desde el molde a todos los hijos activos de la familia, se incorporaron los paquetes que faltaban en el canal personal y se retiraron por completo los casi treinta secretos SSH y GPG que habían quedado obsoletos en los hijos.

### Manifiesto y documentación alineados

Con los paquetes ya publicados en el canal personal, se depuró el manifiesto único de paquetes de chezmoi para dejar los nombres canónicos reales y retirar entradas que no son paquetes de pacman. Por último, se actualizó la documentación de arquitectura del ecosistema —incluyendo el nuevo ADR-014, la topología, el modelo de seguridad GPG y las recetas de alta de paquetes— para que refleje exactamente el flujo delegado.

## Qué queda garantizado

Ningún repositorio hijo `*-arch` almacena claves GPG privadas ni llaves SSH de despliegue: solo existe una autoridad de firma central en el canal personal. Dar de alta o actualizar un paquete propio pasa siempre por el mismo conducto reproducible, el manifiesto de chezmoi coincide con lo que distribuye pacman y la estación converge limpia con una sola aplicación de dotfiles.
