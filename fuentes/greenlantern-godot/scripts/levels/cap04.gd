extends ChapterBase
## CAPÍTULO 4 · EL MAESTRO Y EL ALUMNO (2007). Ver docs/CAPITULOS_03_08.md.
##
## Primera misión real de Hal, con Sinestro: una estación aislada que ha
## dejado de responder. Sinestro es en 2007 un Linterna respetado y creyente
## en su deber; aquí empieza a confiar en Hal.
##
## Para no repetir el Capítulo 3, cada tramo pide una forma distinta de usar
## el anillo: parar cargas con el escudo, disparar a distancia, romper
## guardias, escanear quedándose quieto, devolver la energía a la estación a
## golpe de construcción, cubrir con el escudo a un convoy de supervivientes y
## coordinar golpes con Sinestro. Sinestro acompaña (anda, vuela por delante,
## comenta lo que ve) y sostiene sus construcciones con esfuerzo visible.
##
## I   entreno (prueba de ingenio de Kilowog; Sinestro viene a buscar a Hal)
##     → mision (paseo hasta las plataformas de salida, despegan juntos)
## II  llegada (vuelo tras Sinestro, casco exterior y escaneo) → interior
##     (a oscuras: relés de energía) → evacuacion (convoy bajo los escombros)
## III combate (primer combate real) → cooperacion (compuerta blindada)
## IV  despues → V regreso (Guardianes) → ultima

const RAIDERS := Color(1.0, 0.72, 0.6)

var sinestro: Node2D = null
var kilowog: Node2D = null
var gate: Node2D = null
var dark: Node2D = null
var deck: Node2D = null
var x0: float = 0.0
var catches: int = 0
var relays_on: int = 0
var _sub: int = 0
var _blast_done: bool = false
var _win_t: float = 0.0
var _drop_t: float = 0.0


func phases() -> Array:
	return ["entreno", "mision", "llegada", "interior", "evacuacion", "combate", "cooperacion", "despues", "regreso", "ultima"]


func chapter_num() -> int:
	return 4


func chapter_title() -> String:
	return "EL MAESTRO Y EL ALUMNO"


func files_seen() -> Array:
	return ["sinestro"]


func clear_stage() -> void:
	super.clear_stage()
	dark = null
	deck = null
	gate = null


# ---------------------------------------------------------------- carga que cae

## Carga o escombro que cae sobre (x, z): si Hal está debajo con el escudo
## levantado, la para; si no, se estrella (y desorienta a los civiles cerca).
func drop_block(x: float, z: float, delay: float = 1.3, on_land: Callable = Callable()) -> void:
	telegraph_world(x, z, 0.0, delay, Color(1.0, 0.6, 0.3))
	var b := FallBlock.new()
	b.level = self
	b.wx = x
	b.wz = z
	b.alt = 950.0
	b.dur = delay
	world.add_child(b)
	await get_tree().create_timer(delay).timeout
	if not is_inside_tree() or not is_instance_valid(b):
		return
	var caught: bool = hal.shielding and absf(hal.wx - x) < 200.0 and absf(hal.wz - z) < 120.0
	if caught:
		b.shatter(hal.alt + 230.0)
		catches += 1
		burst("ring", x, z, hal.alt + 200.0, Color(0.5, 1.0, 0.7), 1.6)
		add_score("constructs", 150)
		Sfx.play("block", -2.0, 0.1, 0.8)
	else:
		b.shatter(0.0)
		burst("boom", x, z, 20.0, Color(1.0, 0.65, 0.3), 1.2)
		shake(10.0)
		Sfx.play("explode", -6.0, 0.1, 1.2)
		if absf(hal.wx - x) < 140.0 and absf(hal.wz - z) < 90.0:
			hal.hurt({"dmg": 12.0, "dir": 1 if hal.wx > x else -1, "x": x})
		for c in civs:
			if is_instance_valid(c) and c.state == "follow" and absf(c.wx - x) < 170.0:
				c.state = "wait"
				burst("spark", c.wx, c.wz, 120.0, Color(1.0, 0.8, 0.4), 0.6)
	if on_land.is_valid():
		on_land.call(caught)


# ---------------------------------------------------------------- I. una nueva responsabilidad

## Prueba de ingenio: tres estaciones, tres usos distintos del anillo.
func _ph_entreno() -> void:
	stage("oa", 3600, 500.0, 150.0)
	oa_decor(1900.0)
	kilowog = npc("kilowog", 300.0, 60.0, 1)
	companion(kilowog, 260.0)
	catches = 0
	cine.play([
		["cam", 900.0, 470.0, 0.95, 1.2],
		["call", chapter_card],
		["wait", 2.4],
		["line", "KILOWOG", "Hoy no te voy a pedir que pegues más fuerte, poozer. Te voy a pedir que pienses."],
		["line", "KILOWOG", "Tres estaciones. Cada una se resuelve con una construcción distinta. Adivina cuál."],
		["cam_free"],
	], _station_a)


