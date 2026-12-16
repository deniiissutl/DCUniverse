# Constructos de Hal Jordan: diseño de combate

Documento de diseño de jugabilidad (propuesta, sin implementar). Amplía el catálogo general de
`03_JUGABILIDAD_Y_SISTEMAS.md` §3 y parte del estado actual de `scripts/hal.gd`: cada ranura
tiene ataque ligero y fuerte (puño y martillo, espada y lanza, escudo con empujón o cúpula
mantenida, cañón con disparo o carga).

Problema de base: el puño ligero y la espada ligera se notan casi iguales (cuerpo a cuerpo
corto, poco empuje, aturden 0,35–0,45 s). La propuesta da a cada constructo **un eje propio**:
cómo se mueve el enemigo al recibir el golpe, en qué parte de la profundidad 2.5D (`wz`)
actúa y qué puede hacer con el escenario.

## Ejes de diferenciación

| Constructo | Distancia | Profundidad (`wz`) | Qué le pasa al enemigo | Coste | Función única |
|---|---|---|---|---|---|
| Puño | 130–240 | media (±52) | **lo aleja** | 0 | Recarga Voluntad y lanza enemigos contra otros |
| Martillo | 40–320, desde arriba | ancha (±95) | **lo tumba en el sitio** | 18 | Rompe guardias y el suelo |
| Espada | 0–190 en arco | **muy ancha (±80)** | **lo deja quieto** | 0 | Combo sostenido, cortes y parada de proyectiles |
| Lanza | 10–360 en línea | **estrecha (±38)** | lo atraviesa | 14 | Perfora toda la fila del mismo carril y se queda clavada |
| Escudo / cúpula | radio propio | radial | lo cambia de carril / lo refleja | 4 + 9/s | Protege a otros y contiene explosiones |
| Cañón | hasta 1400 | según el objetivo | lo interrumpe / daño en área | 3 / 22 | Alcance, interrupción y activar cosas a distancia |

---

## 1. Puño de energía (ataque ligero de la ranura 0)

**Rol.** Ataque básico, gratis y seguro, para controlar la distancia. Mantiene viva la Voluntad.

**Comportamiento.**
- Se mantiene la cadena actual: jab izquierdo con el guante (130), jab derecho con el puño
  de luz (190) y remate (240, derriba).
- **Nuevo:** cada impacto del puño de luz devuelve +2 de Voluntad, y el remate +5. Bucle de
  riesgo y recompensa: hay que acercarse para cargar los constructos caros.
- El remate convierte al enemigo en **proyectil**: si choca con otro enemigo u objeto en su
  recorrido, ese objetivo recibe 8 de daño y queda aturdido 0,4 s.

**Enemigos y entorno.**
- **Pesado con escudo frontal:** sin daño, pero cada golpe acumula *presión*; a los 3 golpes
  se desequilibra 0,8 s y queda expuesto. Solución lenta pero gratis.
- **Drones:** el remate los lanza contra la pared, rebotan y quedan aturdidos.
- **Entorno:** empuja cajas, escombros y carros en el eje x (puzles de `Entorno`: empujar
  algo sobre una placa, cubrir un hueco).

**Sensaciones.** Ritmo rápido, sonido seco, parada corta (0,03 / 0,05 s), sin temblor de
cámara. El remate se nota «pesado» por el empujón visible, no por efectos de pantalla.

## 2. Martillo (ataque fuerte de la ranura 0)

**Rol.** Rompe guardias y controla en vertical. Golpe de compromiso.

**Comportamiento.**
- Golpe descendente con 0,36 s de preparación, no cancelable.
- **Nuevo, armadura ligera al alzar:** los golpes ligeros no lo interrumpen, los fuertes sí.
- **Nuevo, caída en picado desde el aire:** si Hal está a más de 150 de altura, baja en
  picado. El radio de la onda crece con la altura (×1 a ×1,6) y también la preparación
  (hasta +0,15 s).
- La onda de choque cubre ±95 de profundidad: el ataque con más reparto lateral.

**Enemigos.**
- **Pesado con escudo:** rompe la guardia (`breaks_guard`) de un golpe.
- **Drones e interceptores:** los que estén por debajo de la cabeza del martillo **caen al
  suelo** y quedan en tierra 1,2 s, al alcance del puño y la espada.
