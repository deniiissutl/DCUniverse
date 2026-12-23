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

## Puesto de Kilowog en el entrenamiento (x, fondo): esquina izquierda, mirando a la zona.
const KW_PUESTO := Vector2(250.0, 30.0)
## Las cargas y los blancos del ejercicio no caen a la izquierda de esta x (deja libre el puesto).
const KW_MARGEN := 580.0
## Duración de cada comentario y silencio mínimo hasta el siguiente.
const KW_DURA := 2.4
const KW_SILENCIO := 4.5
## Comentarios de Kilowog por evento del entrenamiento; se turnan (ver `_kw_comenta`).
const KW_FRASES := {
	"bloqueo": ["¡Así, poozer! Ese escudo aguanta.", "¡Bien parada! Pies firmes y a por la siguiente."],
	"fallo": ["¡Esa se te ha escapado! Ponte debajo y levanta el escudo.", "¡Otra al suelo! Mira la marca, no la carga."],
	"golpe": ["¡Eso duele, poozer! Cúbrete antes, no después.", "¡Arriba! Ahí fuera nadie te va a dar un respiro."],
	"derribo": ["¡Uno menos! Sigue mirando arriba.", "¡Buen tiro! No bajes la guardia."],
	"guardia": ["¡De frente no, poozer! Carga el golpe o entra desde arriba.", "¡Le haces cosquillas al escudo! Piensa."],
	"guardia_rota": ["¡Guardia rota! ¡Ahora, remátalo!"],
}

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
var _kw_espera: float = 0.0     # s hasta que Kilowog puede volver a comentar
var _kw_turno: Dictionary = {}  # evento → siguiente frase de KW_FRASES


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
	estacion = null
	_frenada = {}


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
	_decor.append(b)   # si la fase cambia mientras cae, desaparece con el decorado
	await get_tree().create_timer(delay).timeout
	if not is_inside_tree() or not is_instance_valid(b) or b.is_queued_for_deletion():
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
	# observador: se queda en su puesto (sin `companion`) y comenta los eventos del ejercicio
	kilowog = npc("kilowog", KW_PUESTO.x, KW_PUESTO.y, 1)
	_kw_espera = 0.0
	_kw_turno.clear()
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
	if cine.active:
		return
	_kw_espera = maxf(0.0, _kw_espera - delta)
	if _sub != 1:
		return
	_drop_t -= delta
	if _drop_t <= 0.0:
		_drop_t = 3.2 - Game.diff() * 0.2
		drop_block(clampf(hal.wx + randf_range(-260.0, 260.0), KW_MARGEN, 3300.0), clampf(hal.wz + randf_range(-60.0, 60.0), 20.0, 240.0), 1.5, _al_caer_carga)


## Comentario de Kilowog a un evento del ejercicio (clave de KW_FRASES). Es una reacción: si la
## radio está ocupada o acaba de hablar se descarta, nunca se encola detrás de otra frase.
func _kw_comenta(evento: String) -> void:
	if phase != "entreno" or _sub == 0 or cine.active or _kw_espera > 0.0 or not hud.radio_libre():
		return
	var frases: Array = KW_FRASES[evento]
	var i: int = int(_kw_turno.get(evento, 0))
	_kw_turno[evento] = (i + 1) % frases.size()
	_kw_espera = KW_DURA + KW_SILENCIO
	say("KILOWOG", frases[i], KW_DURA)
	npc_act(kilowog, "point", 1.2)


## Aviso de `drop_block`: la carga se ha parado con el escudo o se ha estrellado. La que completa
## la estación no se comenta: enseguida habla la siguiente.
func _al_caer_carga(parada: bool) -> void:
	if _sub == 1 and catches < 3:
		_kw_comenta("bloqueo" if parada else "fallo")


func on_hal_hurt() -> void:
	super.on_hal_hurt()
	if hal.hp > 0.0:
		_kw_comenta("golpe")


