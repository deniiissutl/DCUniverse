# Historial de versiones — BATMAN: GOTHAM 2012

Versionado semántico `MAYOR.MENOR.PARCHE`. La versión vive en `project.godot`
(`application/config/version`) y se sube con `python herramientas/version.py parche|menor|mayor`.
Cada versión publicada lleva su etiqueta `vX.Y.Z` en git.

- **MAYOR:** cambio de fase del proyecto (6 = remake en Godot 4).
- **MENOR:** capítulo, sistema o combate nuevo / rediseñado.
- **PARCHE:** correcciones y pulido sin contenido nuevo.

## v6.19.4 — Fondo nuevo en la portada
- **Batseñal:** foco difuso sobre las nubes y haz con niebla, sin anillos ni cono de borde duro.
- **Gotham en tres planos** (lejano, medio y tejados cercanos) separados por niebla: torres góticas y art déco, depósitos de agua y ventanas agrupadas. Cada plano es una sola malla (`TitleSkyline`).
- **Luna** con relieve, halo y jirones de nube que la cruzan. Las nubes ya no se rompen en bloques (ruido con hash entero en `title_noise.gdshaderinc`).
- **Cornisa (`TitleLedge`):** el Batman del juego en silueta, con luz de contorno desde la luna.
- **Lluvia en tres cortinas** con tamaño, inclinación y opacidad variables, rachas de viento y humo a ras de tejados.
- **Viñeta direccional** bajo el menú y la columna de capítulos. La maquetación no cambia.
- El fondo vive en `TitleBackground` y se adapta a ultrawide y a los perfiles Medio y Aula.

## v6.19.3 — Pantalla de carga web en dos fases
- **Splash:** logo de DC monocromo sobre negro (1,8 s de fundido) mientras el motor se descarga en segundo plano.
- **Carga:** Batman sobre la gárgola a pantalla completa, título en imagen, barra fina con el porcentaje real y franja inferior oscura. Fuera el emblema, los corchetes, las frases rotatorias y el SVG del aviso de girar el móvil. Imágenes en `juegos/batman/carga/`.

## v6.19.2 — Dominio propio del Hub
- **«Volver al Hub» dentro de otra web** (itch.io, Game Jolt): abre `https://www.dcmultiverse.app/`, el dominio propio del Hub, en vez de la dirección de `workers.dev` (que sigue funcionando).

## v6.19.1 — Preparado para itch.io
- **«Volver al Hub» dentro de otra web:** cuando el juego va incrustado en un iframe (itch.io
  u otra página), el botón del menú y el enlace de la pantalla de error abren el Hub publicado
  en otra pestaña en lugar de una ruta relativa que allí no existe.
- Prueba nueva: escenario `clip` (tejados, detective, enygma, batcueva, movil) para grabar
  vídeos con el Movie Maker de Godot (`--write-movie`), usado en los vídeos para redes.

## v6.19.0 — «Batman: Begins» y mini tutorial del mando táctil
- **Nuevo título: BATMAN: BEGINS** (antes *Batman: Gotham 2012*) en la portada, los
  créditos, la pantalla de completado, la pantalla de carga web y el Hub.
- **Aviso de proyecto fan** visible en la portada y en la pantalla de completado. Los créditos
  aclaran que no está afiliado a DC, a Warner Bros. ni a la película de Christopher Nolan.
- **Mini tutorial táctil (`TouchTutorial`)** la primera vez que el mando táctil aparece en
  partida (móvil, tablet o mando «Activado»):
  - Pausa el juego, oscurece la escena y, en 10 pasos, señala con **flechas doradas
    animadas** la palanca, el sigilo, el salto/planeo, los golpes, el contraataque y la
    esquiva, el batarang y su cambio, la Batgarra, la Visión Detective, la acción/derribo
    y la pausa. Cada paso lleva una etiqueta breve.
  - El control señalado late con un anillo. La etiqueta se coloca buscando en una rejilla
    de posiciones: nunca tapa el control señalado, deja sitio para la flecha y evita
    tapar los demás. Textos y flechas escalan con el píxel CSS del dispositivo
    (probado en ventanas de móvil 19,5:9 y de tablet 4:3).
  - Avanza con «Siguiente» o tocando el control señalado; «Saltar tutorial» o Esc lo cierran.
    Los controles que aún no se tienen avisan de que se desbloquean más adelante.
  - Se guarda como visto en `user://ajustes.json` (`touch_tutorial_done`). Se repite con
    **Configuración / Pausa → «Repetir tutorial táctil»**.
- Prueba nueva: `tutorial_tactil` (acepta `movil=1` y `tablet=1`), con captura de cada paso,
  comprobación de que la etiqueta no tapa el control, guardado, repetición y salto.