- **Coloso:** mucho daño a piezas de soporte (patas, anclajes), poco a piezas en alto.
- **Linternas a contener:** prohibido; un martillazo cuenta como «herido».

**Entorno.**
- Rompe suelos frágiles (pasos hacia abajo), aplasta placas de presión, clava pilotes.
- Agrieta los cristales de `prop.gd`, pero no los rompe.

**Sensaciones.** Anticipación muy marcada (el brazo se levanta y el martillo crece), parada
de 0,08 s, temblor 14, anillo de impacto en el suelo y sonido grave.

## 3. Espada (ataque ligero de la ranura 1)

**Rol.** Daño continuo de cerca con un arco que cubre la profundidad. Herramienta para grupos
de infantería.

**Comportamiento.**
- Lo contrario del puño: **empuja muy poco** (90 → 40) para que el enemigo **se quede en el
  sitio** y se pueda encadenar sin perseguirlo.
- Arco de ±80 de profundidad (hoy ±55): barre enemigos de carriles cercanos.
- Cadena de 3 tajos con daño creciente (7 / 7 / 12, invirtiendo el orden actual).

**Enemigos.**
- **Pesado con escudo:** rebota con chispas, sin daño, 0,2 s de retroceso para Hal.
- **Proyectiles enemigos normales:** un tajo que coincide con el proyectil lo destruye
  (parada). Los disparos pesados y los rayos no se pueden parar.
- **Interceptores:** su esquiva falla más contra la espada (`agile 1.6`, ya existe).

**Entorno.**
- Corta cables, redes, cuerdas y conductos de energía (desactivar un generador inhibidor
  cortando su cable, alternativa al cañón). No mueve objetos.

**Sensaciones.** Velocidad y fluidez, estela de luz en arco, parada mínima, sin temblor,
tono agudo y limpio. El arma «de ritmo».

## 4. Lanza (ataque fuerte de la ranura 1)

**Rol.** Perforación en línea y alcance medio. **Premia leer la profundidad 2.5D.**

**Comportamiento.**
- Estocada de 360 con carril estrecho (±38) que perfora (`pierce`): atraviesa a todos los
  enemigos de la fila. Si no están alineados, falla.
- **Nuevo, alineado:** cada enemigo atravesado después del primero recibe +25 % de daño.
  Combinación natural: empujón del escudo para cambiar de carril y luego lanza.
- 0,44 s de recuperación sin cancelar con la esquiva hasta la mitad.

**Enemigos.**
- **Pesado con escudo:** perfora la guardia **solo de frente y alineado**, con medio daño y
  sin romperla. Alternativa de precisión al martillo.
- **Coloso:** llega a puntos débiles en alto o protegidos (núcleos, juntas) sin entrar en
  su zona de pisotones.
- **Drones:** mucho daño en el mismo carril; inútil si no.

**Entorno (sistema `Construcciones`, ancla).**
- Si la punta toca una pared o estructura, **se queda clavada 3 s**: barra para posarse,
  bloqueo de una compuerta que se cierra o ancla que fija una pieza que se cae.
- Revienta cerraduras y paneles a distancia media.

**Sensaciones.** Zancada larga, línea de luz que se queda un instante, golpe seco y agudo;
cada perforación extra suena un poco más alto.

## 5. Cúpula / escudo (ranura 2)

**Rol.** Defensa activa y **protección de otros**: el único constructo pensado para civiles,
aliados y objetivos que proteger.

**Comportamiento.**
- **Ligero (empujón):** el muro-ariete actual (150, mucho empuje, aturde 0,9 s). **Nuevo:**
  manteniendo arriba o abajo al empujar, el enemigo cambia de carril (±80 en `wz`).
- **Fuerte (mantenido):** 4 al activar y 9/s mientras dura. Se conserva el contraataque al
  soltar en los 0,7 s siguientes a un bloqueo.
- **Nuevo, bloqueo perfecto:** en los primeros 0,15 s tras activarlo, los proyectiles
  **vuelven** hacia quien los disparó con el doble de daño.
- **Nuevo:** mientras está mantenido, Hal se mueve al 40 % de velocidad.
- **Nuevo, cúpula compartida:** civiles y aliados dentro del radio quedan protegidos
  (herramienta principal de `ChapterBase` para «proteger»).

