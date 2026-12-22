# Publicaciones listas para copiar y pegar

Material listo para publicar. Las ideas, la estrategia y el plan están en [../DIFUSION.md](../DIFUSION.md).

- **Vídeos verticales (1080×1920, 13–17 s):** `difusion/videos/` (no se suben a GitHub por su peso; se regeneran con `python scripts/montar_videos_redes.py CARPETA_CLIPS difusion/videos`).
- **Zip para itch.io:** `difusion/itch/batman-begins-web-6.19.1.zip` (contenido de `juegos/batman/`, con `index.html` en la raíz).
- **Enlace:** https://dcuniverse.esteveabietardenis.workers.dev/

> En TikTok los enlaces del texto no se pueden pulsar y el de la biografía normalmente exige 1.000 seguidores en cuentas personales. Por eso los vídeos muestran la dirección en la tarjeta final y los textos dicen «búscalo» o la escriben entera.

---

## TikTok (un vídeo cada 2–3 días, en este orden)

**1 · `1_planeo_sigilo.mp4`**
```text
He hecho un juego de Batman que se juega gratis en el navegador 🦇 Batgarra, planeo sobre Ace Chemicals y sigilo. 8 capítulos + Modo Libre. Enlace: dcuniverse.esteveabietardenis.workers.dev · Juego fan sin ánimo de lucro.
#batman #gamedev #godot #indiegame #juegosgratis #dccomics #videojuegos
```

**2 · `2_vision_detective.mp4`**
```text
¿Ves algo? Con la Visión Detective sí 🔍 Analiza las pistas de Enygma en mi juego fan de Batman, gratis y sin descargar nada. dcuniverse.esteveabietardenis.workers.dev
#batman #enigma #riddler #gamedev #godotengine #indiedev #juegosgratis
```

**3 · `3_enygma.mp4`**
```text
Enygma ha hackeado Gotham… y sabe quién es Batman 💚 ¿Lo detendrás en Ace Chemicals? Juego fan gratis en el navegador: dcuniverse.esteveabietardenis.workers.dev
#batman #riddler #enigma #dc #gamedev #indiegame #videojuegos
```

**4 · `4_mansion_batcueva.mp4`**
```text
Cuando terminas la historia se abre el Modo Libre: la Mansión Wayne y la Batcueva 🦇 Cambia entre Bruce Wayne y Batman. Gratis en el navegador: dcuniverse.esteveabietardenis.workers.dev
#batman #batcueva #brucewayne #gamedev #godot #indiegame #juegosgratis
```

**5 · `5_movil_pc_modesto.mp4`**
```text
¿Un juego de Batman en el móvil y sin instalar nada? 📱 Mando táctil con tutorial y modo para PC modestos. dcuniverse.esteveabietardenis.workers.dev · Proyecto fan sin ánimo de lucro.
#batman #juegosmovil #juegosgratis #gamedev #godot #indiegame #navegador
```

## YouTube Shorts (los mismos vídeos)

| Vídeo | Título | Descripción |
|---|---|---|
| 1 | He hecho un juego de Batman que se juega en el navegador #shorts | Juego fan gratuito hecho en Godot 4: 8 capítulos + Modo Libre. Juega aquí: https://dcuniverse.esteveabietardenis.workers.dev/ · Proyecto fan sin ánimo de lucro. Batman © DC Comics / Warner Bros. Discovery. |
| 2 | La Visión Detective de mi juego de Batman #shorts | Analiza las pistas de Enygma. Gratis en el navegador: https://dcuniverse.esteveabietardenis.workers.dev/ · Juego fan sin ánimo de lucro. |
| 3 | Enygma sabe quién es Batman #shorts | Del Museo de Gotham a Ace Chemicals. Juega gratis: https://dcuniverse.esteveabietardenis.workers.dev/ · Juego fan sin ánimo de lucro. |
| 4 | Mansión Wayne y Batcueva en Modo Libre #shorts | Al terminar la historia, explora la Mansión Wayne y la Batcueva. https://dcuniverse.esteveabietardenis.workers.dev/ · Juego fan sin ánimo de lucro. |
| 5 | Batman en el móvil sin instalar nada #shorts | Mando táctil con tutorial y modo para PC modestos. https://dcuniverse.esteveabietardenis.workers.dev/ · Juego fan sin ánimo de lucro. |