## v6.18.0 — Bajos requisitos y mando táctil para móviles y tablets
- **Mando táctil (`TouchControls`)**, con el mismo mapa de acciones que el teclado y el mando:
  - **Izquierda:** stick flotante (aparece donde se apoya el pulgar). En horizontal mueve a
    Batman y a fondo corre. Hacia abajo se agacha, y en plena carrera se desliza. Abajo del
    todo baja de una pasarela y arriba sube. Un botón de sigilo deja a Batman agachado.
  - **Derecha:** Salto/Planeo (mantener), Golpe, Golpe fuerte, Contraataque, Esquiva,
    Batgarra, Gadget (el botón muestra el batarang o el humo con sus cargas) y su cambio,
    Visión Detective e Interacción/Derribo. Este último se ilumina cuando hay algo cerca.
  - **Pausa** arriba a la derecha. En cinemáticas se convierte en «saltar escena»: hay que
    mantenerla y un anillo dorado muestra el progreso.
  - **Multitáctil real:** cada dedo controla un solo botón, así que se puede moverse y
    saltar, golpear o contraatacar a la vez sin que nada se quede pegado. Al pausar o al
    entrar en una cinemática se sueltan todas las acciones.
  - El toque ya no golpea por error: con el dedo, el clic emulado deja de contar como
    ataque y vuelve a contar al usar un ratón de verdad.
  - Los botones de habilidades que aún no se tienen (Capítulos 1 y 2) aparecen atenuados.
  - Los textos de ayuda nombran los botones táctiles («Acción», «Garra»…) en vez de teclas.
- **Visibilidad del mando** (Configuración y Pausa → «Mando táctil»):
  - **Auto:** aparece en móviles y tablets y en cuanto se toca la pantalla. Se retira al
    usar el teclado, el ratón o un mando.
  - **Activado** o **Desactivado**.
  - Deslizadores de **opacidad** y **tamaño**. El tamaño se adapta a la densidad de la
    pantalla y nunca invade la pausa ni la mitad del ancho.
- **HUD adaptado al mando:** los vitales suben bajo el objetivo y la rueda de gadgets se
  integra en su botón. El combo y los subtítulos se apartan de los pulgares.
- **Bajos requisitos:**
  - Móviles y tablets arrancan en **Medio**. Con 2 núcleos o menos, o 2 GB de memoria o
    menos, arrancan en **Aula**. Sigue la detección de `llvmpipe` y SwiftShader, y la
    elección manual siempre manda.
  - Partículas: un 45 % en Medio y un 10 % en Aula.
  - La física, a paso fijo de 60 Hz, encadena como mucho 8, 6 o 5 pasos por fotograma
    (Alto, Medio y Aula), para no entrar en la espiral de «menos FPS → más física».
  - Los personajes fuera de cámara no recalculan su esqueleto ni se redibujan en cada
    fotograma.
  - El indicador de visibilidad consulta a los enemigos 6 veces por segundo.
  - Interpolaciones de los actores de cinemática acotadas, para que no se pasen con FPS
    muy bajos.
  - Los ajustes se guardan en disco una sola vez al soltar los deslizadores.
- **Web (móvil y tablet):**
  - Al primer toque, el juego pasa a pantalla completa y bloquea la orientación en
    horizontal donde el navegador lo permite.
  - En vertical aparece el aviso «Gira el dispositivo».
  - Sin scroll, rebote, zoom ni menú de pulsación larga, y el lienzo usa `100dvh` y
    `viewport-fit=cover`.
- Prueba nueva: `tactil`, con stick y salto simultáneos, agacharse, golpe, sigilo, pausa,
  modos Auto/Activado/Desactivado y capturas. Acepta `movil=1`, una ventana de 19,5:9.

## v6.17.0 — Bloqueo progresivo de capítulos y guardado local por equipo
- **Progresión bloqueada:** en un ordenador o navegador sin partida solo está abierto el
  **Capítulo 1**. Los capítulos 2 a 8 aparecen con candado y la etiqueta «BLOQUEADO»
  («Completa el Capítulo N para desbloquearlo»), sin poder lanzarse. Completar un capítulo
  desbloquea el siguiente y lo carga, y el Capítulo 8 abre el **Modo Libre**. El selector de
  la portada, el de la pausa y el del Bat-Ordenador muestran el mismo estado. Los enlaces
  directos del Hub (`?capitulo=N`) tampoco saltan el bloqueo.
- **Guardado local por equipo** (`CampaignManager`): capítulos completados, último capítulo
  desbloqueado (`unlocked`), capítulo en curso y Modo Libre en `user://campaign_save.cfg`
  (IndexedDB en la web, con copia en `localStorage`). Las partidas antiguas se migran sin
  perder nada de lo que ya se había jugado.
- **Configuración → «Borrar progreso local»**, con confirmación: borra el guardado de ese
  equipo o navegador y vuelve a dejar solo el Capítulo 1.
- El atajo de pruebas (todo desbloqueado) ya no se guarda nunca en disco. Las pruebas
  automáticas copian y restauran la partida real del equipo.
- **Revisión integral:**
  - Enlace 1 → 8 sin pantallas negras largas (imagen visible en menos de 0,75 s).
  - Del Capítulo 8 a los créditos y luego al Modo Libre o al menú principal.
  - Canon: cronología de dos o tres semanas, sin Superman, Metrópolis, Joker ni Napier;
    créditos y aviso legal.
  - Mapa con el punto de ubicación, fichas separadas de Thomas y Martha Wayne y vitrina 1:1.
  - Autodetección de `llvmpipe`, SwiftShader y Microsoft Basic Render en el modo Aula, y
    cambio entre los tres perfiles sin perder el control.
- Pruebas nuevas: `bloqueo` (equipo nuevo, desbloqueo, recarga del disco y borrado) y
  `cadena` (capítulos 1 → 8 con el bloqueo real).

