# Changelog — Green Lantern (2012)

## 0.4.29 — Escudo de esfera completa en vuelo (desarrollo)
- **Escudo en vuelo:** cualquier Linterna que levante el escudo volando se envuelve en una esfera completa, ceñida al cuerpo (arte nuevo, ranura `esfera`). En el suelo sigue siendo la cúpula de media esfera. Al despegar o aterrizar, una se convierte en la otra. Lo usan Hal y Katma, que en vuelo se arrima más a Hal para cubrirlo dentro de la suya.
- **Bloqueo:** en vuelo la zona que para disparos es la de la esfera, así que también cubre por debajo de los pies. Volando bajo, la esfera se posa en el suelo en vez de atravesarlo.
- **Arreglado:** al saltar el prólogo del Capítulo 5 ya no se queda un plano viejo en pantalla mientras aparece el nivel.
- **Arreglado:** un disparo en vuelo ya no puede ganar el duelo con Dren después de que Hal haya caído.
- **Rendimiento:** la pared de retratos del refugio se dibuja en tres lotes en vez de retrato a retrato.
- **Herramientas:** `constructos_png.py` respeta la transparencia si la imagen de origen ya la trae; guion `escudo` del ejecutor.
- **Pruebas:** `escudo_esfera`.

## 0.4.28 — La pared de los desaparecidos, las rejas y Katma a cubierto (desarrollo)
- **La pared del refugio** (Capítulos 6 y 7): 108 retratos dibujados a mano, todos distintos, con su número de la lista de traslados. Antes eran 28 rectángulos con el mismo círculo. El 388, el cuñado de Katma, lleva un lazo carmín, y debajo hay velas encendidas. En la segunda pared están los cuatro detenidos del furgón.
- **Mirar la pared** acerca la cámara a los retratos.
- **Arreglado:** en la galería de la prisión, Hal y los soldados ya no atraviesan las rejas de los pabellones.
- **Arreglado:** Katma ya no espera de pie a la vista de las rondas. Se esconde en la sombra del túnel, tras unas cajas de carga, y solo se levanta para llamar al grupo que llega.
- **Herramientas:** `herramientas/retratos_korugar.py`; atajos de captura `luego=pared` (Capítulo 6, `refugio`) y `luego=tunel` (Capítulo 7, `liberar`).
- **Pruebas:** `cap7_galeria`, `retratos_korugar`.

## 0.4.27 — Los detenidos del furgón (desarrollo)
- **Gente de verdad tras los barrotes** (Capítulo 7, el transporte que sigue Hal): cuatro vecinos de Korugar. Uno se agarra a la reja con las dos manos, otro con una y dos se quedan al fondo. Antes eran cuatro círculos.
- **El furgón:** ventanas enrejadas más grandes, con marco y luz dentro; juntas, remaches, puerta y brillo en la luna de la cabina. Mide lo mismo y vigila igual.

## 0.4.26 — Los comedores de Korugar (desarrollo)
- **Clientes de verdad tras el cristal** (avenida de Korugar): los seis vecinos, sentados de dos en dos. Antes eran un círculo sobre un rectángulo.
- **Comen sin hablar:** comen, dan un trago o bajan la vista al plato, cada uno a su ritmo. En cada comedor sobra siempre un sitio.
- **El local:** mesas con sus cuencos, taburetes y una lámpara sobre cada mesa.
- **Cristal en todos los escaparates:** marco y montantes por delante de la gente, la calle reflejada abajo y brillos en diagonal que se deslizan al andar.
- **Ventanas de las casas:** también con su brillo; quien mira y se aparta es ya un vecino, no una silueta.
- El decorado de calle es común, así que el cambio vale en todas las avenidas de Korugar.
- **Herramientas:** `guion=reparto solo=comensales` (con ventana) vuelve a montar la hoja si cambian las piezas de los vecinos.
- **Pruebas:** `comensales_korugar`.

## 0.4.25 — Los operadores del centro de coordinación (desarrollo)
- **Las dos galerías del fondo, con gente de verdad** (Capítulo 3): las nueve especies del Cuerpo, sentadas ante su consola. Antes eran siluetas negras de espaldas.
- **Trabajan:** teclean a ratos, paran y de vez en cuando levantan la vista hacia el mapa. Algún puesto está vacío.
- **Pantallas de luz** en escorzo, verdes, azules o ámbar, que tiñen el puesto.
- Los tableros de luces suben un poco para no tapar la galería de arriba.
- Van en una sola hoja ya montada: cada puesto se pinta con dos imágenes, sin mover un esqueleto por operador. La descarga sube 1 MB.
- **Herramientas:** `guion=reparto solo=operadores` (con ventana) vuelve a montar la hoja si cambian las piezas de los Linternas.
- **Pruebas:** `operadores_oa`.

## 0.4.24 — Los Linternas de Oa, nueve especies (desarrollo)
- **Nueve especies en lugar de un maniquí de colores** (Capítulos 2, 3 y 5): el escamado de gorguera, el pez con escafandra, la de los velos, el de roca, el anciano de barba de zarcillos, el insecto, el felino, la vegetal y el anfibio de branquias. Cada uno con su silueta y su talla.
- **Cinco cortes de uniforme:** clásico, entallado, sin mangas, túnica de archivo y coraza. Todos con el emblema, guantes blancos y el anillo en la mano derecha.
- **Posturas propias:** mano en la cadera, manos recogidas, a la espalda o brazos sueltos. La archivera del Gran Archivo lleva túnica y un cristal de memoria.
- **Reclutas de Kilowog** (Capítulo 5): tres especies distintas.
- El halo del anillo sigue la silueta de cada uno. Diálogos, recorridos y prácticas no cambian. El Capítulo 8 no se toca: se rehará entero.
- **Herramientas:** `herramientas/cuerpo_piezas.py`, `guion=reparto solo=cuerpo` y `x=N` en `guion=fase` (lleva a Hal a ese punto).
- **Pruebas:** `linternas_oa`.

## 0.4.23 — Los vecinos de Korugar, por piezas (desarrollo)
- **Seis vecinos en lugar de un maniquí repetido** (Capítulos 6, 7 y 8): tres mujeres y tres hombres, cada uno con su cara, su pelo, su ropa y su talla. Acero, pizarra y carmín; nada amarillo.
- **Posturas propias:** manos recogidas, brazos sueltos o a la espalda; la colaboradora del registro lleva sus fichas. Los faldones siguen a las piernas.
- **A cubierto:** rodilla en tierra y las manos en la cabeza. Antes se hundían en el suelo.
- **Civiles de otros mundos** (Capítulos 3, 4 y 5): los mismos cuerpos, con su piel, oreja redonda y pelo castaño.
- El hombre del control de documentos (Capítulo 6) ya no comparte ropa con la colaboradora. Diálogos, recorridos y rescates no cambian.
- **Herramientas:** `herramientas/vecinos_piezas.py` y `guion=reparto solo=vecinos`.
- **Pruebas:** `vecinos_piezas`.

## 0.4.22 — Las poses de acción de G'nort y el rayo de los aliados (desarrollo)
- **G'nort pisa bien:** las patas apoyan planas y ya no se hunden al golpear, apuntar o andar. Abre las piernas en vez de cruzarlas. Su postura de pie, montada a mano, no cambia.
- **De rodillas:** la rodilla se dobla de una pieza; antes asomaban el muslo y la espinilla sueltos.
- **Manos y vuelo:** se le ven las dos manos al pelear; volando, el puño del anillo va por delante y la cara queda a la vista.
- **Rayo de los aliados** (todos los Linternas que pelean junto a Hal): sale del anillo, no de la cintura, y acaba en los drones, no por encima.
- **Pruebas:** `montados_articula` (antes `kilowog_articula`) cubre a los dos.

## 0.4.21 — Las poses de acción de Kilowog (desarrollo)
- **Kilowog se mueve de una pieza:** codos, rodillas y tobillos ya no se separan en guardia, al golpear, al andar, al arrodillarse ni con el cañón. Su postura de pie, montada a mano, no cambia.
- **Cadera:** el torso se funde con los muslos al abrir las piernas; antes los cortaba en recto.
- **Botas:** pisan planas; con la pierna muy atrás apoya la punta, y en el aire siguen a la espinilla.
- **Vuelo:** tumbado, con el puño del anillo por delante y la cara a la vista.
- **Herramientas:** `herramientas/articula_piezas.py` saca de sus piezas las versiones de flexión (`*__flex.png`); `guion=reparto solo=kilowog` enseña también el paso, el flote y el cañón.
- **Pruebas:** `kilowog_articula`.

## 0.4.20 — Drones de Korugar en acero y carmín (desarrollo)
- **Dron de combate** (Capítulos 6, 7 y 8): cazador blindado con turbinas, ojo en ranura y cañón doble que sigue a Hal, se carga antes de disparar y retrocede. Se inclina al volar y cae apagado. Vida, daño y caja de golpe no cambian.
- **Dron de vigilancia** (Capítulos 6 y 7): disco con dos góndolas, baliza y ojo de lente; el foco sigue en ámbar y pasa a rojo cuando ve a Hal.
- **Sin amarillo:** los disparos de Korugar en el Capítulo 8 pasan a carmín, como en el 6 y el 7.
- **Lectura del combate:** los drones de Korugar aparecen repartidos alrededor de Hal en vez de amontonarse, y el «!» de cualquier dron sale pegado a él.
- Los drones del simulador y los interceptores del vuelo siguen igual.
- **Herramientas:** `herramientas/dron_piezas.py` y `guion=reparto solo=drones`.
- **Pruebas:** `drones_korugar`.

