extends Node
## Pruebas automáticas de lógica (sin plugins): cargan las escenas reales y
## comprueban combate, estados, límites del mapa y progresión de capítulo.
##   Godot_console.exe --headless --path . res://pruebas/Tests.tscn
## Termina con «TESTS OK n» (código 0) o «TESTS FALLIDOS» (código 1).
## Cualquier SCRIPT ERROR durante la batería también cuenta como fallo.

const Cap03 := preload("res://scripts/levels/cap03.gd")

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
	_test_hal_piezas_y_constructos()
	_test_retrato_sustituto()
	await _test_coloso_targets()
	await _test_hurt_and_retry()
	await _test_comms_wait_for_cinematic()
	await _test_portraits()
	await _test_estela_zona()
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
	await _test_chapters_3_8()
	await _test_rival_containment()
	await _test_cap3_training()
	await _test_sistemas()
	await _test_audio()
	_case = "errores de script"
	_check(_log.script_errors == 0, "%d SCRIPT ERROR durante la batería" % _log.script_errors)
	OS.remove_logger(_log)
	if _fails == 0:
		print("TESTS OK %d" % _checks)
		get_tree().quit(0)
	else:
		print("TESTS FALLIDOS %d de %d" % [_fails, _checks])
		get_tree().quit(1)


## Piezas del traje de Hal, mano izquierda sin anillo, poses de ataque diferenciadas y
## ranuras de arte de los constructos (sin PNG, vuelven al dibujo vectorial).
func _test_retrato_sustituto() -> void:
	_case = "retrato sustituto del ejecutor"
	var ruta: String = ProjectSettings.globalize_path("res://assets/art/retratos/kilowog.png")
	_check(Reparto.sustituir("hal", ruta), "no carga la imagen externa")
	var t: Texture2D = Reparto.tex("hal")
	_check(t != null, "el sustituto no se usa")
	# __talk/__blink son recortes de la imagen original: con sustituto no se dibujan
	_check(Reparto.tex("hal__talk") == null and Reparto.tex("hal__blink") == null, "quedan variantes del retrato original")
	_check(Reparto.base_file("hal", "serio") == "hal", "una expresión no vuelve a la base sustituida")
	_check(Reparto.tex("hal_piloto") != t, "el sustituto alcanza a otro retrato")
	Reparto.sustitutos.clear()
	_check(Reparto.tex("hal") != t and Reparto.tex("hal__talk") != null, "no vuelve al retrato del proyecto")


