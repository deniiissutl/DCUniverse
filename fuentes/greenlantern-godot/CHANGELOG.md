# Changelog — Green Lantern (2012)

## Sin versión — Capítulo 3: el Gran Archivo, Kilowog en vuelo y entrenamientos variados (desarrollo)
- Gran Archivo de Oa: la visita guiada pasa a una biblioteca monumental. Alterna paños de estanterías de cristales de memoria a dos alturas (con galería y barandilla) y arcos abiertos a pasillos que se pierden en perspectiva hacia un foco de luz, con rosetón del Cuerpo, columnas con lámpara, estatuas encapuchadas sobre pedestales, tablillas flotando y un pasillo ceremonial.
- Archivo vivo: en cada una de las seis paradas se proyecta un recuerdo (los fundadores, los primeros centinelas, la forja, la Batería, el mapa de sectores con el 2814 parpadeando y el muro del legado, donde ya figura Abin Sur). Hay tres cristales de consulta libre (juramento, Sinestro, Kilowog).
- Kilowog supervisa en vuelo: durante su entrenamiento y en la prueba conjunta despega, sigue a Hal desde el aire, siempre mirándolo y con los brazos cruzados, y le señala y comenta lo que hace (columna a punto de caer, soporte puesto, civil siguiéndolo, puente, escudo). Aterriza al terminar.
- Entrenamiento con Kilowog en tres secciones distintas: sostener y evacuar; tender un puente con PLATAFORMA sobre un abismo para que crucen los atrapados; contener un núcleo inestable con el ESCUDO mantenido (si estalla, se reinicia).
- Entrenamiento con Sinestro en tres ejercicios distintos: multitarea con tres construcciones (el primer intento sigue saliendo mal a propósito); desvío de sus orbes contra una cápsula civil, con ESCUDO o CAÑÓN, cambiando de lado a mitad; anclaje de restos que derivan hacia una grieta, donde golpearlos los empuja y el GANCHO los ancla.
- Ayudas nuevas en pantalla para el puente y el gancho.
- Tests: archivo con recuerdo, Kilowog en vuelo siguiendo a Hal, puente, núcleo, desvío y anclaje (TESTS OK 544).

## Sin versión — Sistemas modulares de Prioridad 1 (desarrollo)
- Nueva carpeta `scripts/sistemas/` con seis familias reutilizables (detalle en `docs/ARQUITECTURA_SISTEMAS.md`): construcciones (puente sobre abismo, contención con escudo, anclaje con gancho), vuelo (circuitos con aros, pasos bajos y muros, contra reloj), investigación (el anillo escanea al quedarse quieto y revela rastros encadenados), entorno (puzles de nodos que solo responden a una construcción, a la vez o en orden), combate (desarmar con espada o gancho y capturar en una celda de luz) y supervisión de NPC en vuelo.
- Capítulo 3 usa ya los módulos en los ejercicios de Kilowog y Sinestro; se eliminan sus copias internas.
- Corrección: los gestos de los personajes (`npc_act`) ya no dejan avisos de «Lambda capture … was freed» al cambiar de escena antes de que terminen.
- Tests: los seis módulos (TESTS OK 570, sin avisos).

## Sin versión — Capítulos 3 y 4: ritmo, transiciones y Sinestro (desarrollo)
- Transiciones en escena entre secciones (salir andando, despegar o deslizar la cámara) con fundido lento y rótulo de lugar, en lugar de cortes en negro.
- La vida y la voluntad se recargan al empezar cada sección.
- Al terminar un capítulo, la cartela ofrece pasar al siguiente.
- Capítulo 3: visita guiada de verdad; el guía avanza de parada en parada (forja, Batería Central, mapa de sectores, cadena de mando, simulador) y espera a Hal.
- Capítulo 4: entrenamiento en tres estaciones distintas; Sinestro viene a buscar a Hal y salen juntos; encargo andando; vuelo con Sinestro por delante marcando el rumbo; estación exterior con módulos, anillo, paneles y antenas; escaneo del casco con comentarios de Sinestro; compuerta abierta con una cuña de luz; interior a oscuras con relés; convoy protegido con el escudo; burbuja de contención; compuerta cooperativa que se abre de verdad.
- Sinestro sostiene sus construcciones con esfuerzo visible (temblor, inclinación, luz que sale de las manos) y dispara desde la mano con la pose de lanzamiento.
- Civiles: personajes con ropa y piel variadas en lugar de círculos y rectángulos; los grupos a proteger se agachan cuando hay enemigos cerca.
- Tests: TESTS OK 531.

