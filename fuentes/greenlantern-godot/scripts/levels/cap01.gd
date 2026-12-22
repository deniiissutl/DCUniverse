extends LevelBase
## CAPÍTULO 1 · EL ÚLTIMO VUELO (2007, la Tierra).
##
## Canon (docs/ y decisiones confirmadas por el autor, ver docs/CAPITULO_01.md):
##   · Abin Sur, herido de muerte tras una emboscada en el espacio (no se revela
##     quién lo atacó), se estrella en la Tierra.
##   · El anillo busca a alguien capaz de superar un gran miedo y elige a Hal
##     Jordan, piloto de pruebas brillante, temerario y arrogante.
##   · Personajes terrestres: solo Hal y voces genéricas de la torre de control.
##   · Combate: «la prueba del anillo», proyecciones de los miedos de Hal en el
##     lugar del impacto, sin testigos (la humanidad sigue sin saber nada).
##   · Final: transformación con el juramento, primer vuelo y salida de la
##     Tierra rumbo a Oa, sin llegar todavía (el Capítulo 2 empieza en Oa).
##
## Fases: intro (2007, Hal sube al caza) → prologo (vuelo guiado en el caza) → desierto (a pie, de noche) →
## abin (cinemática) → prueba (oleadas de sombras) → jefe (Gran Sombra) →
## juramento (cinemática) → vuelo (vuelo libre) → ascenso (vuelo guiado hacia
## el espacio) → final.

## Luz de luna sobre las mesetas. Más clara que antes: la noche se leía como negro puro.
const NIGHT := Color(0.5, 0.56, 0.86)
# índices de las capas de fondo (ver _bg_layers)
const BG_DUSK := 0
const BG_NIGHT := 1
const BG_SPACE := 2
const BG_EARTH := 3
const BG_FAR := 4
const BG_NEAR := 5

const WRECK_X := 3900.0
const ABIN_X := 3640.0
## Profundidad de Hal en la escena de Abin Sur (Abin, en 40; Hal, apenas delante).
const ABIN_WZ_HAL := 52.0
const ARENA := Vector2(2700, 4500)

var jet: Jet = null
var abin: Actor = null
var abin_rig: AbinRig = null
var wreck: Prop = null
var test_step: int = 0
var pois_total: int = 0
var pois_found: int = 0
var night: bool = false
var _discharge_t: float = 0.0
var _summoned: bool = false
var _gates: Array = []
var _streak: Node2D = null
var _end_card: CanvasLayer = null
var _intro_card: CanvasLayer = null
var _checkpoint_x: float = 300.0
var _boss_down: bool = false
# caída del caza (al final del prólogo, sin cortes)
const JET_REST_X := 160.0          # donde queda el caza en el desierto
const TOUCH_X := -700.0            # punto de contacto con el lago seco
const CRASH_DESCENT := 2.4
var _crash_t: float = -1.0
var _crash_alt0: float = 0.0
var _crash_v: float = 0.0
var _crash_decel: float = 0.0
var _crash_stage: int = 0          # 0 descenso, 1 derrape, 2 parado, 3 Hal fuera
var _crash_stop_t: float = 0.0
var _dust_t: float = 0.0
var _from_crash: bool = false
var _ground_shift: float = 0.0     # desplazamiento del dibujo del suelo (ver _shift_world)
var _bruma: Node2D = null
var _hundido: float = 0.0          # px que han bajado las mesetas en el ascenso
var _night_k: float = 0.0          # 0 atardecer .. 1 noche (cielo, mesetas y suelo)


func _bg_layers() -> Array:
	return [
		["res://assets/art/cielo_ocaso.png", Vector2(0.03, 0.05), Vector2(-300, -780), Vector2(2048, 0), 1.6],
		["res://assets/art/cielo_noche.png", Vector2(0.03, 0.05), Vector2(-300, -780), Vector2(2048, 0), 1.6],
		# espacio: a escala 1.9 cubre la pantalla entera (antes, franja vacía abajo)
		["res://assets/art/espacio.png", Vector2(0.04, 0.05), Vector2(-400, -900), Vector2(2048, 0), 1.9],
		# la Tierra queda fija en pantalla (sin desplazamiento): se mueve a mano en _ascent_sky
		["res://assets/art/tierra.png", Vector2(0.0, 0.0), Vector2(1100, 640), Vector2(0, 0), 1.5],
		["res://assets/art/desierto_lejos.png", Vector2(0.16, 0.25), Vector2(0, 250), Vector2(2400, 0), 1.0],
		["res://assets/art/desierto_cerca.png", Vector2(0.36, 0.45), Vector2(0, 390), Vector2(2400, 0), 1.0, true],
	]


func _configure_hal(h: Hal) -> void:
	h.has_ring = false
	h.can_fly = false
	h.unlocked = []
	h.suited = false
	h.will = h.max_will


func _setup() -> void:
	lines = {
		"guard": ["ANILLO", "Guardia del miedo. Golpe pesado: MARTILLO.", 2.8],
		"guard_ok": ["HAL", "¡Eso es!", 1.4],
		"will_empty": ["ANILLO", "Voluntad agotada. Respira. Concéntrate.", 2.6],
		"dead": ["ANILLO", "El miedo te ha derribado. Levántate.", 2.4],
		"reflect": ["ANILLO", "Lo que te lanza el miedo puede volverse contra él.", 3.0],
		"all_constructs": ["HAL", "Puño, escudo, propulsor... Esto podría acostumbrarme.", 3.0],
	}
	_bg_state("dusk")
	_bruma = Bruma.new()
	_bruma.level = self
	_bruma.z_index = -97   # entre el cielo y las mesetas
	add_child(_bruma)
	_streak = Streak.new()
	_streak.z_index = -97
	add_child(_streak)
	# el ejecutor de pruebas puede empezar directamente en el vuelo
	_start_phase("prologo" if Game.get_meta("gl_sin_intro", false) else "intro")


func results_info() -> Dictionary:
	return {"title": "CAPÍTULO 1 COMPLETADO", "sub": "El último vuelo", "key": "cap1", "replay": "res://scenes/Cap01.tscn", "next": "res://scenes/Cap02.tscn", "next_label": "Capítulo 2"}


# ---------------------------------------------------------------- fondo y suelo

## Hunde las mesetas `px` píxeles: al ascender quedan abajo, en vez de seguir a la altura de
## Hal con el borde inferior de la imagen a la vista.
func _hundir_desierto(px: float) -> void:
	_hundido = px
	for i in [BG_FAR, BG_NEAR]:
		if i < _bg.size():
			var spr: Sprite2D = (_bg[i] as Node).get_child(0)
			spr.position.y = float((_bg_layers()[i][2] as Vector2).y) + px


func _bg_state(which: String) -> void:
	_hundir_desierto(0.0)
	match which:
		"dusk":
			night = false
			_night_k = 0.0
			set_bg_visible(BG_DUSK, true)
			set_bg_visible(BG_NIGHT, false)
			set_bg_visible(BG_SPACE, false)
			set_bg_visible(BG_EARTH, false)
			tint_bg(BG_FAR, Color(0.95, 0.82, 0.86))
			tint_bg(BG_NEAR, Color(0.9, 0.78, 0.78))
		"night":
			night = true
			_night_k = 1.0
			set_bg_visible(BG_DUSK, false)
			set_bg_visible(BG_NIGHT, true)
			set_bg_visible(BG_SPACE, false)
			set_bg_visible(BG_EARTH, false)
			set_bg_visible(BG_FAR, true)
			set_bg_visible(BG_NEAR, true)
			tint_bg(BG_NIGHT, Color.WHITE)
			tint_bg(BG_FAR, NIGHT)
			tint_bg(BG_NEAR, NIGHT.darkened(0.25))
	RenderingServer.set_default_clear_color(Color(0.02, 0.02, 0.05) if night else Color(0.08, 0.06, 0.1))


## En el prólogo el caza vuela bajo sobre el desierto: el suelo se ve también en vuelo guiado.
func _floor_visible() -> bool:
	return phase == "prologo" or not hal.guided


func _draw_under(x0: float, x1: float, front: float) -> void:
	_floor.draw_rect(Rect2(x0, front, x1 - x0, 700), Color(0.04, 0.03, 0.03).lerp(Color(0.02, 0.02, 0.03), _night_k))


## Suelo del desierto: arena compacta con grietas y piedras.
func _draw_ground(a: float, b: float, back: float, front: float) -> void:
	if phase == "intro":
		_draw_tarmac(a, b, back, front)
		return
	var base: Color = Color("#5a3e30").lerp(Color("#232634"), _night_k)
	var dark: Color = base.darkened(0.35)
	_floor.draw_rect(Rect2(a, back, b - a, front - back), base)
	for i in 6:
		var y: float = back + (front - back) * (float(i) / 5.0)
		_floor.draw_line(Vector2(a, y), Vector2(b, y), Color(dark, 0.18), 2.0)
	_floor.draw_rect(Rect2(a, back - 6, b - a, 10), base.lightened(0.08))
	var step: float = 190.0
	# el patrón se ancla a _ground_shift: al recolocar el mundo no «salta»
	var x: float = floor((a - _ground_shift) / step) * step + _ground_shift
	while x <= b:
		var h: float = fmod(absf(sin((x - _ground_shift) * 12.9898) * 43758.5453), 1.0)
		var y2: float = back + 20.0 + h * (front - back - 40.0)
		if x >= a and x <= b:
			# grieta en zigzag y piedra pequeña
			_floor.draw_polyline(PackedVector2Array([Vector2(x, y2), Vector2(x + 24, y2 + 6), Vector2(x + 40, y2 - 2), Vector2(x + 70, y2 + 8)]), Color(dark, 0.6), 2.0)
			_floor.draw_circle(Vector2(x + 110 * h, y2 + 30 * (h - 0.5)), 5.0 + h * 6.0, dark)
		x += step
	_floor.draw_rect(Rect2(a, front, b - a, 26), dark)
	_floor.draw_line(Vector2(a, front), Vector2(b, front), Color(base.lightened(0.2), 0.8), 3.0)


func _bounds_color() -> Color:
	return Color(1.0, 0.6, 0.2)


## La cortina de límite es energía del anillo: solo en la arena de la prueba.
## En el desierto abierto se veía como un corte vertical en el cielo; allí el
## borde lo marcan el caza (izquierda) y la nave caída (derecha).
func _draw_bounds(back: float, front: float) -> void:
	if phase in ["prueba", "jefe"]:
		super._draw_bounds(back, front)


# ---------------------------------------------------------------- fases

## Animaciones de cinemática que mueven a Hal, a Abin, al anillo o al caza. Al saltar la
## escena pueden quedar a medias: _start_phase las lleva a su final para que no sigan
## tirando de Hal cuando el jugador ya tiene el control.
var _tws_escena: Array[Tween] = []


func _tween_escena() -> Tween:
	var tw := create_tween()
	_tws_escena.append(tw)
	return tw


func _cerrar_tweens() -> void:
	for tw in _tws_escena:
		if tw != null and tw.is_valid():
			tw.custom_step(60.0)
			tw.kill()
	_tws_escena.clear()


func _start_phase(p: String) -> void:
	_cerrar_tweens()
	phase = p
	phase_t = 0.0
	if p != "intro":
		_clear_ferris()
		_hide_year_card()
	if p != "abin":
		_free_float_ring()
	match p:
		"intro":
			_phase_intro()
		"prologo":
			_phase_prologo()
		"desierto":
			_phase_desierto()
		"abin":
			_phase_abin()
		"prueba":
			_phase_prueba()
		"jefe":
			_phase_jefe()
		"juramento":
			_phase_juramento()
		"vuelo":
			_phase_vuelo()
		"ascenso":
			_phase_ascenso()
	_floor.queue_redraw()