func on_enemy_down(e: Node, surrendered: bool) -> void:
	super.on_enemy_down(e, surrendered)
	if _sub == 2 and enemies_alive() > 0:
		_kw_comenta("derribo")


func on_guard_blocked() -> void:
	super.on_guard_blocked()
	_kw_comenta("guardia")


func on_guard_broken() -> void:
	super.on_guard_broken()
	_kw_comenta("guardia_rota")


## Estación 2: blancos altos y lejos (cañón o vuelo).
func _station_b() -> void:
	_sub = 2
	say("KILOWOG", "¡Ja! Segunda: blancos en el aire. No vas a llegar con el puño.", 3.0)
	spawn_wave([["drone", hal.wx + 700.0, 60, 520], ["drone", hal.wx + 900.0, 200, 600], ["drone", maxf(hal.wx - 700.0, KW_MARGEN), 120, 560]])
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
## estación crece en el horizonte y Hal llega a su casco sin cortes: una sola
## estación, que se acerca durante el vuelo y termina siendo la del casco.
func _ph_llegada() -> void:
	stage("space", 3000, 300.0, 150.0)
	guided_speed = CRUCERO
	sinestro = npc_fly("sinestro", 200.0, 120.0, 400.0, 1)
	lead_flight(sinestro)
	var events: Array = []
	var ev := func(t: float, f: Callable) -> void: events.append([t, f])
	ev.call(0.6, func() -> void: say("SINESTRO", "Pasa por donde yo paso. Ni más arriba ni más abajo.", 2.8))
	var alts: Array = [380.0, 470.0, 320.0, 420.0, 520.0, 360.0]
	for i in alts.size():
		ev.call(1.8 + i * 1.9, spawn_ring.bind(float(alts[i])))
	ev.call(8.0, func() -> void: say("ANILLO", "Estación a la vista. Sin balizas. Sin tráfico.", 2.6))
	ev.call(T_FRENADA, _arrive)
	begin_guided(24000.0, events, 400.0)
	estacion = StationHull.new()
	estacion.con_parallax = false
	decor(estacion, 0.0, -75)
	_acercar_estacion(_escala_en_vuelo(), hal.guided_cam_x + 260.0)
	hud.objective = "Sigue a Sinestro hasta la estación"
	hud.hint("guided")


# Llegada: a los T_FRENADA segundos acaba el vuelo guiado y empieza una frenada
# continua hasta la cubierta. Cada uno sigue una curva de Hermite que arranca con
# la velocidad que llevaba y termina parada (`_frena`); posición, altura, giro y
# cámara no dan ningún salto.
const CRUCERO := 1050.0          # velocidad del vuelo guiado (px/s)
const T_FRENADA := 15.0
const DUR_SINESTRO := 2.8        # aterriza primero
const DUR_CAM := 3.2
const DUR_HAL := 3.8             # toca la cubierta mientras Sinestro habla
const POS_HAL := 560.0           # dónde se posan, desde el borde de la cubierta (x0)
const POS_SINESTRO := 860.0
const ESCALA_FRENADA := 0.6      # tamaño de la estación al empezar a frenar (1 = en el casco)
const ACERCA := 0.3              # ritmo al que se acerca en vuelo
## Toma de tierra: rodillas flexionadas antes de erguirse.
const POSE_TOMA := {"lean": 0.16, "head": 0.06, "l_sh": 0.0, "l_el": 0.5, "r_sh": 0.3, "r_el": 0.5, "l_hip": 0.1, "l_knee": 0.6, "r_hip": 0.52, "r_knee": 0.8, "drop": 0.0}

var estacion: StationHull = null
var _frenada: Dictionary = {}    # datos de la frenada en curso (vacío = no hay)


## Valor en `t` de una curva que sale de `a` con velocidad `v` y se detiene en `b` a los `dur` s.
static func _frena(a: float, v: float, b: float, t: float, dur: float) -> float:
	var u: float = clampf(t / dur, 0.0, 1.0)
	var k: float = u * u * (3.0 - 2.0 * u)
	return lerpf(a, b, k) + v * dur * u * (1.0 - u) * (1.0 - u)


