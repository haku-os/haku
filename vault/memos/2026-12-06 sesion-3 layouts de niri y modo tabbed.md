---
date: 2026-12-06T22:58:00-06:00
tags: [bitacora]
location: San Salvador
draft: false
---

Mi escritorio corre sobre [`niri`](https://github.com/YaLTeR/niri), un compositor
de Wayland con *scrollable tiling* donde el comportamiento por defecto abre cada
ventana nueva al 50 % de ancho, una al lado de la otra. En esta sesión exploré
cómo llevar ese modelo a un monitor en vertical y a distintos esquemas de
múltiples terminales sin sacrificar el flujo normal, y terminé construyendo una
pequeña familia de layouts bajo demanda —incluyendo un modo *tabbed* al 100 %
acotado por workspace— sobre el IPC del propio compositor.

## Por qué niri no apila ni tabula ventanas nuevas por defecto

**El problema.** Al girar temporalmente el monitor a orientación vertical para
evaluar un esquema de monitoreo, cada ventana nueva seguía abriéndose al 50 % de
ancho lado a lado. En una pantalla estrecha y alta eso producía tiras verticales
incómodas en lugar de apilar una ventana debajo de otra. Algo parecido pasaba al
pensar en un espacio en pestañas: aunque `niri` tiene modo *tabbed*, abrir una
segunda aplicación no la mete automáticamente dentro de la pestaña anterior.

**La causa.** El modelo de `niri` es una cinta horizontal infinita de columnas
independientes. Las columnas pueden contener varias ventanas apiladas en
vertical o mostrarse como pestañas, pero el compositor está diseñado para que
toda ventana nueva nazca en su propia columna; fusionarla con la columna vecina
siempre es una acción explícita. Ni fijar el ancho inicial al 100 % ni activar
`tabbed` como vista por defecto cambia esa invariante: solo crea columnas
sucesivas más anchas, una al lado de la otra.

**La solución.** Antes de tocar la configuración permanente, validé con un
prototipo efímero conectado al flujo de eventos IPC del compositor
(`event-stream`) que sí se puede automatizar el apilado al abrir ventanas cuando
el monitor está en vertical. Probando distintos conteos confirmé que el punto
dulce en vertical son tres ventanas apiladas (y en horizontal, una cuadrícula
2×2), así que revertí por completo el giro de pantalla y el prototipo. La
conclusión arquitectónica fue clara: conviene dejar intacto el flujo normal de
`niri` (50 % lado a lado) y resolver los esquemas compuestos solo cuando se
piden.

## Layouts bajo demanda y modo tabbed por workspace

**El problema.** En el día a día necesito pasar rápido entre el modo libre de
dos ventanas y tres disposiciones concretas: cuatro terminales en cuadrícula, un
esquema *master-stack* (una terminal principal al 50 % a la izquierda y dos
auxiliares de 25 % apiladas a la derecha) y un espacio dedicado donde la primera
ventana ocupe todo el ancho y todas las siguientes entren como pestañas. Armar
eso a mano en cada sesión corta el foco.

**La causa.** Estaba metiendo en el mismo saco dos patrones distintos. Los
arreglos fijos de terminales son *presets* puntuales: basta con crear las
ventanas en el primer workspace vacío, acomodarlas vía IPC y terminar sin dejar
nada corriendo. El modo *tabbed* continuo, en cambio, es un estado reactivo que
necesita escuchar qué ventanas nuevas llegan, pero acotado a un solo workspace
para no alterar el resto del escritorio ni interferir con ventanas flotantes.

**La solución.** Amplié la familia de atajos rápidos del escritorio con tres
piezas independientes que conviven sin tocar el comportamiento global:

- **Dos lanzadores puntuales sobre el primer workspace vacío:** una cuadrícula
  2×2 de `kitty` —que además consulta la geometría del monitor enfocado y cambia
  automáticamente a tres terminales apiladas si algún día la ejecuto en una
  pantalla vertical— y un *master-stack* de tres terminales (50 % principal más
  dos auxiliares apiladas del 25 %). Ambos terminan en cuanto arman el layout.
- **Un *toggle* de «modo tabbed 100 %» por workspace:** al activarlo en el
  workspace actual, pasa la columna enfocada al 100 % de ancho en vista `tabbed`
  y levanta un vigilante ligero por IPC ligado exclusivamente a ese workspace.
  Cada ventana tiled nueva que se abra ahí (terminal, navegador o editor) se
  absorbe automáticamente como una pestaña más al 100 % de ancho, ignorando
  ventanas flotantes y dejando intactos los demás workspaces. Al volver a pulsar
  el atajo —o cuando el workspace desaparece— el vigilante se detiene solo.

Como actualmente estoy en medio de la migración de mis dotfiles y no quiero
mezclar funcionalidades nuevas en el repositorio en tránsito, dejé una copia de
los scripts junto con una nota breve de referencia en una de las raíces
compartidas de la familia `/z*` —el almacenamiento compartido entre todas las
PCs de la flota, con el mismo grupo, el mismo ACL y el mismo contenido—, además
de dejarlos activos en local para usarlos desde hoy.

## Qué queda garantizado y qué sigue

Queda preservado el comportamiento estándar de `niri`, el monitor de vuelta en
horizontal sin procesos residuales del experimento vertical, y los tres nuevos
modos verificados en vivo y documentados en un solo lugar para que no se
pierdan durante la migración. Lo que sigue es incorporar estos lanzadores y sus
atajos al repositorio definitivo de dotfiles una vez cierre la migración actual
(y, si más adelante sumo un monitor secundario dedicado en vertical, aprovechar
el modo automático de tres ventanas apiladas que ya quedó resuelto).
