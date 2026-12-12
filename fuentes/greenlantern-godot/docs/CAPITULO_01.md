# CAPÍTULO 1 · EL ÚLTIMO VUELO

Escena `scenes/Cap01.tscn`, script `scripts/levels/cap01.gd` (hereda de `LevelBase`).
Misión `cap1`. Se juega desde Campaña → Capítulo 1.

## 1. Función narrativa (GDD)
«Accidente de Abin Sur y elección de Hal Jordan como portador del anillo»
(`01_NARRATIVA_Y_CAPITULOS.md`). Año 2007, la Tierra.

## 2. Decisiones confirmadas por el autor
- **Combate = «la prueba del anillo».** Antes de aceptar a Hal, el anillo lo pone a prueba
  en el lugar del impacto con proyecciones de energía de sus miedos (sombras de luz ámbar).
  No hay testigos: la humanidad sigue sin saber nada.
- **No se revela quién hirió a Abin Sur.** Solo dice que le tendieron una emboscada en el espacio.
- **Personajes terrestres:** solo Hal Jordan y voces genéricas de la torre de control.
  Ni Carol Ferris ni Tom Kalmaku, ni otros secundarios ni relaciones nuevas.
- **Final:** transformación con el juramento tradicional en español, primer vuelo y salida
  de la Tierra **rumbo a Oa, sin llegar**. El Capítulo 2 empieza con la llegada a Oa
  (entrenamiento, Sinestro). En el Capítulo 1 no aparecen Sinestro, los Guardianes ni Kilowog.

## 3. Contradicciones detectadas (avisadas, sin improvisar)
- El GDD resume el Capítulo 2 como «descubrimiento de los primeros poderes y viaje/llegada
  a Oa». Por decisión del autor, los primeros poderes (puño, escudo, vuelo, propulsor) y la
  salida de la Tierra pasan al Capítulo 1; el Capítulo 2 empieza con la llegada a Oa.
  Conviene actualizar la tabla de capítulos del GDD.

## 4. Decisiones menores tomadas en el desarrollo (revisables)
- Indicativo del caza de pruebas: **«Prototipo 7»** (sin empresa ni personas con nombre).
- Texto del juramento usado (traducción española habitual):
  «En el día más brillante, en la noche más oscura, ningún mal escapará a mi vista.
  Que aquellos que adoran el poder del mal teman mi poder... ¡la luz de Linterna Verde!»
- Forma de los miedos: sombras humanoides genéricas (sin rostro de nadie concreto). Qué miedo
  personal representa cada una queda **pendiente** para el autor.
- El anillo habla con frases cortas de sistema («Portador designado: Hal Jordan»).

## 5. Fases
| Fase | Tipo | Qué enseña / qué pasa |
| :--- | :--- | :--- |
| `prologo` | Vuelo guiado en el caza (atardecer) | Altura y tonel. Balizas de prueba, la estela verde cruza el cielo, Hal desobedece a la torre, fallan los instrumentos y desciende por el cañón esquivando rocas. El caza cae a la vista (descenso con humo, impacto, derrape y parada en el lago seco) mientras anochece; Hal abre la cabina y baja, sin fundido. |
| `desierto` | A pie, de noche, sin anillo | Caminar y rodar. Tres puntos de interés opcionales (rastro, fragmento, brillo) y descargas de energía avisadas que se esquivan. |
| `abin` | Cinemática | Abin Sur, Green Lantern del Sector 2814, pregunta a Hal «¿tienes miedo?», le entrega el anillo y muere a su lado (la cámara se acerca en tres planos, baja la música y Hal se arrodilla). El anillo anuncia la prueba. |
| `prueba` | Oleadas | 1: PUÑO contra sombras. 2: MARTILLO (golpe pesado) contra la sombra pesada con guardia. 3: ESCUDO contra lanzadoras (reflejo). 4: VUELO, oleada mixta. |
| `jefe` | Jefe | GRAN SOMBRA: zarpazo de área, ráfaga de 3 proyectiles, invoca sombras a mitad de vida. |
| `juramento` | Cinemática | Transformación por etapas (traje verde) mientras Hal pronuncia el juramento. |
| `vuelo` | Vuelo libre | Anillos de luz y dos rocas que cortan el paso (MARTILLO o PROPULSOR). |
| `ascenso` | Vuelo guiado | El cielo nocturno da paso al espacio y la Tierra se aleja. «Rumbo fijado: Oa». Cartel de fin y resultados. |

Puntos de control: cada fase (y cada paso de la prueba) reaparece en su sitio al caer.
Evaluación: Combate, Construcciones, Exploración (puntos de interés), Vuelo (anillos) y
Objetivos (caídas y tiempo). Al terminar se guarda `cap1_done` y se desbloquea el
expediente de Abin Sur en el Archivo.

## 6. Piezas nuevas
- `jet.gd` (caza de pruebas que sigue a Hal en vuelo guiado, humo y averías).
- `abin_rig.gd` (Abin Sur: piel magenta, herida, brillo del anillo que se apaga con `life`).
- `shade_rig.gd` (sombras del miedo: `shade`, `caster`, `brute`, `boss`).
- `enemy.gd`: tipos `shade`, `shade_caster`, `shade_brute`, `shade_boss`; papel (`role`)
  separado del tipo; los enemigos esperan durante las cinemáticas.
- `prop.gd`: `poi`, `rock`, `wreck`, `boulder`, `debris`.
- `level_base.gd`: `tint_bg`, `strike_at` (golpe avisado), colisión de rocas en vuelo guiado.
- Arte: `herramientas/generar_arte_tierra.py` (cielos del atardecer y de noche, mesetas del
  desierto, la Tierra). Los cielos se generan sin costura para repetirse.

## 7. Pendiente
- **Retratos 2D** de los diálogos (Hal, Hal piloto, Abin Sur, Kilowog): se hacen fuera.
  Mientras faltan se ve un hueco «RETRATO PENDIENTE». Lista y medidas en `docs/RETRATOS.md`.
- Qué miedo concreto de Hal representa cada sombra.
- Sonido propio para la estela, la nave caída y el juramento (ahora reutiliza efectos).

## 8. Pruebas
```
Godot_console.exe --path . res://pruebas/Runner.tscn -- escena=cap1 guion=capitulo shots=DIR
Godot_console.exe --path . res://pruebas/Runner.tscn -- escena=cap1 guion=prologo shots=DIR
Godot_console.exe --path . res://pruebas/Runner.tscn -- escena=cap1 guion=fase fase=jefe shots=DIR
```
`fase=` acepta prologo, desierto, abin, prueba, jefe, juramento, vuelo, ascenso
(`saltar=0` para no saltar la cinemática, `dur=N` segundos).
