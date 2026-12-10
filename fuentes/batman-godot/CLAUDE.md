# PROYECTO: BATMAN: GOTHAM 2012 (DCU NV — FASE 1)

## 1. IDENTIDAD Y MOTOR
- Videojuego 2D de acción, aventura, sigilo e investigación detectivesca desarrollado en **Godot 4.x (GDScript)**, resolución **1920x1080**, idioma **español**.
- Arquitectura modular y desacoplada en sistemas independientes (`CampaignManager`, `CinematicManager`, `PlayerController`, `EnemyAI`, `DetectiveSystem`, `GadgetSystem`, `WayneTechHUD`).
- Prohibido sustituir mecánicas jugables por pantallas de texto estáticas. Cada nivel debe tener exploración, combate estilo Arkham, sigilo con sistema de miedo y cinemáticas reales dentro del motor (`CinematicManager` con letterbox, movimientos de cámara y retratos estilo novela gráfica).

## 2. REGLAS ESTRICTAS DE CANON E HISTORIA
- **Prohibido censurar nombres o inventar personajes:** Usa siempre los nombres reales del universo DC y del guion oficial (`Bruce Wayne`, `Batman`, `Alfred Pennyworth`, `Jim Gordon`, `Lucius Fox`, `Edward Nygma / Enygma / El Acertijo`, `Oswald Cobblepot / El Pingüino`, `Thomas y Martha Wayne`, `Joe Chill`, `Henri Ducard / Ra's al Ghul`, `Empresas Wayne`, `WayneTech`, `Mansión Wayne`, `Batcueva`, `GCPD`).
- **El asesino de Thomas y Martha Wayne (1990, 22:47 HRS en el Callejón del Crimen) es JOE CHILL**, un atracador callejero común con un revólver calibre .38. **Nunca menciones a Jack Napier ni al Joker.**
- **Cronología de Batman:** es un Batman recién surgido. Desde su primera patrulla (Cap. 2) hasta Ace Chemicals (Cap. 7) pasan **apenas dos o tres semanas**. Ningún diálogo, expediente ni subtítulo puede decir que lleva «un año» o «meses» como Batman (sí pueden durar meses las tramas de Cobblepot o Enygma).
- **Caracterización oficial:**
  - **Bruce Wayne / Batman (30 años en 2012, 1,96m):** Imponente, contundente, brutalidad controlada y mente analítica. En 2012 abandona la fachada de playboy fiestero y actúa como un heredero corporativo frío y calculador.
  - **Alfred Pennyworth (55 años):** Delgado, postura rígida, elegancia británica, sarcasmo quirúrgico, estratega logístico y médico en la Batcueva.
  - **Henri Ducard / Ra's al Ghul (47 años):** Demacrado, facciones angulares, mirada gélida y agresividad feral espasmódica por su adicción a los Pozos de Lázaro.
  - **Lucius Fox (54 años):** CEO calculador en Torre Wayne, maestro de la contabilidad fantasma (creador del traje de Kevlar/carbono y el Batmóvil militar).
  - **Jim Gordon (36 años):** Robusto, gabardina, gafas y bigote; policía íntegro agotado por la corrupción del GCPD que trata a Batman de igual a igual.
  - **Oswald Cobblepot / El Pingüino (59 años):** Aristócrata mafioso refinado, esmoquin, boquilla de marfil, paraguas trucado y temperamento explosivo.
  - **Edward Nygma / Enygma (41 años):** Genio maníaco, teatral y narcisista; pasa de la burla altiva a estallidos de ira erráticos cuando resuelven sus acertijos.

