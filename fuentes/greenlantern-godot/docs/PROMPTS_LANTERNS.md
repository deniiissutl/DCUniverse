# Prompts de imagen: reparto del Cuerpo y Guardianes

Resto del reparto ilustrado como Hal y Sinestro (`docs/PROMPTS_SINESTRO.md` explica el
método base). Todo se generó en Gemini, en una sola conversación, adjuntando siempre las
referencias de Hal para que el trazo, la luz y el uniforme coincidan.

## Linternas (`herramientas/lanterns_piezas.py`)

Originales en `herramientas/origen/<personaje>/`, sobre fondo negro:

| Personaje | Archivos | Cómo se montan |
|---|---|---|
| Tomar-Re, Salaak | `<p>_figura.png` | Cabeza recortada de la figura con los cortes de Hal; cuerpo de Hal |
| Kilowog | `kilowog_figura.png`, `kilowog_piezas_hoja.png`, `kilowog_brazo_izq.png` | Piezas propias |
| Arisia, Katma Tui | `<p>_figura_v3.png` (la buena), `<p>_piezas_hoja.png`, `<p>_referencia.png` | Piezas propias |
| Hal piloto, Abin Sur (Capítulo 1) | `<p>_figura.png`, `<p>_piezas_hoja.png` (plantilla v3) | Piezas propias con los huesos de Hal |
| Ch'p, G'nort | `<p>_figura.png`, `<p>_piezas_hoja.png`, `<p>_referencia.png` | Piezas propias |

Pasos de cada personaje:
1. **Figura**: figura entera de perfil estricto, mirando a la derecha, de pie, fondo negro
   puro, mismo estilo que la figura de Hal adjunta. Se adjuntan la figura de Hal, el retrato
   del juego (`assets/art/retratos/<p>.png`) y una imagen de referencia del personaje.
2. **Hoja de piezas**: las 7 piezas sueltas en una fila, separadas y sobre negro, en el mismo
   orden y despiece que la hoja de Hal (`herramientas/origen/hal_piezas_hoja.png`). Se
   adjuntan esa hoja y la figura elegida.

Notas:
- Arisia y Katma: con la figura de Hal como base salían con su cuerpo acorazado. La versión
  buena (v3) se pidió solo con el retrato y la referencia: complexión femenina, cintura
  estrecha, caderas y hombros más finos, y la misma cara del retrato. Katma sin antifaz.
- Ch'p: la cabeza toca la cola en la hoja; se separan con un corte en x = 215 (`CORTES`).
- Las anclas se calculan sobre la hoja con las proporciones de Hal y se escriben en
  `scripts/piezas_lanterns.gd`. Las longitudes de los huesos siguen siendo las de `LanternRig`.
- El aura del perfil Bajo (`<pieza>__halo.png`) se genera por código.

## Plantilla de hoja v3 (la de Ch'p; la que se usa desde ahora)

La hoja de piezas lleva **los dos brazos enteros**, cada uno en una sola pieza (hombro redondo,
manga, guante y puño): el derecho con el anillo y el izquierdo, el de atrás, sin anillo y con el
puño visto por el lado del pulgar. Ya no hace falta pedir aparte el brazo izquierdo. Orden de
izquierda a derecha: cabeza (con cuello de pelo o piel, sin collar), torso con la cola pegada si la
tiene, brazo derecho, brazo izquierdo, muslo, espinilla y bota. Ejemplo: `origen/chp/chp_piezas_hoja.png`.
`lanterns_piezas.py` (lista `HOJA_V3`) parte cada brazo por el codo (`CODO_T`) y saca los huesos del
muslo, la espinilla, el brazo y el antebrazo de las proporciones de la hoja: lo que Gemini dibuja es
lo que se ve en el juego. Para un personaje nuevo: añadirlo a `HOJA_V3`, y `CORTES` si dos piezas se tocan.

Prompt (se adjuntan la figura buena, `origen/chp/chp_piezas_hoja.png` como ejemplo de formato y
el retrato; se pega con el bloque del personaje):