func _test_hal_piezas_y_constructos() -> void:
	_case = "piezas de Hal y constructos"
	for part in HalRig.PIEZAS.keys():
		_check(ResourceLoader.exists("res://assets/art/hal/%s.png" % part), "falta la pieza %s" % part)
	_check(HalRig.PIEZAS.has("forearm_l") and HalRig.PIEZAS.has("upper_arm_l"), "brazo izquierdo propio")
	var ab := AbinRig.new()
	var ln := LanternRig.new()
	_check(not ab.piezas and not ln.piezas, "Abin y los Linternas no usan las piezas de Hal")
	ab.free()
	ln.free()
	# Sinestro: cabeza propia en assets/art/sinestro/ y el resto del traje con las piezas de Hal
	var sn := LanternRig.new().setup("sinestro")
	_check(sn.piezas and sn.carpeta == "sinestro", "Sinestro usa piezas")
	for part in LanternRig.PIEZAS_SINESTRO.keys():
		_check(sn._tex_pieza(part) == RigBase.sprite("res://assets/art/sinestro/%s.png" % part), "Sinestro: pieza propia %s" % part)
	_check(sn._tex_pieza("torso") == RigBase.sprite("res://assets/art/hal/torso.png"), "Sinestro: torso de Hal")
	# auras PNG del perfil bajo: una por pieza, con el margen del halo alrededor de la pieza
	for part in HalRig.PIEZAS.keys():
		var th: Texture2D = sn._tex_halo(part)
		var tp: Texture2D = sn._tex_pieza(part)
		_check(th != null, "aura de %s" % part)
		if th != null and tp != null:
			_check(th.get_width() == tp.get_width() + 2 * int(HalRig.HALO_MARGEN), "aura de %s con su margen" % part)
	_check(sn._tex_halo("head") == RigBase.sprite("res://assets/art/sinestro/head__halo.png"), "Sinestro: aura de su cabeza")
	sn.free()
	# resto del reparto (herramientas/lanterns_piezas.py): cada pieza listada tiene su PNG y su
	# aura con margen; lo que no está en la lista sale de Hal
	for look in PiezasLanterns.ANCLAS.keys():
		var lr := LanternRig.new().setup(look)
		_check(lr.piezas and lr.carpeta == look, "%s usa piezas" % look)
		var huesos: Dictionary = PiezasLanterns.HUESOS.get(look, {})
		for k: String in huesos:
			_check(is_equal_approx(float(lr.get(k)), float(huesos[k])), "%s: hueso %s de su figura" % [look, k])
		for part in HalRig.PIEZAS.keys():
			var propia: bool = (PiezasLanterns.ANCLAS[look] as Dictionary).has(part)
			var dir: String = look if propia else "hal"
			_check(lr._tex_pieza(part) == RigBase.sprite("res://assets/art/%s/%s.png" % [dir, part]), "%s: pieza %s de %s" % [look, part, dir])
			var th: Texture2D = lr._tex_halo(part)
			_check(th != null and th.get_width() == lr._tex_pieza(part).get_width() + 2 * int(HalRig.HALO_MARGEN), "%s: aura de %s" % [look, part])
		lr.free()
	# Guardianes: figura ilustrada de frente (la del anciano, con melena larga, es otra)
	for elder in [false, true]:
		var gr := GuardianRig.new()
		gr.elder = elder
		_check(RigBase.sprite(GuardianRig.FIGURA_ANCIANO if elder else GuardianRig.FIGURA) != null, "figura de Guardián (anciano=%s)" % elder)
		gr.free()
	# las voces del consejo tienen ficha y retrato (base, boca y ojos)
	for who in ["ANCIANO", "REFORMISTA", "TRADICIONALISTA", "PRAGMATICO", "INVESTIGADOR", "MEDIADOR"]:
		var ficha: Dictionary = Reparto.cast(who)
		_check(Reparto.CAST.has(who) and Reparto.tex(ficha["portrait"]) != null, "voz de los Guardianes %s con retrato" % who)
	for k in ["guardianes__talk", "guardianes__blink", "guardian_anciano__talk", "guardian_anciano__blink"]:
		_check(RetratosAtlas.CROPS.has(k) and Reparto.tex(k) != null, "recorte de retrato %s" % k)
	var hr := HalRig.new()
	_check(hr._tex_halo("head") == RigBase.sprite("res://assets/art/hal/head__halo.png"), "Hal: aura de su cabeza")
	hr.free()
	var hal_rig := HalRig.new()
	hal_rig.expresion = "no_existe"
	_check(hal_rig._tex_pieza("head") == RigBase.sprite("res://assets/art/hal/head.png"), "expresión sin PNG usa la cabeza normal")
	hal_rig.free()
	for pz in ["cast", "aim", "thrust", "summon", "jab_r", "jab_l"]:
		_check(Hal.POSES.has(pz), "pose %s" % pz)
	var c: Dictionary = Hal.POSES["cast"]
	var j: Dictionary = Hal.POSES["jab_r"]
	_check(float(c["r_sh"]) - float(j["r_sh"]) > 0.3 and float(c["lean"]) < float(j["lean"]), "cast no es un jab_r")
	for ranura in ConstructFx.ARTE.keys():
		var v: Vector2 = ConstructFx.ARTE[ranura]
		_check(v.x >= 0.0 and v.x <= 1.0 and v.y >= 0.0 and v.y <= 1.0, "pivote de %s dentro del PNG" % ranura)
	# PNG integrados: todas las ranuras de ARTE (constructos v2, impactos y efectos) se cargan
	for ranura in ConstructFx.ARTE.keys():
		_check(RigBase.sprite(ConstructFx.ARTE_DIR % ranura) != null, "constructo %s integrado" % ranura)


# ------------------------------------------------------------ utilidades