## v6.16.0 — Traje definitivo en el Batman jugable y en la cámara de Lucius Fox
- **Batman jugable (HeroRig):** piezas PNG redibujadas con el diseño de la vitrina por el
  nuevo `herramientas/traje_rig.py` (`python herramientas/generar_sprites.py batman`):
  - Placas balísticas facetadas en grafito `#242A34` sobre Kevlar negro carbón, con biseles
    de alto contraste y contraluz acero `#8FB3C4` para que la silueta se recorte en los
    escenarios más oscuros (muelles con lluvia, Ace Chemicals).
  - Murciélago en el pecho con hilo de dorado envejecido `#C9A24B`, cinturón dorado con
    bolsillos rectangulares y hebilla con murciélago.
  - Hombreras segmentadas, codera, guanteletes con 3 cuchillas, rodilleras hexagonales,
    espinilleras segmentadas y botas tácticas con hebillas; capucha de planos angulosos.
  - Capa con pliegues de sombra dura y contorno acero más marcado.
  - Mismas medidas de pieza: animaciones y física de la capa sin cambios (longitud máxima
    exacta a 10, 15, 20 y 60 FPS).
- **Poses:** el lanzamiento de la Batgarra y la carga del golpe fuerte abren el codo y
  separan el brazo de la capucha, con el torso cargando hacia delante.
- **Capítulo 3B · Cámara acorazada de Lucius Fox:** el maniquí muestra el traje definitivo
  en cada fase (arnés sin pintar → capucha → capa → pintura con emblema y cinturón dorado) y
  la pared del fondo tiene los **planos frontales del traje**, un holograma cian que el
  barrido de pintura colorea de arriba abajo. El marcador de interacción sube sobre el
  maniquí.
- Pruebas nuevas: `batrig` (poses y fases de montaje; acepta `perfil=`), `batoscuro`
  (muelles y Ace Chemicals en los 3 perfiles) y `camara3b`.

## v6.15.1 — Traje de la vitrina redibujado en 2D (sin Blender)
- **Vitrina de la armería:** el render 3D se sustituye por una **ilustración 2D vectorial**
  de alta definición generada por `herramientas/traje_vitrina.py` (Pillow + NumPy,
  supermuestreo 4× y reducción LANCZOS a 512×1024 con alfa). Calca la silueta, la altura
  y las proporciones del traje de referencia, con acabado *animated series / Arkham*:
  - Capucha esculpida con planos angulosos (ceño, pómulos, tabique, mandíbula del maniquí
    oscuro), orejas afiladas y lentes blancas con brillo interior; cuello corto con gola.
  - Placas balísticas facetadas en grafito `#242A34` sobre negro carbón `#101318`, con
    biseles metálicos, micro-textura de Kevlar y murciélago en relieve con hilo dorado
    `#C9A24B`.
  - Hombreras segmentadas, codera, guanteletes con 3 cuchillas, rodilleras hexagonales y
    botas tácticas con hebillas de acero.
  - Cinturón de dorado envejecido con hebilla central y compartimentos rectangulares.
  - Capa pesada con pliegues verticales y luz de contorno fría `#8FB3C4`.
- El traje (escala 1:1 con Bruce, 212 px) apoya ahora en el pedestal de la vitrina, que se
  dibuja siempre; la textura usa `TEXTURE_FILTER_LINEAR_WITH_MIPMAPS`.
- La prueba `vitrina` captura también la vitrina vacía.

## v6.15.0 — Vitrina del traje 1:1, Thomas y Martha Wayne por separado y mapa táctico de Gotham
- **Vitrina de la armería (Batcueva, Modo Libre y 8A):** la armadura prototipo
  **WayneTech NS-9** es ahora un modelo 3D (casco táctico con visor, placas de grafito sobre
  Kevlar, galones dorados, cinturón con bolsillos, hombreras dobles, guanteletes con aletas,
  botas reforzadas y capa) renderizado con Blender/Cycles por `herramientas/blender_ns9.py`
  y reducido a `assets/sprites/props/batsuit_display.png` (512×1024, con mipmaps) por
  `herramientas/traje_vitrina.py`.
  - Escala **1:1**: mide exactamente lo mismo que Bruce Wayne (212 px), con la suela en el
    suelo.
  - Vitrina más ajustada (184×300), **foco cenital** con cono de luz y charco en la base, y
    cristal con **reflejos diagonales** que barren despacio (estáticos en Aula).
- **Thomas Wayne y Martha Wayne, fichas separadas** en el Bat-Ordenador y en
  «Expedientes» de la pausa:
  - Thomas: cirujano jefe, filántropo e impulsor de la Fundación Wayne.
  - Martha: filántropa, defensora de orfanatos y hospitales; retrato nuevo con el pelo
    oscuro recogido y ondulado, abrigo oscuro y collar de perlas.
  - La rejilla de personajes pasa a 4 columnas (10 fichas).
- **Mapa táctico de Gotham** (`GothamMap`) en «2 Mapa de Gotham» de la pausa (capítulos y
  Modo Libre) y en la pestaña nueva **MAPA** del Bat-Ordenador:
  - Cartografía generada por `herramientas/mapa_gotham.py`: Costa Norte / Bristol, Isla
    Norte, Isla Central, Isla Sur e Isla Arkham, canales, puentes colgantes, manzanas y
    distritos.
  - 12 puntos de interés con ficha táctica (ratón o ← →).
  - **Punto azul `#2E86FF`** con halo de radar y «UBICACIÓN ACTUAL» según el capítulo y la
    parte, o según la zona del Modo Libre (Batcueva / Mansión). El Himalaya se indica como
    «fuera de Gotham».
  - Sustituye al antiguo esquema del East End.