func _phase_process(delta: float) -> void:
	if jet != null and is_instance_valid(jet) and jet.pilot == null:
		jet.sync_pos()
	match phase:
		"prologo", "ascenso":
			if phase == "prologo" and _crash_t >= 0.0:
				_crash_process(delta)
				return
			run_guided()
			if phase == "ascenso":
				_ascent_sky()
		"desierto":
			_desert_process(delta)
		"prueba":
			if not cine.active and run_waves():
				_next_test_step()
		"jefe":
			if _boss_down and phase_t > 2.0 and not cine.active:
				_boss_down = false
				boss = null
				hud.boss = null
				_start_phase("juramento")
		"vuelo":
			_flight_process()


# ---------------------------------------------------------------- 0. introducción

const INTRO_JET_X := 1550.0
var _intro_nodes: Array = []
var _marshal: Node2D = null

## Ferris Aircraft, 2007: hangares, torre, pista de pruebas y personal de
## tierra. Hal cruza la plataforma hasta el prototipo, sube, comprueba sistemas
## con la torre (y deja claro qué clase de piloto es) y despega.
func _phase_intro() -> void:
	_bg_state("dusk")
	hud.objective = ""
	bounds = Vector2(-200, 3200)
	hal.in_jet = false
	hal.guided = false
	hal.state = "free"
	hal.rig.visible = true
	hal.rig.modulate.a = 1.0
	hal.draw_shadow = true
	hal.set_suited(false)
	hal.facing = 1
	hal.wx = 200.0
	hal.wz = 150.0
	hal.alt = 0.0
	_build_ferris()
	if jet == null or not is_instance_valid(jet):
		jet = Jet.new()
		jet.level = self
		world.add_child(jet)
	jet.pilot = null
	jet.engine_on = false
	jet.trouble = 0.0
	jet.wx = INTRO_JET_X
	jet.wz = 60.0
	jet.alt = 0.0
	jet.canopy_open = 1.0
	jet.ladder = true
	jet.ladder_k = 1.0
	jet.seated = false
	hal.rig.casco = false
	# aparcado: Hal (que se acerca por el lado cercano) se dibuja delante
	jet.layer_z = int(jet.wz) + 4
	jet.sync_pos()
	cam.position = Vector2(900.0, 470.0)
	_show_year_card()
	# plano general con el rótulo; después el jugador cruza la plataforma
	cine.play([
		["cam", 900.0, 470.0, 0.82, 1.0],
		["wait", 3.8],
		["cam_free"],
	], func() -> void: _intro_player_turn())


## Pie de la escalerilla del caza, respecto a jet.wx (lado cercano, bajo la cabina).
const BOARD_DX := 64.0
## Profundidad del pie de la escalerilla: el suelo bajo el ala cercana.
const BOARD_DZ := 58.0
var _board_poi: Prop = null


## El jugador camina hasta el caza y sube con Interactuar.
func _intro_player_turn() -> void:
	if phase != "intro":
		return
	hal.state = "free"
	hud.objective = "Sube al Prototipo 7"
	hud.hint("walk")
	if _board_poi != null and is_instance_valid(_board_poi):
		interactables.erase(_board_poi)
		_board_poi.queue_free()
	_board_poi = add_poi("embarque", jet.wx + BOARD_DX, jet.wz + BOARD_DZ, "Subir a la cabina")
	_board_poi.set_meta("look", "none")
	_board_poi.draw_shadow = false


## Ya a bordo: comprobación de sistemas con la torre y despegue.
func _intro_tower() -> void:
	cine.play([
		["wait", 0.4],
		["cam", INTRO_JET_X + 160.0, 560.0, 1.2, 1.4],
		["call", func() -> void: jet.engine_on = true],
		["line", "TORRE DE CONTROL", "Jordan, comprobación de sistemas. ¿Me recibes?"],
		["line", "HAL", "Alto y claro. ¿Podemos dejar de hablar y empezar a volar?"],
		["line", "TORRE DE CONTROL", "Recuerda que esto es una prueba, no una competición."],
		["line", "HAL", "Entonces no deberíais haberme puesto a mí al mando."],
		["call", func() -> void: _marshal.set("role", "go")],
		["wait", 0.8],
		["call", func() -> void: _intro_takeoff()],
		["cam", INTRO_JET_X + 700.0, 470.0, 0.9, 1.6],
		["wait", 2.6],
	], func() -> void: _intro_done())


## Decorado de Ferris Aircraft: base dibujada, aviones aparcados y personal.
func _build_ferris() -> void:
	_clear_ferris()
	var base := FerrisBase.new()
	base.z_index = -45
	world.add_child(base)
	_intro_nodes.append(base)
	for spec in [[260.0, 6.0], [2950.0, 4.0]]:
		var pj := Jet.new()
		pj.level = self
		pj.layer_z = 12
		pj.wx = float(spec[0])
		pj.wz = float(spec[1])
		pj.canopy_open = 0.0
		world.add_child(pj)
		pj.sync_pos()
		_intro_nodes.append(pj)
	# [papel, x, z, orientación]: mecánico junto al caza, señalero delante del
	# morro y un técnico que cruza la plataforma al fondo
	for spec in [["mechanic", INTRO_JET_X + 430.0, 175.0, -1], ["marshal", INTRO_JET_X + 620.0, 70.0, -1],
			["walker", 620.0, 18.0, 1], ["mechanic", 2780.0, 30.0, 1]]:
		var c := Crew.new()
		c.level = self
		c.role = String(spec[0])
		c.wx = float(spec[1])
		c.wz = float(spec[2])
		c.facing = int(spec[3])
		world.add_child(c)
		c.sync_pos()
		_intro_nodes.append(c)
		if c.role == "marshal":
			_marshal = c


func _clear_ferris() -> void:
	if _board_poi != null and is_instance_valid(_board_poi):
		interactables.erase(_board_poi)
		_board_poi.queue_free()
	_board_poi = null
	for n in _intro_nodes:
		if is_instance_valid(n):
			n.queue_free()
	_intro_nodes.clear()
	_marshal = null


func _show_year_card() -> void:
	_hide_year_card()
	_intro_card = CanvasLayer.new()
	_intro_card.layer = 40
	add_child(_intro_card)
	var v := VBoxContainer.new()
	v.set_anchors_preset(Control.PRESET_CENTER)
	v.position = Vector2(-500, -170)
	v.custom_minimum_size = Vector2(1000, 0)
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var velo := UI.velo(470.0, -20.0)
	_intro_card.add_child(velo)
	_intro_card.add_child(v)
	var y := UI.label("2007", 150, UI.GREEN)
	y.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(y)
	var place := UI.label("FERRIS AIRCRAFT", 40, Color(1.0, 0.97, 0.92))
	place.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(place)
	var sub := UI.label("CAPÍTULO 1  ·  EL ÚLTIMO VUELO", 26, Color(0.85, 1.0, 0.9))
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(sub)
	v.modulate.a = 0.0
	velo.modulate.a = 0.0
	var tw := create_tween()
	tw.tween_property(v, "modulate:a", 1.0, 0.9)
	tw.parallel().tween_property(velo, "modulate:a", 1.0, 0.7)
	tw.tween_interval(2.4)
	tw.tween_property(v, "modulate:a", 0.0, 0.9)
	tw.parallel().tween_property(velo, "modulate:a", 0.0, 0.9)
	tw.tween_callback(_hide_year_card)


func _hide_year_card() -> void:
	if _intro_card != null and is_instance_valid(_intro_card):
		_intro_card.queue_free()
	_intro_card = null


## Hal se coloca al pie de la escalerilla, sube con manos y pies en los peldaños, pasa por
## encima del borde, se sienta y se pone el casco; la cabina se cierra.
func _intro_board() -> void:
	hud.objective = ""
	hud.prompt = ""
	hal.state = "cutscene"
	hal.vx = 0.0
	hal.facing = 1
	var tw := create_tween()
	tw.tween_property(hal, "wx", jet.wx + BOARD_DX - 29.0, 0.35).set_trans(Tween.TRANS_SINE)
	tw.parallel().tween_property(hal, "wz", jet.wz + BOARD_DZ, 0.35)
	for i in Jet.RUNGS:
		tw.tween_callback(func() -> void: Sfx.play("ui_move", -14.0, 0.1))
		tw.tween_method(_board_climb, float(i), float(i + 1), 0.25)
	# pasa por encima del borde: cuando ya no hay pierna por delante del fuselaje, el caza
	# se dibuja delante y le va tapando las piernas al sentarse
	tw.tween_method(_board_over, 0.0, 1.0, 0.5)
	tw.tween_callback(func() -> void:
		jet.layer_z = 200
		hal.draw_shadow = false
		_board_from = hal.rig.pose.duplicate())
	tw.tween_method(_board_sit, 0.0, 1.0, 0.5).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	# las manos a la cabeza: se pone el casco
	tw.tween_callback(func() -> void:
		hal.rig.set_pose(HELMET_HANDS, 12.0)
		var tl := create_tween()
		tl.tween_property(jet, "ladder_k", 0.0, 0.4).set_trans(Tween.TRANS_SINE))
	tw.tween_interval(0.32)
	tw.tween_callback(func() -> void:
		hal.rig.casco = true
		Sfx.play("ui_move", -8.0, 0.0, 0.7))
	tw.tween_interval(0.12)
	tw.tween_callback(func() -> void: hal.rig.set_pose(Jet.SEATED, 10.0))
	tw.tween_property(jet, "canopy_open", 0.0, 0.6).set_trans(Tween.TRANS_SINE)
	tw.tween_callback(func() -> void:
		# desde aquí lo dibuja el propio caza, en la misma postura
		hal.rig.visible = false
		hal.rig.casco = false
		hal.in_jet = true
		jet.seated = true
		jet.ladder = false
		hal.alt = 0.0
		_intro_tower())


var _board_from: Dictionary = {}
## Manos a la cabeza para ponerse o quitarse el casco.
const HELMET_HANDS := {"l_sh": 2.0, "l_el": 1.5, "r_sh": 1.9, "r_el": 1.6}

## Punto del caza en (x, altura) para Hal, que está más cerca de la cámara.
func _board_pt(v: Vector2) -> Vector2:
	var g: Vector2 = jet.punto(v)
	return Vector2(g.x, Actor.FLOOR_Y + hal.wz - g.y)


## Peldaño `n` (0 = suelo, RUNGS = borde de arriba).
func _rung(n: float) -> Vector2:
	return _board_pt(Jet.LADDER_FOOT.lerp(Jet.LADDER_TOP, n / Jet.RUNGS))


## Altura de cada pie al subir: los impares los pisa un pie y los pares el otro.
static func _rung_of(k: float, odd: bool) -> float:
	var i: float = floorf(k)
	var f: float = smoothstep(0.0, 1.0, k - i)
	var moves: bool = (int(i) % 2 == 0) == odd   # el paso i lleva un pie al peldaño i + 1
	return lerpf(maxf(i - 1.0, 0.0), i + 1.0, f) if moves else i


func _board_climb(k: float) -> void:
	k = minf(k, Jet.RUNGS - 0.001)
	var fl: Vector2 = _rung(_rung_of(k, true))
	var fr: Vector2 = _rung(_rung_of(k, false))
	# manos: agarran la escalerilla a la altura del pecho y, arriba, el marco del parabrisas
	var hands: Array = []
	for odd: bool in [false, true]:
		var n: float = _rung_of(k, odd) + 6.0
		var top: float = Jet.RUNGS
		hands.append(_rung(n) if n <= top else _rung(top).lerp(_board_pt(Jet.FRAME), clampf((n - top) / 4.0, 0.0, 1.0)))
	var u: float = k / Jet.RUNGS
	var hip: Vector2 = (fl + fr) * 0.5 + Vector2(-20.0, lerpf(80.0, 62.0, u))
	_pose_ik(hip, lerpf(0.16, 0.5, u * u), fl, fr, hands[0], hands[1])