## Tamaño de la estación durante el vuelo: crece como algo a lo que uno se acerca (1/distancia).
func _escala_en_vuelo() -> float:
	return ESCALA_FRENADA / (1.0 + maxf(T_FRENADA - phase_t, 0.0) * ACERCA)


## Coloca la estación con tamaño `s` respecto a la cámara (`cx`). Con s = 1 queda en su sitio
## definitivo; más pequeña, su anillo se ve hacia el centro del horizonte.
func _acercar_estacion(s: float, cx: float) -> void:
	if not is_instance_valid(estacion):
		return
	var anillo := Vector2(1309.0, -560.0)   # centro del anillo habitable en su dibujo
	var q: float = (s - 0.1) / 0.9
	estacion.scale = Vector2(s, s)
	estacion.position = Vector2(cx + lerpf(560.0, 329.0, q), lerpf(330.0, 140.0, q)) - anillo * s
	estacion.modulate = Color(0.7, 0.76, 0.88).lerp(Color.WHITE, clampf(q, 0.0, 1.0))


func _tk_llegada(delta: float) -> void:
	if hal.guided:
		_acercar_estacion(_escala_en_vuelo(), hal.guided_cam_x + 260.0)
	elif not _frenada.is_empty():
		_paso_frenada(delta)


## Fin del vuelo guiado: la cubierta queda por delante, todavía fuera de plano,
## y empieza la frenada. La estela dura hasta que Sinestro se endereza.
func _arrive() -> void:
	if phase != "llegada" or not hal.guided:
		return
	var rot: float = wrapf(hal.rig.root_rot, -PI, PI)
	var vh: float = CRUCERO + hal.vx
	var va: float = hal.valt
	var cx: float = hal.guided_cam_x + 260.0
	end_guided()
	clear_guided_props()
	hal.rig.root_rot = rot
	hal.state = "cutscene"
	hal.shielding = false
	hal.rot_escena = rot
	hal.vx = 0.0
	hal.valt = 0.0
	_lead_frena = true
	var medio: float = get_viewport_rect().size.x * 0.5
	x0 = cx + medio + 60.0
	sky("hull")
	deck = HullDeck.new()
	deck.set("length", 3600.0)
	deck.set("hatch_x", 3300.0)
	decor(deck, x0, -65)
	var rs: RigBase = sinestro.get("rig")
	_frenada = {"t": 0.0, "cam": cx, "cam_y": cam.position.y, "cam_fin": x0 + medio - CAM_MARGIN,
		"hal": hal.wx, "hal_v": vh, "hal_alt": hal.alt, "hal_va": va, "hal_z": hal.wz, "hal_rot": rot,
		"sin": sinestro.wx, "sin_alt": sinestro.alt, "sin_z": sinestro.wz, "sin_rot": rs.root_rot,
		"escala": _escala_en_vuelo()}
	cine.play([
		["wait", 3.0],
		["line", "SINESTRO", "Aterriza. A partir de aquí, a pie: si hay alguien dentro, no quiero que nos vea llegar como un meteorito."],
	], _fin_llegada, false)
	# la cámara sigue la misma curva de frenada que los personajes
	cine.cam_override = true
	cine.cam_zoom = 1.0
	cine.cam_speed = 1000000.0
	cine.cam_target = Vector2(cx, cam.position.y)