- Pruebas nuevas: `vitrina` (escala 1:1; acepta `perfil=`) y `mapa` (ubicaciones, fichas y
  pestaña del Bat-Ordenador).

## v6.14.1 — Pantalla de elección tras los créditos
- **Guardado inmediato:** al cerrar el Capítulo 8, la campaña completada y el Modo Libre
  desbloqueado se guardan en disco (y en `localStorage` en la web) *antes* de los créditos
  (`CampaignManager.mark_story_complete()`): el progreso no se pierde aunque se cierre el
  navegador a mitad de ellos.
- **`Credits.tscn` (nuevo):** los créditos son ahora una escena propia
  (`CampaignManager.show_credits(after_story)`). Al terminar o al saltarlos aparece un panel
  centrado (`#07080B` con marco dorado):
  - **Tras el Capítulo 8:** «HISTORIA COMPLETADA · MODO LIBRE DESBLOQUEADO», con
    «PERMANECER EN MODO LIBRE», que entra en el Modo Libre por el ascensor de la Batcueva,
    o «SALIR AL MENÚ PRINCIPAL».
  - **Desde la portada:** solo «VOLVER AL MENÚ».
- Portada: botón nuevo **Créditos**.
- Pruebas: `8b` comprueba el guardado previo y el panel (`salida=menu` para el otro botón);
  hay una prueba nueva, `creditos`.

## v6.14.0 — Capítulo 8 (epílogo y créditos) y Modo Libre en la Mansión Wayne y la Batcueva
- **Capítulo 8 jugable (2 partes):**
  - **8A · Batcueva · Regreso y reflexión:** el Batmóvil vuelve a la cueva tras entregar a
    Nygma al GCPD y Bruce se quita la capucha (cabeza descubierta nueva en el rig de Batman).
    Recorrido por la cueva mejorada: vitrina de trofeos (paraguas trucado de Cobblepot, módulo
    verde de Enygma y la bala del .38), armería con el traje y los gadgets, y simulador de
    combate con hologramas en 2 rondas. En la Batcomputadora, Alfred advierte que Nygma
    conoce su identidad y Bruce explica que su ego narcisista es el candado que guarda el
    secreto. Se cierran los expedientes de Cobblepot, el GCPD y Nygma, y se activa el
    «Protocolo final».
  - **8B · Mansión Wayne · Amanecer en Gotham:** Bruce con traje civil recorre la mansión al
    amanecer hasta la terraza. Alfred le plantea un último acertijo cuya respuesta es «la
    esperanza». Siguen los créditos.
  - Sin referencias a Superman ni a Metrópolis.
- **Créditos:** historia, idea, guion y dirección de deniiissutl; programación, arte y
  desarrollo con Claude (Anthropic); ayuda con los guiones y el trasfondo de DC de Gemini
  (Google). Indican la inspiración en *Batman Begins* (Nolan, 2005) y *The Batman* (Reeves,
  2022) y aclaran que los personajes pertenecen a DC Comics / Warner Bros. Discovery: es el
  proyecto sin ánimo de lucro de un fan. Se saltan manteniendo pulsado E.
- **Modo Libre (`FreeRoam.tscn`):** se desbloquea al completar el Capítulo 8 y aparece en
  la portada como «Modo Libre · Mansión y Batcueva». Hasta entonces se muestra el aviso
  «Completa el Capítulo 8». Tras terminar la historia, «Continuar» lleva al Modo Libre.
  - **Mansión Wayne:** terraza bajo la lluvia con el skyline de Gotham, biblioteca y galería
    (vitrinas de la familia y del viaje 1998-2011), gran salón con escalinata, candelabros,
    ventanales con lluvia y el retrato de Thomas y Martha Wayne (con reflexión), y el
    estudio con chimenea, escritorio, vestidor y el reloj de pie que baja a la Batcueva.
  - **Batcueva mejorada:** pasarelas, cascada, Batmóvil en su plataforma, trofeos, armería,
    simulador de 3 rondas y ascensor a la mansión.
  - **Cambio de identidad** entre Bruce Wayne y Batman en el vestidor o en la armería.
  - **Alfred** con frases rotativas, distintas si Bruce lleva el traje.
  - **Bat-Ordenador estilo LEGO**, con tres pestañas: CAPÍTULOS (rejugar cualquier
    capítulo), PERSONAJES (ficha con retrato, primera aparición y biografía de cada
    personaje) y CASOS (todos los expedientes).
- **Rendimiento:** probado en los 3 perfiles. Las tres escenas van a 60 FPS, salvo la
  entrada del Batmóvil en el 8A, que baja a 51–55 FPS. En Aula no hay luces activas.
- Correcciones: el HUD ya no falla cuando Bruce no lleva gadgets
  (`GameState.current_gadget()` con la lista vacía).
- Pruebas nuevas: `8a`, `8b`, `cap8`, `libre` y `c8perf`.

## v6.13.1 — Selector de capítulos nivelado, cronología de semanas, gárgolas ancladas y derribo aéreo
- **Selector de capítulos (portada):** panel centrado en vertical, filas más compactas y un
  bloque de sinopsis de alto fijo: «JUGAR CAPÍTULO» no se mueve al cambiar de capítulo y
  conserva ~100 px de margen inferior incluso con la sinopsis del Capítulo 4. Fuera la
  etiqueta «2012 · 3 ESCENAS» junto al botón y el tooltip negro de cada fila.