> Hoja de piezas para animación 2D por esqueleto (cutout rig) del personaje de la primera imagen,
> con el mismo formato que la hoja de ejemplo (Ch'p): 7 piezas sueltas en una fila sobre negro
> puro #000000, separadas por al menos 60 px, de izquierda a derecha: cabeza (sin collar, solo el
> cuello), torso (con la cola pegada si tiene), brazo derecho entero (con el anillo verde en el dedo),
> brazo izquierdo entero (sin anillo, puño cerrado visto por el lado del pulgar), muslo, espinilla y
> bota. Perfil estricto mirando a la derecha, a la misma escala que la figura, con las mismas
> proporciones (indica el porcentaje de altura de cabeza, torso y piernas). Mismo estilo, trazo y
> luz que la figura. El negro del traje es gris carbón, no negro puro. Sin texto ni marcas.

### Kilowog con la plantilla v3 (hoja nueva)

Su hoja v1 no trae la cadera (el torso acaba en el cinturón y queda un hueco hasta los muslos),
el brazo izquierdo sale de otra imagen y el muslo es una placa sin forma de pierna. Se adjuntan
`origen/kilowog/kilowog_figura.png`, `origen/chp/chp_piezas_hoja.png` (formato) y el retrato; la
hoja que devuelva va a `origen/kilowog/kilowog_piezas_hoja.png` (la actual pasa a `_v1`).

> Hoja de piezas para animación 2D por esqueleto (cutout rig) de Kilowog, el de la primera imagen,
> con el mismo formato que la hoja de ejemplo: 7 piezas sueltas en una fila sobre negro puro
> #000000, separadas por al menos 80 px y sin tocarse, de izquierda a derecha:
> 1. Cabeza con su cuello grueso de piel rosácea, cortado limpio en la base, sin cuello del uniforme.
> 2. Torso de barril COMPLETO: desde el cuello del uniforme hasta la entrepierna, con el cinturón
>    verde y la hebilla, y debajo la cadera y el pantalón negro hasta el arranque de los muslos.
>    Sin brazos ni cabeza; el hombro de atrás no asoma.
> 3. Brazo derecho entero en una pieza, colgando recto: hombrera redonda, manga negra con líneas
>    verdes, guante blanco con puño ancho y puño cerrado con el anillo verde.
> 4. Brazo izquierdo entero igual que el derecho pero sin anillo, puño cerrado visto por el lado
>    del pulgar.
> 5. Muslo negro, grueso y cilíndrico, de la cadera a la rodilla, con la parte de arriba redondeada.
> 6. Espinilla: rodillera negra arriba y la caña de la bota verde abajo, hasta el tobillo.
> 7. Bota verde vista de perfil, con la puntera hacia la derecha.
> Perfil estricto mirando a la derecha, a la misma escala que la figura y con sus proporciones
> (cabeza un 12 % de la altura, torso hasta la entrepierna un 38 %, piernas un 50 %; los brazos
> llegan a media altura del muslo). Mismo estilo, trazo y luz que la figura. El negro del traje es
> gris carbón, no negro puro. Sin texto, sin sombras en el suelo, sin marcas.

## Hojas de piezas v2: uniones limpias (Kilowog, G'nort, Arisia, Katma, Ch'p)

Las hojas v1 obligan a parchear por código: muñón de cuello cortado en plano, cara de corte
elíptica en la cadera, hueco negro liso en el hombro, negro del traje igual que el fondo,
antebrazo el doble de largo y la mitad de grueso que el brazo, y cola suelta. La v2 se pide
ya despiezada para rig. En la misma conversación de Gemini se adjuntan:
`herramientas/origen/hal_piezas_hoja.png` (despiece y orden), la figura buena del personaje
(`<p>_figura.png` o `<p>_figura_v3.png`) y su retrato (`assets/art/retratos/<p>.png`).
Primero el prompt base y, en el mismo mensaje, el bloque del personaje.

