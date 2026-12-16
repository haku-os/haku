---
date: 2026-12-16T08:20:00-06:00
tags: [bitacora]
location: San Salvador
draft: false
---

En esta estación todos mis repositorios viven centralizados bajo una sola raíz de la familia `/z*` usando clones bare y worktrees aislados por rama, gestionados con `ravn-wt`. Quería que al aprovisionar una máquina o al iniciar sesión toda mi flota de GitHub se clonara y se mantuviera al día sola, sin tocar trabajo pendiente. La decisión de esta sesión fue mover el motor completo de sincronización masiva y actualización segura dentro del propio `ravn-wt` —con caché por actividad remota, migración de renombrados en tiempo constante y enfriamiento compartido entre usuarios— y dejar en los dotfiles únicamente la configuración declarativa y el temporizador de sesión.

## El problema

Mantener sincronizados casi doscientos repositorios entre cuenta personal y organizaciones no podía depender de clonar a mano ni de correr actualizaciones manuales en cada perfil. Un primer diseño puso la orquestación dentro de un script aparte en los dotfiles, pero al lanzarlo sobre toda la flota aparecieron tres problemas inmediatos:

- Al intentar clonar un segundo repositorio del mismo dueño en la raíz compartida, `ravn-wt` abortaba bloqueando el clonado.
- La lógica externa duplicaba reglas internas de `ravn-wt` sobre cómo se resuelven rutas planas y rutas anidadas por dueño cuando hay colisiones de nombre.
- Re-consultar todos los repositorios por SSH en cada inicio de sesión —y repetirlo al cambiar de usuario en la misma máquina— tardaba minutos innecesarios cuando casi nada había cambiado.

## La causa

El bloqueo inicial vino de una heurística demasiado amplia en el detector de renombrados de `ravn-wt`: al buscar si un repositorio nuevo era en realidad un repositorio local renombrado, tomaba cualquier bare existente del mismo dueño como candidato y exigía confirmación remota. Con un solo repositorio previo del mismo dueño fallaba como renombrado no confirmado; con dos o más fallaba por ambigüedad. Además, consultar la API por cada par de repositorios crecía de forma cuadrática en un clonado masivo.

A nivel de arquitectura, el segundo fallo era poner inteligencia de Git dentro de los dotfiles. Los dotfiles sirven para declarar preferencias y cablear servicios de sesión, no para reimplementar cómo un gestor de worktrees resuelve rutas o actualiza ramas.

Por último, el modelo de actualización ignoraba dos hechos clave: la misma consulta que descubre los repositorios en GitHub ya trae la fecha del último push y el identificador numérico inmutable de cada repositorio, y el almacenamiento compartido pertenece a toda la flota de usuarios, no a un perfil aislado.

## La solución

### El motor vive en `ravn-wt`, la configuración en chezmoi

`ravn-wt` pasó a ser la única fuente de verdad para todo el ciclo de sincronización, distribuido como paquete del sistema a través del canal personal. Incorporó dos piezas nativas: actualización fast-forward segura por worktree y sincronización masiva de toda la flota de GitHub.

La actualización segura sigue la disciplina de no destruir nunca trabajo local: hace fetch con limpieza de referencias borradas, poda worktrees huérfanos limpios protegiendo cualquier copia sucia, bloqueada, en uso o en la rama por defecto, y solo avanza con `merge --ff-only` los worktrees completamente limpios que quedaron atrás de su remoto, guardando antes una referencia de respaldo en el bare. Los worktrees sucios o divergidos se omiten intactos.

Con el motor adentro del paquete, el script largo desapareció de los dotfiles. Chezmoi quedó reducido a lo que le corresponde: un archivo corto de configuración declarativa y el servicio con temporizador de `systemd --user` que arranca al iniciar sesión (y también se habilita en frío durante el aprovisionamiento de la máquina), quedando fuera de los perfiles upstream puros y de los usuarios efímeros.

### Convivencia multiusuario en `/z*`, caché incremental y renombrados O(1)

En esta estación el almacenamiento compartido funciona como una familia de raíces `/z*` comunes a todos los usuarios y máquinas de la flota, con el mismo grupo, las mismas ACL por defecto y el mismo contenido. La sincronización aprovecha ese modelo en lugar de pelear contra él:

- **Caché incremental por último push:** un archivo de estado compartido dentro de la raíz registra la marca de último push de cada repositorio. En un inicio de sesión normal solo se sincronizan los repositorios cuya marca cambió o que todavía no existen en disco, con un barrido completo automático cada semana. En la práctica, revisar toda la flota sin cambios bajó de varios minutos de conexiones SSH a unos ocho segundos.
- **Renombrados en tiempo constante:** cada bare guarda el identificador numérico de GitHub del repositorio. Al inicio de la corrida se indexan los bares locales en memoria; si un repositorio cambió de nombre en GitHub, se identifica por su número y se migran bare, worktrees, punteros internos y URL remota sin una sola llamada extra a la API.
- **Colisiones de nombre entre dueños:** cuando varias organizaciones comparten un nombre de repositorio (como los repositorios especiales de perfil), esos casos corren en serie para que el dueño prioritario conserve la ruta plana y los demás queden anidados bajo su organización sin pisarse.
- **Enfriamiento compartido y propiedad en Git:** un bloqueo compartido evita corridas simultáneas y una ventana de enfriamiento de diez minutos hace que cambiar de usuario en la misma máquina termine en poco más de un segundo salvo que se fuerce. Además, las cuatro raíces compartidas de la familia `/z*` quedaron registradas globalmente como directorios seguros en la configuración del sistema de Git para que ningún usuario encuentre bloqueos de propiedad al actualizar worktrees creados por otro.

El flujo completo quedó documentado también en la capa de workflows de la estación.

## Qué queda garantizado

Al aprovisionar una estación nueva desde cero o al iniciar sesión en cualquier perfil gestionado, la flota completa de repositorios se clona y se mantiene al día en segundo plano sin intervención manual. Un inicio de sesión rutinario toma segundos cuando no hubo actividad remota, los cambios locales y ramas divergidas nunca se sobrescriben, los renombrados no dejan copias huérfanas y toda la lógica vive en un solo lugar dentro de `ravn-wt`, separada de la configuración declarativa de chezmoi.