**Enemigos.**
- **Ataques de área de pesados y Coloso:** los aguanta, con gasto fuerte de Voluntad por impacto.
- **Linternas a contener sin herir:** el empujón no cuenta como herida; una cúpula sobre una
  Linterna aturdida la **encierra** (enlace con el sistema `Captura`).
- **Drones kamikaze y minas:** explotan sobre la cúpula sin hacer daño.

**Entorno.**
- Sobre una mina o un barril, la **explosión queda contenida** dentro.
- Aguanta derrumbes; atraviesa gases, fuego y zonas de energía; desvía chorros de vapor o energía.

**Sensaciones.** Zumbido grave al mantener, tintineo en cada bloqueo, destello más intenso en
el bloqueo perfecto. **El borde se agrieta según la Voluntad que queda.**

## 6. Cañón / arma pesada (ranura 3)

**Rol.** Alcance, **interrupción** y activar cosas a distancia. Único ataque que llega a toda
la pantalla, así que su daño debe ser bajo.

**Comportamiento.**
- **Ligero (3, rápido, autoapuntado a 1400):** poco daño (7), pero **interrumpe** a los
  enemigos que cargan un ataque (preparación visible).
- **Fuerte (22):** **nuevo, carga mantenible** de 0,32 a 1,0 s: radio de explosión de 170 a
  260 y daño de 28 a 40. El retroceso empuja a Hal hacia atrás (en el aire, de 150 a 300).
- La explosión es esférica: daño en área que no depende de estar cerca.

**Enemigos.**
- **Drones e interceptores:** respuesta antiaérea natural.
- **Pesado con escudo:** bloquea el disparo ligero, pero un disparo cargado que explota
  **detrás** de él sí le hace daño. Premia la puntería.
- **Coloso:** derriba piezas en alto (brazos de cañón).
- **Riesgo para terceros:** la explosión daña civiles, estructuras a proteger y Linternas a
  contener, y penaliza la puntuación.

**Entorno.**
- Detona minas a distancia, destruye generadores inhibidores, rompe los cristales que el
  martillo solo agrieta y acciona interruptores lejanos o en alto.

**Sensaciones.** Destello en la boca, retroceso visible del cuerpo, temblor 2 en ligero y
6–12 en cargado. La carga con sonido que sube de tono; el disparo, un bajo profundo.

---

## Sinergias (rutas de juego)
- **Escudo (empujón de carril) → Lanza:** juntar enemigos en un carril y atravesarlos.
- **Puño (remate) → Cañón:** lanzar un enemigo contra un grupo y rematar con la explosión.
- **Martillo (derribar drones) → Espada:** bajar amenazas aéreas y acabarlas con el combo.
- **Escudo (bloqueo perfecto) → contraataque → Martillo:** el ciclo defensivo abre el golpe caro.
- **Puño (recarga de Voluntad) → constructo caro:** la energía decide el ritmo de la pelea.

## Qué constructo responde a cada amenaza

| Amenaza | Respuesta ideal | Alternativa | Ineficaz |
|---|---|---|---|
| Infantería en grupo | Espada | Martillo | Lanza (si no están alineados) |
| Pesado con escudo frontal | Martillo | Lanza de frente / Puño (presión) / cañón cargado detrás | Espada |
| Drones e interceptores | Cañón | Martillo (derribar) / Lanza alineada | Puño |
| Coloso (piezas en alto) | Lanza / Cañón | — | Espada |
| Coloso (soportes) | Martillo | Puño | Cañón ligero |
| Linternas a contener | Escudo / Puño | — | Martillo, Cañón |
| Proteger civiles y objetivos | Cúpula | Cañón ligero (interrumpir) | Cañón cargado |
| Minas y explosivos | Cúpula (contener) / Cañón (detonar) | — | Cuerpo a cuerpo |

## Notas de implementación
- Lo nuevo encaja en los diccionarios de `player_attack`; faltan campos: `pressure`,
  `lane_shift`, `parry_proj`, `anchor`, `reflect`, `charge`.
- La adaptación del Coloso (cambia según el constructo que más daño le hace) gana sentido con
  esta tabla: obliga a rotar de constructo.
- Cada cambio entra como subida de versión con su entrada en el CHANGELOG, y se prueba con
  teclado, mando y táctil.