func _board_over(k: float) -> void:
	var n: float = Jet.RUNGS
	var rim: Vector2 = _board_pt(Jet.RIM)
	var a: Vector2 = _rung(n)
	var b: Vector2 = _rung(n - 1.0)
	var e1: float = smoothstep(0.0, 0.6, k)
	var e2: float = smoothstep(0.35, 1.0, k)
	# primero una pierna y luego la otra, las dos por encima del borde
	var f1: Vector2 = b.lerp(rim + Vector2(12.0, 3.0), e1) + Vector2(0.0, sin(e1 * PI) * 26.0)
	var f2: Vector2 = a.lerp(rim + Vector2(-6.0, 3.0), e2) + Vector2(0.0, sin(e2 * PI) * 16.0)
	var hip0: Vector2 = (a + b) * 0.5 + Vector2(-20.0, 62.0)
	var hip: Vector2 = hip0.lerp(rim + Vector2(-6.0, 62.0), smoothstep(0.0, 1.0, k))
	var h: Vector2 = _board_pt(Jet.FRAME)
	_pose_ik(hip, 0.5, f2, f1, h, h)


## Del borde (0) al asiento (1), partiendo de la pose `_board_from`.
func _board_sit(k: float) -> void:
	var p: Dictionary = {}
	for key: String in Jet.SEATED:
		p[key] = lerpf(float(_board_from[key]), float(Jet.SEATED[key]), k)
	var s: float = hal.depth_scale()
	var from: Vector2 = _board_pt(Jet.RIM) + Vector2(-6.0, 62.0)
	var hip: Vector2 = from.lerp(_board_pt(Jet.SEAT) + Vector2(0.0, _hip_h(Jet.SEATED) * s), k)
	hal.rig.set_pose(p, 1000.0)
	hal.wx = hip.x
	hal.alt = hip.y - _hip_h(p) * s


## Altura de la cadera sobre el origen del esqueleto en esa postura.
func _hip_h(p: Dictionary) -> float:
	var r: RigBase = hal.rig
	var lh: float = p["l_hip"]
	var rh: float = p["r_hip"]
	return maxf(r.thigh * cos(lh) + r.shin * cos(lh - float(p["l_knee"])),
		r.thigh * cos(rh) + r.shin * cos(rh - float(p["r_knee"]))) - float(p["drop"])


## Coloca a Hal con la cadera en `hip` y los pies y las manos en puntos del mundo
## (x, altura): cinemática inversa de dos huesos sobre los ángulos de la pose.
func _pose_ik(hip: Vector2, lean: float, foot_l: Vector2, foot_r: Vector2, hand_l: Vector2, hand_r: Vector2) -> void:
	var r: RigBase = hal.rig
	var s: float = hal.depth_scale()
	var up := Vector2(sin(lean), -cos(lean))
	var sh: Vector2 = up * (r.torso_len - 5.0) - Vector2(-up.y, up.x) * HalRig.SHOULDER_BACK
	var p: Dictionary = {"lean": lean, "head": -lean * 0.6, "drop": 0.0}
	for side: Array in [["l", foot_l, hand_l], ["r", foot_r, hand_r]]:
		var fv: Vector2 = ((side[1] as Vector2) - hip) / s
		var leg: Vector3 = _two_bone(Vector2(fv.x, -fv.y), r.thigh, r.shin)
		p[side[0] + "_hip"] = leg.x + leg.y
		p[side[0] + "_knee"] = leg.y + leg.z
		var hv: Vector2 = ((side[2] as Vector2) - hip) / s
		var arm: Vector3 = _two_bone(Vector2(hv.x, -hv.y) - sh, r.upper_arm, r.fore_arm)
		p[side[0] + "_sh"] = arm.x - arm.y - lean
		p[side[0] + "_el"] = arm.y + arm.z
	r.set_pose(p, 1000.0)
	hal.wx = hip.x
	hal.alt = hip.y - _hip_h(p) * s


## Dos huesos `a` y `b` que alcanzan `d`: dirección hacia `d` (0 = abajo, positivo = delante)
## y ángulos con ella del primer hueso y del segundo.
static func _two_bone(d: Vector2, a: float, b: float) -> Vector3:
	var l: float = clampf(d.length(), absf(a - b) + 1.0, a + b - 0.5)
	return Vector3(atan2(d.x, d.y), acos(clampf((a * a + l * l - b * b) / (2.0 * a * l), -1.0, 1.0)),
		acos(clampf((b * b + l * l - a * a) / (2.0 * b * l), -1.0, 1.0)))


## Rueda por la pista y despega hacia la derecha, el sentido del vuelo de pruebas.
func _intro_takeoff() -> void:
	jet.engine_on = true
	Sfx.play("whoosh", -2.0, 0.0, 0.6)
	shake(6.0)
	var x0: float = jet.wx
	var tw := _tween_escena()
	tw.tween_property(jet, "wx", x0 + 900.0, 1.2).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.tween_property(jet, "wx", x0 + 2600.0, 1.2)
	tw.parallel().tween_property(jet, "alt", 520.0, 1.2).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.parallel().tween_property(jet, "_pitch", -0.25, 0.5)


func _intro_done() -> void:
	if phase == "intro":
		cambio_con_fundido(_empezar_prologo)


## Con la pantalla en negro: recoge la base y deja el caza listo para volar.
func _empezar_prologo() -> void:
	_hide_year_card()
	_clear_ferris()
	if jet != null and is_instance_valid(jet):
		jet.engine_on = false
		jet.seated = false
		jet.ladder = false
		jet.layer_z = 200
	_start_phase("prologo")


## Plataforma y pista de Ferris Aircraft (asfalto con marcas), solo en la intro.
func _draw_tarmac(a: float, b: float, back: float, front: float) -> void:
	var base := Color("#4a4547")
	_floor.draw_rect(Rect2(a, back, b - a, front - back), base)
	_floor.draw_rect(Rect2(a, back - 6, b - a, 10), base.lightened(0.12))
	# pista de pruebas (franja más oscura) con bordes blancos y eje discontinuo
	var r0: float = back + 18.0
	var r1: float = back + 108.0
	_floor.draw_rect(Rect2(a, r0, b - a, r1 - r0), Color("#38353a"))
	_floor.draw_line(Vector2(a, r0), Vector2(b, r0), Color(0.92, 0.9, 0.86, 0.75), 3.0)
	_floor.draw_line(Vector2(a, r1), Vector2(b, r1), Color(0.92, 0.9, 0.86, 0.75), 3.0)
	var x: float = floor(a / 160.0) * 160.0
	while x <= b:
		_floor.draw_rect(Rect2(x, (r0 + r1) * 0.5 - 3.0, 80.0, 6.0), Color(0.95, 0.93, 0.88, 0.8))
		# balizas del borde de pista
		_floor.draw_circle(Vector2(x + 40.0, r0 - 5.0), 4.0, Color(1.0, 0.75, 0.35, 0.9))
		_floor.draw_circle(Vector2(x + 120.0, r1 + 5.0), 4.0, Color(0.5, 0.75, 1.0, 0.9))
		x += 160.0
	# línea amarilla de rodaje en la plataforma
	_floor.draw_line(Vector2(a, back + 175.0), Vector2(b, back + 175.0), Color(0.95, 0.78, 0.2, 0.7), 4.0)
	_floor.draw_rect(Rect2(a, front, b - a, 26), base.darkened(0.4))
	_floor.draw_line(Vector2(a, front), Vector2(b, front), Color(base.lightened(0.25), 0.8), 3.0)


# ---------------------------------------------------------------- 1. prólogo

## Inicio del descenso por el cañón (y punto de control si el caza cae).
const CANYON_T := 28.0
var _canyon_ck: bool = false


func _phase_prologo() -> void:
	clear_enemies()
	clear_guided_props()
	_crash_t = -1.0
	_from_crash = false
	_canyon_ck = false
	_bg_state("dusk")
	tint_bg(BG_NIGHT, Color.WHITE)
	hal.state = "free"
	hal.in_jet = true
	hal.rig.visible = false
	hal.rig.modulate.a = 1.0
	hal.draw_shadow = false
	hal.wz = 130.0
	hal.hp = hal.max_hp
	rings_total = 0
	rings_taken = 0
	if jet == null or not is_instance_valid(jet):
		jet = Jet.new()
		jet.level = self
		world.add_child(jet)
	jet.pilot = hal
	jet.layer_z = 200
	jet.piloto.casco = true
	jet.piloto.set_pose(Jet.SEATED)
	jet.trouble = 0.0
	jet.canopy_open = 0.0
	jet.alt = hal.alt + 70.0
	guided_speed = 1250.0
	ring_scale = Jet.SIZE * 0.8
	var events: Array = []
	var ev := func(t: float, f: Callable) -> void: events.append([t, f])
	ev.call(0.4, func() -> void:
		say("TORRE DE CONTROL", "Torre a Prototipo 7. Inicie la secuencia de pruebas: atraviese las balizas.", 3.6)
		hud.hint("jet"))
	# balizas alternando muy alto / muy bajo: quedarse quieto no las cruza
	var ring_alts: Array = [520.0, 200.0, 640.0, 180.0, 560.0, 260.0, 660.0, 220.0]
	for i in ring_alts.size():
		var a: float = ring_alts[i]
		ev.call(1.8 + i * 1.0, spawn_ring.bind(a))
	# turbulencia: rachas que empujan el caza arriba o abajo
	for i in 4:
		var push: float = 1100.0 if i % 2 == 0 else -1100.0
		ev.call(6.5 + i * 1.6, func() -> void: _gust(push))
	ev.call(9.8, func() -> void: say("HAL", "Torre, esto es un paseo. ¿Puedo apretar un poco más?", 2.8))
	ev.call(12.6, func() -> void: say("TORRE DE CONTROL", "Negativo, Prototipo 7. Cíñase al plan de vuelo.", 2.6))
	ev.call(15.0, func() -> void: _streak.call("fire"))
	ev.call(15.6, func() -> void: say("HAL", "¿Qué demonios ha sido eso...?", 2.2))
	ev.call(17.6, func() -> void: say("TORRE DE CONTROL", "Prototipo 7, un objeto no identificado ha caído en su sector. Regrese a la base de inmediato.", 3.8))
	ev.call(21.4, func() -> void: say("HAL", "Lo tengo a la vista. Voy a echar un vistazo.", 2.4))
	ev.call(23.8, func() -> void: say("TORRE DE CONTROL", "¡Negativo! ¡Regrese a la base, Prototipo 7!", 2.4))
	ev.call(26.2, func() -> void: say("HAL", "Será solo un minuto, torre.", 2.0))
	ev.call(CANYON_T, func() -> void:
		_canyon_ck = true
		jet.trouble = 0.7
		shake(10.0)
		Sfx.play("alarm", -6.0)
		hud.objective = "Descenso de emergencia: esquiva las rocas del cañón"
		say("HAL", "¿Qué...? Los instrumentos se han vuelto locos.", 2.4))
	ev.call(30.4, func() -> void: say("TORRE DE CONTROL", "Prototipo... siete... ¿me rec...?", 2.2))
	ev.call(32.0, func() -> void: say("HAL", "Algo interfiere con todo el sistema. Tengo que bajarlo ya.", 2.6))
	var t0: float = CANYON_T + 4.0
	# cañón: rocas del suelo altas y del techo bajas que se alternan, así que
	# la altura de crucero choca con casi todas y hay que subir y bajar
	var pattern: Array = [[true, 470.0], [false, 330.0], [true, 520.0], [false, 300.0], [true, 440.0], [false, 360.0],
		[true, 540.0], [true, 300.0], [false, 300.0], [true, 500.0], [false, 340.0], [true, 480.0], [false, 310.0], [true, 530.0]]
	var gap: float = 1.0
	for i in pattern.size():
		var pg: Array = pattern[i]
		ev.call(t0 + i * gap, func() -> void: _spawn_rock(float(pg[1]), bool(pg[0])))
	ev.call(t0 + pattern.size() * gap + 1.5, func() -> void: say("HAL", "Vamos, preciosa... aguanta un poco más.", 2.4))
	ev.call(t0 + pattern.size() * gap + 4.5, func() -> void: _land())
	begin_guided(0.0, events, 380.0)
	# el caza es grande: empieza algo más adelantado para que no salga cortado
	hal.wx = hal.guided_cam_x - 250.0
	hud.objective = "Vuelo de pruebas: atraviesa las balizas"
	Sfx.tema("entrenamiento", 0.9)
	lock_input(0.4)