## 0.4.19 — El general Orvak, con cuerpo propio (desarrollo)
- **Orvak ya no comparte el cuerpo de Dren** (Capítulo 7): blindaje de hierro más ancho, dos hombreras, yelmo bajo con rejilla, cuello alto carmín y capa larga. Vida, daño, alcance y ataques no cambian.
- **Mazo:** en reposo se apoya en él, lo alza a dos manos, golpea el suelo donde nace la onda y lo pone en horizontal para el cañón. Al rendirse queda en el suelo.
- **Rejillas de calor:** el pecho y la espalda se encienden cuando la armadura purga o está aturdido, justo cuando se le puede hacer daño.
- **Herramientas:** `guion=reparto solo=orvak`.
- **Pruebas:** `orvak_piezas`.

## 0.4.18 — El comandante Dren y la Guardia de Sinestro, por piezas (desarrollo)
- **Comandante Dren rehecho** (Capítulo 6): casco con penacho carmín, coraza clara con banda cruzada, hombrera con el emblema, capa larga y lanza. Vida, daño, alcance y ataques no cambian.
- **Guardia de Sinestro** (capítulos 6 y 7): la misma armadura en oscuro, casco con visor en T y capa corta. El general Orvak comparte el cuerpo de Dren, así que también cambia.
- **Postura:** en firme planta la lanza en el suelo; en guardia la saca por debajo del escudo; al apuntar y al cargar la lleva a dos manos. Al rendirse, Dren la deja en el suelo.
- **Capas de tela:** siguen el movimiento con retraso, descansan en la espalda al inclinarse y se recogen al tocar el suelo.
- **Herramientas:** `herramientas/guardia_piezas.py`; `guion=reparto solo=dren` y `solo=guardia`.
- **Pruebas:** `guardia_piezas`.

## 0.4.17 — El soldado de Korugar, por piezas, y personajes mejor armados (desarrollo)
- **Soldado de Korugar rehecho** (capítulos 6, 7 y 8): once piezas ilustradas con la tinta y los planos de color de Hal. Casco cerrado con visor carmín, peto, faldón y emblema del gobierno; el pesado añade hombrera grande y escudo con marco. Vida, daño, alcance y ataques no cambian.
- **Cómo se arma el cuerpo:** hombros y caderas separados en tres cuartos, las dos manos sujetan el fusil en cada pose, las botas apoyan planas, los miembros se estrechan en las uniones y hay sombra donde una pieza tapa a otra.
- **Luz de contorno de todo el reparto:** más fina y del color de la escena. En la 0.4.16 dejaba un filo blanco separado del cuerpo.
- **Herramientas:** `herramientas/soldado_piezas.py` dibuja las piezas y una vista de montaje; `guion=reparto solo=soldado` y `solo=soldado_pesado` lo enseñan en todas sus poses.
- **Pruebas:** `soldado_piezas`.

## 0.4.16 — Todo el juego al nivel del aeródromo de Ferris (desarrollo)
- **Luz y atmósfera comunes:** suelos que reflejan las luces de la escena, conos en focos y farolas, bruma, motas y siluetas de primer plano. Cada lugar tiene su perfil.
- **Personajes:** sombra de contacto difusa y luz de contorno del color de la escena. Esqueletos, piezas, escalas y alturas no cambian.
- **Capítulo 1:** desierto con mesetas con volumen, dunas, tendido eléctrico y arena; ascenso con cielo profundo; caza de chapa pulida, nave de Abin Sur, rocas, restos y fuego rehechos.
- **Oa:** arcos y agujas a lo lejos, torres de piedra, niebla entre capas, Cámara de los Guardianes y alojamientos rehechos. Menos verde uniforme.
- **Korugar:** torres con volumen, sede del gobierno y reflectores del ejército. El Capítulo 8 deja la ciudad roja y usa la misma capital y los mismos uniformes que el 6 y el 7.
- **Espacio y estación:** nebulosas en todos los vuelos; módulos y transportes civiles con volumen.
- **HUD y secuencia:** objetivos, pistas y radio se apartan mientras hay una cartela. Los rótulos de lugar se leen sobre negro y se van antes de abrir. Saltar una escena ya no abre el telón a medias. Un roce del mando no cambia las ayudas de teclado.
- **Ejecutor:** `recorrido` vuelve a hacer capturas; `fase=viaje` funciona en el Capítulo 2.
- **Pruebas:** `ambiente`, `luz_contorno`, `telon_con_rotulo`, `hud_cartelas` y `dispositivo_estable`. Guía y arte pendiente en `docs/ESTANDAR_VISUAL.md`.

## 0.4.15 — Capítulo 1: el aeródromo de Ferris Aircraft, rehecho (desarrollo)
- **Entrada de cine:** la cámara abre sobre el Prototipo 7, recorre la base hasta el hangar y encuentra a Hal, que sale andando. Llega al encuadre de juego sin tirón y se puede saltar.
- **Base con profundidad:** cielo de ocaso con dos bancos de nubes, balizas que se pierden en el horizonte, hangares, grúa y radar a lo lejos, vía de servicio con vehículos y, cerca, dos hangares, oficina de vuelos, torre con faro giratorio y depósito de combustible. El taller del hangar 1 se ve por la puerta, con soldadura.
- **Plataforma:** pista 07 con marcas gastadas, línea de rodaje que lleva al caza, asfalto húmedo que refleja las luces, sombras hacia un mismo lado y material macizo que Hal rodea.
- **Personal de tierra:** diez técnicos, mecánicos y bomberos ocupados; alguno saluda a Hal. El señalero da la salida y el mecánico de morro se aparta antes. Siguen sin nombre, rasgos ni diálogo.
- **Tres cosas que mirar** (motor, pizarra y camión): un comentario de Hal, sin puntos ni efecto en la partida.
- **Despegue más largo**, con polvo, luz del reactor y la cámara subiendo con el caza. El cielo del prólogo se abre poco a poco.
- **Ambiente `amb_aerodromo`** en tres capas: viento, motores lejanos y taller con radio. Cambian según dónde esté Hal.
- **Rendimiento:** los planos fijos se dibujan una vez en textura.
- **Pruebas:** `aerodromo`, `aerodromo_paseo`, `aerodromo_salida` y guion `aerodromo` del ejecutor. Arte pendiente en `docs/ENCARGOS_CAP1_AERODROMO.md`.

## 0.4.14 — La alarma salta por sospecha acumulada (desarrollo)
- **Capítulo 6:** cruzar dos sensores seguidos o golpear varias veces de frente a una ronda llena el ojo y da la alarma. Antes se quedaba al borde y no pasaba nada. Un solo descuido se sigue olvidando en segundo y medio.
- **Sensores:** cada uno recuerda por separado a quién vigila, para no contar cruces que no existen cuando Hal acompaña a un grupo.
- **Pruebas:** `vigilancia_acumulada`.

## 0.4.13 — Capítulo 7 rehecho: «Orden absoluto» (desarrollo)
- **Historia nueva en 13 fases:** sigue en Korugar tras el Capítulo 6. La decisión de Hal, la resistencia, la operación «Los desaparecidos», la Guardia, la historia de Katma, el general Orvak, el archivo central y la vuelta a Oa con la llamada de Sinestro. Sustituye a la versión que transcurría en Oa.
- **Los desaparecidos, cinco objetivos:** seguir un transporte sin que su foco descubra a Hal, identificar la seguridad con el escáner, copiar los registros, encontrar cuatro pabellones y sacar a noventa y seis personas.
- **Silencio o alarma:** la ESPADA y el gancho abren sin ruido; los golpes se oyen. Las rondas también ven a los presos. Con la alarma llegan refuerzos que disparan al grupo y el ESCUDO lo cubre. No es un fallo inmediato, y lo ya rescatado se conserva al reintentar.
- **General Orvak, tres fases:** niega el patio por sectores, baja a pelear con armadura pesada y se apoya en tres sistemas que hay que destruir. Bucle en `docs/JEFE_GENERAL.md`.
- **Siete expedientes clasificados** en Archivo del Cuerpo → Operaciones.
- **Base común de Korugar:** los capítulos 6 y 7 comparten `korugar_base.gd`. El 6 se juega igual.
- **Pruebas:** `cap7_*` y `vigilancia_ruido`. Encargos de arte en `docs/ENCARGOS_CAP7.md`.