## Estación 1: cargas que caen; solo el escudo las para.
func _station_a() -> void:
	hud.hint("shield")
	say("KILOWOG", "Primera: carga en caída libre. Que no toque el suelo.", 3.0)
	_drop_t = 1.5
	_sub = 1
	goal_n("Estación 1 · Para las cargas con el escudo", func() -> int: return catches, 3, _station_b)


func _tk_entreno(delta: float) -> void:
	if cine.active or _sub != 1:
		return
	_drop_t -= delta
	if _drop_t <= 0.0:
		_drop_t = 3.2 - Game.diff() * 0.2
		drop_block(clampf(hal.wx + randf_range(-260.0, 260.0), 300.0, 3300.0), clampf(hal.wz + randf_range(-60.0, 60.0), 20.0, 240.0), 1.5)


## Estación 2: blancos altos y lejos (cañón o vuelo).
func _station_b() -> void:
	_sub = 2
	say("KILOWOG", "¡Ja! Segunda: blancos en el aire. No vas a llegar con el puño.", 3.0)
	spawn_wave([["drone", hal.wx + 700.0, 60, 520], ["drone", hal.wx + 900.0, 200, 600], ["drone", hal.wx - 700.0, 120, 560]])
	goal("Estación 2 · Derriba los blancos aéreos", func() -> bool: return enemies_alive() == 0, _station_c)


## Estación 3: un blindado con escudo frontal (romper la guardia).
func _station_c() -> void:
	_sub = 3
	say("KILOWOG", "Tercera: un blindado. El escudo frontal no se atraviesa a puñetazos rápidos.", 3.2)
	spawn_wave([["heavy", hal.wx + 600.0, 120]])
	goal("Estación 3 · Rompe la guardia del blindado", func() -> bool: return enemies_alive() == 0, _sinestro_arrives)


## Sinestro llega a buscar a Hal y se lo lleva con él.
func _sinestro_arrives() -> void:
	_sub = 0
	sinestro = npc("sinestro", hal.wx + 1300.0, 80.0, -1)
	cine.play([
		["call", func() -> void: kilowog.set("facing", 1 if hal.wx > kilowog.wx else -1)],
		["line", "KILOWOG", "Tienes talento, novato. Pero no puedes resolver todos los problemas golpeándolos."],
		["line", "HAL", "No todos. Algunos necesitan un puñetazo especialmente grande."],
		["call", func() -> void: sinestro.call("walk_to", hal.wx + 260.0, 300.0, -1)],
		["cam", hal.wx + 300.0, 460.0, 0.95, 1.0],
		["wait", 2.2],
		["line", "SINESTRO", "Ha mejorado, Kilowog. Es hora de que salga de la simulación."],
		["line", "SINESTRO", "Hay una misión real, Jordan. Vendrás conmigo, bajo mi supervisión directa."],
		["line", "KILOWOG", "Es tuyo. Pero el espacio real no tiene botón de reinicio, Jordan. Recuérdalo."],
		["line", "SINESTRO", "Sígueme. Te lo explico de camino."],
		["call", func() -> void:
			hal.facing = 1
			sinestro.set("facing", 1)
			_companions.clear()
			companion(sinestro, -150.0)
			npc_act(kilowog, "point", 1.6)],
	], leave.bind("walk", "OA · PLATAFORMAS DE SALIDA"))


## El encargo, de camino a las plataformas: Sinestro anda junto a Hal y
## explica la misión mientras el jugador camina.
func _ph_mision() -> void:
	stage("dusk", 4200, 400.0, 150.0)
	oa_decor(2600.0, true)
	sinestro = npc("sinestro", 250.0, 90.0, 1)
	companion(sinestro, -160.0)
	react_at(700.0, "SINESTRO", "Una estación de investigación en el límite del sector ha dejado de responder al Cuerpo.", sinestro)
	react_at(1150.0, "SINESTRO", "Investigamos el origen, detectamos amenazas, protegemos a los supervivientes y evitamos daños innecesarios.", sinestro)
	react_at(1600.0, "HAL", "¿Algún consejo antes de nuestra primera misión?")
	react_at(1900.0, "SINESTRO", "Sí. Escucha mis instrucciones.", sinestro)
	react_at(2300.0, "HAL", "Esperaba algo un poco más inspirador.")
	react_at(2700.0, "SINESTRO", "Cuando hayas sobrevivido a unas cuantas misiones, quizá.", sinestro)
	var pad: Node2D = scan_zone(3600.0, 150.0, 0.8, "plataforma de salida", Callable())
	pad.modulate = Color(0.8, 1.0, 0.9)
	hud.hint("walk")
	goal("Camina con Sinestro hasta la plataforma de salida", _mision_ready, func() -> void:
		cine.play([
			["call", func() -> void: sinestro.set("facing", 1)],
			["line", "SINESTRO", "Mantén mi estela. Y no aceleres por tu cuenta."],
		], leave.bind("fly", "RUMBO A LA ESTACIÓN K-7")))


func _mision_ready() -> bool:
	return hal.wx > 3450.0 and _reacts.is_empty() and (hud.get("_lines") as Array).is_empty()