## Racha de viento: empuja la velocidad vertical del caza (hay que corregir).
func _gust(push: float) -> void:
	if phase != "prologo" or not hal.guided:
		return
	hal.valt += push
	shake(4.0)
	Sfx.play("whoosh", -12.0, 0.1, 0.7)


func _spawn_rock(a: float, ground: bool) -> void:
	var r := add_prop("rock", hal.guided_cam_x + 1500.0, 130.0, a)
	r.radius = 110.0
	r.set_meta("ground", ground)
	r.z_index = 150


## Fin del prólogo: el caza cae a la vista (descenso, impacto, derrape y
## parada en el lago seco), se abre la cabina y Hal baja. El cielo pasa del
## ocaso a la noche durante la escena. Sin fundido ni corte.
func _land() -> void:
	if phase != "prologo" or _crash_t >= 0.0:
		return
	end_guided()
	clear_guided_props()
	hud.objective = ""
	# el mundo del vuelo guiado está muy a la derecha: se recoloca todo para que
	# el contacto ocurra en TOUCH_X (coordenadas del desierto) sin que se note
	var avg_v: float = (950.0 + 760.0) * 0.5
	_shift_world((TOUCH_X - avg_v * CRASH_DESCENT - 40.0) - hal.wx)
	bounds = Vector2(-INF, INF)
	hal.state = "cutscene"
	hal.vx = 0.0
	hal.valt = 0.0
	_crash_alt0 = hal.alt
	_crash_t = 0.0
	_crash_stage = 0
	_input_lock = 99.0
	jet.trouble = 1.0
	Sfx.play("alarm", -4.0)
	shake(6.0)
	say("HAL", "¡Mayday, mayday! Prototipo 7, tomo tierra en el lago seco.", 2.6)


## Desplaza a Hal, el caza y la cámara `dx` en x, y compensa las capas de
## parallax y el dibujo del suelo para que en pantalla no cambie nada.
func _shift_world(dx: float) -> void:
	hal.wx += dx
	hal.guided_cam_x += dx
	if jet != null and is_instance_valid(jet):
		jet.wx += dx
	cam.position.x += dx
	cam.reset_smoothing()
	for L in _bg:
		var px: Parallax2D = L
		px.scroll_offset.x += dx * px.scroll_scale.x
	_ground_shift += dx
	_floor.queue_redraw()


func _crash_process(delta: float) -> void:
	_crash_t += delta
	var t: float = _crash_t
	# el cielo se oscurece poco a poco hasta la noche
	_set_night(clampf((t - 0.8) / 5.0, 0.0, 1.0))
	match _crash_stage:
		0:
			# descenso con el morro bajo y humo; jet sigue a Hal (piloto)
			var k: float = clampf(t / CRASH_DESCENT, 0.0, 1.0)
			hal.wx += lerpf(950.0, 760.0, k) * delta
			hal.wz = lerpf(hal.wz, 60.0, clampf(delta * 2.0, 0.0, 1.0))
			var a: float = lerpf(_crash_alt0, -62.0, k * k)
			hal.valt = (a - hal.alt) / maxf(delta, 0.001)
			hal.alt = a
			if randf() < delta * 6.0:
				burst("spark", jet.wx - 220.0, jet.wz, jet.alt + 10.0, Color(1.0, 0.75, 0.3), 0.6)
			if k >= 1.0:
				_crash_touchdown()
		1:
			# derrape: frena justo hasta JET_REST_X, con botes cada vez menores
			var st: float = t - CRASH_DESCENT
			_crash_v = maxf(0.0, _crash_v - _crash_decel * delta)
			jet.wx = minf(JET_REST_X, jet.wx + _crash_v * delta)
			jet.wz = 60.0
			jet.alt = absf(sin(st * 8.0)) * 34.0 * exp(-st * 2.6)
			hal.wx = jet.wx - 40.0
			_dust_t -= delta
			if _dust_t <= 0.0 and _crash_v > 60.0:
				_dust_t = 0.07
				burst("boom", jet.wx - 40.0 + randf_range(-30, 30), jet.wz, 6.0, Color(0.55, 0.45, 0.4), 0.45)
				if randf() < 0.5:
					burst("spark", jet.wx + 120.0, jet.wz, 4.0, Color(1.0, 0.8, 0.4), 0.5)
			if _crash_v <= 0.0 or jet.wx >= JET_REST_X:
				jet.wx = JET_REST_X
				jet.alt = 0.0
				_crash_stage = 2
				_crash_stop_t = t
				jet.trouble = 0.5
				shake(4.0)
				Sfx.play("block", -6.0, 0.0, 0.6)
		2:
			var st2: float = t - _crash_stop_t
			if st2 > 0.9 and jet.canopy_open <= 0.0:
				jet.canopy_open = 0.01
				create_tween().tween_property(jet, "canopy_open", 1.0, 0.9).set_trans(Tween.TRANS_SINE)
				# se quita el casco mientras se abre la cabina
				var tc := create_tween()
				tc.tween_interval(0.4)
				tc.tween_callback(jet.piloto.set_pose.bind(HELMET_HANDS, 12.0))
				tc.tween_interval(0.32)
				tc.tween_callback(func() -> void:
					jet.piloto.casco = false
					jet.piloto.set_pose(Jet.SEATED, 12.0))
				Sfx.play("whoosh", -10.0, 0.0, 0.7)
			if st2 > 2.0:
				_crash_hal_out()
		3:
			var st3: float = t - _crash_stop_t
			if hal.alt <= 0.0 and hal.state == "cutscene":
				hal.state = "free"
				hal.auto_x = 420.0
			if (hal.state == "free" and hal.auto_x == INF) or st3 > 6.5:
				_crash_t = -1.0
				_from_crash = true
				_start_phase("desierto")


func _crash_touchdown() -> void:
	_crash_stage = 1
	jet.pilot = null
	jet.seated = true   # sigue dentro hasta que baja
	jet.alt = 0.0
	jet.wz = 60.0
	_crash_v = 760.0
	var dist: float = maxf(200.0, JET_REST_X - jet.wx)
	_crash_decel = _crash_v * _crash_v / (2.0 * dist)
	shake(18.0)
	Sfx.play("explode", -2.0, 0.0, 0.7)
	burst("boom", jet.wx, jet.wz, 10.0, Color(0.6, 0.48, 0.4), 1.4)
	burst("spark", jet.wx - 60.0, jet.wz, 20.0, Color(1.0, 0.8, 0.4), 1.2)
	hal.alt = 0.0
	hal.valt = 0.0


func _crash_hal_out() -> void:
	_crash_stage = 3
	hal.in_jet = false
	hal.rig.visible = true
	hal.draw_shadow = true
	hal.set_suited(false)
	hal.facing = 1
	jet.seated = false
	hal.wz = jet.wz + BOARD_DZ
	_board_from = Hal.POSES["hover"]
	_board_sit(1.0)
	hal.rig.snap_pose()
	# se levanta en la cabina (el fuselaje le tapa las piernas) y salta por el borde; la
	# cámara pasa a los límites del desierto
	var tw := create_tween()
	tw.tween_method(func(k: float) -> void: _board_sit(1.0 - k), 0.0, 1.0, 0.45).set_trans(Tween.TRANS_SINE)
	tw.tween_callback(func() -> void:
		jet.layer_z = int(jet.wz) + 4
		hal.rig.set_pose(Hal.POSES["hover"], 12.0))
	tw.tween_property(hal, "wx", jet.wx + 230.0, 0.45)
	tw.parallel().tween_property(hal, "wz", 150.0, 0.45)
	tw.parallel().tween_property(hal, "alt", 0.0, 0.45).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN)
	tw.tween_callback(func() -> void: Sfx.play("stomp", -10.0))
	bounds = Vector2(0, 3500)


## Paso gradual de atardecer (0) a noche (1): cielo, mesetas y suelo.
func _set_night(k: float) -> void:
	_night_k = k
	set_bg_visible(BG_NIGHT, k > 0.0)
	tint_bg(BG_NIGHT, Color(1, 1, 1, k))
	tint_bg(BG_FAR, Color(0.95, 0.82, 0.86).lerp(NIGHT, k))
	tint_bg(BG_NEAR, Color(0.9, 0.78, 0.78).lerp(NIGHT.darkened(0.25), k))
	RenderingServer.set_default_clear_color(Color(0.08, 0.06, 0.1).lerp(Color(0.02, 0.02, 0.05), k))
	_floor.queue_redraw()


# ---------------------------------------------------------------- 2. desierto

func _phase_desierto() -> void:
	end_guided()
	clear_guided_props()
	clear_enemies()
	_clear_desert_props()
	if _streak != null:
		_streak.set("t", -1.0)
		_streak.queue_redraw()
	_bg_state("night")
	hal.in_jet = false
	hal.rig.visible = true
	hal.draw_shadow = true
	hal.set_suited(false)
	bounds = Vector2(0, 3500)
	hal.wx = 420.0
	hal.wz = 150.0
	hal.alt = 0.0
	hal.vx = 0.0
	hal.valt = 0.0
	hal.facing = 1
	_checkpoint_x = 420.0
	if _from_crash:
		# viene de la caída a la vista: la cámara ya está ahí, sin saltos
		_from_crash = false
		_input_lock = 0.0
	else:
		cam.position.x = 960.0
	if jet != null and is_instance_valid(jet):
		jet.pilot = null
		jet.seated = false
		jet.layer_z = 64   # aparcado: Hal, más cerca, pasa por delante
		jet.wx = 160.0
		jet.wz = 60.0
		jet.alt = 0.0
		jet.trouble = 0.35
		jet.canopy_open = 1.0
	# rastro del impacto
	pois_total = 3
	pois_found = 0
	add_poi("rastro", 1000.0, 170.0, "Investigar el rastro").set_meta("look", "trail")
	add_poi("metal", 1900.0, 90.0, "Examinar el fragmento").set_meta("look", "metal")
	add_poi("brillo", 2700.0, 210.0, "Acercarse al brillo").set_meta("look", "glow")
	for i in 7:
		var d := add_prop("debris", 2200.0 + i * 190.0 + randf_range(-40, 40), randf_range(20, 240), 0.0)
		d.z_index = int(d.wz) + 5
	wreck = add_prop("wreck", WRECK_X, 10.0, 0.0)
	wreck.z_index = 2
	_spawn_abin()
	hud.objective = "Sigue el rastro verde hasta el lugar del impacto"
	Sfx.tema("tension", 0.3)
	cine.play([
		["wait", 0.6],
		["line", "HAL", "Aterrizaje de emergencia en un lago seco. Nada que no haya hecho antes."],
		["line", "HAL", "Esa luz cayó por allí. Y no se parecía a ningún meteorito."],
		["call", func() -> void: hud.hint("walk")],
	])


## Quita los objetos del desierto antes de volver a crearlos (reintentos y
## saltos de fase de las pruebas): así no se acumulan restos duplicados.
func _clear_desert_props() -> void:
	for c in world.get_children():
		if c is Prop and (c as Prop).kind in ["poi", "debris", "wreck"]:
			interactables.erase(c)
			c.queue_free()


func _desert_process(delta: float) -> void:
	_checkpoint_x = maxf(_checkpoint_x, minf(hal.wx, 3000.0))
	# descargas de energía que escapan de la nave: avisan antes de golpear
	if hal.wx > 2050.0 and hal.wx < 3350.0 and not cine.active:
		_discharge_t -= delta
		if _discharge_t <= 0.0:
			_discharge_t = randf_range(1.1, 1.7) - Game.diff() * 0.1
			var x: float = hal.wx + randf_range(-60.0, 220.0) * hal.facing
			var z: float = clampf(hal.wz + randf_range(-70.0, 70.0), 10.0, DEPTH - 10.0)
			strike_at(x, z, 0.95, 85.0, 9.0, Color(0.4, 1.0, 0.6))
			say_once("discharge", "HAL", "¡Eh! Esa cosa todavía suelta descargas. Mejor no quedarse quieto.", 3.0)
	if hal.wx > 3280.0 and not cine.active and phase == "desierto":
		_start_phase("abin")