## 0.4.12 — Capítulo 6: huida, combate con Katma y duelo a solas (desarrollo)
- **Columnas de impulso en la huida:** sustituyen a los pilares con flecha. Una sola regla: la columna verde te lanza al otro lado; la cortina roja está cerrada. Solo hay una encendida, los galones enseñan hacia dónde lanza y no bloquean el paso.
- **Reloj de la huida:** arranca con la primera columna, se para durante cada lanzamiento y, si se agota, se sigue desde la última columna usada. El tiempo depende de la dificultad.
- **Katma pelea:** cubre a Hal del fuego cruzado, abre la guardia de los antidisturbios por la espalda, encierra a quien va a disparar y va a por los drones. No remata.
- **Soldados coordinados:** fuego cruzado, disparos a cubierto de un escudo y supresión sobre Katma. Una maniobra cada vez, avisada con una línea roja y seguida de un respiro. Misma vida y daño por enemigo.
- **Comandante Dren, a solas:** Katma se marcha antes a salvar a los colaboradores. El jefe ataca en un orden fijo por fase, sin azar ni refuerzos. Bucle en `docs/JEFE_DREN.md`.
- **Texto «¡GUARDIA ROTA!»** entero: se cortaba por los lados.
- **Pruebas:** `cap6_katma` y `cap6_escuadra`; huida y duelo ampliados.

## 0.4.11 — Capítulo 6 rehecho: «El mundo de Sinestro» (desarrollo)
- **Historia nueva en 15 fases:** llegada escoltada a Korugar, registro en la plataforma, avenida vigilada, mensaje cifrado de Katma, la Administración Central, el refugio, la emboscada, el comandante Dren, la llamada con Sinestro y el mirador. Enlaza con el viaje del Capítulo 5 y con la audiencia del 7.
- **Ciudad viva:** comercios, tren, pantallas de propaganda y controles de documentos. Los vecinos dejan de hablar cuando pasa un soldado.
- **Administración Central, cinco objetivos:** medir tres repetidores a distinta altura, entrar sin dar la alarma, abrir el archivo y copiar las pruebas, sacar a tres colaboradores bajo las torretas y escapar contra reloj.
- **Sistema `Vigilancia`:** cámaras, cortinas de luz, drones y rondas. Lo que ilumina, lo ve. El gancho apaga los ojos y los soldados se contienen por la espalda, sin herirlos. Una alarma devuelve al último punto, no reinicia la fase.
- **Guardia de Sinestro y comandante Dren:** el jefe solo queda expuesto después de atacar o al romperle la guardia; Katma avisa. Se rinde, no muere, y sus soldados dejan de obedecerle.
- **Expedientes de Korugar:** seis fichas nuevas en Archivo del Cuerpo → Operaciones. El menú dice dónde se recoge cada una; los del Capítulo 5 se cuentan aparte.
- **Uniforme de Korugar** en acero y carmín, con disparos del mismo color. Los capítulos 7 y 8 conservan el anterior.
- **Pruebas:** `cap6_*` y `vigilancia`. Encargos de arte en `docs/ENCARGOS_CAP6.md`.

## 0.4.10 — Prólogo del Capítulo 5: profundidad en 2011 (desarrollo)
- **Tres planos:** Hal, único nítido, delante; Kilowog y Ch'p a media distancia; Tomar-Re, Katma y G'nort al fondo, más pequeños y apagados, con bancos de niebla entre filas.
- **Efecto de lejanía:** `shaders/lejania.gdshader` baja el contraste, lleva el color al aire de la escena y desenfoca un poco, sin leer la pantalla.
- **Lado derecho:** Ch'p, más pequeño; G'nort, al fondo y lejos del borde.

## 0.4.9 — Prólogo del Capítulo 5: reparto de 2011 (desarrollo)
- **Tallas:** G'nort queda a la altura de Hal y Kilowog recupera su corpulencia; el plano estaba anulando la talla propia de cada uno.
- **Ch'p:** mismo tamaño, flotando a la altura del pecho de Hal.
- **Composición:** Kilowog y G'nort cierran el grupo por los lados; Tomar-Re y Katma quedan detrás. Todos con pose propia y niebla a los pies.
- **Pruebas:** tallas y alturas de 2011 en `cap5_prologo`.

## 0.4.8 — Capítulo 5: prólogo 2007-2012 rehecho (desarrollo)
- **Seis planos por capas:** cada año tiene fondo, planos medios, bruma y acción, que se separan con la cámara. Mismos diálogos y mismos tiempos.
- **2007:** haz de energía que nace del anillo, con resplandor, hilos y chispas; desierto con horizonte y mesetas; luna suave con halo.
- **2008:** Kilowog descarga un martillo de luz y Hal aguanta bajo la cúpula.
- **2009:** estelas que nacen de los pies y se curvan; Hal y Sinestro con poses, tamaños y ángulos distintos; planeta con atmósfera y noche.
- **2010:** ciudad en ruinas al atardecer, viaducto partido que Hal sostiene con el anillo y civiles a contraluz.
- **2011 y 2012:** el Cuerpo en tres filas ante la Batería Central; Hal solo ante el amanecer de un mundo.
- **Paso entre años:** negro breve en vez de fundido, que enseñaba las piezas de los personajes unas a través de otras.
- **Rótulo del año:** Inter en blanco con las cifras que se abren despacio, en vez de letra de terminal.
- **Diálogo de cinemáticas (todos los capítulos):** el retrato tiene margen por los cuatro lados y la franja inferior sube en degradado hasta el cuadro.
- **Ilustraciones por reemplazo:** un PNG en `assets/art/flashback/arte/` sustituye a una figura o al año entero. Lista en `docs/ENCARGOS_FLASHBACK_CAP5.md`.
- **Pruebas:** `cap5_prologo`; guion `flashback`.

## 0.4.7 — Transición común entre planetas (desarrollo)
- **Sistema `Viaje`:** el final del Capítulo 5 (despegue, viaje, planeta en cuadro y negro) pasa a ser una transición reutilizable. Oa, Korugar y Qward ya definidos; un planeta nuevo es una entrada de datos.
- **Llegada sin corte:** el destino se monta en negro y la pantalla se abre después, también al saltar la escena. El viaje no reproduce audio propio.
- **Capítulo 5:** su cierre usa el sistema común. Hal se ve hasta alcanzar Korugar y, al saltar la escena, ya no reaparece el planeta antes de la cartela.
- **Pruebas:** `viaje` y `viaje_cap5`; guion `viaje`. Guía de uso en `docs/ARQUITECTURA_SISTEMAS.md`.

## 0.4.6 — Capítulo 5: recuerdos de Abin Sur y amarres de la Aurora (desarrollo)
- **Recuerdos de Abin Sur:** los tres están a la vista desde el principio, en cristales iluminados. Hal se acerca y pulsa investigar; Abin Sur aparece sobre el pedestal y Tomar-Re lo cuenta. Una flecha señala el más cercano sin abrir. Se abren en cualquier orden, sin quedarse quieto ni volver atrás.
- **Amarres de la nave:** cada viga nace en el emisor y se cierra con una mordaza sobre el casco, que gira y vibra con él. Ya no quedan huecos en la proa ni en la popa.
- **Gancho:** la garra muerde el emisor del amarre, no el poste.
- **Pruebas:** `cap5_amarres` y `cap5_recuerdos`; guiones `amarres`, `amarre_gancho`, `recuerdos` y `recuerdos_borde`.

## 0.4.5 — La baliza siete sin elegir PLATAFORMA (desarrollo)
- **Capítulo 5:** junto a la baliza desplazada, el golpe fuerte (clic derecho o K, RB en mando, FUERTE en táctil) lanza el gancho con cualquier construcción y mire Hal hacia donde mire; luego vuelve la que llevaba. El resto del gancho, como antes.

## 0.4.4 — Capítulo 5: aros de vuelo y clic derecho en la baliza (desarrollo)
- **Aros** (patrulla y repetidor de Katma): cuentan si Hal los atraviesa en pantalla, vuele a la profundidad que vuele y aunque el cuerpo entre descentrado. Las barreras de «pasar por debajo» y «por encima» no cambian.
- **Gancho:** con ratón, la pista pide CLIC DERECHO (la K sigue valiendo); con mando y táctil, igual que antes.

## 0.4.3 — G'nort a la par de Hal y Ch'p a la altura del pecho (desarrollo)
- **G'nort:** casi tan alto como Hal (antes dos tercios), con las patas en el suelo y sombra más ancha.
- **Ch'p:** mismo tamaño; flota con el cuerpo a la altura del pecho de Hal, con sombra pequeña y tenue en el suelo. En vuelo no se le suma altura.
- **Cartel de «Hablar con Ch'p»:** baja por debajo de los pies para no taparlo.

## 0.4.2 — Reposo de G'nort, Ch'p y Arisia (desarrollo)
- **G'nort:** más bajo (dos tercios de Hal) y con las dos patas planas en el suelo al estar de pie.
- **Ch'p:** ya no se apoya nunca; flota con un vaivén, también al caminar y en las cinemáticas. Su sombra se queda en el suelo.
- **Arisia:** brazos bajados en reposo, con las manos junto al muslo.