# ---------------------------------------------------------------- II. la estación silenciosa

## Vuelo tras Sinestro (abre camino más rápido y pasa antes por los aros); la
## estación crece en el horizonte y Hal llega a su casco sin cortes.
func _ph_llegada() -> void:
	stage("space", 3000, 300.0, 150.0)
	guided_speed = 1050.0
	sinestro = npc_fly("sinestro", 200.0, 120.0, 400.0, 1)
	lead_flight(sinestro)
	var far := StationHull.new()
	# se acerca despacio durante el vuelo (parallax 0.84)
	far.par = 0.84
	far.scale = Vector2(0.55, 0.55)
	far.modulate = Color(0.75, 0.8, 0.9)
	var events: Array = []
	var ev := func(t: float, f: Callable) -> void: events.append([t, f])
	ev.call(0.6, func() -> void: say("SINESTRO", "Pasa por donde yo paso. Ni más arriba ni más abajo.", 2.8))
	var alts: Array = [380.0, 470.0, 320.0, 420.0, 520.0, 360.0]
	for i in alts.size():
		ev.call(1.8 + i * 1.9, spawn_ring.bind(float(alts[i])))
	ev.call(8.0, func() -> void: say("ANILLO", "Estación a la vista. Sin balizas. Sin tráfico.", 2.6))
	ev.call(15.0, _arrive)
	begin_guided(24000.0, events, 400.0)
	decor(far, 0.0, -80)
	far.position.y = Actor.FLOOR_Y - 120.0
	far.base_x = 1700.0 + cam.position.x * 0.16
	hud.objective = "Sigue a Sinestro hasta la estación"
	hud.hint("guided")


## Llegada continua: se acaba el vuelo guiado donde está Hal, aparece la
## cubierta (fundido suave del suelo) y Sinestro aterriza delante.
func _arrive() -> void:
	if phase != "llegada" or not hal.guided:
		return
	end_guided()
	clear_guided_props()
	x0 = hal.wx - 300.0
	for d in _decor:
		if is_instance_valid(d) and d is StationHull:
			var tw0 := create_tween()
			tw0.tween_property(d, "modulate:a", 0.0, 1.2)
			tw0.tween_callback(d.queue_free)
	_leader = null
	sky("hull")
	bounds = Vector2(x0, x0 + 3600.0)
	hal.state = "free"
	hal.rig.root_rot = 0.0
	_floor.modulate.a = 0.0
	create_tween().tween_property(_floor, "modulate:a", 1.0, 1.4)
	var st := StationHull.new()
	st.par = 0.35
	st.base_x = x0 - 300.0 - cam.position.x * 0.35
	st.modulate.a = 0.0
	decor(st, 0.0, -75)
	create_tween().tween_property(st, "modulate:a", 1.0, 1.4)
	deck = HullDeck.new()
	deck.set("length", 3600.0)
	deck.set("hatch_x", 3300.0)
	decor(deck, x0, -65)
	var r: RigBase = sinestro.get("rig")
	r.root_rot = 0.0
	sinestro.set("hover", false)
	sinestro.set("pose", Hal.POSES["idle"])
	var tw := create_tween().set_parallel(true)
	tw.tween_property(sinestro, "wx", x0 + 900.0, 1.4)
	tw.tween_property(sinestro, "alt", 0.0, 1.4).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	tw.tween_property(sinestro, "wz", 120.0, 1.4)
	r.set_pose(Hal.POSES["idle"], 4.0)
	companion(sinestro, -170.0)
	cine.play([
		["wait", 1.5],
		["line", "SINESTRO", "Aterriza. A partir de aquí, a pie: si hay alguien dentro, no quiero que nos vea llegar como un meteorito."],
	], _hull_scan, false)


func _hull_scan() -> void:
	var done: Array = [0]
	scan_zone(x0 + 900.0, 140.0, 2.2, "daños del casco", func() -> void:
		done[0] += 1
		say("ANILLO", "Impactos de armas ligeras. Recientes.", 2.6)
		say("SINESTRO", "Abordaje, no accidente. Atento.", 2.4))
	scan_zone(x0 + 1800.0, 190.0, 2.2, "antena principal", func() -> void:
		done[0] += 1
		say("ANILLO", "Antena desconectada desde dentro.", 2.6))
	scan_zone(x0 + 2700.0, 100.0, 3.0, "módulo exterior", func() -> void:
		done[0] += 1
		say("HAL", "Sinestro. Una firma de energía que no es de la estación.", 3.0)
		say("SINESTRO", "La veo. Entramos juntos y despacio.", 2.6))
	react_at(x0 + 1350.0, "SINESTRO", "Mira la baliza: apagada a mano. Alguien no quería visitas.", sinestro)
	goal_n("Escanea la estación (quédate en cada zona)", func() -> int: return int(done[0]), 3, _open_hatch)


