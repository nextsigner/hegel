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
- **Deslizar hacia arriba / abajo** sobre un control (sin TalkBack, rápido): lo cambia.
  - Volumen: ±10 %.
  - Lista de audios: audio siguiente / anterior.
  - Lista de marcadores: marcador siguiente / anterior (según lo que se está escuchando).
  - Tiempo: adelanta / retrocede 30 segundos.
- Sin TalkBack, **deslizar rápido a la derecha / izquierda** en cualquier lado adelanta / retrocede 30 segundos. Con TalkBack, deslizar a los costados pasa de un control a otro.

### Cómo funciona con TalkBack
Con TalkBack prendido, Qt no le pasa a QML el movimiento del dedo: lo usa solo para que TalkBack sepa qué hay debajo. Por eso cada control tiene una **sombra** (`Sombra.qml`), una copia invisible ubicada justo encima de lo que se ve:
- TalkBack encuentra la sombra al pasar el dedo y lee **el mismo texto del modo exploración** (la `voz` del control).
- Cuando TalkBack la enfoca, Qt le da el foco a la sombra, y la sombra muestra el marco naranja como el modo exploración.
- El doble toque y el deslizar arriba / abajo llaman a `activar()`, `subir()` y `bajar()` del control real.

Las sombras están **sin girar** a propósito: Qt calcula mal el rectángulo de accesibilidad de los elementos girados (toma la esquina 0,0 ya girada y le suma el tamaño sin girar), y en Hegel las listas están giradas 180° y toda la app gira 90° con la pantalla horizontal. Los controles reales quedan ignorados por TalkBack.

Orden al deslizar a los costados con TalkBack: Lista de audios, Herramientas, Tiempo, Reproducir/Pausar, Marcadores, Volumen.

### Pausar y reproducir
El botón es la **barra de color** que está abajo del tiempo (roja reproduciendo, verde pausada, amarilla preparada). A la izquierda tiene un ícono del estado: ▶ cuando se está reproduciendo y ❚❚ cuando está pausado. Tocarla pausa o reproduce; deslizar sobre ella a la derecha o a la izquierda adelanta o retrocede.

### Teclado
Espacio: pausa/reproduce · Flechas izquierda/derecha: ±30 s · Flechas arriba/abajo: volumen · RePág/AvPág: audio anterior/siguiente · Ctrl+flechas: marcador anterior/siguiente · I: dónde estoy · Esc: salir.

## Archivos
- `main.qml`: reproductor, voz y propiedades de accesibilidad.
- `Sombra.qml`: copia invisible y sin girar de un control: hace que el modo exploración funcione con TalkBack.
- `Exploracion.qml`: capa del modo exploración (para que un elemento lo encuentre, se le pone `property string voz` y, si corresponde, `function activar()`, `subir()` y `bajar()`).
- `Marcadores.qml`: lista de audios y marcadores.
