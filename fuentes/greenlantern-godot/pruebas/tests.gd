extends Node
## Pruebas automáticas de lógica (sin plugins): cargan las escenas reales y
## comprueban combate, estados, límites del mapa y progresión de capítulo.
##   Godot_console.exe --headless --path . res://pruebas/Tests.tscn
## Termina con «TESTS OK n» (código 0) o «TESTS FALLIDOS» (código 1).
## Cualquier SCRIPT ERROR durante la batería también cuenta como fallo.

var _fails: int = 0
var _checks: int = 0
var _case: String = ""
var _log := ErrorCounter.new()


## Cuenta los errores de script que registra el motor (GDScript no los propaga).
class ErrorCounter:
	extends Logger
	var _m := Mutex.new()
	var script_errors: int = 0

	func _log_error(_function: String, _file: String, _line: int, _code: String, _rationale: String, _editor_notify: bool, error_type: int, _script_backtraces: Array[ScriptBacktrace]) -> void:
		if error_type == ERROR_TYPE_SCRIPT:
			_m.lock()
			script_errors += 1
			_m.unlock()

	func _log_message(_message: String, _error: bool) -> void:
		pass


func _ready() -> void:
	OS.add_logger(_log)
	Game.settings["difficulty"] = 1
	# el Capítulo 1 empieza en el vuelo (la introducción tiene su propia prueba)
	Game.set_meta("gl_sin_intro", true)
	_run.call_deferred()


func _run() -> void:
	_test_overlap()
	_test_difficulty()
	await _test_coloso_targets()
	await _test_hurt_and_retry()
	await _test_comms_wait_for_cinematic()
	await _test_portraits()
	await _test_chapter_phases()
	await _test_bounds()
	await _test_shift_world()
	await _test_crash()
	await _test_intro()
	await _test_prologue_checkpoint()
	await _test_launch_no_freeze()
	await _test_rings_depth()
	await _test_oath_suit()
	await _test_shade_defeat()
	await _test_cap2_phases()
	await _test_cap2_dodge_cannon()
	await _test_cap2_duel()
	await _test_mouse_attacks()
	_case = "errores de script"
	_check(_log.script_errors == 0, "%d SCRIPT ERROR durante la batería" % _log.script_errors)
	OS.remove_logger(_log)
	if _fails == 0:
		print("TESTS OK %d" % _checks)
		get_tree().quit(0)
	else:
		print("TESTS FALLIDOS %d de %d" % [_fails, _checks])
		get_tree().quit(1)


# ------------------------------------------------------------ utilidades

func _check(cond: bool, what: String) -> void:
	_checks += 1
	if not cond:
		_fails += 1
		print("  FALLO [%s] %s" % [_case, what])


func _frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame


func _seconds(t: float) -> void:
	await get_tree().create_timer(t, true, false, true).timeout


## Espera (en tiempo real) a que se cumpla la condición, como mucho `limit` s.
func _wait_until(cond: Callable, limit: float) -> void:
	var t0: int = Time.get_ticks_msec()
	while not bool(cond.call()) and Time.get_ticks_msec() - t0 < int(limit * 1000.0):
		await get_tree().process_frame


func _load(path: String, mission: String = "sim") -> Node:
	Game.mission = mission
	var sc: Node = (load(path) as PackedScene).instantiate()
	get_tree().root.add_child(sc)
	get_tree().current_scene = sc
	await _frames(3)
	return sc


func _unload(sc: Node) -> void:
	Engine.time_scale = 1.0
	get_tree().paused = false
	sc.queue_free()
	await _frames(2)


# ------------------------------------------------------------ casos

