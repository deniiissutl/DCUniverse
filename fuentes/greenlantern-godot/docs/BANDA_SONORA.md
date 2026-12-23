# Banda sonora — Green Lantern (2012)

Dirección musical de la campaña y su encaje técnico en Godot. La lógica vive en
`scripts/audio/` (ver §6); los datos (tema → archivos, capítulo/fase → tema) en
`scripts/audio/mapa_musical.gd`. Mientras no haya música definitiva suenan placeholders
sintetizados por `herramientas/generar_audio.py capas`.

---

## 1. Dirección musical

**Una sola idea temática para toda la campaña: el motivo del anillo.** Una quinta
ascendente que vuelve a la octava (raíz → quinta → octava, en negras y blanca). Es una
llamada, no una melodía cerrada: cabe en tres segundos, se puede tocar con una trompa, un
sintetizador o una celesta, y sobrevive a cualquier tempo. Todos los temas lo usan, pero
cada época le cambia la ropa:

| Época / lugar | Capítulos | Color | Armonía | Paleta |
| --- | --- | --- | --- | --- |
| **Llegada y asombro** — Tierra y Oa, 2007 | 1–4 | Luminoso, amplio, con algo de vértigo | Modo lidio y mayor (Fa, La m, Si♭, Do); acordes abiertos, pedales largas | Cuerdas en divisi, coro sin texto («ah», «oo»), celesta, arpa, trompas lejanas, pads cálidos |
| **Camaradería y expansión del Cuerpo** — 2012 | 5 | Heroico, con pulso, de equipo | Mayor con préstamos de menor (Si♭, Fa, Do, Re m / Sol m, Mi♭) | Metales en unísono, ostinato de cuerdas, toms de taiko, sintetizador de pulso verde (arpegio en corcheas) |
| **Vigilancia e inquietud política** — Korugar | 6–7 | Contenido, frío, ordenado en exceso | Re menor con segunda menor (Mi♭): frigio; clústeres tenues | Cuerdas en sul ponticello, pulsos graves de sintetizador, metales con sordina, percusión metálica seca y marcial, un tic-tac de reloj |
| **Fractura interna del Cuerpo** | 7–8 (y 9–12) | Herido, solemne, sin triunfalismo | El motivo en menor; el acorde de la octava no llega (se queda en la quinta) | Coro grave, metales graves, cuerdas a pleno, percusión grande pero espaciada; el sintetizador verde «se rompe» (filtro que se cierra, bitcrush leve) |

Reglas de estilo comunes (para que todo suene a un mismo juego):
- Orquesta híbrida: orquesta real o muestreada + sintetizadores analógicos cálidos. El
  sintetizador es la «luz verde»: siempre presente, aunque sea en un pad.
- Sin voces con texto ni solos de guitarra eléctrica.
- Tonalidades del eje Re menor / Fa mayor / Si♭ mayor, para que los fundidos entre temas
  no choquen.
- Mezcla con hueco en medios-agudos (1–4 kHz) para los diálogos y las construcciones.
- Nada de remates finales: todo son bucles; el cierre lo marcan los fundidos.

---

## 2. Sistema de capas

Cada tema se entrega en **capas (stems)** sincronizadas, de la misma duración, que el
juego suena juntas y sube o baja según la **intensidad** (0..1):

| Capa | Contenido | Entra con intensidad |
| --- | --- | --- |
| `base` | Lecho armónico: pads, cuerdas largas, coro | siempre (0,00) |
| `pulso` | Bajo y ostinato grave | 0,15 |
| `ritmo` | Percusión | 0,35 |
| `brillo` | Arpegios, celesta, sintetizador verde | 0,55 |
| `melodia` | El motivo del anillo (metales / trompa / coro) | 0,75 |

Así un mismo tema cubre el paseo y el clímax de una fase sin cortes. En combate, la
intensidad sube sola con los enemigos vivos («amenaza», §6) y baja cuando la zona lleva
4 s despejada (histéresis: las capas no entran y salen con cada enemigo).
Además, cada tema puede tener **secciones** (`a`, `b`…) con la misma instrumentación pero
otra progresión: se encadenan solas (a → b → a) para que el bucle tarde el doble en
repetirse, y un evento puede saltar de una a otra en la barra siguiente. El paso
automático entra pegado al final de la sección anterior, sin fundido; por eso cada
sección debe sonar completa en su primer compás (las colas de reverberación y las notas
que se alargan van al principio de su propio archivo, como un bucle circular).

---

## 3. Temas reutilizables

Id del tema entre paréntesis (como se llama en el juego).