## Sinestro abre la compuerta con una cuña de luz y entran.
func _open_hatch() -> void:
	var hx: float = x0 + 3300.0
	cine.play([
		["call", func() -> void:
			_companions.clear()
			sinestro.call("walk_to", hx - 260.0, 320.0, 1)],
		["cam", hx - 200.0, 460.0, 1.0, 1.0],
		["wait", 1.6],
		["call", func() -> void:
			hold_construct(sinestro, "pry", wpos(hx, 30.0, 150.0), 140.0)
			create_tween().tween_property(deck, "hatch_open", 1.0, 1.6).set_delay(0.6)],
		["line", "SINESTRO", "Bloqueada desde dentro. Esto requiere paciencia, no fuerza."],
		["wait", 1.2],
		["call", func() -> void:
			release_hold(sinestro)
			companion(sinestro, 150.0)
			hal.facing = 1],
		["line", "SINESTRO", "Tú primero. Y enciende el anillo: ahí dentro no hay luz."],
	], leave.bind("walk", "INTERIOR · SIN ENERGÍA"))


## A oscuras: solo alumbra el anillo. Dos relés devuelven la energía si se
## cargan a golpe de construcción; Sinestro comenta lo que van viendo.
func _ph_interior() -> void:
	stage("inside", 4200, 300.0, 150.0)
	var st: Node2D = StationInterior.new()
	st.set("length", 4200.0)
	st.set("dark", 0.95)
	decor(st, 0.0, -70)
	sinestro = npc("sinestro", 120.0, 60.0, 1)
	companion(sinestro, 170.0)
	dark = RingDark.new()
	dark.set("hal", hal)
	dark.set("lights", [[sinestro, 300.0]])
	world.add_child(dark)
	_decor.append(dark)
	relays_on = 0
	for x in [1300.0, 2600.0]:
		var r := Relay.new()
		r.level = self
		r.wx = x
		r.wz = 30.0
		world.add_child(r)
		targets.append(r)
		_decor.append(r)
		(dark.get("lights") as Array).append([wpos(x, 30.0, 200.0), 160.0])
	react_at(800.0, "SINESTRO", "Comunicaciones arrancadas de cuajo. No es una avería.", sinestro)
	react_at(1900.0, "SINESTRO", "La señal de evacuación se cortó a medias. Alguien no quería que salieran.", sinestro)
	react_at(3200.0, "SINESTRO", "Restos de la seguridad de la estación. Se defendieron con lo que tenían.", sinestro)
	cine.play([
		["cam", 500.0, 470.0, 1.0, 1.4],
		["line", "SINESTRO", "Ni una luz. Los relés de energía están muertos, pero tu anillo puede cargarlos."],
		["line", "SINESTRO", "Golpéalos con tus construcciones. Con cabeza: es una estación, no un saco de arena."],
		["cam_free"],
	], func() -> void:
		goal_n("Devuelve la energía: carga los relés con el anillo", func() -> int: return relays_on, 2, _follow_signal))


func on_relay(r: Node2D) -> void:
	relays_on += 1
	add_score("constructs", 300)
	burst("ring", r.get("wx"), 30.0, 200.0, Color(0.5, 1.0, 0.7), 2.0)
	Sfx.play("ui_ok", -4.0)
	if dark != null:
		var tw := create_tween()
		tw.tween_property(dark, "dark", maxf(0.0, float(dark.get("dark")) - 0.42), 1.4)
	say("ANILLO", "Relé %d de 2 en línea." % relays_on, 2.0)


func _follow_signal() -> void:
	look_poi("vida", 3700.0, 160.0, "Seguir la señal de vida", [
		["line", "ANILLO", "Señal de vida tras el mamparo."],
		["line", "SINESTRO", "Despacio. Que te vean las manos y el anillo. Están asustados."],
		["line", "SUPERVIVIENTE", "¡Linternas! Nos atacaron hace dos ciclos. Siguen en la sección de motores."],
		["line", "SUPERVIVIENTE", "Hay más de los nuestros atrapados. La estructura no aguanta."],
	])
	npc("civil", 3820.0, 200.0, -1, {"skin": Color("#9fc0a8"), "skin_dk": Color("#5a7a64")})
	goal("Sigue la señal de vida", func() -> bool: return _talked.has("vida"), func() -> void:
		cine.play([["line", "SINESTRO", "Vamos. Yo me ocupo de la estructura; tú de la gente."]], leave.bind("walk", "SECCIÓN DE MOTORES · DERRUMBE")))


