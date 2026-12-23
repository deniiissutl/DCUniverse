# Encargos de arte del aeródromo (Capítulo 1, `intro`)

La zona se juega entera sin nada de esta lista: todo está dibujado en el juego. Cada PNG sustituye **solo** a su
pieza en cuanto se guarda en `assets/art/ferris/` con el nombre exacto y se abre el proyecto en Godot para que
lo importe. No hay que tocar código.

Ver el resultado: `escena=cap1 guion=aerodromo shots=DIR` (una captura por tramo).

## Reglas para todos

- Ocaso cerrado de 2007, en el desierto. El sol ya se ha puesto **detrás y a la derecha**: contraluz naranja
  (`#ff8f52`) en los bordes derechos, caras frontales en sombra azulada (`#17171f` a `#393a47`).
- Luz interior cálida (`#ffc275`); solo el hangar 2 es frío (`#6d8aa6`). Óxido, polvo y pintura gastada. Sin neones.
- Vista lateral plana, sin perspectiva en los lados. La base del dibujo toca el borde inferior del PNG.
- Sin personas, sin marca de agua. Único texto permitido: `FERRIS AIRCRAFT`, `HANGAR 2`, `RESCATE`.
- Fondo transparente en todos menos el 2. Ningún símbolo ni objeto verde brillante: el verde es de Hal.

## Lista por prioridad

| # | Archivo (`assets/art/ferris/`) | Resolución | Dónde se ve |
|---|---|---|---|
| 1 | `hangar_1.png` | 2960×1104 | Primer edificio, donde sale Hal. La puerta va de x 720 a 2580 y mide 660 de alto; el hueco puede ir opaco: el interior se dibuja encima. Incluye rótulo, lámparas y portones |
| 2 | `interior.png` | 2500×660 | Taller a través de la puerta (opaco): caza en revisión, andamio, lámparas |
| 3 | `torre.png` | 520×1224 | Torre de control. Cabina iluminada en el quinto superior; el faro y los pilotos los pone el juego |
| 4 | `objeto_bomberos.png` | 784×352 | Camión de rescate, morro a la derecha |
| 5 | `hangar_2.png` | 1520×784 | Portón entreabierto con luz fría y un avión bajo una lona. Incluye rótulo |
| 6 | `anexo.png` | 600×604 | Oficina de operaciones con la pizarra de vuelos (el jugador puede leerla) |
| 7 | `objeto_motor.png` | 416×216 | Reactor de repuesto en su bancada (el jugador puede mirarlo) |
| 8 | `medio.png` | 4800×364 | Media distancia: hangares, transportes y grúa. Color apagado hacia `#6a4048` |
| 9 | `servicio.png` | 7000×286 | Vía de servicio: cazas en fila, contenedores, vallado y mástiles de luz |
| 10 | `deposito.png` | 560×504 | Tanques de combustible |
| 11 | `horizonte.png` | 4300×226 | Lo más lejano, casi del color del aire |
| 12 | `objeto_gpu.png`, `objeto_remolcador.png`, `objeto_cajas.png`, `objeto_carro.png`, `objeto_escalera.png`, `objeto_bidones.png` | 312×200, 352×168, 352×236, 184×164, 248×340, 224×168 | Material de la plataforma |

## Aparte (piden integrarlos, pásame el archivo)

- **Personal de tierra por piezas.** Hoy es `scripts/tecnico_rig.gd`, dibujado y sin rasgos, por canon. Si se
  quiere el acabado de Hal: lámina de 2048×2048, transparente, con mecánico, técnico, señalero y bombero
  despiezados como Hal (`docs/PROMPTS_LANTERNS.md`) y **la cara tapada o en sombra**.
- **Tren de aterrizaje del Prototipo 7:** 256×128, transparente, pata de morro y pata principal.
- **Ambiente definitivo:** `assets/musica/amb_aerodromo/principal_base.ogg`, `principal_pulso.ogg` y
  `principal_brillo.ogg` (los tres con la misma duración exacta y en bucle).