- **Encuadre de cámara (4A, 4B y 7A):** el límite inferior de la cámara (220 px) dejaba a
  Batman con los pies al 80 % de la pantalla, sobre el HUD. Ahora el suelo queda a ~740 px.
- **Cronología:** Batman lleva apenas dos o tres semanas en activo. Corregidas las líneas
  de Enygma en 6C, 7A, 7B y 7C que hablaban de «un año»; regla añadida a `CLAUDE.md`.
- **Gárgolas del 7A:** las tres atalayas de los tejados descansan sobre chimeneas de
  ladrillo con flejes de acero, ménsula de piedra y zapata atornillada al tejado.
- **Derribo aéreo / desde gárgola:** un disparo a mitad del derribo dejaba al secuaz
  bloqueado en el suelo sin contar como abatido (fase del 7A atascada en «1/4»). Batman ya
  no puede ser interrumpido durante un derribo; si algo lo corta, el KO se completa igual, y
  el enemigo tiene una red de seguridad que lo abate si el derribo queda a medias. El KO
  libera además el turno de ataque del director de combate.
- **Compuerta «PASARELA CENTRAL» (7B):** la compuerta de la torre (de suelo a techo) se
  dibujaba por delante del marco, el rótulo y el marcador. Ahora llega solo hasta la
  plataforma de salida, va por detrás y, al abrirse, se recoge dentro de su marco.
- Pruebas nuevas: `selector`, `garg7`, `derribo7` y `puerta7b`.

## v6.13.0 — 3 perfiles de rendimiento con autodetección y capa sin estiramientos
- **Capa de Batman:** la física de tela ya no se estira al correr y cambiar de sentido
  con FPS bajos. Paso de tiempo acotado (`sim_delta ≤ 1/30 s`) con hasta 4 subpasos e
  interpolación del anclaje, velocidad por punto limitada, 6 iteraciones de relajación
  y una restricción final estricta (`max_segment_length`) desde el hombro: la capa
  nunca supera su longitud anatómica (127,5 px). Prueba `escenario=capa` a 10/15/20/60
  FPS (antes llegaba a 500–22 000 px).
- **Tres perfiles gráficos** en Configuración y en Pausa (cada pulsación pasa al
  siguiente, con indicador de 3 barras), guardados en disco y aplicados en caliente:
  - **Alto · PC con GPU:** mundo a 1920×1080, luces 2D con sombras, destellos,
    post-proceso completo, niebla y partículas al 100 %.
  - **Medio · portátil / integrada:** mundo a 1280×720, partículas al 50 %, sin sombras,
    destellos aditivos ni post-proceso pesado.
  - **Aula · Sin GPU (llvmpipe):** mundo a 960×540, sin luces 2D, sombras ni niebla,
    viñeta solo con Visión Detective o daño, lluvia y chispas al 15 % con trazos opacos
    simples y sin MSAA.
  - El HUD, los menús y los diálogos se siguen dibujando a resolución nativa.
- **Autodetección:** al arrancar se lee el adaptador (`RenderingServer` y, en web, el
  renderizador real de WebGL y el aviso «failIfMajorPerformanceCaveat»). Con `llvmpipe`,
  `SwiftShader`, `Software` o *Microsoft Basic Render Driver*, y sin elección manual
  previa, arranca en **Aula · Sin GPU** (marcado «Auto»). Los ajustes antiguos «Bajo»
  pasan a Aula.
- Prueba `escenario=perfiles`: cambio en caliente desde Pausa, HUD y control intactos.

## v6.12.0 — Bugs del Cap. 6–7, nueva Visión Detective y arquitectura de Ace Chemicals
- **Huida del Cap. 6:** el temporizador baja a **40 s** exactos (diálogos ajustados).
- **Transición 6→7 sin pantalla negra:** fundidos de 0,4 s y el 7A arranca al momento;
  el cierre del Cap. 6 ya no dice «Próximamente» y el selector marca el Capítulo 7
  como **DISPONIBLE**.
- **Visión Detective rediseñada (contraste semántico):** fondo azul nocturno apagado
  (`#0B1622`); pistas, paneles y válvulas en ámbar (`#FFB703`) con contorno, rombo
  pulsante y texto de interacción al acercarse; cables y tuberías cian (`#00F5D4`)
  animados desde cada pista/válvula hasta la puerta o el sistema que desbloquean;
  enemigos en rojo (`#E63946`); ácido y cubas en verde ácido (`#38B000`). Contador
  «PISTAS / VÁLVULAS / PANELES / NODOS: X/Y» junto a «VISOR ANALÍTICO».
- **Enemigos congelados y ácido:** los enemigos derrotados apagan física, colisiones y
  máquina de estados y no vuelven a moverse; los guardias tienen límites de patrulla y
  no se asoman a los bordes; los de azotea ya colisionan con plataformas elevadas (antes
  caían al canal). Cualquier enemigo que toca el ácido se disuelve al instante. Al
  morir en el 7C, los noqueados siguen en el suelo.
- **Compuerta de la pasarela (7B):** bajada a la plataforma del nivel 5, con escalera
  metálica de acceso, luz de estado y rótulo «PASARELA CENTRAL ▸».