## La estela de Sinestro solo se ve dentro de la zona de vuelo y, al salir, se
## apaga y borra su cola (sin restos al volver a entrar).
func _test_estela_zona() -> void:
	var host := Node2D.new()
	add_child(host)
	var actor := Actor.new()
	actor.alt = 300.0
	host.add_child(actor)
	var en_zona: Array = [true]
	var e := EstelaLinterna.new()
	e.target = actor
	e.zona = func() -> bool: return bool(en_zona[0])
	host.add_child(e)
	for i in 20:
		actor.wx += 30.0
		await get_tree().process_frame
	_check(e.activa(), "la estela se ve dentro de la zona de vuelo")
	en_zona[0] = false
	await _frames(30)
	_check(not e.activa() and not e.visible, "la estela se apaga al salir de la zona de vuelo")
	_check(e._cola.is_empty(), "al salir de la zona no queda cola residual")
	en_zona[0] = true
	await _frames(2)
	_check(e.activa() and e._cola.size() <= 2, "al volver a la zona nace de nuevo desde los pies")
	host.queue_free()
	await get_tree().process_frame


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


## Capítulos 3 a 8: cada fase arranca (saltando su cinemática) con anillo,
## límites válidos, Hal dentro de ellos y sin enemigos liberados en la lista.
func _test_chapters_3_8() -> void:
	for n in range(3, 9):
		var path: String = "res://scenes/Cap%02d.tscn" % n
		var lv: Node = await _load(path, "cap%d" % n)
		var phases: Array = lv.phases()
		await _unload(lv)
		for p in phases:
			_case = "cap%d %s" % [n, p]
			lv = await _load(path, "cap%d" % n)
			lv.debug_phase(p)
			for i in 3:
				if lv.cine.active:
					lv.cine.skip()
				await _frames(3)
			var hal: Hal = lv.hal
			_check(phases.has(String(lv.phase)), "fase conocida (es %s)" % lv.phase)
			_check(hal.has_ring, "Hal lleva el anillo")
			_check(lv.bounds.x < lv.bounds.y, "límites válidos")
			if not hal.guided and hal.rig.visible:
				_check(hal.wx >= lv.bounds.x - 1.0 and hal.wx <= lv.bounds.y + 1.0, "Hal dentro de los límites (%.0f en %s)" % [hal.wx, lv.bounds])
			_check(lv.enemies.all(func(x: Variant) -> bool: return is_instance_valid(x)), "sin enemigos liberados en la lista")
			await _unload(lv)


## Contención no letal (Capítulo 7): un golpe fuerte a un compañero debilitado
## cuenta como grave, y al agotar su resistencia queda en una burbuja.
func _test_rival_containment() -> void:
	_case = "cap7 contención"
	var lv: Node = await _load("res://scenes/Cap07.tscn", "cap7")
	lv.debug_phase("patrulla")
	await _wait_until(func() -> bool:
		if lv.cine.active:
			lv.cine.skip()
		return lv.rivals_left() == 3, 6.0)
	_check(lv.rivals_left() == 3, "tres Linternas que contener (%d)" % lv.rivals_left())
	var r: Node = lv.rivals[0]
	r.take_hit({"dmg": 10.0, "dir": 1})
	_check(lv.harsh_hits == 0, "un golpe normal no es grave")
	r.hp = r.max_hp * 0.3
	r.take_hit({"dmg": 30.0, "dir": 1})
	_check(lv.harsh_hits == 1, "golpe fuerte a un compañero debilitado = grave")
	_check(r.contained and not r.is_target(), "contenido en una burbuja y fuera de los objetivos")
	_check(lv.rivals_left() == 2, "quedan dos")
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