## 3. ESTRUCTURA DE LA CAMPAÑA (8 CAPÍTULOS)
A partir del Capítulo 2, **los capítulos deben ser largos, entretenidos y divididos en varias fases jugables conectadas** (nunca cortos ni superficiales):
1. **Capítulo 1 — El Origen del Trauma:** Asesinato de Thomas y Martha Wayne por Joe Chill (1990) y entrenamiento/duelo en el Himalaya con Henri Ducard / Ra's al Ghul.
2. **Capítulo 2 — El Regreso a Gotham (2012):** Regreso de Bruce (30 años), primera patrulla nocturna **sin traje ni gadgets**, herida de bala calibre .38 en el hombro izquierdo y sutura quirúrgica con Alfred en la Batcueva.
3. **Capítulo 3 — Forjando la Leyenda:** Contabilidad fantasma y calibración del traje blindado (Kevlar + fibra de carbono) y el Batmóvil militar con Lucius Fox en la Torre Wayne.
4. **Capítulo 4 — Corrupción y Aliados:** Infiltración sigilosa y combate contra Oswald Cobblepot en los muelles, liberación policial corrupta y alianza en la azotea con Jim Gordon.
5. **Capítulo 5 — La Amenaza de Enygma:** Secuestro verde neón de las pantallas de Gotham y desactivación de bombas/acertijos en el Museo de Gotham.
6. **Capítulo 6 — El Gran Giro Bajo la Comisaría:** Triangulación satelital al subsuelo del GCPD, revelación de que Enygma sabe que Batman es Bruce Wayne, explosión y escape fingiendo golpear a Jim Gordon.
7. **Capítulo 7 — El Clímax en Ace Chemicals:** Investigación forense de 4 pistas, infiltración industrial y derrota rápida en 3 impactos contra Edward Nygma.
8. **Capítulo 8 — Epílogo:** Enygma entregado en la puerta del GCPD; Bruce concluye en la Batcueva que el ego narcisista de Nygma jamás le permitirá compartir la respuesta a su mayor enigma. Al amanecer, Alfred y Bruce hablan del acertijo y de la esperanza en la terraza de la Mansión Wayne; siguen los créditos (deniiissutl, Claude, Gemini; inspirado en *Batman Begins* y *The Batman*). **Sin referencias a Superman ni a Metrópolis.** Completarlo desbloquea el **Modo Libre** (`FreeRoam.tscn`: Mansión Wayne + Batcueva, Bat-Ordenador para rejugar capítulos y ver fichas de personajes).

## 4. ESTÉTICA Y PALETA CROMÁTICA (WAYNETECH DARK-OS v6.0)
- Estética neo-noir gótica adulta con lluvia dinámica, profundidad 2.5D e iluminación cinematográfica.
- **Paleta oficial:** Negro abismal `#020305`, Azul nocturno `#070B12`, Gris acero `#8FB3C4`, Dorado envejecido `#C9A24B`, Rojo peligro `#DC2626` y Verde Enygma `#00FF66` (uso exclusivo cuando Edward Nygma hackea la interfaz).
- Tipografías: **Cinzel** (títulos), **Inter** (textos), **JetBrains Mono** (datos tácticos).

## 5. INTEGRACIÓN CON EL HUB WEB Y GITHUB
- Repositorio oficial: `https://github.com/deniiissutl/DCUniverse.git`.
- Mantener un `.gitignore` que excluya `.godot/` y archivos temporales. Tras completar cada funcionalidad o capítulo jugable, ejecutar `git add`, `git commit` (mensajes claros en español) y `git push` a `origin`.
- El juego sustituye a la versión anterior en el Hub principal (`index.html`), apuntando `urlArchivo` de Batman a la exportación web de Godot (`juegos/batman/index.html`) e incluyendo un botón funcional para volver al Hub (`../../index.html`) en modo Web.

## 6. VERSIONADO
- Versión semántica `MAYOR.MENOR.PARCHE`, fuente única en `project.godot` (`application/config/version`); el título y la pausa la leen con `GameState.version()`.
- Para subirla: `python herramientas/version.py parche|menor|mayor` (sincroniza la pantalla de carga web, el Visor WayneTech, la terminal de Lucius y el `?v=` del Hub).
- En cada publicación: entrada en `CHANGELOG.md`, commit, `git tag -a vX.Y.Z` y `git push --tags`.
