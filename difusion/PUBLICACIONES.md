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

La ficha completa (título, descripciones, controles, etiquetas y ajustes HTML5) está en [DIFUSION.md, apartado 1](../DIFUSION.md#1-ficha-para-itchio). Sube el zip de `difusion/itch/` como archivo HTML5. Para la *cover image* (630×500), recorta `Imagenes/Compartir/og_batman_begins.jpg`.
