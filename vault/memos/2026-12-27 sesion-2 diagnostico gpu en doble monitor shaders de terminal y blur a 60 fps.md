---
date: 2026-12-27T11:10:00-06:00
tags: [bitacora]
location: San Salvador
draft: false
---

Esta estación corre Niri sobre una gráfica integrada Intel Skylake (HD 530) con un monitor principal 1080p y un televisor Sony conectado por HDMI como segundo monitor. Desde que empecé a usar el televisor, el uso de GPU parecía clavado cerca del 100 % casi todo el tiempo. Con pruebas controladas A/B descarté al televisor y al driver de kernel, encontré las dos causas reales en la configuración de las terminales (shaders de bloom en Ghostty y animación continua del cursor en Kitty) y recuperé un escritorio de doble monitor que descansa alrededor del 2 % de GPU (~1 W) incluso manteniendo transparencia en los navegadores enfocados.

## El problema

Con el segundo monitor conectado, la Intel HD 530 trabajaba pegada al 99–100 % de `Render/3D` a frecuencia máxima (~1100 MHz), consumiendo casi 15 W y sin entrar nunca en estado de reposo profundo (`RC6 = 0 %`). Como había forzado `1920x1080@60Hz` en el televisor sobre su modo preferido de `1360x768`, la sospecha natural era que el reescalado del segundo monitor —o algún parámetro faltante del fix de gráficos en el aprovisionamiento del sistema— estuviera ahogando la gráfica.

Además, un intento previo de ahorro había dejado los navegadores completamente opacos incluso cuando tenían el foco, perdiendo la transparencia habitual de Chrome.

## La causa

Antes de tocar nada construí una medición repetible por cliente DRM (`intel_gpu_top`) y fui aislando una variable a la vez. Los resultados invirtieron la hipótesis inicial:

- **El televisor y el kernel eran inocentes.** Apagar el televisor por completo dejó la GPU en 98 %. Ya aislado el ruido principal, comparar `1920x1080` forzado contra `1360x768` nativo arrojó apenas 0,2 % y 0,1 W de diferencia. El parámetro de kernel contra parpadeos de Intel (`enable_sagv=0`) también estaba bien aplicado y con cero errores de *FIFO underrun*.
- **Causa principal (Ghostty + shaders de bloom):** dos shaders GLSL de postprocesado para el tema Blade Runner consumían por sí solos entre 67 % y 79 % de la HD 530. Lo más engañoso fue confirmar que Ghostty 1.4.0 seguía ejecutando esos shaders a ~77 % **incluso con todas sus ventanas ocultas en otro workspace**, bastaba que algún proceso dentro (un monitor de sistema o el indicador de un agente) escribiera salida continua al PTY. Con dos monitores es mucho más común mantener esas herramientas abiertas todo el tiempo, y de ahí la coincidencia con la llegada del televisor.
- **Segunda causa (animación de cursor en Kitty + blur del compositor):** al pasar a Kitty el consumo cayó fuerte, pero seguía clavado en ~40–46 % durante quince segundos tras cada pulsación aunque la terminal quedara quieta. El responsable era el suavizado `ease-in-out` en el parpadeo del cursor: en lugar de parpadear en dos cuadros por segundo, anima la opacidad de forma continua a 60 FPS. Con la ventana enfocada, cada uno de esos cuadros obligaba a Niri a recalcular las tres pasadas de blur detrás de toda la pantalla.

## La solución

### Migrar los atajos principales a Kitty sin destruir la configuración de Ghostty

En lugar de desarmar el tema y los shaders de Ghostty, decidí conservar Ghostty intacto en un atajo secundario (`Mod+T`) para poder re-evaluarlo en futuras versiones y mover temporalmente todos los atajos principales de terminal, el scratchpad y el terminal XDG por defecto a Kitty. En Kitty cambié el parpadeo del cursor de `0.6 ease-in-out` a parpadeo discreto (`0.6`), eliminando el repintado continuo a 60 FPS sin perder legibilidad ni el resto de la estética.

### Recuperar transparencia con foco en navegadores y video acelerado sin CDP

Con las dos fuentes de repintado oculto eliminadas, retiré a los navegadores de la regla de opacidad forzada en Niri: las ventanas sin foco y los reproductores de video dedicados siguen opacos y sin blur, mientras Chrome vuelve a ser transparente cuando tiene el foco.

Al probar YouTube en 1080p en el televisor confirmé que Chrome normal ya aprovecha la decodificación por hardware VA-API con un consumo total de apenas ~1,8 W de GPU. También comprobé que el lanzador auxiliar que fuerza H.264 mediante un perfil aislado con Chrome DevTools Protocol (`--remote-debugging-pipe`) dispara el anti-bot de YouTube y corta los videos a los pocos segundos; para forzar H.264 en Skylake (que no decodifica VP9 ni AV1 por hardware) sin provocar cortes, la solución limpia en el perfil normal es la extensión pública [enhanced-h264ify](https://chromewebstore.google.com/detail/enhanced-h264ify/omkfmpieigblcllmkgbflkikinpkodlk) bloqueando VP8, VP9 y AV1.

## Qué queda garantizado

La estación opera con ambos monitores en `1920x1080@60Hz` sin penalización real por el televisor secundario: en reposo la GPU cae a ~2 % (~1 W, con más de 80 % en `RC6`), una terminal en otro escritorio ya no consume gráfica en segundo plano y reproducir YouTube en el televisor con Chrome enfocado y transparente se mantiene por debajo de 2 W con aceleración por hardware.