## Rescate bajo presión, distinto del Capítulo 3: Sinestro sostiene la
## sección (con esfuerzo) y Hal escolta a los supervivientes parando con el
## escudo los escombros que caen sobre el grupo.
func _ph_evacuacion() -> void:
	stage("inside", 4000, 3500.0, 150.0)
	var st: Node2D = StationInterior.new()
	st.set("length", 4000.0)
	st.set("dark", 0.6)
	decor(st, 0.0, -70)
	sinestro = npc("sinestro", 2100.0, 40.0, -1)
	safe_x = 500.0
	safe_left = true
	hal.facing = -1
	catches = 0
	cine.play([
		["cam", 2500.0, 460.0, 0.85, 1.2],
		["call", func() -> void: hold_construct(sinestro, "pillar", Vector2.ZERO, 180.0)],
		["wait", 0.8],
		["line", "SINESTRO", "Fallo estructural. Yo sostengo esta sección... No tardes."],
		["line", "SINESTRO", "Seguirá cayendo lo que esté suelto. Llévalos contigo y cúbrelos con el escudo."],
		["line", "HAL", "Hecho."],
		["cam_free"],
	], func() -> void:
		hud.hint("shield")
		add_civ(3300.0, 200.0)
		add_civ(3150.0, 60.0)
		add_civ(2700.0, 180.0, true)
		add_civ(1700.0, 100.0)
		var b := add_prop("barrier", 1000.0, 130.0, 0.0)
		b.hp = 40.0
		_drop_t = 3.0
		goal_n("Escolta a los supervivientes · cúbrelos con el escudo", func() -> int: return 4 - civs_left(), 4, _evac_done))


func _tk_evacuacion(delta: float) -> void:
	if cine.active or civs_left() == 0:
		return
	_drop_t -= delta
	if _drop_t <= 0.0 and _follow_count() > 0:
		_drop_t = 3.6 - Game.diff() * 0.3
		# los escombros caen sobre el grupo, no sobre Hal
		var tx: float = hal.wx - hal.facing * 120.0
		drop_block(tx + randf_range(-60.0, 60.0), clampf(hal.wz + randf_range(-30.0, 30.0), 20.0, 240.0), 1.6)


func _evac_done() -> void:
	cine.play([
		["call", func() -> void: release_hold(sinestro)],
		["wait", 1.0],
		["line", "SINESTRO", "Todos fuera. Ahora escucha."],
		["line", "SINESTRO", "Has pasado corriendo bajo una viga que yo estaba sosteniendo. Si hubiera cedido, habríamos perdido a tres."],
		["line", "HAL", "...Entendido."],
		["line", "SINESTRO", "Bien. Lo hablaremos después. Ahora hay algo más."],
	], leave.bind("pan", "SECCIÓN DE MOTORES"))


func on_barrier_broken(_b: Prop) -> void:
	add_score("constructs", 200)
	say("ANILLO", "Ruta de evacuación abierta.", 2.0)


# ---------------------------------------------------------------- III. una amenaza real

## Primer combate real en un espacio cerrado: proteger al grupo de
## supervivientes. A mitad, Hal provoca una explosión secundaria y Sinestro
## vuela hasta ella y la encierra en una burbuja.
func _ph_combate() -> void:
	stage("inside", 3600, 900.0, 150.0)
	var st: Node2D = StationInterior.new()
	st.set("length", 3600.0)
	st.set("dark", 0.5)
	decor(st, 0.0, -70)
	sinestro = npc_fly("sinestro", 400.0, 40.0, 240.0, 1)
	ally_fight(sinestro, 3.0, 9.0)
	add_ward(600.0, 200.0, 0.0, "group", 100.0)
	_blast_done = false
	cine.play([
		["cam", 1600.0, 460.0, 0.85, 1.2],
		["line", "SINESTRO", "Los asaltantes. Yo los contengo por el flanco; tú busca el origen de la..."],
		["line", "HAL", "Van hacia los civiles. No hay tiempo."],
		["line", "SINESTRO", "¡Jordan! Espera mi..."],
		["cam_free"],
	], func() -> void:
		spawn_real([["infantry", 2200, 60], ["infantry", 2400, 200], ["infantry", 2600, 120], ["drone", 2300, 150, 320]], RAIDERS)
		goal("Protege a los supervivientes", func() -> bool: return enemies_alive() == 0 and _blast_done, func() -> void:
			cine.play([["line", "SINESTRO", "Quedan los últimos, atrincherados en motores. Esta vez, juntos."]], leave.bind("walk", "SECCIÓN DE MOTORES · COMPUERTA"))))


func _tk_combate(_d: float) -> void:
	if cine.active or _blast_done or enemies.is_empty():
		return
	if enemies_alive() <= 1:
		_blast_done = true
		var x: float = hal.wx + hal.facing * 300.0
		burst("boom", x, 120.0, 200.0, Color(1.0, 0.6, 0.3), 3.0)
		shake(24.0)
		Sfx.play("explode", 0.0)
		allies.erase(sinestro)
		cine.play([
			["line", "HAL", "¡No...! El conducto..."],
			["call", func() -> void:
				var tw := create_tween().set_parallel(true)
				tw.tween_property(sinestro, "wx", x - 260.0, 0.7).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
				tw.tween_property(sinestro, "alt", 220.0, 0.7)
				sinestro.set("facing", 1)],
			["wait", 0.7],
			["call", func() -> void: hold_construct(sinestro, "bubble", wpos(x, 120.0, 200.0), 230.0)],
			["wait", 1.6],
			["line", "SINESTRO", "¡Concéntrate! Te has centrado en derribarlos y casi te llevas media sección por delante."],
			["line", "SINESTRO", "Yo contengo esto. Tú acaba con calma."],
		], func() -> void:
			spawn_real([["infantry", 2600, 80], ["heavy", 2800, 160]], RAIDERS)
			get_tree().create_timer(3.0).timeout.connect(func() -> void:
				if is_instance_valid(sinestro):
					release_hold(sinestro)
					ally_fight(sinestro, 3.0, 9.0)))