func _paso_frenada(delta: float) -> void:
	var f: Dictionary = _frenada
	if float(f["t"]) == 0.0:
		# la cámara y Sinestro ya avanzaron en este fotograma; Hal (que va después), no
		f["cam"] -= CRUCERO * delta
		f["sin"] -= CRUCERO * delta
	f["t"] += delta
	var t: float = f["t"]
	# cámara y estación
	var cx: float = _frena(f["cam"], CRUCERO, f["cam_fin"], t, DUR_CAM)
	cine.cam_target = Vector2(cx, lerpf(f["cam_y"], 560.0, smoothstep(0.0, DUR_CAM, t)))
	if is_instance_valid(estacion) and not estacion.con_parallax:
		var s0: float = f["escala"]
		_acercar_estacion(_frena(s0, s0 * ACERCA, 1.0, t, DUR_CAM), cx)
		if t >= DUR_CAM:
			estacion.soltar(cx)
			bounds = Vector2(x0, x0 + 3600.0)
	# Sinestro
	if is_instance_valid(sinestro) and bool(sinestro.get("hover")):
		var rs: RigBase = sinestro.get("rig")
		sinestro.wx = _frena(f["sin"], CRUCERO, x0 + POS_SINESTRO, t, DUR_SINESTRO)
		sinestro.alt = _frena(f["sin_alt"], 0.0, 0.0, t, DUR_SINESTRO)
		sinestro.wz = _frena(f["sin_z"], 0.0, 100.0, t, DUR_SINESTRO)
		var us: float = t / DUR_SINESTRO
		rs.root_rot = _giro_frenada(f["sin_rot"], us)
		_pose_frenada(rs, us)
		if us > 0.45:
			_leader = null
			_lead_frena = false
		if us >= 1.0:
			_posar_sinestro()
	# Hal
	var uh: float = t / DUR_HAL
	hal.wx = _frena(f["hal"], f["hal_v"], x0 + POS_HAL, t, DUR_HAL)
	hal.alt = maxf(0.0, _frena(f["hal_alt"], f["hal_va"], 0.0, t, DUR_HAL))
	hal.wz = _frena(f["hal_z"], 0.0, 130.0, t, DUR_HAL)
	hal.rot_escena = _giro_frenada(f["hal_rot"], uh)
	_pose_frenada(hal.rig, uh)
	if uh >= 1.0:
		_posar_hal()


## De tumbado en vuelo a erguido: se echa un poco atrás para frenar y se posa recto.
func _giro_frenada(rot: float, u: float) -> float:
	return lerpf(lerpf(rot, -0.14, smoothstep(0.1, 0.66, u)), 0.0, smoothstep(0.66, 1.0, u))


func _pose_frenada(r: RigBase, u: float) -> void:
	if u < 0.3:
		r.set_pose(Hal.POSES["fly"], 10.0)
	elif u < 0.88:
		r.set_pose(Hal.POSES["hover"], 4.0)
	else:
		r.set_pose(POSE_TOMA, 9.0)


func _posar_sinestro() -> void:
	_leader = null
	_lead_frena = false
	if not is_instance_valid(sinestro):
		return
	var rs: RigBase = sinestro.get("rig")
	sinestro.wx = x0 + POS_SINESTRO
	sinestro.alt = 0.0
	sinestro.wz = 100.0
	sinestro.set("hover", false)
	sinestro.set("pose", Hal.POSES["idle"])
	rs.root_rot = 0.0
	rs.set_pose(Hal.POSES["idle"], 5.0)
	companion(sinestro, -170.0)


func _posar_hal() -> void:
	_frenada = {}
	hal.wx = x0 + POS_HAL
	hal.alt = 0.0
	hal.wz = 130.0
	hal.vx = 0.0
	hal.valt = 0.0
	hal.rot_escena = 0.0
	hal.state = "free"


## Acaba la escena de llegada. Si se saltó en plena frenada (la salta un fundido),
## los dos quedan ya posados y la estación en su sitio.
func _fin_llegada() -> void:
	if not _frenada.is_empty() and float(_frenada["t"]) < DUR_CAM:
		var cx: float = _frenada["cam_fin"]
		cam.position.x = cx
		if is_instance_valid(estacion):
			_acercar_estacion(1.0, cx)
			estacion.soltar(cx)
		bounds = Vector2(x0, x0 + 3600.0)
		if bool(sinestro.get("hover")):
			_posar_sinestro()
		_posar_hal()
	_hull_scan()