func _test_overlap() -> void:
	_case = "overlap"
	# caja: [x0, x1, z, medio fondo, alt0, alt1]
	var a := [0.0, 100.0, 100.0, 40.0, 0.0, 200.0]
	_check(Actor.overlap(a, [50.0, 150.0, 120.0, 40.0, 100.0, 300.0]), "cajas solapadas")
	_check(not Actor.overlap(a, [101.0, 200.0, 100.0, 40.0, 0.0, 200.0]), "separadas en x")
	_check(not Actor.overlap(a, [0.0, 100.0, 190.0, 40.0, 0.0, 200.0]), "separadas en fondo")
	_check(not Actor.overlap(a, [0.0, 100.0, 100.0, 40.0, 201.0, 400.0]), "separadas en altura")


func _test_difficulty() -> void:
	_case = "dificultad"
	for k in Game.AI.keys():
		_check((Game.AI[k] as Array).size() == Game.DIFFICULTIES.size(), "%s tiene un valor por dificultad" % k)
	var prev_react: float = INF
	for d in Game.DIFFICULTIES.size():
		Game.settings["difficulty"] = d
		_check(Game.ai("reaction") < prev_react, "la reacción mejora con la dificultad (%d)" % d)
		prev_react = Game.ai("reaction")
	Game.settings["difficulty"] = 99
	_check(Game.diff() == 4, "la dificultad se acota a 0..4")
	Game.settings["difficulty"] = 1


## Regresión: las piezas del Coloso son RefCounted (no Node); el cañón, el
## gancho y la ayuda de apuntado deben poder fijarlas como objetivo.
func _test_coloso_targets() -> void:
	_case = "coloso"
	var lv: Node = await _load("res://scenes/Sim.tscn", "coloso")
	var boss: Node = null
	for i in 400:
		boss = lv.get("boss")
		if boss != null and is_instance_valid(boss) and boss.state != "intro":
			break
		await get_tree().process_frame
	_check(boss != null, "el Coloso aparece")
	if boss != null:
		var hal: Hal = lv.hal
		hal.wx = boss.wx - 450.0
		hal.wz = boss.wz
		hal.facing = 1
		var t: Variant = lv.nearest_target(hal, 1, 1400.0, 260.0)
		_check(t != null, "hay objetivo delante")
		for c in [3, 4]:
			hal.atk = {"heavy": true, "c": c, "pose": ["big"], "hit_done": false, "hit": 0.0}
			hal._apply_hit()
		hal._assist()
		_check(true, "cañón, gancho y apuntado sin abortar (ver SCRIPT ERROR)")
	await _unload(lv)


func _test_hurt_and_retry() -> void:
	_case = "daño y reintento"
	var lv: Node = await _load("res://scenes/Sim.tscn", "sim")
	var hal: Hal = lv.hal
	hal.invuln = 0.0
	var hp0: float = hal.hp
	_check(hal.hurt({"dmg": 10.0, "dir": 1}), "el golpe entra")
	_check(hal.hp < hp0, "baja la vida")
	_check(not hal.hurt({"dmg": 10.0}), "invulnerable justo después")
	lv.hud.say("KILOWOG", "Línea vieja", 5.0)
	lv.retry_phase()
	_check(is_equal_approx(hal.hp, hal.max_hp), "reintento cura del todo")
	var old_left: bool = lv.hud._cur.has("Línea vieja")
	for l in lv.hud._lines:
		old_left = old_left or (l as Array).has("Línea vieja")
	_check(not old_left, "reintento descarta la radio de antes de la derrota")
	await _unload(lv)


func _test_comms_wait_for_cinematic() -> void:
	_case = "radio y cinemáticas"
	var lv: Node = await _load("res://scenes/Cap01.tscn", "cap1")
	lv.debug_phase("desierto")
	await _frames(2)
	lv.hud.say("TORRE DE CONTROL", "Línea de la fase anterior", 4.0)
	lv.cine.play([["line", "HAL", "Prueba", 30.0]], Callable(), false)
	_check(lv.hud._lines.is_empty(), "la cinemática descarta la radio pendiente de antes")
	lv.hud.say("HAL", "En espera", 1.0)
	lv.hud.hint("walk")
	await _frames(30)
	_check(lv.hud._lines.size() == 1, "la radio espera a que acabe la cinemática")
	_check(lv.hud._hint_t > 6.5, "la pista no caduca durante la cinemática")
	lv.cine.skip()
	await _frames(3)
	_check(not lv.cine.active, "la cinemática se puede saltar")
	_check(lv.hud._lines.is_empty() or not (lv.hud._lines[0] as Array).has("Línea de la fase anterior"), "no reaparece la línea vieja")
	_check(lv.hud._lines.is_empty() and not lv.hud._cur.is_empty(), "la línea se muestra al acabar")
	await _unload(lv)


