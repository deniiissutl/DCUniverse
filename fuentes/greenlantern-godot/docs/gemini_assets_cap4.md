# Imágenes para Gemini · HUD y estela (Capítulo 4)

> **Estado (0.3.29):** ya integrados los 6 iconos del selector, el icono del anillo de la
> barra de voluntad (`res://assets/ui/hud/icono_anillo.png`, 96 px, recortado del
> mismo arte que el retrato) y el retrato `anillo.png`. Para sustituir cualquiera, basta
> con dejar un PNG nuevo con el mismo nombre en la misma ruta. Falta solo la textura
> opcional de la estela (sección 3).

Lista de imágenes que hay que generar fuera, en Gemini. Claude no las genera.
Cada imagen va en la ruta indicada dentro de `res://`. El juego ya está preparado
para usarlas: en cuanto el PNG está en su sitio, Godot lo importa y se ve sin tocar
código. Mientras falte, el juego usa su respaldo, que también se indica.

Reglas comunes:
- PNG con **fondo transparente** (canal alfa real, no un damero pintado).
- Sin texto, sin letras, sin marcas de agua y sin firma.
- Paleta del Cuerpo: verde de acento `#2fbf71`, verde luz `#59ff8c` y núcleo casi
  blanco `#e0ffeb`, sobre negro verdoso `#021209`.
- Después de copiar los archivos, abre el proyecto en Godot una vez para que los importe.

---

## 1. Iconos del selector de construcciones (6)

Ruta: `res://assets/ui/constructos/icono_<ranura>.png`, es decir
`fuentes/greenlantern-godot/assets/ui/constructos/`.
Respaldo: el icono vectorial de `Hud.draw_construct_icon`.

| Tecla | Construcción | Archivo | Qué debe verse |
|---|---|---|---|
| 1 | PUÑO | `icono_puno.png` | Puño cerrado de luz, de perfil y apuntando a la derecha |
| 2 | ESPADA | `icono_espada.png` | Espada de luz en diagonal, con la punta arriba a la derecha |
| 3 | ESCUDO | `icono_escudo.png` | Escudo de luz de frente, con forma de blasón |
| 4 | CAÑÓN | `icono_canon.png` | Cañón de energía de perfil, con la boca a la derecha |
| 5 | PLATAFORMA | `icono_plataforma.png` | Plataforma horizontal de luz con un gancho que sale hacia arriba |
| 6 | PROPULSOR | `icono_propulsor.png` | Propulsor o reactor de luz con una estela corta, apuntando a la derecha |

Especificación:
- **256 × 256 px**. El objeto, centrado, ocupa cerca del 80 % y deja un margen
  transparente parejo.
- **Silueta casi blanca** (`#e0ffeb`) con un brillo verde suave alrededor (`#59ff8c`).
  El HUD tiñe el icono: lo deja brillante en la construcción activa y lo atenúa al
  45 % en las demás. Por eso conviene que sea claro y de un solo tono.
- Estilo de los seis igual: luz sólida limpia, bordes nítidos y antialiasados, grosor
  de trazo constante, sin contorno negro, sin degradados de colores y sin fondo ni
  marco. Tiene que leerse a 40 px.
- Prompt base, cambiando el objeto en cada uno: *«Icono de videojuego, [objeto] hecho
  de luz verde sólida del Green Lantern Corps, silueta casi blanca con un halo verde
  suave, estilo plano limpio, bordes nítidos, centrado, fondo transparente, sin texto»*.

## 2. Retrato del ANILLO DE PODER (voz del anillo en los diálogos)

Ruta: `res://assets/art/retratos/anillo.png`. Sustituye al actual, que es un
dibujo plano y no casa con los retratos realistas del reparto.
Lo usa la ficha `"ANILLO"` de `scripts/reparto.gd` (`"portrait": "anillo"`).

Especificación:
- **512 × 512 px**, la misma medida y el mismo encuadre que `hal.png` o `sinestro.png`
  (están en esa misma carpeta, y conviene adjuntar uno de ellos a Gemini como
  referencia de estilo).
- El anillo de poder del Cuerpo, de frente y un poco en picado, centrado en el tercio
  medio. Gema verde con el emblema del farol grabado y un halo de luz verde que se
  difumina.
- Mismo acabado que los retratos de los personajes: ilustración realista con
  iluminación de estudio, sin contorno de cómic.
- Fondo transparente o negro verdoso liso (`#021209`). El marco lo dibuja el juego
  (`LanternPortrait`), así que la imagen no lleva marco.
- Opcionales: `anillo__talk.png` y `anillo__blink.png` no hacen falta, porque el anillo
  no tiene boca ni ojos. Si se quiere un pulso al hablar, que sea una variante
  `anillo__talk.png` del mismo tamaño con la gema más brillante.

## 3. Textura de la estela de Sinestro (opcional)

Ruta: `res://assets/art/fx/estela_sinestro.png`.
Respaldo: sin textura, `EstelaLinterna` (`scripts/estela_linterna.gd`) dibuja la cinta
solo con color, degradado y grosor. Ya se ve bien sin ella.

Especificación:
- **1024 × 128 px**, en horizontal. La imagen se estira a lo largo de la estela: el
  borde izquierdo es la **cabeza** (junto a Sinestro) y el derecho, la **cola**.
- Cinta de energía verde con un núcleo claro en el centro (`#e0ffeb`), bordes que se
  deshacen en jirones suaves y alguna variación de densidad a lo largo. Sin cortes
  ni segmentos.
- Tonos claros sobre transparente: la estela se pinta en modo aditivo, así que lo
  negro no se ve y lo claro brilla.
- La transparencia hacia la cola la pone el propio degradado del juego, así que la
  imagen puede tener la misma intensidad de punta a punta.
- Prompt base: *«Textura horizontal de una estela de energía verde del Green Lantern
  Corps, núcleo blanco verdoso, bordes que se deshacen en filamentos de luz suaves,
  continua sin cortes, fondo transparente, sin texto»*.
