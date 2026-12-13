---
date: 2026-12-12T21:27:00-06:00
tags: [bitacora]
location: San Salvador
draft: false
---

Quise ver si [skwd-wall](https://github.com/liixini/skwd-wall) podía vivir en esta sesión de niri al lado de Clavis, y si el selector podía verse como el abanico del video. La decisión es que este beta convive en el backdrop y no reemplaza a Clavis, y que ese abanico no es esta versión.

## El problema

El selector que se abrió era una tira horizontal: una tarjeta grande al centro y las vecinas inclinadas. El video muestra otra cosa. Al empezar, los fondos son cuñas que llenan la pantalla y se juntan en un solo punto del borde derecho, con un círculo que dice cuál fondo está elegido. Más adelante el mismo video pasa a la tira que yo ya tenía en pantalla.

Insistir en sesgar las tarjetas no acercaba un look al otro. Los bordes seguían paralelos. No había forma de que se encontraran en un vértice.

## La causa

El video es un avance, no el beta instalado. El autor lo publicó el 7 de diciembre de 2026 en r/niri y lo describe como [lo que está preparando para la próxima versión](https://www.reddit.com/r/niri/comments/1yf9a04/skwdwall_animated_wallpaper_engine_previews_and/). El checkout de esta máquina es `1.0.0-beta.29`.

En este beta las tarjetas se acomodan en tira, profundidad, muro, hexágono, arena, mano de cartas o pila. Ninguno de esos acomodos dibuja cuñas que compartan un punto. Inclinar una tarjeta le cambia el ángulo y le deja los lados paralelos. El abanico del video necesita que todos los lados derechos colapsen en el mismo sitio, y esa geometría todavía no está publicada.

## La solución

skwd-wall queda al lado de Clavis, no en su lugar. Clavis sigue siendo el fondo del escritorio normal y el dueño de los atajos. skwd pinta dentro del backdrop de niri.

El modo es el de backdrop separado: el fondo que aplica skwd usa la capa de fondo del compositor y un namespace propio, y una regla lo mete en el backdrop. Hay una segunda regla para el namespace del modo estacionario, por si más adelante se cambia el modo. El layout del compositor ya era transparente. No agregué un bloque de overview: esta config no tenía uno, y niri no acepta el bloque duplicado.

La biblioteca es la misma colección que Clavis ya miraba, en la familia `/z*`. El daemon de este usuario está habilitado. El selector es una capa encima del escritorio, con el teclado para él mientras está abierto. La búsqueda semántica no entra en la prueba.

Lo que este beta hace de verdad quedó escrito en una spec con fecha del 26 de diciembre de 2026. Esa nota está en GitHub, en una solicitud abierta. La rama por defecto está congelada y no la salté, así que la spec no está en esa rama. Las reglas del compositor están en la sesión y en la copia de trabajo de la fuente; tampoco están en la rama por defecto.

## Qué queda garantizado

El escritorio normal sigue mostrando el fondo de Clavis. skwd aparece en el backdrop del overview, y su selector se abre encima sin convertirse en una ventana común. De este beta no sale el abanico de cuñas. La nota de la prueba está publicada en la solicitud abierta, no en la rama congelada.