## Retratos de los diálogos (LanternPortrait + Reparto, como CinePortrait en Batman).
func _test_portraits() -> void:
	_case = "retratos"
	_check(Reparto.base_file("torre", "ira") == "torre", "sin variante de expresión se usa la base")
	_check(Reparto.base_file("", "neutral") == "", "sin retrato no hay imagen")
	_check(Reparto.cast("DESCONOCIDO").get("portrait", "x") == "", "hablante fuera del reparto: sin retrato")
	var lv: Node = await _load("res://scenes/Cap01.tscn", "cap1")
	lv.debug_phase("desierto")
	await _frames(2)
	lv.cine.play([["line", "HAL", "Prueba de retrato", 30.0, "serio"], ["line", "ABIN SUR", "Sin segundos", "preocupado"]], Callable(), false)
	await _frames(3)
	var cp: LanternPortrait = lv.hud._cine_p
	_check(lv.cine.cur_expr == "serio", "la línea lleva su expresión")
	_check(cp.visible and cp.portrait_key == "hal_piloto", "Hal sin traje usa el retrato de piloto")
	_check(cp.talking, "el retrato habla mientras se escribe el texto")
	_check(absf(cp.size.x - 162.0) < 0.5, "retrato de cinemática de 152 px más el margen")
	lv.cine._end_line()
	await _frames(3)
	_check(cp.portrait_key == "abin_sur" and cp.expression == "preocupado", "cambio de interlocutor y expresión sin segundos")
	_check(cp.hero, "Abin Sur lleva el marco de héroe")
	lv.cine.skip()
	await _frames(3)
	_check(not cp.visible, "el retrato se oculta al acabar la cinemática")
	lv.hud.say("TORRE DE CONTROL", "Prototipo 7, ¿me recibe?", 2.0, "serio")
	await _frames(3)
	var rp: LanternPortrait = lv.hud._comm_p
	_check(rp.visible and rp.portrait_key == "torre" and rp.radio, "la torre habla por radio con su retrato")
	lv.hud.clear_comms()
	await _frames(2)
	_check(not rp.visible, "sin radio no hay retrato")
	await _unload(lv)


## Cada fase del Capítulo 1 deja a Hal con las habilidades que le tocan.
func _test_chapter_phases() -> void:
	var expect := {
		# fase: [anillo, traje, puede volar]
		"desierto": [false, false, false],
		"prueba": [true, false, false],
		"jefe": [true, null, true],
		"vuelo": [true, true, true],
		"ascenso": [true, true, true],
	}
	for p in expect.keys():
		_case = "cap1 " + p
		var lv: Node = await _load("res://scenes/Cap01.tscn", "cap1")
		lv.debug_phase(p)
		if lv.cine.active:
			lv.cine.skip()
		await _frames(5)
		var e: Array = expect[p]
		var hal: Hal = lv.hal
		_check(String(lv.phase) == p, "fase activa = %s (es %s)" % [p, lv.phase])
		_check(hal.has_ring == e[0], "anillo = %s" % e[0])
		if e[1] != null:
			_check(hal.suited == e[1], "traje = %s" % e[1])
		_check(hal.can_fly == e[2], "vuelo = %s" % e[2])
		_check(lv.bounds.x < lv.bounds.y, "límites válidos")
		if not hal.guided:
			_check(hal.wx >= lv.bounds.x - 1.0 and hal.wx <= lv.bounds.y + 1.0, "Hal dentro de los límites (%.0f en %s)" % [hal.wx, lv.bounds])
		_check(lv.enemies.all(func(x: Variant) -> bool: return is_instance_valid(x)), "sin enemigos liberados en la lista")
		await _unload(lv)


