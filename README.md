# DC Universe · Fase 1 — Batman: Begins

**Juego fan gratuito de Batman que se juega directamente en el navegador, sin descargas (PC y móvil).**

### ▶ [Jugar ahora](https://dcuniverse.esteveabietardenis.workers.dev/)

[![Batman: Begins — gratis en el navegador: 8 capítulos, Modo Libre, PC y móvil](Imagenes/Compartir/og_batman_begins.jpg)](https://dcuniverse.esteveabietardenis.workers.dev/)

*Batman: Begins* es un juego 2D de acción, sigilo e investigación sobre las primeras semanas de Batman en Gotham. Empieza en 1990, en el Callejón del Crimen. En 2012, Bruce Wayne vuelve a Gotham, se enfrenta al Pingüino en los muelles y persigue a Enygma desde el Museo de Gotham hasta Ace Chemicals.

- **8 capítulos** de campaña + **Modo Libre** en la Mansión Wayne y la Batcueva.
- Combate con contraataques, **sigilo**, **planeo con la capa**, **Batgarra**, batarangs y **Visión Detective**.
- **Funciona en casi cualquier equipo:** tres perfiles gráficos (también ordenadores sin tarjeta gráfica).
- **Móvil y tablet:** mando táctil multitáctil, con un mini tutorial de flechas la primera vez.
- Teclado y ratón, mando o pantalla táctil. La partida se guarda sola.
- Hecho con **Godot Engine 4** (código fuente en [`fuentes/batman-godot`](fuentes/batman-godot)).

| | |
|---|---|
| ![Planeo sobre los tejados de Ace Chemicals](Imagenes/Capturas/batman_tejados.jpg) | ![El patio de Ace Chemicals con la Visión Detective](Imagenes/Capturas/batman_ace.jpg) |
| ![La Batcueva](Imagenes/Capturas/batman_batcueva.jpg) | ![El estudio de la Mansión Wayne](Imagenes/Capturas/batman_mansion.jpg) |

¿Ideas o fallos? Usa el formulario de recomendaciones de la web o abre una [incidencia](https://github.com/deniiissutl/DCUniverse/issues).

> **Proyecto fan sin ánimo de lucro y no oficial.** Batman, DC y todos los personajes, nombres y lugares relacionados son propiedad de DC Comics y Warner Bros. Discovery. No está afiliado a DC, a Warner Bros. ni a la película *Batman Begins* (2005), en la que se inspira junto a *The Batman* (2022).

## Sobre el proyecto

Tuve una idea hace años, crear mi propio universo de DC Studios, al final es un proyecto que deje algo de lado, pero tiempo después decidí retomarlo, y ahora para presentarlo al mundo, he decidido moverlo a mi sector que es el de la informática.

Para jugar lo único que debes hacer es entrar en el Launcher Hub, y ahí ya podrás jugar a todos los mini proyectos que tengo por ahora creados, hay bastantes en proceso, y todavía me tengo que dar el tiempo de seguir escribiendo.

Créditos: idea, guion y dirección de deniiissutl; programación y arte con Claude (Anthropic); ayuda con los guiones y el trasfondo de DC de Gemini (Google).

## Para desarrolladores

- **Publicar la web en un dominio propio:** guía de ventajas de estudiante (dominio gratis, hosting) y pasos para Cloudflare Pages, Netlify o Azure en [HOSTING_ESTUDIANTE.md](HOSTING_ESTUDIANTE.md). La carpeta que se publica se genera con `sh scripts/preparar_web.sh`.
- **Difusión:** textos para itch.io, comunidades y redes en [DIFUSION.md](DIFUSION.md) y [difusion/PUBLICACIONES.md](difusion/PUBLICACIONES.md). Los vídeos verticales se montan con `python scripts/montar_videos_redes.py` y la imagen para compartir con `python scripts/generar_imagen_compartir.py`.
