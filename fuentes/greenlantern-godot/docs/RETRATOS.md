# Imágenes externas pendientes (retratos y menú)

Las caras **no se dibujan por código**. Mientras falte un PNG, el juego muestra un
hueco marcado (silueta neutra, iniciales y «RETRATO PENDIENTE» en los diálogos;
dibujo de respaldo en el menú) y, en las versiones de depuración, escribe en la
consola `RETRATO PENDIENTE: ruta`. Basta con copiar el archivo a su ruta: no hay
que tocar código. Después, abrir el proyecto en el editor (o
`Godot_console.exe --headless --path . --import`) para que Godot lo importe.

## 1. Retratos de los diálogos — `assets/art/retratos/`

PNG **512x512 cuadrado**, busto centrado sobre fondo oscuro. Se ven con el mismo
sistema que Batman (`CinePortrait` + `PortraitAtlas` + `CAST` allí;
`LanternPortrait` + `Reparto` aquí), con marco cuadrado verde que pone el juego
(fondo, luz superior, viñeta, escuadras y, para Hal, Abin Sur y Sinestro, marco
doble con el emblema): 152 px en las cinemáticas, 68 px en la radio y 128 px en el
Archivo. Hecha la ilustración fuera (Leonardo.Ai, Ideogram, etc.), se prepara con:

    python herramientas/preparar_retrato.py ORIGEN.png NOMBRE [--cx 0.5 --cy 0.42 --zoom 1.0]

Revisión de los cuatro del Capítulo 1 (`hal_piloto`, `hal`, `abin_sur`, `kilowog`)
una vez copiados: dice si cada PNG está y si mide 512x512, y guarda una captura de
cada uno en el diálogo y en la radio.

    Godot_console.exe --path . res://pruebas/Runner.tscn -- escena=cap1 guion=retratos shots=DIR

Opcionales por personaje (mismo encuadre exacto que la base, 512x512 enteros):

| Archivo | Para qué |
|---|---|
| `NOMBRE__EXPRESION.png` | Variante de expresión: `serio`, `ira`, `sonrisa`, `preocupado`, `dolor`, `sorpresa`, `determinado`. Si falta: `ira`/`determinado` → `serio`, `dolor`/`sorpresa` → `preocupado`, y si no, la base. |
| `BASE__talk.png` | Boca abierta: alterna con la base mientras el texto se escribe (`hal__talk.png`, `hal__serio__talk.png`…). |
| `BASE__blink.png` | Ojos cerrados: parpadeo cada 2-5 s. |

Para las variantes, `preparar_retrato.py` admite cualquier nombre de salida
(`kilowog__ira`, `hal__talk`…). La expresión se pide en el guion:
`["line", "KILOWOG", "¡Poozer!", "ira"]` en cinemáticas o
`say("KILOWOG", "...", 3.0, "ira")` en la radio. Quién habla, su nombre, rol, color
y si suena por radio están en `scripts/reparto.gd`.

| Archivo | Quién / cuándo | Indicaciones |
|---|---|---|
| `hal_piloto.png` | Hal Jordan **sin traje** (prólogo, desierto, Abin Sur, prueba) | Piloto de pruebas, mono de vuelo verde oliva, pelo castaño corto, expresión decidida. Fondo oscuro neutro. |
| `hal.png` | Hal Jordan **con traje** de Green Lantern (juramento, vuelo, Oa) | Traje verde y negro con antifaz verde, brillo verde suave. Mismo encuadre que `hal_piloto`. |
| `abin_sur.png` | Abin Sur (cinemática del anillo) | Alienígena de piel magenta, sin pelo, traje del Cuerpo dañado, mirada serena y cansada. Luz verde del anillo desde abajo. |
| `kilowog.png` | Kilowog (prueba técnica de Oa) | Instructor corpulento, rostro ancho, traje del Cuerpo. Gesto exigente. |

Fichas del Archivo del Cuerpo (misma carpeta y formato): `sinestro.png`, `tomar_re.png`,
`salaak.png`, `guardianes.png`, `arisia.png`, `chp.png`, `katma_tui.png`, `gnort.png`
(los cuatro últimos solo se ven al desbloquear su expediente).

`torre.png` (icono de radio) y `anillo.png` (el anillo) **no son caras**: los genera
`herramientas/generar_retratos.py` y pueden quedarse así.

## 2. Menú principal — `assets/ui/`

PNG **con transparencia**, sin fondo. Si faltan, el menú usa su respaldo dibujado.

| Archivo | Tamaño recomendado | Dónde se ve |
|---|---|---|
| `assets/ui/gl_logo.png` | 512x512 (emblema) **o** unos 1600x400 (logotipo con el título) | Cabecera, a la izquierda. Si es ancho (más de 1,6:1) sustituye también al texto «GREEN LANTERN». |
| `assets/ui/gl_ring.png` | 512x512 | Elemento circular de la derecha de la cabecera (anillo, núcleo de energía o la Batería). Hoy se dibuja un núcleo de energía. |
| `assets/ui/icons/campana.png` | 128x128, blanco o verde claro | Botón «1 Campaña» y cabecera de su panel. |
| `assets/ui/icons/libre.png` | 128x128 | «2 Modo libre». |
| `assets/ui/icons/desafios.png` | 128x128 | «3 Desafíos». |
| `assets/ui/icons/archivo.png` | 128x128 | «4 Archivo del Cuerpo». |
| `assets/ui/icons/opciones.png` | 128x128 | «5 Opciones». |
| `assets/ui/icons/hub.png` | 128x128 | «Volver al Hub» (web). |
| `assets/ui/icons/salir.png` | 128x128 | «Salir» (escritorio). |

Los iconos se tiñen según el estado (blanco con foco o seleccionado, verde atenuado en
reposo), así que funcionan mejor en **blanco sobre transparente**, trazo grueso y sin
detalles finos.