## Cooperación: la última resistencia tras una compuerta blindada que solo
## cede mientras la cuña de Sinestro la mantiene entreabierta.
func _ph_cooperacion() -> void:
	stage("inside", 3800, 1050.0, 150.0)
	var st: Node2D = StationInterior.new()
	st.set("length", 3800.0)
	st.set("dark", 0.55)
	decor(st, 0.0, -70)
	sinestro = npc("sinestro", 1560.0, 40.0, 1)
	gate = CoopGate.new()
	gate.set("level", self)
	gate.set("wx", 1900.0)
	gate.set("wz", 130.0)
	world.add_child(gate)
	targets.append(gate)
	walls.append(gate)
	_win_t = 0.0
	cine.play([
		["line", "SINESTRO", "Compuerta blindada. Sola no cederá ni a tu martillo."],
		["line", "SINESTRO", "Yo la abro un palmo. Cuando la veas abierta, golpéala con todo. Ni antes ni después."],
		["call", func() -> void: hud.hint("switch")],
	], func() -> void:
		goal("Coordina con Sinestro: rompe la compuerta", func() -> bool: return bool(gate.get("broken")), func() -> void:
			release_hold(sinestro)
			sinestro.set("hover", true)
			create_tween().tween_property(sinestro, "alt", 240.0, 0.6)
			ally_fight(sinestro, 3.0, 9.0)
			spawn_real([["heavy", 2600, 80], ["heavy", 2800, 200], ["infantry", 3000, 140], ["drone", 2700, 120, 340]], RAIDERS)
			goal("Derrota a la última resistencia", func() -> bool: return enemies_alive() == 0, func() -> void:
				cine.play([["line", "SINESTRO", "Despejado. Buen trabajo de equipo."]], leave.bind("walk", "CASCO EXTERIOR")))))


func _tk_cooperacion(delta: float) -> void:
	if gate == null or not is_instance_valid(gate):
		return
	if bool(gate.get("broken")):
		# tras romperla, Sinestro abre la guardia de los blindados
		if not cine.active and fmod(phase_t, 5.0) < delta:
			for e in enemies:
				if is_instance_valid(e) and not e.dead and e.kind == "heavy":
					e.guard_broken_t = maxf(e.guard_broken_t, 2.0)
					beam(Vector3(sinestro.wx, sinestro.wz, sinestro.alt + 120.0), Vector3(e.wx, e.wz, e.alt + 90.0), Color(0.45, 1.0, 0.6))
					say_once("kw_guard", "SINESTRO", "¡Su guardia está abierta!", 1.6)
					break
		return
	if cine.active:
		return
	_win_t += delta
	var period: float = 6.0
	var open: bool = fmod(_win_t, period) > period - 2.6
	if open and not bool(gate.get("open")):
		say("SINESTRO", "¡Ahora, Hal!", 1.2)
		hold_construct(sinestro, "pry", wpos(1900.0, 130.0, 260.0), 200.0)
	elif not open and bool(gate.get("open")):
		release_hold(sinestro)
	gate.set("open", open)


# ---------------------------------------------------------------- IV y V. lo que significa ser un Green Lantern

func _ph_despues() -> void:
	stage("hull", 2800, 1000.0, 150.0)
	var stn := StationHull.new()
	stn.par = 0.35
	stn.base_x = -300.0
	decor(stn, 0.0, -75)
	var dk := HullDeck.new()
	dk.set("length", 2800.0)
	dk.set("hatch_x", 300.0)
	dk.set("hatch_open", 1.0)
	decor(dk, 0.0, -65)
	sinestro = npc("sinestro", 1300.0, 80.0, -1)
	var skins: Array = [Color("#c9a48a"), Color("#9fc0a8"), Color("#8a5a3c")]
	for i in 3:
		var c: Node2D = npc("civil", 420.0 + i * 120.0, 140.0 + i * 30.0, 1, {"skin": skins[i], "skin_dk": (skins[i] as Color).darkened(0.35)})
		(c.get("rig") as LanternRig).dress(i + 2)
	cine.play([
		["cam", 1150.0, 460.0, 1.05, 1.2],
		["line", "HAL", "Me precipité. Si no llegas a estar ahí, esa explosión se lleva la estación entera."],
		["line", "SINESTRO", "Sí. Y lo sabes, que es lo importante."],
		["line", "SINESTRO", "El control de las emociones es lo que separa a un Linterna de un arma. Saber cuándo actuar... y cuándo detenerse."],
		["line", "SINESTRO", "Yo también me equivoqué de joven. Más de una vez. Lo que importa es no repetirlo."],
		["cam", 1500.0, 380.0, 0.8, 0.6],
		["line", "HAL", "¿Por qué te uniste al Cuerpo, Sinestro?"],
		["line", "SINESTRO", "Porque alguien tiene que proteger a los que no pueden hacerlo solos. Y mantener el orden en los sectores."],
		["line", "HAL", "¿Y cuando las normas no bastan?"],
		["line", "SINESTRO", "Entonces un Linterna usa su criterio. Sin convertir su poder en capricho. Esa es la línea, Jordan. Fina, pero existe."],
		["wait", 0.8],
		["line", "SINESTRO", "Hoy te has equivocado, has tenido voluntad y has reaccionado. Buen trabajo, Hal."],
		["line", "HAL", "...Gracias."],
		["call", func() -> void:
			companion(sinestro, 150.0)
			hal.state = "free"],
	], leave.bind("fly", "OA · CÁMARA DE LOS GUARDIANES"))


