# Ilustraciones del prólogo del Capítulo 5 (2007-2012)

Los fondos, la luz y las estelas ya están en el juego. Lo que falta son **figuras con poses que el
esqueleto de los personajes no puede dar**: giros de tres cuartos, escorzos, telas y caras.

## Cómo se ponen

1. Guarda el PNG con el nombre exacto en `assets/art/flashback/arte/` (crea la carpeta).
2. Abre el proyecto en Godot para que lo importe. No hay que tocar código.
3. Para verlo: `escena=cap5 guion=flashback ano=0` en el ejecutor (0 = 2007 … 5 = 2012).

Si el archivo no está, sale el personaje actual. Se pueden ir añadiendo de uno en uno.

**Reglas para todas**
- PNG con transparencia real, sin fondo, sin sombra en el suelo, sin texto ni marca de agua.
- Figura entera dentro de la imagen y **apoyada en el borde inferior** (los que vuelan, centrados).
- **Sin pintar** el haz, la estela, el martillo ni la cúpula: los pone el juego encima.
- Mismo traje, colores y acabado que las piezas de `assets/art/hal/` y los retratos de `assets/art/retratos/`.
- Verde del Cuerpo `#2fbf71`, luz `#59ff8c`, luz viva `#e0ffeb`, sombras `#021209`.
- «Punto de luz» es dónde debe caer el anillo o los pies, en % desde la esquina superior izquierda
  de la imagen: de ahí nacen el haz y la estela. Si no puede caer ahí, se cambia el segundo valor de
  esa figura en la tabla `FIGURAS` de `scripts/levels/cap05_flashback.gd`.

## Lista por prioridad

| # | Año | Archivo | Resolución | Punto de luz |
|---|---|---|---|---|
| 1 | 2010 | `2010_civiles.png` | 1600×760 | no usa |
| 2 | 2009 | `2009_hal.png` | 1800×920 | pies: 6 %, 70 % |
| 3 | 2009 | `2009_sinestro.png` | 1520×800 | pies: 6 %, 62 % |
| 4 | 2007 | `2007_hal.png` | 1120×1360 | anillo: 62 %, 5 % |
| 5 | 2010 | `2010_hal.png` | 920×1120 | anillo: 60 %, 4 % |
| 6 | 2011 | `2011_cuerpo.png` | 3600×1360 | no usa |
| 7 | 2008 | `2008_kilowog.png` | 1560×1360 | no usa |
| 8 | 2008 | `2008_hal.png` | 880×880 | no usa |
| 9 | 2012 | `2012_hal.png` | 1280×1520 | anillo: 70 %, 55 % |

### 1 · 2010, los civiles
- **Quiénes:** cinco o seis habitantes alienígenas de una ciudad, de razas distintas; al menos un niño.
- **Pose:** huyen hacia la **derecha**. Un adulto tira de la mano del niño; otro ayuda a un herido
  que cojea; el último se ha parado y mira hacia arriba, a la izquierda, donde está Hal.
- **Ángulo:** cámara a la altura del pecho, perfil y tres cuartos de espaldas.
- **Luz:** a contraluz de un atardecer naranja: casi siluetas, con el filo encendido. Ropa y polvo en movimiento.

### 2 · 2009, Hal en vuelo
- **Quién:** Hal Jordan, en primer plano.
- **Pose:** vuelo horizontal hacia la **derecha**, puño del anillo adelantado hacia la cámara, el otro
  brazo atrás, una rodilla recogida. Esfuerzo y entusiasmo: va detrás y quiere alcanzarlo.
- **Ángulo:** tres cuartos frontal, cámara algo baja, escorzo marcado del puño.
- **Luz:** planeta claro a la derecha; contraluz verde desde los pies.

### 3 · 2009, Sinestro en vuelo
- **Quién:** Sinestro con uniforme verde de Linterna (todavía es el mentor; nada amarillo).
- **Pose:** vuelo ascendente hacia la **derecha**, cuerpo recto a unos 30-40°, brazos pegados o a la
  espalda, cabeza vuelta hacia atrás para vigilar a Hal. Sereno, sin esfuerzo: lo contrario que Hal.