func _test_bounds() -> void:
	_case = "límites"
	var lv: Node = await _load("res://scenes/Cap01.tscn", "cap1")
	lv.debug_phase("jefe")
	if lv.cine.active:
		lv.cine.skip()
	await _frames(5)
	var hal: Hal = lv.hal
	for side in [-1, 1]:
		hal.wx = (lv.bounds.x - 600.0) if side < 0 else (lv.bounds.y + 600.0)
		await _frames(10)
		_check(hal.wx >= lv.bounds.x - 1.0 and hal.wx <= lv.bounds.y + 1.0, "Hal vuelve dentro del mapa (lado %d, x=%.0f)" % [side, hal.wx])
	hal.alt = 99999.0
	await _frames(5)
	_check(hal.alt <= hal.max_alt + 1.0, "techo de vuelo")
	await _unload(lv)


## La caída del caza recoloca el mundo: el fondo no debe moverse en pantalla.
func _test_shift_world() -> void:
	_case = "recolocación"
	var lv: Node = await _load("res://scenes/Cap01.tscn", "cap1")
	await _frames(10)
	var before: Array = []
	for px in lv._bg:
		before.append(((px as Parallax2D).get_child(0) as Node2D).get_global_transform_with_canvas().origin)
	var g0: Vector2 = lv.jet.get_global_transform_with_canvas().origin
	lv._shift_world(-23456.0)
	await _frames(3)
	var i: int = 0
	for px in lv._bg:
		var p2: Vector2 = ((px as Parallax2D).get_child(0) as Node2D).get_global_transform_with_canvas().origin
		var d: float = absf(p2.x - (before[i] as Vector2).x)
		var rep: float = (px as Parallax2D).repeat_size.x
		if rep > 0.0:
			d = minf(d, absf(d - rep))
		_check(d < 40.0, "capa %d quieta en pantalla (se movió %.0f px)" % [i, d])
		i += 1
	await _unload(lv)


## El prólogo termina con la caída a la vista y enlaza con el desierto.
func _test_crash() -> void:
	_case = "caída del caza"
	var lv: Node = await _load("res://scenes/Cap01.tscn", "cap1")
	lv.hal.alt = 300.0
	lv._land()
	_check(lv._crash_t >= 0.0, "empieza la secuencia")
	_check(lv.phase == "prologo", "sigue en el prólogo (sin corte)")
	await _wait_until(func() -> bool: return lv.phase == "desierto", 14.0)
	_check(lv.phase == "desierto", "termina en el desierto")
	_check(absf(lv.jet.wx - lv.JET_REST_X) < 2.0 and lv.jet.alt < 1.0, "el caza queda posado en su sitio")
	_check(not lv.hal.in_jet and lv.hal.rig.visible, "Hal ha salido del caza")
	_check(lv.input_enabled() or lv.cine.active, "el control vuelve al jugador")
	await _unload(lv)