## 0.4.1 — Capítulo 5 rehecho: El guardián del sector (desarrollo)
- **Prólogo 2007-2012:** voz de Hal sobre negro, seis estampas de los cinco años y cartel de título.
- **Patrulla del sector 2814:** balizas entre asteroides, estación comercial y una baliza a la deriva que se recoloca con el GANCHO.
- **Vuelo de crucero** (solo Capítulo 5): sosteniendo el rumbo en el aire, Hal acelera solo hasta casi el triple. Sin teclas nuevas.
- **Oa recorrible:** plataforma, Cámara, archivo, laboratorios y centro de entrenamiento, unidos por puertas en anillo. Conversaciones ambientales, paseos, despegues y prácticas; la puerta hacia el objetivo queda marcada.
- **Sinestro:** discos de luz y charla en la terraza tras la reunión.
- **Rescate de la Aurora** en cinco objetivos: localizar la nave, frenar los fragmentos, estabilizarla con tres amarres, sacar a los pasajeros e investigar la causa.
- **Siete historias opcionales** desde la zona de cada compañero; se pueden repetir.
- **Archivo del Cuerpo → Operaciones:** seis expedientes que se recogen por Oa y quedan guardados.
- **Cierre:** encargo de Salaak y viaje de Hal a Korugar.
- **Menú:** con teclado o mando, ← → pasan de una pestaña activa a la siguiente aunque haya desactivadas en medio.
- Sistemas nuevos `Hub` y `Rescate`, con pruebas. Se retiran del capítulo el campo de interferencia y sus generadores.

## 0.4.0 — Capítulos 1 a 4 finalizados (desarrollo)
- **Hito:** los capítulos 1, 2, 3 y 4 se dan por terminados. Reúne todo lo hecho en las versiones 0.3.x; no cambia nada jugable respecto a la 0.3.40.
- Desde aquí, cada capítulo que se cierre sube el número del medio (0.5.0 el Capítulo 5, y así hasta la 0.8.0). Los capítulos 5 a 8 siguen abiertos.

## 0.3.40 — Carga web con Hal y la batería (desarrollo)
- Fondo definitivo de la pantalla de carga: Hal con la batería de poder (`carga/fondo_bateria.webp`).
- Franja inferior oscura de unos 160 px: estado, barra y porcentaje legibles sin apagar la batería. Al terminar la descarga siempre pone «Iniciando…».

## 0.3.39 — Carga web sin subtítulo (desarrollo)
- Fuera la línea «CAPÍTULO 1 · SECTOR 2814» de la pantalla de carga.

## 0.3.38 — Pantalla de carga web en dos fases (desarrollo)
- **Splash:** logo de DC monocromo sobre negro (1,8 s de fundido) mientras el motor se descarga en segundo plano.
- **Carga:** imagen de Hal a pantalla completa con viñeta, logotipo «Green Lantern», subtítulo y barra fina con el porcentaje real. Fuera el emblema, los corchetes, las frases rotatorias y el SVG del aviso de girar el móvil.
- Imágenes en `juegos/greenlantern/carga/`, sacadas del póster y del logo del repositorio con `herramientas/carga_web.py`.

## 0.3.37 — Casco de piloto de Hal (desarrollo)
- **Casco nuevo:** al ponérselo en la cabina, Hal pasa a llevar el casco verde con visera y máscara de oxígeno (`assets/art/hal_piloto/head__casco.png`), también en vuelo y hasta que se lo quita en el desierto. Se recorta de la imagen original con `herramientas/casco_hal.py`.
- Hal se sienta algo más alto y el cristal de la cabina es más claro, para que se vean el casco y la máscara.

## 0.3.36 — Hal sube y baja del caza de verdad (desarrollo)
- **Subida al Prototipo 7:** Hal trepa con las manos y los pies en los peldaños (cinemática inversa sobre las poses, sin tocar el esqueleto), pasa por encima del borde, se sienta y se pone el casco. Antes subía con los brazos en alto, saltaba de golpe detrás del avión y se desvanecía.
- **Cabina nueva:** burbuja transparente que se desliza sobre el lomo, con parabrisas fijo y asiento. Antes se estiraba como una pirámide opaca.
- **Piloto:** dentro del caza va el propio Hal con casco (`Jet.piloto`), también en vuelo y durante el derrape, en lugar de una bola blanca.
- **Bajada en el desierto:** se quita el casco, se levanta en la cabina y salta al suelo.
- La escalerilla se recoge en vez de desaparecer, el punto de embarque ya no deja una sombra suelta y el técnico del fondo no pasa por detrás de la cabina.
- Ejecutor: guion `bajada` (con `escena=cap1`).

## 0.3.35 — Revisión general: contraste, transiciones y fallos de fase (desarrollo)
**Fallos corregidos** (reproducidos antes con pruebas)
- **Saltar cinemáticas del Capítulo 1:** las animaciones a medias seguían moviendo a Hal con el control ya devuelto (Abin Sur y juramento). `_tween_escena` las registra y `_start_phase` las lleva a su final.
- **Golpes de la fase anterior:** una carga (`drop_block`) o un impacto anunciado (`strike_at`) podían caer y quitar vida tras cambiar de fase.
- **Relevo de Sinestro (Capítulo 4):** tras la explosión, su temporizador podía ponerlo a atacar en la fase de la compuerta.
- **Compuerta de la estación:** si la última zona escaneada quedaba lejos, Sinestro la abría desde fuera de cuadro; ahora llega volando a ras de cubierta. `Npc.walk_to` cancela el paseo anterior.
- **Contador de aros:** ya no suma aros que se están retirando («7/6» en el ascenso).
- **Diálogos:** retrato y cuadro aparecen y desaparecen a la vez (antes, un fotograma de diferencia).

**Mejoras visuales**
- **Noche del desierto:** bruma azul en el horizonte (`Bruma`) y mesetas algo más claras; las siluetas ya no se funden en negro.
- **Interior y cubierta de la estación:** pared con luz de zócalo y suelo con degradado; los trajes negros se separan del fondo.
- Humo de la nave y del caza, resplandores de la estación, farolas y caída de la nave, con borde difuso (`RigBase.mancha`).
- **Rótulos** de año y capítulo con velo oscuro (`UI.velo`).
- **HUD:** iconos y retratos con mipmaps; selector con fondo más opaco e iconos inactivos más visibles.
- **Puño en alto (`raise`):** el brazo ya no tapa la cara de Hal; solo cambian ángulos de la pose.
- **Transiciones:** intro → vuelo de pruebas y primer vuelo → ascenso cambian con la pantalla en negro (`LevelBase.cambio_con_fundido`); en el ascenso las mesetas se hunden sin enseñar el borde de la imagen.
- Pausar durante el fundido no deja el menú tapado por el negro.
- Siete pruebas nuevas: `fundido_en_pausa`, `hud_mipmaps`, `escena_saltada`, `aros_retirados`, `golpes_de_otra_fase`, `cap4_relevos` y `retrato_y_cuadro`.

## 0.3.34 — Hal piloto y Abin Sur con el despiece de Green Lantern (desarrollo)
- Piezas nuevas del usuario calcadas de la hoja de Hal (torso hasta el cinturón, brazo y antebrazo sueltos) y brazo izquierdo aparte: llevan las mismas anclas, proporciones y orden de capas que el traje (`cuerpo_clasico` en `lanterns_piezas.py`). La primera hoja queda en `origen/<p>/<p>_piezas_hoja_v3.png`.
- Escenas de montaje `montaje_hal_piloto_clasico.tscn` y `montaje_abin_sur_clasico.tscn`, con antebrazo, espinilla y bota colgados de su miembro; `montaje_piezas.py leer` admite piezas colgadas.

## 0.3.33 — Rigs de Hal piloto y Abin Sur apoyados y comparados (desarrollo)
- **Abin Sur junto a la nave:** ya no flota; cadera, talones y mano apoyan en el suelo en las tres poses de la escena, que pasan de `cap01.gd` a `AbinRig.POSES`.
- **Hal de rodillas (`kneel`):** la bota de atrás ya no se hunde.
- **Hal derrotado (`down`):** tumbado boca arriba; antes las piernas colgaban unas 60 unidades por debajo del suelo.
- **Brazo izquierdo de Hal y Sinestro:** se veía punteado porque `forearm_l` y `upper_arm_l` estaban importados sin mipmaps en la caché; reimportados. Piezas y anclas sin tocar.
- `guion=reparto comparar=1`: Hal, Sinestro, Hal piloto y Abin Sur en 14 poses sobre su línea de suelo, con medidas. Pruebas nuevas de poses apoyadas y mipmaps.

## 0.3.32 — Hal piloto y Abin Sur ilustrados (desarrollo)
- **Hal con el mono de piloto** y **Abin Sur** dejan el dibujo vectorial: piezas PNG propias a partir de las figuras y hojas del usuario hechas en Gemini (`herramientas/origen/hal_piloto/` y `abin_sur/`), en `assets/art/hal_piloto/` y `assets/art/abin_sur/`. Los civiles siguen en vectores.
- Los dos usan los huesos de Hal (`CON_HUESOS_HAL` en `lanterns_piezas.py`): en el juramento, el traje sustituye al mono pieza a pieza sin saltos de tamaño.
- Los brazos vienen enteros en la hoja y la herramienta los parte por el codo, redondeado a todo el ancho de la manga; reconoce también el puño desnudo.
- Uniones: bota sin la bola del tobillo, cadera sin cara de corte y nuca recta bajo el cuello.
- **Anillo de Abin:** cuando se suelta para buscar a Hal, su guante se queda sin él (`forearm__sin.png`); su halo se apaga con la vida.
- `guion=reparto` admite `solo=hal_piloto` y `solo=abin_sur`.