En YouTube el enlace de la descripción sí se puede pulsar, y además se puede fijar como primer comentario.

---

## Reddit (una comunidad cada 1–2 días; lee antes sus normas)

**r/godot**: etiqueta *Selfpromo* o *Showcase*. Adjunta `1_planeo_sigilo.mp4`.
> **Título:** Made a 2D Batman fan game in Godot 4 that runs in the browser (even on low-end PCs and phones)
```text
Hi! I've been working on a non-profit Batman fan game in Godot 4 and the first part (8 chapters + a free roam mode) is finally playable in the browser.

Some technical bits that might interest you:
- Web export without threads (no SharedArrayBuffer/COOP/COEP headers needed), with a custom shell and a .wasm.gz fallback for hosts with a 25 MiB file limit.
- Three graphics profiles; the lowest one targets machines without a GPU (llvmpipe/SwiftShader detection), plus a capped physics step so low FPS doesn't spiral.
- A multitouch on-screen controller mapped to the same InputMap actions, with a first-run tutorial that points at each button with arrows and places its label so it never covers the button.

The game is in Spanish. Play: https://dcuniverse.esteveabietardenis.workers.dev/
Happy to answer questions about any of it. (Fan project, not affiliated with DC/Warner Bros.)
```

**r/WebGames**
> **Título:** Batman: Begins — a free Batman fan game you play in the browser (stealth, gliding, detective vision; PC & mobile)
```text
Free, no download, no sign-up: https://dcuniverse.esteveabietardenis.workers.dev/
8 chapters + free roam in Wayne Manor and the Batcave. Keyboard, gamepad or touch. The game is in Spanish. Non-profit fan project.
```

**Comunidades en español** (r/videojuegos u otras de desarrollo de juegos en español)
> **Título:** He hecho un juego fan de Batman en Godot 4 que se juega gratis en el navegador
```text
¡Hola! Llevo un tiempo con un proyecto fan sin ánimo de lucro y por fin la primera parte se puede jugar entera: Batman: Begins.

Es un juego 2D de acción, sigilo e investigación: arranca en 1990 en el Callejón del Crimen y sigue en 2012 con el Pingüino en los muelles, la alianza con Gordon y Enygma, del Museo de Gotham a Ace Chemicals. Son 8 capítulos y, al terminar, se abre un Modo Libre en la Mansión Wayne y la Batcueva.

Se juega en el navegador, sin instalar ni registrarse, y tiene modo para PC modestos y mando táctil para móvil.

👉 https://dcuniverse.esteveabietardenis.workers.dev/

Cualquier opinión me ayuda: hay un formulario de recomendaciones en la web. (Batman y DC pertenecen a DC Comics / Warner Bros. Discovery.)
```

**r/batman**: solo si sus normas admiten fan games, o en su hilo de creaciones de fans. Usa el texto en español de arriba, traducido si la comunidad es en inglés, y empieza por «Fan project:».

## Discord (canales de *showcase* o autopromoción)
```text
He terminado un juego fan de Batman hecho en Godot 4 🦇 8 capítulos contra Enygma en el Gotham de 2012 + Modo Libre en la Batcueva y la Mansión Wayne. Gratis, en el navegador (también en móvil), sin descargas 👉 https://dcuniverse.esteveabietardenis.workers.dev/
Proyecto fan sin ánimo de lucro. ¡Cualquier opinión es bienvenida!
```

## itch.io