## La introducción (2007) enlaza con el vuelo de pruebas, también al saltarla.
func _test_intro() -> void:
	_case = "introducción"
	Game.set_meta("gl_sin_intro", false)
	var lv: Node = await _load("res://scenes/Cap01.tscn", "cap1")
	Game.set_meta("gl_sin_intro", true)
	_check(lv.phase == "intro" and lv.cine.active, "empieza en la introducción")
	_check(lv._intro_card != null, "rótulo del año")
	_check(lv.jet.pilot == null and lv.jet.alt < 1.0, "el caza espera en tierra")
	# tras el rótulo el control es del jugador: no sube solo
	await _wait_until(func() -> bool: return not lv.cine.active, 10.0)
	_check(lv.phase == "intro" and lv.hal.state == "free" and not lv.hal.in_jet, "el jugador camina hasta el caza")
	_check(lv._board_poi != null and lv.jet.ladder, "escalerilla para subir")
	await _seconds(1.0)
	_check(not lv.hal.in_jet, "no embarca sin pulsar Interactuar")
	lv.hal.wx = lv._board_poi.wx - 20.0
	lv.hal.wz = lv._board_poi.wz
	await _frames(3)
	_check(lv.try_interact(), "Interactuar junto a la escalerilla")
	await _wait_until(func() -> bool: return lv.hal.alt > 40.0, 3.0)
	_check(lv.hal.alt > 40.0 and not lv.hal.in_jet, "sube por la escalerilla")
	await _wait_until(func() -> bool: return lv.phase == "prologo", 30.0)
	_check(lv.phase == "prologo" and lv.hal.in_jet and lv.jet.pilot == lv.hal, "termina a bordo, en el vuelo")
	await _unload(lv)
	Game.set_meta("gl_sin_intro", false)
	lv = await _load("res://scenes/Cap01.tscn", "cap1")
	Game.set_meta("gl_sin_intro", true)
	lv.cine.skip()
	await _frames(2)
	_check(lv.phase == "intro" and lv.hal.state == "free", "saltar el rótulo deja al jugador en la plataforma")
	lv._intro_board()
	await _wait_until(func() -> bool: return lv.cine.active, 6.0)
	lv.cine.skip()
	await _frames(2)
	_check(lv.phase == "prologo" and not lv.hal.rig.visible, "saltar la torre lleva al vuelo")
	await _unload(lv)


## Un enemigo lanzado con poca fuerza acaba en el suelo (no congelado en la
## pose de golpe), no rebota con más golpes y, si cae derribado, no se levanta.
func _test_launch_no_freeze() -> void:
	_case = "derribo y derrota"
	var lv: Node = await _load("res://scenes/Cap01.tscn", "cap1")
	lv.debug_phase("prueba")
	if lv.cine.active:
		lv.cine.skip()
	await _wait_until(func() -> bool: return lv.enemies.any(func(e: Variant) -> bool: return is_instance_valid(e)), 6.0)
	await _seconds(0.8)
	var e: Enemy = null
	for c in lv.enemies:
		if is_instance_valid(c) and not c.is_big:
			e = c
			break
	_check(e != null, "hay una sombra")
	if e == null:
		await _unload(lv)
		return
	e.hp = 999.0
	e.take_hit({"dmg": 1.0, "dir": 1, "knock": 100.0, "lift": 150.0})
	_check(e.state == "launched", "sale despedida")
	var peak: float = 0.0
	await _seconds(0.12)
	e.take_hit({"dmg": 1.0, "dir": 1, "knock": 100.0, "lift": 260.0})
	for i in 30:
		peak = maxf(peak, e.alt)
		await _frames(1)
	_check(peak < 60.0, "un segundo golpe no la vuelve a elevar (%.0f)" % peak)
	await _wait_until(func() -> bool: return e.alt <= 0.0, 2.0)
	await _frames(2)
	_check(e.state == "down", "aterriza tumbada, no congelada (%s)" % e.state)
	e.hp = 1.0
	e.take_hit({"dmg": 5.0, "dir": 1, "knock": 100.0})
	_check(e.dead and e._died_lying, "derrotada en el suelo")
	await _seconds(0.3)
	_check(not is_instance_valid(e) or absf(e.rig.root_rot) > 1.0, "no se levanta al deshacerse")
	await _seconds(1.6)
	_check(not is_instance_valid(e), "desaparece")
	await _unload(lv)