- **Ángulo:** tres cuartos, visto un poco desde abajo.

### 4 · 2007, el anillo elige
- **Quién:** Hal Jordan, con el uniforme recién puesto.
- **Pose:** de pie, piernas abiertas y firmes, brazo del anillo recto hacia el cielo, el otro puño
  cerrado abajo, cara levantada **visible** (hoy el brazo la tapa). Asombro más que pose de héroe.
- **Ángulo:** contrapicado suave, tres cuartos hacia la derecha.
- **Luz:** noche azul; luz verde muy fuerte desde arriba, en la cara, los hombros y el pecho.

### 5 · 2010, Hal sostiene el viaducto
- **Quién:** Hal Jordan.
- **Pose:** brazo del anillo arriba empujando el peso, rodillas dobladas, el otro brazo señala a la
  gente la salida, hacia la **derecha**. Mandíbula apretada.
- **Ángulo:** cámara baja, tres cuartos hacia la derecha.
- **Luz:** verde desde arriba, naranja por la espalda. Polvo en el uniforme.

### 6 · 2011, el Cuerpo
- **Quiénes:** Hal en el centro y delante; Kilowog y Tomar-Re a la izquierda; Katma Tui, Ch'p y
  G'nort a la derecha. (John Stewart no aparece. Sin Sinestro.)
- **Pose:** formación en el aire, en V, cada uno con su actitud: Kilowog con los brazos cruzados,
  Tomar-Re sereno, Katma con el puño en alto, Ch'p en jarras, G'nort saludando un poco tarde.
- **Ángulo:** frontal, algo contrapicado; Hal 1,5 veces más alto en cuadro que la segunda fila.
- **Encuadre:** Hal entre el 40 % y el 60 % del ancho; deja libre la esquina superior izquierda (va el año).
- **Luz:** la Batería Central detrás: contraluz verde en todos.

### 7 · 2008, Kilowog golpea
- **Quién:** Kilowog.
- **Pose:** paso adelante hacia la **derecha**, los dos brazos agarran un mango y descargan el golpe,
  torso girado, boca abierta gritando la orden. **Manos en el 80 % del ancho y el 53 % del alto**
  (ahí empieza el martillo).
- **Ángulo:** tres cuartos, cámara baja para que imponga.

### 8 · 2008, Hal aguanta
- **Quién:** Hal Jordan.
- **Pose:** rodilla en tierra, mirando hacia la **izquierda** y arriba, los dos brazos cruzados sobre la
  cabeza empujando la cúpula, hombros tensos.
- **Ángulo:** tres cuartos. Tiene que caber en media esfera: compacto.

### 9 · 2012, el guardián del sector
- **Quién:** Hal Jordan, cinco años después: más hecho y tranquilo.
- **Pose:** flota de tres cuartos de espaldas y mira hacia la **derecha**, al amanecer; puños relajados
  y el anillo encendido.
- **Ángulo:** a la altura de los ojos, figura entera.
- **Luz:** filo blanco cálido por la derecha, verde suave del anillo.

## Alternativa: el año entero en una sola imagen

Un PNG llamado `2007.png`, `2008.png`… (**2560×1440**, sin transparencia) en la misma carpeta sustituye
todo el plano, incluidos fondo y efectos. En ese caso la imagen sí lleva pintados el haz, las estelas y
las construcciones.

- El 10 % de arriba lo tapa la franja de cine y el 20 % de abajo, el diálogo.
- Deja tranquila la zona del año: entre el 6 % y el 26 % del ancho y el 12 % y el 26 % del alto.
- La acción, en el 70 % central del ancho: en ventanas casi cuadradas se recortan los lados.

Merece la pena sobre todo en **2010** y **2011**, donde hay más personajes que se tapan entre sí.

## Fondos

No hace falta ninguno. Se regeneran con `python herramientas/flashback_fondos.py`. Si quieres cambiar
uno por una pintura, los que más lo agradecerían son `ciudad_cerca.webp` (2560×860) y
`desierto_medio.webp` (2560×560), los dos con transparencia, en `assets/art/flashback/`.
