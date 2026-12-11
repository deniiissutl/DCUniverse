# Difusión de DC Universe · Batman: Begins

Textos listos para copiar y pegar, y un plan corto para dar a conocer el juego sin hacer spam.

- **Enlace para compartir:** https://dcuniverse.esteveabietardenis.workers.dev/
- **Imagen de previsualización (1200×630):** `Imagenes/Compartir/og_batman_begins.jpg`. Es la que muestran Discord, WhatsApp, X, Telegram o los foros al pegar el enlace. Se genera con `python scripts/generar_imagen_compartir.py` a partir de la captura `batman_tejados.jpg` y del póster; si cambias el diseño, mantén el nombre del archivo y el tamaño, porque `index.html` apunta a él.
- **Aviso que debe acompañar siempre al juego:** *Proyecto fan sin ánimo de lucro. Batman, DC y todos los personajes y lugares relacionados son propiedad de DC Comics y Warner Bros. Discovery. No hay pagos, donaciones ni anuncios.*
- **Sobre el nombre:** *Batman: Begins* coincide con el título de la película de Christopher Nolan (2005). Para no confundir a nadie, y para que te encuentren al buscar, acompáñalo siempre de «juego fan» o «fan game» y deja claro que no está afiliado a DC, a Warner Bros. ni a la película.

> Regla de oro: nunca cobres ni pidas donaciones por el juego. Un proyecto fan gratuito y con el aviso bien visible es lo que menos problemas da con los titulares de derechos. Aun así, cualquier plataforma puede retirarlo si DC/Warner lo pide: guarda siempre una copia del repositorio.

---

## 1. Ficha para itch.io

### Datos de la página

| Campo | Valor |
|---|---|
| **Título** | Batman: Begins (fan game) |
| **URL sugerida** | `deniiissutl.itch.io/batman-begins-fan-game` |
| **Descripción breve** (*Short description or tagline*) | Juego fan gratuito de acción y sigilo: 8 capítulos contra Enygma + Modo Libre en la Batcueva. Se juega en el navegador, también en móvil. |
| **Tipo de proyecto** | HTML (se juega en el navegador) |
| **Estado** | Released (o *In development* si prefieres seguir añadiendo capítulos) |
| **Precio** | **No payments** (sin pagos ni donaciones) |
| **Género** | Action |
| **Idioma** | Español |
| **Entradas** | Teclado, Ratón, Mando (Xbox/PlayStation), Pantalla táctil |
| **Accesibilidad** | Subtítulos, perfiles gráficos configurables, mando táctil con opacidad y tamaño ajustables |

### Descripción completa

```text
BATMAN: BEGINS · DC UNIVERSE FASE 1
Juego fan gratuito · Se juega en el navegador, sin descargas

Lluvia, 1990. Un niño de 8 años ve morir a sus padres en el Callejón del Crimen.
Gotham, 2012. Bruce Wayne vuelve para ser algo más que un hombre.

Batman: Begins es un juego de acción, sigilo e investigación en 2D sobre las
primeras semanas de Batman en Gotham. Entrena con Ra's al Ghul en el Himalaya,
consigue el traje y el Batmóvil con Lucius Fox, desmantela el contrabando del
Pingüino en los muelles, sella tu alianza con Jim Gordon y persigue a Edward Nygma
—Enygma— desde el Museo de Gotham hasta el clímax en Ace Chemicals.

QUÉ TE ESPERA
• 8 capítulos de campaña, cada uno desbloquea el siguiente.
• Combate con golpes, golpe fuerte, contraataque y esquiva.
• Sigilo: escóndete, agáchate y derriba por sorpresa.
• Planeo con la capa y Batgarra para moverte por los tejados.
• Visión Detective para encontrar pistas y resolver los acertijos de Enygma.
• Gadgets: batarangs y bombas de humo.
• Modo Libre al terminar la campaña: recorre la Mansión Wayne y la Batcueva,
  cambia entre Bruce Wayne y Batman, entrena en el simulador y rejuega capítulos.
• La partida se guarda sola en tu equipo.

FUNCIONA EN CASI CUALQUIER EQUIPO
• Tres perfiles gráficos (Alto, Medio y Aula). El perfil Aula está pensado para
  portátiles modestos y ordenadores sin tarjeta gráfica.
• Móvil y tablet: mando táctil multitáctil, juega en horizontal. La primera
  vez, un mini tutorial con flechas te enseña qué hace cada botón.
• Sin instalación, sin cuenta y sin anuncios.

HECHO CON
Godot Engine 4. Programación y arte con Claude (Anthropic); guiones y trasfondo
de DC con ayuda de Gemini (Google). Inspirado en Batman Begins (2005) y
The Batman (2022).

AVISO
Proyecto fan sin ánimo de lucro. Batman, DC Comics y todos los personajes,
nombres y lugares relacionados son propiedad de DC Comics y Warner Bros.
Discovery. Este juego no está afiliado ni respaldado por ellos, ni guarda
relación oficial con la película Batman Begins (2005), en la que se inspira.

Web oficial del proyecto (con el resto de la Fase 1):
https://dcuniverse.esteveabietardenis.workers.dev/
¿Ideas o fallos? Hay un formulario de recomendaciones en la web.
```

