# Prompts de imagen: constructos y efectos del anillo

Cada imagen va a una **ranura de arte** de `ConstructFx` (`scripts/construct_fx.gd`, tabla `ARTE`).
Si el PNG existe en `assets/art/constructos/<ranura>.png`, el juego lo dibuja en lugar de la forma
vectorial: mismas cajas de golpe, tiempos, sonido y fundidos. Si falta, se sigue viendo el vector.

## Qué entregas tú

1. La imagen generada, **tal cual** (PNG o JPG, fondo negro puro), con el nombre de la ranura:
   `puno.png`, `martillo.png`, etc. Varias variantes de una misma ranura: `puno_1.png`, `puno_2.png`.
2. Nada más: yo convierto el negro en transparencia (el brillo verde queda semitransparente),
   recorto, compruebo el pivote y la orientación y lo pruebo en combate.

Integración: el original va a `herramientas/origen/constructos/<ranura>.png` y
`python herramientas/constructos_png.py [ranura]` escribe la ranura en `assets/art/constructos/`
(alfa por luminancia, recorte, 1024 px como mucho; mipmaps en el `.import`). Comprobación en
combate: `Runner.tscn -- guion=constructos dif=0 shots=DIR`.

Versiones: una imagen nueva de una ranura se entrega como `<ranura>v2.png` (`v3`…) y va al
origen junto a la anterior; la herramienta usa siempre la versión más alta. Con las armas
empuñadas, el pivote de `ConstructFx.ARTE` es el punto de agarre (cae en la mano del anillo) y el
tamaño se calcula desde la distancia agarre → cabeza, punta o boca: al cambiar de versión hay que
volver a medir esas fracciones.

Estado (0.3.12): 20 ranuras integradas. Versión 2 de puño, martillo, espada, lanza, cúpula,
cañón y muro-ariete; `impacto_escudo` bueno (v2); y efectos nuevos `estela_espada`,
`estela_puno`, `disparo_ligero`, `disparo_fuerte`, `fogonazo`, `carga_canon` y `onda_suelo`.

## Reglas comunes (ya van dentro de cada prompt)

- Vista lateral para un beat 'em up 2.5D; el objeto **mira a la derecha** (Hal mira a la derecha).
- Fondo **negro puro #000000**, sin suelo, sin sombra, sin personaje, sin manos, sin texto ni marca de agua.
- Luz dura verde esmeralda: cuerpo translúcido, bordes casi blancos, líneas internas de energía.
- Estilo: ilustración 2D de alta resolución, como las piezas de Hal (cel-shading pintado, silueta legible).

Bloque de estilo que se repite en todos (cópialo si cambias un prompt):

