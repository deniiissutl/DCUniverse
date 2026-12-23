# PROYECTO: GREEN LANTERN (2012) — DCU NV, FASE 1

Diseño completo en `docs/` (copia de `juegos/greenlantern/MD/`). Este archivo resume
lo que hace falta para trabajar en el código.

## 1. ESTADO Y PUBLICACIÓN (IMPORTANTE)
- **Etapa de desarrollo.** Nada de Green Lantern se publica en Cloudflare.
- Pushear `main` del repo DCUniverse despliega el Hub en Cloudflare Workers, así que
  el trabajo de Green Lantern va **solo a una rama propia** (`desarrollo/greenlantern`),
  sin fusionarla en `main`. La ficha pública del Hub (`index.html`) sigue en
  «PRÓXIMAMENTE»; solo al abrir el Hub en local (localhost, `DCUNIVERSE.bat`) aparece
  una tarjeta para jugar la versión en desarrollo.
- Proyecto fan sin ánimo de lucro.

## 2. MOTOR
- Godot **4.7.2**, renderizador `gl_compatibility`, lienzo 1920x1080 (`canvas_items`, `expand`).
- Autoloads: `Game` (ajustes, progreso, dificultad, rendimiento, guardado en
  `user://greenlantern.cfg`), `Sfx` (sonido y música), `Controls` (mapa de entradas y
  mando táctil).
- Arte 2D vectorial generado con Python (`herramientas/generar_arte.py`) y personajes
  con esqueleto procedural (`scripts/rig_base.gd`). **Nunca Blender ni 3D.**
- Audio sintetizado: `herramientas/generar_audio.py` (numpy + ffmpeg para las músicas;
  `capas` regenera solo los placeholders de la banda sonora en `assets/musica/provisional/`).
- **Música modular** (`scripts/audio/`, diseño en `docs/BANDA_SONORA.md`): buses `Música`,
  `SFX`, `UI` y `Ambiente` (`BusesAudio`); gestor `DirectorMusical` (fundidos cruzados con
  Tweens, no reinicia el tema que suena, capas por intensidad con `AudioStreamSynchronized`,
  secciones con `AudioStreamInteractive`); datos en `MapaMusical` (tema → archivos y
  capítulo/fase → tema). API en `Sfx`: `music` (nombres antiguos), `tema`, `intensidad`,
  `seccion`, `capa`, `ambient`, `cue_fase` (lo llama `ChapterBase._start_phase`) y `amenaza`
  (lo llama `LevelBase` cada 0,5 s). Música definitiva: copiar los `.ogg` a
  `assets/musica/<tema>/<sección>_<capa>.ogg`, sin tocar código.

## 3. ARQUITECTURA
- Profundidad 2.5D: `Actor` (`scripts/actor.gd`) tiene `wx` (x), `wz` (fondo 0..260) y
  `alt` (altura). `LevelBase.fondo_min` acerca el tope del fondo cuando hay rejas o muros con relieve (se borra en `clear_stage`). Pantalla: `y = 700 + wz - alt`; escala y orden de dibujo por `wz`.
- `hal.gd`: vuelo libre (subir/bajar/flotar), vuelo guiado (`_guided`), esquiva,
  voluntad (recurso de las construcciones) y las 6 construcciones del prototipo:
  PUÑO, ESPADA, ESCUDO, CAÑÓN, PLATAFORMA, PROPULSOR (`construct_fx.gd` las dibuja; ranuras de
  arte `ConstructFx.ARTE` → `assets/art/constructos/<ranura>.png`, prompts en `docs/PROMPTS_CONSTRUCTOS.md`;
  escudo: ranura `escudo` (cúpula) en el suelo y `esfera` en vuelo, zona de bloqueo común en `Hal.zona_escudo`;
  la imagen generada se integra con `herramientas/constructos_png.py`; guion `constructos` del ejecutor;
  diseño de combate de cada constructo en `docs/DISENO_CONSTRUCTOS.md`).
- `enemy.gd` (infantería y pesado con escudo frontal), `drone.gd` (drones e
  interceptores), `coloso.gd` (jefe mecánico por componentes que se adapta a la
  construcción que más daño le hace), `prop.gd` (barrera, generador inhibidor, anillos,
  minas, cristales).