- **Arquitectura de Ace Chemicals:** adiós al «cubo». Planta por capas con parallax:
  chimeneas con vapor iluminado y balizas, depósitos cilíndricos con escaleras
  helicoidales, esferas, celosías de acero, racks de tuberías y pasarelas colgantes
  sobre el resplandor del ácido; el gran cartel de neón **ACE CHEMICALS** (con la «?»
  de Enygma) y la **Batseñal** en las nubes. Interiores de la torre y la sala de la
  pasarela con estructura, cubas y mirillas de nivel. Escena final de entrega al GCPD
  rediseñada: edificio de administración bajo el cartel, verja, garita, concertina,
  depósitos, chimeneas y patrullas con luces reflejadas en la calzada mojada.
- **Rendimiento:** lo estático se dibuja una vez; el vapor usa sprites suaves con
  descarte fuera de cámara y en Modo Rendimiento todo lo animado va a 10 Hz.

## v6.11.0 — Capítulo 7 completo: el clímax en Ace Chemicals
- **Auditoría previa:** verificados en código y con pruebas automáticas los arreglos
  de v6.9.1/v6.10.0 (control tras derrotar a Enygma, transiciones de ≤0,6 s,
  posturas de agachado y planeo, huida de 48 s con 20 s de margen). La huida del
  Cap. 6 enlaza ahora directamente con el Capítulo 7.
- **7A · Perímetro industrial (23:40 HRS):** llegada bajo la lluvia con Enygma en la
  megafonía y Gordon por radio (14 operarios retenidos). Patio con focos que barren
  el suelo (el humo los ciega), fugas de vapor tóxico y mercenarios armados; cuatro
  pistas forenses con la Visión Detective (cisterna, válvula precintada, fibra de
  emisión y credencial) y deducción del plan. Tejados con francotiradores, Batgarra,
  planeo obligatorio sobre el canal de vertidos y escotilla de mantenimiento.
- **7B · Torre de Mezclas (23:52 HRS):** sala de bombas en sigilo o combate y el
  protocolo de sobrecarga: manómetro hacia la línea roja, subida por seis plataformas
  con la Batgarra sobre las cubas y seis válvulas: la Visión Detective muestra en
  ámbar las cuatro que llevan presión a la chimenea; un Batarang las bloquea y los
  señuelos disparan la presión. Al límite crítico, nube de ensayo y reintento.
- **7C · Enfrentamiento definitivo (23:56 HRS):** combate de tres fases en la pasarela
  central, derrota canónica en tres impactos. Fase 1: torretas y paneles de la cabina;
  fase 2: pasarela electrificada, nodos colgantes y oleada con un bruto; fase 3: el
  acertijo final («Si me compartes, dejo de existir») con la emisión en marcha.
- **Cierre:** Enygma amenaza con pulsar el botón de la emisión, pero su narcisismo lo
  traiciona (decisión: llamarle el farol o apelar a su ego). Batman apaga la planta y
  lo entrega esposado a Jim Gordon y al GCPD en la puerta de Ace Chemicals; tarjeta
  de enlace con el Capítulo 8 · Epílogo en la Batcueva (anunciado en el menú).
- Puntos de control al inicio de cada tramo, nuevas pistas y documentos, nuevos
  interlocutores en el `CinematicManager` y pruebas `7a`, `7b`, `7c`, `cap7`,
  `c7bajo` (Modo Rendimiento: sin sombras, 60 fps), `cp7` y `menu7`.

## v6.10.0 — Huida de la guarida (Cap. 6C) reajustada y deslizamiento
- **Nuevo movimiento: deslizamiento.** Agacharse en plena carrera hace que Batman se
  deslice ~0,6 s con el cuerpo recostado y la cápsula de colisión reducida; si
  sigue bajo un obstáculo, continúa deslizándose hasta poder levantarse.
- **Recorrido de escape ampliado (~30-35 s de acción continua):** carrera con
  bastidores caídos, dos compuertas blindadas que bajan del techo (solo se pasan
  deslizándose), el foso electrificado y un derrumbe que corta el pasillo: subida
  encadenando tres anclajes de Batgarra hasta la pasarela de mantenimiento. En el
  pozo, la rejilla de seguridad de las calderas solo cae reventando su cierre con
  un Batarang. Alfred avisa la primera vez que aparece cada obstáculo.
- **Contrarreloj de 80 s a 48 s** (pozo desde punto de control: 26 s). Un recorrido
  perfecto en la prueba automática tarda 26,9 s y deja 20,8 s de margen; los
  diálogos de Enygma, Alfred y Batman citan los nuevos tiempos.
- **Últimos 10 s:** micro-temblores de cámara, polvo y cascotes cayendo alrededor
  (de decorado, sin daño), pitido por segundo, latido en los últimos 5 s y alarma
  acelerada; la barra del temporizador parpadea en rojo desde los 10 s.

## v6.9.1 — Correcciones tras las pruebas del Capítulo 5/6
- **Control bloqueado tras derrotar a Enygma (y en toda cinemática):** mientras hay
  una cinemática, Batman queda fijado aunque algo intente soltarlo (reaparecer tras
  una muerte, una ventana de deducción que se cierra o escenas que lo desbloqueaban
  a mitad). Durante una cinemática no recibe daño, y en la Sala Central una muerte
  tras la caída de Enygma ya no reabre el combate. Al terminar una parte, el
  jugador queda inmóvil hasta que carga la escena siguiente.
