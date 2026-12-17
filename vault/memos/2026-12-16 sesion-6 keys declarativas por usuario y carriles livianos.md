---
date: 2026-12-16T23:10:00-06:00
tags: [bitacora]
location: San Salvador
draft: false
---

En mi estación de trabajo conviven dos usuarios de Linux —uno de trabajo y otro personal— y varios agentes de programación que hablan con la misma plataforma de modelos mediante llaves de API distintas. Hoy cerré el rediseño completo de cómo llegan esas credenciales a cada herramienta, desde el inventario cifrado hasta la configuración de cada cliente, junto con dos mejoras de fondo: endurecer los actualizadores de herramientas que uso a diario y volver más liviano el cierre de sesiones cuando trabajo con varios agentes en paralelo.

## Llaves de API declarativas por usuario y sin tocar el shell

**El problema.** Cada cliente de agentes recibía su llave de una forma distinta: algunos la pedían a mano por consola, otros la guardaban en texto plano dentro del perfil del shell y otros obligaban a repetir la configuración cada vez que rotaba una credencial. Con dos usuarios en la misma máquina, una variable global en el shell abría la puerta a mezclar la cuenta personal con la del trabajo.

**La causa.** Las credenciales no tenían una fuente única ni un contrato compartido. Cada instalador resolvía el secreto por su cuenta, mezclando la capa de custodia (quién guarda la llave) con la capa de consumo (cómo la lee cada herramienta). Además, no había una distinción clara entre «este usuario no tiene llave para esta herramienta» y «los secretos de la máquina todavía están cifrados».

**La solución.** Separé el modelo en dos capas. En la suite de secretos de la estación vive un inventario cifrado por usuario que, al desbloquearse, expone un JSON por usuario con una entrada por herramienta; un resolutor único valida dueño, permisos y vigencia antes de entregar cualquier valor. Encima de ese resolutor, cada instalador de cliente dejó de pedir llaves a mano y de tocar archivos del shell:

- Donde la herramienta acepta credenciales aisladas —como la lectura desde un archivo propio en modo `600`, un archivo de autenticación interno o las credenciales por comando que documenta [Mira](https://mira.pro/docs/models)—, la llave queda confinada a un archivo con permisos estrictos o se lee a través de un pequeño helper dedicado, sin entrar nunca a la configuración compartida ni viajar por argumentos de línea de comandos.
- Donde el cliente exige aprobación manual en la interfaz gráfica, el instalador asiste el paso copiando la llave por entrada estándar al portapapeles con limpieza automática tras un tiempo fijo.
- Todos los instaladores comparten ahora dos garantías: un modo de verificación de solo lectura y un retiro seguro que solo elimina la credencial si el inventario está desbloqueado y la entrada desapareció, nunca si la carpeta de secretos simplemente no está montada.

## Actualizadores que verifican integridad antes de instalar

**El problema.** Al revisar los actualizadores de dos herramientas clave de terminal y escritorio aparecieron fallos silenciosos: un verificador de configuración salía con código cero aunque imprimiera que la configuración era inválida, un script seguía adelante si la API devolvía una versión nula, y otro descargaba el paquete de escritorio sin comprobar su suma criptográfica y dejaba archivos parciales al interrumpirse la descarga.

**La causa.** Los scripts confiaban en señales débiles: asumir que un código de salida cero significa configuración sana, o que un archivo descargado está íntegro solo porque parece un ejecutable válido.

**La solución.** Cada actualizador valida ahora las respuestas antes de tocar el sistema, inspecciona la salida real del verificador en lugar de depender solo del código de salida, comprueba el paquete contra la suma SHA-256 publicada por el proveedor antes de reemplazar la versión instalada y limpia cualquier archivo parcial ante error o interrupción, siempre sin tocar la carpeta de configuración del usuario.

## Modo autónomo y carriles livianos sin sesiones zombi

**El problema.** Lanzar agentes en modo no interactivo obligaba a repetir banderas largas, y al coordinar varios carriles en paralelo quedaban sesiones ya terminadas abiertas sin una señal clara de cuándo cerrarlas. Además, aplicar el proceso completo de especificación extensa sobre scripts que ya estaban probados consumía demasiado tiempo y cuota.

**La causa.** Las plantillas de delegación no obligaban a cerrar con un estado explícito de la sesión, y trataban igual una arquitectura desde cero que una edición quirúrgica sobre un script existente.

**La solución.** Agregué wrappers cortos en los dotfiles para arrancar los agentes en modo autónomo sin abrir permisos globales, añadí una línea obligatoria de cierre en las plantillas del orquestador que indica si la sesión puede cerrarse de inmediato o espera al merge, y pasé las adaptaciones sobre código ya probado a especificaciones livianas de un solo ejecutor con cambio mínimo.

## Qué queda garantizado

Las credenciales de trabajo y personales quedan separadas por usuario y fuera del perfil del shell; desbloquear el inventario y correr cualquier instalador deja cada herramienta alineada, verificable en solo lectura y retirable sin riesgo de borrado accidental cuando los secretos están bloqueados. Los actualizadores comprueban integridad antes de reemplazar binarios y preservan la configuración local. Y los carriles en paralelo se ejecutan con menos fricción y dejan claro cuándo cerrar cada sesión.