### Controles

**PC (teclado y ratón)**

| Acción | Tecla |
|---|---|
| Moverse | `A` `D` (o flechas) · `W` / `S` subir y bajar |
| Correr | `Shift` |
| Saltar / planear (mantener) | `Espacio` |
| Agacharse / sigilo | `C` o `Ctrl` |
| Golpe | `J` o clic izquierdo |
| Golpe fuerte | `K` o clic derecho |
| Contraataque | `L` |
| Esquiva | `Q` |
| Interactuar / derribo | `E` |
| Batgarra | `F` |
| Usar gadget / cambiar gadget | `R` / `Tab` |
| Visión Detective | `V` |
| Pausa | `Esc` o `P` |

También se puede jugar con mando de Xbox o PlayStation.

**Móvil y tablet (táctil, en horizontal)**

- **Izquierda:** stick flotante (aparece donde apoyas el pulgar). A fondo corres; hacia abajo te agachas (y en carrera te deslizas). Botón de sigilo.
- **Derecha:** Salto/Planeo (mantener), Golpe, Golpe fuerte, Contraataque, Esquiva, Batgarra, Gadget y su cambio, Visión Detective e Interacción/Derribo (se ilumina cuando hay algo cerca).
- **Pausa** arriba a la derecha; en las cinemáticas, mantenla para saltar la escena.
- La primera vez que juegas con el mando táctil, un **mini tutorial con flechas** señala cada botón y explica qué hace (se puede saltar).
- En *Configuración → Mando táctil* eliges Auto, Activado o Desactivado, ajustas opacidad y tamaño, y puedes **repetir el tutorial táctil**.

### Etiquetas recomendadas (itch.io admite 10)

`batman` · `fan-game` · `action` · `stealth` · `2d` · `godot` · `html5` · `singleplayer` · `detective` · `spanish`

### Ajustes de la subida HTML5

1. Comprime en un `.zip` el **contenido** de `juegos/batman/` (que `index.html` quede en la raíz del zip, no dentro de una carpeta).
2. Marca **This file will be played in the browser**.
3. *Viewport dimensions*: `1280 × 720`. Activa **Fullscreen button** y **Mobile friendly** con orientación **Landscape**.
4. **SharedArrayBuffer support**: déjalo desactivado (el juego se exporta sin hilos, no lo necesita).
5. Capturas: las cuatro de `Imagenes/Capturas/` + el póster. *Cover image* (630×500): recorta el póster o la imagen de compartir.
6. Guarda la página como **Draft**, pruébala en PC y en móvil y solo entonces cámbiala a **Public**.

---

## 2. Plantilla para comunidades (Reddit, Discord y foros)

Antes de publicar, **lee las normas de cada sitio**: muchos subreddits solo permiten autopromoción un día concreto, con una etiqueta (*flair*) determinada o si participas habitualmente. Publica en cada comunidad una sola vez y responde a los comentarios.

### Versión larga (Reddit, foros)

**Título:**
> He hecho un juego fan de Batman en Godot 4 que se juega gratis en el navegador: 8 capítulos en el Gotham de 2012

**Texto:**
```text
¡Hola! Llevo un tiempo trabajando en un proyecto fan sin ánimo de lucro y por fin
la primera parte se puede jugar entera: Batman: Begins.

Es un juego 2D de acción, sigilo e investigación sobre los primeros pasos de Batman.
Arranca la noche de 1990 en el Callejón del Crimen y sigue en 2012, con un Bruce
recién llegado del entrenamiento con Ra's al Ghul. Son 8 capítulos: el traje y el
Batmóvil con Lucius Fox, los muelles del Pingüino, la azotea con Gordon y, sobre
todo, Enygma (Edward Nygma), que hackea Gotham y te lleva desde el museo hasta
Ace Chemicals.

Al terminar se desbloquea un Modo Libre en la Mansión Wayne y la Batcueva, donde
puedes cambiar entre Bruce y Batman, entrenar y rejugar capítulos.

Está hecho en Godot 4 y se juega directamente en el navegador, sin instalar nada ni
registrarse. Tiene un perfil gráfico para equipos modestos y mando táctil para
móvil y tablet.

Enlace: https://dcuniverse.esteveabietardenis.workers.dev/

Me encantaría saber qué os parece: hay un formulario de recomendaciones en la web
y leo todos los comentarios. Es un proyecto fan sin ánimo de lucro; Batman y DC
pertenecen a DC Comics y Warner Bros. Discovery.
```

