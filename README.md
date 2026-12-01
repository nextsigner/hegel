# hegel

Reproductor de audios WAV (clases sobre Hegel, con marcadores por tema) para [Runik](https://github.com/nextsigner/runik), pensado para personas no videntes.

## Accesibilidad

La app habla sola: cada acción se dice en voz alta (pausar, adelantar, cambiar de audio o de marcador, volumen, descarga, fin del audio). Al abrirse saluda y explica cómo usarla según el modo en el que esté.

La voz sale por el mejor medio disponible:
1. Con **TalkBack** prendido: `accesibilidad.anunciar()` de Runik (lo lee TalkBack).
2. Sin TalkBack: `accesibilidad.decir()` de Runik (TextToSpeech de Android).
3. Si no hay ninguno: `Accessible.announce()` de Qt 6.8+.

Los títulos y descripciones se leen en minúsculas y sin barras ni saltos de línea, para que la voz no deletree las palabras en MAYÚSCULAS.

### Sin TalkBack, modo normal
- **Tocar el centro de la pantalla**: pausa o reproduce. Dice "Pausado, vas por 3 minutos de 15".
- **Deslizar a la derecha / izquierda**: adelanta / retrocede (cuanto más largo el deslizamiento, más salta). Dice cuánto saltó y por dónde va.
- **Mantener el dedo apretado 1,5 segundos**: activa el modo exploración.

### Sin TalkBack, modo exploración (viene activado)
Es el mismo sistema que se probó en runik-ejemplo:
- **Apoyar y arrastrar un dedo**: dice qué hay debajo ("Lista de audios. Audio 2 de 9…", "Control deslizante, Volumen 70 por ciento"). Un marco naranja muestra el elemento.
- **Doble toque**: activa lo que está debajo (en el centro, pausa o reproduce; en el tiempo, dice dónde estás).
- **Deslizar rápido hacia arriba / abajo** sobre un control: lo cambia.
  - Volumen: ±10 %.
  - Lista de audios: audio siguiente / anterior.
  - Lista de marcadores: marcador siguiente / anterior (según lo que se está escuchando).
  - Barra de posición: adelanta / retrocede 30 segundos.
- **Deslizar rápido a la derecha / izquierda** en cualquier lado: adelanta / retrocede 30 segundos.
- Para salir: el botón **Exploración: sí** (arriba a la derecha del tiempo), con doble toque.

La elección del modo queda guardada.

### Con TalkBack
Con TalkBack prendido el modo exploración se apaga solo. Cada parte de la pantalla es un control de TalkBack:

| Control | Tipo | Doble toque | Deslizar arriba / abajo con un dedo |
|---------|------|-------------|------|
| Reproducir / Pausar | Botón | Pausa o reproduce | — |
| Volumen | Control deslizante | — | ±10 % |
| Lista de audios | Control deslizante | Lee la descripción del audio | Audio siguiente / anterior |
| Tiempo | Botón | Dice dónde estás (audio, tema, tiempo y volumen) | — |
| Herramientas | Botón | Abre Recargar / Eliminar audio / Listo | — |
| Posición | Control deslizante | — | ±30 segundos |
| Lista de marcadores | Control deslizante | Va al marcador y lee su descripción | Marcador siguiente / anterior |

Al pasar el dedo por la pantalla con TalkBack, cada control se encuentra donde se ve. Para eso hay una **capa de sombras** (`Sombra.qml`): Qt calcula mal el rectángulo de accesibilidad de los elementos girados (toma la esquina 0,0 ya girada y le suma el tamaño sin girar), y en Hegel las listas están giradas 180° y toda la app gira 90° con la pantalla horizontal. Las sombras son copias invisibles y sin girar de cada control, ubicadas justo encima de lo que se ve y con el nombre y las acciones para TalkBack; los controles reales quedan ignorados por TalkBack.

Las tarjetas de las listas se ignoran para TalkBack: cada lista es un solo control. El tiempo se anuncia por minutos para que TalkBack no lo relea cada segundo. Cuando se abre Herramientas, lo de abajo queda oculto para TalkBack.

### Teclado
Espacio: pausa/reproduce · Flechas izquierda/derecha: ±30 s · Flechas arriba/abajo: volumen · RePág/AvPág: audio anterior/siguiente · Ctrl+flechas: marcador anterior/siguiente · I: dónde estoy · E: modo exploración · Esc: salir.

## Archivos
- `main.qml`: reproductor, voz y propiedades de accesibilidad.
- `Sombra.qml`: copia invisible y sin girar de un control, para que TalkBack lo encuentre al pasar el dedo.
- `Exploracion.qml`: capa del modo exploración (para que un elemento lo encuentre, se le pone `property string voz` y, si corresponde, `function activar()`, `subir()` y `bajar()`).
- `Marcadores.qml`: lista de audios y marcadores.