**Publicado el 11 dic 2026:** https://deniiissutl.itch.io/batman-begins-fan-game (sin pagos ni donaciones, jugable en el navegador, apto para móvil en horizontal).

La ficha completa (título, descripciones, controles, etiquetas y ajustes HTML5) está en [DIFUSION.md, apartado 1](../DIFUSION.md#1-ficha-para-itchio). Para actualizarla, sube el nuevo zip de `difusion/itch/` y borra el anterior. Portada: `difusion/itch/cover_630x500.jpg` (captura del juego, sin arte oficial); capturas: `difusion/itch/capturas/`.

---

## Tanda 2 · TikTok programado (2 al día, 13:00 y 20:00)

Vídeos nuevos: `13_` a `17_` (jugabilidad, `python scripts/montar_videos_redes.py`) y `6_` a `12_` (anuncios de la Fase 1, `python scripts/montar_anuncios_fase1.py`). Los anuncios usan arte 2D original, sin pósteres ni logotipos oficiales.

| Día | 13:00 | 20:00 |
|---|---|---|
| 12 dic | `12_fase1_completa` | `2_vision_detective` |
| 13 dic | `13_combate` | `6_anuncio_green_lantern` |
| 14 dic | `3_enygma` | `7_anuncio_wonder_woman` |
| 15 dic | `15_jefe_pinguino` | `8_anuncio_superman` |
| 16 dic | `16_batmovil` | `9_anuncio_batman_robin` |
| 17 dic | `14_duelo_ducard` | `10_anuncio_flash` |
| 18 dic | `17_derribo_sigilo` | `11_anuncio_liga_justicia` |
| 19 dic | `4_mansion_batcueva` | `5_movil_pc_modesto` |

**12_fase1_completa**
```text
DC Universe Fase 1: siete juegos fan gratuitos que se juegan en el navegador 🦇💍⭐⚡ El primero, Batman: Begins, ya está disponible: dcuniverse.esteveabietardenis.workers.dev · Green Lantern, Wonder Woman, Superman, Batman y Robin, The Flash y la Liga de la Justicia, próximamente. Proyecto fan sin ánimo de lucro.
#dccomics #batman #superman #greenlantern #wonderwoman #flash #gamedev #juegosgratis
```

**13_combate**
```text
Siete matones contra Batman 👊 Contraataca en el momento justo y encadena golpes. Juego fan gratis en el navegador: dcuniverse.esteveabietardenis.workers.dev
#batman #arkham #gamedev #godot #indiegame #juegosgratis #videojuegos
```

**14_duelo_ducard**
```text
Flashback en el Himalaya: duelo contra Henri Ducard ⚔️ Bloquea sus tres estocadas. Batman: Begins, juego fan gratis en el navegador: dcuniverse.esteveabietardenis.workers.dev
#batman #rasalghul #gamedev #godot #indiegame #juegosgratis #dccomics
```

**15_jefe_pinguino**
```text
Jefe final en el Muelle 14: El Pingüino ☂️ Arráncale el paraguas con la Batgarra. Juego fan gratis en el navegador: dcuniverse.esteveabietardenis.workers.dev
#batman #pinguino #penguin #gamedev #godot #indiegame #juegosgratis
```

**16_batmovil**
```text
Y sí… hay Batmóvil 🦇🚗 Prueba en los túneles del viejo metro de Gotham. Juego fan gratis en el navegador: dcuniverse.esteveabietardenis.workers.dev
#batman #batmovil #batmobile #gamedev #godot #indiegame #juegosgratis
```

**17_derribo_sigilo**
```text
Acecha desde las gárgolas y derriba sin que te vean 🦇 Modo depredador en mi juego fan de Batman, gratis en el navegador: dcuniverse.esteveabietardenis.workers.dev
#batman #sigilo #stealth #gamedev #godot #indiegame #juegosgratis
```

**6_anuncio_green_lantern** (cambia el nombre y el hashtag en cada anuncio: Wonder Woman, Superman, Batman y Robin, The Flash, Liga de la Justicia)
```text
Próximamente en DC Universe Fase 1: Green Lantern 💚 El Guardián del Sector 2814. Mientras tanto, juega gratis a Batman: Begins en el navegador: dcuniverse.esteveabietardenis.workers.dev · Proyecto fan sin ánimo de lucro.
#greenlantern #dccomics #gamedev #indiegame #juegosgratis #proximamente
```

---

## Tanda 3 · Sitios nuevos

Los vídeos `1_` a `5_` también están publicados en la web (`/videos/1_planeo_sigilo.mp4`, etc.), para poder enlazarlos o compartirlos con una dirección pública. Las visitas que llegan de cada sitio se ven en Cloudflare → *Analytics → Web analytics* (apartado *Referers*).

### Game Jolt (gamejolt.com)

**Publicado el 12 dic 2026:** https://gamejolt.com/games/batman-begins-fan-game/1128753 (paquete gratuito, versión 6.19.1, build HTML 1280×720, clasificación Teen por violencia de fantasía moderada). Para actualizar: *Packages → New Release*, sube el zip nuevo en «Upload Browser Build», pon 1280×720 y publica la release.

Admite juegos fan y juegos HTML que se juegan en la web. Crea la ficha con el mismo zip de itch.io (`difusion/itch/`), tipo **HTML/Browser**, y copia la descripción completa de [DIFUSION.md, apartado 1](../DIFUSION.md#1-ficha-para-itchio). Etiquetas: `#batman` `#fangame` `#action` `#stealth` `#godot` `#2d`. Marca la clasificación de contenido (violencia leve, sin sangre). Después publica una entrada (*post*) con `1_planeo_sigilo.mp4` y el enlace.

### Newgrounds: descartado (12 dic 2026)

**No publicar aquí.** Al publicar, Newgrounds pide aceptar un acuerdo que prohíbe los juegos generados con IA y las miniaturas hechas con IA, y exige ser dueño de los personajes. Este juego tiene el código y el arte hechos con Claude y usa personajes de DC, así que lo retirarían y podría perjudicar la cuenta. El proyecto quedó como borrador privado sin publicar (cuenta deniiissutl, proyecto 8356431).

### Bluesky y Mastodon (comunidades de Godot y gamedev, muy activas)

Publica con un vídeo o GIF. Los sábados, añade `#ScreenshotSaturday` (también en X).
```text
Made a 2D Batman fan game in #GodotEngine that you play in the browser 🦇 Gliding, stealth takedowns and Detective Vision; 8 chapters + free roam in the Batcave. Runs on low-end PCs and phones.
https://dcuniverse.esteveabietardenis.workers.dev/
#gamedev #indiedev #Godot #ScreenshotSaturday
```

### Foros en español

- **Mediavida** (subforo *Desarrollo de videojuegos*) y **3DJuegos** (comunidad / blogs de usuarios): usa el texto de «Comunidades en español» de arriba y añade dos capturas de `Imagenes/Capturas/`.
- **Discord de Godot en español** y servidores de fans de DC: canal de proyectos o autopromoción, con el texto corto de Discord.

### Buscadores

- **Bing, Yandex y otros**: se les avisa automáticamente con IndexNow (clave en `79df7e4ef71f8b29afe2e7de418a09bd.txt`). Para volver a avisar tras cambiar páginas:
  `curl "https://api.indexnow.org/indexnow?url=https://dcuniverse.esteveabietardenis.workers.dev/&key=79df7e4ef71f8b29afe2e7de418a09bd"`
- **Google**: entra en Google Search Console con tu cuenta, añade la propiedad *Prefijo de URL* `https://dcuniverse.esteveabietardenis.workers.dev/`, verifícala con la etiqueta HTML (pégala en el `<head>` de `index.html`) y envía `sitemap.xml` en *Sitemaps*.

---

## Tanda 4 · Vídeos con gancho (14 dic 2026)

**Por qué no funcionaban las tandas 1–3** (revisión fotograma a fotograma):
- El juego ocupaba una franja 16:9 pequeña y oscura en el centro del vertical; en el móvil, Batman medía un dedo.
- Los textos describían funciones («Contraataca en el momento justo») en vez de plantear una tensión o un dato que haga quedarse.
- Los últimos 3,2 s eran una tarjeta estática con el enlace (el 20 % del vídeo), justo cuando TikTok e Instagram miden si lo ves hasta el final.

**Qué cambia** (`python scripts/montar_ganchos.py`, salida en `difusion/videos/gancho/`):
- Juego reencuadrado a 4:5 sobre el 70 % de la pantalla, más claro y nítido.
- Gancho grande en el primer fotograma, una sola idea por vídeo.
- Sin tarjeta final: termina en acción y vuelve a empezar. El enlace va en el perfil y en el texto.

**Antes de publicar:** pon `dcuniverse.esteveabietardenis.workers.dev` en el enlace de la biografía de Instagram (y en TikTok si la cuenta ya lo permite), porque los vídeos dicen «enlace en el perfil». Publica primero `g1`: es el ángulo con más potencial y el más arriesgado (atrae comentarios a favor y en contra de la IA; responde con datos, sin discutir).

**g1_ia_batman.mp4** · TikTok / Reels
```text
Le pedí a una IA que programara un juego de Batman entero. Yo escribí la historia, dirigí cada escena y probé cada capítulo; Claude escribió el código y dibujó el arte. Resultado: 8 capítulos que se juegan gratis en el navegador. Enlace en el perfil.
Juego fan sin ánimo de lucro · Batman © DC Comics / Warner Bros. Discovery
#batman #ia #gamedev #godot #indiegame #juegosgratis #claude
```

**g2_pinguino_seda.mp4** · TikTok / Reels
```text
«¡Ja! Seda blindada.» El Pingüino se cubre con el paraguas y los golpes rebotan. La única salida: arrancárselo con la Batgarra. Jefe del capítulo 4 de mi juego fan de Batman, gratis en el navegador. Enlace en el perfil.
#batman #pinguino #penguin #jefefinal #gamedev #indiegame #juegosgratis
```

**g3_pc_instituto.mp4** · TikTok / Reels
```text
Tiene un modo gráfico pensado para los ordenadores del instituto: sin tarjeta gráfica y sin instalar nada. Abres el navegador y estás en los tejados de Gotham. Juego fan de Batman, gratis. Enlace en el perfil.
#batman #juegosgratis #juegosnavegador #instituto #gamedev #godot #indiegame
```

**YouTube Shorts** (aquí el enlace sí se pulsa; fíjalo también como primer comentario)

| Vídeo | Título | Descripción |
|---|---|---|
| g1 | Una IA programó este juego de Batman #shorts | Código y arte con Claude; historia y dirección mías. 8 capítulos, gratis en el navegador: https://dcuniverse.esteveabietardenis.workers.dev/ · Juego fan sin ánimo de lucro. Batman © DC Comics / Warner Bros. Discovery. |
| g2 | El paraguas blindado del Pingüino #shorts | Jefe del capítulo 4: arráncale el paraguas con la Batgarra. Gratis: https://dcuniverse.esteveabietardenis.workers.dev/ · Juego fan sin ánimo de lucro. |
| g3 | Un juego de Batman que va en el PC del instituto #shorts | Sin instalar nada ni tarjeta gráfica. https://dcuniverse.esteveabietardenis.workers.dev/ · Juego fan sin ánimo de lucro. |

**Orden:** g1 → g2 (2 días después) → g3. Mira a las 48 h la retención a los 3 s de cada uno; el ángulo que gane (IA, jefe o instituto) es el que repites en la tanda siguiente con otro clip.

## Tráiler de lanzamiento · Green Lantern (2012)

Anuncia la salida **a finales de diciembre** (sin fecha exacta hasta que esté cerrada). Dura 72 s y hay dos versiones: horizontal 1920×1080 para YouTube y vertical 1080×1920 para TikTok, Reels y Shorts.

- **Material:** solo del propio juego. Clips grabados con el Movie Maker de Godot, el emblema propio (`assets/art/simbolo.png`) y la música y los efectos del juego (`musica_menu` en el primer acto, `musica_jefe` desde Oa). No lleva pósteres, logotipos oficiales ni música de terceros.
- **Estructura:**
  1. Ferris Aircraft en 2007 («¿Podemos dejar de hablar y empezar a volar?»), el vuelo de pruebas y el Mayday.
  2. Abin Sur («Hal Jordan… ¿tienes miedo?»), el anillo y el juramento.
  3. Oa, el rótulo «3.600 sectores · un solo cuerpo», el circuito y la esquiva de Kilowog, el jefe del capítulo 1, el rótulo «Su mentor será su prueba» y el duelo con Sinestro.
  4. El título GREEN LANTERN, la frase «…Vale. Esto sí que no lo vi venir.» y el cierre: «Finales de diciembre · gratis en el navegador · juega a Batman: Begins» con la web y el aviso legal.
- **Cómo se regenera:** se graban los clips con los guiones de `CLIPS_GUIONES` y luego se ejecuta `python scripts/montar_trailer_gl.py CARPETA_CLIPS [h] [v]`. Sale a `difusion/videos/trailer_gl/`.

**Texto para publicar** (TikTok, Reels o Shorts):
> Hal Jordan nunca ha tenido miedo… hasta ahora. Green Lantern (2012), el capítulo 2 del universo DC fan que estamos haciendo, llega a finales de diciembre. Gratis, en el navegador, en PC y en el móvil. Mientras tanto, Batman: Begins ya se puede jugar → dcuniverse.esteveabietardenis.workers.dev
> Proyecto fan sin ánimo de lucro · Personajes © DC Comics / Warner Bros. Discovery
> #greenlantern #halJordan #juegosindie #godot #dccomics #gamedev

**Publicado el 14 dic 2026:** en YouTube, versión horizontal pública (https://youtu.be/GZgCl-3H7Fk). En TikTok, versión vertical pública. Copias comprimidas para subir (HEVC, < 10 MB) en `difusion/videos/trailer_gl/subida/`. En Instagram no se publica desde aquí.

## Shorts de Green Lantern · constructos ilustrados (0.3.10)

Son dos vídeos verticales de 1080×1920 con ritmo de *showcase*: gancho escrito en el primer fotograma, cortes de 1–2 s, cámara lenta en los golpes fuertes y final en acción para que el vídeo enlace al repetirse. Todo el material sale del propio juego (Movie Maker de Godot). La música es la del jefe del juego.

- **s1_anillo** (14 s): «Este anillo crea cualquier arma». Pasa por el puño, el martillo, la espada, la lanza, el escudo, el cañón, la plataforma, el gancho, el propulsor y el vuelo, y cierra con el Coloso y la pregunta «¿Cuál usarías tú?».
- **s2_antes_ahora** (9 s): la pantalla partida enseña los mismos golpes con los constructos vectoriales arriba y los ilustrados abajo. Usa la misma partida grabada dos veces (`sin_arte=1`). Después vienen el martillo ilustrado y el Coloso con «Y sigue mejorando».
- **Cómo se regenera:** se graban los clips como dice la cabecera de `scripts/montar_shorts_gl.py` y se ejecuta `python scripts/montar_shorts_gl.py`. Sale a `difusion/videos/shorts_gl/`.

**YouTube Shorts** (el enlace de la descripción se puede pulsar; fíjalo también como primer comentario)

| Vídeo | Título | Descripción |
|---|---|---|
| s1 | Este anillo crea cualquier arma #shorts | Green Lantern (2012), juego fan gratuito hecho en Godot 4: puño, martillo, espada, escudo, cañón, gancho y propulsor, cada construcción con su golpe. Llega a finales de diciembre; mientras tanto, Batman: Begins ya se puede jugar en el navegador: https://dcuniverse.esteveabietardenis.workers.dev/ · Proyecto fan sin ánimo de lucro. Green Lantern y DC © DC Comics / Warner Bros. Discovery. #greenlantern #gamedev #godot #indiegame #dccomics |
| s2 | Antes vs ahora: los constructos de mi juego de Green Lantern #shorts | Mismo golpe, misma partida: arriba la versión anterior, abajo los constructos ilustrados nuevos. Green Lantern (2012), juego fan gratuito en Godot 4, finales de diciembre. Juega ya a Batman: Begins: https://dcuniverse.esteveabietardenis.workers.dev/ · Proyecto fan sin ánimo de lucro. Green Lantern y DC © DC Comics / Warner Bros. Discovery. #greenlantern #gamedev #godot #devlog #indiegame |

**Orden:** s1 primero y s2 dos días después. A las 48 h mira la retención a los 3 s de cada uno: si gana el *showcase*, repite con el vuelo; si gana la comparativa, repite con el traje de Hal.

## Votación · diseño final de Hal Jordan (A o B)

Es un Short de 28 s en vertical (1080×1920) para que la gente elija el retrato definitivo de Hal en comentarios.

- **Opción A:** ojos blancos de energía.
- **Opción B:** mirada humana con destello verde; es el retrato que lleva ahora el juego.

Las dos se ven en el cuadro de diálogo del propio juego. Para la A se grabó el juramento con `retrato=hal:RUTA`, una opción del ejecutor que sustituye el retrato solo en esa ejecución. Al sustituto no se le aplican las variantes de habla y parpadeo, que son recortes de la imagen original.

- **Estructura:**
  1. Gancho «¿Cuál es el mejor Green Lantern?».
  2. Opción A, y después opción B, cada una con su retrato grande y el plano «en el juego».
  3. Comparativa «¿Estilo cómic o estilo cinemático?».
  4. «¡Vota en los comentarios! ¿A o B?».
  - Los subtítulos aparecen palabra a palabra con las palabras clave en verde y amarillo.
  - No hay voz en off. `--voz archivo.wav` mezcla una locución grabada aparte.
- **No se nombra a ningún actor real.** La B se presenta como «estilo película».
- **Cómo se regenera:** `python scripts/montar_voto_hal.py` (la cabecera explica cómo grabar los clips). Sale a `difusion/videos/voto_hal/`.

**YouTube Shorts**

| Título | Descripción |
|---|---|
| ¿Cuál es el mejor Green Lantern? Vota A o B #shorts | Estamos eligiendo el diseño final de Hal Jordan para Green Lantern (2012), juego fan gratuito hecho en Godot 4. Opción A: ojos de energía pura, look de cómic. Opción B: mirada humana con destello verde, estilo película. ¿Cuál prefieres? Comenta A o B y el más votado entra en la campaña. Mientras tanto, juega gratis a Batman: Begins en el navegador: https://dcuniverse.esteveabietardenis.workers.dev/ · Proyecto fan sin ánimo de lucro. Green Lantern y DC © DC Comics / Warner Bros. Discovery. #greenlantern #haljordan #gamedev #godot #indiegame |

**Calendario (uno al día):**
- **Votación:** publicada el 16 dic 2026.
- **`s1_anillo`:** programado para el 17 dic a las 18:00 (https://youtube.com/shorts/_PXiZcomJO8). Ese mismo día y a la misma hora también sale el Short del Pingüino.
- **`s2_antes_ahora`:** sigue como borrador privado. El 18 dic a las 18:00 ya está programado el Short de Batman del instituto.

Responde a los primeros comentarios y fija uno con «¿A o B?» para animar la votación.

---

## Gameplay del capítulo 1 de Batman: Begins (vídeo largo de YouTube)

Primer vídeo largo de gameplay, para ver si este formato funciona tan bien como los Shorts. Enseña el hub, el menú del juego y el capítulo 1 completo, sin cortes. Es horizontal, a 1920×1080 y 60 fps, y dura unos 4:30.

- **Grabación original:** `videos/brutos/batmancap1.mkv`. No se sube a git.
- **Cómo se regenera:** `python scripts/montar_gameplay_cap1.py`. Sale a `difusion/videos/gameplay_cap1/batman_cap1_gameplay.mp4`.
- **Montaje:**
  - **Hub y menú:** empieza con el paseo por el hub y sigue con el menú del juego. En la grabación el hub no tiene sonido, así que debajo suena `music_explore.ogg` del juego.
  - **Final del capítulo:** corta en el rótulo «Capítulo 1 completado», que se queda congelado 3 s más. El arranque del capítulo 2 no sale.
  - **Seis rótulos** arriba a la derecha, para no tapar los diálogos:
    - Hub (0:01).
    - «¿Tienes ideas? Recomendaciones o comentarios» (0:22).
    - Presentación del capítulo 1 sobre el menú (0:57).
    - «Suscríbete» (1:51).
    - Enlace para jugar (2:51).
    - «Proyecto en desarrollo, habrá mejoras» (3:41).
  - **Pantalla final de 15 s** con la música del menú. Pide suscribirse, jugar gratis, apoyar el proyecto y dejar recomendaciones, y avisa de que habrá mejoras. La mitad derecha queda libre para los elementos de pantalla final de YouTube (botón de suscribirse y otro vídeo).

**Título:** Batman: Begins | Capítulo 1 completo · Juego fan GRATIS en el navegador

**Descripción:**

```
Te enseño el hub DC Multiverse, el menú y el capítulo 1 completo de Batman: Begins, un juego fan 2D de sigilo y combate que se juega gratis en el navegador, sin descargar nada, en PC y móvil.

▶ Juega gratis: https://www.dcmultiverse.app/
▶ También en itch.io: https://deniiissutl.itch.io/batman-begins-fan-game
☕ Apoya el proyecto: https://buymeacoffee.com/deniiissutl

El proyecto sigue en desarrollo: habrá nuevas versiones, mejoras y más capítulos. Déjame en los comentarios qué mejorarías, qué te ha gustado y qué te gustaría ver. Leo todas las recomendaciones.

Si te ha gustado, suscríbete y dale a me gusta para no perderte los siguientes capítulos.

Capítulos
0:00 El hub DC Multiverse
0:54 Menú del juego
1:11 El teatro y el callejón
2:19 Santuario de la Liga de las Sombras
2:50 Prueba 1: sigilo en el santuario
3:24 Prueba 2: duelo con Henri Ducard
4:09 Final del capítulo 1

Código y arte hechos con ayuda de Claude; historia y dirección mías. Hecho en Godot 4.
Proyecto fan sin ánimo de lucro. Batman y DC © DC Comics / Warner Bros. Discovery.

#batman #gameplay #fangame #indiegame #godot #juegosgratis
```

**Comentario fijado:**

```
¿Qué le mejorarías al juego? Estoy preparando nuevas versiones y más capítulos, así que todas las ideas cuentan 👇 Juega gratis aquí: https://www.dcmultiverse.app/
```

**Ajustes al subir:**
- Miniatura: un fotograma del duelo o del santuario con el texto «CAPÍTULO 1».
- Pantalla final: plantilla con «Suscribirse» y «Vídeo más reciente», colocada sobre la mitad derecha.
- Añadir el vídeo a una lista «Batman: Begins».
