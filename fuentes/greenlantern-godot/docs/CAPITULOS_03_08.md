# Capítulos 3 a 8 — implementación

Diseño de origen: `Instrucciones/cap3.md` … `cap8.md` (raíz del repo UNIVERSE).
Cada capítulo es una escena `scenes/CapNN.tscn` con su script `scripts/levels/capNN.gd`,
que hereda de **`ChapterBase`** (`scripts/levels/chapter_base.gd`, sobre `LevelBase`).

## ChapterBase (sistemas comunes)
- **Fases**: `phases()` lista el orden; cada fase es `_ph_<nombre>()` y su tick opcional
  `_tk_<nombre>(delta)`. `next_phase()`, `goal(texto, check, then)` y
  `goal_n(texto, contador, total, then)` (texto «(n/total)» en vivo).
- **Escenario**: `stage(cielo, x1, hx, hz)` con cielos `space`, `korugar_space`, `hull`
  (casco exterior: estrellas y suelo metálico), `inside`, `korugar`, `oa`, `dusk`, `night`.
  Decorados: `StationInterior`, `KorugarCity`, `Archive`, `oa_decor`, `C2.Chamber`.
- **Personajes**: `npc`, `npc_fly`, `guardians_row`; looks nuevos en `lantern_rig.gd`
  (`tomar_re`, `chp`, `arisia`, `katma`, `salaak`, `gnort`, `civil`).
- **Exploración y charla**: `talk_poi`, `look_poi`, `hub_require`, `talked_count`.
- **Rescate**: `add_civ` (atrapado → espera → sigue a Hal → a salvo al cruzar `safe_x`),
  `add_strut` (estructura que hay que sostener con voluntad antes de que caiga).
- **Protección**: `add_ward` (nave, motores, grupo, edificio) pierde vida con enemigos cerca;
  `shield` lo reduce. Si cae, se reintenta la fase.
- **Aliados**: `ally_fight(npc)` dispara al enemigo más cercano.
- **Enemigos reales**: `spawn_real(oleada, tinte)` (sin interferencia de simulación).
- **Contención no letal**: `add_rival` (Linterna que se contiene en una burbuja; un golpe
  fuerte a uno debilitado suma `harsh_hits`).
- **Voluntad**: `hal.cost_mul` y `hal.regen_mul` (escasez de energía), `battery_poi`.
- **Transiciones**: `leave(estilo, rótulo)` cierra una sección en escena (`walk`: Hal y sus
  acompañantes salen andando; `fly`: despegan; `pan`: la cámara se desliza) y enlaza con
  `blackout(build, rótulo)`: fundido lento, rótulo de lugar y vuelta. Sin cortes en seco.
- **Vida por sección**: cada fase empieza con `hal.heal_full()`.
- **Acompañantes**: `companion(npc, distancia)` camina o vuela junto a Hal; `react_at(x, quién,
  texto, npc)` hace que comente y señale al pasar; `lead_flight(npc)` le pone por delante en el
  vuelo guiado, pasando antes por los aros, con estela (`Streak`).
- **Gestos**: `npc_act(npc, "hold"|"push"|"point")`; `hold_construct(npc, "pillar"|"bubble"|"pry")`
  sostiene una construcción con esfuerzo (temblor, inclinación, luz desde las manos, `HoldFx`;
  `prof` = profundidad de lo que sujeta, para el orden de dibujo);
  `release_hold`. `scan_zone` (quedarse dentro para escanear, `ScanZone`).
- **Decorados nuevos**: `StationHull` (estación exterior con parallax), `HullDeck` (cubierta con
  compuerta), `RingDark` (oscuridad con la luz del anillo).
- **Civiles**: personajes con ropa y piel variadas (`LanternRig.dress`); los grupos a proteger
  (`add_ward(..., "group")`) son cuatro civiles que se agachan si hay amenazas; con `"recruits"`,
  tres reclutas del Cuerpo.
- **Final**: `_end_chapter()` marca `capN_done`, desbloquea expedientes (`files_seen`),
  muestra la cartela de fin y la evaluación (Combate, Construcciones, Exploración,
  Rescate, Objetivos).

## Capítulos
| Cap. | Título | Fases |
| --- | --- | --- |
| 3 | Bienvenido a Oa (2007) | jornada, historia, rescate, sinestro, sectores, bateria, guardianes, conjunta, companeros, visita, final |
| 4 | El maestro y el alumno (2007) | entreno, mision, llegada, interior, evacuacion, combate, cooperacion, despues, regreso, ultima |
| 5 | El guardián del sector (2012) | prologo, patrulla, oa_plataforma, oa_camara, oa_archivo, oa_laboratorios, oa_entreno, sinestro, localizar, fragmentos, estabilizar, pasajeros, causa, aviso, destino (+ `side_<id>`) |
| 6 | El mundo de Sinestro (2012) | anomalia, llegada, central, residencial, industrial, comunicaciones, restringido, archivo, palacio, huida, persecucion, final |
| 7 | Orden absoluto (2012) | audiencia, hub, archivos, respuesta, alcanzar, proteger, motores, inhabilitar, patrulla, evacuar, juicio, problema, final |
| 8 | La caída del orden (2012) | orden, division, vigilancia, plataforma, transportes, defensas, heridos, zonas, ruta, prisioneros, golpe, caida |