## Sin versión — Capítulos 3 a 8 (desarrollo)
- Capítulos 3 «Bienvenido a Oa», 4 «El maestro y el alumno», 5 «El guardián del sector», 6 «El mundo de Sinestro», 7 «Orden absoluto» y 8 «La caída del orden», jugables de principio a fin (detalle en `docs/CAPITULOS_03_08.md`).
- `ChapterBase`: sistema común de fases, objetivos, civiles que rescatar, estructuras que sostener, objetivos que proteger, aliados que combaten, Linternas que contener sin herir y cartela de fin con evaluación.
- Nuevos escenarios dibujados: interior de estación, casco exterior, ciudad de Korugar, archivo de Oa y palacio de Korugar.
- Reparto de 2012 (Tomar-Re, Ch'p, Arisia, Katma Tui, Salaak y G'nort) con aspecto propio; sus retratos siguen pendientes.
- Menú: capítulos 3–8 jugables al completar el anterior; el 8 pasa a llamarse «La caída del orden»; los expedientes de Arisia, Ch'p, Katma Tui y G'nort se abren al terminar el Capítulo 5.
- Voluntad: multiplicadores de coste y recarga (`cost_mul`, `regen_mul`) para las fases de escasez de energía.
- Corrección: la limpieza de objetivos ya no falla con una mina del vuelo guiado ya liberada.
- Tests: todas las fases de los capítulos 3–8 y la contención no letal (TESTS OK 529).

## Sin versión — Remate de Kilowog y prueba de esquiva (desarrollo)
- Kilowog, cabeza y cuello: el cuello alto del uniforme pasa al mismo verde que los trapecios, más ancho y metido bajo la nuca, con la nuca en piel; fuera el ribete negro que hacía un escalón oscuro detrás de la mandíbula.
- Kilowog, brazo trasero: hombro algo más atrás, brazo un poco más adelantado que el delantero (el guante asoma por delante), negro azulado y filo de luz verde por el lado de la espalda; ya no se funde con el delantero dentro del halo.
- Kilowog, botas: la caña termina sobre el tobillo y la suela es plana, acaba justo en la línea del suelo y lleva un canto oscuro de pisada; el halo no se perfila por debajo de la suela.
- Prueba de esquiva (Capítulo 2, combate, paso 1): Kilowog despega, forma un cañón de luz con las dos manos y vuela a distancia de tiro apuntando a Hal; cada disparo sale de la boca del cañón (fogonazo y proyectil con estela) y llega al aviso del suelo justo cuando estalla. Al pasar a los bloqueos aterriza y disuelve el cañón.
- Tests: Kilowog en vuelo con cañón, disparo visible y aterrizaje (TESTS OK 199).

## Sin versión — Ajustes finos: escenas, Kilowog y combate (desarrollo)
- Espacio: la capa `espacio.png` terminaba hacia y≈880 y dejaba abajo una franja del color de fondo; ahora va a escala 1,9 desde y=−900 y cubre la pantalla entera, también con la cámara alejada (Capítulos 1 y 2 y prueba de Oa).
- Kilowog: el cuello era una cápsula de piel que asomaba sobre el hombro; ahora es el cuello alto del uniforme (verde con ribete negro). La cabeza no cambia.
- Barrera de la prueba de construcciones: cae al primer golpe válido (martillo o caza pesado), con estallido, onda y una pausa breve.
- Nueva fase `aterrizaje` tras el circuito de vuelo: Hal baja planeando hasta la plataforma de Kilowog, toca suelo con una onda del anillo, se incorpora y hablan antes del combate. Si se salta la escena, el planeo se corta.
- Sinestro camina en el duelo (ciclo de piernas y brazos, también al retroceder) en lugar de deslizarse; en el aire flota.
- Tras el duelo, Sinestro ya no desaparece (`clear_enemies` lo borraba en plena conversación). En el descanso, Kilowog y Sinestro están junto a Hal desde el primer fotograma; los demás Linternas, más adelante.
- Tests: fase de aterrizaje y presencia de Sinestro y Kilowog tras el duelo (TESTS OK 191).