## La cubierta de la estación empieza en `x0`: el suelo no se dibuja antes del borde.
func suelo_desde() -> float:
	return x0 if sky_mode == "hull" and phase == "llegada" else super.suelo_desde()


func _draw_ground(a: float, b: float, back: float, front: float) -> void:
	a = maxf(a, suelo_desde())
	if a >= b:
		return
	super._draw_ground(a, b, back, front)


func _draw_under(a: float, b: float, front: float) -> void:
	a = maxf(a, suelo_desde())
	if a >= b:
		return
	super._draw_under(a, b, front)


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
			_sinestro_a_la_compuerta(hx - 260.0)],
		["cam", hx - 200.0, 460.0, 1.0, 1.0],
		["wait", 1.6],
		["call", func() -> void:
			hold_construct(sinestro, "pry", wpos(hx, 30.0, 150.0), 140.0, 30.0)
			create_tween().tween_property(deck, "hatch_open", 1.0, 1.6).set_delay(0.6)],
		["line", "SINESTRO", "Bloqueada desde dentro. Esto requiere paciencia, no fuerza."],
		["wait", 1.2],
		["call", func() -> void:
			release_hold(sinestro)
			companion(sinestro, 150.0)
			hal.facing = 1],
		["line", "SINESTRO", "Tú primero. Y enciende el anillo: ahí dentro no hay luz."],
	], leave.bind("walk", "INTERIOR · SIN ENERGÍA"))


## Las zonas se escanean en cualquier orden: si Sinestro está lejos, llega volando a ras de
## cubierta (la escena le da 1,6 s antes de abrir); cerca, va andando.
func _sinestro_a_la_compuerta(x: float) -> void:
	if absf(x - sinestro.wx) < 460.0:
		sinestro.call("walk_to", x, 320.0, 1)
		return
	var s: Node2D = sinestro
	s.call("stop_walk")
	s.set("hover", true)
	s.set("facing", 1 if x > s.wx else -1)
	(s.get("rig") as RigBase).set_pose(Hal.POSES["hover"], 8.0)
	var tw := s.create_tween()
	tw.tween_property(s, "wx", x, 1.45).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.parallel().tween_property(s, "alt", 130.0, 0.4).set_trans(Tween.TRANS_SINE)
	tw.parallel().tween_property(s, "alt", 0.0, 0.5).set_trans(Tween.TRANS_SINE).set_delay(0.95)
	tw.tween_callback(func() -> void:
		s.set("hover", false)
		s.set("facing", 1)
		if not s.has_meta("holding"):
			(s.get("rig") as RigBase).set_pose(Hal.POSES["idle"], 6.0))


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
	# con el objetivo ya puesto la oleada está en juego; no vale mirar si `enemies` está vacía:
	# si los últimos caen del mismo golpe la explosión no saltaría y la fase no acabaría
	if cine.active or _blast_done or not _goal_done.is_valid():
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
			["call", func() -> void: hold_construct(sinestro, "bubble", wpos(x, 120.0, 200.0), 230.0, 120.0)],
			["wait", 1.6],
			["line", "SINESTRO", "¡Concéntrate! Te has centrado en derribarlos y casi te llevas media sección por delante."],
			["line", "SINESTRO", "Yo contengo esto. Tú acaba con calma."],
		], func() -> void:
			spawn_real([["infantry", 2600, 80], ["heavy", 2800, 160]], RAIDERS)
			get_tree().create_timer(3.0).timeout.connect(func() -> void:
				# si entretanto cambió o se reintentó la fase, ese Sinestro ya no está
				if phase == "combate" and is_instance_valid(sinestro) and sinestro.has_meta("holding"):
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
					beam(Vector3(sinestro.wx, sinestro.wz, sinestro.alt + 120.0), Vector3(e.wx, e.wz, e.alt + 90.0), Color(0.45, 1.0, 0.6), true)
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
		hold_construct(sinestro, "pry", wpos(1900.0, 130.0, 260.0), 200.0, 130.0)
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
