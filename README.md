# hegel

Reproductor de audios WAV (clases sobre Hegel, con marcadores por tema) para [Runik](https://github.com/nextsigner/runik), pensado para personas no videntes.

## Accesibilidad

La app habla sola: cada acción se dice en voz alta (pausar, adelantar, cambiar de audio o de marcador, volumen, descarga, fin del audio). Al abrirse saluda y explica cómo usarla según el modo en el que esté.

La voz sale por el mejor medio disponible:
1. Con **TalkBack** prendido: `accesibilidad.anunciar()` de Runik (lo lee TalkBack).
2. Sin TalkBack: `accesibilidad.decir()` de Runik (TextToSpeech de Android).
3. Si no hay ninguno: `Accessible.announce()` de Qt 6.8+.

Los títulos y descripciones se leen en minúsculas y sin barras ni saltos de línea, para que la voz no deletree las palabras en MAYÚSCULAS.

### Modo exploración (siempre activo, con o sin TalkBack)
- **Pasar un dedo por la pantalla**: dice qué hay debajo ("Lista de audios. Audio 2 de 9…", "Volumen 70 por ciento"). Un marco naranja muestra el control y abajo aparece lo que se dijo.
- **Doble toque**: activa el control (en la barra de color, pausa o reproduce; en el tiempo, dice dónde estás; en una lista, lee la descripción o va al marcador).
- **Listas (ListView)**: al pasar el dedo por una lista, la voz agrega cómo recorrerla según cómo se ve en pantalla: "Lista horizontal de 9 elementos. Para recorrerla, deslizá con dos dedos hacia la izquierda o hacia la derecha" (o "hacia arriba o hacia abajo" si se ve vertical, por ejemplo con la app girada). **Arrastrar con dos dedos** sobre la lista la recorre de a un elemento (o más, si el arrastre es largo), con o sin TalkBack.
- **Deslizar rápido** (con TalkBack, con dos dedos):
  - **A la derecha / izquierda** sobre la lista de audios: audio siguiente / anterior.
  - **A la derecha / izquierda** sobre la lista de marcadores: marcador siguiente / anterior.
  - **A la derecha / izquierda** sobre el tiempo (o en cualquier otro lado, menos la barra de color): adelanta / retrocede 30 segundos.
  - **Hacia arriba / abajo por el costado derecho**: sube / baja el volumen 10 %.
- **Volumen continuo:** el control de la derecha es un slider vertical (hecho con QtQuick: el Slider de QtQuick.Controls le avisaba a TalkBack cada unidad y la voz relataba el volumen de a uno). Apoyando el dedo (con TalkBack, dos dedos) en cualquier parte de esa franja y arrastrando hacia arriba o hacia abajo, el volumen sigue al dedo: recorrer todo el alto de la franja va de 0 a 100. La voz dice el volumen una sola vez, cuando el dedo queda quieto 200 ms (o al soltar).

### Voz detallada o resumida
Al lado del botón **Configurar** (que abre Recargar / Eliminar audio / Listo) está la casilla **Voz que explica los controles** (texto a la izquierda), que queda guardada:
- **Activada**: la voz explica para qué sirve cada control y cómo usarlo ("Lista de audios. Audio 2 de 9: … Lista horizontal de 9 elementos. Para recorrerla, deslizá con dos dedos…"), y lee las descripciones de audios y marcadores.
- **Desactivada**: solo dice dónde estás y el estado ("Audio 2: hegel (1.2 de 1.3) de 3", "Volumen 70", "Pausado", "Minuto 3 de 15", "Marcador 3: la abstracción"), sin explicaciones.

### Cómo funciona con TalkBack
Con TalkBack prendido, Android no le pasa el dedo a la app: Qt lo usa solo para su árbol de accesibilidad y QML no se entera de dónde está el dedo. Para eso hace falta **Runik con `accesibilidad.exploracionPropia`** (ver ACCESIBILIDAD.md de Runik): Hegel la activa al abrir, y Runik pone encima una capa transparente que le pasa el dedo de TalkBack al modo exploración:
- **Un dedo** explora y dice qué hay debajo, igual que sin TalkBack.
- **Doble toque** activa lo último que se dijo (ya no suena el rebote).
- **Deslizar arriba / abajo con un dedo** (si TalkBack lo permite) cambia el control que se dijo.
- **Dos dedos** siguen llegando a la app como antes.

Con un Runik viejo (sin esa capa) queda el respaldo de las **sombras** (`Sombra.qml`): copias invisibles de cada control con la misma `voz` y las mismas acciones, por si TalkBack llega a encontrarlas.

Las sombras están **sin girar** a propósito: Qt calcula mal el rectángulo de accesibilidad de los elementos girados (toma la esquina 0,0 ya girada y le suma el tamaño sin girar), y en Hegel las listas están giradas 180° y toda la app gira 90° con la pantalla horizontal. Los controles reales quedan ignorados por TalkBack.

Orden al deslizar a los costados con TalkBack: Lista de audios, Configurar, Voz que explica los controles, Tiempo, Reproducir/Pausar, Marcadores, Volumen.

### Pausar y reproducir
El botón es la **barra de color** que está abajo del tiempo (roja reproduciendo, verde pausada, amarilla preparada). A la izquierda tiene un ícono del estado: ▶ cuando se está reproduciendo y ❚❚ cuando está pausado. Sirve **solo** para pausar y reproducir: deslizar sobre ella no hace nada (para adelantar o retroceder, deslizar sobre el tiempo).

### Teclado
Espacio: pausa/reproduce · Flechas izquierda/derecha: ±30 s · Flechas arriba/abajo: volumen · RePág/AvPág: audio anterior/siguiente · Ctrl+flechas: marcador anterior/siguiente · I: dónde estoy · Esc: salir.

## Archivos
- `main.qml`: reproductor, voz y propiedades de accesibilidad.
- `Sombra.qml`: copia invisible y sin girar de un control: hace que el modo exploración funcione con TalkBack.
- `Exploracion.qml`: capa del modo exploración (para que un elemento lo encuentre, se le pone `property string voz` y, si corresponde, `function activar()`, `subir()` y `bajar()`).
- `Marcadores.qml`: lista de audios y marcadores.