## 0.3.31 — Kilowog observa el entrenamiento y constructos de Sinestro más legibles (desarrollo)
- **Kilowog en el entrenamiento del Capítulo 4:** deja de seguir a Hal; se queda en su puesto, en la esquina izquierda (`KW_PUESTO`), mirando a la zona. Las cargas y los blancos no aparecen sobre él.
- **Comentarios por eventos** (`_kw_comenta`, frases en `KW_FRASES`): carga parada o estrellada, golpe recibido, derribo, golpe contra la guardia y guardia rota. Solo habla con la radio libre (`Hud.radio_libre`) y tras 4,5 s de silencio; si no, el comentario se descarta en vez de encolarse.
- **Constructos de Sinestro** (`HoldFx`: columnas, burbuja y cuña): contorno oscuro, cuerpo verde con base que apaga el fondo, núcleo claro y halo suave sin aditivo. La placa de las columnas baja hasta el plano de juego. Sus rayos llevan el mismo contorno.
- Los constructos se ordenan por profundidad (antes `z_index` fijo de 2800): ya no tapan a quien pasa por delante.
- **Arreglo:** en la fase `combate`, derrotar a los últimos asaltantes con un mismo golpe dejaba la misión bloqueada (la explosión no saltaba).
- Pruebas `cap4_kilowog_observa` y `cap4_constructos`; guiones `entreno_kilowog` y `constructos_sinestro` del ejecutor.

## 0.3.30 — Kilowog relajado en reposo y llegada continua a la estación (desarrollo)
- **Kilowog de pie:** brazos más bajos y codos casi estirados (`LanternRig.POSE_PROPIA`, solo en `idle`; andar, atacar y volar no cambian).
- **Llegada a la estación K-7 (Capítulo 4):** el corte al acabar el vuelo pasa a ser una frenada continua de unos 3 s (`cap04.gd`, `_paso_frenada`): Hal, Sinestro y la cámara conservan la velocidad que llevaban y se detienen con suavidad, se enderezan poco a poco y se posan los dos en la cubierta (antes Hal se quedaba flotando junto a la estación).
- Una sola estación, que crece en el horizonte hasta ser la del casco (antes se fundían dos a distinta escala); la cubierta entra en plano por la derecha en vez de aparecer de golpe.
- La estela de Sinestro dura hasta que se endereza para aterrizar, y ya no retrocede al posarse.
- Pruebas `kilowog_reposo` y `cap4_llegada`, opción `solo=` en `pruebas/Tests.tscn` y guion `aterrizaje` del ejecutor.

## 0.3.29 — Cabecera sin retrato, iconos nuevos y estela solo en la zona de vuelo (desarrollo)
- **Cabecera:** fuera el retrato circular de arriba a la izquierda; las barras de salud y voluntad se desplazan a la izquierda (`Hud.BAR_X`) con sus iconos delante. También la barra del HUD de piloto.
- **Iconos nuevos** (arte del usuario hecho en Gemini, recortado sobre transparente): los 6 del selector en `assets/ui/constructos/icono_<ranura>.png`, el Anillo de poder en la barra de voluntad (`assets/ui/hud/icono_anillo.png`) y el retrato del ANILLO en los diálogos (`assets/art/retratos/anillo.png`).
- **Estela de Sinestro solo dentro de la zona de vuelo** (el tramo de vuelo guiado del Capítulo 4, `EstelaLinterna.zona`): al salir de ella las chispas se cortan, la cinta se funde en 0,25 s, la cola se borra y el nodo se oculta; al volver a entrar nace de nuevo desde los pies. Prueba nueva en `pruebas/tests.gd`.

## 0.3.28 — HUD más limpio y estela de Sinestro nueva (desarrollo)
- **Diálogo de radio abajo a la izquierda** (retrato, nombre y texto), antes arriba a la izquierda. No pisa el selector (si no cabe al lado, sube por encima) y, con el mando táctil a la vista, se coloca encima del stick.
- **Selector de construcciones compacto**, centrado abajo: una sola cápsula de fondo, sin bordes ni números por casilla; la activa con fondo y subrayado verde y su nombre pequeño encima. Acepta iconos PNG en `assets/ui/constructos/icono_<ranura>.png` (con el icono vectorial de respaldo).
- **Cabecera:** el retrato de Hal (`assets/art/retratos/hal.png`) recortado en círculo sustituye al símbolo del Cuerpo, con el mismo aro que brilla con el anillo; las barras de salud y voluntad no se mueven.
- Las pistas de controles pasan arriba al centro, bajo el objetivo, para dejar libre la parte de abajo.
- **Estela de Sinestro** en el vuelo del Capítulo 4 (`EstelaLinterna`, `scripts/estela_linterna.gd`): cinta continua suavizada (`Line2D` con curva Catmull-Rom, grosor que se afila y degradado de alfa) con núcleo claro y chispas (`GPUParticles2D`, fuera en el perfil Bajo). Nace justo bajo sus pies. Textura opcional en `assets/art/fx/estela_sinestro.png`.
- Encargos de arte para Gemini (iconos del selector, retrato del anillo y textura de la estela) en `docs/gemini_assets_cap4.md`.

## 0.3.27 — Dominio propio del Hub (desarrollo)
- **«Volver al Hub» dentro de otra web:** cuando el juego va incrustado en un iframe, abre `https://www.dcmultiverse.app/`, el dominio propio del Hub, en vez de la dirección de `workers.dev`.

## 0.3.26 — G'nort montado a mano y sus poses (desarrollo)
- G'nort de pie sale exactamente como se montó a mano en el editor (`herramientas/montaje/montaje_gnort.tscn`), con un antebrazo de atrás nuevo de manga y puño de pelo (`forearm_nuevo`), pierna y brazo de atrás propios y cabeza y pierna de delante encima del torso.
- Rodilla: el borde de abajo del muslo se funde con la pantorrilla (`DIFUMINAR` en `montaje_piezas.py`), sin corte recto entre las piezas recortadas.
- Poses: el brazo, con la inclinación, no sube por delante de la cara (`arm_max` 1,45): en vuelo el puño va al frente.
- `validar_piezas.py` no cuenta como agujero ni cerco el borde difuminado a propósito.

## 0.3.25 — Arisia montada a mano y sus poses (desarrollo)
- Arisia de pie sale exactamente como se montó a mano en el editor (`herramientas/montaje/montaje_arisia.tscn`), con un antebrazo de atrás nuevo con guante (`forearm_nuevo`), la pierna y el brazo de atrás adelantados y cabeza y pierna de delante encima del torso.
- Poses: el brazo, con la inclinación, no sube por delante de la cara (`arm_max` 1,45): en puñetazo, golpe fuerte y vuelo el puño va al frente.
- `montaje_piezas.py`: torso propio de cada look (`TORSO_PROPIO`) y huesos de Hal por defecto; `validar_piezas.py` no exige que las anclas de las piezas montadas caigan dentro del PNG.

## 0.3.24 — Kilowog montado a mano y sus poses (desarrollo)
- Kilowog de pie sale exactamente como se montó a mano en el editor (`herramientas/montaje/montaje_kilowog.tscn`), con tres piezas nuevas de Gemini: torso con la cadera y el pantalón hasta los muslos, brazo de delante y antebrazo de atrás con guante.
- `montaje_piezas.py`: piezas nuevas que sustituyen a las de la hoja (`SUSTITUIR`, `NODOS`, con sus anclas medidas en el PNG), lectura de la pierna de atrás desde sus propios nodos y orden de dibujo sacado de la escena: cabeza y pierna de delante encima o debajo del torso por separado (`cabeza_encima`, `pierna_encima`) y orden de las piezas de cada miembro (`orden_pierna`, `orden_brazo`, `orden_brazo_l` en `HalRig`).
- Kilowog montado deja sus ajustes especiales de cabeza y brazo de atrás; el brazo, con la inclinación, no sube de la horizontal (`arm_max` 1,2) y la cabeza no se agacha sobre el puño.
- `validar_piezas.py` no revisa pivotes ni escalones de las piezas montadas a mano.

## 0.3.23 — Ch'p montado a mano y sus poses (desarrollo)
- Ch'p de pie sale exactamente como se montó a mano en el editor de Godot (`herramientas/montaje/montaje_chp.tscn`): figura de 3/4 con la pierna y el brazo de atrás adelantados, la cabeza y la pierna de delante encima del torso y la bota cubriendo la espinilla.
- Cabeza nueva de Ch'p, dibujada aparte (`origen/chp/chp_cabeza.png`); `lanterns_piezas.py` la usa en lugar de la de la hoja.
- `herramientas/montaje_piezas.py leer <personaje>`: convierte el montaje en anclas, huesos y ajustes del esqueleto (`PiezasLanterns.MONTAJE`: hombro y cadera propios y desfase del lado de atrás en `HalRig`), y reescala las piezas estiradas a mano. La escena queda con copias sin reescalar para volver a retocarla.
- Poses: el brazo de Ch'p, contando la inclinación del cuerpo, no sube del hocico (`arm_max` 1,3) y la cabeza no se inclina sobre el puño (`RigBase.head_max`): en puñetazo, golpe fuerte, caída y rodilla el puño pasa bajo la cara.