## Capítulo 3: el Gran Archivo proyecta recuerdos, Kilowog supervisa volando y
## cada sección del entrenamiento se resuelve con una construcción distinta.
func _test_cap3_training() -> void:
	var skip := func(lv: Node) -> bool:
		if lv.cine.active:
			lv.cine.skip()
		return false
	var lv: Node
	# archivo: la archivera lleva a la primera parada y aparece el recuerdo
	_case = "cap3 archivo"
	lv = await _load("res://scenes/Cap03.tscn", "cap3")
	lv.debug_phase("historia")
	await _wait_until(func() -> bool: skip.call(lv); return lv._goal_done.is_valid(), 4.0)
	lv._talked["guia"] = true
	await _wait_until(func() -> bool: skip.call(lv); return lv._tour_i == 0, 4.0)
	lv.hal.wx = float(lv._tour[0][0]) - 150.0
	await _wait_until(func() -> bool: return is_instance_valid(lv._holo), 6.0)
	_check(is_instance_valid(lv._holo) and lv._holo.kind == "fundadores", "recuerdo de la primera parada proyectado")
	await _unload(lv)
	# centro de coordinación: sala propia y la música no se reinicia al volver a entrar
	_case = "cap3 centro de coordinación"
	lv = await _load("res://scenes/Cap03.tscn", "cap3")
	lv.debug_phase("sectores")
	await _frames(3)
	var es_centro := func(n: Node) -> bool: return is_instance_valid(n) and n is Cap03.CoordCenter
	_check(lv._decor.filter(es_centro).size() == 1, "la fase usa el centro de coordinación nuevo")
	_check(Sfx.musica.tema_actual == "oa_2007", "suena el tema de Oa")
	var arr: int = Sfx.musica.reproducciones
	lv.debug_phase("sectores")
	await _frames(3)
	_check(Sfx.musica.reproducciones == arr and Sfx.musica.tema_actual == "oa_2007", "volver a la subzona no reinicia la música")
	_check(lv._decor.filter(es_centro).size() == 1, "al repetir la fase no se duplica la sala")
	await _unload(lv)
	# Kilowog despega y sigue a Hal desde el aire
	_case = "cap3 Kilowog supervisa"
	lv = await _load("res://scenes/Cap03.tscn", "cap3")
	lv.debug_phase("rescate")
	await _wait_until(func() -> bool: skip.call(lv); return not lv.cine.active and lv._watchers.size() > 0, 5.0)
	var kw: Node = lv._kw()
	lv.hal.wx = 2200.0
	await _seconds(2.5)
	_check(kw != null and kw.hover and kw.alt > 200.0, "Kilowog vuela (alt %.0f)" % (kw.alt if kw else 0.0))
	_check(kw != null and absf(kw.wx - lv.hal.wx) < 700.0, "Kilowog sigue a Hal (%.0f px)" % (absf(kw.wx - lv.hal.wx) if kw else 0.0))
	_check(kw != null and kw.facing == (1 if lv.hal.wx > kw.wx else -1), "Kilowog mira a Hal")
	# puente: una plataforma sobre el hueco hace cruzar a los atrapados
	_case = "cap3 puente"
	lv._rescate_puente()
	await _wait_until(func() -> bool: skip.call(lv); return lv.drill == "puente" and not lv.cine.active, 5.0)
	_check(lv.pits.size() == 1, "hay un abismo")
	await _seconds(0.5)
	_check(lv._crossed == 0, "sin puente nadie cruza")
	lv.spawn_platform(1610.0, 150.0)
	await _seconds(1.6)
	_check(lv._crossed >= 1, "con puente cruza el primero (%d)" % lv._crossed)
	# núcleo: el escudo mantenido al lado lo estabiliza
	_case = "cap3 núcleo"
	lv._rescate_nucleo()
	await _wait_until(func() -> bool: skip.call(lv); return lv.drill == "nucleo" and not lv.cine.active, 5.0)
	var core: Node = lv.core
	lv.hal.wx = core.wx - 120.0
	lv.hal.wz = core.wz
	await _seconds(1.0)
	_check(core.k < 0.05, "sin escudo no se estabiliza")
	lv.hal.shielding = true
	await _seconds(1.5)
	_check(core.k > 0.2, "con escudo se estabiliza (k %.2f)" % core.k)
	lv.hal.shielding = false
	await _unload(lv)
	# desvío: un orbe devuelto con el escudo cuenta; uno que llega daña la cápsula
	_case = "cap3 desvío"
	lv = await _load("res://scenes/Cap03.tscn", "cap3")
	lv.debug_phase("sinestro")
	await _frames(3)
	lv._desvio()
	await _wait_until(func() -> bool: skip.call(lv); return lv.drill == "desvio" and not lv.cine.active, 5.0)
	lv._throw_orb()
	var orb: Projectile = lv._orbs[0]
	orb.team = 0
	await _frames(3)
	_check(lv._stopped == 1, "orbe devuelto cuenta (%d)" % lv._stopped)
	lv._orb_t = 99.0
	var hp0: float = lv.pod.hp
	var o2: Projectile = lv.spawn_projectile(1, Vector3(lv.pod.wx, lv.pod.wz, 60.0), Vector3.ZERO, 8.0, {"radius": 18.0})
	lv._orbs.append(o2)
	await _frames(3)
	_check(lv.pod.hp < hp0, "orbe que llega daña la cápsula")
	await _unload(lv)
	# anclaje: golpear empuja hacia la grieta; el gancho lo ancla
	_case = "cap3 anclaje"
	lv = await _load("res://scenes/Cap03.tscn", "cap3")
	lv.debug_phase("sinestro")
	await _frames(3)
	lv._anclaje()
	await _wait_until(func() -> bool: skip.call(lv); return lv.drill == "anclaje" and not lv.cine.active and lv.shards.size() > 0, 6.0)
	var sh: Node = lv.shards[0]
	var x0: float = sh.wx
	sh.take_hit({"dmg": 8.0, "dir": 1})
	_check(sh.wx > x0 + 100.0 and not sh.anchored, "golpear lo acerca a la grieta")
	sh.pulled(lv.hal)
	_check(sh.anchored and lv._anchored == 1 and not lv.targets.has(sh), "el gancho lo ancla")
	var fresh: Array = lv.shards.filter(func(x: Node) -> bool: return not x.anchored)
	_check(fresh.is_empty() or fresh[0].speed >= lv.SHARD_SPEED, "los restos derivan deprisa")
	for i in lv.SHARDS_LOST_MAX:
		lv._shard_lost(null)
	_check(lv._anchored == 0 and lv._drifted == 0, "perder tres restos reinicia el anclaje")
	await _unload(lv)
	# prueba conjunta: vuelo en solitario y diálogo al llegar a la estación
	_case = "cap3 conjunta"
	lv = await _load("res://scenes/Cap03.tscn", "cap3")
	lv.debug_phase("conjunta")
	await _frames(5)
	_check(lv._npcs.is_empty() and lv.hal.guided, "en el vuelo no hay escolta: Hal vuela solo")
	lv._station_inside()
	await _frames(3)
	var kw2: Node = lv._kw()
	_check(lv.cine.active, "al llegar a la estación hablan")
	_check(kw2 != null and kw2.hover, "Kilowog sigue en el aire dentro de la estación")
	await _unload(lv)
	# simulador: Kilowog ya vuela al abrir la sección
	_case = "cap3 Kilowog en el aire"
	lv = await _load("res://scenes/Cap03.tscn", "cap3")
	lv.debug_phase("nucleo")
	await _frames(3)
	var kw3: Node = lv._kw()
	_check(kw3 != null and kw3.hover, "Kilowog vuela desde el inicio de la sección")
	await _unload(lv)


