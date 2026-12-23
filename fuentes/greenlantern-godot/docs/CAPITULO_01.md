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
  La intro en **Ferris Aircraft** (revisión GL2) solo muestra personal de tierra genérico,
  sin nombre, sin rasgos y sin diálogo.
- **Final:** transformación con el juramento tradicional en español, primer vuelo y salida
  de la Tierra **rumbo a Oa, sin llegar**. El Capítulo 2 empieza con la llegada a Oa
  (entrenamiento, Sinestro). En el Capítulo 1 no aparecen Sinestro, los Guardianes ni Kilowog.

## 3. Contradicciones detectadas (avisadas, sin improvisar)
- El GDD resume el Capítulo 2 como «descubrimiento de los primeros poderes y viaje/llegada
  a Oa». Por decisión del autor, los primeros poderes (puño, escudo, vuelo, propulsor) y la
  salida de la Tierra pasan al Capítulo 1; el Capítulo 2 empieza con la llegada a Oa.
  Conviene actualizar la tabla de capítulos del GDD.

## 4. Decisiones menores tomadas en el desarrollo (revisables)
- Indicativo del caza de pruebas: **«Prototipo 7»**, de Ferris Aircraft (revisión GL2).
- Texto del juramento (revisión GL2, del autor):
  «En el día más brillante, en la noche más oscura, ningún mal escapará de mi vista.
  Que aquellos que adoran el poder del mal, teman mi poder: ¡la luz de Green Lantern!»
- Forma de los miedos: sombras humanoides genéricas (sin rostro de nadie concreto). Qué miedo
  personal representa cada una queda **pendiente** para el autor.
- El anillo habla con frases cortas de sistema («Portador designado: Hal Jordan»).

## 5. Fases
| Fase | Tipo | Qué enseña / qué pasa |
| :--- | :--- | :--- |
| `intro` | Cinemática | Ferris Aircraft, 2007 (rótulo): la cámara recorre la base desde el caza hasta Hal, que sale del hangar 1. El jugador lo lleva por la plataforma (motor, pizarra y camión de bomberos, opcionales y sin puntos) hasta la escalerilla del Prototipo 7 y sube con Interactuar (peldaño a peldaño, entra en la cabina); después comprueba sistemas con la torre (arrogante y desafiante) y despega. Se salta con Pausa. |
| `prologo` | Vuelo guiado en el caza (atardecer) | Altura y tonel. Más rápido y exigente (revisión GL3): balizas que alternan muy alto y muy bajo, rachas de viento y rocas del cañón que chocan con la altura de crucero (sin tocar nada, el caza cae; si cae en el cañón, reaparece al inicio del descenso). Balizas de prueba, la estela verde cruza el cielo, Hal desobedece a la torre, fallan los instrumentos y desciende por el cañón esquivando rocas. El caza cae a la vista (descenso con humo, impacto, derrape y parada en el lago seco) mientras anochece; Hal abre la cabina y baja, sin fundido. |
| `desierto` | A pie, de noche, sin anillo | Caminar y rodar. Tres puntos de interés opcionales (rastro, fragmento, brillo) y descargas de energía avisadas que se esquivan. |
| `abin` | Cinemática | Abin Sur, Green Lantern del Sector 2814, pregunta a Hal «¿tienes miedo?» y muere a su lado (la cámara se acerca en tres planos, baja la música y Hal se arrodilla). El anillo se suelta de su mano y busca a Hal, que no entiende y retrocede; lo alcanza, lo declara digno, se coloca en su dedo y se activa. Anuncia la transformación y, antes, la prueba. |
| `prueba` | Oleadas | 1: PUÑO contra sombras. 2: MARTILLO (golpe pesado) contra la sombra pesada con guardia. 3: ESCUDO contra lanzadoras (reflejo). 4: VUELO, oleada mixta. |
| `jefe` | Jefe | GRAN SOMBRA: zarpazo de área, ráfaga de 3 proyectiles, invoca sombras a mitad de vida. |
| `juramento` | Cinemática | El anillo lo declara digno y completa la transformación: el traje se forma desde el guante del anillo (brazos, pecho, piernas, antifaz) mientras Hal pronuncia el juramento y la cámara se aleja despacio desde un primer plano. Solo se suma el PROPULSOR; el resto de construcciones llega en Oa. |
| `vuelo` | Vuelo libre | Anillos de luz y dos rocas que cortan el paso (MARTILLO o PROPULSOR). |
| `ascenso` | Vuelo guiado | El cielo nocturno da paso al espacio y la Tierra queda atrás (abajo a la izquierda) y se aleja. «Rumbo fijado: Oa». Cartel de fin y resultados. |

Puntos de control: cada fase (y cada paso de la prueba) reaparece en su sitio al caer.
Evaluación: Combate, Construcciones, Exploración (puntos de interés), Vuelo (anillos) y
Objetivos (caídas y tiempo). Al terminar se guarda `cap1_done` y se desbloquea el
expediente de Abin Sur en el Archivo.

## 6. Piezas nuevas
- `levels/cap01_aerodromo.gd` (el aeródromo: `Escena.montar`/`desmontar`, planos de profundidad, `Horno` para fijar en
  textura lo que no cambia, `Objeto` y `Personal` en el mundo, `choca` para lo macizo) y `tecnico_rig.gd` (personal de
  tierra sin rasgos). Shaders `asfalto` (suelo húmedo) y `cono_luz`; los dos se omiten en el perfil Bajo. Arte
  pendiente: `docs/ENCARGOS_CAP1_AERODROMO.md`.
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
- Qué miedo concreto de Hal representa cada sombra.
- Sonido propio para la estela, la nave caída y el juramento (ahora reutiliza efectos).

## 8. Pruebas
```
Godot_console.exe --path . res://pruebas/Runner.tscn -- escena=cap1 guion=capitulo shots=DIR
Godot_console.exe --path . res://pruebas/Runner.tscn -- escena=cap1 guion=prologo shots=DIR
Godot_console.exe --path . res://pruebas/Runner.tscn -- escena=cap1 guion=fase fase=jefe shots=DIR
```
`guion=intro` y `guion=juramento` recorren esas cinemáticas sin saltar.
En `guion=intro` el ejecutor camina hasta el caza (`call:ir_caza`) y sube (`call:embarcar`).
`guion=aerodromo` captura la base por tramos.
`fase=` acepta prologo, desierto, abin, prueba, jefe, juramento, vuelo, ascenso
(`saltar=0` para no saltar la cinemática, `dur=N` segundos).
