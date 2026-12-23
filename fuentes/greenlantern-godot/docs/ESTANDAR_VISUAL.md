# Estándar visual «Ferris 2007+»

El nivel del aeródromo del Capítulo 1, común a toda la campaña. Un capítulo nuevo lo hereda solo.

## Piezas
| Pieza | Qué hace | Archivo |
|---|---|---|
| `Ambiente` | Suelo húmedo con reflejos, conos, bruma, motas, siluetas de primer plano, sombras y luz de contorno | `scripts/sistemas/ambiente.gd`, `shaders/suelo_vivo.gdshader` |
| `CieloProfundo` | Reparte el cielo: `Cosmos` (espacio) y `OaLejos` (arcos, agujas y tráfico tras la ciudad) | `scripts/sistemas/cielo_profundo.gd`, `cosmos.gd`, `oa_lejos.gd` |
| Torres de Oa | Piedra con volumen y niebla en vez de silueta verde | `shaders/ciudad_oa.gdshader` |
| Desierto | Arena, mesetas, dunas y tendido eléctrico del Capítulo 1 | `scripts/levels/cap01_desierto.gd`, `shaders/arena.gdshader`, `meseta.gdshader` |
| Korugar | Ciudad, sede del gobierno, reflectores y suelos | `scripts/levels/cap06_decorado.gd` (`Ciudad`, `Pinta.suelo`) |
| Luz de contorno | Filo del personaje del lado de la luz | `scripts/rig_base.gd`, `shaders/contorno.gdshader` (en figuras vectoriales, solo en Alto) |

## Cómo se usa
- **Elegir el perfil:** `perfil_ambiente()` en el nivel o en su decorado devuelve una clave de `Ambiente.PERFILES`.
- **Que una lámpara alumbre el suelo:** el decorado define `luces(cx)` y devuelve
  `[x, semiancho, fuerza, color, alto del foco (0 = sin cono), ancho del cono]`.
- **Suelo con borde a la vista:** `suelo_desde()` en el nivel (cubierta del Capítulo 4).
- **Personaje sin luz de contorno:** `contra_on = false` (miedos, Guardianes).
- **Cambio de fase:** `blackout` o `cambio_con_fundido`. Mientras duran, `Game.flash_fade` no toca el telón.
- **Rótulos:** solo sobre negro. Las cartelas van en el grupo `rotulo`; el HUD se aparta mientras hay una.

## Reglas
- Shaders solo `canvas_item`, sin leer la pantalla. En el perfil Bajo no se montan.
- Oa: esmeralda en luces y en la Batería; la piedra es gris azulada.
- Korugar: acero, carmín y ámbar de sensor. Nunca ruinas. La misma ciudad en los capítulos 6, 7 y 8.
- Lo que está tras un escaparate o una ventana lleva cristal: marco y montantes por delante, brillo en diagonal y la calle reflejada abajo (`Calle._cristal`, `_brillo`).
- Kilowog, G'nort, Ch'p y el resto conservan esqueleto, piezas, escala y altura. Kilowog (0.4.21) y G'nort (0.4.22) doblan por sus articulaciones reales (`LanternRig.ARTICULA`); de pie es idéntico.

## Cómo se arma un cuerpo
Sale del soldado de Korugar (`SoldierRig._cuerpo_piezas`), el modelo para el resto del reparto.
1. **Fondo:** hombro y cadera cercanos hacia atrás, lejanos hacia delante, y el pie lejano algo más alto. Nunca los dos en el mismo punto.
2. **Manos con propósito:** si sujeta algo, primero se coloca el objeto y luego la mano llega con `RigBase.dos_huesos`. No se toca `J`.
3. **Pies:** la bota apoya plana y solo sigue a la espinilla en el aire o de rodillas.
4. **Miembros:** anchos en el músculo y estrechos en la unión; la pieza de debajo entra entera en la de encima.
5. **Sombra entre piezas:** la que queda debajo ya trae oscuro el borde tapado (`Pieza.oculta`). El lado lejano, a dos tercios de luz.
6. **Valores:** cabeza y pecho mandan; piernas más oscuras. El detalle se comprueba a tamaño real, junto a Hal.
7. **Capas:** malla con retraso por tramos (`GuardiaSinestro.Rig._capa_piezas`), apoyada en la espalda y recogida en el suelo.
8. **Uniones de tela:** manga y pantalón sin tinta en codo y rodilla; una mitad se desvanece sobre la otra y un disco de tinta debajo da el canto (`vecinos_piezas.miembro`).
9. **Luz de contorno:** fina (`CONTRA`) y del color de la escena. Si se ve blanca o separada del cuerpo, sobra.

## Arte pendiente, por prioridad
Nada bloquea: todo tiene dibujo por código. Los encargos anteriores siguen en `ENCARGOS_*.md`.

| Nº | Ruta | Escena | Resolución |
|---|---|---|---|
| 1 | `assets/art/korugar/ciudad_medio.png` y `ciudad_lejos.png` | Capital, capítulos 6, 7 y 8 (prompt en `ENCARGOS_CAP6.md`) | la de su encargo |
| 2 | `assets/art/korugar/periferia.png` y `prision.png` | Capítulo 7 (prompt en `ENCARGOS_CAP7.md`) | la de su encargo |
| 3 | Retratos de Dren y Orvak (`kor_dren.png`, `kor_orvak.png`) | Capítulos 6 y 7: sus cuerpos ya están y en los diálogos sale un marcador | lámina de Gemini |
| 4 | Prototipo 7 de perfil, sin fondo, con la cabina y el ala aparte | Capítulo 1, vuelo y desierto | 2048 px de ancho |
| 5 | Nave de Abin Sur estrellada, sin fondo | Capítulo 1, desierto | 2048 × 1100 |
| 6 | Transporte civil y estación, sin fondo | Capítulos 4 y 8 | 2048 px de ancho |

Para 4, 5 y 6 no hay ranura todavía: hay que pasar el archivo para integrarlo.