## Sin versión — Bloque 3: duelo con Sinestro y desbloqueo (desarrollo)
- Duelo con Sinestro: aterrizaje con impacto de luz; aura verde pulsante con motas; nuevos constructos `SinestroFx` (maza gigante que cae del cielo, jaula de barrotes que se cierra sobre Hal); abanico de cinco hojas que salen tras sus hombros; destello (si Hal se le pega, reaparece al otro lado con estela y ataca sin pausa).
- Segunda fase «dominio» al 75 % de vida: se eleva, suelta una onda que aparta a Hal («Basta de tantear. Esto es control.») y encadena los ataques más deprisa, con más maza y doble jaula.
- Final del duelo: Hal queda encerrado en una jaula de luz mientras Sinestro habla.
- Desbloqueo: el final del duelo bloqueaba la entrada con `lock_input(99)` y el descanso empezaba sin movimiento. `LevelBase.unlock_input()` y cada fase del Capítulo 2 empieza con el control libre.
- Tests: fase de dominio, constructos y control tras el duelo (TESTS OK 183).

## Sin versión — Bloque 2: escala, Guardianes, Kilowog y retratos (desarrollo)
- Hal Jordan: escala 1,14 → 1,0; misma altura que el resto de humanos y Linternas (Sinestro algo más alto, Kilowog enorme).
- Guardianes (`guardian_rig.gd`): vista frontal mirando a cámara: cúpula craneal azul, túnica roja con cuello alto, pechera blanca con el emblema y manos juntas; el del centro, con melena blanca.
- Kilowog (`lantern_rig.gd`): cuerpo propio: torso en barril verde con chepa y trapecios, piernas cortas y gruesas, hombros y guantes enormes; cabeza de bulldog adelantada sobre el pecho, sin boca humana, con orejas cortas en punta.
- Sinestro: oreja korugariana en punta, pegada al cráneo, tanto en el sprite como en el retrato.
- Retratos nuevos `sinestro` (piel magenta, pico de viuda, bigote fino, ojos amarillo verdoso) y `guardianes` (anciano azul de cráneo alto con melena blanca, túnica roja y pechera blanca), con sus variantes de hablar y parpadear; ya no sale «RETRATO PENDIENTE».

## Sin versión — Bloque 1: interfaz, aros y suelo de Oa (desarrollo)
- Web: fuera el aviso de confirmación al salir y el bloqueo de Ctrl+W/Q de la plantilla (los controles ya no usan Ctrl).
- Vuelo guiado: los eventos se ordenan por tiempo al empezar (`begin_guided`). Antes, un diálogo tardío añadido antes que los aros los retenía y salían todos a la vez (los 7 del viaje a Oa; 3 en el ascenso). Viaje a Oa: un aro cada 2,8 s en una franja media que no tapa el diálogo.
- Contador de aros: muestra el total del tramo desde el primer fotograma (los aros se añaden como `spawn_ring.bind(altura)` y se cuentan al empezar).
- Suelo de Oa: losas de piedra y metal con juntas biseladas, canal de energía incrustado, bordillo, frente macizo con paneles y pilones; sin la malla de líneas.
- Tests: orden de eventos y total del tramo (TESTS OK 177).

## Sin versión — Capítulo 2 y ataques con ratón (desarrollo)
- Ratón: los clics de ataque se leen en `Hal._unhandled_input` (no en el mapa de entradas), así que un clic sobre un botón de la interfaz o del mando táctil no ataca; un clic vale un fotograma, nada se acumula en el búfer con la entrada bloqueada (cinemáticas, menús, secuencias) y la esquiva respeta lo mismo. Los toques que emulan clics no atacan.
- Capítulo 2 «Voluntad es poder» (Oa, 2007): viaje a Oa, plataforma de recepción, Cámara de los Guardianes, pruebas de Kilowog (construcciones, circuito de vuelo, combate), duelo con Sinestro, descanso y escena final. Ver `docs/CAPITULO_02.md`.
- Batería Central rediseñada como el farol clásico del Cuerpo a escala de monumento: zócalo escalonado, cuerpo con volumen, lente con núcleo verde/blanco, asas unidas al cuerpo, emblema con brillo propio, haz al cielo, parallax, torres delante y Linternas en órbita. Fondo `oa_ciudad.png` (Oa sin Batería) para el Capítulo 2.
- Menú: el Capítulo 2 se juega al completar el 1; los resultados del 1 llevan al 2.
- Tests: fases del Capítulo 2, duelo y clics (TESTS OK 174).