## Los anillos cuentan lo que se ve: misma línea en pantalla aunque cambie la
## profundidad, y los del prólogo crecen con el caza.
func _test_rings_depth() -> void:
	_case = "anillos 2.5D"
	var lv: Node = await _load("res://scenes/Cap01.tscn", "cap1")
	_check(lv.ring_scale > 1.4, "anillos del prólogo al tamaño del caza")
	var r: Prop = lv.spawn_ring(400.0)
	_check(float(r.get_meta("size", 1.0)) > 1.4, "el anillo guarda su tamaño")
	r.set_meta("size", 1.0)
	r.wz = 130.0
	var hal: Hal = lv.hal
	hal.wz = 130.0
	hal.alt = 310.0
	_check(lv.ring_aligned(r), "alineado a la misma profundidad")
	hal.wz = 20.0
	hal.alt = 310.0
	_check(not lv.ring_aligned(r), "a otra profundidad y misma altitud ya no cuenta")
	hal.alt = 200.0
	_check(lv.ring_aligned(r), "alineado en pantalla a otra profundidad")
	# tramo guiado con un diálogo tardío añadido antes que los anillos: el
	# total se conoce al empezar y los anillos salen uno a uno, no de golpe
	lv.rings_total = 0
	lv.rings_taken = 0
	var evs: Array = [[9.0, func() -> void: pass]]
	for i in 3:
		evs.append([1.0 + i * 2.0, lv.spawn_ring.bind(400.0)])
	lv.begin_guided(50000.0, evs)
	_check(lv.guided_rings_total == 3 and lv.rings_total == 3, "total del tramo desde el inicio (3, es %d)" % lv.guided_rings_total)
	lv.phase_t = 1.05
	lv.run_guided()
	_check(lv._guided_i == 1, "a t=1 solo sale el primer anillo (salieron %d)" % lv._guided_i)
	_check(lv.rings_total == 3, "aparecer no cambia el total")
	lv.end_guided()
	await _unload(lv)


## Al saltar el juramento el traje queda completo y Hal recupera el control.
func _test_oath_suit() -> void:
	_case = "juramento"
	var lv: Node = await _load("res://scenes/Cap01.tscn", "cap1")
	lv.debug_phase("juramento")
	await _frames(3)
	_check(lv.phase == "juramento" and lv.cine.active, "empieza el juramento")
	await _wait_until(func() -> bool: return lv.hal.rig.suit_k < 0.5, 14.0)
	await _seconds(1.5)
	_check(lv.hal.rig.suited and lv.hal.rig.suit_k > 0.05 and lv.hal.rig.suit_k < 1.0, "el traje se forma poco a poco (%.2f)" % lv.hal.rig.suit_k)
	lv.cine.skip()
	await _frames(3)
	_check(lv.phase == "vuelo", "pasa al primer vuelo")
	_check(is_equal_approx(lv.hal.rig.suit_k, 1.0) and lv.hal.state == "free", "traje completo y control")
	_check(lv.hal.unlocked.size() <= 3 and not lv.hal.unlocked.has(1) and not lv.hal.unlocked.has(3), "sin el arsenal completo")
	await _unload(lv)


## Las sombras derrotadas se desvanecen del todo y no se quedan en pantalla.
func _test_shade_defeat() -> void:
	_case = "derrota de sombras"
	var lv: Node = await _load("res://scenes/Cap01.tscn", "cap1")
	lv.debug_phase("prueba")
	if lv.cine.active:
		lv.cine.skip()
	await _wait_until(func() -> bool: return lv.enemies.any(func(e: Variant) -> bool: return is_instance_valid(e)), 6.0)
	await _seconds(0.8)
	var alive: Array = lv.enemies.filter(func(e: Variant) -> bool: return is_instance_valid(e))
	_check(alive.size() > 0, "hay sombras en la prueba")
	for e in alive:
		e.guard_broken_t = 5.0
		e.take_hit({"dmg": 9999.0, "dir": 1, "knock": 300.0, "c": 0})
		_check(not e.is_target(), "sin colisión tras el golpe final")
	await _seconds(2.2)
	var left: int = 0
	for e in alive:
		if is_instance_valid(e):
			left += 1
	_check(left == 0, "todas desaparecen en menos de 2 s (quedan %d)" % left)
	await _unload(lv)