Guardar el resultado como `herramientas/origen/<p>/<p>_piezas_hoja.png` (la anterior pasa a
`<p>_piezas_hoja_v1.png`) y ejecutar `python herramientas/lanterns_piezas.py` y
`python herramientas/validar_piezas.py <p>`.

### Prompt base

> Hoja de piezas para animación 2D por esqueleto (cutout rig) del personaje de la figura
> adjunta, con el mismo estilo de ilustración, trazo, luz y uniforme que la hoja de Hal
> adjunta, y con el mismo despiece y orden: 7 piezas sueltas en una sola fila, de izquierda a
> derecha: cabeza, torso, brazo (hombro a codo), antebrazo con la mano, muslo, espinilla y
> bota. Todo de perfil estricto mirando a la derecha, a la misma escala que la figura
> adjunta (las piezas, juntas, deben formar exactamente esa figura).
>
> Fondo negro puro (#000000) liso, sin degradado, sin sombra proyectada, sin resplandor ni
> texto. Cada pieza separada de las demás por al menos 60 píxeles de negro: nada se toca ni
> se solapa. El negro del traje no es negro puro: es gris carbón (nunca más oscuro que
> RGB 35) con brillos visibles, y cada pieza tiene un contorno fino y claro que la separa del
> fondo.
>
> Reglas de las uniones (lo más importante):
> 1. Cabeza: cabeza y cuello desnudo, sin el cuello del uniforme. El cuello acaba en una
>    punta redondeada de piel, nunca en un corte plano.
> 2. Torso: del cuello del uniforme a la cadera. El cuello del uniforme queda abierto y vacío
>    (sin cuello, piel ni corte dentro; su interior es gris oscuro). Los hombros son redondos
>    y del material del traje, sin huecos ni elipses negras lisas donde va el brazo. Abajo,
>    la pelvis y los glúteos se cierran redondeados y del mismo material que el muslo, sin
>    tapa ni cara de corte elíptica.
> 3. Brazo y antebrazo: rectos y verticales, con el mismo grosor en el codo y los dos
>    extremos redondeados como una rótula (encajan solapándose al doblar). El brazo, de
>    hombro a codo, mide lo mismo que el antebrazo de codo a muñeca; la mano, cerrada en
>    puño, con el anillo verde brillante en el dedo, va al final del antebrazo y no lo alarga.
> 4. Muslo y espinilla: rectos y verticales, con el mismo grosor en la rodilla y extremos
>    redondeados. El muslo empieza redondeado arriba (entra bajo la cadera del torso).
> 5. Bota: de perfil mirando a la derecha, con el tobillo redondeado arriba, apoyada en
>    suelo plano.
>
> Formato 16:9, 1344x756 o más. Sin marcas, sin números, sin rejilla.

### Bloque por personaje

- **Kilowog**
  > Kilowog, bolovaxiano enorme, igual que en la figura adjunta: torso de barril muy ancho,
  > trapecios altos y hombros masivos, brazos largos y gruesos (con el puño a la altura de la
  > rodilla en la figura), piernas cortas y macizas. La cabeza es pequeña para el cuerpo y su
  > cuello es corto y muy grueso: en la pieza de la cabeza se ve el cuello entero, de piel
  > rosácea grisácea, acabado en punta redondeada; el torso tiene el cuello del uniforme
  > alto, ancho y vacío. Antifaz verde. Las proporciones de cada pieza, las de la figura.
- **G'nort**
  > G'nort, Linterna con cabeza de perro, igual que en la figura adjunta: pelaje anaranjado,
  > orejas en punta, hocico con la lengua fuera y antifaz verde, barriga redonda. El chaleco
  > negro forma parte del torso y lo rodea con volumen (pliegues, sombra y borde), no es un
  > parche plano. La cola, peluda, va unida al torso en la misma pieza: nace de la parte baja
  > de la espalda, por detrás, solapándose con el traje, sin hueco entre cola y espalda. La
  > cabeza lleva el cuello de pelo, sin la bufanda ni el cuello del traje. El pie de la
  > «bota» es la pata desnuda con el bajo de la pernera.
- **Arisia**
  > Arisia Rrab, igual que en la figura y el retrato adjuntos (misma cara): complexión
  > femenina, cintura estrecha, hombros y caderas finos, orejas en punta, antifaz verde y
  > melena rubia larga. El pelo pertenece a la cabeza y cae por detrás de la nuca, hacia la
  > espalda, sin tapar el cuello por delante. Uniforme: maillot verde con el emblema y mallas negras: en el torso, la pierna del
  > maillot dibuja su línea en la cadera y por debajo sigue la malla negra, redondeada como
  > el glúteo, sin corte. Guantes blancos.
- **Katma Tui**
  > Katma Tui, korugariana, igual que en la figura y el retrato adjuntos (misma cara): piel
  > magenta, pelo negro corto en media melena, orejas en punta, sin antifaz, complexión
  > femenina, cintura estrecha, hombros y caderas finos. Uniforme: maillot verde con paneles
  > laterales negros y mallas negras; en el torso, la pierna del maillot dibuja su línea en
  > la cadera y por debajo sigue la malla negra, redondeada como el glúteo, sin corte. El
  > cuello del torso, vacío: nada de piel ni granate dentro. Guantes blancos.
- **Ch'p**
  > Ch'p, Linterna ardilla de H'lven, igual que en la figura adjunta: pequeño y robusto,
  > pelaje castaño, antifaz verde, uniforme negro con placas y verde. La cola, enorme y
  > peluda, va unida al torso en la misma pieza: nace de la parte baja de la espalda, por
  > detrás, solapándose con el traje y sin hueco. La cabeza no se toca con la cola y lleva
  > el cuello de pelo, sin la banda negra del cuello del traje. El pie de la «bota» es la
  > pata de ardilla con la polaina verde.

## Brazo izquierdo (mano de atrás) de Arisia, Katma, Ch'p y G'nort

Hoy la mano de atrás es la de la derecha sin el anillo: se ve girada, como del revés. Kilowog ya
tiene `kilowog_brazo_izq.png` y `lanterns_piezas.py` lo usa si existe `origen/<p>/<p>_brazo_izq.png`
(1024x1024, negro puro). Se adjuntan la figura buena del personaje y `origen/kilowog/kilowog_brazo_izq.png`
(ejemplo de encuadre y de mano). Un personaje por petición.

> Dibuja solo el brazo izquierdo completo del personaje de la figura adjunta, visto desde el
> lado derecho del personaje (la figura mira a la derecha): lo que se ve del brazo de atrás.
> Mismo estilo, trazo, luz y material que la figura, y el mismo encuadre que el ejemplo
> adjunto. Imagen cuadrada de 1024x1024 con fondo negro puro (#000000) liso, sin sombras ni
> resplandor. El brazo cuelga recto y vertical, centrado, del hombro redondeado (arriba, a
> unos 20 px del borde) hasta el puño (abajo, a unos 100 px del borde), con el mismo grosor
> en el codo que en el brazo. El puño cerrado se ve por el lado del pulgar y los nudillos
> hacia delante (la derecha), con el pulgar sobre los dedos, como se ve la mano izquierda de
> perfil. Sin anillo en el dedo. La manga, el guante y el puño del mismo largo que en la figura.
> Sin texto ni marcas.

## Guardianes (`herramientas/guardianes_png.py`)

Originales en `herramientas/origen/guardianes/`:
- `guardian_figura.png` y `guardian_anciano_figura.png`: figura entera **de frente**, manos
  juntas, túnica roja con el peto blanco y el emblema, fondo negro. El anciano, con melena
  blanca larga, es el portavoz.
- `guardian_retrato.png` y `guardian_anciano_retrato.png`: busto de frente, 1:1.
- `<retrato>_talk.png` y `<retrato>_blink.png`: «la imagen adjunta exactamente igual,
  cambiando solo la boca (abierta, hablando) / los ojos (cerrados, parpadeo)». La
  herramienta recorta solo la zona que cambia.