func on_interact(id: String, p: Prop) -> void:
	if id == "embarque":
		_board_poi = null
		_intro_board()
		return
	pois_found += 1
	add_score("explore", 300)
	burst("ring", p.wx, p.wz, 0.0, Color(0.5, 1.0, 0.7), 0.6)
	match id:
		"rastro":
			say("HAL", "Arena fundida, como cristal. Lo que cayó aquí ardía... y era verde.", 3.4)
		"metal":
			say("HAL", "Esto no viene de ningún avión que conozca. Y está caliente.", 3.2)
		"brillo":
			say("HAL", "La luz late. Como si algo ahí delante siguiera vivo.", 3.0)


func _spawn_abin() -> void:
	if abin != null and is_instance_valid(abin):
		return
	abin = Actor.new()
	abin.level = self
	abin.wx = ABIN_X
	abin.wz = 40.0
	abin.shadow_r = 70.0
	world.add_child(abin)
	abin_rig = AbinRig.new()
	abin_rig.size_mul = 1.12
	abin_rig.facing = -1
	abin.add_child(abin_rig)
	# sentado contra el casco, con las piernas extendidas
	abin_rig.set_pose(AbinRig.POSES["sentado"], 100.0)
	abin_rig.snap_pose()
	abin.sync_pos()


# ---------------------------------------------------------------- 3. Abin Sur

func _phase_abin() -> void:
	hud.objective = ""
	bounds = Vector2(0, 3500)
	# plano medio al llegar, primer plano para la pregunta y plano íntimo para
	# la muerte: la cámara se acerca a los dos y el ritmo se frena
	# Hal se acerca por la misma franja de profundidad que Abin (que está
	# sentado contra el casco en wz 40): así quedan a la misma altura en plano
	var tz := _tween_escena()
	tz.tween_property(hal, "wz", ABIN_WZ_HAL, 1.2).set_trans(Tween.TRANS_SINE)
	cine.play([
		["walk", 3440.0],
		["cam", 3560.0, 560.0, 1.12, 2.0],
		["line", "HAL", "Dios mío... ¿Hola? ¿Me oye?"],
		["line", "ABIN SUR", "No temas... No tenemos mucho tiempo."],
		["line", "ABIN SUR", "Me llamo Abin Sur. Soy un Green Lantern. Protejo el Sector 2814... y tu mundo forma parte de él."],
		["line", "HAL", "¿Green... Lantern? Escuche, voy a buscar ayuda."],
		["line", "ABIN SUR", "No hay ayuda para mí. Me tendieron una emboscada en el espacio. He llegado hasta aquí... y no más lejos."],
		["call", func() -> void: _abin_offers_ring()],
		["line", "ABIN SUR", "Mi anillo buscaba a alguien capaz de superar un gran miedo. Te ha encontrado a ti, Hal Jordan."],
		["line", "HAL", "¿Cómo sabe mi nombre?"],
		# la pregunta: primer plano, silencio y el anillo late
		["call", func() -> void: _close_moment(true)],
		["cam", 3590.0, 600.0, 1.5, 1.4],
		["wait", 1.0],
		["line", "ABIN SUR", "Hal Jordan... ¿tienes miedo?", 3.2],
		["call", func() -> void: _ring_pulse()],
		["wait", 1.4],
		["line", "HAL", "...No. No tengo miedo.", 2.6],
		["wait", 0.9],
		["line", "ABIN SUR", "Todos lo tenemos. El anillo no elige a quien no siente miedo... sino a quien es capaz de superarlo."],
		["line", "ABIN SUR", "Él te guiará... y te llevará a Oa."],
		# la despedida: Hal se arrodilla junto a él, plano muy cerrado
		["call", func() -> void: _hal_kneels()],
		["cam", 3600.0, 630.0, 1.75, 1.0],
		["wait", 1.2],
		["line", "ABIN SUR", "Es... un gran honor...", 3.6],
		["call", func() -> void: _abin_dies()],
		["wait", 2.6],
		["line", "HAL", "Eh... eh. Aguante...", 2.8],
		["wait", 1.6],
		["call", func() -> void: _close_moment(false)],
		# el anillo elige: se suelta de la mano de Abin y busca a Hal, que no
		# entiende qué pasa e intenta apartarse
		["call", func() -> void: _ring_rises()],
		["cam", 3520.0, 540.0, 1.25, 1.2],
		["wait", 1.6],
		["line", "HAL", "¿Qué...? ¿Qué es esto?", 2.2],
		["call", func() -> void: _hal_backs_off()],
		["cam", 3420.0, 520.0, 1.15, 1.4],
		["wait", 1.0],
		["line", "HAL", "¡Eh, eh! ¡Quieto! ¡Apártate de mí!", 2.4],
		["call", func() -> void: _ring_follows()],
		["wait", 1.3],
		["line", "ANILLO", "Hal Jordan. Tienes la capacidad de superar un gran miedo. Eres digno."],
		["call", func() -> void: _ring_to_hal()],
		["wait", 1.0],
		["line", "ANILLO", "Abin Sur ha caído. Portador designado: Hal Jordan. Sector 2814. Iniciando la transformación."],
		["call", func() -> void: _ring_activation()],
		["wait", 1.2],
		["line", "HAL", "¿Transformación? Un momento... yo no he aceptado nada."],
		["line", "ANILLO", "Dices que no tienes miedo. Antes, el anillo debe comprobarlo. Comienza la prueba."],
		["call", func() -> void: _hal_stands()],
		["cam_free"],
	], func() -> void: _start_phase("prueba"))


## Abin tiende la mano con el anillo hacia Hal.
func _abin_offers_ring() -> void:
	if abin_rig == null:
		return
	abin_rig.set_pose(AbinRig.POSES["ofrece"], 3.0)


## Momento íntimo: baja la música y se oscurece un poco el fondo.
func _close_moment(on: bool) -> void:
	if on:
		Sfx.music("", 1.6)
		tint_bg(BG_FAR, NIGHT.darkened(0.35))
		tint_bg(BG_NEAR, NIGHT.darkened(0.5))
	else:
		tint_bg(BG_FAR, NIGHT)
		tint_bg(BG_NEAR, NIGHT.darkened(0.25))
		Sfx.tema("tension", 0.2, 2.5)


func _ring_pulse() -> void:
	burst("ring", ABIN_X - 40.0, 40.0, 90.0, Color(0.5, 1.0, 0.65), 0.8)
	Sfx.play("ring", -10.0, 0.0, 0.7)


func _hal_kneels() -> void:
	hal.state = "cutscene"
	hal.facing = 1
	var tw := _tween_escena()
	tw.tween_property(hal, "wx", ABIN_X - 150.0, 0.8).set_trans(Tween.TRANS_SINE)
	tw.parallel().tween_property(hal, "wz", ABIN_WZ_HAL, 0.8)
	hal.rig.set_pose(Hal.POSES["kneel"], 3.0)


func _hal_stands() -> void:
	hal.state = "free"
	hal.rig.set_pose(Hal.POSES["idle"], 6.0)


var _float_ring: Actor = null


## El anillo sale de la mano de Abin Sur y queda flotando, latiendo.
func _ring_rises() -> void:
	_free_float_ring()
	if abin_rig != null:
		abin_rig.wears_ring = false
	_float_ring = FloatRing.new()
	_float_ring.level = self
	_float_ring.wx = ABIN_X - 55.0
	_float_ring.wz = 42.0
	_float_ring.alt = 60.0
	world.add_child(_float_ring)
	_float_ring.sync_pos()
	var tw := _tween_escena()
	tw.tween_property(_float_ring, "alt", 170.0, 1.4).set_trans(Tween.TRANS_SINE)
	tw.parallel().tween_property(_float_ring, "wx", ABIN_X - 120.0, 1.4).set_trans(Tween.TRANS_SINE)
	Sfx.play("ring", -6.0, 0.0, 0.8)


## Hal se levanta y retrocede con el brazo delante; el anillo lo sigue.
func _hal_backs_off() -> void:
	hal.state = "cutscene"
	hal.facing = 1
	hal.rig.set_pose(Hal.POSES["block"], 8.0)
	var tw := _tween_escena()
	tw.tween_property(hal, "wx", ABIN_X - 420.0, 0.9).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.parallel().tween_property(hal, "wz", ABIN_WZ_HAL + 24.0, 0.9)
	if _float_ring != null and is_instance_valid(_float_ring):
		var tr := _tween_escena()
		tr.tween_interval(0.3)
		tr.tween_property(_float_ring, "wx", ABIN_X - 300.0, 1.0).set_trans(Tween.TRANS_SINE)
		tr.parallel().tween_property(_float_ring, "wz", ABIN_WZ_HAL + 24.0, 1.0)
		tr.parallel().tween_property(_float_ring, "alt", 150.0, 1.0)


## El anillo lo alcanza y se coloca a la altura de su mano.
func _ring_follows() -> void:
	if _float_ring == null or not is_instance_valid(_float_ring):
		return
	var tw := _tween_escena()
	tw.tween_property(_float_ring, "wx", hal.wx + 34.0, 1.0).set_trans(Tween.TRANS_SINE)
	tw.parallel().tween_property(_float_ring, "wz", hal.wz, 1.0)
	tw.parallel().tween_property(_float_ring, "alt", 98.0, 1.0)
	Sfx.play("ring", -8.0, 0.0, 1.1)


func _free_float_ring() -> void:
	if _float_ring != null and is_instance_valid(_float_ring):
		_float_ring.queue_free()
	_float_ring = null


## Activación del anillo: la energía recorre a Hal un instante (el traje
## empieza a formarse y se completa con el juramento).
func _ring_activation() -> void:
	hal.rig.ring_glow = 1.0
	burst("ring", hal.wx, hal.wz, 100.0, Color(0.5, 1.0, 0.65), 1.6)
	burst("spark", hal.wx, hal.wz, 110.0, Color(0.6, 1.0, 0.7), 1.0)
	Sfx.play("construct", -3.0, 0.0, 0.7)
	shake(4.0)


func _ring_to_hal() -> void:
	_free_float_ring()
	hal.has_ring = true
	hal.rig.wears_ring = true
	hal.rig.ring_glow = 1.0
	hal.will = hal.max_will
	burst("ring", hal.wx, hal.wz, 90.0, Color(0.5, 1.0, 0.65), 1.4)
	burst("spark", ABIN_X, 40.0, 80.0, Color(0.5, 1.0, 0.65), 1.2)
	Sfx.play("construct", -2.0, 0.0, 0.8)


func _abin_dies() -> void:
	if abin_rig == null:
		return
	var tw := _tween_escena()
	tw.tween_property(abin_rig, "life", 0.0, 1.6)
	abin_rig.set_pose(AbinRig.POSES["muere"], 2.0)
	add_score("objectives", 500)


# ---------------------------------------------------------------- 4. la prueba del anillo

func _phase_prueba() -> void:
	bounds = ARENA
	hal.max_alt = 520.0
	_bg_state("night")
	tint_bg(BG_FAR, NIGHT.lerp(Color(1.0, 0.6, 0.3), 0.15))
	if abin_rig != null:
		abin_rig.life = 0.0
		abin_rig.wears_ring = false
	test_step = 0
	_next_test_step()


func _test_waves(step: int) -> Array:
	match step:
		1:
			return [[["shade", ARENA.x + 1100, 80], ["shade", ARENA.x + 1250, 200], ["shade", ARENA.x + 200, 150]]]
		2:
			return [[["shade_brute", ARENA.x + 1200, 130], ["shade", ARENA.x + 1000, 40], ["shade", ARENA.x + 250, 220]]]
		3:
			var w: Array = [["shade_caster", ARENA.x + 1300, 60], ["shade_caster", ARENA.x + 1350, 220], ["shade", ARENA.x + 900, 130]]
			if Game.diff() >= 2:
				w.append(["shade_caster", ARENA.x + 150, 120])
			return [w]
		4:
			return [[["shade_caster", ARENA.x + 1400, 40], ["shade_brute", ARENA.x + 1100, 160], ["shade", ARENA.x + 200, 80], ["shade", ARENA.x + 1500, 230]]]
	return []


