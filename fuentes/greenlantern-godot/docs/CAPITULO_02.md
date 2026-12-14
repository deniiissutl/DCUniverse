# CAPÍTULO 2 · VOLUNTAD ES PODER (2007, Oa)

Escena `scenes/Cap02.tscn`, script `scripts/levels/cap02.gd` (hereda `LevelBase`).
Se desbloquea en Campaña al completar el Capítulo 1; los resultados del Capítulo 1
llevan a él con «Capítulo 2».

## Fases
| Fase | Acto | Contenido |
|---|---|---|
| `viaje` | I | Vuelo guiado a Oa; el anillo explica el Sector 2814, el Cuerpo y Oa. |
| `llegada` | I | Plataforma de recepción: exploración libre (Batería, Linternas, torres) y arco de la Cámara. |
| `camara` | II | Guardianes en sus podios; Abin Sur, deberes del Cuerpo; entra Sinestro como supervisor. |
| `kilowog` | III | Presentación del instructor. |
| `construcciones` | III-a | Plataforma sobre el foso, escudo que devuelve disparos, cañón contra drones, espada, construcción propia contra la barrera. |
| `circuito` | III-b | Vuelo guiado con velocidad del jugador: aros ámbar (acelerar) y azules (frenar), cambios de altura, minas. |
| `combate` | III-c | Esquivas, bloqueos, contraataques y oleada mixta. |
| `duelo` | IV | Duelo con Sinestro (`sinestro_boss.gd`): espada, ráfagas, cerco y paradas; al 45 % gana él y hay diálogo de respeto. |
| `descanso` | V | Atardecer: Linternas con frases de ambiente, charlas con Kilowog y Sinestro, alojamientos. |
| `noche` | V | Balcón: Hal mira el anillo y la Batería; rótulo «VOLUNTAD ES PODER · AÑO 2007 · Capítulo completado». |

## Piezas
- `lantern_rig.gd` (`LanternRig`): Sinestro, Kilowog y Linternas alienígenas sobre `HalRig`.
- `guardian_rig.gd` (`GuardianRig`): Guardianes flotando con túnica.
- `Battery` (clase interna de `cap02.gd`): Batería Central monumental con parallax
  (`anchor_x`, `par`, `s`), barrio de torres delante, haz al cielo, Linternas en
  órbita y motas (las dos últimas se omiten con `Game.perf() >= 2`). `Battery.paint`
  la reutiliza la Cámara en su óculo. Fondo de ciudad sin Batería: `oa_ciudad.png`.
- Retratos: `kilowog` y `hal` existen; `sinestro` y `guardianes` muestran «RETRATO
  PENDIENTE» hasta que haya PNG de 512 px.

## Pruebas
- `escena=cap2 guion=capitulo2 shots=DIR` (todas las fases) o `guion=fase fase=NOMBRE`.
- Tests: fases del Capítulo 2, duelo → descanso, ataques con ratón.