- `levels/level_base.gd` (`LevelBase`): sistemas comunes de las misiones (cámara, límites,
  oleadas, vuelo guiado, puntuación, reintentos, diálogos `say`/`lines`, `tint_bg`,
  `strike_at`). Cada misión lo hereda y define `_setup`, fases y `results_info`.
  Vuelo guiado: `begin_guided` ordena los eventos por tiempo; los aros se añaden como
  `spawn_ring.bind(altura)` (o `_speed_ring.bind`), no como lambda, para que el HUD
  cuente el total del tramo desde el inicio.
- Cambios de fase: `cambio_con_fundido(build)` monta la fase con la pantalla en negro (no
  `Game.flash_fade`, que enseña el corte). En `cap01.gd`, los tweens de cinemática que muevan a
  Hal, Abin, el anillo o el caza se crean con `_tween_escena()`: `_start_phase` los cierra al saltar.
  Tras un `await`, comprobar que la fase no ha cambiado. Borde difuso: `RigBase.mancha`; velo de rótulos: `UI.velo`.
- `cinematic.gd`: cinemáticas por pasos (line, wait, cam, cam_free, call, fade, letterbox, walk).
- `levels/sim.gd` (escena `Sim.tscn`): prueba técnica de Oa (intro → barrera → arena B →
  vuelo guiado → Coloso). Las misiones `vuelo` y `coloso` empiezan en su fase.
  Fuera de Campaña: solo se accede desde Desafíos.
- `levels/cap01.gd` (escena `Cap01.tscn`): Capítulo 1, ver `docs/CAPITULO_01.md`.
  Empieza con la fase `intro` (Ferris Aircraft, 2007: `levels/cap01_aerodromo.gd`, con `Horno` para fijar en textura
  los planos que no cambian, y `tecnico_rig.gd`, personal sin rasgos ni diálogo; arte pendiente en
  `docs/ENCARGOS_CAP1_AERODROMO.md`); el ejecutor y los
  tests la saltan con `Game.set_meta("gl_sin_intro", true)` salvo `guion=intro`.
- `levels/cap02.gd` (escena `Cap02.tscn`): Capítulo 2, ver `docs/CAPITULO_02.md`
  (Oa; `sinestro_boss.gd` es el duelo; `lantern_rig.gd` Sinestro/Kilowog/Linternas;
  `guardian_rig.gd` Guardianes).
- `levels/cap03.gd` … `cap08.gd` (escenas `Cap03.tscn` … `Cap08.tscn`): Capítulos 3 a 8,
  ver `docs/CAPITULOS_03_08.md`. Heredan de `levels/chapter_base.gd` (`ChapterBase`):
  fases `_ph_<nombre>`, objetivos `goal`/`goal_n`, civiles, estructuras, objetivos a
  proteger, aliados, Linternas a contener sin herir y cartela de fin. El menú los abre
  con el capítulo anterior completado (`title.gd`, `PLAYABLE`).
- **Sistemas modulares** (`scripts/sistemas/`, ver `docs/ARQUITECTURA_SISTEMAS.md`): estándar
  para el Capítulo 9 en adelante y para refactorizar tramos repetitivos. Prioridad 1:
  `Construcciones` (brecha, contención, ancla), `Vuelo` (circuito con maniobras),
  `Investigacion` (escáner por pulso y rastros), `Entorno` (puzles por construcción),
  `Captura` (desarme y captura), `Supervision` (NPC que vigila en vuelo y comenta),
  `Hub` (zonas recorribles con puertas y vida ambiental), `Rescate` (señal, nave, fragmentos),
  `Vigilancia` (infiltración: cámaras, sensores, drones y rondas; nació en el Capítulo 6) y
  `Viaje` (transición común entre planetas: `Viaje.despegar` y `Viaje.rumbo_a`).
  Expedientes coleccionables: `scripts/expedientes.gd` (menú, Archivo → Operaciones).
- **Estándar visual** (0.4.16, `docs/ESTANDAR_VISUAL.md`): `Ambiente` (perfil de luz por escena con `perfil_ambiente()`, lámparas con
  `luces(cx)`, borde con `suelo_desde()`), `CieloProfundo` (`Cosmos` + `OaLejos`) y luz de contorno en `RigBase` (`contra_on`). Un cambio de fase
  registra su tween con `Game.toma_telon`. `Cielo` es una clase interna del aeródromo: no usar ese nombre como `class_name`.