- **Transiciones entre capítulos ágiles:** los fundidos a/desde negro se limitan a
  0,6 s (cambio de escena 0,4 s / 0,5 s), los rótulos de capítulo a 2,6 s, y la
  cinemática final ya no espera a recoger las franjas tras tapar la pantalla.
  Rótulo → Capítulo 6 visible: de 7,7 s a 3,5 s; negro puro tras el rótulo: de
  2,9 s a 0,5 s.
- **Rostro de Enygma en la señal pirata rediseñado** (pantallas de la Sala Central y
  monitores de la guarida): holograma de neón con silueta casi negra, contorno con
  resplandor por capas, bombín ladeado, antifaz con ojos encendidos, sonrisa torcida,
  solapas del traje, líneas de barrido y fallos de señal; los marcos de la pared de
  monitores cortan la imagen.
- **Postura de sigilo:** centro de gravedad bajo, torso volcado hacia delante,
  rodilla trasera casi en el suelo y mano lejana apoyada; la capa se pega a la
  espalda, envuelve los hombros y descansa en el suelo sin atravesarlo.
- **Postura de planeo:** cuerpo casi horizontal, piernas juntas detrás con los pies
  en punta, brazos abiertos hacia atrás sujetando los extremos de la capa, que se
  abre en alas de murciélago festoneadas, y ligera oscilación vertical con el viento.
- Pruebas: escenarios `poses`, `enygma_tv` y `transicion` en `pruebas/Runner.tscn`.

## v6.9.0 — Capítulo 6: El gran giro bajo la comisaría
- **Cierre del Capítulo 5 reescrito:** fuera el alquiler de Cobblepot y la patrulla
  corrupta que se llevaba a Nygma. Ahora Alfred completa la triangulación de la señal
  maestra del hackeo de WayneTech (nodo central bajo la comisaría central del GCPD, en
  los niveles sellados del viejo metro), Enygma se burla de que el verdadero juego
  estaba bajo los pies de Gordon y huye tras una cortina de humo verde; Batman ordena
  a Gordon por radio bajar al subsuelo. Documento «doc_enygma» actualizado.
- **6A · Comisaría central:** encuentro con Gordon en las calderas y el archivo muerto;
  Visión Detective para seguir la fibra robada de WayneTech hasta un archivador falso;
  cerradura electrónica tras un panel; sensores de proximidad (agacharse reduce su
  alcance, el Batarang los neutraliza una vez revelados); estación clausurada de la
  línea 3 con 4 mercenarios, miedo y opcional sin alarma; dos relés ocultos tras
  rejillas y compuerta blindada de la guarida.
- **6B · Guarida de Enygma:** servidores y monitores en esmeralda y oro mate. Relés
  reales y señuelos que descargan (seguir el circuito correcto), foso electrificado con
  columnas de voltaje en ciclo cruzado con la Batgarra, bastidor arrancado con la
  Batgarra para cortocircuitar la rejilla, oleada en la sala de vigilancia, acertijo de
  la puerta y terminal principal: cruzar cada partida opaca de Ciencias Aplicadas con
  la noche en que apareció Batman (documento «doc_contabilidad»).
- **6C · La trampa explosiva:** Enygma aparece en todos los monitores y escribe BRUCE
  WAYNE (decisión: negarlo o callar); anuncia Ace Chemicals y detona las cargas. Huida
  contrarreloj de 80 s con onda de explosiones, cascotes con aviso, foso aún vivo y
  pozo de ventilación en zigzag con fuego ascendente hasta las calderas, donde Batman
  finge golpear a Jim Gordon delante de sus agentes para cubrirle. Enlace con el
  Capítulo 7 · El clímax en Ace Chemicals.
- Puntos de control al inicio de cada sección; Capítulo 6 jugable en el selector y
  capítulos 7–8 en la hoja de ruta. Modo Rendimiento verificado en las tres escenas.

## v6.8.1 — Capítulo 5: correcciones
- Sala Central: el lado derecho de la cabina de Enygma ya no es un callejón sin
  salida. Pasarela derecha y techo de la cabina con enganches: la Batgarra sube
  desde el suelo y permite cruzar por encima de vuelta a la sala.
- Batcueva: el coche genérico se sustituye por el Batmóvil militar del Capítulo 3
  (mismo chasis y ruedas), aparcado sobre una plataforma de carga improvisada.

## v6.8.0 — Capítulo 5: El hackeo de Enygma y el Museo de Gotham
- **5A · Batcueva:** Enygma secuestra la Batcomputadora en verde #00FF66 y rastrea las
  cuentas de Empresas Wayne. Visión Detective para seguir la fibra hasta el servidor
  aislado; minijuego de triangulación (3 repetidores, sintoniza la onda contra el reloj
  del rastreo) y rueda de cifrado César para leer su acertijo; deducción con Alfred.
- **5B · Museo de Gotham:** barrera láser que solo se apaga siguiendo el cable oculto
  hasta el fusible con Visión Detective; Gran Galería depredadora (5 mercenarios,
  pasarelas, gárgolas, rejilla) con miedo y opcional sin alarma; Sala de Aviación con
  3 interruptores giratorios a Batarang para abrir la compuerta y oleada final.
- **5C · Sala Central:** torretas con fijación láser que el humo ciega, trampas de
  suelo temporizadas, oleadas cortas, burlas por megafonía y pantallas; nodos de
  pared a Batarang y nodos colgantes arrancados con la Batgarra hasta romper la
  cabina blindada. Interrogatorio (miedo o ego) y pista hacia el subsuelo de la
  comisaría central del GCPD: gancho del Capítulo 6.