func _ph_regreso() -> void:
	stage("night", 2000, 420.0, 190.0)
	var ch: Node2D = C2.Chamber.new()
	decor(ch, 0.0, -60)
	ch.position = Vector2.ZERO
	guardians_row(660.0, 5, 300.0)
	npc("kilowog", 200.0, 120.0, 1)
	npc("sinestro", 1500.0, 110.0, -1)
	cine.play([
		["cam", 1000.0, 400.0, 0.8, 1.0],
		["walk", 860.0],
		["line", "PRAGMATICO", "Misión cumplida. Evacuación completa. El Cuerpo toma nota, Hal Jordan."],
		["line", "REFORMISTA", "Y que conste también que nadie se quedó atrás."],
		["line", "TRADICIONALISTA", "Sigues en formación."],
		["line", "KILOWOG", "¡El poozer ha vuelto entero! Y con todos los dedos. Me debes una apuesta, Sinestro."],
		["line", "SINESTRO", "Tiene potencial. Lo he dicho desde el principio."],
		["line", "KILOWOG", "¿Desde el principio? ¡Si querías mandarlo de vuelta a la Tierra el primer día!"],
		["call", func() -> void: hal.facing = -1],
	], leave.bind("walk", "OA · ATARDECER"))


func _ph_ultima() -> void:
	stage("dusk", 2800, 1100.0, 150.0)
	oa_decor(1800.0, true)
	sinestro = npc("sinestro", 1400.0, 80.0, -1)
	cine.play([
		["cam", 1250.0, 460.0, 1.1, 1.2],
		["line", "HAL", "¿Volveremos a coincidir en una misión?"],
		["line", "SINESTRO", "Si los Guardianes lo deciden."],
		["line", "HAL", "Gracias. Por lo de la explosión. Y por lo demás."],
		["line", "SINESTRO", "Te queda mucho por aprender, Hal. Pero vas por buen camino."],
		["call", func() -> void: hal.auto_x = 200.0],
		["wait", 2.0],
		["cam", 1400.0, 380.0, 0.8, 0.4],
		["call", func() -> void: sinestro.set("facing", 1)],
		["wait", 2.6],
	], _end_chapter)


# ---------------------------------------------------------------- clases

## Compuerta blindada: solo recibe daño mientras la cuña de Sinestro la
## mantiene abierta (`open`); las hojas se separan con suavidad.
class CoopGate extends Actor:
	var hp: float = 60.0
	var open: bool = false
	var broken: bool = false
	var dead: bool = false
	var flash: float = 0.0
	var open_k: float = 0.0
	var _t: float = 0.0

	func is_target() -> bool:
		return not broken

	func box() -> Array:
		return [wx - 40.0, wx + 40.0, wz, 160.0, 0.0, 600.0]

	func take_hit(info: Dictionary) -> bool:
		if broken:
			return false
		flash = 1.0
		if not open:
			level.burst("guard", wx, wz, 200.0, Color(0.7, 0.8, 0.9), 0.6)
			Sfx.play("block", -6.0, 0.1, 0.7)
			level.say_once("gate_closed", "SINESTRO", "Espera a mi señal.", 1.6)
			return true
		hp -= float(info.get("dmg", 8.0)) * (1.6 if bool(info.get("heavy", false)) else 1.0)
		level.burst("spark", wx, wz, 200.0, Color(0.5, 1.0, 0.7), 1.0)
		if hp <= 0.0:
			broken = true
			dead = true
			level.walls.erase(self)
			level.targets.erase(self)
			level.burst("boom", wx, wz, 220.0, Color(0.5, 1.0, 0.7), 2.4)
			level.shake(14.0)
			level.add_score("constructs", 600)
			Sfx.play("explode", -2.0)
		return true

	func _process(delta: float) -> void:
		_t += delta
		flash = maxf(0.0, flash - delta * 4.0)
		open_k = move_toward(open_k, 1.0 if open else 0.0, delta * 2.5)
		sync_pos()
		queue_redraw()

	func _draw() -> void:
		if broken:
			return
		var o: float = smoothstep(0.0, 1.0, open_k) * 34.0
		var col := Color(0.3, 0.32, 0.36).lerp(Color.WHITE, flash * 0.4)
		draw_rect(Rect2(-70, -640, 140, 40), Color(0.2, 0.21, 0.24))
		for side in [-1, 1]:
			var x: float = (-50.0 - o) if side < 0 else o
			draw_rect(Rect2(x, -600, 50, 600), col)
			for i in 6:
				draw_line(Vector2(x, -90 - i * 90), Vector2(x + 50, -90 - i * 90), Color(0.15, 0.16, 0.18), 6.0)
			draw_line(Vector2(x + (50.0 if side < 0 else 0.0), -600), Vector2(x + (50.0 if side < 0 else 0.0), 0), Color(1.0, 0.72, 0.3, 0.7), 4.0)
		if open_k > 0.05:
			draw_rect(Rect2(-o, -600, o * 2.0, 600), Color(1.0, 0.85, 0.6, 0.18 * open_k))