- **Soldado de Korugar** (0.4.17): `SoldierRig` por piezas (`assets/art/korugar_soldado/`, anclas en `scripts/piezas_soldado.gd`, las dos
  generadas por `herramientas/soldado_piezas.py`; `--previa salida.png` lo monta fuera del juego). Solo con `uniforme_korugar()`; el del
  simulador y los miedos siguen en vector. La Guardia, Dren y Orvak (`GuardiaSinestro.Rig`, 0.4.18) usan `assets/art/korugar_guardia/` y
  `herramientas/guardia_piezas.py`: variantes de Dren con `__dren` y de Orvak con `__orvak` (`general`, 0.4.19), lanza en `_agarre`, mazo en `_agarre_mazo`, `calor` enciende las rejillas
  y capa de malla en `_capa_piezas`. Linternas anónimos de Oa (0.4.24): `LinternaRig extends VecinoRig` (`assets/art/cuerpo/`, `herramientas/cuerpo_piezas.py`), nueve especies en `ESPECIES`; `npc("alien", x, z, mira, {"especie": "pez"})`, y `uniforme`/`postura` si cambian; los Linternas a contener del Capítulo 8 (`add_rival`) siguen en vector hasta que se rehaga. Operadores del centro de coordinación (0.4.25): `Operadores`, una hoja horneada de `LinternaRig` con `guion=reparto solo=operadores`; rehacerla si cambian sus piezas. Vecinos y civiles (0.4.23): `VecinoRig` (`assets/art/vecinos/`, `herramientas/vecinos_piezas.py`), seis personas en `GENTE` que se eligen con `dress(i)`; el juego tiñe piel, pelo, mangas y pantalón, y las siluetas del prólogo del Capítulo 5 siguen con `LanternRig` «civil». Clientes de los comedores y vecinos en las ventanas (0.4.26): `Comensales`, hoja horneada de `VecinoRig` con `guion=reparto solo=comensales` (también los detenidos de `Convoy`, Capítulo 7); rehacerla si cambian sus piezas. Pared de los desaparecidos (0.4.28): `herramientas/retratos_korugar.py` → `retratos.png`, 108 dibujos que parten de esas mismas cabezas. Drones de Korugar (0.4.20): `DronKorugar` (`assets/art/korugar_dron/`, `herramientas/dron_piezas.py`), con `Drone.uniforme_korugar()` y `Vigilancia.Dron`. Reglas de montaje para personajes nuevos: `docs/ESTANDAR_VISUAL.md`, «Cómo se arma un cuerpo».
- Capítulo 6 (0.4.12): decorado en `levels/cap06_decorado.gd`, jefe `comandante_boss.gd`, guardia
  `guardia_sinestro.gd`; soldados de Korugar con `SoldierRig.uniforme_korugar()` (acero y carmín, nada
  amarillo). Encargos de arte: `docs/ENCARGOS_CAP6.md`. Sistemas nacidos aquí: `Impulso` (columnas de la
  huida), `Aliado` (Katma pelea) y `Escuadra` + `SoldadoKorugar` (maniobras). El duelo es solo de Hal: `docs/JEFE_DREN.md`.
- Capítulo 7 (0.4.13): rehecho en Korugar, `docs/CAPITULOS_03_08.md`. Comparte base con el 6 (`levels/korugar_base.gd`:
  calles, soldados, Katma, fundidos). Jefe: `general_boss.gd` (`docs/JEFE_GENERAL.md`). Arte pendiente: `docs/ENCARGOS_CAP7.md`.
- Ratón: los clics de ataque los lee `Hal._unhandled_input` (no están en el mapa de
  entradas); un clic sobre la interfaz no ataca.