## Sin versión — Revisión GL3 (desarrollo)
- Embarque manual: tras el rótulo, el jugador camina hasta la escalerilla del Prototipo 7 y sube con Interactuar; Hal sube peldaño a peldaño y entra en la cabina (el fuselaje le tapa las piernas). Después, la torre y el despegue.
- Señalero de pista: brazo y antebrazo con la misma proporción que el resto del personal y varillas cortas cogidas por el puño.
- Escena de Abin Sur: Hal se acerca por la misma franja de profundidad que Abin y queda alineado con él en el plano.
- Vuelo del caza: velocidad base 950 → 1250, balizas que alternan muy alto/muy bajo, rachas de viento y rocas del cañón que chocan con la altura de crucero; punto de control al inicio del descenso.
- «Rumbo a Oa»: un aro cada 2 s (unos 2300 px entre aros) con alturas escalonadas; ya no se ven cuatro juntos.
- Tests: embarque manual y punto de control del cañón (TESTS OK 130).

## Sin versión — Revisión GL2 (desarrollo)
- Derrota y derribos: un enemigo lanzado siempre aterriza tumbado (antes, con caídas suaves, se quedaba congelado en la pose de golpe); en el aire o en el suelo los golpes ya no lo vuelven a elevar; si cae derribado, se deshace en el suelo sin levantarse.
- Anillos de vuelo: el acierto compara la altura en pantalla y la profundidad (`LevelBase.ring_aligned`), no solo la altitud; los del prólogo crecen con el caza (`ring_scale`).
- «Rumbo a Oa»: la Tierra queda detrás de Hal (abajo a la izquierda) y se aleja.
- Intro en Ferris Aircraft (2007): hangares, torre, focos, manga de viento, aviones aparcados y personal de tierra sin rasgos (mecánicos, señalero, técnico); diálogo de comprobación de sistemas con la torre.
- El anillo elige a Hal: se suelta de la mano de Abin Sur, Hal retrocede, lo alcanza, lo declara digno y se activa.
- Juramento con el texto nuevo; el traje se forma por partes (`HalRig.suit_k`) mientras la cámara se aleja despacio (los planos lentos de las cinemáticas también acercan y alejan despacio).
- Pruebas: guion `juramento` y tests de derribo, anillos en 2.5D y traje (TESTS OK 120).

## Sin versión — Revisión GL1 (desarrollo)
- Controles: «bajar» ya no usa Ctrl (Ctrl+W cerraba la pestaña al volar); queda C / LT. La plantilla web bloquea Ctrl+W/Q donde el navegador lo permite y pide confirmación antes de salir con la partida cargada.
- Interactuar: solo E / LB (el golpe ya no investiga salvo en táctil) y el aviso muestra la tecla real del dispositivo.
- Menú: quitada la «Prueba técnica» de Campaña; quedan los 12 capítulos (cuadrícula 6×2). Los desafíos del simulador siguen.
- Capítulo 1: nueva introducción con el rótulo «2007», Hal camina hasta el caza, sube a la cabina y despega (se salta con Pausa).
- Choque: la estela de Abin Sur cruza hacia la derecha, como vuela Hal, y la nave caída queda con el morro en ese lado.
- Caza del prólogo al doble de tamaño (`Jet.SIZE`); en vuelo empieza más adelantado para no salir cortado.
- Pruebas: guion `intro` del ejecutor (los demás empiezan en el vuelo) y test de la introducción.