## Carga o escombro que cae (ver drop_block): baja hasta `stop_alt` y se
## rompe en trozos.
class FallBlock extends Actor:
	var dur: float = 1.3
	var _t: float = 0.0
	var _start: float = 950.0
	var _stop: float = 0.0
	var _broken: float = -1.0
	var rot: float = 0.0

	func _ready() -> void:
		_start = alt
		rot = randf_range(-0.4, 0.4)
		sync_pos()

	func shatter(at_alt: float) -> void:
		_stop = at_alt
		alt = at_alt
		_broken = 0.0

	func _process(delta: float) -> void:
		_t += delta
		if _broken >= 0.0:
			_broken += delta
			if _broken > 0.7:
				queue_free()
		else:
			var k: float = clampf(_t / dur, 0.0, 1.0)
			alt = lerpf(_start, 60.0, k * k)
		sync_pos()
		queue_redraw()

	func _draw() -> void:
		var c := Color(0.36, 0.38, 0.42)
		if _broken < 0.0:
			draw_set_transform(Vector2(0, -60), rot + _t * 0.6, Vector2.ONE)
			draw_rect(Rect2(-90, -26, 180, 52), c)
			draw_rect(Rect2(-90, -26, 180, 52), c.lightened(0.25), false, 3.0)
			draw_line(Vector2(-70, -26), Vector2(-20, 26), c.darkened(0.3), 5.0)
			draw_line(Vector2(20, -26), Vector2(70, 26), c.darkened(0.3), 5.0)
			draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
			return
		var k: float = _broken / 0.7
		for i in 6:
			var a: float = i * TAU / 6.0 + 0.4
			var p := Vector2(cos(a), sin(a) * 0.6) * 140.0 * k + Vector2(0, -60 + 200.0 * k * k)
			draw_rect(Rect2(p - Vector2(18, 10), Vector2(36, 20)), Color(c, 1.0 - k))


## Relé de energía de la estación: se carga con los golpes de las
## construcciones de Hal; lleno, devuelve la luz a su zona.
class Relay extends Actor:
	var charge: float = 0.0
	var full: bool = false
	var flash: float = 0.0
	var _t: float = 0.0

	func is_target() -> bool:
		return not full

	func box() -> Array:
		return [wx - 60.0, wx + 60.0, wz, 120.0, 0.0, 320.0]

	func take_hit(info: Dictionary) -> bool:
		if full:
			return false
		flash = 1.0
		charge = minf(1.0, charge + float(info.get("dmg", 8.0)) / (55.0 + 10.0 * Game.diff()))
		level.burst("spark", wx, wz, 200.0, Color(0.5, 1.0, 0.7), 0.8)
		Sfx.play("construct", -10.0, 0.1, 1.4)
		if charge >= 1.0:
			full = true
			level.targets.erase(self)
			level.on_relay(self)
		return true

	func _process(delta: float) -> void:
		_t += delta
		flash = maxf(0.0, flash - delta * 4.0)
		sync_pos()
		queue_redraw()

	func _draw() -> void:
		var body := Color(0.22, 0.24, 0.28).lerp(Color.WHITE, flash * 0.3)
		draw_rect(Rect2(-60, -320, 120, 320), body)
		draw_rect(Rect2(-60, -320, 120, 320), Color(0.45, 0.5, 0.55), false, 3.0)
		# bobinas
		for i in 3:
			draw_circle(Vector2(0, -250 + i * 70), 24.0, Color(0.1, 0.12, 0.14))
			draw_arc(Vector2(0, -250 + i * 70), 24.0, 0, TAU, 20, Color(0.4, 1.0, 0.6, 0.2 + 0.8 * charge), 4.0, true)
		# barra de carga
		draw_rect(Rect2(-40, -40, 80, 14), Color(0.05, 0.06, 0.07))
		draw_rect(Rect2(-40, -40, 80.0 * charge, 14), Color(0.4, 1.0, 0.6))
		if full:
			draw_circle(Vector2(0, -340), 14.0 + 3.0 * sin(_t * 5.0), Color(0.5, 1.0, 0.7, 0.8))
		else:
			draw_circle(Vector2(0, -340), 10.0, Color(1.0, 0.35, 0.25, 0.5 + 0.5 * sin(_t * 4.0)))
