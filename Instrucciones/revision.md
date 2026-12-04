REVISIÓN DE QA Y PULIDO INTEGRAL (CAPÍTULOS 1, 2 Y 3 + HUB + AUDIO WEB)

Tienes control total sobre `C:\Users\Usuario\Desktop\JuegosIA\Batman\batman` y `C:\Users\Usuario\Desktop\Universe`. Corrige todos los fallos detectados en pruebas siguiendo estrictamente `CLAUDE.md`, usa Python (`Pillow`, `numpy`, `scipy`) para regenerar sprites/audio donde sea necesario, exporta a Web y sube los cambios a `https://github.com/deniiissutl/DCUniverse.git`.

=================================================================
1. AUDIO EN GITHUB PAGES Y ERROR "FAILED TO FETCH" EN LOCAL
=================================================================
- **Desbloqueo de Audio en Web (GitHub Pages):** En navegadores modernos, WebAudio arranca suspendido hasta la primera interacción del usuario. En `AudioManager.gd` (y en la plantilla HTML de exportación Web si aplica), añade un listener en `_input(event)` que reactive `AudioServer` / `AudioContext` en el primer clic o pulsación de tecla, asegúrate de que los buses de audio estén activos a 44100 Hz y verifica que música ambiente, pasos, golpes y motores suenen en navegador.
- **Solución a "Failed to fetch" al abrir `Universe/index.html` en local (`file://`):**
  - Los navegadores bloquean `fetch()` y `.wasm` cuando se abre un HTML con doble clic (`file://`).
  - En `C:\Users\Usuario\Desktop\Universe\index.html`, envuelve el `fetch` de comprobación para que no lance errores en `file://` y muestra un aviso claro si el usuario intenta abrir el juego de Godot sin servidor local, indicando que use el lanzador local o GitHub Pages.
  - Crea un archivo `C:\Users\Usuario\Desktop\Universe\ABRIR_JUEGO_LOCAL.bat` que arranque automáticamente un servidor HTTP local (`python -m http.server 8080`) y abra `http://localhost:8080/index.html` en el navegador con un doble clic.

=================================================================
2. CORRECCIONES DE ANIMACIÓN, INTERFAZ Y PUESTA EN ESCENA (CAPS. 2 Y 3)
=================================================================
- **Alfred y Lucius Fox deslizando al caminar:** Revisa los scripts de seguimiento de NPC de Alfred Pennyworth (Mansión Wayne) y Lucius Fox (Torre Wayne). Activa su animación de caminar (ciclo de piernas, balanceo de brazos y ligero rebote vertical) siempre que su velocidad horizontal sea distinta de cero (`abs(velocity.x) > 5.0`), volviendo a `idle` al detenerse.
- **Desbordamiento de texto en la Gotham Gazette (Mansión Wayne):** En la interfaz de lectura del periódico en la Mansión Wayne, mete el texto del artículo dentro de un `ScrollContainer` (sin scroll horizontal) y activa `autowrap_mode = TextServer.AUTOWRAP_WORD_SMART` con márgenes internos (`MarginContainer`) para que ninguna línea se salga por la derecha.
- **Eliminar menciones a la altura de Bruce Wayne:** Busca en todos los scripts y diálogos (`.gd`, `.tscn`) cualquier frase donde Bruce mencione medir `"1,96"`, `"1.96"` o `"metros"` y elimínala. La altura debe reflejarse únicamente en la proporción visual de su sprite, nunca dicha en voz alta.

