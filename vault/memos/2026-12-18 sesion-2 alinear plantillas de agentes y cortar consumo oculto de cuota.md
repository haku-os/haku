---
date: 2026-12-18T19:16:00-06:00
tags: [bitacora]
location: San Salvador
draft: false
---

En mi sistema de ingeniería con agentes, un orquestador central delega el
trabajo en tres perfiles ejecutores: `OS` (cambio quirúrgico en uno o dos
archivos), `WK` (implementación de un Spec completo o cambio con revisión) y
`RV` (revisor independiente). Hoy consolidé sus plantillas de producción contra
las lecciones de las generaciones anteriores del molde de tríos, y en el proceso
quedó claro dónde se estaba fugando realmente la cuota de tokens.

## El consumo oculto estaba en las skills y no en la prosa

**El problema.** Las plantillas de delegación habían acumulado reglas mezcladas
entre roles: el perfil oneshot (`OS`) terminaba haciendo ingeniería pesada en
cambios triviales, las revisiones consumían demasiada cuota y pedir pruebas
visuales obligatorias disparaba fricción y gasto innecesario en casi cualquier
tarea.

**La causa.** Al inspeccionar las skills reales que cada rol disparaba por
debajo aparecieron tres fugas estructurales:

- El despacho de `OS` invocaba la skill `implement`, cuyo cuerpo ordena correr
  `tdd` y `code-review` (dos subagentes en paralelo), contradiciendo el propio
  contrato del perfil quirúrgico.
- En un Spec, `WK` ya corría `code-review` con dos subagentes y luego `RV`
  volvía a disparar la misma skill por defecto, pagando cuatro subagentes de
  revisión por un solo PR.
- El marcador fijo de prueba visual empujaba a levantar entornos y subir
  capturas a un repositorio de assets incluso en ajustes de configuración o
  documentación.

**La solución.** Definí un método repetible en cuatro pasos —fijar el contrato
del rol con decisiones binarias, clasificar cada regla histórica en tres
cubetas (siempre, inyección condicional o descarte), usar un esqueleto único en
orden de ejecución y podar redundancias— probándolo primero en `OS` y
replicándolo luego en `WK` y `RV`:

- `OS` corre ahora 100 % inline sin `implement`, `tdd` ni `code-review`, con
  guarda de trivialidad para escalar si el cambio no es acotado, escalera de
  validación liviana y tope de tres intentos.
- `WK` conserva `code-review` una sola vez (publicando su reporte en el PR como
  contexto), incorpora el criterio de diseñar primero restando, mantiene un
  comentario breve por sub-issue más el reporte final en el issue del Spec y
  conserva integrada la variante `FIX` para rondas de ajustes.
- `RV` corre 100 % inline sin `code-review` (salvo en auditorías sueltas sin
  revisión previa), anclado en revisar como un PR de producción, y limita las
  pruebas adversariales a tests nuevos que parezcan sospechosos o críticos,
  publicando su veredicto en el PR y en el issue del Spec.
- En `OS` y `WK` se conservó la skill `pr` —porque cuesta poco al cierre y
  calibra el riesgo de merge que habilita el merge autónomo— y se reemplazó la
  prueba visual fija por dos o tres pasos concretos de validación manual cuando
  el cambio tiene efecto comprobable.

## Un solo dueño de worktrees y lecciones rescatadas del PM anterior

**El problema.** Las plantillas no delimitaban bien quién creaba ni limpiaba
los worktrees de cada perfil, la carpeta de plantillas aún cargaba borradores
históricos y una plantilla separada para sesiones de planeación, y el manual
del orquestador había dejado atrás algunas salvaguardas operativas probadas en
el molde anterior de tríos.

**La causa.** Al pasar de un esquema con un PM intermedio por trío a un único
orquestador directo sobre el multiplexor de terminales, quedaron zonas grises
en el ciclo de vida de los worktrees y sedimento documental: el índice de
plantillas repetía reglas internas de cada perfil y nombraba marcadores ya
retirados.

**La solución.** El orquestador queda como único propietario del ciclo de vida
de los worktrees: precrea el worktree de `OS`, `WK` y el efímero de `RV` antes
de abrir cada pestaña, y borra el worktree efímero del `RV` al cerrar su
veredicto. Se retiraron los borradores obsoletos y la plantilla separada de
planeación —hoy el propio orquestador conduce la planeación—, el índice se
redujo a una tabla de ruteo más reglas mínimas de relleno, y se incorporaron
tres salvaguardas del PM histórico: verificar actividad de subagentes antes de
tratar un `idle` sin cierre como fallo, hacer un único reenvío o relanzamiento
limpio ante una traba de arranque, frenar y abrir sesión nueva ante cualquier
confusión de estado tras compactar, e inyectar en cada delegación lo intocable
y lo exigible que declara el manual de cada repositorio.

## Trazabilidad única de carril en encabezado, pie y bloqueos

**El problema.** Con varios carriles corriendo en paralelo, al leer salidas de
terminal o mensajes sueltos era fácil perder a qué escritorio, épica, carril y
rol pertenecía cada reporte o bloqueo.

**La causa.** El identificador completo del carril (escritorio, épica y carril)
se aplicaba en los espacios del multiplexor y al comentar en el PR, pero
faltaba en la respuesta final en terminal, en el pie de cierre y en las líneas
de bloqueo, además de convivir con formatos viejos sin prefijo de escritorio en
partes del manual.

**La solución.** Se unificó el marcador de carril al identificador exacto y se
exige el mismo prefijo con su rol en los cuatro puntos de contacto: encabezado
del prompt, primera línea de la respuesta final (idéntica en terminal, PR y
Spec), pie de cierre y prefijo de bloqueo.

## Qué queda garantizado

Los tres perfiles ejecutores comparten el mismo esqueleto y contrato, con la
carpeta de plantillas reducida casi a la mitad y sin los disparos ocultos de
subagentes ni capturas innecesarias que agotaban la cuota. El orquestador
controla la creación y limpieza de worktrees, distingue falsos `idle` y señales
de degradación de contexto, y cualquier prompt, reporte, cierre o bloqueo se
identifica a primera vista por escritorio, épica, carril y rol. Los
repositorios históricos del molde anterior quedan intactos como referencia
mientras esta configuración se valida en producción.
