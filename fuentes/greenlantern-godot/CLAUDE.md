# PROYECTO: GREEN LANTERN (2012) — DCU NV, FASE 1

Diseño completo en `docs/` (copia de `juegos/greenlantern/MD/`). Este archivo resume
lo que hace falta para trabajar en el código.

## 1. ESTADO Y PUBLICACIÓN (IMPORTANTE)
- **Etapa de desarrollo.** Nada de Green Lantern se publica en Cloudflare.
- Pushear `main` del repo DCUniverse despliega el Hub en Cloudflare Workers, así que
  el trabajo de Green Lantern va **solo a una rama propia** (`desarrollo/greenlantern`),
  sin fusionarla en `main` y sin tocar la ficha del Hub (`index.html`, sigue en
  «PRÓXIMAMENTE») hasta que el autor lo decida.
- Proyecto fan sin ánimo de lucro.

## 2. MOTOR
- Godot **4.7.2**, renderizador `gl_compatibility`, lienzo 1920x1080 (`canvas_items`, `expand`).
- Autoloads: `Game` (ajustes, progreso, dificultad, rendimiento, guardado en
  `user://greenlantern.cfg`), `Sfx` (sonido y música), `Controls` (mapa de entradas y
  mando táctil).
- Arte 2D vectorial generado con Python (`herramientas/generar_arte.py`) y personajes
  con esqueleto procedural (`scripts/rig_base.gd`). **Nunca Blender ni 3D.**
- Audio sintetizado: `herramientas/generar_audio.py` (numpy + ffmpeg para las músicas).

## 3. ARQUITECTURA
- Profundidad 2.5D: `Actor` (`scripts/actor.gd`) tiene `wx` (x), `wz` (fondo 0..260) y
  `alt` (altura). Pantalla: `y = 700 + wz - alt`; escala y orden de dibujo por `wz`.
- `hal.gd`: vuelo libre (subir/bajar/flotar), vuelo guiado (`_guided`), esquiva,
  voluntad (recurso de las construcciones) y las 6 construcciones del prototipo:
  PUÑO, ESPADA, ESCUDO, CAÑÓN, PLATAFORMA, PROPULSOR (`construct_fx.gd` las dibuja).
- `enemy.gd` (infantería y pesado con escudo frontal), `drone.gd` (drones e
  interceptores), `coloso.gd` (jefe mecánico por componentes que se adapta a la
  construcción que más daño le hace), `prop.gd` (barrera, generador inhibidor, anillos,
  minas, cristales).
- `level.gd` (escena `Sim.tscn`): fases intro → barrera → arena B → vuelo guiado →
  Coloso → resultados. Las misiones `vuelo` y `coloso` empiezan en su fase.
- Interfaz: `hud.gd`, `pause.gd`, `results.gd`, `title.gd`, estilos en `ui.gd`.
  Interfaz visual con el mínimo texto posible.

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
  Guiones: `combate`, `fases`, `titulo` (con `escena=title`), `tactil` (con `touch=1`).
  Opciones: `mision=sim|vuelo|coloso`, `dif=0..4`. Con `--headless` solo comprueba errores.
- Paridad PC/móvil: cada cambio de control se prueba con teclado, mando y táctil.
  Perfiles de rendimiento para equipos modestos (llvmpipe → Bajo).

## 6. EXPORTACIÓN WEB
- Preset `Web` (sin soporte de hilos), plantilla propia `web/shell.html`, salida en
  `../../juegos/greenlantern/index.html`:
  `Godot_console.exe --headless --path . --export-release Web ../../juegos/greenlantern/index.html`
- Probar en local con el servidor `universe-local` (`.claude/launch.json` de UNIVERSE).
- Versión en `project.godot` (`application/config/version`), leída con `Game.version()`;
  si cambia, actualizar también el texto de `web/shell.html` y `CHANGELOG.md`.
