# Prompts de imagen: piezas del traje de Sinestro

Sinestro pasa a dibujarse como Hal: piezas PNG sobre el esqueleto de `LanternRig`
(`look = "sinestro"`), con el mismo despiece que `assets/art/hal/`. Mientras falten los PNG,
sigue viéndose el Sinestro vectorial de siempre.

Lleva el **mismo uniforme del Cuerpo que Hal** (es su mentor en Oa y aún no tiene el anillo
amarillo). Cambian la cabeza, la piel y la complexión: más alto y delgado que Hal, postura
erguida y aristocrática.

## Qué entregas tú

Tres imágenes, generadas en Gemini, **tal cual** (PNG o JPG), en
`herramientas/origen/sinestro/`:

| Archivo | Qué es | Adjuntar en Gemini |
|---|---|---|
| `sinestro_figura.png` | Figura entera de perfil, de pie, mirando a la derecha, fondo negro | `herramientas/origen/hal_figura_gemini.png` y `assets/art/retratos/sinestro.png` |
| `sinestro_piezas_hoja.png` | Las 7 piezas sueltas en fila, fondo negro | `herramientas/origen/hal_piezas_hoja.png` y la `sinestro_figura.png` que hayas elegido |
| `sinestro_brazo_izq.png` | Brazo izquierdo (el de atrás) sin anillo, fondo negro | `herramientas/origen/hal_brazo_izq_c.png` y tu `sinestro_figura.png` |

Genera primero la figura. Cuando te guste, úsala como referencia de las otras dos para que
las tres tengan la misma cara, colores y trazo.

Nada más: yo quito el fondo, recorto, saco las anclas, monto las piezas fuera del juego en
la pose de reposo para revisar cuello y hombros, y lo pruebo en el Capítulo 2.

## Reglas comunes (ya van dentro de cada prompt)

- Vista lateral estricta, **mirando a la derecha**, como Hal.
- Fondo **negro puro #000000**, sin suelo, sin sombra, sin texto ni marca de agua.
- Mismo estilo que las piezas de Hal: ilustración 2D de alta resolución, cel-shading pintado,
  contorno limpio.
- Personaje original de cómic: no se parece a ningún actor real.

## 1 · `sinestro_figura.png`

> Full-body side view of Sinestro, the Korugarian Green Lantern, standing upright in strict
> right-facing profile, arms relaxed at his sides with fists loosely closed, feet together,
> exactly the same pose, framing, camera distance and art style as the attached Hal Jordan
> figure. Same Green Lantern Corps uniform as Hal: green chest and belly panel with the white
> Green Lantern emblem on the chest, black sides, black arms and black thighs with subtle green
> seam lines, white gloves with flared cuffs, green boots, green belt, high green collar.
> Green power ring glowing on the right hand (the hand nearest the viewer). Head and face as in
> the attached portrait: deep magenta-red skin, slicked-back black hair with a sharp widow's
> peak and high receding hairline, pointed Korugarian ears swept slightly back, thin pencil
> moustache, stern narrow eyes, high cheekbones, no mask. Taller and leaner than Hal, long neck,
> proud upright posture, chin slightly raised. Original comic-book character, not resembling
> any real actor. Clean high-resolution 2D game illustration, painted cel-shaded superhero
> cartoon style, crisp dark outline, soft rim light. Pure black #000000 background, no floor,
> no shadow, no text, no watermark. Portrait orientation 3:4.

## 2 · `sinestro_piezas_hoja.png`

> Character parts sheet for a 2D cutout-animation rig, exactly the same layout, scale and order
> as the attached Hal Jordan parts sheet: seven separate body parts of Sinestro in one horizontal
> row from left to right, evenly spaced, none touching or overlapping: 1) head with neck and the
> high green collar, right-facing profile; 2) torso from collar to belt, right-facing, green chest
> panel with white emblem, black sides, green belt; 3) upper arm, shoulder to elbow, black with
> green seams, hanging straight down; 4) forearm with white flared glove and closed fist, glowing
> green power ring on the finger, hanging straight down; 5) thigh, hip to knee, black, straight
> down; 6) shin, knee to ankle, black with the top of the green boot, straight down; 7) green boot,
> right-facing. Each limb drawn straight and vertical, rounded ends at the joints so they overlap
> cleanly when rotated. Same uniform, magenta-red skin, black slicked hair, pointed ears and pencil
> moustache as the attached Sinestro figure. Clean high-resolution 2D game illustration, painted
> cel-shaded superhero cartoon style, crisp dark outline. Pure black #000000 background, no
> shadows, no labels, no text, no watermark. Wide 16:9.

## 3 · `sinestro_brazo_izq.png`

> Sinestro's left arm (the far arm, seen from his right side) as a single straight vertical
> piece for a 2D cutout rig, same style and orientation as the attached Hal arm: black sleeve with
> green seam lines from shoulder to elbow, black forearm, white flared glove and a closed fist,
> no ring on this hand. Hanging straight down, shoulder at the top, fist at the bottom, rounded
> shoulder and elbow ends. Same uniform and colours as the attached Sinestro figure. Clean
> high-resolution 2D game illustration, painted cel-shaded superhero cartoon style, crisp dark
> outline. Pure black #000000 background, no shadow, no text, no watermark. Portrait 3:4.

## Integración (hecha en 0.3.13)

Las tres imágenes están en `herramientas/origen/sinestro/` (`.jpg`). Gemini generó la figura
sobre la de Hal y, del cuello del traje hacia abajo, es **idéntica píxel a píxel**: solo cambia
la cabeza. Por eso:

1. `herramientas/sinestro_piezas.py` recorta solo la cabeza (mismos cortes que
   `hal_piezas.py`) a `assets/art/sinestro/head.png` e imprime sus anclas. Si un día la figura
   cambia de cuerpo, el script se para y avisa.
2. `HalRig` tiene `carpeta` y `anclas_propias`: cada pieza sale de la carpeta del personaje si
   tiene anclas propias y PNG; si no, de la de Hal. `LanternRig.PIEZAS_SINESTRO` solo tiene la
   cabeza: el resto del traje son las piezas de Hal sobre el esqueleto de Sinestro.
3. La hoja de piezas y el brazo izquierdo de Sinestro quedan como respaldo, por si su
   uniforme llega a diferenciarse del de Hal.
4. Comprobado en el Capítulo 2 (`escena=cap2 guion=capitulo2`), duelo incluido.

**Para el siguiente personaje:** si su uniforme es el del Cuerpo, basta con la figura de
perfil generada sobre la de Hal (prompt 1) y recortar la cabeza. Hoja de piezas y brazo solo
hacen falta si cambia el cuerpo o el traje.