> Green Lantern power-ring construct made of solid emerald-green hard light: translucent glowing
> body, bright mint-white rim light on the edges, thin inner energy lines, soft outer green glow.
> Clean high-resolution 2D game illustration, painted cel-shaded superhero cartoon style, bold
> readable silhouette. Pure side view for a 2.5D side-scrolling brawler. Isolated on a pure black
> background (#000000). No character, no hands, no ground, no shadow, no text, no watermark.

---

## 1. `puno.png`: puño gigante (golpe fuerte y remate del combo)
- Uso: `jab_r` y el remate `big` (el jab izquierdo ya no proyecta puño: es el guante sin anillo).
- Pivote: la muñeca, al 60 % del ancho desde la izquierda; centrado en vertical. Proporción 3:2.
```
A giant clenched fist construct seen from the side, knuckles pointing to the right, short wrist
stump on the left ending in a clean energy cut, fingers clearly separated, thumb wrapped on top,
motion-ready. Green Lantern power-ring construct made of solid emerald-green hard light: translucent
glowing body, bright mint-white rim light on the edges, thin inner energy lines, soft outer green
glow. Clean high-resolution 2D game illustration, painted cel-shaded superhero cartoon style, bold
readable silhouette. Pure side view for a 2.5D side-scrolling brawler. Isolated on a pure black
background (#000000). No character, no hands, no ground, no shadow, no text, no watermark. 3:2.
```

## 2. `martillo.png`: martillo (golpe fuerte del PUÑO)
- Mango **horizontal**: el extremo del mango en el borde izquierdo y la cabeza a la derecha.
  El juego lo gira en el arco de caída. Pivote: el extremo izquierdo del mango. Proporción 2:1.
```
A massive war hammer construct lying perfectly horizontal: long straight handle starting at the
left edge, big rectangular hammer head at the right end (head about one third of the total length,
taller than wide), angular sci-fi edges. Green Lantern power-ring construct made of solid
emerald-green hard light: translucent glowing body, bright mint-white rim light on the edges, thin
inner energy lines, soft outer green glow. Clean high-resolution 2D game illustration, painted
cel-shaded superhero cartoon style, bold readable silhouette. Pure side view for a 2.5D
side-scrolling brawler. Isolated on a pure black background (#000000). No character, no hands, no
ground, no shadow, no text, no watermark. 2:1.
```

## 3. `espada.png`: hoja de la ESPADA (la estela del tajo sigue siendo vectorial)
- Horizontal, empuñadura a la izquierda y punta a la derecha. Pivote: la empuñadura. Proporción 4:1.
```
A sleek straight energy sword blade construct lying perfectly horizontal, small crossguard and short
grip at the left edge, long tapered blade pointing right with a sharp bright tip, faceted edges.
Green Lantern power-ring construct made of solid emerald-green hard light: translucent glowing body,
bright mint-white rim light on the edges, thin inner energy lines, soft outer green glow. Clean
high-resolution 2D game illustration, painted cel-shaded superhero cartoon style, bold readable
silhouette. Pure side view for a 2.5D side-scrolling brawler. Isolated on a pure black background
(#000000). No character, no hands, no ground, no shadow, no text, no watermark. 4:1.
```

## 4. `lanza.png`: lanza (golpe fuerte de la ESPADA, estocada)
- Horizontal y muy alargada; el juego la estira a lo largo. Pivote: el extremo izquierdo. Proporción 8:1.
```
A long straight energy lance construct lying perfectly horizontal, plain shaft from the left edge,
long leaf-shaped spearhead at the right end with a bright piercing tip, a few speed streaks trailing
along the shaft. Green Lantern power-ring construct made of solid emerald-green hard light:
translucent glowing body, bright mint-white rim light on the edges, thin inner energy lines, soft
outer green glow. Clean high-resolution 2D game illustration, painted cel-shaded superhero cartoon
style, bold readable silhouette. Pure side view for a 2.5D side-scrolling brawler. Isolated on a
pure black background (#000000). No character, no hands, no ground, no shadow, no text, no
watermark. 8:1.
```

## 5. `escudo.png`: cúpula del ESCUDO (golpe fuerte mantenido)
- Media cúpula vista de lado, base plana abajo. Pivote: el centro de la base. Proporción 8:5.
```
A protective half-dome energy shield construct seen from the side: semicircular dome with a flat
base at the bottom, hexagonal honeycomb panels faintly visible across the surface, brighter rim
along the arc, mostly transparent center so a character inside would stay visible. Green Lantern
power-ring construct made of solid emerald-green hard light: translucent glowing body, bright
mint-white rim light on the edges, thin inner energy lines, soft outer green glow. Clean
high-resolution 2D game illustration, painted cel-shaded superhero cartoon style, bold readable
silhouette. Pure side view for a 2.5D side-scrolling brawler. Isolated on a pure black background
(#000000). No character, no hands, no ground, no shadow, no text, no watermark. 8:5.
```

## 6. `embestida.png`: muro-ariete (golpe ligero del ESCUDO)
- Placa vertical que empuja hacia la derecha. Pivote: el centro. Proporción 1:4 (vertical).
```
A tall narrow riot-shield slab construct standing vertical, slightly curved toward the right as if
pushing forward, reinforced bright edges, a few horizontal force ripples on its face, small motion
streaks behind it on the left. Green Lantern power-ring construct made of solid emerald-green hard
light: translucent glowing body, bright mint-white rim light on the edges, thin inner energy lines,
soft outer green glow. Clean high-resolution 2D game illustration, painted cel-shaded superhero
cartoon style, bold readable silhouette. Pure side view for a 2.5D side-scrolling brawler. Isolated
on a pure black background (#000000). No character, no hands, no ground, no shadow, no text, no
watermark. 1:4 vertical.
```

## 7. `canon.png`: CAÑÓN de brazo
- Horizontal, culata a la izquierda (sale del puño) y boca a la derecha. Pivote: la culata. Proporción 5:2.
```
A compact arm-mounted energy cannon construct lying horizontal: open rear sleeve at the left edge
(where a fist would sit), ribbed barrel with cooling fins, wide glowing muzzle ring at the right end
with a bright charged core. Green Lantern power-ring construct made of solid emerald-green hard
light: translucent glowing body, bright mint-white rim light on the edges, thin inner energy lines,
soft outer green glow. Clean high-resolution 2D game illustration, painted cel-shaded superhero
cartoon style, bold readable silhouette. Pure side view for a 2.5D side-scrolling brawler. Isolated
on a pure black background (#000000). No character, no hands, no ground, no shadow, no text, no
watermark. 5:2.
```

## 8. `plataforma.png`: PLATAFORMA (golpe ligero de la PLATAFORMA)
- **No va de perfil**: losa en 2.5D vista desde arriba en ángulo (cara superior y canto frontal).
  Pivote: el centro de la cara de arriba (42 % de la altura). Proporción 2:1.
```
A flat rectangular hover-platform construct seen from a high three-quarter angle for a 2.5D
brawler: wide top surface with a subtle grid of light lines, thick glowing front edge visible below
it, small energy emitters at the corners, perfectly symmetric left-right. Green Lantern power-ring
construct made of solid emerald-green hard light: translucent glowing body, bright mint-white rim
light on the edges, thin inner energy lines, soft outer green glow. Clean high-resolution 2D game
illustration, painted cel-shaded superhero cartoon style, bold readable shape. Isolated on a pure
black background (#000000). No character, no hands, no ground, no shadow, no text, no watermark. 2:1.
```

## 9. `gancho.png`: garra del GANCHO (la cuerda sigue siendo vectorial)
- Garra de tres dedos abierta, apuntando a la derecha. Pivote: la base (30 % del ancho). Proporción 1:1.
```
A three-pronged grappling claw construct pointing to the right, round socket on the left where a
cable attaches, three curved talons opening forward, sharp bright tips. Green Lantern power-ring
construct made of solid emerald-green hard light: translucent glowing body, bright mint-white rim
light on the edges, thin inner energy lines, soft outer green glow. Clean high-resolution 2D game
illustration, painted cel-shaded superhero cartoon style, bold readable silhouette. Pure side view
for a 2.5D side-scrolling brawler. Isolated on a pure black background (#000000). No character, no
hands, no ground, no shadow, no text, no watermark. 1:1.
```

## 10. `propulsor.png`: PROPULSOR (embestida en vuelo)
- Envoltura aerodinámica que rodea a Hal en el *dash*: morro a la derecha, alas atrás.
  Pivote: el centro. Hueco interior transparente para que se vea a Hal. Proporción 5:3.
```
A sleek jet-fighter shaped energy shell construct seen from the side, pointed nose on the right,
swept-back wings and twin tail fins on the left, hollow transparent cockpit area in the middle
where a flying hero would be, short thruster flames at the rear. Green Lantern power-ring construct
made of solid emerald-green hard light: translucent glowing body, bright mint-white rim light on the
edges, thin inner energy lines, soft outer green glow. Clean high-resolution 2D game illustration,
painted cel-shaded superhero cartoon style, bold readable silhouette. Pure side view for a 2.5D
side-scrolling brawler. Isolated on a pure black background (#000000). No character, no ground, no
shadow, no text, no watermark. 5:3.
```

## 11. Impactos (`impacto_golpe.png`, `impacto_corte.png`, `impacto_escudo.png`)
- Un solo fotograma cada uno: el juego lo escala de pequeño a grande y lo funde (0,22 s).
  Pivote: el centro. Proporción 1:1. Sin objeto: solo la explosión de luz.
```
impacto_golpe: A single frame of a punch impact burst of emerald-green hard light: bright white-green
core flash, a flattened shockwave ring, short sharp radial streaks flying mostly to the right, a few
small square light shards. Clean high-resolution 2D game VFX illustration, cel-shaded, bold readable
shapes, centered, isolated on a pure black background (#000000), no text, no watermark. 1:1.

impacto_corte: A single frame of a sword slash impact of emerald-green hard light: two crossing
razor-thin bright slash lines forming an X, slightly curved, tiny sparks at the intersection, soft
green glow. Clean high-resolution 2D game VFX illustration, cel-shaded, bold readable shapes,
centered, isolated on a pure black background (#000000), no text, no watermark. 1:1.

impacto_escudo: A single frame of a shield bash impact of emerald-green hard light: three stacked
curved force waves bulging to the right like a sonic push, faint hexagon fragments breaking off, soft
green glow. Clean high-resolution 2D game VFX illustration, cel-shaded, bold readable shapes,
centered, isolated on a pure black background (#000000), no text, no watermark. 1:1.
```

---

## Prioridad sugerida
1. `puno`, `martillo`, `impacto_golpe` (lo que más se ve: el combo y el golpe fuerte).
2. `escudo`, `espada`, `impacto_corte`.
3. `canon`, `lanza`, `gancho`.
4. `plataforma`, `propulsor`, `embestida`, `impacto_escudo`.
