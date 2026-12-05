---
date: 2026-12-05T11:15:14-06:00
tags: [bitacora]
location: San Salvador
draft: false
---

Tengo una familia de raíces compartidas entre todas mis PCs (`/z*`): el mismo
grupo de usuarios, el mismo ACL y el mismo contenido, montadas sobre la misma
convención. Hoy un proceso escribió ahí y después, en la misma máquina, otro
usuario del grupo no pudo escribir en uno de esos directorios. No era un
problema del repo que escribió: era del modelo de permisos compartido.

## El problema

Concreto: `touch` fallaba con “Permission denied” dentro de un directorio donde
`getfacl` mostraba `group:wheel:rwx`. El ACL decía que el grupo podía escribir,
pero el kernel no dejaba. El síntoma se disfraza fácil: parece que falta
pertenencia al grupo, y no.

## Por qué pasaba

Un POSIX ACL tiene tres capas: el dueño, las entradas de grupo y un `mask` que
actúa como techo. El permiso que realmente se aplica es `entrada ∩ mask`. El
directorio tenía la entrada correcta, pero el mask estaba en `r-x`, así que el
grupo quedaba efectivamente en lectura.

El mask no lo garantiza el ACL default: se deriva del modo con que se crea cada
entrada, y el umask de la sesión recorta los bits de grupo. Por eso un directorio
puede nacer con la entrada buena y el mask malo. El bit setgid tampoco alcanza:
solo hace que lo nuevo herede el grupo, no otorga permisos.

## Cómo lo resolví

No parcheé el directorio. Moví la reparación a la herramienta, porque el problema
se iba a repetir en cada raíz y en cada PC:

- En el repo del notebook la reparación quedó en el Makefile: `make install`
  corre la reparación completa sobre las raíces compartidas y `make build`
  repara el directorio que genera el sitio. Los targets `shared-acl` y
  `shared-acl-public` se pueden correr a mano, y `make test` incluye las
  pruebas de ACL.
- El script que hace la reparación es idempotente: normaliza grupo, bits, mask
  de acceso y mask default.
- El fixer que vigila las raíces ahora repara el mask de forma explícita, usa
  `g+rwX` para no regalar execute a archivos comunes, y el watcher de cada raíz
  corrige lo nuevo en tiempo real.

El ACL default es lo que hace que “nazca así”: un directorio con
`default:mask::rwx` y `default:group:wheel:rwx` deja lo nuevo con grupo y mask
completos. Lo que el umask recorte igual, lo recoge el watcher.

## Qué queda garantizado

La reparación es idempotente: correrla dos veces deja el mismo estado. Está
cubierta por pruebas que verifican mask de acceso, mask default, setgid, que un
archivo no ejecutable no gane execute, y que la segunda corrida no cambie nada.

En esta máquina quedó aplicada sobre todas las raíces compartidas, con un watcher
activo por raíz. Cualquier miembro del grupo puede crear, modificar y borrar
adentro, sin importar qué usuario haya creado el archivo.