## 0.3.22 — Ch'p: piernas y cuerpo más gruesos, cabeza reubicada (desarrollo)
- Ch'p de perfil se veía más delgado que su figura de 3/4: muslo y espinilla 1,3 y 1,25 veces más gruesos, brazos 1,15 y el torso algo más ancho por delante (`ENSANCHAR` en `herramientas/lanterns_piezas.py`).
- Cabeza: baja más bajo el cuello del uniforme (`NECK_ENTRA` 14) y se adelanta 2,5 unidades (`CABEZA_ADELANTE`), como en la referencia, donde el hocico queda por delante del pecho.
- Vuelo: el brazo de Ch'p sube más adelantado (`arm_max` 2,1) y deja la cara a la vista.

## 0.3.21 — Ch'p: mano de atrás blanca y cuello asentado (desarrollo)
- `RigBase.back_dark`: oscurecido de las piezas de las extremidades de atrás. Ch'p lo baja de 0,32 a 0,16: el guante blanco de la mano de atrás ya no sale gris apagado.
- La cabeza de Ch'p entra algo más bajo el cuello del uniforme (`NECK_ENTRA` 11), sin hueco en reposo.
- Ejecutor: `guion=reparto solo=<look> separadas=1 escala=N` captura cada pose ampliada desde el propio juego (sin reescalar), para revisar la nitidez real.

## 0.3.20 — Ch'p: vuelo y puñetazo sin tapar la cabeza (desarrollo)
- `RigBase.arm_max`: ángulo máximo del hombro. Ch'p (cabeza enorme) lo tiene en 2,45: en vuelo el brazo sube en diagonal por delante de la cabeza en vez de cruzarla, y no rompe la silueta con la cola.
- La cabeza de Ch'p entra menos bajo el cuello del uniforme (`NECK_ENTRA` 9): en puñetazo y golpe fuerte el brazo pasa por debajo del hocico.

## 0.3.19 — Ch'p con la hoja nueva y plantilla v3 de hoja de piezas (desarrollo)
- Ch'p rehecho con una hoja de Gemini medida en su figura (chibi: cabeza grande, torso corto y piernas cortas): la cabeza ya tiene el tamaño de su referencia, se encaja por el cuello de pelo y entra bajo el cuello del uniforme, y los huesos (muslo, espinilla, brazo y antebrazo) salen de las proporciones de la hoja en lugar de los de Hal.
- Plantilla v3 de la hoja: los dos brazos enteros en la hoja (derecho con anillo, izquierdo sin anillo y con el puño por el lado del pulgar). `lanterns_piezas.py` parte cada brazo por el codo; la mano de atrás de Ch'p ya no sale del revés. Descrita en `docs/PROMPTS_LANTERNS.md`; las hojas anteriores de Ch'p quedan en `origen/chp/` como `_v1` y `_sin_brazo_izq`.
- Se vuelve a medir el corte entre la cabeza y la cola de Ch'p (`CORTES`).

## 0.3.18 — Kilowog, G'nort y Ch'p: cabeza, mano de atrás y volumen (desarrollo)
- Kilowog: la cabeza baja a su sitio sobre los trapecios (ya no flota sin cuello) y el brazo de atrás usa su dibujo propio (`kilowog_brazo_izq.png`): el puño se ve por el lado del pulgar, no del revés. El codo cae donde le toca por los huesos.
- G'nort y Ch'p: la cabeza sube de tamaño hasta el de su figura de referencia (radio 21 y 23 en vez de 15 y 17), se encaja por el cuello de pelo y conserva la altura del cuello. Sin el muñón del cuello ni el cuello cortado en plano.
- G'nort: barriga redonda como la de su figura (el torso crece hacia delante, la espalda y la cola no se mueven), piernas y brazos más gruesos y antebrazo a la medida del brazo en el codo.
- Ch'p: miembros algo más gruesos y cabeza más grande, sin perder su escala.
- Brazo izquierdo propio: si existe `origen/<p>/<p>_brazo_izq.png`, `lanterns_piezas.py` lo parte en `upper_arm_l` y `forearm_l` por el codo. Arisia, Katma, Ch'p y G'nort lo usarán cuando haya dibujo (prompt en `docs/PROMPTS_LANTERNS.md`); hasta entonces usan el brazo derecho sin anillo.
- Herramientas: las piezas estiradas o escaladas rellenan el color de los bordes casi transparentes (acaba el cerco negro); `validar_piezas.py` solo cuenta como cerco el borde oscuro junto a un cuerpo claro. Arisia, Katma, Ch'p y G'nort: 0 fallos. `guion=reparto solo=<look> separadas=1` captura cada pose por separado.

## 0.3.17 — Arisia, Katma Tui y Ch'p: uniones limpias (desarrollo)
- Cuello: el torso de Arisia y Katma ya no trae el muñón del cuello cortado en plano (la mancha de piel o granate tras la nuca). La cabeza se encaja por el cuello de su uniforme, centrada y justo dentro del cuello del torso. Antes, la de Arisia se centraba por las puntas del pelo y quedaba adelantada.
- Cadera y glúteo: la cara de corte elíptica de la pierna del maillot se pinta como la malla negra del muslo (con los colores del propio muslo) y su borde de abajo se funde con él. Ya no hay escalón entre el maillot y la pierna.
- Hombro, codo y rodilla: la tapa redonda de arriba del brazo, el antebrazo y la espinilla se funde con la pieza de debajo. Brazo y antebrazo usan el reparto de largo de la hoja (mismo largo total que Hal): antes el antebrazo quedaba con la mitad de grosor que el brazo en el codo y el brazo extendido se veía deformado.
- Bordes: el negro del traje que el quitado de fondo volvía en parte transparente (costuras, paneles laterales de Katma, rodilla, cara de corte) vuelve a ser opaco. Se acaban los bordes sucios que dejaban ver el fondo.
- Ch'p: el hueco de fondo entre la cola y la espalda se cierra con el pelaje de la cola, en sombra junto a la espalda, y la costura se repasa con el inpainting de OpenCV. Su cabeza se centra en el cuello del uniforme y conserva la altura, para que el brazo no le tape el hocico al golpear.
- Herramientas: `herramientas/lanterns_piezas.py` hace todo esto al recortar las piezas (necesita `opencv-python-headless`). El nuevo `herramientas/validar_piezas.py` comprueba pivotes, márgenes de recorte, píxeles semitransparentes dentro de cada pieza, cerco oscuro y el escalón de grosor en codo y rodilla. Arisia, Katma y Ch'p pasan de 21 fallos a 0. La hoja de revisión `guion=reparto solo=<look>` dibuja las poses algo más pequeñas para que no se solapen.

## 0.3.16 — Kilowog corregido: proporciones, cuello y hombro (desarrollo)
- Kilowog con piezas tiene su propio esqueleto, medido en su figura ilustrada: piernas y antebrazos más largos, cabeza en proporción y algo más de alto. Antes usaba los huesos del Kilowog vectorial, con piernas muy cortas, y las piezas salían estrechadas (piernas finas y brazos cortos frente a un torso enorme). Los huesos se guardan en `PiezasLanterns.HUESOS`.
- Cuello y nuca: el torso ya no trae el muñón del cuello cortado en plano, que asomaba delante de la cabeza, y la cabeza ya no trae la banda gris del cuello del traje en la nuca. El cuello de la cabeza entra limpio bajo el cuello del uniforme. Se quita la recolocación de cabeza y hombro que solo servía al dibujo vectorial.
- Hombro: el hueco negro liso que Gemini dejó en el hombro del torso se pinta como un hombro de traje sombreado, sin rebordes al mover el brazo.
- `herramientas/lanterns_piezas.py` hace estas limpiezas al recortar las piezas. Ejecutor: `guion=reparto solo=<look>` dibuja un personaje grande en siete poses.
- Tests: los huesos propios de Kilowog se aplican (TESTS OK 937).

## 0.3.15 — Reparto del Cuerpo ilustrado y Guardianes de frente (desarrollo)
- Tomar-Re, Salaak, Kilowog, Arisia, Katma Tui, Ch'p y G'nort dejan el dibujo vectorial y se montan con piezas ilustradas generadas en Gemini, como Hal y Sinestro. Tomar-Re y Salaak llevan su cabeza sobre el traje de Hal; Kilowog, Arisia y Katma (con un cuerpo más femenino), Ch'p y G'nort tienen cuerpo propio. Todos tienen su aura PNG en el perfil Bajo. El cañón de Kilowog se sigue dibujando sobre sus piezas.
- `herramientas/lanterns_piezas.py` recorta las piezas de cada hoja, calcula sus anclas sobre el esqueleto de cada personaje y escribe `scripts/piezas_lanterns.gd`. Los originales quedan en `herramientas/origen/<personaje>/` y los prompts en `docs/PROMPTS_LANTERNS.md`.
- Los Guardianes del Universo se ven de frente con su figura ilustrada; el anciano de melena blanca larga es el portavoz. Retrato nuevo del Guardián (ya no pierde parte del pelo al quitar el fondo) y retrato del anciano, los dos con boca y parpadeo (`herramientas/guardianes_png.py`).
- Los Guardianes hablan más y con varias voces: el anciano (portavoz) y los Guardianes reformista, tradicionalista, pragmático, investigador y mediador se reparten las frases de los capítulos 2 a 8, con algunas nuevas.
- Las piezas nuevas y la cabeza de Sinestro generan mipmaps, para que no se pixelen al reducirse.
- Ejecutor: `guion=reparto` captura en fila a Hal, los Linternas y los Guardianes en varias poses y perfiles.
- Tests: piezas y auras de cada Linterna, figuras de los Guardianes, voces del consejo y recortes de sus retratos (TESTS OK 930).