## Sin versión — Menú principal nuevo y kit `universo_ui` (desarrollo)
- Menú principal rehecho: sin paneles con borde ni núcleo con líneas; marca arriba a la izquierda, menú lateral de texto (barra de acento y velo al seleccionar, animaciones rápidas), página que responde al elemento activo (panel héroe + cuadrícula de capítulos/desafíos, lista + ficha en el Archivo, ajustes con descripción).
- Fondo vivo: parallax de Oa y del planeta con el ratón (deriva lenta con mando), luces ambientales verdes, partículas según el perfil de rendimiento y velos que protegen el texto.
- Navegación: el foco en el menú abre la sección; → / Enter / A entran, Esc / B vuelven; 1–5 y LB / RB cambian de sección; pistas de control al pie según teclado o mando.
- Nuevo kit reutilizable `universo_ui/` (UKit, UStyle, MenuShell y componentes U*) con la identidad del juego en `ui/estilo.tres`. Ver `universo_ui/README.md`.
- Eliminado el código del menú antiguo de `ui.gd` y el PNG opcional `gl_ring.png`.
- Ejecutor: `menu` navega con eventos `ui_*` reales; guion nuevo `raton`.

## 0.3.2 — Retratos del Capítulo 1 (desarrollo)
- `herramientas/retratos.py` + `retratos_kit.py` + `retratos_lienzo.py`: generador de retratos como el de Batman (busto esculpido sobre mapa de alturas, PNG de 512 con recortes de habla y parpadeo) con contorno verde del anillo.
- Retratos de Hal Jordan piloto y con antifaz (rasgos de Chris Pine), Abin Sur (piel magenta, ojos ámbar, herida cristalizada) y Kilowog (bolovaxiano con antifaz).
- `scripts/retratos_atlas.gd` (generado): posición de los recortes; `LanternPortrait` los superpone como `CinePortrait`.

## 0.3.1 — Retratos de los diálogos como en Batman (desarrollo)
- Nuevo `LanternPortrait` (equivalente al `CinePortrait` de Batman, en verde): marco cuadrado propio, respiración, parpadeo y boca mientras se escribe el texto (con PNG opcionales `__talk` / `__blink`), corte con barrido verde al cambiar de interlocutor y líneas de interferencia en las voces por radio (Torre de control y la radio del HUD).
- Nuevo `Reparto` (equivalente a `CAST` + `PortraitAtlas`): nombre, rol, color, radio y retrato de cada interlocutor; variantes de expresión por PNG con correspondencias (`ira` → `serio`…).
- Las cinemáticas y la radio aceptan expresión (`["line", quién, texto, "serio"]`, `say(..., "ira")`); el cuadro muestra nombre completo y rol.
- Guion `retratos` del ejecutor para revisar los cuatro retratos del Capítulo 1 (estado del PNG y capturas en diálogo y radio).
- El Archivo del Cuerpo usa el mismo componente (`PortraitFrame`). Las caras siguen sin dibujarse por código: lista de PNG en `docs/RETRATOS.md`.

## 0.3.0 — Revisión del Capítulo 1 y menú principal (desarrollo)
- Derrota limpia de las sombras: retroceso, desplome y disolución en ascuas (más larga en la Gran Sombra); sin colisión ni IA desde el golpe final, y desaparecen. Al caer el jefe se deshacen sus proyectiles.
- Postura natural de Hal: brazos relajados en reposo, balanceo opuesto a las piernas al andar y guardia moderada solo con enemigos cerca.
- Tramo del avión: quitada la cortina de límite que se veía como cortes verticales en el desierto, las rocas del cañón apoyan en el suelo (antes atravesaban el borde inferior), el brillo de la estela ya no queda pegado al suelo y los restos del desierto no se duplican al reintentar.
- Caída del caza a la vista: descenso con humo, impacto, derrape con botes y parada en el lago seco; anochece durante la escena y Hal baja de la cabina, sin fundido.
- Abin Sur: «¿Tienes miedo?» y la respuesta de Hal antes de entregar el anillo; muerte en plano cerrado (tres acercamientos de cámara, música que se apaga, Hal arrodillado a su lado).
- Controles unificados con Batman: Espacio/A, J/X, K/RB, L/Y (escudo rápido), Q·Mayús/B, E/LB, Tab/cruceta, Esc·P/Start. En las cinemáticas, mantener Pausa salta la escena (con barra de progreso). Pistas y ayuda de pausa se generan del mapa real y cambian al detectar mando o teclado.
- Retratos: las caras ya no se dibujan por código; mientras falten los PNG externos se ve un hueco «RETRATO PENDIENTE» (lista en `docs/RETRATOS.md`).
- Menú principal: fondo que cubre toda la ventana en cualquier proporción (sin franja negra), cabecera con emblema, título, subtítulo y núcleo de energía unidos, tipografía Inter en todo el menú, estados normal / foco / seleccionado / bloqueado, tarjetas en el panel derecho y panel ajustado al alto del menú. PNG opcionales en `assets/ui/` (logo, anillo e iconos) con respaldo dibujado. Atajos 1-5.
- Pruebas nuevas: recolocación del mundo sin saltos, caída del caza y derrota de las sombras; guiones `prologo_fotos`, `abin`, `poses`, `derrota` y `menu` en el ejecutor.