- Rigs: `hal_rig.gd` (con el traje puesto dibuja las piezas PNG de `assets/art/hal/`, anclas en
  `HalRig.PIEZAS`, brazo izquierdo `*_l` sin anillo, halo `shaders/halo_piezas.gdshader`, cabeza
  `head__<expresion>.png`; sin PNG vuelve al vector; sin traje, Hal usa las piezas del mono de piloto `assets/art/hal_piloto/` (`HalRig.ROPA`) y Abin Sur las de `assets/art/abin_sur/`, los dos con los huesos y el despiece de Hal (`cuerpo_clasico`, escenas `montaje_<p>_clasico.tscn`); `piezas = false` en los looks de `lantern_rig.gd` sin piezas;
  piezas por personaje con `carpeta` + `anclas_propias` (lo que falta sale de Hal): Sinestro usa
  `assets/art/sinestro/head.png` y el cuerpo de Hal, `herramientas/sinestro_piezas.py`,
  prompts en `docs/PROMPTS_SINESTRO.md`; en el perfil Bajo el halo son auras PNG por pieza,
  `<pieza>__halo.png`, alineadas con `herramientas/halo_piezas.py`); el resto del reparto del Cuerpo (Tomar-Re, Salaak, Kilowog, Arisia, Katma, Ch'p, G'nort) se monta igual con `herramientas/lanterns_piezas.py` → `assets/art/<look>/` y `scripts/piezas_lanterns.gd` (anclas generadas; retoques de una pose común por personaje en `LanternRig.POSE_PROPIA`, prompts en `docs/PROMPTS_LANTERNS.md`; uniones de Arisia, Katma y Ch'p pulidas con máscaras e inpainting de OpenCV; `herramientas/validar_piezas.py` valida pivotes, alfa y uniones antes de exportar; montaje a mano en el editor con `herramientas/montaje_piezas.py crear|leer <p>` → `herramientas/montaje/montaje_<p>.tscn` y `origen/<p>/<p>_montaje.json`, que manda sobre anclas, huesos y `PiezasLanterns.MONTAJE`, piezas nuevas sueltas con `SUSTITUIR`/`NODOS`; Ch'p, Kilowog, Arisia y G'nort ya van así; lo montado a mano solo encaja de pie: `LanternRig.ARTICULA` da su codo, rodilla y tobillo de verdad para que las piezas no se separen al moverse (Kilowog, 0.4.21; G'nort, solo piernas, 0.4.22), con piezas `__flex` de `herramientas/articula_piezas.py`; `DIFUMINAR` funde el borde de abajo de una pieza con la de debajo); los Guardianes son una figura PNG de frente (`assets/art/guardianes/`, `herramientas/guardianes_png.py`, que también hace sus retratos); `guion=reparto` del ejecutor los captura en fila; `soldier_rig.gd`, `abin_rig.gd` (Abin Sur), `shade_rig.gd` (miedos);
  `jet.gd` es el caza de pruebas del prólogo.