## Módulos de Prioridad 1 (`scripts/sistemas/`), probados sobre un escenario vacío.
func _test_sistemas() -> void:
	var lv: Node = await _load("res://scenes/Cap03.tscn", "cap3")
	await _wait_until(func() -> bool:
		if lv.cine.active:
			lv.cine.skip()
		return not lv.cine.active, 4.0)
	lv.clear_stage()
	lv.stage("oa", 4000, 500.0, 150.0)
	lv._goal_check = Callable()
	await _frames(2)
	await _seconds(2.0)
	var h: Hal = lv.hal
	# construcciones: brecha, contención y ancla
	_case = "sistemas construcciones"
	var br: Construcciones.Brecha = Construcciones.brecha(lv, 1500.0, 1700.0, 2, 0.2)
	var crossed: Array = [0]
	br.on_done = func() -> void: crossed[0] = 1
	await _seconds(0.3)
	_check(br.crossed == 0 and not br.bridged(), "brecha: sin puente no cruza nadie")
	lv.spawn_platform(1600.0, 150.0)
	await _seconds(0.8)
	_check(br.crossed == 2 and crossed[0] == 1, "brecha: con puente cruzan todos (%d)" % br.crossed)
	var co: Construcciones.Contencion = Construcciones.contencion(lv, 2400.0, 120.0, 1.0, 30.0)
	h.wx = 2300.0
	h.wz = 120.0
	h.alt = 0.0
	h.shielding = true
	await _seconds(1.3)
	_check(co.done, "contención: el escudo al lado la estabiliza")
	h.shielding = false
	var an: Construcciones.Ancla = Construcciones.ancla(lv, 1000.0, 120.0, 200.0, 1400.0, 0.0)
	var pushed: Array = [0]
	an.on_push = func(_x: Node2D) -> void: pushed[0] += 1
	an.take_hit({"dmg": 8.0, "c": 0})
	_check(an.wx > 1100.0 and pushed[0] == 1, "ancla: golpear la acerca al peligro")
	an.pulled(h)
	_check(an.anchored and not lv.targets.has(an), "ancla: el gancho la sujeta")
	var lostp: Construcciones.Ancla = Construcciones.ancla(lv, 1360.0, 120.0, 200.0, 1400.0, 200.0)
	await _seconds(0.5)
	_check(not is_instance_valid(lostp) or lostp.lost, "ancla: si llega al peligro se pierde")
	# vuelo: circuito con maniobras
	_case = "sistemas vuelo"
	var ci: Vuelo.Circuito = Vuelo.circuito(lv, [[800.0, 130.0, 300.0, "aro"], [1200.0, 130.0, 400.0, "bajo"], [1600.0, 130.0, 300.0, "alto"]], 20.0)
	h.wz = 130.0
	h.alt = 300.0
	h.wx = 760.0
	await _frames(2)
	h.wx = 840.0
	await _frames(2)
	_check(ci.idx == 1 and ci.running, "circuito: aro cruzado a su altura")
	h.alt = 500.0
	h.wx = 1240.0
	await _frames(2)
	_check(ci.idx == 1, "circuito: pasar por encima de una barrera baja no cuenta")
	h.wx = 1160.0
	await _frames(2)
	h.alt = 250.0
	h.wx = 1240.0
	await _frames(2)
	_check(ci.idx == 2, "circuito: por debajo sí cuenta")
	h.alt = 360.0
	h.wx = 1640.0
	await _frames(2)
	_check(ci.done, "circuito: muro superado por encima, completo")
	var ct: Vuelo.Circuito = Vuelo.circuito(lv, [[3000.0, 130.0, 300.0], [3400.0, 130.0, 300.0]], 0.3)
	h.wx = 2960.0
	await _frames(2)
	h.wx = 3040.0
	await _seconds(0.5)
	_check(ct.idx == 0 and ct.fails == 1, "circuito: sin tiempo se reinicia")
	# investigación: pulso del escáner y rastros
	_case = "sistemas investigación"
	h.wx = 2000.0
	h.wz = 120.0
	h.alt = 0.0
	var ra: Investigacion.Rastreo = Investigacion.pista(lv, [[2200.0, 120.0, "huella"], [3500.0, 120.0, "lejos"]], 600.0)
	await _seconds(0.3)
	_check(not ra.traces[0].revealed, "rastro oculto antes del pulso")
	await _seconds(1.2)
	_check(ra.traces[0].revealed and not ra.traces[1].revealed, "el pulso revela solo lo cercano")
	h.wx = 2200.0
	await _seconds(1.5)
	_check(ra.found == 1, "analizar de cerca lo registra")
	# entorno: puzle en orden
	_case = "sistemas entorno"
	var pz: Entorno.Puzle = Entorno.puzle(lv, [[1000.0, 100.0, 0.0, [Entorno.CANON]], [1200.0, 100.0, 0.0, [Entorno.GANCHO]]], "orden")
	pz.nodes[0].take_hit({"c": Entorno.PUNO})
	_check(not pz.nodes[0].lit, "nodo: la construcción equivocada no lo enciende")
	pz.nodes[1].pulled(h)
	_check(not pz.nodes[1].lit and pz.resets == 1, "puzle en orden: fuera de turno se reinicia")
	pz.nodes[0].take_hit({"c": Entorno.CANON})
	pz.nodes[1].pulled(h)
	await _frames(2)
	_check(pz.done, "puzle en orden: resuelto")
	var pt: Entorno.Puzle = Entorno.puzle(lv, [[2600.0, 100.0, 0.0, [Entorno.ESCUDO]]], "todos")
	h.wx = 2580.0
	h.wz = 100.0
	h.shielding = true
	await _frames(3)
	h.shielding = false
	_check(pt.done, "nodo de ESCUDO: se enciende cubriéndolo")
	# combate: desarme y captura
	_case = "sistemas captura"
	var ar: Captura.Armado = Captura.armado(lv, 3000.0, 120.0)
	await _frames(2)
	ar.take_hit({"c": 0, "dmg": 30.0})
	_check(ar.state == "armado", "armado: el puño choca con la guardia")
	ar.take_hit({"c": 1, "dmg": 12.0})
	_check(ar.state == "desarmado", "la ESPADA lo desarma")
	ar.pulled(h)
	_check(ar.state == "capturado" and Captura.capturados([ar]) == 1 and not lv.targets.has(ar), "el GANCHO lo captura")
	var ar2: Captura.Armado = Captura.armado(lv, 3300.0, 120.0)
	await _frames(2)
	ar2.pulled(h)
	_check(ar2.state == "desarmado", "el GANCHO a distancia también desarma")
	ar2.take_hit({"c": 0, "dmg": 40.0, "dir": 1})
	_check(ar2.state == "capturado", "desarmado y sin aguante: capturado")
	# NPC: supervisión en vuelo
	_case = "sistemas supervisión"
	var kw: Node2D = lv.npc("kilowog", 1000.0, 100.0)
	var vg: Supervision.Vigia = Supervision.vigilar(lv, kw, 300.0, 300.0)
	h.wx = 1800.0
	h.alt = 0.0
	await _seconds(2.5)
	_check(kw.alt > 200.0 and absf(kw.wx - h.wx) < 650.0 and kw.facing == (1 if h.wx > kw.wx else -1), "vigía: vuela, sigue y mira a Hal")
	vg.remark("t_rm", "KILOWOG", "Prueba.")
	_check(lv._lines_said.has("t_rm"), "vigía: comenta una vez")
	vg.land()
	await _seconds(1.0)
	_check(kw.alt < 5.0 and not kw.hover, "vigía: aterriza")
	await _unload(lv)