## 0.2.1 — Estabilidad, radio y shaders (desarrollo)
- Corregido: el cañón, el gancho y la ayuda de apuntado fallaban contra las piezas del Coloso (`SCRIPT ERROR` al fijar una pieza como objetivo).
- Radio: las comunicaciones y pistas ya no se pierden durante las cinemáticas; al empezar una cinemática o al reintentar se descartan las pendientes, para que no se cuelen líneas de otra fase (p. ej. la Torre en el desierto).
- Pistas de controles con su versión de mando (martillo, plataforma, vuelo guiado, escudo, propulsor) y línea del Anillo según el dispositivo.
- Shaders ligeros (aptos para Web y móvil): centelleo de estrellas en los cielos, viñeta con aviso de poca vida y transición de iris con aro verde. Los dos primeros se omiten en el perfil Bajo.
- Pruebas automáticas de lógica (`pruebas/Tests.tscn`): combate, daño y reintento, radio y cinemáticas, habilidades por fase del Capítulo 1, límites del mapa y errores de script.
- `herramientas/preparar_retrato.py`: recorte, escalado y máscara circular para retratos hechos fuera.
- Limpieza de variables sin uso; el atajo de pruebas a la fase «ascenso» deja a Hal como en partida.

## 0.2.0 — Capítulo 1: El último vuelo (desarrollo)
- Capítulo 1 jugable de principio a fin: vuelo de pruebas en el caza, aterrizaje forzoso, exploración del desierto de noche, Abin Sur y el anillo, la prueba del anillo contra los miedos de Hal, la Gran Sombra, transformación con el juramento, primer vuelo y salida rumbo a Oa (ver `docs/CAPITULO_01.md`).
- Introducción progresiva de habilidades: caminar y rodar, puño, martillo, escudo, vuelo y propulsor.
- Nuevos enemigos (sombras del miedo: normal, lanzadora, pesada y jefe), caza de pruebas, Abin Sur, nave caída, rocas y puntos de interés.
- Arte 2D nuevo: cielos del atardecer y de la noche, mesetas del desierto y la Tierra.
- `LevelBase` compartido entre misiones, cinemáticas por pasos (`cinematic.gd`) y retratos en los diálogos.
- Revisión de la v0.1.0: límites del mapa y cámara, derrota de los bots sin «limbo».
- Campaña: Capítulo 1 disponible; expediente de Abin Sur en el Archivo al completarlo.

## 0.1.0 — Prueba técnica (Fase 1 de producción)
- Hal Jordan jugable en 2.5D: movimiento, vuelo libre, esquiva y vuelo guiado.
- Seis construcciones del anillo (puño, espada, escudo, cañón, plataforma, propulsor) con voluntad como recurso.
- Simulación de Kilowog en Oa: oleadas de infantería, pesados con escudo, drones, barrera, foso y campo inhibidor.
- Circuito de vuelo guiado con anillos, minas e interceptores.
- Jefe Coloso por componentes que se adapta a la construcción más usada.
- Evaluación por categorías y rangos; menús, Archivo del Cuerpo, opciones, cinco dificultades.
- Controles de teclado, mando y táctil configurable; perfiles de rendimiento; exportación web sin hilos.