### 3.1 Exploración / archivo (`exploracion`, variante `oa_2007`)
- **Carácter:** asombro tranquilo, curiosidad, escala monumental.
- **Instrumentación:** cuerdas en divisi y coro sin texto (base); contrabajos en pizzicato
  suave (pulso); celesta, arpa y sintetizador cristalino (brillo); trompa lejana con el
  motivo lento, solo la quinta sostenida (melodia). Sin percusión.
- **Tempo:** 76–84 BPM, 4/4. Sección a 8 compases (Fa – La m – Si♭ – Do), b 8 compases (Re m – Si♭ – Fa – Do – Sol m – Si♭ – Do).
- **Aporta:** deja respirar el Gran Archivo, los paseos por Oa y los hubs; la música no
  empuja, acompaña la mirada.
- **Variación:** a/b encadenadas; intensidad 0,4–0,9 según la parada (la celesta entra en
  los recuerdos del archivo); en 2012 (`exploracion` sin época) el coro se cambia por
  cuerdas solas y el sintetizador gana presencia.

### 3.2 Entrenamiento / vuelo (`entrenamiento`, variante `cuerpo_2012`)
- **Carácter:** impulso, superación, compañerismo; alegre pero con exigencia.
- **Instrumentación:** cuerdas en ostinato (base); bajo sintético en corcheas (pulso);
  taikos y caja con eco (ritmo); arpegio del sintetizador verde (brillo); metales en unísono
  con el motivo completo (melodia).
- **Tempo:** 108–116 BPM. a: Si♭ – Fa – Do – Re m; b: Sol m – Mi♭ – Si♭ – Fa.
- **Aporta:** el gusto de aprender a volar y de construir; marca el ritmo de los aros y
  los ejercicios de Kilowog y Sinestro.
- **Variación:** la intensidad sigue la dificultad del ejercicio (0,4 al explicar, 0,8–1,0
  al ejecutar); en `cuerpo_2012` los metales doblan con coro y el ritmo es más grande (el
  Cuerpo es más grande que Hal).

### 3.3 Tensión / investigación (`tension`, variante `korugar`)
- **Carácter:** sospecha, vigilancia, algo no encaja.
- **Instrumentación:** cuerdas sul ponticello y clúster de pad frío (base); pulso grave de
  sintetizador en corcheas, como un latido (pulso); percusión metálica seca, hi-hat de reloj
  (ritmo); notas sueltas de piano preparado (brillo); el motivo en una sola nota larga, con
  sordina (melodia).
- **Tempo:** 88–96 BPM. Re m – Mi♭ – Re m – Do – Re m – Mi♭ – Si♭ – La (frigio).
- **Aporta:** las infiltraciones, los escaneos del anillo, la audiencia de Korugar y la
  sombra de Sinestro antes de que nadie la vea.
- **Variación:** la intensidad sube con los enemigos o con lo que el jugador descubre; en
  `korugar` la percusión se vuelve marcial (desfile lejano) y entra un tic-tac de reloj: el
  orden vigilado de Sinestro. Con intensidad baja es casi ambiente.

### 3.4 Combate / crisis (`combate` y `crisis`, variante `fractura`)
- **Carácter:** `combate` es acción heroica con control; `crisis` es peligro serio (jefes,
  defensas orbitales, colapsos); `fractura` es lucha entre Linternas: duele ganar.
- **Instrumentación:** cuerdas en spiccato y pads (base); bajo sintético y contrabajos
  (pulso); taikos, caja, platos (ritmo); arpegio verde rápido (brillo); metales con el
  motivo completo (melodia). En `crisis`, coro grave y metales graves; en `fractura`, el
  motivo sin la octava y el sintetizador filtrado.
- **Tempo:** `combate` 124–132 BPM (a: Re m – Si♭ – Fa – Do – Re m – Si♭ – Sol m – La;
  b: Sol m – Mi♭ – Si♭ – Fa – Sol m – Mi♭ – La); `crisis` 136–144 BPM (Re m – Re m – Si♭ – La – Sol m – Si♭ – La – La).
- **Aporta:** energía y lectura del peligro: cuantas más capas, más amenaza.
- **Variación:** intensidad automática por enemigos vivos; a/b encadenadas en combate;
  saltar a `crisis` para jefes o momentos límite; `fractura` en los capítulos 7–8 cuando el
  rival es otro Linterna.

### 3.5 Relación / cierre (`cierre`)
- **Carácter:** calidez, confianza, despedida; también duelo contenido.
- **Instrumentación:** piano y cuerdas graves (base); violonchelo en notas largas (pulso);
  arpa y celesta (brillo); trompa o violín solo con el motivo lento (melodia). Sin percusión.