## La prueba avanza paso a paso: cada paso desbloquea una capacidad del anillo
## y la pone a prueba contra una nueva forma del miedo.
func _next_test_step() -> void:
	if test_step > 0:
		add_score("objectives", 300)
	test_step += 1
	_checkpoint_x = clampf(hal.wx, ARENA.x + 150.0, ARENA.y - 150.0)
	waves = _test_waves(test_step)
	wave_i = 0
	phase_t = 0.0
	match test_step:
		1:
			hal.unlock(0)
			hal.set_construct(0)
			hal.construct = 0
			hud.objective = "La prueba del anillo: enfréntate a tus miedos"
			Sfx.music("musica_combate")
			cine.play([
				["line", "ANILLO", "Construcción disponible: PUÑO. El anillo da forma a tu voluntad."],
				["call", func() -> void: hud.hint("fist")],
			], Callable(), false)
		2:
			cine.play([
				["line", "HAL", "Esa es más grande. Y no parece que vaya a apartarse."],
				["line", "ANILLO", "Golpe pesado con el PUÑO: MARTILLO. Rompe su guardia."],
				["call", func() -> void: hud.hint("heavy")],
			], Callable(), false)
		3:
			hal.unlock(2)
			cine.play([
				["line", "ANILLO", "Construcción disponible: ESCUDO. Bloquea... y devuelve lo que te lanzan."],
				["call", func() -> void:
					hud.hint("shield")
					hud.say("ANILLO", hud.switch_text() + ".", 3.2)],
			], Callable(), false)
		4:
			hal.can_fly = true
			cine.play([
				["line", "ANILLO", "El anillo te sostiene. Vuela."],
				["line", "HAL", "¿Volar? ¿Así, sin más? ...Vale. Vale. Puedo con esto."],
				["call", func() -> void: hud.hint("fly")],
			], Callable(), false)
		5:
			_start_phase("jefe")


func _on_wave_spawned(_n: int) -> void:
	pass


func _on_enemy_spawned(en: Enemy) -> void:
	burst("ring", en.wx, en.wz, 0.0, Color(1.0, 0.6, 0.2), 0.7)
	en.rig.holo = 1.0


# ---------------------------------------------------------------- 5. la Gran Sombra

func _phase_jefe() -> void:
	bounds = ARENA
	hal.max_alt = 620.0
	_summoned = false
	_boss_down = false
	clear_enemies()
	var b := Enemy.new()
	b.kind = "shade_boss"
	b.level = self
	b.wx = ARENA.y - 300.0
	b.wz = 130.0
	world.add_child(b)
	enemies.append(b)
	boss = b
	hud.boss = b
	hud.boss_name = "GRAN SOMBRA"
	hud.objective = ""
	_on_enemy_spawned(b)
	Sfx.tema("crisis", 0.9)
	cine.play([
		["cam", ARENA.y - 600.0, 470.0, 0.85, 2.0],
		["wait", 0.8],
		["line", "HAL", "Así que esto es lo que llevo dentro..."],
		["line", "ANILLO", "El miedo no se destruye, Hal Jordan. Se supera."],
		["cam_free"],
	], func() -> void: hud.hint("heavy"))


func on_boss_hit(e: Enemy) -> void:
	if _summoned or e.hp > e.max_hp * 0.5:
		return
	_summoned = true
	say("ANILLO", "El miedo se multiplica cuando dudas. No dudes.", 3.0)
	spawn_wave([["shade", ARENA.x + 200, 80], ["shade_caster", ARENA.x + 120, 220]])


func on_enemy_down(e: Node, surrendered: bool) -> void:
	super.on_enemy_down(e, surrendered)
	if e == boss:
		add_score("objectives", 1500)
		lock_input(1.5)
		_boss_down = true
		phase_t = 0.0
		shake(14.0)
		Game.flash_fade(0.6)
		# el resto de sombras se desvanece con la grande
		for o in enemies.duplicate():
			if is_instance_valid(o) and o != e and not o.dead:
				o._die({"dir": 1})
		# y lo que ya habían lanzado se apaga en el aire
		for pr in projectiles.duplicate():
			if is_instance_valid(pr) and (pr as Projectile).team != 0:
				burst("spark", pr.wx, pr.wz, pr.alt, Color(1.0, 0.7, 0.3), 0.5)
				pr.queue_free()


# ---------------------------------------------------------------- 6. el juramento

func _phase_juramento() -> void:
	clear_enemies()
	hud.objective = ""
	Sfx.tema("cierre", 1.0)
	var hy: float = Actor.FLOOR_Y + hal.wz
	# primer plano de Hal y, mientras se forma el traje, la cámara se aleja
	# despacio hasta enseñarlo entero flotando sobre el desierto
	cine.play([
		["wait", 0.8],
		["cam", hal.wx + 40.0, hy - 120.0, 1.55, 2.0],
		["line", "ANILLO", "Prueba superada. Has vencido un gran miedo, Hal Jordan."],
		["line", "ANILLO", "Eres digno. La transformación debe completarse. Pronuncia el juramento."],
		["call", func() -> void: _transform(0)],
		["cam", hal.wx + 40.0, hy - 300.0, 0.82, 0.32],
		["line", "HAL", "En el día más brillante, en la noche más oscura,", 3.4],
		["call", func() -> void: _transform(1)],
		["line", "HAL", "ningún mal escapará de mi vista.", 3.0],
		["call", func() -> void: _transform(2)],
		["line", "HAL", "Que aquellos que adoran el poder del mal, teman mi poder:", 3.8],
		["call", func() -> void: _transform(3)],
		["line", "HAL", "¡la luz de Green Lantern!", 3.2],
		["wait", 0.8],
		["line", "HAL", "...Vale. Esto sí que no lo vi venir."],
		["line", "ANILLO", "Manipulación básica de energía: PROPULSOR. Vuelo libre autorizado."],
		["line", "ANILLO", "El resto de construcciones llegará con tu entrenamiento en Oa."],
		["cam_free"],
	], func() -> void: _start_phase("vuelo"))


var _suit_tw: Tween = null


## Transformación por etapas mientras Hal pronuncia el juramento: la luz
## construye el traje desde la mano del anillo (guante, brazos, pecho,
## piernas) y el antifaz cierra la última frase.
func _transform(step: int) -> void:
	var goals: Array = [0.2, 0.5, 0.78, 1.0]
	if step == 0:
		hal.can_fly = true
		hal.valt = 0.0
		hal.state = "cutscene"
		hal.set_suited(true)
		hal.rig.suit_k = 0.0
		Sfx.play("construct", -4.0, 0.0, 0.7)
		hal.rig.root_rot = 0.0
		hal.rig.set_pose(Hal.POSES["hover"], 4.0)
	if _suit_tw != null and _suit_tw.is_valid():
		_suit_tw.kill()
	_suit_tw = create_tween()
	_suit_tw.tween_property(hal.rig, "suit_k", float(goals[step]), 2.6 if step < 3 else 1.6).set_trans(Tween.TRANS_SINE)
	hal.rig.ring_glow = 1.0
	_tween_escena().tween_property(hal, "alt", 40.0 + step * 60.0, 1.4).set_trans(Tween.TRANS_SINE)
	burst("ring", hal.wx, hal.wz, 60.0 + step * 50.0, Color(0.5, 1.0, 0.65), 1.2 + step * 0.4)
	burst("spark", hal.wx, hal.wz, 100.0 + step * 50.0, Color(0.6, 1.0, 0.7), 0.8)
	shake(3.0 + step * 2.0)
	match step:
		2:
			Sfx.play("blast", -4.0, 0.0, 0.8)
		3:
			# última frase: el puño del anillo en alto
			hal.rig.set_pose(Hal.POSES["raise"], 6.0)
			Game.flash_fade(0.5)
			burst("boom", hal.wx, hal.wz, 200.0, Color(0.6, 1.0, 0.75), 2.2)
			Sfx.play("ring", -2.0, 0.0, 0.6)


func _finish_suit() -> void:
	if _suit_tw != null and _suit_tw.is_valid():
		_suit_tw.kill()
	hal.rig.suit_k = 1.0
	if hal.state == "cutscene":
		hal.state = "free"


# ---------------------------------------------------------------- 7. primer vuelo

func _phase_vuelo() -> void:
	_finish_suit()
	hal.unlock(5)
	hal.can_fly = true
	hal.max_alt = 700.0
	hal.heal_full()
	bounds = Vector2(ARENA.x, 9200)
	hud.objective = "Primer vuelo: atraviesa los anillos de luz"
	_gates.clear()
	var spots: Array = [[5000, 380], [5600, 560], [6250, 300], [7050, 520], [7800, 420], [8500, 600]]
	for s in spots:
		var g := add_prop("ring", float(s[0]), 130.0, float(s[1]))
		g.z_index = 0
		_gates.append(g)
		rings_total += 1
	# rocas que cortan el paso del cañón: solo ceden al martillo o al propulsor
	var b1 := add_prop("boulder", 6650.0, 130.0, 0.0)
	b1.hp = 40.0
	var b2 := add_prop("boulder", 8000.0, 130.0, 0.0)
	b2.hp = 40.0
	Sfx.tema("entrenamiento", 1.0)
	hud.hint("fly")
	say("HAL", "Veamos de qué eres capaz.", 2.2)


func _flight_process() -> void:
	for g in _gates:
		if not is_instance_valid(g) or g.taken:
			continue
		var pr: Prop = g
		if absf(hal.wx - pr.wx) < 70.0 and ring_aligned(pr):
			pr.taken = true
			pr.set_meta("tt", pr.t)
			rings_taken += 1
			add_score("flight", 200)
			Sfx.play("ring", -4.0)
	if hal.wx > 9000.0 and not cine.active:
		cambio_con_fundido(_start_phase.bind("ascenso"))


func on_boulder_bounce() -> void:
	say_once("boulder", "ANILLO", "Roca maciza. Golpe pesado: MARTILLO, o embiste con el PROPULSOR.", 3.2)
	hud.hint("jetpack")


func on_boulder_broken(_b: Prop) -> void:
	add_score("constructs", 200)
	say_once("boulder_ok", "HAL", "¡Ja! Podría acostumbrarme a esto.", 2.2)


# ---------------------------------------------------------------- 8. ascenso

func _phase_ascenso() -> void:
	clear_enemies()
	clear_guided_props()
	for g in _gates:
		if is_instance_valid(g):
			g.queue_free()
	_gates.clear()
	guided_speed = 1150.0
	ring_scale = 1.0
	var events: Array = []
	var ev := func(t: float, f: Callable) -> void: events.append([t, f])
	ev.call(0.5, func() -> void: say("ANILLO", "Rumbo fijado: Oa.", 2.2))
	ev.call(3.0, func() -> void: say("HAL", "¿Oa? ¿Y eso dónde queda?", 2.2))
	ev.call(5.6, func() -> void: say("ANILLO", "Lejos. Mantén la voluntad firme.", 2.4))
	# un aro cada 2 s (unos 2300 px entre aros): como mucho dos en pantalla,
	# con alturas que suben y bajan en escalera
	var asc_alts: Array = [420.0, 600.0, 300.0, 520.0, 220.0, 460.0]
	for i in asc_alts.size():
		var a: float = asc_alts[i]
		ev.call(1.6 + i * 2.0, spawn_ring.bind(a))
	ev.call(12.0, func() -> void: say("HAL", "Ahí abajo está todo lo que conozco...", 2.6))
	ev.call(15.0, func() -> void: say("HAL", "...y yo me voy a ver lo que hay ahí fuera.", 2.6))
	ev.call(19.0, func() -> void: _end_chapter())
	begin_guided(20000.0, events, 420.0)
	hal.in_jet = false
	hud.objective = "Rumbo a Oa"
	hud.hint("guided")
	set_bg_visible(BG_SPACE, true)
	set_bg_visible(BG_EARTH, true)
	tint_bg(BG_SPACE, Color(1, 1, 1, 0))
	tint_bg(BG_EARTH, Color(1, 1, 1, 0))


