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
| | | `armazon(level, nave, puzle, puntos)` | Tiende una viga por nodo de un `Entorno.puzle`, del emisor (`Nodo.EMISOR`) a su punto del casco, y cierra allí una mordaza. `puntos` va en píxeles del casco; `nave.en_mundo(p)` los lleva al mundo con la misma `postura` que el dibujo. `nave.giro_meta` la va parando |
| Vigilancia | `vigilancia.gd` (`Vigilancia`) | `red(level)` → `Red` con `camara`, `sensor`, `patrulla`, `dron` | Infiltrarse: el haz dibujado es exactamente lo que ve cada ojo. Se esquiva, se apaga (golpe o GANCHO) o, si es un soldado, se contiene por la espalda. `on_alarma` lo resuelve el nivel (fundido al último punto y `red.reinicia()`); `tolerancia` > 1 la hace más amable; `ruido` > 0 hace que apagar algo con PUÑO, CAÑÓN o PROPULSOR se oiga (ESPADA y gancho, no) |
| Impulso | `impulso.gd` (`Impulso`) | `red(level, columnas, limite, por_columna)` → `Red`; `Impulso.Cortina` suelta para cerrar una calle | Huir: la columna verde lanza a la siguiente, la cortina roja no se cruza. El reloj solo cuenta el vuelo propio; al agotarse, `on_fail` y `recoloca` |
| Aliado | `aliado.gd` (`Aliado`) | `crea(level, npc, nombre)`, `clava(si)`, `retira()` | Un Linterna que pelea junto a Hal: cobertura, flanco, atadura y tiro. Nunca remata y no tiene vida |
| Escuadra | `escuadra.gd` (`Escuadra`) | `crea(level, aliado)`, `lanza("cruzado"/"paves"/"supresion")` | Maniobras de los `SoldadoKorugar`, de una en una: presión, maniobra avisada y respiro |
| Viaje | `viaje.gd` (`Viaje`) | `despegar(level)`, `rumbo_a(level, planeta, dialogo, al_llegar, rotulo)` | Nada (cinemática): transición común entre planetas. Ver «Viajar a otro planeta» |

Índices de construcción (`Entorno.PUNO` … `Entorno.PROPULSOR`): 0 PUÑO, 1 ESPADA,
2 ESCUDO, 3 CAÑÓN, 4 PLATAFORMA (cargada = GANCHO), 5 PROPULSOR. Todo golpe de Hal llega a
`take_hit(info)` con `info.c` (cuerpo a cuerpo y proyectiles); el gancho llama a `pulled(hal)`.

## Viajar a otro planeta (`Viaje`)
Una sola transición para toda la campaña: salida → viaje → planeta entero en cuadro → negro →
destino. El viaje lleva **su propia fase**, entre la de salida y la de llegada:

```gdscript
func phases() -> Array:
	return ["encargo", "viaje", "llegada"]

func _ph_encargo() -> void:
	# ...escenario y juego; al terminar, Hal despega y se pasa a la fase siguiente
	cine.play([["line", "HAL", "Voy para allá."]], Viaje.despegar.bind(self))

func _ph_viaje() -> void:
	Viaje.rumbo_a(self, "qward", [["line", "HAL", "Eso no sale en ningún mapa."]], next_phase, "Qward")

func _ph_llegada() -> void:
	stage("oa", 3600, 500.0)   # se monta con la pantalla en negro
```

| Argumento de `rumbo_a` | Qué es |
| --- | --- |
| `planeta` | Clave de `Viaje.PLANETAS`: `oa`, `korugar`, `qward` |
| `dialogo` | Pasos de `Cinematic` que se oyen por el camino. Vacío: el viaje dura unos 9 s |
| `al_llegar` | Monta el destino; se llama una vez, en negro. Por defecto, `next_phase`. Tiene que montar un escenario (`stage`) o cerrar el capítulo |
| `rotulo` | Nombre del lugar, sobre el negro. Vacío: sin rótulo |

- **Cerrar un capítulo con el viaje** (Capítulo 5): `Viaje.rumbo_a(self, "korugar", dialogo, _end_chapter)`.
  La pantalla se queda en negro para la cartela y los resultados.
- **Planeta nuevo:** una entrada en `Viaje.PLANETAS` (cielo, tinte, halo y luces). Nada más.
- **Audio:** el viaje no reproduce nada. Música y ambiente se ponen por fase en
  `MapaMusical.FASES`; la fase de llegada debe llevar su `amb`, o seguirá sonando el del espacio.
- **No añadir** `["fade", …]`, `blackout` ni `leave` alrededor de `rumbo_a`: ya cierra y abre la pantalla.
- Saltar la escena cierra a negro antes de montar el destino. Cambiar de fase a mitad del viaje cancela la llegada.
- Verlo: `escena=cap5 guion=viaje planeta=qward a=oa_plataforma rotulo=Qward shots=DIR`. Pruebas: `solo=viaje,viaje_cap5`.

## Luz y atmósfera
`Ambiente`, `CieloProfundo` y la luz de contorno están en `docs/ESTANDAR_VISUAL.md`. Se montan solos en cualquier `LevelBase` o `ChapterBase`.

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
  `Construcciones.brecha`, `contencion` y `Viaje` (cierre rumbo a Korugar).
- Capítulo 6: `Vigilancia` (nace aquí), `Hub` (charlas y paseos), `Entorno.puzle`, `Captura.armado`,
  `Impulso`, `Aliado` y `Escuadra` (nacen aquí).
- Capítulo 7: `Vigilancia` (con `ruido`), `Investigacion.pista`, `Entorno.puzle`, `Captura.armado`, `Aliado`,
  `Escuadra`, `Hub` y `Viaje` (regreso a Oa). Base común con el 6: `levels/korugar_base.gd`.

## Pendiente (siguientes pasos)
- Capítulos 9–12: montar cada misión sobre estos módulos.
- Refactor de tramos repetitivos en 4–8: relés del Cap. 4 (`Relay`) → `Entorno.puzle`;
  soldados de Korugar del Cap. 7–8 → `Captura.armado` donde el objetivo sea detener y no abatir.
- Prioridad 2 del catálogo, cuando la 1 esté asentada en misiones reales.
