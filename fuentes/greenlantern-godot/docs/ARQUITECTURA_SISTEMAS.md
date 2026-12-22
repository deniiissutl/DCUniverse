# Arquitectura jugable — 6 sistemas modulares

Estándar para el Capítulo 9 en adelante y para refactorizar tramos repetitivos de los
capítulos 3–8. Cada misión elige los módulos según su identidad jugable. No se
implementan las 34 mecánicas del catálogo de golpe: primero los módulos de **Prioridad 1**.

Código en `scripts/sistemas/`. Cada familia es un `class_name` con clases internas y
fábricas estáticas que reciben el nivel (`ChapterBase`). Los componentes no llaman a
funciones del capítulo: avisan con Callables `on_*`, así se reutilizan sin tocar nada.

## Familias y módulos de Prioridad 1

| Familia | Archivo | Módulo | Qué pide al jugador |
| --- | --- | --- | --- |
| Construcciones | `construcciones.gd` (`Construcciones`) | `brecha(level, x0, x1, n)` | PLATAFORMA sobre un abismo: los atrapados cruzan de uno en uno |
| | | `contencion(level, x, z, need, fuse)` | ESCUDO mantenido junto a algo inestable; si la mecha se agota, estalla y se reinicia |
| | | `ancla(level, x, z, alt, hazard_x, speed)` | GANCHO sobre algo que deriva hacia un peligro; golpearlo lo empuja más |
| | ChapterBase | `add_strut` (ya existía) | Sostener una estructura que cede |
| Vuelo | `vuelo.gd` (`Vuelo`) | `circuito(level, [[x, z, alt, tipo]], limite)` | Puertas en orden y contra reloj. Tipos: `aro` (atravesarlo en pantalla, a cualquier profundidad), `bajo` (por debajo de una barrera), `alto` (por encima de un muro). Sin tiempo, se reinicia |
| | LevelBase | `begin_guided` (ya existía) | Vuelo guiado con aros y minas |
| Investigación | `investigacion.gd` (`Investigacion`) | `pista(level, [[x, z, etiqueta]], radio)` | Quedarse quieto: el anillo lanza un pulso que revela rastros ocultos; acercarse a cada uno lo analiza; cada rastro apunta al siguiente |
| | ChapterBase | `scan_zone`, `look_poi` (ya existían) | Escanear una zona fija · consultar un punto |
| Entorno | `entorno.gd` (`Entorno`) | `puzle(level, [[x, z, alt, [construcciones], hold]], "todos"\|"orden")` | Nodos que solo responden a una construcción (su símbolo lo indica): CAÑÓN, GANCHO, ESCUDO mantenido… `todos` = encendidos a la vez (con `hold` se apagan solos); `orden` = secuencia, un error lo reinicia |
| Combate | `combate.gd` (`Captura`) | `armado(level, x, z)` | Desarmar y capturar: la guardia para los golpes; ESPADA (cerca) o GANCHO (lejos) le arrancan el arma; desarmado, el GANCHO o agotar su aguante lo encierra en una celda de luz |
| | ChapterBase | `add_rival` (ya existía) | Contener a un Linterna sin herirlo |
| Cooperación / NPC | `npc.gd` (`Supervision`) | `vigilar(level, npc, dist, altura)` → `Vigia` | El NPC despega, sigue a Hal desde el aire mirándole y comenta (`remark`, una vez por clave); `land()` lo baja |
| | ChapterBase | `companion`, `react_at`, `lead_flight`, `hold_construct` (ya existían) | Acompañar, reaccionar, abrir camino, sostener construcciones |
| Hub | `hub.gd` (`Hub`) | `puerta`, `charla`, `paseo`, `despegue`, `practica` | Zonas unidas por puertas (POI `zona_<id>`; `Portal.guia` marca la del objetivo) y vida ambiental. Solo habla una charla a la vez y calla con la radio o una cinemática |
| Rescate | `rescate.gd` (`Rescate`) | `senal(level, [[x, alt, radio]])` | Seguir los ecos que marca el anillo |
| | | `nave(level, x, z, alt)`, `lluvia(level, nave, plan)` | Proteger una nave: partir los fragmentos o desviarlos con GANCHO o ESCUDO |
| | | `armazon(level, nave, puzle)` | Dibuja los amarres de un `Entorno.puzle`; `nave.giro_meta` la va parando |

Índices de construcción (`Entorno.PUNO` … `Entorno.PROPULSOR`): 0 PUÑO, 1 ESPADA,
2 ESCUDO, 3 CAÑÓN, 4 PLATAFORMA (cargada = GANCHO), 5 PROPULSOR. Todo golpe de Hal llega a
`take_hit(info)` con `info.c` (cuerpo a cuerpo y proyectiles); el gancho llama a `pulled(hal)`.

## Reglas para misiones nuevas
1. Cada tramo jugable usa una mecánica distinta de la del tramo anterior (no dos secciones
   seguidas de oleadas o de sostener).
2. Cada misión tiene un módulo dominante según su identidad (investigación, rescate,
   persecución, infiltración…) y uno o dos de apoyo.
3. Las pistas en pantalla van en `hud.hint` (clave nueva en `hud.gd` si hace falta); el
   resto lo explica el NPC con `remark` o una línea de diálogo, no texto fijo.
4. Lo que se crea con una fábrica se libera con el escenario: guardarlo en una variable
   del capítulo y liberarlo en `clear_stage`.
5. Toda lambda conectada a un temporizador o tween captura solo nodos que mueren con ese
   tween (crear el tween en el propio nodo: `n.create_tween()`), nunca `get_tree().create_timer`.
6. Cada módulo nuevo lleva su prueba en `pruebas/tests.gd` (`_test_sistemas`).

## Aplicado
- Capítulo 3: los ejercicios de Kilowog (puente → `brecha`, núcleo → `contencion`) y de
  Sinestro (restos → `ancla`) y la supervisión en vuelo (→ `Supervision`) usan ya los
  módulos; sus copias internas se han eliminado.

- Capítulo 5: `Hub`, `Rescate`, `Vuelo.circuito`, `Entorno.puzle`, `Investigacion.pista`,
  `Construcciones.brecha` y `contencion`.

## Pendiente (siguientes pasos)
- Capítulos 9–12: montar cada misión sobre estos módulos.
- Refactor de tramos repetitivos en 4–8: relés del Cap. 4 (`Relay`) → `Entorno.puzle`;
  generadores del Cap. 6 → `Entorno.puzle` con CAÑÓN; persecuciones del Cap. 6 → `Vuelo.circuito`;
  archivo del Cap. 6 → `Investigacion.pista`; soldados de Korugar
  del Cap. 6–8 → `Captura.armado` donde el objetivo sea detener y no abatir.
- Prioridad 2 del catálogo, cuando la 1 esté asentada en misiones reales.