=================================================================
3. MEJORAS DE INMERSIÓN EN EL CAPÍTULO 2 (PRIMERA PATRULLA Y BATCUEVA)
=================================================================
- **Disfraz estilo *Batman: Año Uno* en la primera noche:** Actualiza el sprite de Bruce Wayne y su retrato de diálogo en el Acto 2B (`Chapter2_FirstPatrol.tscn` y `Chapter2_BatcaveWounded.tscn`) para que lleve un **gorro de lana oscuro calado y una cicatriz falsa en la mejilla** sobre su ropa civil oscura, añadiendo una breve línea de diálogo explicando que oculta su rostro para no ser reconocido.
- **Escena de extorsión en el negocio:** Orienta a los bandidos mirando directamente hacia los dueños/civiles del negocio (`flip_h` / `scale.x`) y pon al cabecilla en pose de intimidación agarrando o encañonando al comerciante mientras los civiles muestran postura defensiva hasta que Bruce interviene.
- **Estado del informante e interrogatorio:**
  - Al derrotar a los 3 enemigos, el informante debe empezar **agazapado/acorralado contra la pared** (nunca en pose de estar siendo sujetado en el aire antes de tiempo).
  - Cuando Bruce se acerque y pregunte *"El dinero, ¿a dónde va?"*, alinea a Bruce junto al informante y haz que **lo agarre físicamente de la solapa/cuello** durante toda la frase antes de soltarlo.
- **Murciélagos en la Batcueva:** En `Chapter2_BatcaveWounded.tscn`, tras ser suturado por Alfred, añade una bandada animada de murciélagos (`GPUParticles2D` o sprites animados con aleteo y sonido ambiental) cruzando la bóveda superior de la cueva justo cuando Bruce mira hacia arriba y los menciona.

=================================================================
4. EVOLUCIÓN DEL TRAJE, RETRATO DE BATMAN Y BATMÓVIL 1989 (CAPÍTULO 3)
=================================================================
- **Construcción progresiva del traje con Lucius Fox:** En el Acto 3A/3B (`Chapter3_WayneTower.tscn` y `Chapter3_AppliedSciences.tscn`), cuando Bruce entra con Lucius Fox, el prototipo en el taller NO debe verse todavía como Batman terminado, sino como un **arnés militar sin pintar de Kevlar y fibra de carbono** (sin capa, sin orejas ni emblema). Añade una secuencia interactiva/cinemática donde Lucius trabaja en el terminal y banco de ensamblaje (chispas de soldadura, acople de la capucha, capa y símbolo en el pecho) para que el traje de Batman nazca al final de esa fase antes de la prueba táctica.
- **Mejorar el icono/retrato de diálogo de Batman:** Regenera con Python (`Pillow`) el retrato de Batman (`256x256` PNG) con proporciones de novela gráfica neo-noir mucho más definidas: orejas puntiagudas estilizadas, ceño marcado con lentes blancos luminosos, mandíbula angulosa con sombreado realista y luz de contorno en gris acero (`#8FB3C4`) y dorado envejecido (`#C9A24B`).
- **Física de inclinación en rampas para el Batmóvil:** En `Chapter3_BatmobileTest.tscn`, haz que el chasis del Batmóvil rote suavemente (`lerp_angle`) siguiendo el ángulo de subida de la rampa (aprox. `-20°`), se nivele en el aire durante el salto, incline ligeramente el morro al caer y genere chispas/polvo al aterrizar.
- **Rediseño inspirado en el Batmóvil de 1989:** Usa Python (`Pillow`) para generar un sprite lateral detallado del Batmóvil inspirado en el modelo de **1989**: carrocería larga y estilizada en negro brillante, turbina central delantera en el morro, pasos de rueda esculpidos, cabina baja blindada, alerones traseros en forma de ala de murciélago, ruedas giratorias independientes y llama de postcombustión trasera al acelerar.

=================================================================
5. EXPORTACIÓN WEB Y SINCRONIZACIÓN CON GITHUB
=================================================================
- Prueba las escenas corregidas verificando 0 errores en consola.
- Exporta el proyecto en modo Web (`Thread Support` desactivado) a `C:\Users\Usuario\Desktop\Universe\juegos\batman\index.html`.
- En `C:\Users\Usuario\Desktop\Universe`, haz `git add .`, `git commit -m "Pulido QA Caps 1-3: audio web, animaciones NPC, Año Uno, Batmóvil 1989 y lanzador local"` y `git push` a `https://github.com/deniiissutl/DCUniverse.git`.