# ------------------------------------------------------------ audio

## Gestor de música: buses, catálogo, que no reinicie el mismo tema, fundidos cruzados
## (sin cortes secos), recuperación de un tema que se apagaba, capas por intensidad,
## secciones y compatibilidad de Sfx.music con los nombres antiguos.
func _test_audio() -> void:
	_case = "audio buses"
	for b: StringName in [BusesAudio.MUSICA, BusesAudio.SFX, BusesAudio.UI, BusesAudio.AMBIENTE]:
		_check(AudioServer.get_bus_index(b) >= 0, "falta el bus %s" % b)
	_check(AudioServer.get_bus_send(AudioServer.get_bus_index(BusesAudio.UI)) == BusesAudio.SFX, "UI envía a SFX")
	_check(AudioServer.get_bus_send(AudioServer.get_bus_index(BusesAudio.AMBIENTE)) == BusesAudio.SFX, "Ambiente envía a SFX")
	var d := DirectorMusical.new(BusesAudio.MUSICA, MapaMusical.TEMAS)
	add_child(d)
	_case = "audio catálogo"
	for t: String in MapaMusical.TEMAS:
		_check(not d._montar(t).is_empty(), "el tema %s tiene archivos" % t)
	for t: String in MapaMusical.AMBIENTES:
		_check(not Sfx.ambiente._montar(t).is_empty(), "el ambiente %s tiene archivo" % t)
	for cap: int in MapaMusical.FASES:
		for f: String in MapaMusical.FASES[cap]:
			var c: Dictionary = MapaMusical.cue(cap, f)
			_check(MapaMusical.TEMAS.has(String(c.get("tema", ""))), "cap%d %s: tema válido" % [cap, f])
	var comb: Dictionary = d._montar("combate")
	_check(comb["stream"] is AudioStreamInteractive and (comb["capas"] as Dictionary).size() == 5, "combate: secciones y 5 capas")
	var inter := comb["stream"] as AudioStreamInteractive
	_check(inter.has_transition(0, 1) and inter.get_transition_fade_mode(0, 1) == AudioStreamInteractive.FADE_DISABLED
		and inter.get_transition_from_time(0, 1) == AudioStreamInteractive.TRANSITION_FROM_TIME_END, "encadenado sin bache: a → b al final, sin fundido")
	_check(d._montar("korugar")["stream"] is AudioStreamSynchronized, "korugar usa las capas de tensión")
	_case = "audio no reinicia"
	_check(d.reproducir("combate", 0.2), "arranca combate")
	var j: AudioStreamPlayer = d.jugador_activo()
	var n: int = d.reproducciones
	await _seconds(0.3)
	_check(not d.reproducir("combate", 0.2), "pedir el mismo tema no es un cambio")
	_check(d.reproducciones == n and d.jugador_activo() == j and j.playing, "no reinicia la pista")
	d.reproducir("combate", 0.2, 0.2)
	_check(d.reproducciones == n and is_equal_approx(d.intensidad, 0.2), "solo ajusta la intensidad")
	_case = "audio fundido"
	_check(d.reproducir("exploracion", 0.6), "cambia a exploración")
	_check(d.en_fundido() and d.jugador_activo() != j, "otra pista, con fundido")
	await _seconds(0.25)
	var pc: float = d.peso_de("combate")
	var pe: float = d.peso_de("exploracion")
	_check(pc > 0.05 and pc < 0.95 and pe > 0.05 and pe < 0.95, "a mitad: los dos suenan (%.2f / %.2f)" % [pc, pe])
	await _seconds(0.6)
	_check(d.peso_de("combate") == 0.0 and not j.playing, "combate termina apagado")
	_check(is_equal_approx(d.peso_de("exploracion"), 1.0) and not d.en_fundido(), "exploración a pleno")
	_case = "audio recuperar"
	d.reproducir("cierre", 0.6)
	await _seconds(0.2)
	var n2: int = d.reproducciones
	d.reproducir("exploracion", 0.6)
	_check(d.reproducciones == n2 and d.tema_actual == "exploracion", "vuelve al tema que se apagaba sin reiniciarlo")
	d.detener(0.3)
	await _seconds(0.5)
	_check(d.tema_actual == "" and d.peso_de("exploracion") == 0.0 and d.peso_de("cierre") == 0.0, "detener apaga todo")
	_case = "audio capas"
	d.reproducir("combate", 0.0, 0.0)
	var cp: Dictionary = d.capas()
	_check(is_equal_approx(float(cp["base"]), 1.0) and float(cp["melodia"]) == 0.0, "intensidad 0: solo la base")
	d.set_intensidad(1.0, 0.2)
	await _seconds(0.35)
	_check(is_equal_approx(float(d.capas()["melodia"]), 1.0), "intensidad 1: entra el motivo")
	d.forzar_capa("ritmo", false, 0.0)
	_check(float(d.capas()["ritmo"]) == 0.0, "capa forzada apagada")
	d.liberar_capas(0.0)
	_check(is_equal_approx(float(d.capas()["ritmo"]), 1.0), "capa liberada")
	_check(d.cambiar_seccion("b") and d.seccion_actual == "b", "cambio de sección")
	_check(not d.cambiar_seccion("zz"), "sección inexistente")
	d.detener(0.0)
	d.queue_free()
	_case = "audio Sfx"
	Sfx.music("musica_combate", 0.0)
	_check(Sfx.musica.tema_actual == "combate", "alias musica_combate → combate")
	var r: int = Sfx.musica.reproducciones
	Sfx.music("musica_combate")
	_check(Sfx.musica.reproducciones == r, "Sfx.music no reinicia el mismo tema")
	Sfx.tema("combate", 0.5, 0.0)
	Sfx.amenaza(3)
	_check(is_equal_approx(Sfx.musica.intensidad, 0.8), "la amenaza sube la intensidad")
	Sfx.amenaza(0)
	Sfx.amenaza(2)
	Sfx.amenaza(0)
	_check(is_equal_approx(Sfx.musica.intensidad, 0.8), "no baja en cuanto cae un enemigo (histéresis)")
	await _seconds(Sfx.AMENAZA_ESPERA_BAJAR + 0.3)
	Sfx.amenaza(0)
	_check(is_equal_approx(Sfx.musica.intensidad, 0.5), "y baja cuando la zona sigue despejada")
	Sfx.ambient("")
	Sfx.cue_fase(6, "palacio")
	_check(Sfx.musica.tema_actual == "korugar" and is_equal_approx(Sfx.musica.intensidad, 0.9), "fase con tema e intensidad")
	_check(Sfx.ambiente.tema_actual == "amb_korugar", "ambiente del capítulo")
	Sfx.cue_fase(6, "huida")
	_check(Sfx.musica.tema_actual == "crisis" and Sfx.ambiente.tema_actual == "amb_korugar", "la fase siguiente cambia el tema y mantiene el ambiente")
	Sfx.music("", 0.0)
	Sfx.ambient("", 0.0)
	_check(Sfx.musica.tema_actual == "" and Sfx.ambiente.tema_actual == "", "Sfx.music(\"\") apaga")