## Durante el ascenso el cielo nocturno da paso al espacio y aparece la Tierra.
func _ascent_sky() -> void:
	var k: float = clampf(phase_t / 16.0, 0.0, 1.0)
	_hundir_desierto(130.0 + phase_t * 110.0)
	tint_bg(BG_NIGHT, Color(1, 1, 1, 1.0 - k))
	tint_bg(BG_FAR, Color(NIGHT, clampf(1.0 - k * 2.5, 0.0, 1.0)))
	tint_bg(BG_NEAR, Color(NIGHT.darkened(0.25), clampf(1.0 - k * 3.0, 0.0, 1.0)))
	tint_bg(BG_SPACE, Color(1, 1, 1, k))
	tint_bg(BG_EARTH, Color(1, 1, 1, clampf((k - 0.15) * 2.0, 0.0, 1.0)))
	# la Tierra queda atrás: Hal vuela hacia la derecha, así que la Tierra está
	# a la izquierda y abajo, y se hunde y se hace pequeña mientras se aleja
	if _bg.size() > BG_EARTH:
		var spr: Sprite2D = (_bg[BG_EARTH] as Node).get_child(0)
		var e: float = clampf(phase_t / 20.0, 0.0, 1.0)
		var sc: float = lerpf(1.7, 1.05, e)
		spr.scale = Vector2(sc, sc)
		spr.position = Vector2(lerpf(80.0, -300.0, e), lerpf(660.0, 840.0, e))


func _end_chapter() -> void:
	if finished:
		return
	lock_input(99.0)
	add_score("objectives", 800)
	Game.progress["cap1_done"] = true
	var seen: Array = Game.progress.get("seen_files", [])
	if not seen.has("abin_sur"):
		seen.append("abin_sur")
	Game.progress["seen_files"] = seen
	Game.save_game()
	_end_card = CanvasLayer.new()
	_end_card.layer = 40
	add_child(_end_card)
	var root := Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_end_card.add_child(root)
	var dim := ColorRect.new()
	dim.color = Color(0.0, 0.02, 0.01, 0.0)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.add_child(dim)
	var v := VBoxContainer.new()
	v.set_anchors_preset(Control.PRESET_CENTER)
	v.position = Vector2(-500, -90)
	v.custom_minimum_size = Vector2(1000, 0)
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	root.add_child(v)
	var t1 := UI.label("FIN DEL CAPÍTULO 1", 64, UI.GREEN)
	t1.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(t1)
	var t2 := UI.label("EL ÚLTIMO VUELO  ·  Rumbo a Oa", 30, Color(0.85, 1.0, 0.9))
	t2.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(t2)
	v.modulate.a = 0.0
	var tw := create_tween()
	tw.tween_property(dim, "color:a", 0.85, 1.2)
	tw.parallel().tween_property(v, "modulate:a", 1.0, 1.4)
	tw.tween_interval(2.8)
	tw.tween_property(v, "modulate:a", 0.0, 0.6)
	tw.tween_callback(func() -> void:
		_end_card.queue_free()
		finish())


# ---------------------------------------------------------------- derrota y reintentos

func retry_phase() -> void:
	super.retry_phase()
	match phase:
		"prologo":
			# caído en el cañón: vuelve al inicio del descenso, sin repetir el
			# vuelo de pruebas ni los diálogos (las balizas cuentan igual)
			var ck: bool = _canyon_ck
			var rt: int = rings_total
			var rk: int = rings_taken
			_start_phase("prologo")
			if ck:
				_canyon_ck = true
				clear_guided_props()
				rings_total = rt
				rings_taken = rk
				phase_t = CANYON_T - 0.6
				while _guided_i < _guided_events.size() and float(_guided_events[_guided_i][0]) < CANYON_T - 0.01:
					_guided_i += 1
		"desierto":
			hal.wx = _checkpoint_x
			hal.wz = 150.0
			hal.alt = 0.0
		"prueba":
			clear_enemies()
			hal.wx = _checkpoint_x
			hal.alt = 0.0
			waves = _test_waves(test_step)
			wave_i = 0
			phase_t = 0.0
		"jefe":
			hal.wx = ARENA.x + 300.0
			hal.alt = 0.0
			_phase_jefe()
		"vuelo":
			hal.wx = maxf(ARENA.x + 200.0, hal.wx - 300.0)
		"ascenso":
			_phase_ascenso()


## Pruebas automáticas: salta directamente a una fase.
func debug_phase(p: String) -> void:
	# introducción (ejecutor): caminar hasta la escalerilla y subir
	if p == "ir_caza":
		if _board_poi != null and is_instance_valid(_board_poi):
			hal.auto_x = _board_poi.wx - 20.0
		return
	if p == "embarcar":
		try_interact()
		return
	if p == "aterrizar":
		_land()
		return
	if cine.active:
		cine.skip()
	match p:
		"desierto", "abin":
			_start_phase("desierto")
			if p == "abin":
				cine.skip()
				hal.wx = 3300.0
		"prueba", "jefe", "juramento":
			_start_phase("desierto")
			if cine.active:
				cine.skip()
			_ring_to_hal()
			_abin_dies()
			hal.wx = ARENA.x + 400.0
			if p == "prueba":
				_start_phase("prueba")
			else:
				hal.unlock(0)
				hal.unlock(2)
				hal.can_fly = true
				_start_phase(p)
		"vuelo", "ascenso":
			_start_phase("desierto")
			if cine.active:
				cine.skip()
			_ring_to_hal()
			hal.unlock(0)
			hal.unlock(2)
			hal.set_suited(true)
			if p == "ascenso":
				# lo que en partida concede el primer vuelo
				hal.unlock(5)
				hal.can_fly = true
				hal.max_alt = 700.0
			hal.wx = ARENA.y - 200.0
			_start_phase(p)
		_:
			_start_phase(p)


# ---------------------------------------------------------------- evaluación

func evaluation() -> Dictionary:
	var st: Dictionary = hal.stats
	var used: int = (st["constructs"] as Dictionary).size()
	var e := {}
	e["Combate"] = float(score["combat"]) / 3000.0 - float(st["dmg_taken"]) / 500.0
	e["Construcciones"] = float(used) / 3.0 * 0.7 + float(score["constructs"]) / 2000.0
	e["Exploración"] = float(pois_found) / maxf(1.0, pois_total)
	e["Vuelo"] = float(rings_taken) / maxf(1.0, rings_total)
	e["Objetivos"] = clampf(1.0 - deaths * 0.2, 0.0, 1.0) * (1.0 if time_total < 1200.0 else 0.85)
	return e


# ---------------------------------------------------------------- estela verde

## La nave de Abin Sur cruza el cielo del atardecer y cae tras las mesetas.
class Streak extends Node2D:
	var t: float = -1.0

	func fire() -> void:
		t = 0.0
		Sfx.play("whoosh", -2.0, 0.0, 0.5)

	func _process(delta: float) -> void:
		if t < 0.0:
			return
		t += delta
		var cam := get_viewport().get_camera_2d()
		if cam != null:
			position = cam.get_screen_center_position() - get_viewport_rect().size * 0.5 / cam.zoom
		if t > 3.2:
			t = -1.0
		queue_redraw()

	func _draw() -> void:
		if t < 0.0:
			return
		var k: float = clampf(t / 1.6, 0.0, 1.0)
		# cruza en el mismo sentido que vuela Hal (izquierda → derecha) y cae
		# por delante, hacia donde está la nave estrellada
		var a := Vector2(-80, 30)
		var b := Vector2(1360, 560)
		var head: Vector2 = a.lerp(b, k)
		var tail: Vector2 = a.lerp(b, maxf(0.0, k - 0.35))
		if t < 1.6:
			draw_line(tail, head, Color(0.4, 1.0, 0.55, 0.35), 18.0, true)
			draw_line(tail, head, Color(0.8, 1.0, 0.85, 0.9), 5.0, true)
			draw_circle(head, 10.0, Color(0.9, 1.0, 0.9))
		else:
			# resplandor del impacto tras las mesetas
			var f: float = clampf(1.0 - (t - 1.6) / 1.6, 0.0, 1.0)
			RigBase.mancha(self, b + Vector2(0, 40), 170.0 * (1.0 + (1.0 - f)), Color(0.4, 1.0, 0.55, 0.45 * f))
			RigBase.mancha(self, b + Vector2(0, 40), 66.0, Color(0.8, 1.0, 0.85, 0.7 * f))


## Base de Ferris Aircraft (2007) en vectores 2D: hangares, torre de control,
## focos y manga de viento, apoyados en el borde del fondo de la plataforma.
class FerrisBase extends Node2D:
	const Y0 := Actor.FLOOR_Y
	var t: float = 0.0
	var _font: Font = load("res://fonts/Inter-Bold.otf")

	func _process(delta: float) -> void:
		t += delta
		queue_redraw()

	func _arch_hangar(x0: float, x1: float, wall: float, rise: float, col: Color) -> void:
		var pts := PackedVector2Array([Vector2(x0, Y0)])
		for i in 17:
			var k: float = float(i) / 16.0
			pts.append(Vector2(lerpf(x0, x1, k), Y0 - wall - sin(PI * k) * rise))
		pts.append(Vector2(x1, Y0))
		draw_colored_polygon(pts, col)
		# nervios de la chapa
		var x: float = x0 + 50.0
		while x < x1 - 20.0:
			var k2: float = (x - x0) / (x1 - x0)
			draw_line(Vector2(x, Y0), Vector2(x, Y0 - wall - sin(PI * k2) * rise), col.darkened(0.18), 2.0)
			x += 56.0
		draw_polyline(pts.slice(1, pts.size() - 1), col.lightened(0.25), 3.0, true)

	func _draw() -> void:
		var wall := Color("#6f6762")
		# hangar 1: puertas abiertas, un caza dentro y el rótulo de la empresa
		_arch_hangar(-200.0, 660.0, 290.0, 110.0, wall)
		draw_rect(Rect2(-10, Y0 - 245, 540, 245), Color("#17181d"))
		draw_rect(Rect2(-10, Y0 - 245, 540, 10), Color(1.0, 0.92, 0.7, 0.35))
		for lx in [60.0, 260.0, 460.0]:
			draw_colored_polygon(PackedVector2Array([Vector2(lx - 14, Y0 - 235), Vector2(lx + 14, Y0 - 235), Vector2(lx + 70, Y0), Vector2(lx - 70, Y0)]), Color(1.0, 0.9, 0.65, 0.06))
		var jp := PackedVector2Array([Vector2(420, Y0 - 70), Vector2(330, Y0 - 92), Vector2(170, Y0 - 96), Vector2(70, Y0 - 150), Vector2(50, Y0 - 150),
			Vector2(70, Y0 - 90), Vector2(60, Y0 - 66), Vector2(230, Y0 - 60)])
		draw_colored_polygon(jp, Color("#2b2e35"))
		draw_rect(Rect2(-10, Y0 - 275, 540, 8), Color("#c8792e"))
		var sign := "FERRIS AIRCRAFT"
		var sw: float = _font.get_string_size(sign, HORIZONTAL_ALIGNMENT_LEFT, -1, 44).x
		draw_string(_font, Vector2(260 - sw * 0.5, Y0 - 284), sign, HORIZONTAL_ALIGNMENT_LEFT, -1, 44, Color("#f1ece4"))
		# torre de control con la cabina acristalada encendida
		draw_rect(Rect2(770, Y0 - 360, 64, 360), Color("#5e5955"))
		for i in 6:
			draw_line(Vector2(770, Y0 - 50 - i * 52), Vector2(834, Y0 - 50 - i * 52), Color("#4c4845"), 2.0)
		draw_colored_polygon(PackedVector2Array([Vector2(720, Y0 - 360), Vector2(884, Y0 - 360), Vector2(904, Y0 - 440), Vector2(700, Y0 - 440)]), Color("#2d4354"))
		for i in 5:
			draw_rect(Rect2(716 + i * 36, Y0 - 428, 26, 52), Color(1.0, 0.82, 0.5, 0.55))
		draw_rect(Rect2(690, Y0 - 456, 224, 18), Color("#3b3836"))
		draw_line(Vector2(802, Y0 - 456), Vector2(802, Y0 - 540), Color("#3b3836"), 4.0)
		var blink: float = 1.0 if int(t * 1.6) % 2 == 0 else 0.2
		draw_circle(Vector2(802, Y0 - 544), 6.0, Color(1.0, 0.25, 0.2, blink))
		# hangar 2 de prototipos, puertas cerradas
		draw_rect(Rect2(1000, Y0 - 280, 720, 280), Color("#665f5b"))
		draw_colored_polygon(PackedVector2Array([Vector2(985, Y0 - 280), Vector2(1735, Y0 - 280), Vector2(1700, Y0 - 315), Vector2(1020, Y0 - 315)]), Color("#4d4744"))
		for i in 6:
			draw_rect(Rect2(1040 + i * 108, Y0 - 230, 100, 230), Color("#5a5450"))
			draw_line(Vector2(1090 + i * 108, Y0 - 230), Vector2(1090 + i * 108, Y0), Color("#4a4441"), 2.0)
		draw_string(_font, Vector2(1290, Y0 - 245), "HANGAR 2", HORIZONTAL_ALIGNMENT_LEFT, -1, 30, Color("#e6dfd5"))
		# hangar 3 al fondo de la pista
		_arch_hangar(2550.0, 3300.0, 250.0, 90.0, wall.darkened(0.08))
		draw_rect(Rect2(2700, Y0 - 210, 450, 210), Color("#55504c"))
		# focos de la plataforma
		for px in [920.0, 1880.0]:
			draw_line(Vector2(px, Y0), Vector2(px, Y0 - 330), Color("#3e3b39"), 5.0)
			draw_rect(Rect2(px - 26, Y0 - 346, 52, 18), Color("#2f2d2c"))
			RigBase.mancha(self, Vector2(px, Y0 - 330), 46.0, Color(1.0, 0.9, 0.65, 0.3))
			draw_rect(Rect2(px - 22, Y0 - 332, 44, 6), Color(1.0, 0.94, 0.78, 0.9))
		# manga de viento
		draw_line(Vector2(2420, Y0), Vector2(2420, Y0 - 210), Color("#8a8580"), 4.0)
		var sway: float = sin(t * 1.3) * 6.0
		for i in 4:
			var c := Color("#e2792e") if i % 2 == 0 else Color("#f1ece4")
			var x0: float = 2422 + i * 26.0
			draw_colored_polygon(PackedVector2Array([Vector2(x0, Y0 - 222 + i * 2.0), Vector2(x0 + 26, Y0 - 220 + (i + 1) * 2.0 + sway * 0.25 * i),
				Vector2(x0 + 26, Y0 - 196 - (i + 1) * 2.0 + sway * 0.25 * i), Vector2(x0, Y0 - 198 - i * 2.0)]), c)