- **Tempo:** 68–76 BPM. Si♭ – Fa – Sol m – Mi♭ – Si♭ – Fa – Mi♭ – Fa.
- **Aporta:** las conversaciones con compañeros, el juramento, los finales de capítulo y la
  pantalla de resultados.
- **Variación:** 0,4–0,6 en conversaciones (sin melodía), 1,0 en finales y juramentos.
  En los capítulos 8+ se puede ofrecer en sección menor para el duelo.

### 3.6 Título (`menu`)
La mezcla actual (`assets/audio/musica_menu.ogg`). Cuando haya versión definitiva: el
motivo del anillo presentado entero, de la trompa sola al tutti, en Re menor, 84 BPM.

### 3.7 Ambientes (`amb_oa`, `amb_espacio`, `amb_korugar`, `amb_aerodromo`)
Bucles sin melodía en el bus Ambiente, por debajo de la música: el zumbido de la Batería
Central y destellos lejanos en Oa; un dron grave que respira en el espacio; viento seco,
zumbido urbano y una sirena muy lejana en Korugar. El de Ferris Aircraft (Capítulo 1) tiene tres
capas de 36 s: `base` (viento), `pulso` (motores lejanos) y `brillo` (taller y radio ilegible); el
decorado enciende una u otra según dónde esté Hal. Se genera con `generar_audio.py aerodromo`.

---

## 4. Prompts listos para copiar

Bloque de estilo común (pegarlo al principio de cada prompt):

> Cinematic hybrid orchestral score for a 2D superhero action game, warm analog synth
> pads and arpeggios blended with orchestra, heroic but intimate, no vocals with lyrics,
> no electric guitar, clean seamless loop that starts and ends on the downbeat with no
> fade in or fade out and no reverb tail cut, 4/4, exact length in whole bars, mastered
> to -14 LUFS with headroom for dialogue, recurring four-note motif: root, perfect fifth,
> octave.

Para herramientas que generan un solo archivo, pedir después **los stems por separado**
(base, pulso, ritmo, brillo, melodia) o separar con un DAW. En un DAW: plantilla con cinco
grupos con esos nombres, exportar cada grupo como un archivo de la duración exacta del bucle.

| Tema | Prompt (tras el bloque de estilo) |
| --- | --- |
| `exploracion` a | «Wonder and discovery in a vast alien library city, 80 BPM, F lydian, 8 bars: F – Am – Bb – C ×2. Divisi strings and wordless choir pad, soft pizzicato bass, celesta and harp arpeggios, distant French horn holding the fifth of the motif. No drums. Calm, luminous, monumental.» |
| `exploracion` b | «Same instrumentation and tempo, 8 bars: Dm – Bb – F – C – Gm – Bb – C – C, slightly more melancholic, the horn plays third then fifth.» |
| `oa_2007` | «As exploracion but first-arrival awe: bigger choir, higher strings, glassy shimmer, a sense of looking up at giant towers.» |
| `entrenamiento` a | «Training and flying, upbeat determination, 112 BPM, 8 bars: Bb – F – C – Dm – Bb – F – C – C. String ostinato, synth bass in eighth notes, taiko and snare with echo, bright green synth arpeggio, unison brass playing the full motif.» |
| `entrenamiento` b | «Same palette, 8 bars: Gm – Eb – Bb – F – Gm – Eb – F – F, brass answers in the higher octave.» |
| `cuerpo_2012` | «As entrenamiento but a whole corps of heroes: brass doubled by choir, bigger drums, wider stereo, camaraderie.» |
| `tension` | «Investigation and surveillance, 92 BPM, D phrygian, 8 bars: Dm – Eb – Dm – C – Dm – Eb – Bb – A. Sul ponticello strings, cold cluster pad, heartbeat synth pulse in eighths, dry metallic percussion like a clock, sparse prepared piano notes, muted horn holding one long note. Restrained, uneasy.» |
| `korugar` | «As tension but an authoritarian city under total order: distant martial snare pattern, ticking clock, low brass with mutes, colder and more symmetrical.» |
| `combate` a | «Heroic action, controlled power, 128 BPM, 8 bars: Dm – Bb – F – C – Dm – Bb – Gm – A. Spiccato strings, synth and double bass, taikos and snare, fast green synth arpeggio, brass motif.» |
| `combate` b | «Same palette, 8 bars: Gm – Eb – Bb – F – Gm – Eb – A – A, more urgent, brass in counterpoint.» |
| `crisis` | «Boss fight and catastrophe, 140 BPM, 8 bars: Dm – Dm – Bb – A – Gm – Bb – A – A. Low choir, low brass, full strings, big but spaced percussion, relentless.» |
| `fractura` | «As crisis but tragic: a fight against former friends, the motif never reaches the octave and stays on the fifth, the green synth gets filtered and slightly bitcrushed, grief under the action.» |
| `cierre` | «Warm conversation and farewell, 72 BPM, 8 bars: Bb – F – Gm – Eb – Bb – F – Eb – F. Piano and low strings, sustained cello, harp and celesta, solo horn or violin with the slow motif. No drums. Tender, hopeful.» |
| `amb_oa` | «Ambient loop, no melody, 24 seconds: low energy hum of a giant power battery, airy cathedral reverb, distant crystalline chimes.» |
| `amb_espacio` | «Ambient loop, no melody, 24 seconds: deep breathing space drone, subtle low noise.» |
| `amb_korugar` | «Ambient loop, no melody, 24 seconds: dry wind over a strict alien city, low electrical hum, a very distant siren.» |
| `amb_aerodromo` | «Ambient loop, no melody, 36 seconds, three synced stems: (1) dry desert wind with slow gusts; (2) distant idling jet turbines and one far flyby; (3) aircraft workshop with wrench clanks and unintelligible radio chatter.» |

