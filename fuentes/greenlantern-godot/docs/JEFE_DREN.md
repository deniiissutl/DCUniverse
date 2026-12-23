# Comandante Dren — duelo en solitario (Capítulo 6)

Hal pelea **solo**. Katma se marcha antes, a la vista del jugador, y vuelve cuando Dren ya se ha rendido.
Código: `scripts/comandante_boss.gd` (jefe) y `scripts/levels/cap06.gd` (`_ph_comandante`, `_dren_fase`, `_dren_rendido`).

## Cómo se queda solo
1. Cae el último enemigo de la emboscada: `_emboscada_fin` retira a Katma (`Aliado.retira`) y borra la escuadra.
2. Escena: la patrulla ha encontrado el canal, Katma va a por los colaboradores y sale volando.
3. Cae una cortina entre los dos (`_cierra_calle`). El anillo confirma que la calle está cerrada.
4. Fundido. `comandante` empieza sin aliados y sin refuerzos, con una cortina en cada extremo.

## La regla del duelo
De frente su escudo lo para todo. Se le hace daño: **después de cada ataque** (triángulo verde), por la
espalda, desde arriba o rompiéndole la guardia (martillo del PUÑO o embestida).

    acecho → aviso → ataque → descubierto → acecho …

## Fases
| Fase | Vida | Orden de ataques (`CICLO`) | Qué cambia |
|---|---|---|---|
| 1 | 100–66 % | lanza · salva · lanza · artillería | Un ataque, un hueco |
| 2 | 66–33 % | artillería · salva · artillería · lanza | Dos emisores lo hacen invulnerable. Rotos los dos, queda aturdido |
| 3 | 33–0 % | lanza · salva · lanza · artillería · salva | Sus soldados bajan las armas. Encadena dos ataques antes de descubrirse; hueco más largo |

El orden no tiene azar. Solo hay dos excepciones, y dependen de Hal:
- pegado a él (menos de 190 px): **barrido**, que no gasta turno y siempre deja hueco;
- en alto (más de 230): la lanza se cambia por una **salva**.

| Ataque | Aviso | Respuesta |
|---|---|---|
| Lanza | se echa atrás | cambiar de profundidad, subir o ESCUDO |
| Salva | apunta, tres tiros | moverse o ESCUDO |
| Artillería | círculos en el suelo | salir de los círculos |
| Barrido | alza el arma | alejarse o subir |

## Qué tocar para ajustarlo
| Quiero… | Constante |
|---|---|
| Cambiar el orden | `CICLO` |
| Más o menos tiempo de aviso | `AVISO` (la dificultad lo escala con `Game.ai("reaction")`) |
| Huecos más largos | `VENTANA`, por fase |
| Cadenas más largas en la fase 3 | `CADENA` |
| Umbrales de fase | `FASE_2`, `FASE_3` |
| Vida | `max_hp` en `_ready` |

Pruebas: `cap6_comandante` y `cap6_emboscada`. Captura directa:
`escena=cap6 guion=fase fase=comandante` (`luego=emisores` para la fase 2; en `fase=emboscada`, `luego=separa` para la salida de Katma).