## Personal de tierra de Ferris (sin rasgos: casco y protectores auditivos,
## de perfil). Papeles: mecánico con tablilla, señalero con varillas (marshal,
## «go» cuando da la salida) y técnico que cruza la plataforma (walker).
class Crew extends Actor:
	var role: String = "mechanic"
	var facing: int = 1
	var t: float = 0.0

	func _ready() -> void:
		shadow_r = 30.0
		z_index = clampi(int(wz) + 10, -100, 4000)

	func _process(delta: float) -> void:
		t += delta
		if role == "walker":
			# va y viene sin pasar por detrás del caza de Hal (se confundían en la cabina)
			wx += 70.0 * delta * float(facing)
			if wx > INTRO_JET_X - 380.0:
				facing = -1
			elif wx < 420.0:
				facing = 1
		sync_pos()

	func _limb(a: Vector2, b: Vector2, c: Vector2, col: Color, w: float) -> void:
		draw_line(a, b, col, w, true)
		draw_line(b, c, col, w * 0.9, true)
		draw_circle(b, w * 0.5, col)

	func _draw() -> void:
		super()
		draw_set_transform(Vector2.ZERO, 0.0, Vector2(float(facing), 1.0))
		var suit := Color("#35557c")
		var dk := suit.darkened(0.3)
		var hip := Vector2(0, -78)
		var sh := Vector2(2, -138)
		var sw: float = sin(t * 7.0) * 0.45 if role == "walker" else 0.0
		# piernas
		_limb(hip, hip + Vector2(sin(-sw) * 40.0 + 2, 38), Vector2(sin(-sw) * 70.0, 0), dk, 13.0)
		_limb(hip, hip + Vector2(sin(sw) * 40.0 + 4, 38), Vector2(sin(sw) * 70.0 + 6, 0), suit, 13.0)
		draw_rect(Rect2(Vector2(sin(sw) * 70.0 - 6, -8), Vector2(24, 8)), Color("#1c1c1f"))
		# torso (mono azul o chaleco reflectante del señalero)
		var body := PackedVector2Array([hip + Vector2(-15, 4), hip + Vector2(15, 4), sh + Vector2(17, 4), sh + Vector2(-15, 4)])
		draw_colored_polygon(body, suit)
		if role in ["marshal", "go"]:
			draw_colored_polygon(PackedVector2Array([hip + Vector2(-14, -6), hip + Vector2(14, -6), sh + Vector2(15, 12), sh + Vector2(-13, 12)]), Color("#e9a23a"))
			draw_line(hip + Vector2(-14, -26), hip + Vector2(14, -26), Color(0.95, 0.95, 0.85), 4.0)
		# brazos
		var hand_b := sh + Vector2(-6, 62)
		var hand_f := sh + Vector2(10, 60)
		var elb_b := sh + Vector2(-6, 30)
		var elb_f := sh + Vector2(10, 30)
		match role:
			"marshal":
				# «atención»: brazos en alto con las varillas casi verticales,
				# balanceándose un poco (brazo y antebrazo de ~28 px)
				var w: float = sin(t * 2.6) * 0.35
				elb_b = sh + Vector2(-20, -16)
				elb_f = sh + Vector2(22, -16)
				hand_b = elb_b + Vector2(-4 + w * 10.0, -27)
				hand_f = elb_f + Vector2(4 - w * 10.0, -27)
			"go":
				# salida: brazo delantero extendido hacia la pista, el otro barre
				var g: float = sin(t * 5.0)
				elb_b = sh + Vector2(-20, 12)
				hand_b = elb_b + Vector2(-14 + g * 6.0, -22 - g * 4.0)
				elb_f = sh + Vector2(27, -6)
				hand_f = elb_f + Vector2(27, -4 - g * 6.0)
			"walker":
				hand_b = sh + Vector2(-sin(sw) * 30.0, 60)
				hand_f = sh + Vector2(sin(sw) * 30.0 + 6, 60)
			"mechanic":
				hand_f = sh + Vector2(34, 34)
				elb_f = sh + Vector2(14, 34)
		_limb(sh + Vector2(-4, 4), elb_b, hand_b, dk, 10.0)
		if role in ["marshal", "go"]:
			# varillas luminosas cogidas por el puño (mango oscuro + tubo naranja)
			var dir_b: Vector2 = (hand_b - elb_b).normalized()
			var dir_f: Vector2 = (hand_f - elb_f).normalized()
			for hd in [[hand_b, dir_b], [hand_f, dir_f]]:
				var h0: Vector2 = hd[0]
				var dv: Vector2 = hd[1]
				draw_line(h0 - dv * 4.0, h0 + dv * 5.0, Color("#2a2a2e"), 6.0, true)
				draw_line(h0 + dv * 5.0, h0 + dv * 30.0, Color(1.0, 0.55, 0.15), 6.0, true)
				draw_circle(h0 + dv * 30.0, 7.0, Color(1.0, 0.7, 0.3, 0.3))
				draw_circle(h0, 5.0, Color("#1f2a36"))
		if role in ["mechanic", "walker"]:
			# tablilla de comprobaciones
			draw_rect(Rect2(hand_f + Vector2(-4, -22), Vector2(22, 28)), Color("#e8e4da"))
			draw_rect(Rect2(hand_f + Vector2(2, -24), Vector2(10, 4)), Color("#6d6a64"))
		# cabeza de perfil, sin rasgos: casco y protector auditivo
		var hc := sh + Vector2(4, -18)
		draw_line(sh, hc + Vector2(0, 8), Color("#c98f6e"), 9.0, true)
		draw_circle(hc, 13.0, Color("#d39a78"))
		var hat := Color("#f2f0ea") if role in ["marshal", "go"] else Color("#24313f")
		draw_colored_polygon(PackedVector2Array([hc + Vector2(-15, -1), hc + Vector2(-12, -12), hc + Vector2(0, -17), hc + Vector2(12, -12), hc + Vector2(18, -3)]), hat)
		draw_circle(hc + Vector2(-2, 1), 6.5, Color("#1d1f22"))
		_limb(sh + Vector2(6, 4), elb_f, hand_f, suit, 10.0)
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


## Anillo de poder suelto (escena de Abin Sur): flota, late y busca a Hal.
class FloatRing extends Actor:
	var t: float = 0.0
	var glow: float = 1.0

	func _ready() -> void:
		draw_shadow = false
		z_index = 300

	func _process(delta: float) -> void:
		t += delta
		sync_pos()
		z_index = 300

	func _draw() -> void:
		var g: Texture2D = RigBase.sprite("res://assets/art/glow.png")
		var p: float = 0.75 + 0.25 * sin(t * 6.0)
		if g != null:
			draw_texture_rect(g, Rect2(Vector2(-110, -110), Vector2(220, 220)), false, Color(0.35, 1.0, 0.55, 0.6 * p * glow))
		draw_set_transform(Vector2.ZERO, 0.0, Vector2(1.0, 0.6))
		draw_arc(Vector2.ZERO, 17.0, 0, TAU, 28, Color(0.45, 1.0, 0.6, glow), 7.0, true)
		draw_arc(Vector2.ZERO, 17.0, 0, TAU, 28, Color(0.9, 1.0, 0.92, glow), 2.4, true)
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
		draw_rect(Rect2(Vector2(-7, -19), Vector2(14, 9)), Color(0.6, 1.0, 0.75, glow))


## Claridad de la noche en el horizonte: separa la silueta de las mesetas del cielo, que
## antes se fundían en negro. Un degradado barato, sin luces ni aditivo.
class Bruma extends Node2D:
	const COL := Color(0.17, 0.25, 0.45)
	const ALTO := 620.0
	var level: Node

	func _process(_delta: float) -> void:
		visible = float(level.get("_night_k")) > 0.01
		if visible:
			queue_redraw()

	func _draw() -> void:
		var vr: Rect2 = level.call("_visible_rect")
		var a: float = float(level.get("_night_k"))
		if String(level.get("phase")) == "ascenso":
			a *= clampf(1.0 - float(level.get("phase_t")) / 6.0, 0.0, 1.0)
		if a <= 0.0:
			return
		var base: float = Actor.FLOOR_Y - 20.0 + float(level.get("_hundido"))
		var x0: float = vr.position.x - 60.0
		var x1: float = vr.end.x + 60.0
		var medio: float = base - ALTO * 0.45
		var c0 := Color(COL, 0.0)
		var c1 := Color(COL, 0.34 * a)
		var c2 := Color(COL.lightened(0.06), 0.8 * a)
		draw_primitive(PackedVector2Array([Vector2(x0, base - ALTO), Vector2(x1, base - ALTO), Vector2(x1, medio), Vector2(x0, medio)]), PackedColorArray([c0, c0, c1, c1]), PackedVector2Array())
		draw_primitive(PackedVector2Array([Vector2(x0, medio), Vector2(x1, medio), Vector2(x1, base), Vector2(x0, base)]), PackedColorArray([c1, c1, c2, c2]), PackedVector2Array())
		# por debajo del horizonte no hay corte (se ve al ascender, sin suelo)
		if vr.end.y > base:
			draw_rect(Rect2(x0, base, x1 - x0, vr.end.y - base + 60.0), c2)