---

## 5. Asignación por capítulo y fase

Intensidad entre paréntesis. La tabla es la de `MapaMusical.FASES` (capítulos 3–8, se
aplica sola al empezar cada fase); los capítulos 1–2 llaman a `Sfx.tema` en su código.

| Cap. | Fase → tema (intensidad) | Ambiente |
| --- | --- | --- |
| 1 · El último vuelo (2007) | prólogo: `entrenamiento` (0,9) · desierto: `tension` (0,3) · Abin Sur: silencio y `tension` (0,2) · prueba: `combate` · jefe: `crisis` (0,9) · juramento: `cierre` (1,0) · vuelo: `entrenamiento` (1,0) | — |
| 2 · Voluntad es poder (2007) | viaje: `oa_2007` (0,5) · llegada: `oa_2007` (1,0) · cámara: silencio · Kilowog: `entrenamiento` (0,4) · construcciones (0,8) · circuito (1,0) · aterrizaje y combate: `combate` · duelo: `crisis` (0,9) · descanso: `cierre` (0,6) · noche: `cierre` (1,0) | espacio → Oa |
| 3 · Bienvenido a Oa (2007) | jornada `oa_2007` (0,4) · historia `oa_2007` (0,8) · rescate `entrenamiento` (0,6) · sinestro `entrenamiento` (0,7) · sectores `oa_2007` (0,6) · batería `oa_2007` (0,9) · guardianes `tension` (0,2) · conjunta `combate` (0,7) · compañeros `cierre` (0,6) · visita `oa_2007` (0,5) · final `cierre` (1,0) | Oa |
| 4 · El maestro y el alumno (2007) | entreno `entrenamiento` (0,8) · misión `cierre` (0,5) · llegada `tension` (0,3) · interior `tension` (0,6) · evacuación `crisis` (0,6) · combate `combate` (0,8) · cooperación `entrenamiento` (1,0) · después `cierre` (0,6) · regreso `exploracion` (0,5) · última `cierre` (1,0) | Oa → espacio (llegada) → Oa (regreso) |
| 5 · El guardián del sector (2012) | patrulla `cuerpo_2012` (0,6) · hub `exploracion` (0,5) · investigación `tension` (0,4) · rescate `combate` (0,7) · tecnología `tension` (0,6) · resolución `cuerpo_2012` (1,0) · compañeros `cierre` (0,6) · historias opcionales `cuerpo_2012` (0,5) · sinestro `tension` (0,3) · destino `cierre` (1,0) | espacio |
| 6 · El mundo de Sinestro (2012) | aproximación `korugar` (0,3) · plataforma `korugar` (0,2) · ciudad `korugar` (0,3) · señal `tension` (0,3) · encuentro `fractura` (0,3) · localizar `korugar` (0,5) · infiltración `tension` (0,6) · registros `korugar` (0,4) · colaboradores `crisis` (0,6) · escape `crisis` (0,9) · refugio `fractura` (0,3) · emboscada `combate` (0,8) · comandante `crisis` (1,0) · llamada `fractura` (0,6) · final `cierre` (0,5) | espacio (aproximación) → Korugar |
| 7 · Orden absoluto (2012) | refugio `fractura` (0,2) · resistencia `fractura` (0,3) · localizar `korugar` (0,5) · seguridad `tension` (0,4) · prisioneros `tension` (0,5) · desaparecidos `tension` (0,6) · liberar `crisis` (0,5) · guardia `combate` (0,9) · katma `fractura` (0,2) · general `crisis` (1,0) · archivos `korugar` (0,4) · despedida `cierre` (0,4) · regreso `fractura` (0,6) | Korugar → espacio (regreso) |
| 8 · La caída del orden (2012) | orden `korugar` (0,4) · división `fractura` (0,3) · vigilancia `tension` (0,5) · plataforma `combate` (0,7) · transportes `combate` (0,8) · defensas `crisis` (0,8) · heridos `cierre` (0,4) · zonas `combate` (0,8) · ruta `cuerpo_2012` (0,8) · prisioneros `crisis` (1,0) · golpe `fractura` (1,0) · caída `cierre` (0,8) | Korugar |
| 9–12 (previsto) | La caída de Oa: `fractura` y `tension` sobre Oa en ruinas (`amb_oa` con filtro) · Qward: tema nuevo `qward` (antimateria: el motivo invertido, sintetizadores ásperos) · La luz contra el miedo: `crisis` con el motivo completo de vuelta · El último juramento: `cierre` a plena orquesta | — |
| Prueba técnica (Sim) | `combate` y `crisis` (nombres antiguos) | — |
| Título y resultados | `menu` · resultados: `cierre` (1,0) | — |