- Puntos de control al inicio de cada sección y reinicio por fase al caer.
- Retrato 512×512 de Edward Nygma: mezcla del diseño Arkham (bombín verde, traje
  con «?» dorados, solapas violeta a cuadros, gafas tintadas) y el actor (rostro
  alargado, flequillo, sonrisa amplia); reflejo esmeralda en las lentes y luz de
  contorno dorada/acero. Expresiones neutral, sonrisa e ira; expediente y reparto
  de cinemáticas actualizados, documento «doc_enygma».
- Capítulo 5 jugable en el selector; capítulos 6–8 en la hoja de ruta. Modo
  Rendimiento verificado en las tres escenas.

## v6.7.0 — Menú principal minimalista
- Rediseño diseñado en Claude Design e implementado en el título: sin cajas ni bordes;
  menú solo texto con trazo dorado en la opción activa.
- Selector con pestañas CAPÍTULOS | MISIONES. Solo los 4 capítulos jugables, con aire,
  número dorado en el seleccionado y sin etiquetas repetidas; los capítulos 5–8 en una
  línea discreta.
- Sinopsis integrada sin recuadro y botón principal «JUGAR CAPÍTULO»; ratón o foco
  seleccionan la fila y la sinopsis la sigue siempre.
- Luna y silueta movidas al borde derecho para no tapar el selector.

## v6.6.2 — Menú principal
- Cabecera sin retratos: solo el emblema dorado, más estilizado, con degradado
  envejecido (#C9A24B → #8C6D2E) y bisel. Bat-señal sutil en el cielo nublado.
- Panel de capítulos 150 px más ancho: los títulos largos se leen completos; estado
  (COMPLETADO / DISPONIBLE / EN DESARROLLO) igual que la leyenda, bajo el título.
- La sinopsis sigue siempre al capítulo resaltado (ratón y teclado/mando) en su propia
  tarjeta; «Misiones secundarias» separadas con filete dorado.
- «Continuar» activo con cualquier progreso: retoma el capítulo en curso o el último
  jugable completado. Aviso inferior reducido a una línea.

## v6.6.1
- Final del combate contra El Pingüino: Batman ya no se queda quieto en el muelle entre
  los policías; espera agachado en la viga de la grúa mientras Gordon le habla.
- La tarjeta de análisis del Visor crece con el texto (ya no se desborda).
- Muelles: ↓ basta para dejarse caer de pasarelas y plataformas, y hay hueco para bajar
  al generador de las grúas.

## v6.6.0 — Batalla contra El Pingüino
- Combate contra Oswald Cobblepot rediseñado en 3 fases tácticas estilo Arkham:
  paraguas blindado (Batgarra o ataque en picado), retirada a la pasarela con foco y
  dos escoltas (generador, carga de la grúa o flanqueo por las vigas) y fase de pánico
  con cuchilla (rojo: esquiva) y lanzallamas (azul: contraataque).
- Muelle con verticalidad real: contenedores apilados, pasarela elevada y vigas de grúa.
- Barra de jefe minimalista en el HUD, remate cinemático rompiendo el paraguas.
- Punto de control por fase al empezar el combate y en cada cambio de fase.
- Sonidos nuevos: bloqueo del paraguas, escopeta, descarga, lanzallamas y foco.
- Pantalla de carga web con el emblema PNG y barra de progreso corregida.
- Control de versiones: número de versión en título, pausa y carga; `version.py`; este historial.

## v6.5.0 — Auditoría técnica
- Limpieza de huérfanos, bucles de audio en OGG, pantalla de carga WayneTech,
  `?v=` anticaché y primeros puntos de control contra Cobblepot.

## v6.4.0 — Retratos estilo Arkham
- Pingüino y Gordon rediseñados, todos los retratos mejorados, Batgarra frontal.

## v6.3.1
- Corregida la cámara lenta atascada tras el hitstop (Capítulo 4 y web).

## v6.3.0 — Capítulos 3-4 y Modo Rendimiento
- Selector de capítulos simplificado, avance de los Capítulos 3-4, Modo Rendimiento.

## v6.2.4
- Retrato de diálogo de Batman rediseñado; pulido de los Capítulos 1-3.

## v6.2.3
- Retrato/icono de Batman, morro del Batmóvil 1989, selector progresivo de capítulos.

## v6.2.2
- Audio web, botón del periódico y nuevo logo PNG de Batman.

## v6.2.1
- QA de los Capítulos 1-3: audio web, animaciones de NPC, Año Uno, Batmóvil 1989.

## v6.2.0 — Capítulo 3
- Capítulo 3 completo (Torre Wayne, traje y Batmóvil) y mejoras visuales/sonoras.

## v6.1.3
- Modelos de personajes renovados con volumen, perfiles y detalles.

## v6.1.2
- Corregidos los bajones de FPS en 4K y los aciertos perdidos en la sutura.

## v6.1.1
- Progreso entre capítulos, pantalla completa, menús y fichas canónicas.

## v6.1.0 — Capítulo 2
- Capítulo 2 jugable completo; corrección de Thomas Wayne en el Capítulo 1.

## v6.0.0 — Remake en Godot 4
- Sustituido el juego antiguo de Batman por la versión jugable en Godot 4.