## 0.3.14 — Aura del anillo ilustrada en el perfil Bajo (desarrollo)
- En el perfil de rendimiento Bajo, Hal y Sinestro ya no muestran el aura del modelo antiguo (cápsulas del esqueleto y un círculo en la cabeza). Cada pieza dibuja su propia aura, un contorno verde de neón con resplandor generado en Gemini, que sigue su silueta y brilla más con el anillo activo. Se pinta en modo aditivo y sin shader, así que cuesta lo mismo que antes. Los perfiles Alto y Medio siguen con el halo del shader.
- `herramientas/halo_piezas.py` alinea cada aura de `herramientas/origen/halo/` con su pieza (la silueta del contorno se lleva a la caja de la pieza) y escribe `assets/art/<personaje>/<pieza>__halo.png`. Comprueba el solapamiento con la pieza (todas entre el 86 % y el 100 %). Sin auras PNG, el perfil Bajo vuelve al halo vectorial.
- Ejecutor: opción `perf=0..2` para forzar el perfil de rendimiento.
- Tests: las 9 auras de Hal y la cabeza de Sinestro existen y tienen el margen del halo.

## 0.3.13 — Sinestro ilustrado (desarrollo)
- Sinestro deja el dibujo vectorial: se monta con piezas ilustradas, como Hal. La cabeza (piel magenta, pelo negro con pico de viuda, orejas en punta y bigote fino) se recorta de una figura generada en Gemini (`docs/PROMPTS_SINESTRO.md`). Lleva el mismo uniforme del Cuerpo, así que el cuerpo usa las piezas de Hal sobre el esqueleto de Sinestro, algo más alto.
- `HalRig` admite piezas por personaje: `carpeta` (`assets/art/<carpeta>/`) y `anclas_propias`. Las piezas que el personaje no tiene salen de las de Hal. `LanternRig` las enciende solo para Sinestro; Kilowog, los demás Linternas y los civiles siguen en vectores.
- `herramientas/sinestro_piezas.py` recorta la cabeza con los mismos cortes que la de Hal y comprueba que el cuerpo de la figura sigue siendo el de Hal. La hoja de piezas y el brazo izquierdo de Sinestro quedan en `herramientas/origen/sinestro/` como respaldo.
- Tests: Sinestro usa su cabeza propia y el torso de Hal (TESTS OK 765).

## 0.3.12 — Constructos v2 y efectos ilustrados (desarrollo)
- Versión 2 de puño, martillo, espada, lanza, cúpula, cañón y muro-ariete. Las armas empuñadas se anclan por su punto de agarre (no por el extremo de la imagen): el anillo del mango del martillo, la empuñadura de la espada, el final del asta de la lanza y el collar de la culata del cañón caen en la mano del anillo, y cada una se escala para que la cabeza, la punta o la boca queden donde golpea el juego. El puño trae su cola de energía, sin corte en la muñeca.
- Efectos ilustrados nuevos: estela del tajo de la espada (un arco centrado en la mano que gira con la hoja y aparece a medida que el brazo barre), estela de velocidad del puño, rayo ligero y esfera cargada del cañón (girados hacia donde vuelan), fogonazo y remolino de carga en la boca, y onda en el suelo bajo el martillo. Sin imagen, cada uno vuelve a su forma vectorial.
- `impacto_escudo` ya tiene su imagen (ondas de empuje y esquirlas).
- `herramientas/constructos_png.py`: las versiones nuevas se entregan como `<ranura>v2.png` y conviven con la anterior en el origen; se usa siempre la más alta.
- El arte de los constructos se carga al entrar en el nivel (`ConstructFx.precargar`) y no al primer golpe.
- Lanza: estocada más recta (sigue al antebrazo como mucho ±0,1 rad).
- Ejecutor: el tiempo que cuesta guardar una captura (~0,12 s) ya no cuenta en el reloj del guion; antes la segunda captura de un ataque se adelantaba y caía antes de lo que se quería ver.
- Revisión: los disparos enemigos que devuelve el escudo ya no se dibujan con el rayo del cañón; la estela de la espada mide el barrido con `angle_difference` (sin saltos al cruzar ±π).
- Tests: todas las ranuras de `ConstructFx.ARTE` cargan (TESTS OK 762).

## 0.3.11 — Constructos anclados a la mano del anillo (desarrollo)
- Las armas empuñadas salen de la mano real del anillo (codo y mano del rig de Hal, cada fotograma) y siguen la dirección del antebrazo: el martillo traza el mismo arco que el brazo al alzar y golpear, la espada deja una estela con las posiciones reales del tajo, la lanza sale del puño casi horizontal y el muro-ariete nace a la altura de la mano. Espada, lanza y embestida ya acompañan a Hal en vez de quedarse donde empezó el golpe.
- El puño de luz nace en la mano del anillo y sale disparado; el gancho tira la cuerda desde la mano.
- Cañón: culata en la mano, gira hacia el objetivo, carga visible en la boca antes del disparo fuerte, retroceso y fogonazo al disparar, y el proyectil sale de la boca (también en el vuelo guiado). Los disparos de Hal ya no son orbes planos: rayo alargado en la dirección del vuelo (ligero) y esfera cargada con anillos que giran (fuerte).
- Integración 2.5D: sombras en el suelo bajo la cabeza del martillo (se concentra al bajar), la lanza, el cañón, el muro y el puño; anillo de contacto bajo la cúpula; los destellos de impacto se dibujan por encima del enemigo golpeado.
- Cúpula del escudo más grande (unos 520 × 335): Hal queda entero dentro, con los pies en el centro de la elipse de su base y algo más translúcida; el anillo de contacto del suelo tiene el mismo ancho y aplastamiento que esa base. Los disparos se bloquean al tocar su borde (`Hal.shield_box`), no al llegar al cuerpo.
- Ejecutor, guion `constructos`: Hal invulnerable durante la prueba (un disparo enemigo ya no interrumpe el ataque capturado) y una captura más a mitad de cada ataque fuerte.

## 0.3.10 — Constructos ilustrados (desarrollo)
- Las construcciones del anillo usan ya las imágenes generadas a partir de `docs/PROMPTS_CONSTRUCTOS.md`: puño, martillo, espada, lanza, cúpula del escudo, muro-ariete, cañón, plataforma, garra del gancho, propulsor e impactos de golpe y de corte. Mismos golpes, tiempos y sonidos; sin imagen, cada uno vuelve a su forma vectorial.
- `herramientas/constructos_png.py` pasa cada imagen (sobre negro) a su ranura: alfa por luminancia para que el brillo quede semitransparente, recorte y 1024 px como mucho, con mipmaps. Las imágenes conservan su proporción dentro de la caja del constructo; la plataforma se estira a su huella y el propulsor y la cúpula dejan ver a Hal dentro.
- `impacto_escudo` llegó como copia exacta de `embestida`: queda con las ondas vectoriales hasta tener la imagen buena. Las JPEG de origen no entran en el juego (`.gdignore`).
- Guion nuevo del ejecutor `constructos`: las seis construcciones, ligero y fuerte, con captura en el instante del golpe.
- Tests: las 12 ranuras cargan y `impacto_escudo` vuelve al vector (TESTS OK 742).

## 0.3.9 — Hal: piezas pulidas, mano izquierda sin anillo, halo con su silueta y constructos con identidad (desarrollo)
- Piezas limpias: fuera motas sueltas, el cerco oscuro casi transparente del recorte y la línea de la mandíbula que quedaba pegada al cuello del torso; la cabeza solo conserva la columna del cuello que va bajo el torso.
- Brazo izquierdo propio (`upper_arm_l` y `forearm_l`, dibujado aparte en `herramientas/origen/hal_brazo_izq_c.png`): guante sin anillo y puño visto por el pulgar, así ya no hay «dos manos derechas» en `jab_l`, `cast` o `block`. El anillo y su brillo solo van en la mano derecha.
- Halo verde con la silueta real de las piezas (`shaders/halo_piezas.gdshader`, aditivo): tenue en reposo, crece con el anillo y ya no es un contorno de cápsulas pegado encima. Con rendimiento bajo sigue el vectorial.
- Cabeza preparada para expresiones (`HalRig.expresion` → `head__<expresion>.png`, mismas anclas).
- Poses: `kneel` ya no se hunde bajo el suelo (la rodilla quedaba 60 unidades por debajo, también en la cinemática de Abin Sur). `cast` deja de parecer un `jab_r` (brazo alto, cuerpo atrás) y hay poses propias para el cañón (`aim`, con la izquierda sujetando la muñeca), la estocada de la lanza (`thrust`) y la plataforma (`summon`).
- Ataques con más identidad: el jab izquierdo es un directo con el guante (más corto, sin puño de luz) y el derecho y el remate proyectan el puño; impactos propios al acertar (onda y rayos en el golpe, tajos cruzados en la espada, ondas de empuje en el escudo).
- Ranuras de arte en los constructos (`ConstructFx.ARTE`): si existe `assets/art/constructos/<ranura>.png` se dibuja en lugar del vector sin tocar la lógica; prompts listos en `docs/PROMPTS_CONSTRUCTOS.md`.
- Hoja de poses de Hal para `SpriteFrames` (`guion=hoja_hal` del ejecutor → `assets/art/hal_hoja/`): celdas iguales, fondo transparente, pies en el mismo punto de cada celda y aviso si una pose toca el borde.
- Tests: piezas, Abin y Linternas sin piezas, expresión de reserva, poses y pivotes de las ranuras (TESTS OK 729).