## Vuelo de pruebas: más rápido y, si el caza cae en el cañón, se reintenta
## desde el inicio del descenso (no desde el despegue).
func _test_prologue_checkpoint() -> void:
	_case = "vuelo del caza"
	var lv: Node = await _load("res://scenes/Cap01.tscn", "cap1")
	lv.debug_phase("prologo")
	await _frames(2)
	_check(lv.guided_speed >= 1200.0, "velocidad base del caza subida")
	lv.phase_t = lv.CANYON_T + 0.5
	await _frames(3)
	_check(lv._canyon_ck, "punto de control del cañón")
	lv.retry_phase()
	await _frames(2)
	_check(lv.phase == "prologo" and lv.phase_t >= lv.CANYON_T - 1.0, "reintento al inicio del descenso")
	lv.retry_phase()
	await _frames(2)
	_check(lv.phase_t >= lv.CANYON_T - 1.0, "el punto de control se mantiene en más reintentos")
	await _unload(lv)


## Capítulo 2: cada fase arranca con anillo, vuelo y límites válidos.
func _test_cap2_phases() -> void:
	# fase pedida: fases aceptables tras saltar su cinemática
	var expect := {
		"viaje": ["viaje"], "llegada": ["llegada"], "camara": ["camara", "kilowog", "construcciones"],
		"construcciones": ["construcciones"], "circuito": ["circuito"], "aterrizaje": ["aterrizaje", "combate"], "combate": ["combate"],
		"duelo": ["duelo"], "descanso": ["descanso"],
	}
	for p in expect.keys():
		_case = "cap2 " + p
		var lv: Node = await _load("res://scenes/Cap02.tscn", "cap2")
		lv.debug_phase(p)
		if lv.cine.active:
			lv.cine.skip()
		await _frames(5)
		var hal: Hal = lv.hal
		_check((expect[p] as Array).has(String(lv.phase)), "fase activa = %s (es %s)" % [p, lv.phase])
		_check(hal.has_ring and hal.can_fly, "anillo y vuelo")
		_check(lv.bounds.x < lv.bounds.y, "límites válidos")
		if not hal.guided:
			_check(hal.wx >= lv.bounds.x - 1.0 and hal.wx <= lv.bounds.y + 1.0, "Hal dentro de los límites (%.0f en %s)" % [hal.wx, lv.bounds])
		_check(lv.enemies.all(func(x: Variant) -> bool: return is_instance_valid(x)), "sin enemigos liberados en la lista")
		await _unload(lv)


## Capítulo 2, prueba de esquiva: Kilowog vuela con su cañón de luz, dispara
## desde la boca del cañón y aterriza sin él al pasar a los bloqueos.
func _test_cap2_dodge_cannon() -> void:
	_case = "cap2 esquiva con cañón"
	var lv: Node = await _load("res://scenes/Cap02.tscn", "cap2")
	lv.debug_phase("combate")
	if lv.cine.active:
		lv.cine.skip()
	await _seconds(1.2)
	var kw: Node = lv.kilowog
	var r: LanternRig = kw.rig
	_check(int(lv.step) == 1, "empieza la prueba de esquiva (paso %d)" % int(lv.step))
	_check(kw.hover and kw.alt > 150.0, "Kilowog vuela (altura %.0f)" % kw.alt)
	_check(r.cannon_k > 0.9, "Kilowog empuña el cañón (%.2f)" % r.cannon_k)
	_check(r.muzzle_global().distance_to(r.joint_global("r_hand")) > 40.0, "la boca del cañón está por delante de la mano")
	lv._kw_fire()
	await _frames(2)
	var bolts: int = lv.world.get_children().filter(func(n: Node) -> bool: return "dur" in n and "from" in n and "to" in n).size()
	_check(bolts >= 1, "el disparo sale como proyectil visible")
	_check(r.cannon_flash > 0.5, "fogonazo en la boca del cañón")
	lv._next_combat_step()
	if lv.cine.active:
		lv.cine.skip()
	await _seconds(1.0)
	_check(not kw.hover and kw.alt < 5.0, "Kilowog aterriza al pasar a los bloqueos (altura %.0f)" % kw.alt)
	_check(r.cannon_k < 0.05, "el cañón se disuelve")
	await _unload(lv)