Mecánicas propias:
- **Cap. 3**: el Gran Archivo de Oa (`Library`): biblioteca monumental con pasillos en
  perspectiva, rosetones y estatuas; la archivera recorre seis paradas y en cada una se
  proyecta un recuerdo (`MemoryHolo`: fundadores, centinelas, forja, Batería, sectores,
  muro del legado) y hay tres cristales de consulta libre. Centro de coordinación (`CoordCenter`): sala de
  operaciones a varias alturas con ventanal, galerías de operadores, tableros de actividad
  y un mapa holográfico de sectores que manda haces de datos a las cuatro consolas. Kilowog supervisa volando
  (`watch_over`) en todo el simulador y en la estación, sin aterrizar entre secciones. Entrenamientos sin repetir: Kilowog, sostener / puente con PLATAFORMA
  sobre un abismo / contención de un núcleo (`Core`) con ESCUDO mantenido; Sinestro,
  multitarea con anclajes (`Anchor`) / desvío de orbes contra un transporte civil (`Pod`,
  sprite `assets/art/capsula_civil.png` generado con SpriteCook; ESCUDO o CAÑÓN) / anclaje
  de restos con el GANCHO antes de la grieta (`Rift`): derivan deprisa y perder tres
  reinicia el ejercicio. Prueba conjunta: vuelo en solitario por tramos (aros en ola,
  ámbar/azul con →/← para acelerar o frenar, eslalon de asteroides, drones, pasillo de
  minas, aproximación) y, al llegar, Kilowog y Sinestro reciben a Hal con diálogo. Escasez
  de energía con batería. Pruebas: `fase=puente|nucleo|desvio|anclaje|parada`,
  `guion=conjunta`.
- **Cap. 4**: prueba de ingenio en tres estaciones (parar cargas con el escudo, blancos
  aéreos, romper la guardia); Sinestro viene a buscar a Hal, le explica la misión andando y
  despegan juntos; vuelo tras Sinestro hasta la estación; escaneo del casco; interior a
  oscuras con relés que se cargan con construcciones (`Relay`); convoy de supervivientes
  bajo escombros que se paran con el escudo (`FallBlock`) mientras Sinestro sostiene la
  sección; explosión que Sinestro encierra en una burbuja; compuerta cooperativa
  (`CoopGate`) que se entreabre con la cuña de Sinestro.
- **Cap. 5**: decorados propios en `levels/cap05_decorado.gd`. Prólogo de estampas (`Hitos`);
  vuelo de crucero (`hal.veterano`, `hal.crucero`); Oa recorrible con `Hub`: cinco zonas en
  anillo (`ANILLO`), dos actos (`_acto` 0 antes de la reunión, 1 tras el rescate) y diálogos
  `<personaje>_<acto>` (con «b», las visitas siguientes); rescate de la Aurora con `Rescate`,
  `Entorno`, `Construcciones` e `Investigacion`; 7 historias opcionales en `progress.cap5_side`
  y 6 expedientes en `progress.expedientes` (`scripts/expedientes.gd`; el menú los enseña en
  Archivo → Operaciones; `escena=title guion=operaciones`). Pruebas: `fase=acto1|reunion|side_<id>`; `cada=S saltar=0` captura
  una cinemática cada S segundos.
- **Cap. 6**: infiltración con cámaras (`VisionCam`, se desactivan por detrás; si te ven,
  vuelves al principio de la sección); palacio (`Palace`); huida y persecución en vuelo guiado.
- **Cap. 7**: rescate en 5 pasos con escudo sobre los motores y patrulla de Linternas en
  contención no letal; el juicio cambia una línea según `harsh_hits`.
- **Cap. 8**: daño colateral en la ciudad (peleas en zona habitada); defensas orbitales que
  bombardean; desvío de disparos junto al edificio de los prisioneros (Kilowog acude).

## Pendiente
- Retratos PNG de Tomar-Re, Ch'p, Arisia, Katma Tui, Salaak y G'nort hechos (ilustración externa, con `herramientas/retrato_recorte.py` y `retrato_fotogramas.py`).
- Capítulos 9 a 12.

## Pruebas
- Recorrido automático: `escena=capN guion=recorrido dur=180` (headless: solo errores).
- Una fase: `escena=capN guion=fase fase=NOMBRE shots=DIR`.
- `Tests.tscn`: todas las fases de los capítulos 3–8 y la contención no letal.