### Versión corta (Discord, comentarios)

```text
He terminado un juego fan de Batman hecho en Godot 4: 8 capítulos contra Enygma en
el Gotham de 2012 + Modo Libre en la Batcueva y la Mansión Wayne. Gratis, se juega en
el navegador (también en móvil) y sin descargas 👉 https://dcuniverse.esteveabietardenis.workers.dev/
Proyecto fan sin ánimo de lucro. ¡Cualquier opinión es bienvenida!
```

### Enfoque según la comunidad

| Comunidad | Qué destacar | Dónde |
|---|---|---|
| **Godot** (r/godot, Discord oficial de Godot, foro de Godot) | Lo técnico: exportación web sin hilos, perfiles gráficos y paso de física acotado para equipos modestos, mando táctil multitáctil con tutorial de flechas que nunca tapa el botón señalado. Adjunta un GIF o vídeo corto. | Canal o etiqueta de *showcase* / *selfpromo* |
| **Batman y DC** (r/batman, r/DCcomics, servidores de fans) | La historia: Enygma, Gordon, el Pingüino, la Batcueva. Deja claro que es fan y gratuito. | Solo donde las normas acepten contenido fan; si hay hilo semanal de creaciones, úsalo |
| **Juegos web e indie** (r/WebGames, r/playmygame, r/IndieGaming) | "Se juega en el navegador, sin descargas". El enlace directo al juego. | Hilo principal o *feedback* |
| **Comunidades en español** (r/videojuegos, foros de desarrollo, servidores de Discord hispanos) | Que está hecho en español, por una sola persona, y que buscas opiniones. | Secciones de proyectos propios |

---

## 3. Ideas para YouTube Shorts y TikTok

Formato vertical 9:16 (graba el juego en horizontal y encuádralo, o pon la captura arriba y el texto abajo). Duración de 15 a 25 s. Gancho en los dos primeros segundos y el enlace en la descripción y en un comentario fijado.

**Descripción común:**
```text
Batman: Begins · juego fan gratis hecho en Godot 4. Se juega en el navegador, sin
descargas: https://dcuniverse.esteveabietardenis.workers.dev/
Proyecto fan sin ánimo de lucro. Batman © DC Comics / Warner Bros. Discovery.
#batman #godot #gamedev #indiegame #juegosgratis
```

### 1. Planeo y sigilo (18 s)
- **0–2 s:** Batman salta desde un tejado de Ace Chemicals y abre la capa. *Texto:* «Hice un juego de Batman que se juega en el navegador».
- **2–10 s:** Planeo largo bajo la luna y aterrizaje detrás de un guardia. *Texto:* «Planea…»
- **10–16 s:** Agacharse, acercarse y derribo silencioso. *Texto:* «…y que no te vean».
- **16–18 s:** Póster con el título. *Texto:* «Gratis · enlace en la descripción».

### 2. Visión Detective (20 s)
- **0–2 s:** Pantalla normal, oscura. *Texto:* «¿Ves la pista?»
- **2–4 s:** Activar la Visión Detective: todo cambia de color. *Texto:* «¿Y ahora?»
- **4–15 s:** Escanear la pista y descubrir enemigos a través de las paredes. *Texto:* «Visión Detective, hecha en Godot 4».
- **15–20 s:** Título y enlace. *Texto:* «8 capítulos · gratis en el navegador».

### 3. Enygma y Ace Chemicals (22 s)
- **0–3 s:** Las pantallas de Gotham en verde, la interrupción de Enygma. *Texto:* «Enygma ha hackeado Gotham».
- **3–12 s:** Montaje rápido: museo, guarida bajo la comisaría, llegada a Ace Chemicals. *Texto:* «Del museo… a Ace Chemicals».
- **12–19 s:** Las cuatro pistas y el enfrentamiento final (sin destripar el final). *Texto:* «Cuatro pistas. Tres impactos».
- **19–22 s:** Título. *Texto:* «¿Lo resuelves? Gratis, sin descargas».