## 0.3.8 — Hal: cabeza, torso y brazo de la figura montada por Gemini (desarrollo)
- La cabeza (con el cuello alto del traje), el torso y el brazo salen ahora de la figura de pie que montó Gemini con las piezas de SpriteCook (`herramientas/origen/hal_figura_gemini.png`): mismas proporciones que la referencia, cuello natural y emblema a la vista. El costado del torso que tapaba el brazo se rellena con el torso de SpriteCook alineado debajo.
- El antebrazo, las piernas y las botas siguen saliendo de la hoja de SpriteCook (el puño de la figura salía recortado contra la cadera). `herramientas/hal_piezas.py` genera las siete piezas de las dos imágenes e imprime las anclas para `HalRig.PIEZAS`.

## 0.3.7 — Hal con traje ilustrado y retratos nuevos del reparto (desarrollo)
- Hal Jordan con el traje dibujado por piezas: cabeza con antifaz, torso con el emblema, brazos, guante con el anillo, piernas y botas salen de una hoja generada con SpriteCook (`herramientas/origen/hal_piezas_hoja.png`), recortada con `herramientas/hal_piezas.py` en `assets/art/hal/` y colocada sobre el esqueleto de siempre, así que conserva todas las poses, el vuelo y las construcciones. El halo verde sigue siendo el vectorial; con construcciones activas el anillo brilla más. Las piezas usan mipmaps para no pixelarse al reducirse.
- Montaje ajustado a la referencia de Gemini (comprobado también fuera del juego): cabeza y pierna delantera bajo el torso, la cabeza más baja (`NECK_DROP`) para que asiente en el cuello del traje y el hombro hacia la espalda (`SHOULDER_BACK`, en la propia articulación, así las construcciones siguen saliendo del puño) para que se vea el emblema. Hal piloto, la transformación del juramento, Abin Sur y el resto de Linternas siguen con su dibujo vectorial.
- Retratos nuevos de diálogo (ilustración externa, con parpadeo y habla): Hal, Sinestro, Abin Sur, Kilowog, Guardianes, Torre de control, y los primeros de Tomar-Re, Katma Tui, Salaak, Ch'p, G'nort y Arisia. Herramientas `herramientas/retrato_recorte.py` (recorte y encuadre) y `retrato_fotogramas.py` (fotogramas de parpadeo y habla).

## 0.3.6 — Capítulo 3: Centro de coordinación nuevo y música sin cortes (desarrollo)
- Centro de coordinación de Oa rehecho como sala de operaciones a varias alturas: ventanal al espacio por el que despegan Linternas, dos galerías de operadores (siluetas sin rasgos) con consolas vivas, tableros de actividad con luces y gráficas, banda de códigos de sector, pilares con pulsos de luz y, en el centro, un mapa holográfico de sectores que gira proyectado desde un estrado. El sector 2814 parpadea y los cuatro sectores en alerta mandan haces de datos a las consolas de la sala, cada una con su pantalla (conflicto, desastre, crimen, tecnología). La cámara abre en plano general antes de bajar a la sala; más operadores y un Linterna en vuelo.
- Música sin cortes: el lecho armónico de los placeholders se liga entre compases (antes caía el volumen en cada barra) y el bajo ya no chasquea entre notas; el paso automático de una sección a otra ya no hace un bache de ~10 dB (transición propia, al final del clip y sin fundido); la intensidad por enemigos sube enseguida pero solo baja tras 4 s de calma, así las capas no entran y salen con cada enemigo; latencia de audio de la web a 60 ms para evitar microcortes en el modo sin hilos.
- Comprobado con el recorrido del Capítulo 3: el gestor no reinicia ninguna pista al cambiar de fase, de subzona o de diálogo. Opción del ejecutor `audio_log=1` para ver cada cambio de tema.
- Tests: centro de coordinación, volver a la subzona sin reiniciar la música, encadenado sin bache e histéresis de la amenaza (TESTS OK 697).

## 0.3.5 — Banda sonora planificada y música modular (desarrollo)
- Diseño musical de toda la campaña en `docs/BANDA_SONORA.md`: el motivo del anillo como idea común, color por época (Oa 2007, el Cuerpo en 2012, Korugar, la fractura), cinco familias de temas (exploración, entrenamiento, tensión, combate/crisis, cierre) con carácter, instrumentación, tempo y variación, prompts para música IA o DAW, y asignación por capítulo y fase.
- Buses nuevos: Música, SFX, UI (pitidos `ui_*`) y Ambiente; UI y Ambiente cuelgan de SFX, así que los controles de volumen de siempre siguen valiendo.
- Gestor de música modular (`scripts/audio/`, solo con lo nativo de Godot): fundidos cruzados sin cortes, no reinicia el tema que ya suena y recupera uno que se estaba apagando; capas por intensidad (`AudioStreamSynchronized`) y secciones que se encadenan (`AudioStreamInteractive`). En combate, la intensidad sube con los enemigos vivos y baja al despejar la zona.
- Mapa tema → archivo (`MapaMusical`): basta copiar los `.ogg` definitivos a `assets/musica/<tema>/` para que suenen, sin tocar código. `Sfx.music("musica_…")` sigue funcionando.
- Placeholders nuevos por capas para los seis temas y tres ambientes (Oa, espacio, Korugar), sintetizados con `herramientas/generar_audio.py capas`, en bucle sin costura. Los capítulos 1–8 usan ya el tema que toca en cada fase.
- Tests: buses, catálogo, mismo tema sin reinicio, fundido al cambiar, recuperación, capas, secciones, compatibilidad de `Sfx.music`, fases y amenaza (TESTS OK 691). El paquete web pasa de 9,3 a 14,4 MB por las capas.

## 0.3.4 — Capítulo 3: transporte civil nuevo, Kilowog siempre en vuelo, vuelo de la prueba conjunta y gancho más exigente (desarrollo)
- Desvío de Sinestro: el objetivo a proteger es ahora un transporte civil con sprite propio (generado con SpriteCook, `assets/art/capsula_civil.png`) sobre la plataforma holográfica. Se mantienen el aviso ámbar por lado, la burbuja verde, los daños y la integridad en 10 segmentos.
- Kilowog vigila siempre en vuelo: aparece ya en el aire en las tres secciones del simulador y en la estación de la prueba conjunta, y no aterriza al terminarlas.
- Anclaje con el GANCHO: los restos derivan unas cuatro veces más rápido (y más cuanto más avanzas), salen hasta tres a la vez y perder tres reinicia el ejercicio.
- Prueba conjunta, tramo de vuelo (Hal vuela solo; Kilowog y Sinestro hablan por el anillo): aros en ola, aros ámbar (a toda velocidad) y azules (frenando) con →/←, eslalon entre asteroides, drones de práctica, pasillo de minas y aproximación frenando a la estación. Unos 50 s en lugar de 25.
- Al llegar a la estación, Kilowog y Sinestro reciben a Hal y explican la prueba antes de empezar; Sinestro también la sigue desde el aire.
- Ejecutor: guion `conjunta` (escena=cap3). Tests: deriva rápida, reinicio por pérdidas, vuelo sin escolta, diálogo de llegada y Kilowog en el aire (TESTS OK 576).

## 0.3.3 — Ajustes del Capítulo 3: postura de Hal, cápsula de Sinestro y gancho de cuerda (desarrollo)
- Incluye todo lo anterior marcado «Sin versión» (capítulos 3–8, Gran Archivo, sistemas modulares).
- Postura de Hal: al cambiar de escena se reinicia por completo (vuelo guiado, ataque, escudo, giro y pose). Al cerrar cada prueba de Kilowog y Sinestro, baja planeando al suelo en vez de quedarse suspendido en pose de vuelo.
- Cápsula del desvío de Sinestro rediseñada: transporte con casco sombreado, cabina, ventanillas, timón, motor y plataforma holográfica. El lado por el que llega un orbe se ilumina en ámbar, cada orbe parado enciende una burbuja verde y los impactos dejan quemaduras, humo y chispas. La integridad se ve en 10 segmentos.
- GANCHO: ahora es una cuerda de energía simulada que sale con latigazo, se comba, se tensa con rebote, sigue al objetivo y acaba en una garra que se cierra. Los restos anclados quedan sujetos por un cable que se balancea, hasta una estaca en el suelo.
- Ejecutor: guion `sinestro_ajustes` (escena=cap3) con capturas de los tres puntos. TESTS OK 570.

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