## Capítulo 2: Sinestro gana el duelo y el capítulo sigue con el descanso.
func _test_cap2_duel() -> void:
	_case = "cap2 duelo"
	var lv: Node = await _load("res://scenes/Cap02.tscn", "cap2")
	lv.debug_phase("duelo")
	if lv.cine.active:
		lv.cine.skip()
	await _frames(5)
	_check(lv.sinestro != null and is_instance_valid(lv.sinestro), "Sinestro en escena")
	# segunda fase: al bajar de DOMINIO_K se eleva y no recibe golpes un momento
	var sb: SinestroBoss = lv.sinestro
	sb.state = "idle"
	sb.hp = sb.max_hp * (SinestroBoss.DOMINIO_K + 0.02)
	sb.take_hit({"dmg": sb.max_hp * 0.05, "dir": -sb.facing, "heavy": true})
	_check(sb.dominio and sb.state == "dominio", "Sinestro entra en su fase de dominio")
	_check(not sb.is_target(), "durante el dominio no se le puede golpear")
	for k in ["maza", "jaula"]:
		var fx: SinestroFx = sb._spawn_fx(k, lv.hal.wx, lv.hal.wz, 0.1, 0.3, 0.0, 100.0)
		_check(is_instance_valid(fx), "constructo %s creado" % k)
	await _frames(30)
	lv.debug_phase("rendir")
	await _frames(20)
	_check(lv.sinestro != null and is_instance_valid(lv.sinestro), "Sinestro sigue en escena tras ganar el duelo")
	await _wait_until(func() -> bool:
		if lv.cine.active:
			lv.cine.skip()
		return String(lv.phase) == "descanso", 20.0)
	_check(String(lv.phase) == "descanso", "tras el duelo llega el descanso (es %s)" % lv.phase)
	_check(lv.hal.state != "dead", "Hal no queda muerto tras el duelo")
	await _wait_until(func() -> bool:
		if lv.cine.active:
			lv.cine.skip()
		return lv.input_enabled(), 4.0)
	_check(lv.input_enabled(), "tras el duelo el jugador recupera el control")
	_check(lv.hal.state == "free", "Hal puede moverse en el descanso (estado %s)" % lv.hal.state)
	for npc in [lv.kilowog, lv.sinestro_npc]:
		_check(npc != null and is_instance_valid(npc) and absf(npc.wx - lv.hal.wx) < 1200.0, "Kilowog y Sinestro a la vista en el descanso")
	await _unload(lv)


## Clic izquierdo: un ataque por pulsación y ninguno con la entrada bloqueada.
func _test_mouse_attacks() -> void:
	_case = "ratón"
	var lv: Node = await _load("res://scenes/Cap02.tscn", "cap2")
	lv.debug_phase("llegada")
	if lv.cine.active:
		lv.cine.skip()
	await _wait_until(func() -> bool:
		if lv.cine.active:
			lv.cine.skip()
		return lv.input_enabled(), 6.0)
	var hal: Hal = lv.hal
	hal.state = "free"
	var click := func(down: bool) -> void:
		var ev := InputEventMouseButton.new()
		ev.button_index = MOUSE_BUTTON_LEFT
		ev.pressed = down
		ev.position = Vector2(960, 540)
		ev.global_position = ev.position
		Input.parse_input_event(ev)
	click.call(true)
	await _frames(2)
	_check(hal.state == "attack", "el clic izquierdo ataca (estado %s)" % hal.state)
	_check(hal._click.is_empty(), "el clic dura un solo fotograma")
	click.call(false)
	await _wait_until(func() -> bool: return hal.state == "free", 2.0)
	lv.lock_input(1.0)
	click.call(true)
	await _frames(2)
	_check(hal.state != "attack", "sin ataque con la entrada bloqueada")
	click.call(false)
	await _unload(lv)