### 4. Batcueva y Mansión Wayne (20 s)
- **0–3 s:** Amanecer en la terraza de la Mansión Wayne. *Texto:* «Cuando acabas la historia…»
- **3–10 s:** Bajar a la Batcueva: vitrina del traje y armería. *Texto:* «…se abre el Modo Libre».
- **10–16 s:** Cambiar de Bruce Wayne a Batman y entrar en el simulador. *Texto:* «Bruce o Batman, tú eliges».
- **16–20 s:** Título y enlace. *Texto:* «Batman: Begins · gratis».

### 5. Rendimiento en PC modesto y móvil (16 s)
- **0–2 s:** Un portátil viejo o un móvil abriendo el enlace. *Texto:* «¿Un juego de Batman en ESTO?»
- **2–9 s:** Pantalla dividida: perfil Aula en el portátil y mando táctil en el móvil, jugando con fluidez. *Texto:* «Sin instalar nada. Sin tarjeta gráfica».
- **9–14 s:** Combate rápido con el mando táctil (golpe, contraataque, esquiva). *Texto:* «Mando táctil multitáctil».
- **14–16 s:** Enlace. *Texto:* «Juégalo gratis en el navegador».

**Consejos:** sin música con derechos (usa la biblioteca libre de la propia plataforma o la del juego), subtítulos siempre (mucha gente ve sin sonido) y un vídeo por semana mejor que cinco el mismo día.

---

## 4. Plan de publicación paso a paso

### Antes de compartir nada
1. **Comprobar el despliegue.** Tras el `git push`, espera a que GitHub marque como correctos los checks *Workers Builds: dcuniverse* y *build* (unos minutos) y abre https://dcuniverse.esteveabietardenis.workers.dev/ en una ventana privada.
2. **Probar el juego de cara al público:** en un PC (Chrome o Edge y Firefox) y en un móvil en horizontal. Juega al menos el Capítulo 1 completo y recarga para confirmar que la partida se guarda. En el móvil, comprueba que al empezar aparece el **tutorial táctil con flechas** y que no vuelve a salir al recargar (se repite desde *Configuración → Repetir tutorial táctil*).
3. **Probar la previsualización del enlace.** Pégalo en un chat privado de Discord o de WhatsApp contigo mismo: debe salir la imagen de Batman con el título. Si sale la versión antigua, la plataforma la tiene en caché; con el depurador de Facebook (*Sharing Debugger*) puedes forzar que la vuelva a leer. Comprueba también que la imagen abre en https://dcuniverse.esteveabietardenis.workers.dev/Imagenes/Compartir/og_batman_begins.jpg
4. **Probar el formulario de recomendaciones:** envía una recomendación de prueba desde el móvil y otra desde el PC, y comprueba que llegan a tu correo (revisa también la carpeta de spam). Web3Forms gratuito admite unos 250 envíos al mes.
5. **Probar el botón «Copiar enlace»** en PC y en móvil y pegar el resultado.

### Lanzamiento (primera semana)
6. **Día 1 · itch.io.** Crea la página con la ficha del apartado 1, súbela como borrador, pruébala y publícala. Enlaza desde ahí a la web oficial.
7. **Día 1 · círculo cercano.** Comparte el enlace con amigos y conocidos y pídeles que lo prueben y te digan qué falla. Corrige lo urgente antes de ir a comunidades grandes.
8. **Día 2–3 · Godot.** Publica en la comunidad de Godot con un GIF y el enfoque técnico.
9. **Día 3–5 · juegos web e indie.** Una publicación en una o dos comunidades de juegos de navegador.
10. **Día 5–7 · fans de Batman/DC,** solo donde las normas lo permitan.
11. **A lo largo de la semana:** un Short/TikTok cada dos o tres días, empezando por el de planeo y sigilo.

### Después
12. **Responde a todo** en las primeras horas de cada publicación; eso ayuda más que publicar en más sitios.
13. **Recoge las recomendaciones** del formulario y de los comentarios, y anota lo que se repite.
14. **Publica una actualización** con mejoras basadas en lo que te digan y vuelve a compartir solo entonces, contando qué ha cambiado («versión 6.19: …»). Volver con novedades no es spam; repetir el mismo mensaje sí.

### Qué evitar
- Pegar el mismo mensaje en muchas comunidades el mismo día.
- Publicar en sitios cuyas normas prohíben la autopromoción.
- Mencionar o etiquetar a cuentas oficiales de DC, Warner o de actores.
- Activar pagos, donaciones o anuncios en cualquier plataforma.
- Usar logotipos oficiales nuevos o música con derechos en los vídeos.