---

## 6. Encaje en Godot

Todo nativo (sin plugins): `AudioStreamSynchronized`, `AudioStreamInteractive`, buses y Tweens.

- **Buses** (`scripts/audio/buses_audio.gd`, `BusesAudio.preparar()`): `Música` → Master;
  `SFX` → Master; `UI` y `Ambiente` → SFX. El control «Música» de los ajustes regula
  `Música`; «Efectos», `SFX` (y con él UI y Ambiente). Los efectos `ui_*` van por `UI`.
- **Gestor** (`scripts/audio/director_musical.gd`, `DirectorMusical`): un canal para la
  música (`Sfx.musica`) y otro para los ambientes (`Sfx.ambiente`). Tres pistas con
  fundidos cruzados de potencia constante (Tweens), recuerda el tema y la sección; pedir el
  tema que ya suena no lo reinicia y recuperar uno que se apagaba sigue desde donde iba.
  Por tema: capas en `AudioStreamSynchronized` (volumen por capa con Tween) y secciones en
  `AudioStreamInteractive` (cambio en la barra siguiente, fundido de un pulso, encadenado
  automático si el tema lo pide).
- **Datos** (`scripts/audio/mapa_musical.gd`, `MapaMusical`): catálogo de temas y
  ambientes, alias de los nombres antiguos y asignación por capítulo y fase.
- **API** (autoload `Sfx`):
  - `Sfx.music("musica_combate")` — como siempre (alias → `combate`).
  - `Sfx.tema("korugar", 0.6)` — tema e intensidad; `Sfx.tema("combate", -1, 1.2, "b")` con sección.
  - `Sfx.intensidad(0.9)`, `Sfx.seccion("b")`, `Sfx.capa("melodia", true)`.
  - `Sfx.ambient("amb_oa")`; `Sfx.ambient("")` lo apaga (cada nivel lo apaga al entrar).
  - `Sfx.cue_fase(capitulo, fase)` — lo llama `ChapterBase._start_phase`.
  - `Sfx.amenaza(enemigos)` — lo llama `LevelBase._process` cada 0,5 s.

### Entregar la música definitiva
1. Exportar cada capa como `.ogg` (Vorbis, 44,1 o 48 kHz, estéreo) con la duración exacta
   del bucle; todas las capas y secciones de un tema, iguales.
2. Copiarlas a `assets/musica/<tema>/<sección>_<capa>.ogg`, por ejemplo
   `assets/musica/combate/a_ritmo.ogg` o `assets/musica/korugar/principal_base.ogg`.
   Ambientes: `assets/musica/amb_oa/principal_base.ogg`.
3. Abrir el proyecto en el editor (importa los archivos). Nada más: el gestor usa el archivo
   definitivo si existe, si no el provisional de `assets/musica/provisional/` y, si tampoco,
   la mezcla antigua de `assets/audio/`. Una capa que falte se omite sin error.
4. Si el tema cambia de tempo, secciones o capas, se edita solo su entrada en
   `MapaMusical.TEMAS` (datos, no lógica).

Placeholders: `python herramientas/generar_audio.py capas` regenera
`assets/musica/provisional/` (síntesis propia; bucles circulares sin costura, Vorbis a 32 kHz
para que la web pese poco).