- Interfaz: `hud.gd`, `pause.gd`, `results.gd` (estilos en `ui.gd`) y el menú principal
  `title.gd` + `scenes/Title.tscn`, hecho con el kit **`universo_ui/`** (estándar de menús
  del universo, reutilizable en Batman y futuros juegos; ver `universo_ui/README.md`).
  Identidad del proyecto en `ui/estilo.tres` (acento #2fbf71). Interfaz visual con el
  mínimo texto posible.
  HUD: barras de salud y voluntad arriba a la izquierda sin retrato (icono del anillo en
  `assets/ui/hud/icono_anillo.png`), radio abajo a la izquierda, selector compacto
  centrado abajo (iconos PNG en `assets/ui/constructos/icono_<ranura>.png`, con respaldo
  vectorial), pistas arriba al centro. Estela de vuelo de los Linternas:
  `estela_linterna.gd` (`EstelaLinterna`, la usa `ChapterBase.lead_flight`; solo se ve
  dentro de la zona de vuelo, `zona`: el tramo de vuelo guiado y su frenada). Encargos de arte pendientes
  para Gemini: `docs/gemini_assets_cap4.md` y `docs/ENCARGOS_FLASHBACK_CAP5.md` (prólogo del Capítulo 5).

## 4. CANON (no romper)
- Hal Jordan no vuelve físicamente a la Tierra durante la campaña.
- Arisia Rrab no está en Oa en 2007. John Stewart no aparece.
- Sinestro empieza como mentor respetado; los Weaponers de Qward le hacen el anillo
  amarillo por un pacto interesado; solo Sinestro usa el anillo amarillo; sigue
  encarcelado y no se libera en el modo libre.
- Katma Tui ayuda, pero no gobierna Korugar.

## 5. PRUEBAS
- Ejecutor: `pruebas/Runner.tscn`.
  `Godot_console.exe --path . res://pruebas/Runner.tscn -- guion=combate shots=DIR`
  Guiones: `combate`, `fases`, `titulo` (con `escena=title`), `tactil` (con `touch=1`);
  Capítulo 1 con `escena=cap1`: `intro`, `aerodromo` (la base por tramos), `juramento`, `capitulo`, `prologo`, `fase fase=NOMBRE`.
  Capítulo 2 con `escena=cap2`: `capitulo2`, `fase fase=NOMBRE`.
  Capítulos 3–8 con `escena=capN`: `recorrido dur=180` (avanza solo hasta el final), `fase fase=NOMBRE`; `escena=cap4 guion=aterrizaje` captura la llegada a la estación, `guion=entreno_kilowog` a Kilowog en su puesto y `guion=constructos_sinestro` las construcciones de Sinestro.
  Opciones: `mision=sim|vuelo|coloso`, `dif=0..4`. Con `--headless` solo comprueba errores.
  Shaders (con ventana; en headless no se compilan): `escena=cap1 guion=visual fase=jefe shots=DIR`.
- Tests de lógica: `Godot_console.exe --headless --path . res://pruebas/Tests.tscn`
  (`-- solo=cap4_llegada,kilowog_reposo` ejecuta solo esas)
  → «TESTS OK n» y código 0; cualquier `SCRIPT ERROR` durante la batería cuenta como fallo.
- Shaders en `shaders/` (`centelleo`, `atmosfera`, `transicion`, `halo_piezas`, `lejania` para personajes de fondo…): solo `canvas_item`, sin
  leer la pantalla; los costosos se omiten con `Game.perf() >= 2`.
- PNG del menú en `assets/ui/` con respaldo dibujado. Lista: `docs/IMAGENES_MENU.md`.
- Hoja de poses de Hal (`SpriteFrames`): `guion=hoja_hal` (con ventana) → `assets/art/hal_hoja/`.
- Más guiones del ejecutor: `prologo_fotos`, `bajada` (caída del caza y salida de Hal), `abin`, `poses`, `derrota fase=prueba|jefe`
  (con `escena=cap1`), `menu` y `raton` (con `escena=title`; `menu` navega con eventos
  `ui_*` reales como un mando). `--resolution 1200x1000` prueba otras
  proporciones de ventana.
- Sin Ctrl en el mapa de teclas (Ctrl+W cierra la pestaña del navegador).
- Controles: mismo esquema que Batman (`autoload/Controls.gd`, `label_for(acción)` da el
  nombre de la tecla o botón según el dispositivo en uso).
- Paridad PC/móvil: cada cambio de control se prueba con teclado, mando y táctil.
  Perfiles de rendimiento para equipos modestos (llvmpipe → Bajo).

## 6. EXPORTACIÓN WEB
- Preset `Web` (sin soporte de hilos), plantilla propia `web/shell.html`, salida en
  `../../juegos/greenlantern/index.html`:
  `Godot_console.exe --headless --path . --export-release Web ../../juegos/greenlantern/index.html`
- Pantalla de carga: splash de DC y carga con imagen; solo imágenes de `juegos/greenlantern/carga/`
  (`herramientas/carga_web.py`), sin SVG ni gráficos por código.
- Probar en local con el servidor `universe-local` (`.claude/launch.json` de UNIVERSE).
- Versión en `project.godot` (`application/config/version`), leída con `Game.version()`;
  si cambia, actualizar también el texto de `web/shell.html` y `CHANGELOG.md`.

## 7. VERSIONES (MAYOR.MENOR.PARCHE)
Cada cambio publicado lleva su versión, su entrada en `CHANGELOG.md` y su exportación web.
- **0.x.y = desarrollo.** Mientras empiece por 0, el juego no se publica en Cloudflare.
- **PARCHE (0.3.29 → 0.3.30):** arreglos y retoques: un personaje, unas poses, el HUD,
  un efecto, textos, rendimiento. Es lo normal en cada cambio.
- **MENOR (0.3.x → 0.4.0, el parche vuelve a 0):** un hito que cambia lo que se puede
  jugar: un capítulo nuevo jugable de principio a fin, un sistema grande nuevo o el
  reparto completo terminado. Se decide con el usuario antes de subirla.
  - Cada capítulo que el usuario dé por finalizado sube el MENOR: 0.5.0 al cerrar el 5,
    0.6.0 el 6, 0.7.0 el 7 y 0.8.0 el 8.
- **MAYOR (0.x → 1.0.0):** campaña completa y revisada, lista para salir de desarrollo:
  la ficha del Hub deja de estar en «PRÓXIMAMENTE» y se publica. Después, 1.x.0 para
  contenido nuevo (capítulos, modo libre) y 1.0.x para arreglos.
- **Capítulos finalizados: 1, 2, 3 y 4** (decisión del usuario, 2026-12-22; hito de la 0.4.0).
  Lo que se toque en ellos desde ahora es arreglo o retoque: PARCHE. Siguen abiertos del 5 al 8.
- Historial: 0.1.0 prueba técnica · 0.2.0 Capítulo 1 · 0.3.0 revisión del Capítulo 1 y
  menú principal · 0.3.x parches · 0.4.0 capítulos 1 a 4 finalizados.
