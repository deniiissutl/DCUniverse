# General Orvak — jefe del Capítulo 7

Hal pelea **solo**: Katma se queda protegiendo el barrio que el general va a registrar y vuelve para el
interrogatorio. Código: `scripts/general_boss.gd` (jefe) y `scripts/levels/cap07.gd` (`_ph_general`,
`_orvak_fase`, `_orvak_sistema`, `_orvak_tropa`, `_orvak_rendido`).

Dren es un duelo de guardia. Orvak es el dueño del suelo: primero hay que quitarle el patio.

## Fases
| Fase | Vida | Qué hace | Cómo se pasa |
|---|---|---|---|
| 1 · Control del terreno | 100–70 % | Manda desde la tribuna, fuera de alcance. Niega el patio por sectores y llama a la tropa (tres veces como mucho) | Romper las tres balizas. Cada una libera su sector para siempre y quita un 10 % |
| 2 · Intervención directa | 70–36 % | Baja con armadura pesada: mazazo · cañón · embestida · cañón | Pegarle mientras la armadura purga calor (triángulo verde) |
| 3 · Desestabilización | 36–0 % | Tres sistemas lo sostienen; ataca con mazazo · embestida · cañón | Romper los tres sistemas y rematar |

**Fase 3, sistemas.** Cada uno que cae le quita lo que daba y lo deja aturdido 3,2 s:

| Sistema | Dibujo | Mientras funciona |
|---|---|---|
| Blindaje | hexágono con línea hasta él | nada le hace daño |
| Mando | antena | llama a dos drones cada 11 s |
| Cerco | tres barras | vuelve a negar sectores, con más pausa |

Con un sistema en pie no baja del 10 % (del 20 % con dos): no se le puede vencer sin tirarlos todos.

## Ataques
| Ataque | Aviso | Respuesta |
|---|---|---|
| Sector negado | el suelo se marca en ámbar y luego quema en rojo | salir del sector o volar por encima de la línea (430) |
| Mazazo | alza el arma | alejarse; la onda corre por el suelo: basta con elevarse |
| Cañón | línea de tiro que sigue a Hal y se fija antes de disparar | cambiar de altura o de profundidad cuando se fija |
| Embestida | se echa atrás | cambiar de profundidad, subir o ESCUDO |

Sin azar: los ataques salen en el orden de `CICLO`. Con Hal en alto (más de 260) siempre usa el cañón.
Fuera de la ventana la armadura deja pasar un tercio del daño, así que insistir también avanza, pero despacio.

El hueco se lee en el propio Orvak: las rejillas del pecho y la espalda se encienden (`rig.calor`) a la vez que el triángulo verde.

## Qué tocar para ajustarlo
| Quiero… | Constante |
|---|---|
| Orden de ataques | `CICLO` |
| Tiempo de aviso | `AVISO` (la dificultad lo escala con `Game.ai("reaction")`) |
| Huecos más largos | `VENTANA`, por fase · `ATURDE` al romper un sistema |
| Ritmo del patio | `SECTOR_AVISO`, `SECTOR_DURA`, `SECTOR_PAUSA`, `TECHO` |
| Refuerzos | `OLEADAS`, `TROPA_CADA` |
| Umbrales y daño | `FASE_2`, `FASE_3`, `SOSTEN`, `COSTRA`, `EXTRA` |
| Vida | `max_hp` en `_ready` · `Sistema.AGUANTE` |

Pruebas: `cap7_general`. Captura directa: `escena=cap7 guion=fase fase=general`
(`luego=patio` para la fase 2, `luego=sistemas` para la 3).
