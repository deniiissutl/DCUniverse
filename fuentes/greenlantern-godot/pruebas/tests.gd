extends Node
## Pruebas automáticas de lógica (sin plugins): cargan las escenas reales y
## comprueban combate, estados, límites del mapa y progresión de capítulo.
##   Godot_console.exe --headless --path . res://pruebas/Tests.tscn
## Solo algunas: `-- solo=cap4_llegada,kilowog_reposo` (nombre de la función sin `_test_`).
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
	var solo: String = ""
	for a in OS.get_cmdline_user_args():
		if a.begins_with("solo="):
			solo = a.substr(5)
	if solo == "":
		await _todas()
	else:
		for n in solo.split(","):
			if not has_method("_test_" + n):
				_check(false, "no existe la prueba «%s»" % n)
				continue
			await call("_test_" + n)
	_case = "errores de script"
	_check(_log.script_errors == 0, "%d SCRIPT ERROR durante la batería" % _log.script_errors)
	OS.remove_logger(_log)
	if _fails == 0:
		print("TESTS OK %d" % _checks)
		get_tree().quit(0)
	else:
		print("TESTS FALLIDOS %d de %d" % [_fails, _checks])
		get_tree().quit(1)


func _todas() -> void:
	_test_overlap()
	_test_difficulty()
	_test_hal_piezas_y_constructos()
	_test_poses_apoyadas()
	_test_retrato_sustituto()
	await _test_coloso_targets()
	await _test_hurt_and_retry()
	await _test_comms_wait_for_cinematic()
	await _test_hud_cartelas()
	await _test_dispositivo_estable()
	await _test_ambiente()
	await _test_luz_contorno()
	await _test_telon_con_rotulo()
	await _test_soldado_piezas()
	await _test_guardia_piezas()
	await _test_orvak_piezas()
	await _test_drones_korugar()
	await _test_vecinos_piezas()
	await _test_linternas_oa()
	await _test_operadores_oa()
	await _test_comensales_korugar()
	await _test_retratos_korugar()
	await _test_portraits()
	await _test_estela_zona()
	_test_kilowog_reposo()
	_test_montados_articula()
	_test_reparto_reposo()
	_test_chp_flota()
	_test_reparto_altura()
	await _test_chp_cartel()
	await _test_cap4_llegada()
	await _test_cap4_kilowog_observa()
	await _test_cap4_constructos()
	await _test_chapter_phases()
	await _test_bounds()
	await _test_shift_world()
	await _test_crash()
	await _test_intro()
	_test_new_suelto()
	await _test_aerodromo()
	await _test_aerodromo_paseo()
	await _test_aerodromo_salida()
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
	_test_hud_mipmaps()
	await _test_escena_saltada()
	await _test_aros_retirados()
	await _test_golpes_de_otra_fase()
	await _test_cap4_relevos()
	await _test_retrato_y_cuadro()
	await _test_fundido_en_pausa()
	await _test_crucero()
	await _test_hub()
	await _test_rescate()
	_test_expedientes()
	await _test_cap5_oa()
	await _test_cap5_patrulla()
	await _test_cap5_aros()
	await _test_cap5_clic_derecho()
	await _test_cap5_rescate()
	await _test_cap5_secundarias()
	await _test_cap5_controles()
	await _test_cap5_amarres()
	await _test_cap5_recuerdos()
	await _test_cap5_prologo()
	await _test_viaje()
	await _test_viaje_cap5()
	await _test_menu_operaciones()
	_test_cap6_guion()
	await _test_cap6_llegada()
	await _test_cap6_ciudad()
	await _test_cap6_saltar_en_fundido()
	await _test_cap6_puntos_seguros()
	await _test_vigilancia()
	await _test_cap6_instalacion()
	await _test_cap6_emboscada()
	await _test_cap6_katma()
	await _test_cap6_escuadra()
	await _test_cap6_comandante()
	await _test_cap6_final()
	await _test_cap7_guion()
	await _test_cap7_refugio()
	await _test_cap7_convoy()
	await _test_cap7_registros()
	await _test_cap7_pabellones()
	await _test_cap7_galeria()
	await _test_escudo_esfera()
	await _test_cap7_liberar()
	await _test_cap7_delatan()
	await _test_cap7_guardia()
	await _test_cap7_general()
	await _test_cap7_final()
	await _test_vigilancia_ruido()
	await _test_vigilancia_acumulada()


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


## Poses de suelo: la cadera y los pies apoyan a la vez, nada cuelga bajo el suelo, y las
## piezas de los brazos se importan con mipmaps (sin ellos se puntean al reducirse).
func _test_poses_apoyadas() -> void:
	_case = "poses apoyadas"
	var casos: Array = [[AbinRig.new(), AbinRig.POSES["sentado"]], [AbinRig.new(), AbinRig.POSES["ofrece"]],
		[AbinRig.new(), AbinRig.POSES["muere"]], [HalRig.new(), Hal.POSES["down"]]]
	for c: Array in casos:
		var r: HalRig = c[0]
		r.set_pose(c[1], 100.0)
		r.snap_pose()
		r._compute_joints()
		var cadera: float = (r.J["pelvis"] as Vector2).y
		_check(cadera > -20.0 and cadera < -8.0, "cadera a %.1f del suelo" % cadera)
		for k: String in ["l_foot", "r_foot", "l_hand", "r_hand"]:
			_check((r.J[k] as Vector2).y <= 1.0, "%s bajo el suelo (%.1f)" % [k, (r.J[k] as Vector2).y])
		r.free()
	for dir: String in ["hal", "hal_piloto", "abin_sur"]:
		for part: String in HalRig.PIEZAS.keys():
			var t: Texture2D = load("res://assets/art/%s/%s.png" % [dir, part])
			_check(t != null and t.get_image().has_mipmaps(), "%s/%s sin mipmaps: reimportar" % [dir, part])


func _test_hal_piezas_y_constructos() -> void:
	_case = "piezas de Hal y constructos"
	for part in HalRig.PIEZAS.keys():
		_check(ResourceLoader.exists("res://assets/art/hal/%s.png" % part), "falta la pieza %s" % part)
	_check(HalRig.PIEZAS.has("forearm_l") and HalRig.PIEZAS.has("upper_arm_l"), "brazo izquierdo propio")
	var ab := AbinRig.new()
	var ln := LanternRig.new()
	_check(not ln.piezas and not ln.ropa_png, "un Linterna sin configurar y los civiles siguen en vectores")
	# Abin Sur: piezas propias; cuando el anillo lo deja, su mano se queda sin él
	_check(ab.piezas and ab.carpeta == "abin_sur", "Abin usa sus piezas")
	for part in HalRig.PIEZAS.keys():
		_check(ab._tex_pieza(part) == RigBase.sprite("res://assets/art/abin_sur/%s.png" % part), "Abin: pieza propia %s" % part)
		_check(PiezasLanterns.ANCLAS[HalRig.ROPA].has(part) and ResourceLoader.exists("res://assets/art/%s/%s.png" % [HalRig.ROPA, part]), "mono de piloto: pieza %s" % part)
	var con_anillo: Texture2D = ab._tex_pieza("forearm")
	ab.wears_ring = false
	_check(ab._tex_pieza("forearm") != null and ab._tex_pieza("forearm") != con_anillo, "Abin sin anillo en la mano")
	var hp := HalRig.new()
	hp.suited = false
	_check(hp._ropa(), "Hal sin traje usa las piezas del mono de piloto")
	hp.piezas = false
	_check(not hp._ropa(), "sin piezas vuelve al mono vectorial")
	hp.free()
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

## Kilowog de pie baja los brazos (ajuste propio de la pose de reposo), sin tocar la pose
## común ni las demás poses.
func _test_kilowog_reposo() -> void:
	_case = "Kilowog en reposo"
	var kw := LanternRig.new().setup("kilowog")
	var si := LanternRig.new().setup("sinestro")
	var idle: Dictionary = Hal.POSES["idle"]
	kw.set_pose(idle)
	si.set_pose(idle)
	for k: String in ["l_sh", "r_sh"]:
		_check(float(kw.target_pose[k]) < float(idle[k]), "brazo más bajo en reposo (%s)" % k)
		_check(is_equal_approx(float(si.target_pose[k]), float(idle[k])), "los demás no cambian (%s)" % k)
	for p: String in ["ready", "jab_r", "hover"]:
		kw.set_pose(Hal.POSES[p])
		_check(is_equal_approx(float(kw.target_pose["r_sh"]), float(Hal.POSES[p]["r_sh"])), "la pose %s no cambia" % p)
	kw.free()
	si.free()


## Kilowog y G'nort, montados a mano: de pie, cada pieza donde la puso el montaje; al moverse, antebrazo y
## espinilla siguen en su codo y su rodilla, las botas no se hunden y el cañón apunta con la pose.
func _test_montados_articula() -> void:
	for look: String in LanternRig.ARTICULA:
		_articulado(look)
	_case = "Kilowog articulado"
	var kw := LanternRig.new().setup("kilowog")
	kw.cannon_k = 1.0
	kw.set_pose({"lean": 0.0, "r_sh": 0.9, "r_el": 0.1}, 100.0)
	kw.snap_pose()
	kw._compute_joints()
	var dir: Vector2 = (kw.J["muzzle"] as Vector2) - (kw.J["r_hand"] as Vector2)
	_check(absf(dir.angle_to(RigBase.limb_dir(1.0))) < 0.03, "el cañón apunta con la pose")
	for t: String in ["kilowog/forearm", "kilowog/torso", "kilowog/boot", "gnort/thigh", "gnort/shin"]:
		_check(RigBase.sprite("res://assets/art/%s__flex.png" % t) != null and RigBase.sprite("res://assets/art/%s__flex__halo.png" % t) != null, "%s de flexión con su aura" % t)
	# el rayo de un aliado sale de donde quedará el anillo, no de la mano aún caída
	kw.cannon_k = 0.0
	add_child(kw)
	kw.set_pose(Hal.POSES["idle"], 100.0)
	kw.snap_pose()
	kw._compute_joints()
	kw.set_pose(Hal.POSES["cast"], 40.0)
	var destino: Vector2 = kw.joint_destino("r_hand", -1)
	_check(kw.joint_global("r_hand").distance_to(destino) > 20.0, "la mano aún no ha subido")
	kw.snap_pose()
	kw._compute_joints()
	_check(kw.joint_global("r_hand").distance_to(destino) < 0.5, "destino de la mano")
	var ari := LanternRig.new().setup("arisia")
	ari.set_pose(Hal.POSES["kneel"], 100.0)
	ari.snap_pose()
	ari._compute_joints()
	_check(ari._tramos.is_empty() and ari._flex.is_empty(), "el resto del reparto no cambia")
	kw.free()
	ari.free()

func _articulado(look: String) -> void:
	_case = "%s articulado" % look
	var kw := LanternRig.new().setup(look)
	var art: Dictionary = LanternRig.ARTICULA[look]
	kw.set_pose(Hal.POSES["idle"], 100.0)
	kw.snap_pose()
	kw._compute_joints()
	var base: Dictionary = kw._base
	for s: String in ["r", "l"]:
		var hombro: Vector2 = base["shoulder" if s == "r" else "hombro_l"]
		for e: Array in [["upper_arm_", hombro, base[s + "_elbow"]], ["forearm_", base[s + "_elbow"], base[s + "_hand"]],
				["thigh_", base["cadera_" + s], base[s + "_knee"]], ["shin_", base[s + "_knee"], base[s + "_foot"]]]:
			if not kw._tramos.has(e[0] + s):
				continue   # se queda en las articulaciones de la pose
			var t: Array = kw._tramos[e[0] + s]
			_check((t[0] as Vector2).distance_to(e[1]) < 0.01 and (t[1] as Vector2).distance_to(e[2]) < 0.01, "%s%s en su sitio de pie" % [e[0], s])
	_check(kw._flex.values().max() < 0.01, "de pie, las piezas del montaje")
	for p: String in ["ready", "jab_r", "jab_l", "big", "slam", "kneel", "block", "hover", "fly"]:
		kw.set_pose(Hal.POSES[p], 100.0)
		kw.snap_pose()
		kw._compute_joints()
		for s: String in ["r", "l"]:
			var rod: Vector2 = art["rodilla_" + s]
			if art.has("codo_" + s):
				_check(absf((kw._tramos["forearm_" + s][0] as Vector2).distance_to(kw.J[s + "_elbow"]) - (art["codo_" + s] as Vector2).distance_to(base[s + "_elbow"])) < 0.2, "%s: antebrazo %s en su codo" % [p, s])
			_check(absf((kw._tramos["shin_" + s][0] as Vector2).distance_to(kw.J[s + "_knee"]) - rod.distance_to(base[s + "_knee"])) < 0.2, "%s: espinilla %s en su rodilla" % [p, s])
			_check(absf((kw.J[s + "_knee"] as Vector2).distance_to(kw.J["cadera_" + s]) - rod.distance_to(base["cadera_" + s])) < 0.2, "%s: muslo %s de su largo" % [p, s])
			if p != "hover" and p != "fly":
				_check((kw.J[s + "_foot"] as Vector2).y < 1.5, "%s: pie %s sin hundirse (%.1f)" % [p, s, (kw.J[s + "_foot"] as Vector2).y])
	kw.free()


## Arisia de pie con las manos junto al muslo; G'nort, más bajo que Hal y con las dos patas
## planas en el suelo.
func _test_reparto_reposo() -> void:
	_case = "Arisia y G'nort en reposo"
	var idle: Dictionary = Hal.POSES["idle"]
	var ari := LanternRig.new().setup("arisia")
	ari.set_pose(idle)
	for lado: String in ["l", "r"]:
		var antebrazo: float = float(ari.target_pose["lean"]) + float(ari.target_pose[lado + "_sh"]) + float(ari.target_pose[lado + "_el"])
		_check(antebrazo < 0.25, "antebrazo %s de Arisia casi vertical (%.2f rad)" % [lado, antebrazo])
	ari.set_pose(Hal.POSES["jab_r"])
	_check(is_equal_approx(float(ari.target_pose["r_sh"]), float(Hal.POSES["jab_r"]["r_sh"])), "Arisia: el golpe no cambia")
	var gn := LanternRig.new().setup("gnort")
	var chp := LanternRig.new().setup("chp")
	_check(gn.size_mul > chp.size_mul, "G'nort es mayor que Ch'p (%.2f)" % gn.size_mul)
	gn.set_pose(idle, 100.0)
	gn.snap_pose()
	gn._compute_joints()
	for lado: String in ["l", "r"]:
		var rodilla: Vector2 = gn.J[lado + "_knee"]
		var pie: Vector2 = gn.J[lado + "_foot"]
		_check(absf(rodilla.x - pie.x) < 0.1, "G'nort: espinilla %s vertical, pata plana" % lado)
		# 0,5: el lean del torso mueve cada cadera una fracción de unidad (menos de un píxel)
		_check(absf(pie.y) < 0.5, "G'nort: pata %s en el suelo (%.2f)" % [lado, pie.y])
	ari.free()
	gn.free()
	chp.free()


## Ch'p no toca el suelo en ninguna pose de pie ni al caminar: flota con vaivén.
func _test_chp_flota() -> void:
	_case = "Ch'p flota"
	var chp := LanternRig.new().setup("chp")
	var andar := {"lean": 0.08, "head": -0.04, "l_sh": -0.4, "l_el": 0.4, "r_sh": 0.4, "r_el": 0.4,
		"l_hip": 0.45, "l_knee": 0.1, "r_hip": -0.45, "r_knee": 0.8, "drop": 0.0}
	for p: Dictionary in [Hal.POSES["idle"], Hal.POSES["ready"], Hal.POSES["kneel"], andar]:
		chp.set_pose(p, 100.0)
		chp.snap_pose()
		for k: String in ["l_hip", "l_knee", "r_hip", "r_knee", "drop"]:
			_check(is_equal_approx(float(chp.target_pose[k]), float(Hal.POSES["hover"][k])), "piernas de vuelo (%s)" % k)
		var alturas: Array = []
		for i in 12:
			chp._t = i * 0.25
			chp._compute_joints()
			var bajo: float = maxf((chp.body_xf * (chp.J["l_foot"] as Vector2)).y, (chp.body_xf * (chp.J["r_foot"] as Vector2)).y)
			alturas.append(bajo)
		_check(float(alturas.max()) < -15.0, "los pies no llegan al suelo (%.1f)" % float(alturas.max()))
		_check(float(alturas.max()) - float(alturas.min()) > 3.0, "vaivén en el aire")
	chp.set_pose(Hal.POSES["fly"], 100.0)
	_check(is_equal_approx(float(chp.target_pose["l_knee"]), float(Hal.POSES["fly"]["l_knee"])), "la pose de vuelo no cambia")
	chp.free()


## Alturas medidas sobre los píxeles de las piezas, con Hal como referencia: G'nort casi a la
## par y con las patas en el suelo; Ch'p flotando con el cuerpo a la altura del pecho de Hal.
func _test_reparto_altura() -> void:
	_case = "Altura de G'nort y Ch'p frente a Hal"
	var medidor: Node = (load("res://herramientas/reparto_rigs.gd") as GDScript).new()
	var hal := HalRig.new()
	var gn := LanternRig.new().setup("gnort")
	var chp := LanternRig.new().setup("chp")
	var m: Array = []
	for r: HalRig in [hal, gn, chp]:
		r.set_pose(Hal.POSES["idle"], 100.0)
		r.snap_pose()
		r._compute_joints()
		m.append(medidor.call("_medir", r))  # Vector2(y más alta, y más baja); suelo = 0
	var alto_hal: float = (m[0] as Vector2).y - (m[0] as Vector2).x
	var alto_gn: float = (m[1] as Vector2).y - (m[1] as Vector2).x
	var centro_chp: float = -((m[2] as Vector2).x + (m[2] as Vector2).y) * 0.5 / alto_hal
	var cima_chp: float = -(m[2] as Vector2).x / alto_hal
	print("  alturas: Hal %.0f (bajo %.1f), G'nort %.0f (bajo %.1f), Ch'p centro %.2f cima %.2f" % [alto_hal, (m[0] as Vector2).y, alto_gn, (m[1] as Vector2).y, centro_chp, cima_chp])
	_check(alto_gn / alto_hal > 0.9 and alto_gn / alto_hal < 1.0, "G'nort casi a la par de Hal (%.2f)" % (alto_gn / alto_hal))
	_check(absf((m[1] as Vector2).y - (m[0] as Vector2).y) < 5.0, "G'nort pisa donde pisa Hal")
	_check(centro_chp > 0.62 and centro_chp < 0.8, "Ch'p a la altura del pecho (%.2f)" % centro_chp)
	_check(cima_chp < 1.02, "Ch'p no sobresale por encima de Hal (%.2f)" % cima_chp)
	# en vuelo (el actor ya lo sube) la flotación no se suma
	chp.altura_actor = 200.0
	chp._compute_joints()
	_check((medidor.call("_medir", chp) as Vector2).y > -12.0, "en vuelo no se suma la flotación")
	for n: Node in [medidor, hal, gn, chp]:
		n.free()


## Llegada a la estación del Capítulo 4: frenada continua (sin saltos de velocidad, de giro
## ni de estación), Sinestro no retrocede y los dos acaban de pie en la cubierta.
func _test_cap4_llegada() -> void:
	# Hal en su sitio, rezagado y alto, y adelantado y bajo: [x respecto a la cámara guiada, altura]
	for caso: Array in [[-450.0, 400.0], [-760.0, 740.0], [520.0, 60.0]]:
		await _llegada_cap4(caso[0], caso[1])
	# saltar la escena en plena frenada deja a los dos ya posados
	_case = "cap4 llegada saltada"
	var lv: Node = await _load("res://scenes/Cap04.tscn", "cap4")
	lv.debug_phase("llegada")
	await _seconds(0.3)
	lv.phase_t = 15.0
	await _seconds(0.4)
	lv.cine.skip()
	await _frames(3)
	_check(lv.hal.alt <= 0.5 and lv.hal.state == "free" and lv.sinestro.alt <= 0.5, "saltar la llegada los deja en la cubierta")
	_check(absf(lv.sinestro.wx - lv.hal.wx) < 600.0, "y juntos")
	await _unload(lv)


## Entrenamiento del Capítulo 4: Kilowog no sigue a Hal, y comenta los eventos del ejercicio
## solo con la radio libre y pasada su espera.
func _test_cap4_kilowog_observa() -> void:
	_case = "cap4 Kilowog observador"
	var lv: Node = await _load("res://scenes/Cap04.tscn", "cap4")
	lv.cine.skip()
	await _frames(3)
	var h: Hal = lv.hal
	var kw: Node2D = lv.kilowog
	var sitio := Vector2(kw.wx, kw.wz)
	lv._drop_t = 99.0
	for x: float in [2600.0, 1200.0]:
		h.wx = x
		h.alt = 320.0
		await _seconds(0.8)
	_check(sitio.is_equal_approx(Vector2(kw.wx, kw.wz)) and kw.alt == 0.0 and not kw.hover, "Kilowog no se mueve de su sitio")
	_check(kw.facing == 1, "y mira hacia el entrenamiento")
	h.alt = 0.0
	# con la frase de la estación en pantalla, el comentario se descarta
	lv.hud.clear_comms()
	lv.say("KILOWOG", "Primera.", 3.0)
	lv._kw_espera = 0.0
	h.invuln = 0.0
	h.hurt({"dmg": 1.0, "dir": 1})
	_check(lv.hud._lines.size() == 1, "no pisa ni encola sobre otra frase")
	# radio libre: comenta el golpe, y el siguiente evento espera
	lv.hud.clear_comms()
	h.invuln = 0.0
	h.hurt({"dmg": 1.0, "dir": 1})
	_check(lv.hud._lines.size() == 1 and lv.hud._lines[0][0] == "KILOWOG", "comenta un golpe recibido")
	lv.hud.clear_comms()
	lv._al_caer_carga(true)
	_check(lv.hud._lines.is_empty(), "respeta la espera entre comentarios")
	# una carga de verdad, sin escudo: llega por el aviso de drop_block
	lv._kw_espera = 0.0
	h.invuln = 9.0
	h.shielding = false
	lv._drop_t = 0.0
	await _seconds(1.9)
	_check(lv.hud._cur.size() > 0 and lv.hud._cur[0] == "KILOWOG", "comenta la carga que se estrella")
	# estación 2: derribo con blancos pendientes; estación 3: guardia
	lv._station_b()
	lv.hud.clear_comms()
	lv._kw_espera = 0.0
	lv.enemies[0].take_hit({"dmg": 9999.0, "dir": 1, "c": 3})
	_check(lv.hud._lines.size() == 1, "comenta un derribo")
	lv._station_c()
	lv.hud.clear_comms()
	lv._kw_espera = 0.0
	lv.on_guard_blocked()
	_check(lv.hud._lines.size() == 1, "comenta el golpe contra la guardia")
	# fuera del entrenamiento no comenta
	lv.debug_phase("mision")
	await _frames(3)
	lv.cine.skip()
	lv.hud.clear_comms()
	lv._kw_espera = 0.0
	lv.on_hal_hurt()
	_check(lv.hud._lines.is_empty(), "no comenta fuera del entrenamiento")
	await _unload(lv)


## Constructos de Sinestro: ordenados por profundidad (no tapan a quien pasa por delante) y con
## la placa de las columnas dentro del plano de juego.
func _test_cap4_constructos() -> void:
	_case = "cap4 constructos de Sinestro"
	var lv: Node = await _load("res://scenes/Cap04.tscn", "cap4")
	lv.debug_phase("evacuacion")
	await _frames(3)
	lv.cine.skip()
	await _frames(3)
	var fx: Node2D = lv.sinestro.get_meta("holding")
	lv.hal.wz = 200.0
	await _frames(3)
	_check(fx.z_index > lv.sinestro.z_index and fx.z_index < lv.hal.z_index, "columnas entre Sinestro y Hal (%d)" % fx.z_index)
	_check(ChapterBase.HoldFx.ALTO_PLACA < 640.0, "la placa se ve en el plano de juego")
	lv.debug_phase("cooperacion")
	await _frames(3)
	lv.cine.skip()
	lv._win_t = 3.5
	await _frames(4)
	fx = lv.sinestro.get_meta("holding")
	_check(fx.z_index > lv.gate.z_index, "la cuña se ve por delante de la compuerta (%d)" % fx.z_index)
	# derrotar a toda la oleada de un golpe también provoca la explosión que contiene Sinestro
	lv.debug_phase("combate")
	await _frames(3)
	lv.cine.skip()
	await _frames(3)
	_check(not lv._blast_done and lv.enemies_alive() == 4, "la explosión espera a la oleada")
	lv.debug_phase("matar")
	await _frames(5)
	_check(lv._blast_done and lv.cine.active, "la explosión salta aunque caigan todos a la vez")
	lv.cine.skip()
	await _frames(3)
	_check(lv.sinestro.has_meta("holding"), "Sinestro la encierra en la burbuja")
	await _unload(lv)


## Una llegada completa con Hal en `rel`/`alto` al empezar a frenar.
func _llegada_cap4(rel: float, alto: float) -> void:
	_case = "cap4 llegada (x %.0f, alt %.0f)" % [rel, alto]
	var lv: Node = await _load("res://scenes/Cap04.tscn", "cap4")
	lv.debug_phase("llegada")
	await _seconds(0.5)
	lv.phase_t = 14.0
	# a la distancia de crucero: _lead_k al máximo, como tras 15 s de vuelo
	lv._lead_k = 1.0
	var h: Hal = lv.hal
	h.wx = h.guided_cam_x + rel
	h.alt = alto
	await _seconds(0.9)
	var s: Node2D = lv.sinestro
	var giro: float = 0.0
	var atras: float = 0.0
	var salto: float = 0.0
	var estaciones: int = 0
	var prev: Array = [h.wx, s.wx, h.rig.root_rot, s.rig.root_rot, lv.cam.position.x]
	var vel: Array = []
	var t: float = 0.0
	var reloj: float = lv.phase_t
	while t < 5.0:
		await get_tree().process_frame
		# el reloj de la fase: el mismo delta con el que se han movido los personajes
		var d: float = lv.phase_t - reloj
		reloj = lv.phase_t
		t += d
		var now: Array = [h.wx, s.wx, h.rig.root_rot, s.rig.root_rot, lv.cam.position.x]
		giro = maxf(giro, maxf(absf(now[2] - prev[2]), absf(now[3] - prev[3])))
		atras = maxf(atras, maxf(prev[0] - now[0], prev[1] - now[1]))
		var v: Array = [(now[0] - prev[0]) / d, (now[1] - prev[1]) / d, (now[4] - prev[4]) / d]
		if not vel.is_empty() and d > 0.004:
			for i in 3:
				salto = maxf(salto, absf(v[i] - vel[i]))
		vel = v
		prev = now
		estaciones = maxi(estaciones, lv._decor.filter(func(n: Variant) -> bool: return is_instance_valid(n) and n is ChapterBase.StationHull).size())
	_check(giro < 0.35, "nadie se endereza de golpe (%.2f rad en un fotograma)" % giro)
	_check(atras < 1.0, "nadie retrocede al aterrizar (%.1f px)" % atras)
	_check(salto < 500.0, "frenan de forma continua (salto de %.0f px/s)" % salto)
	_check(estaciones == 1, "una sola estación a la vista (%d)" % estaciones)
	_check(h.alt <= 0.5 and h.state == "free" and not h.guided, "Hal acaba de pie en la cubierta (alt %.0f, %s)" % [h.alt, h.state])
	_check(s.alt <= 0.5 and not s.hover, "Sinestro acaba de pie en la cubierta")
	_check(s.wx > h.wx and h.wx > lv.bounds.x, "Sinestro aterriza por delante de Hal")
	lv.cine.skip()
	await _frames(3)
	_check(lv._goal_check.is_valid(), "al acabar la escena empieza el escaneo")
	await _unload(lv)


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
	await _seconds(0.5)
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


## Con una cartela en pantalla no se ven objetivo, ayudas ni selector, y una fase nueva no hereda
## la pista de la anterior.
func _test_hud_cartelas() -> void:
	_case = "cartelas y HUD"
	var lv: Node = await _load("res://scenes/Cap03.tscn", "cap3")
	lv.cine.skip()
	await _wait_until(func() -> bool: return not lv.hud.rotulo_activo(), 6.0)
	lv.hud.hint("guided")
	_check(not lv.hud.pista_vale(), "la pista de vuelo no sale a pie")
	lv.hud.hint("walk")
	_check(lv.hud.pista_vale() and lv.hud._hint_t > 6.0, "la de caminar, sí")
	lv.title_card("PRUEBA", "a", "b")
	await _seconds(0.5)
	_check(lv.hud.rotulo_activo() and not lv.hud._selector_visible(), "con cartela, sin selector")
	if not lv.cine.active:
		_check(lv.hud._root.modulate.a < 0.05, "el HUD se aparta (%.2f)" % lv.hud._root.modulate.a)
	_check(lv.hud._hint_t > 6.0, "la pista espera a que se vaya la cartela")
	lv.debug_phase("consejo" if "consejo" in lv.phases() else String(lv.phases()[1]))
	_check(lv.hud._hint_t <= 0.0 or lv.hud._hint != "walk", "la fase nueva no hereda la pista")
	await _unload(lv)


## La deriva de un stick no alterna las ayudas entre teclado y mando.
func _test_dispositivo_estable() -> void:
	_case = "dispositivo estable"
	var antes: bool = Controls.using_gamepad
	var tecla := InputEventKey.new()
	tecla.physical_keycode = KEY_D
	tecla.pressed = true
	Controls._track_device(tecla)
	_check(not Controls.using_gamepad, "una tecla pasa a teclado")
	var eje := InputEventJoypadMotion.new()
	eje.axis = JOY_AXIS_LEFT_X
	eje.axis_value = 0.7
	Controls._track_device(eje)
	_check(not Controls.using_gamepad, "un eje a la vez que la tecla no cambia las ayudas")
	Controls._tecla_ms = -100000
	Controls._track_device(eje)
	_check(Controls.using_gamepad, "sin teclado de por medio, el stick manda")
	Controls.using_gamepad = antes
	await _frames(1)


## `Ambiente` sigue al escenario: perfil por cielo y suelo, luces del decorado, fosos y nada en el espacio.
## El soldado de Korugar va por piezas: las dos manos llegan al arma en cada pose de combate, el
## esqueleto del juego no cambia y el del simulador sigue en vector.
func _test_soldado_piezas() -> void:
	_case = "soldado por piezas"
	for n: String in PiezasSoldado.ANCLAS:
		_check(RigBase.sprite(PiezasSoldado.CARPETA + n + ".png") != null, "existe la pieza %s" % n)
	var brazo: Array[Vector2] = RigBase.dos_huesos(Vector2.ZERO, Vector2(30, 20), 31.0, 29.0)
	_check(brazo[1].distance_to(Vector2(30, 20)) < 0.1 and is_equal_approx(brazo[0].length(), 31.0), "el brazo llega a su sitio sin estirarse")
	_check(is_equal_approx(brazo[0].distance_to(brazo[1]), 29.0), "ni el antebrazo")
	_check(RigBase.dos_huesos(Vector2.ZERO, Vector2(300, 0), 31.0, 29.0)[1].length() <= 60.0, "si queda lejos, se queda corto")
	for pesado: bool in [false, true]:
		var r := SoldierRig.new()
		r.heavy = pesado
		r.guard = 1.0 if pesado else 0.0
		r.uniforme_korugar()
		_check(r.piezas and r._con_piezas(), "lleva piezas")
		add_child(r)
		for p: String in Enemy.POSES:
			r.surrender = p == "surrender"
			r.set_pose(Enemy.POSES[p], 100.0)
			r.snap_pose()
			await _frames(1)
			var mano: Vector2 = r.J["r_hand"]
			await _frames(1)
			_check(mano.is_equal_approx(r.J["r_hand"]), "%s: el dibujo no mueve el esqueleto" % p)
		r.queue_free()
	var s := SoldierRig.new()
	_check(not s.piezas, "el soldado del simulador no cambia")
	s.free()


## La Guardia y Dren: piezas propias, lanza plantada en firme y a dos manos al apuntar, y una capa que
## se mueve sin romperse aunque el personaje salte de sitio.
func _test_guardia_piezas() -> void:
	_case = "guardia por piezas"
	for n: String in PiezasGuardia.ANCLAS:
		_check(RigBase.sprite(PiezasGuardia.CARPETA + n + ".png") != null, "existe la pieza %s" % n)
	for manda: bool in [false, true]:
		var quien: String = "Dren" if manda else "Guardia"
		var r := GuardiaSinestro.Rig.new()
		r.mando = manda
		r.heavy = true
		add_child(r)
		_check(r.piezas and r._con_piezas(), "%s lleva piezas" % quien)
		_check((r._pieza("torso")[0] as Texture2D).resource_path.contains("__dren") == manda, "%s con su coraza" % quien)
		_check(not r._pieza("dedos").is_empty(), "%s toma del soldado lo que no tiene" % quien)
		for p: String in Enemy.POSES:
			r.guard = 1.0 if p == "guard" else 0.0
			r.surrender = p == "surrender"
			r.set_pose(Enemy.POSES[p], 100.0)
			r.snap_pose()
			await _frames(1)
			var mano: Vector2 = r.J["r_hand"]
			await _frames(1)
			_check(mano.is_equal_approx(r.J["r_hand"]), "%s, %s: el dibujo no mueve el esqueleto" % [quien, p])
		r.surrender = false
		r.set_pose(Enemy.POSES["idle"], 100.0)
		r.snap_pose()
		await _frames(1)
		var ag: Array = r._agarre(r.pose["r_sh"])
		var pie: float = (r.J["shoulder"] as Vector2).y + (ag[0] as Vector2).y + float(ag[2]) + 54.0
		_check(absf(pie) < 1.0 and float(ag[3]) < 0.05, "%s en firme: la lanza toca el suelo (%.1f)" % [quien, pie])
		ag = r._agarre(1.55)
		_check(absf(float(ag[1])) < 0.05 and float(ag[3]) > 0.95, "%s apunta en horizontal y a dos manos" % quien)
		r.position.x += 9000.0
		await _frames(2)
		r.position.x += 30.0
		await _frames(2)
		var sana: bool = true
		for a: float in r._capa_a:
			sana = sana and is_finite(a) and a > -0.5 and a < 1.5
		_check(sana, "%s: la capa aguanta un salto de posición" % quien)
		r.queue_free()


## Orvak tiene cuerpo propio: mazo que toca el suelo en reposo y al golpear, y piezas que no
## son las de Dren. Las rejillas de calor se miran en `_test_cap7_general`.
func _test_orvak_piezas() -> void:
	_case = "orvak por piezas"
	var r := GuardiaSinestro.Rig.new()
	r.mando = true
	r.heavy = true
	r.general = true
	add_child(r)
	for n: String in ["head", "torso", "hombrera", "capa", "brasa", "forearm", "shin", "boot"]:
		_check((r._pieza(n)[0] as Texture2D).resource_path.contains("__orvak"), "%s es suya, no de Dren" % n)
	_check(r._arma() == "mazo" and not r._pieza("mazo").is_empty(), "lleva mazo")
	for p: String in Enemy.POSES:
		r.set_pose(Enemy.POSES[p], 100.0)
		r.snap_pose()
		await _frames(1)
		var mano: Vector2 = r.J["r_hand"]
		await _frames(1)
		_check(mano.is_equal_approx(r.J["r_hand"]), "%s: el dibujo no mueve el esqueleto" % p)
		if p in ["idle", "smash", "collapse"]:
			var ag: Array = r._agarre(r.pose["r_sh"])
			var ang: float = ag[1]
			var y: float = (r.J["shoulder"] as Vector2).y + (ag[0] as Vector2).y + sin(ang) * (90.0 - float(ag[2])) + (cos(ang) * 14.0 if p == "smash" else 0.0)
			_check(absf(y) < 9.0, "%s: el mazo toca el suelo (%.1f)" % [p, y])
	r.queue_free()
	var d := GuardiaSinestro.Rig.new()
	d.mando = true
	_check(d._arma() == "lanza" and (d._pieza("torso")[0] as Texture2D).resource_path.contains("__dren"), "Dren conserva lo suyo")
	d.free()


## Los vecinos: seis personas distintas, plantadas en el suelo de pie, andando y a cubierto, con lo que
## sujetan o se cubren en su sitio. El color de la piel decide oreja y pelo.
func _test_operadores_oa() -> void:
	_case = "operadores del centro de coordinación"
	var t: Texture2D = RigBase.sprite(Operadores.HOJA)
	_check(t != null, "existe la hoja")
	if t == null:
		return
	var n: int = LinternaRig.ESPECIES.size()
	_check(Vector2i(t.get_size()) == Vector2i((n + 1) * Operadores.CELDA, 3 * Operadores.CELDA), "una columna por especie más la de la consola")
	var img: Image = t.get_image()
	if img.is_compressed():
		img.decompress()
	for f in 3:
		for i in n + 1:
			if i == n and f == 2:
				continue
			var c: Image = img.get_region(Rect2i(i * Operadores.CELDA, f * Operadores.CELDA, Operadores.CELDA, Operadores.CELDA))
			var r: Rect2i = c.get_used_rect()
			_check(r.size.x > 60 and r.size.y > 60 and r.position.x > 0 and r.position.y > 0 and r.end.x < Operadores.CELDA and r.end.y < Operadores.CELDA, "celda %d,%d llena y sin cortar" % [i, f])
	var vistos: Dictionary = {}
	for k in 400:
		vistos[Operadores.gesto(k * 0.1, 5)] = true
	_check(vistos.size() == 3, "el operador alterna los tres gestos")


func _test_retratos_korugar() -> void:
	_case = "pared de los desaparecidos"
	var refugio: GDScript = load("res://scripts/levels/cap06_decorado.gd").Refugio
	var t: Texture2D = RigBase.sprite(refugio.HOJA)
	_check(t != null and Vector2i(t.get_size()) == Vector2i(960, 972), "la hoja tiene 12 x 9 retratos")
	if t == null:
		return
	var img: Image = t.get_image()
	if img.is_compressed():
		img.decompress()
	var vistos: Dictionary = {}
	for k in 2 * int(refugio.RETRATOS):   # solo la cara, sin el número
		vistos[img.get_region(Rect2i(k % 12 * 80, k / 12 * 108, 80, 82)).get_data().hex_encode().md5_text()] = true
	_check(vistos.size() == 108, "ninguno se repite (%d)" % vistos.size())


## Escudo: cúpula en el suelo y esfera completa en vuelo, que también para lo que llega de abajo.
func _test_escudo_esfera() -> void:
	_case = "escudo en vuelo"
	var lv: Node = await _cap7("liberar")
	var h: Hal = lv.hal
	h.shielding = true
	h._update_shield(0.0)
	await _frames(2)
	_check(h.shield_fx.esfera == 0.0 and h.shield_box()[4] < h.alt, "en el suelo, cúpula")
	h.alt = 260.0
	await _wait_until(func() -> bool: return h.shield_fx.esfera >= 1.0, 1.0)
	_check(h.shield_fx.esfera >= 1.0, "al volar se cierra en esfera")
	var z: Array = h.shield_box()
	_check(z[4] < h.alt - 40.0 and z[5] > h.alt + 190.0, "cubre por debajo de los pies y por encima de la cabeza")
	for a: float in [21.0, 60.0, 140.0]:
		_check(a + Hal.esfera_centro(a) - Hal.ESFERA_R >= 0.0, "volando a %d no atraviesa el suelo" % int(a))
	h.shielding = false
	await _unload(lv)


## Galería del Capítulo 7: nadie cruza las rejas y Katma no está a la vista de las rondas.
func _test_cap7_galeria() -> void:
	_case = "cap7 rejas"
	var lv: Node = await _cap7("liberar")
	var fondo: float = lv.fondo_min
	_check(fondo > lv._rejas[0].wz, "el límite queda por delante de las rejas")
	lv.place_hal(lv._rejas[0].wx, 150.0)
	lv.hal.wz = 2.0
	lv.hal.vz = -400.0
	await _frames(4)
	_check(lv.hal.wz >= fondo, "Hal no entra en la celda (z %.0f)" % lv.hal.wz)
	_case = "cap7 Katma a cubierto"
	_check(lv._katma_oculta and lv.katma.wz < 16.0, "espera tras las cajas")
	lv.place_hal(4200.0, 150.0)
	await _frames(3)
	_check(lv.katma.wx > 5000.0 and lv._katma_oculta, "cambia de túnel sin que se vea")
	lv.place_hal(600.0, 150.0)
	await _frames(3)
	lv._abre(true, 1)
	lv._grupos[1].wx = lv.katma.wx - 300.0
	await _frames(3)
	_check(not lv._katma_oculta, "se levanta cuando llega un grupo")
	lv._alarma()
	await _frames(3)
	_check(lv._katma_oculta, "y vuelve a cubrirse con la alarma")
	lv.clear_stage()
	_check(lv.fondo_min == 0.0, "el límite no pasa a la fase siguiente")
	await _unload(lv)


func _test_comensales_korugar() -> void:
	_case = "comedores de Korugar"
	var t: Texture2D = RigBase.sprite(Comensales.HOJA)
	_check(t != null, "existe la hoja")
	if t == null:
		return
	var n: int = VecinoRig.GENTE.size()
	var lado: int = Comensales.CELDA
	_check(Vector2i(t.get_size()) == Vector2i((n + 1) * lado, Comensales.FILAS * lado), "una columna por vecino más la de la mesa")
	var img: Image = t.get_image()
	if img.is_compressed():
		img.decompress()
	for f in Comensales.FILAS:
		for i in n + 1:
			if i == n and f > 1:
				continue
			var r: Rect2i = img.get_region(Rect2i(i * lado, f * lado, lado, lado)).get_used_rect()
			var corta: bool = r.position.x <= 0 or r.position.y <= 0 or r.end.x >= lado
			_check(r.size.x > 40 and r.size.y > 40 and not corta, "celda %d,%d llena y sin cortar" % [i, f])
	var vistos: Dictionary = {}
	for k in 400:
		vistos[Comensales.gesto(k * 0.1, 4)] = true
	_check(vistos.size() == Comensales.POSES.size(), "el comensal alterna los tres gestos")
	# detenidos del furgón (Capítulo 7): vecinos distintos, y con manga quien se agarra
	var convoy: GDScript = load("res://scripts/levels/cap07_decorado.gd").Convoy
	var quienes: Dictionary = {}
	for p: Array in convoy.PRESOS:
		quienes[p[0]] = true
		_check(int(p[0]) < n and (int(p[2]) == 0 or convoy.MANGA.has(p[0])), "detenido %d bien definido" % p[0])
	_check(quienes.size() == convoy.PRESOS.size(), "cuatro detenidos distintos")


func _test_linternas_oa() -> void:
	_case = "Linternas de Oa por piezas"
	for n: String in PiezasCuerpo.ANCLAS:
		_check(RigBase.sprite(PiezasCuerpo.CARPETA + n + ".png") != null, "existe la pieza %s" % n)
	var paso := {"lean": 0.08, "head": -0.04, "l_sh": -0.4, "l_el": 0.4, "r_sh": 0.4, "r_el": 0.4, "l_hip": 0.45, "l_knee": 0.1, "r_hip": -0.45, "r_knee": 0.8, "drop": 0.0}
	for e: String in LinternaRig.ESPECIES:
		var r := LinternaRig.new()
		r.especie = e
		add_child(r)
		_check(PiezasCuerpo.ANCLAS.has("cara_" + e) and PiezasCuerpo.ANCLAS.has("torso_" + r.uniforme) and VecinoRig.POSTURA.has(r.postura), "%s completo" % e)
		_check(r.look == "alien" and r.suited and r.wears_ring and r._con_piezas(), "%s lleva uniforme y anillo" % e)
		_check((float(r._g[5]) > 0.0) == (r.uniforme == "tunica"), "%s: faldón solo con túnica" % e)
		for toma: Array in [["de pie", Hal.POSES["idle"]], ["andando", paso], ["en guardia", Hal.POSES["block"]]]:
			r.set_pose(toma[1], 100.0)
			r.snap_pose()
			await _frames(2)
			var bajo: float = maxf((r.body_xf * (r.J["l_foot"] as Vector2)).y, (r.body_xf * (r.J["r_foot"] as Vector2)).y)
			_check(bajo < 0.5 and bajo > -6.0, "%s, %s: apoya en el suelo (%.1f)" % [e, toma[0], bajo])
		r.queue_free()
	var a := LinternaRig.new()
	a.especie = "velada"
	a.uniforme = "tunica"
	a.postura = "cristal"
	_check(a.skin == LinternaRig.ESPECIES["velada"][5] and float(a._g[5]) > 0.0 and a._g[6] == "cristal", "la archivera, con túnica y cristal")
	_check(LinternaRig.ESPECIES["velada"][3] == "entallado", "cambiar un uniforme no toca la tabla")
	a.especie = "no existe"
	_check(a.especie == "escamado", "especie desconocida: la de siempre")
	a.free()
	_check(LanternRig.de("alien") is LinternaRig and LanternRig.de("civil") is VecinoRig and not (LanternRig.de("kilowog") is VecinoRig), "cada personaje, con su rig")
	# en las salas de Oa nadie se queda con el maniquí antiguo ni repite especie al lado
	var lv: Node = await _load("res://scenes/Cap03.tscn", "cap3")
	lv.debug_phase("sectores")
	await _frames(3)
	var vistas: Dictionary = {}
	for n: Node in lv._npcs:
		if is_instance_valid(n) and (n.rig as LanternRig).look == "alien":
			_check(n.rig is LinternaRig, "Linterna de sala por piezas")
			vistas[(n.rig as LinternaRig).especie] = true
	_check(vistas.size() == 5, "cinco operadores, cinco especies (%d)" % vistas.size())
	await _unload(lv)


func _test_vecinos_piezas() -> void:
	_case = "vecinos por piezas"
	for n: String in PiezasVecinos.ANCLAS:
		_check(RigBase.sprite(PiezasVecinos.CARPETA + n + ".png") != null, "existe la pieza %s" % n)
	var cubre := {"lean": 0.5, "head": 0.25, "l_sh": 2.0, "l_el": 1.6, "r_sh": 2.1, "r_el": 1.7, "l_hip": 1.2, "l_knee": 1.9, "r_hip": 1.0, "r_knee": 2.0, "drop": 28.0}
	var paso := {"lean": 0.08, "head": -0.04, "l_sh": -0.4, "l_el": 0.4, "r_sh": 0.4, "r_el": 0.4, "l_hip": 0.45, "l_knee": 0.1, "r_hip": -0.45, "r_knee": 0.8, "drop": 0.0}
	for i in VecinoRig.GENTE.size():
		var g: Array = VecinoRig.GENTE[i]
		_check(VecinoRig.POSTURA.has(g[6]) and PiezasVecinos.ANCLAS.has(g[0]) and PiezasVecinos.ANCLAS.has("torso_%d" % i) and PiezasVecinos.ANCLAS.has("pelo_%d" % i), "vecino %d completo" % i)
		_check((float(g[5]) > 0.0) == PiezasVecinos.ANCLAS.has("falda_%d" % i), "vecino %d: faldón solo si lo lleva" % i)
		var r := VecinoRig.new()
		r.dress(i)
		add_child(r)
		_check(r.ropa == i and r.look == "civil" and r._con_piezas(), "vecino %d vestido" % i)
		for toma: Array in [["de pie", Hal.POSES["idle"]], ["andando", paso], ["a cubierto", cubre]]:
			r.set_pose(toma[1], 100.0)
			r.snap_pose()
			await _frames(1)
			var mano: Vector2 = r.J["r_hand"]
			await _frames(1)
			_check(mano.is_equal_approx(r.J["r_hand"]), "vecino %d, %s: el dibujo no mueve el esqueleto" % [i, toma[0]])
			var bajo: float = maxf(maxf((r.J["l_foot"] as Vector2).y, (r.J["r_foot"] as Vector2).y), maxf((r.J["l_knee"] as Vector2).y, (r.J["r_knee"] as Vector2).y))
			_check(bajo < 0.5 and bajo > -6.0, "vecino %d, %s: apoya en el suelo (%.1f)" % [i, toma[0], bajo])
			_check(is_equal_approx(r._cubre, 1.0 if toma[0] == "a cubierto" else 0.0) and is_equal_approx(r._de_pie, 1.0 if toma[0] == "de pie" else 0.0), "vecino %d, %s: brazos en su sitio" % [i, toma[0]])
		r.set_pose(Hal.POSES["idle"], 6.0)
		await _frames(60)
		_check(r._cubre < 0.01 and r._de_pie > 0.99, "vecino %d se levanta poco a poco" % i)
		r.queue_free()
	var k := VecinoRig.new()
	k.dress(1)
	k.skin = KorugarBase.KOR_SKIN
	_check(k._korugar() and k._pelo() == VecinoRig.PELO_KORUGAR, "de Korugar: oreja en punta y pelo negro")
	for c: String in ["#c9a48a", "#8a5a3c", "#e0b89a", "#9fc0a8", "#a8b8d0"]:
		k.skin = Color(c)
		_check(not k._korugar() and k._pelo() != VecinoRig.PELO_KORUGAR, "%s no es de Korugar" % c)
	k.free()


## Los drones del ejército de Korugar llevan su modelo; el del simulador, el suyo. Solo cambia el
## aspecto: la caja, la vida y el daño son los mismos.
func _test_drones_korugar() -> void:
	_case = "drones de Korugar"
	for n: String in ["casco", "casco__luz", "turbina", "canon", "vigia", "foco"]:
		_check(RigBase.sprite(PiezasDron.CARPETA + n + ".png") != null and PiezasDron.ANCLAS.has(n) and DronKorugar.MEDIDA.has(n), "pieza %s" % n)
	var lv: Node = await _cap7("general")
	lv.clear_enemies()
	lv.spawn_wave([["drone", lv.hal.wx + 500.0, 90, 380], ["drone", lv.hal.wx - 500.0, 190, 420], ["drone", lv.hal.wx + 300.0, 120, 400]])
	var ds: Array = lv.enemies.filter(func(e: Variant) -> bool: return e is Drone)
	_check(ds.size() == 3 and ds.all(func(d: Drone) -> bool: return d.korugar), "la tropa de Korugar trae los suyos")
	_check(absf(angle_difference(ds[0]._orbit, ds[1]._orbit)) > 1.0 and absf(angle_difference(ds[1]._orbit, ds[2]._orbit)) > 1.0, "repartidos, no amontonados")
	var libre := Drone.new()
	libre.kind = "drone"
	_check(not libre.korugar, "el del simulador no cambia")
	libre.wx = ds[0].wx
	libre.wz = ds[0].wz
	libre.alt = ds[0].alt
	_check(libre.box() == ds[0].box(), "misma caja de golpe")
	libre.free()
	# la boca del cañón queda delante, hacia Hal, y el disparo es carmín
	var d: Drone = ds[0]
	d.wx = lv.hal.wx + 400.0
	d.facing = -1
	_check(d.boca().x < d.wx and d.wx - d.boca().x < 80.0, "dispara por la boca, hacia Hal (%.0f)" % (d.wx - d.boca().x))
	for p: Variant in lv.projectiles:
		if is_instance_valid(p):
			p.queue_free()
	lv.projectiles.clear()
	d.burst_left = 1
	d._set_state("fire")
	d.st_t = 1.0
	d._drone(0.001)
	_check(lv.projectiles.size() == 1 and lv.projectiles[0].tono.g < 0.6, "disparo sin amarillo")
	d.take_hit({"dmg": 9999.0, "dir": 1})
	_check(d.dead, "y cae como los demás")
	lv = await _load("res://scenes/Cap08.tscn", "cap8")
	lv.debug_phase("zonas")
	await _sin_escena(lv)
	await _wait_until(func() -> bool: return lv.enemies_alive() > 0, 3.0)
	_check(lv.enemies_alive() == 4 and lv.enemies.all(func(e: Variant) -> bool: return e is Drone and e.korugar), "también en la órbita del Capítulo 8")


## Saltar una escena en pleno cambio de fase no abre el telón antes de tiempo, y el rótulo de
## lugar se ha ido cuando abre.
func _test_telon_con_rotulo() -> void:
	_case = "telón con rótulo"
	var lv: Node = await _load("res://scenes/Cap04.tscn", "cap4")
	await _wait_until(func() -> bool: return not lv._blacking, 4.0)
	Game.flash_fade(0.4)
	lv.blackout(func() -> void: pass, "PRUEBA", 0.2, 0.3, 0.5)
	await _wait_until(func() -> bool: return Game._fade.color.a > 0.999, 2.0)
	Game.flash_fade(0.4)
	await get_tree().create_timer(0.7).timeout
	_check(Game._fade.color.a > 0.999, "el destello no lo abre (%.2f)" % Game._fade.color.a)
	var rot: Array = lv.find_children("*", "Label", true, false).filter(func(n: Node) -> bool: return (n as Label).text == "PRUEBA")
	_check(rot.size() == 1, "el rótulo está en pantalla")
	await _wait_until(func() -> bool: return Game._fade.color.a < 0.9, 3.0)
	_check(rot.is_empty() or not is_instance_valid(rot[0]) or (rot[0] as Label).modulate.a < 0.15, "y se ha ido al abrir")
	await _wait_until(func() -> bool: return not lv._blacking, 2.0)
	await _frames(2)
	Game.flash_fade(0.2)
	await get_tree().create_timer(0.09).timeout
	_check(Game._fade.color.a > 0.05, "después, el destello vuelve a funcionar")
	await get_tree().create_timer(0.3).timeout
	await _unload(lv)


## La luz de contorno sale del ambiente de la escena, no toca a hologramas ni miedos, y el suelo
## vivo respeta el borde de la cubierta del Capítulo 4.
func _test_luz_contorno() -> void:
	_case = "luz de contorno"
	var perf0: Variant = Game.settings["perf"]
	Game.settings["perf"] = 0
	var lv: Node = await _load("res://scenes/Cap08.tscn", "cap8")
	lv.debug_phase("vigilancia")
	await _frames(4)
	var am: Ambiente = lv.ambiente
	_check(am.perfil == "kor_calle", "el Capítulo 8 usa la calle de Korugar (%s)" % am.perfil)
	_check(Ambiente.luz.a > 0.5 and Ambiente.luz_dir.y < 0.0, "la escena da luz de contorno desde arriba")
	var rig: RigBase = lv.hal.rig
	_check(is_equal_approx(rig._luz_contra().a, Ambiente.luz.a * RigBase.CONTRA_K), "Hal la recibe, a media fuerza")
	rig.modulate.a = 0.5
	_check(rig._luz_contra().a == 0.0, "a medio transparentar, no")
	rig.modulate.a = 1.0
	var miedo := ShadeRig.new()
	_check(not miedo.contra_on, "los miedos no la reciben")
	miedo.free()
	await _frames(2)
	_check(is_equal_approx(rig._engorde, 3.5) and not rig.outline_pass, "la pasada deja el rig como estaba")
	for e: Enemy in lv.enemies:
		if is_instance_valid(e) and e.rig is SoldierRig:
			_check(e.rig.modulate != Color(1.0, 0.82, 0.55), "los soldados de Korugar, sin amarillo")
	_check(lv.suelo_desde() == LevelBase.SIN_BORDE, "la calle no tiene borde")
	_check((load("res://shaders/silueta.gdshader") as Shader).code.contains("uniform vec4 tono"), "las siluetas del flashback conservan su shader")
	await _unload(lv)
	_check(Ambiente.luz.a == 0.0, "al salir del nivel se apaga")
	var c4: Node = await _load("res://scenes/Cap04.tscn", "cap4")
	c4.stage("space", 3000.0)
	await _frames(2)
	_check(Ambiente.luz == Ambiente.LUZ_ESPACIO, "en el espacio, la de las estrellas")
	c4.stage("hull", 3600.0)
	c4.phase = "llegada"
	c4.x0 = 700.0
	await _frames(2)
	_check(c4.suelo_desde() == 700.0, "la cubierta empieza en su borde")
	_check(c4.ambiente._luces.all(func(z: Array) -> bool: return float(z[0]) > 700.0), "y antes de él no hay luces")
	await _unload(c4)
	Game.settings["perf"] = perf0


func _test_ambiente() -> void:
	_case = "ambiente"
	var lv: Node = await _load("res://scenes/Cap06.tscn", "cap6")
	lv.debug_phase("ciudad")
	await _frames(3)
	var am: Ambiente = lv.ambiente
	_check(am.perfil == "kor_calle" and am.visible, "calle de Korugar (%s)" % am.perfil)
	_check(am._luces.size() >= 3 and am._luces.size() < Ambiente.MAX_LUCES, "las farolas llegan al suelo (%d)" % am._luces.size())
	lv.debug_phase("refugio")
	await _frames(3)
	_check(am.perfil == "kor_refugio", "refugio (%s)" % am.perfil)
	lv.stage("space", 3000.0)
	await _frames(2)
	_check(am.perfil == "" and not am.visible, "en el espacio no hay suelo que alumbrar")
	lv.stage("oa", 3000.0)
	lv.pits = [Vector2(900, 1200)]
	await _frames(2)
	_check(am.perfil == "oa_dia" and am.visible, "Oa (%s)" % am.perfil)
	if am._mat != null:
		_check(int(am._mat.get_shader_parameter("n_fosos")) == 1, "el brillo se corta en los fosos")
	for p: String in Ambiente.PERFILES:
		am._montar(p)
		_check(am.perfil == p, "perfil %s completo" % p)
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
	# se sienta donde luego lo dibuja el caza: al cambiar uno por otro no hay salto
	var antes: Array = [Vector2.ZERO]
	while not lv.hal.in_jet and lv.phase == "intro":
		antes[0] = lv.hal.rig.global_position
		await get_tree().process_frame
	await _frames(2)
	_check(lv.jet.piloto.visible and not lv.hal.rig.visible, "en la cabina lo dibuja el caza")
	_check(lv.jet.piloto.casco and RigBase.sprite("res://assets/art/hal_piloto/head__casco.png") != null, "con el casco puesto")
	_check(lv.jet.piloto.global_position.distance_to(antes[0]) < 3.0, "sin salto al sentarse (%.1f px)" % lv.jet.piloto.global_position.distance_to(antes[0]))
	_check(lv.jet.canopy_open == 0.0 and lv.jet.ladder_k < 0.05, "cabina cerrada y escalerilla recogida")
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
	# el vuelo se monta cuando el fundido ya ha cerrado la pantalla
	await _wait_until(func() -> bool: return lv.phase == "prologo", 2.0)
	_check(lv.phase == "prologo" and not lv.hal.rig.visible, "saltar la torre lleva al vuelo")
	await _unload(lv)


## `Clase.new` sin paréntesis pasa en el editor, pero la versión web no compila el guion.
func _test_new_suelto() -> void:
	_case = "new suelto"
	var re := RegEx.create_from_string("\\b[A-Z]\\w*\\.new\\b(?!\\()")
	var cadenas := RegEx.create_from_string("\"[^\"]*\"|'[^']*'")
	var carpetas: Array[String] = ["res://scripts", "res://autoload", "res://universo_ui"]
	var vistos: int = 0
	while not carpetas.is_empty():
		var d: String = carpetas.pop_back()
		for sub in DirAccess.get_directories_at(d):
			carpetas.append(d + "/" + sub)
		for f in DirAccess.get_files_at(d):
			if not f.ends_with(".gd"):
				continue
			vistos += 1
			for l: String in FileAccess.get_file_as_string(d + "/" + f).split("\n"):
				# sin cadenas: la almohadilla de Color("#...") no abre un comentario
				if re.search(cadenas.sub(l, "\"\"", true).get_slice("#", 0)) != null:
					_check(false, "%s: %s" % [f, l.strip_edges()])
	_check(vistos > 40, "se revisan los guiones (%d)" % vistos)


## Capítulo 1 con la introducción ya en manos del jugador.
func _aerodromo() -> Node:
	Game.set_meta("gl_sin_intro", false)
	var lv: Node = await _load("res://scenes/Cap01.tscn", "cap1")
	Game.set_meta("gl_sin_intro", true)
	return lv


## El aeródromo: decorado, gente y puntos de interés, sin tocar puntuación ni progreso.
func _test_aerodromo() -> void:
	_case = "aeródromo"
	var lv: Node = await _aerodromo()
	var a: Node2D = lv._aero
	_check(a != null and a.get_child_count() > 25, "el decorado está montado")
	_check(absf(lv.cam.position.x - lv.INTRO_JET_X) < 400.0, "la cámara abre sobre el caza")
	_check(Sfx.ambiente.tema_actual == "amb_aerodromo", "suena el ambiente de la base")
	lv.cine.skip()
	_check(lv._corte, "saltar la entrada deja el corte pendiente del destello")
	var x0: float = lv.cam.position.x
	await _frames(2)
	_check(not lv._corte or is_equal_approx(lv.cam.position.x, x0), "al saltar, la cámara espera al destello")
	await _wait_until(func() -> bool: return not lv._corte, 2.0)
	await _frames(2)
	_check(absf(lv.cam.position.x - lv.PLANO_JUEGO.x) < 60.0, "y ya aparece con Hal (%.0f)" % lv.cam.position.x)
	_check(lv.hal.wx >= lv.HAL_PLATAFORMA and lv._intro_card == null, "Hal está en la plataforma, sin rótulo encima")
	_check(a.senalero != null and a.de_morro != null, "hay señalero y mecánico de morro")
	await _wait_until(func() -> bool: return lv.input_enabled(), 2.0)
	# el aeródromo tapa todo el recorrido: ni el paseo ni el despegue enseñan el final del suelo
	var fin: float = lv.INTRO_JET_X + 3350.0 + 960.0 / 0.88
	_check(a.tramo_suelo().x < lv.bounds.x - 960.0 and a.tramo_suelo().y > fin, "el suelo cubre el paseo y el despegue")
	# los comentarios son opcionales: ni puntos ni exploración
	var puntos: Dictionary = (lv.score as Dictionary).duplicate(true)
	var vistos: int = lv.pois_found
	for id: String in lv.MIRADAS:
		var m: Array = lv.MIRADAS[id]
		lv.hal.wx = m[0]
		lv.hal.wz = maxf(float(m[1]), 90.0)
		await _frames(3)
		_check(lv.hud.prompt.contains(m[2]), "%s se puede mirar" % id)
		_check(lv.try_interact(), "%s responde" % id)
	_check(lv.score == puntos and lv.pois_found == vistos, "mirar no puntúa ni cuenta como exploración")
	_check(lv.hud.prompt_bajo, "el aviso no tapa la cara de Hal")
	# las capas del ambiente siguen a Hal
	await _frames(3)
	_check(a._zona_sonora == "pista", "junto al camión se oyen los motores")
	lv.hal.wx = 300.0
	await _frames(3)
	_check(a._zona_sonora == "taller", "junto al hangar, el taller")
	await _unload(lv)


## Hal recorre la base entera por su carril sin tropezar y no atraviesa lo macizo.
func _test_aerodromo_paseo() -> void:
	_case = "aeródromo paseo"
	var lv: Node = await _aerodromo()
	lv.cine.skip()
	var a: Node2D = lv._aero
	var h: Hal = lv.hal
	h.wz = 150.0
	var libre: bool = true
	var x: float = lv.bounds.x
	while x < lv.bounds.y:
		libre = libre and is_equal_approx(a.choca(h, x + 8.0, x), x + 8.0)
		x += 8.0
	_check(libre and h.wz == 150.0, "el carril central está libre de punta a punta")
	_check(not a.macizos.is_empty(), "hay material macizo")
	# hay material pegado entre sí: por el lado que toca otro bulto no se puede llegar
	var ocupado := func(px: float, yo: Vector3) -> bool:
		return a.macizos.any(func(o: Vector3) -> bool: return o != yo and px > o.x - 27.0 and px < o.y + 27.0)
	for m: Vector3 in a.macizos:
		h.wz = 2.0
		if not ocupado.call(m.x - 60.0, m):
			_check(a.choca(h, m.x - 10.0, m.x - 60.0) <= m.x - 25.0, "no entra por la izquierda (%.0f)" % m.x)
		if not ocupado.call(m.y + 60.0, m):
			_check(a.choca(h, m.y + 10.0, m.y + 60.0) >= m.y + 25.0, "ni por la derecha (%.0f)" % m.y)
		h.wz = 2.0
		var medio: float = (m.x + m.y) * 0.5
		_check(a.choca(h, medio, medio) == medio and h.wz > m.z, "por el frente resbala (%.0f)" % medio)
	# la escalerilla queda fuera del bulto del caza
	h.wz = lv._board_poi.wz
	var ex: float = lv._board_poi.wx
	_check(a.choca(h, ex, ex - 6.0) == ex and h.wz == lv._board_poi.wz, "se llega a la escalerilla")
	# con las teclas de verdad: andar hacia el fondo no mete a Hal dentro del camión
	h.wx = 2010.0
	h.wz = 150.0
	Input.action_press("move_up")
	await _seconds(1.6)
	Input.action_release("move_up")
	_check(h.wz >= 26.0, "el camión de bomberos lo para (z %.0f)" % h.wz)
	await _unload(lv)


## Al irse no queda nada de la base: ni nodos, ni luz, ni sonido, ni choques.
func _test_aerodromo_salida() -> void:
	_case = "aeródromo salida"
	var lv: Node = await _aerodromo()
	lv.cine.skip()
	await _frames(3)
	var a: Node2D = lv._aero
	var mecanico: Node = a.de_morro
	var x0: float = mecanico.wx
	lv._intro_board()
	await _wait_until(func() -> bool: return lv.cine.active, 6.0)
	await _seconds(1.0)
	_check(mecanico.wx > x0 + 40.0, "el mecánico se aparta del morro")
	lv.cine.skip()
	_check(a.senalero.papel == "salida", "el señalero da la salida")
	# mientras se cierra el fundido, la cámara no vuelve atrás a buscar a Hal
	lv.cam.position.x = 5800.0
	await _frames(4)
	_check(lv.phase != "intro" or is_equal_approx(lv.cam.position.x, 5800.0), "la cámara se queda en el despegue")
	await _wait_until(func() -> bool: return lv.phase == "prologo", 2.0)
	await _frames(3)
	_check(lv._aero == null and not is_instance_valid(a), "el decorado se retira")
	_check(not is_instance_valid(mecanico) and lv._intro_nodes.is_empty(), "y su gente también")
	_check(not lv.hud.prompt_bajo and Sfx.ambiente.tema_actual != "amb_aerodromo", "avisos y ambiente vuelven a su sitio")
	if lv._atmo != null:
		_check(is_equal_approx(float((lv._atmo.material as ShaderMaterial).get_shader_parameter("vignette")), lv.VINETA), "viñeta normal")
	_check(lv.clamp_walls(2010.0, 2000.0) == 2010.0, "sin choques invisibles en el vuelo")
	# desde el menú de pruebas: saltar a otra fase también limpia
	await _unload(lv)
	lv = await _aerodromo()
	lv.cine.skip()
	await _frames(2)
	lv.debug_phase("desierto")
	await _frames(3)
	_check(lv._aero == null and lv.interactables.all(func(p: Variant) -> bool: return is_instance_valid(p)), "cambiar de fase a mano no deja restos")
	_check(lv._bg[lv.BG_DUSK].modulate == Color.WHITE, "el cielo recupera su color")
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


## Contención no letal (`add_rival`, la usa el Capítulo 8): un golpe fuerte a un compañero debilitado
## cuenta como grave, y al agotar su resistencia queda en una burbuja.
func _test_rival_containment() -> void:
	_case = "contención"
	var lv: Node = await _cap7("resistencia")
	for i in 3:
		lv.add_rival(900.0 + i * 200.0, 150.0, 0.0)
	await _frames(2)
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
	Sfx.cue_fase(6, "emboscada")
	_check(Sfx.musica.tema_actual == "combate" and is_equal_approx(Sfx.musica.intensidad, 0.8), "fase con tema e intensidad")
	_check(Sfx.ambiente.tema_actual == "amb_korugar", "ambiente del capítulo")
	Sfx.cue_fase(6, "comandante")
	_check(Sfx.musica.tema_actual == "crisis" and Sfx.ambiente.tema_actual == "amb_korugar", "la fase siguiente cambia el tema y mantiene el ambiente")
	Sfx.music("", 0.0)
	Sfx.ambient("", 0.0)
	_check(Sfx.musica.tema_actual == "" and Sfx.ambiente.tema_actual == "", "Sfx.music(\"\") apaga")


## Saltar una cinemática no deja animaciones a medias que sigan moviendo a Hal en la fase
## siguiente (con el control ya devuelto al jugador).
func _test_escena_saltada() -> void:
	_case = "escena saltada: Abin"
	var lv: Node = await _load("res://scenes/Cap01.tscn", "cap1")
	lv.debug_phase("abin")
	await _frames(3)
	lv.cine.skip()
	var h: Hal = lv.hal
	var x: float = h.wx
	_check(lv.phase == "prueba" and lv.abin_rig.life == 0.0, "la prueba empieza con Abin ya caído")
	await _frames(2)
	_check(lv.abin_rig.life == 0.0, "y no revive un instante (%.2f)" % lv.abin_rig.life)
	await _seconds(1.2)
	_check(absf(h.wx - x) < 2.0, "nada arrastra a Hal tras saltar (se movió %.0f)" % (h.wx - x))
	await _unload(lv)
	_case = "escena saltada: juramento"
	lv = await _load("res://scenes/Cap01.tscn", "cap1")
	lv.debug_phase("juramento")
	await _frames(3)
	lv.cine.skip()
	h = lv.hal
	_check(lv.phase == "vuelo" and h.state == "free" and h.rig.suit_k == 1.0, "primer vuelo con el traje completo")
	h.alt = 60.0
	h.valt = 0.0
	await _seconds(0.8)
	_check(h.alt < 130.0, "la altura la manda el jugador (%.0f)" % h.alt)
	await _unload(lv)


## Los aros que ya se están retirando no cuentan en el tramo guiado siguiente.
func _test_aros_retirados() -> void:
	_case = "aros retirados"
	var lv: Node = await _load("res://scenes/Cap01.tscn", "cap1")
	lv.debug_phase("vuelo")
	await _frames(3)
	lv.debug_phase("ascenso")
	var antes: int = lv.rings_taken
	for g: Node in lv.world.get_children():
		if g is Prop and (g as Prop).kind == "ring":
			(g as Prop).wx = lv.hal.wx - 10.0
			(g as Prop).alt = lv.hal.alt + 90.0
			(g as Prop).wz = lv.hal.wz
	lv.run_guided()
	_check(lv.rings_taken == antes, "no suma aros de la fase anterior (+%d)" % (lv.rings_taken - antes))
	await _frames(3)
	var quedan: int = 0
	for g: Node in lv.world.get_children():
		if g is Prop and (g as Prop).kind == "ring":
			quedan += 1
	_check(quedan == 0, "el ascenso empieza sin aros viejos (%d)" % quedan)
	await _unload(lv)


## Los iconos y retratos del HUD se dibujan muy reducidos: sin mipmaps se ven dentados.
func _test_hud_mipmaps() -> void:
	_case = "HUD mipmaps"
	for i in Hal.CONSTRUCTS.size():
		var t: Texture2D = load("res://scripts/hud.gd").construct_icon_texture(i)
		_check(t != null and t.get_image().has_mipmaps(), "icono %d con mipmaps: reimportar" % i)
	for k: String in ["hal", "hal_piloto", "abin_sur", "sinestro", "kilowog"]:
		var r: Texture2D = Reparto.tex(k)
		_check(r != null and r.get_image().has_mipmaps(), "retrato %s con mipmaps: reimportar" % k)


## Un golpe anunciado (carga que cae, impacto en el suelo) no llega a la fase siguiente.
func _test_golpes_de_otra_fase() -> void:
	_case = "golpes de otra fase"
	var lv: Node = await _load("res://scenes/Cap04.tscn", "cap4")
	lv.cine.skip()
	await _frames(3)
	var h: Hal = lv.hal
	var cayo: Array = [0]
	lv.drop_block(300.0, 150.0, 0.5, func(_p: bool) -> void: cayo[0] += 1)
	lv.strike_at(300.0, 150.0, 0.5, 400.0, 20.0, Color.WHITE)
	lv.debug_phase("interior")
	lv.cine.skip()
	h.wx = 300.0
	h.wz = 150.0
	h.alt = 0.0
	h.invuln = 0.0
	await _seconds(0.9)
	_check(cayo[0] == 0, "la carga no cae en la fase nueva")
	_check(h.hp == h.max_hp, "Hal no recibe daño de la fase anterior (%.0f)" % h.hp)
	await _unload(lv)


## Capítulo 4: Sinestro llega a tiempo a la compuerta desde cualquier zona, y su relevo tras
## la explosión no se cuela en la fase siguiente.
func _test_cap4_relevos() -> void:
	_case = "cap4 compuerta"
	var lv: Node = await _load("res://scenes/Cap04.tscn", "cap4")
	lv.debug_phase("llegada")
	await _seconds(0.3)
	lv.phase_t = 15.0
	await _seconds(0.4)
	lv.cine.skip()
	await _frames(3)
	var hx: float = lv.x0 + 3300.0
	lv.hal.wx = lv.x0 + 900.0
	lv.sinestro.wx = lv.x0 + 700.0
	lv._open_hatch()
	await _seconds(2.0)
	_check(lv.sinestro.has_meta("holding") and absf(lv.sinestro.wx - (hx - 260.0)) < 40.0, "Sinestro abre la compuerta desde su sitio (a %.0f)" % (lv.sinestro.wx - hx))
	_check(lv.sinestro.alt < 2.0, "y de pie en la cubierta (%.0f)" % lv.sinestro.alt)
	await _unload(lv)
	_case = "cap4 relevo tras la explosión"
	lv = await _load("res://scenes/Cap04.tscn", "cap4")
	lv.debug_phase("combate")
	lv.cine.skip()
	await _frames(2)
	lv.debug_phase("matar")
	await _frames(3)
	lv.cine.skip()   # la explosión: arranca el temporizador del relevo
	lv.debug_phase("cooperacion")
	lv.cine.skip()
	await _seconds(3.3)
	_check(lv.phase == "cooperacion" and not lv.allies.has(lv.sinestro), "Sinestro sigue con la compuerta, no ataca")
	await _unload(lv)


## Pausar a mitad del fundido no deja el menú de pausa detrás del negro.
func _test_fundido_en_pausa() -> void:
	_case = "fundido en pausa"
	var lv: Node = await _load("res://scenes/Cap01.tscn", "cap1")
	lv.debug_phase("vuelo")
	await _seconds(1.5)
	lv.cambio_con_fundido(lv._start_phase.bind("ascenso"))
	await _seconds(0.15)
	get_tree().paused = true
	await get_tree().create_timer(1.2, true).timeout
	_check(Game._fade.color.a < 0.01, "el negro no tapa el menú de pausa (%.2f)" % Game._fade.color.a)
	get_tree().paused = false
	await _frames(3)
	_check(lv.phase == "ascenso", "y la fase nueva queda montada (%s)" % lv.phase)
	await _unload(lv)


## Retrato y cuadro de diálogo aparecen y desaparecen en el mismo fotograma.
func _test_retrato_y_cuadro() -> void:
	_case = "retrato y cuadro"
	var lv: Node = await _load("res://scenes/Cap01.tscn", "cap1")
	lv.debug_phase("desierto")
	await _frames(2)
	lv.cine.play([["wait", 0.1], ["line", "HAL", "Prueba", 0.3], ["wait", 0.3]], Callable(), false)
	var mal: Array = [0]
	var ver := func() -> void:
		if lv.hud._cine_p.visible != (lv.cine.cur_text != ""):
			mal[0] += 1
	lv.hud._root.draw.connect(ver)
	await _seconds(0.8)
	lv.hud._root.draw.disconnect(ver)
	_check(mal[0] == 0, "retrato y texto sincronizados (%d fotogramas mal)" % mal[0])
	await _unload(lv)


# ------------------------------------------------------------ Capítulo 5

## Cierra las cinemáticas encadenadas y espera a que termine cualquier fundido.
func _sin_escena(lv: Node, limite: float = 6.0) -> void:
	await _wait_until(func() -> bool:
		if lv.cine.active:
			lv.cine.skip()
		return not lv.cine.active and not lv._blacking, limite)


## El cartel de «Hablar con Ch'p» baja para no taparlo, que flota donde suele ir; con los demás
## se queda en su sitio.
func _test_chp_cartel() -> void:
	_case = "cartel de Ch'p"
	for caso: Array in [["oa_laboratorios", "chp", true], ["oa_plataforma", "gnort", false]]:
		var lv: Node = await _cap5(String(caso[0]))
		for n: Node2D in lv._npcs:
			if n.rig.get("look") == caso[1]:
				lv.place_hal(n.wx - 80.0, n.wz)
		await _frames(4)
		_check(String(lv.hud.prompt).begins_with("Hablar con"), "sale el cartel (%s)" % caso[1])
		_check(bool(lv.hud.get("prompt_bajo")) == bool(caso[2]), "altura del cartel (%s)" % caso[1])
		await _unload(lv)


## Capítulo 5 sin prólogo, en la fase `p`.
func _cap5(p: String) -> Node:
	var lv: Node = await _load("res://scenes/Cap05.tscn", "cap5")
	lv.debug_phase(p)
	await _sin_escena(lv)
	return lv


## Recorre las zonas de Oa con la puerta de verdad y devuelve cuando se ha montado la nueva.
func _cruza(lv: Node, zona: String) -> void:
	for p: Prop in lv.interactables:
		if String(p.get_meta("id")) == "zona_" + zona:
			lv.on_interact("zona_" + zona, p)
			break
	await _wait_until(func() -> bool: return lv.phase == "oa_" + zona, 4.0)
	await _sin_escena(lv)


## Vuelo de crucero: solo el Linterna veterano, en el aire y sosteniendo el rumbo.
func _test_crucero() -> void:
	_case = "crucero"
	var lv: Node = await _cap5("localizar")
	var h: Hal = lv.hal
	await _wait_until(func() -> bool: return lv.input_enabled(), 4.0)
	Input.action_press("move_right")
	await _wait_until(func() -> bool: return h.crucero > 0.98, 5.0)
	_check(h.crucero > 0.98, "se alcanza al sostener el rumbo (%.2f)" % h.crucero)
	var x0: float = h.wx
	await _seconds(0.5)
	_check(h.wx - x0 > 400.0, "va mucho más rápido (%.0f px en 0,5 s)" % (h.wx - x0))
	Input.action_release("move_right")
	await _seconds(0.8)
	_check(h.crucero < 0.05, "se pierde al soltar")
	h.veterano = false
	Input.action_press("move_right")
	await _seconds(0.8)
	Input.action_release("move_right")
	_check(h.crucero == 0.0, "sin ser veterano no se activa")
	_check(h.alt >= 69.0, "en el espacio no baja del cuadro")
	await _unload(lv)


## Sistema Hub: puerta que se abre, charla que cede el turno y paseo.
func _test_hub() -> void:
	_case = "hub"
	var lv: Node = await _cap5("causa")
	lv.clear_stage()
	lv.stage("oa", 4000, 500.0, 150.0)
	lv._goal_check = Callable()
	var h: Hal = lv.hal
	var puerta: Hub.Portal = Hub.puerta(lv, "archivo", 2000.0, "Archivo del Cuerpo", "archivo")
	_check(lv.interactables.any(func(p: Prop) -> bool: return String(p.get_meta("id")) == "zona_archivo"), "la puerta deja su punto de entrada")
	await _frames(3)
	_check(puerta.abre == 0.0, "cerrada de lejos")
	h.wx = 1950.0
	await _seconds(0.7)
	_check(puerta.abre > 0.9, "se abre al acercarse")
	var a: Node2D = lv.npc("alien", 1700.0, 60.0, 1)
	var b: Node2D = lv.npc("alien", 1850.0, 60.0, -1)
	await _wait_until(func() -> bool: return lv.hud.radio_libre(), 8.0)
	var c1: Hub.Charla = Hub.charla(lv, [a, b], [[0, "Hola."], [1, "Hola."]])
	var c2: Hub.Charla = Hub.charla(lv, [b, a], [[0, "Yo también quiero hablar."]])
	await _wait_until(func() -> bool: return c1.dichas > 0 or c2.dichas > 0, 3.0)
	await _seconds(0.4)
	_check((c1.i >= 0) != (c2.i >= 0), "solo habla una charla a la vez")
	var habla: Hub.Charla = c1 if c1.i >= 0 else c2
	_check(habla._globo.modulate.a > 0.5, "el globo se ve")
	lv.say("ANILLO", "Aviso de prueba.", 1.2)
	await _seconds(0.5)
	_check(habla._globo.modulate.a < 0.1, "calla mientras suena la radio")
	Hub.paseo(lv, a, [[1500.0, 0.2, 1], [1700.0, 0.2, -1]], 400.0)
	await _seconds(0.5)
	_check(a.wx < 1690.0, "el paseo mueve al personaje")
	lv.clear_stage()
	await _frames(3)
	_check(not is_instance_valid(puerta) and not is_instance_valid(c1) and Hub.Charla.activa == null, "al salir de la zona no queda nada")
	await _unload(lv)


## Sistema Rescate: ecos, nave, fragmentos desviados o que chocan, y lluvia completa.
func _test_rescate() -> void:
	_case = "rescate"
	var lv: Node = await _cap5("causa")
	lv.clear_stage()
	lv.stage("space", 5000, 500.0, 150.0)
	lv._goal_check = Callable()
	var h: Hal = lv.hal
	lv.place_hal(500.0, 150.0, 400.0)
	var ecos: Array = []
	var s: Rescate.Senal = Rescate.senal(lv, [[1500.0, 400.0], [4200.0, 300.0]])
	s.on_eco = func(i: int) -> void: ecos.append(i)
	await _frames(3)
	_check(ecos.is_empty() and s.quedan() == 2, "lejos no hay hallazgo")
	h.wx = 1400.0
	h.alt = 400.0
	await _frames(3)
	_check(ecos == [0] and s.quedan() == 1, "el eco se halla al llegar")
	var perdida: Array = [0]
	var n: Rescate.Nave = Rescate.nave(lv, 3000.0, 150.0, 350.0)
	n.on_lost = func() -> void: perdida[0] += 1
	var ll: Rescate.Lluvia = Rescate.lluvia(lv, n, [[0.0, 1, 350.0, false], [0.0, -1, 350.0, true]], 900.0)
	await _wait_until(func() -> bool: return lv.targets.size() >= 2, 3.0)
	var grande: Rescate.Fragmento = null
	for f: Variant in lv.targets:
		if f is Rescate.Fragmento and f.grande:
			grande = f
	_check(grande != null, "los fragmentos son objetivos")
	if grande != null:
		grande.pulled(h)
		_check(grande.desviado and not grande.is_target() and ll.resueltos == 1, "el gancho lo desvía")
	await _wait_until(func() -> bool: return ll.resueltos >= ll.total(), 6.0)
	_check(ll.impactos == 1 and n.hp < n.max_hp, "el que nadie para golpea la nave")
	n.golpe(9999.0)
	n.golpe(9999.0)
	_check(n.perdida and perdida[0] == 1, "la nave perdida avisa una sola vez")
	n.giro_meta = 0.0
	await _seconds(3.2)
	_check(n.giro == 0.0 and is_zero_approx(n.angulo()), "estabilizada, deja de girar")
	await _unload(lv)


## Expedientes: datos completos, sin repetir y con sitio en su zona; se guardan una vez.
func _test_expedientes() -> void:
	_case = "expedientes"
	var antes: Array = (Game.progress.get(Expedientes.CLAVE, []) as Array).duplicate()
	var Cap05: GDScript = load("res://scripts/levels/cap05.gd")
	var k: Dictionary = Cap05.get_script_constant_map()
	var vistos: Array = []
	for e: Dictionary in Expedientes.LISTA:
		_check(not vistos.has(e["id"]) and not String(e["texto"]).is_empty(), "%s: único y con texto" % e["id"])
		vistos.append(e["id"])
		_check(Expedientes.LUGAR.has(e["cap"]), "%s: el menú dice dónde está" % e["id"])
		if int(e["cap"]) == 5:
			_check((k["ANILLO"] as Array).has(e["zona"]) and (k["EXPEDIENTE_X"] as Dictionary).has(e["id"]), "%s: tiene sitio en Oa" % e["id"])
	_check(Expedientes.de_cap(5).size() == 6 and Expedientes.de_cap(6).size() == 6, "seis de Oa y seis de Korugar")
	for z: String in ["entreno", "archivo", "laboratorios", "plataforma"]:
		_check(not Expedientes.de_zona(z).is_empty(), "%s: tiene expedientes" % z)
	Game.progress[Expedientes.CLAVE] = []
	_check(Expedientes.recoger("luz_solida") and Expedientes.tiene("luz_solida"), "se recoge")
	_check(not Expedientes.recoger("luz_solida") and Expedientes.recogidos() == 1, "no se repite")
	_check(Expedientes.recogidos(5) == 1 and Expedientes.recogidos(6) == 0, "se cuentan por capítulo")
	_check(not Expedientes.recoger("no_existe"), "uno desconocido no se guarda")
	Game.progress[Expedientes.CLAVE] = antes
	Game.save_game()


## Oa: el anillo de zonas se recorre por las puertas; los tres avisos abren la reunión y,
## tras el rescate, hablar con Salaak lleva al cierre.
func _test_cap5_oa() -> void:
	_case = "cap5 Oa"
	var antes: Array = (Game.progress.get(Expedientes.CLAVE, []) as Array).duplicate()
	Game.progress[Expedientes.CLAVE] = []
	var lv: Node = await _cap5("oa_plataforma")
	_check(lv._puertas.size() == 2 and lv._puertas["entreno"].guia, "la puerta hacia el objetivo está marcada")
	_check(String(lv.hud.objective).contains("0/3"), "tres avisos pendientes")
	# conversaciones: todas existen en los dos actos y la segunda visita cambia
	for q: String in lv.QUIEN:
		for acto in 2:
			for sufijo: String in ["", "b"]:
				if q == "salaak" and acto == 1:
					continue
				_check(not lv._dialogo("%s_%d%s" % [q, acto, sufijo]).is_empty(), "%s: diálogo del acto %d%s" % [q, acto, sufijo])
	for z: String in ["entreno", "laboratorios", "archivo"]:
		await _cruza(lv, z)
		_check(lv.phase == "oa_" + z, "se entra en %s" % z)
		_check(lv.hal.wx > lv.bounds.y * 0.5, "entrando por la izquierda se aparece junto a la puerta derecha")
		for p: Prop in lv.interactables.duplicate():
			var id: String = String(p.get_meta("id"))
			if id.begins_with("exp_"):
				lv.on_poi(id, p)
				_check(Expedientes.tiene(id.trim_prefix("exp_")), "%s recogido" % id)
		var aviso: String = {"entreno": "kilowog_0", "laboratorios": "chp_0", "archivo": "tomar_re_0"}[z]
		for p: Prop in lv.interactables.duplicate():
			if String(p.get_meta("id")) == "talk_" + aviso:
				lv.on_interact("talk_" + aviso, p)
		_check(lv.cine.active, "%s conversa" % aviso)
		await _sin_escena(lv)
	_check(String(lv.hud.objective).contains("Cámara"), "con los tres avisos toca ir a la Cámara")
	await _cruza(lv, "camara")
	_check(lv.interactables.any(func(p: Prop) -> bool: return String(p.get_meta("id")) == "audiencia"), "la reunión puede empezar")
	lv._audiencia()
	await _wait_until(func() -> bool:
		if lv.cine.active and lv.phase != "sinestro":
			lv.cine.skip()
		return lv.phase == "sinestro", 6.0)
	_check(lv.phase == "sinestro", "tras la reunión, la terraza")
	await _unload(lv)
	# acto 1
	lv = await _cap5("acto1")
	_check(lv.phase == "oa_plataforma" and String(lv.hud.objective).contains("Salaak"), "tras el rescate, informar a Salaak")
	var n0: int = lv._npcs.size()
	lv.on_poi("aviso", null)
	_check(lv.phase == "aviso" and lv._npcs.size() == n0, "el aviso sigue en la misma escena")
	_check(lv.interactables.is_empty(), "sin puertas abiertas durante el aviso")
	await _unload(lv)
	Game.progress[Expedientes.CLAVE] = antes
	Game.save_game()


## Patrulla: la baliza siete vuelve a su sitio con el gancho, no a golpes.
func _test_cap5_patrulla() -> void:
	_case = "cap5 patrulla"
	var lv: Node = await _cap5("patrulla")
	lv.debug_phase("cumplir")
	var siete: Node2D = null
	for x: Variant in lv.targets:
		if x.get("en_rumbo") != null:
			siete = x
	_check(siete != null and not siete.en_rumbo, "la baliza siete está desplazada")
	if siete != null:
		siete.take_hit({"dmg": 20.0, "dir": 1})
		_check(not siete.en_rumbo, "golpearla no la recoloca")
		siete.pulled(lv.hal)
		await _wait_until(func() -> bool: return siete.en_rumbo, 4.0)
		_check(siete.en_rumbo, "el gancho la recoloca")
		await _frames(3)
		_check(String(lv.hud.objective).contains("estación"), "sigue la patrulla")
	await _unload(lv)


## Rescate de la Aurora: los cinco objetivos se encadenan y la nave puede perderse.
func _test_cap5_rescate() -> void:
	_case = "cap5 rescate"
	var lv: Node = await _cap5("localizar")
	var orden: Array = ["localizar", "fragmentos", "estabilizar", "pasajeros", "causa", "oa_plataforma"]
	for i in orden.size() - 1:
		_check(lv.phase == orden[i], "fase %s (es %s)" % [orden[i], lv.phase])
		_check(not String(lv.hud.objective).is_empty(), "%s: con objetivo" % orden[i])
		match String(orden[i]):
			"localizar":
				lv.place_hal(6000.0, 150.0, 340.0)
			"estabilizar":
				var pz: Entorno.Puzle = null
				for x: Variant in lv._decor:
					if x is Entorno.Puzle:
						pz = x
				_check(pz != null and lv._nave.giro_meta == 1.0, "la nave gira")
				lv.debug_phase("cumplir")
			"pasajeros":
				_check(lv.civs_left() == 5, "cinco pasajeros (%d)" % lv.civs_left())
				for c: Variant in lv.civs:
					c.state = "safe"
			_:
				lv.debug_phase("cumplir")
		var sig: String = orden[i + 1]
		await _wait_until(func() -> bool:
			if lv.cine.active and lv.phase != sig:
				lv.cine.skip()
			return lv.phase == sig, 14.0)
		await _sin_escena(lv)
	_check(lv.phase == "oa_plataforma" and lv._acto == 1, "vuelta a Oa tras el rescate")
	lv.debug_phase("fragmentos")
	await _sin_escena(lv)
	lv._nave.golpe(9999.0)
	await _wait_until(func() -> bool: return lv.deaths > 0, 6.0)
	_check(lv.deaths > 0 and lv.phase == "fragmentos", "perder la nave reintenta la fase")
	await _unload(lv)


## Historias opcionales: cada una se abre, se completa, se guarda y vuelve a su zona.
func _test_cap5_secundarias() -> void:
	var antes: Array = (Game.progress.get("cap5_side", []) as Array).duplicate()
	Game.progress["cap5_side"] = []
	var lv: Node = await _load("res://scenes/Cap05.tscn", "cap5")
	for k: String in lv.SIDES:
		_case = "cap5 historia " + k
		lv.debug_phase("side_" + k)
		await _sin_escena(lv)
		_check(lv.phase == "side_" + k, "se abre")
		_check(not String(lv.hud.objective).is_empty(), "tiene objetivo")
		lv._side_done(k)
		var zona: String = "oa_" + String(lv.SIDE_ZONA[k])
		await _wait_until(func() -> bool: return lv.phase == zona, 5.0)
		await _sin_escena(lv)
		_check(lv.phase == zona and (Game.progress["cap5_side"] as Array).has(k), "se guarda y vuelve a %s" % zona)
		_check(lv.interactables.any(func(p: Prop) -> bool: return String(p.get_meta("id")) == "side_" + k and String(p.get_meta("label")).begins_with("Repetir")), "se puede repetir")
	_case = "cap5 historias"
	_check((Game.progress["cap5_side"] as Array).size() == 7, "siete historias")
	await _unload(lv)
	Game.progress["cap5_side"] = antes
	Game.save_game()


## Vigas de la nave: nacen en el emisor y mueren sobre el casco dibujado, con cualquier giro.
func _test_cap5_amarres() -> void:
	_case = "cap5 amarres"
	var lv: Node = await _cap5("estabilizar")
	var pz: Entorno.Puzle = null
	var ar: Rescate.Armazon = null
	for x: Variant in lv._decor:
		if x is Entorno.Puzle:
			pz = x
	for x: Node in lv.world.find_children("*", "Node2D", true, false):
		if x is Rescate.Armazon:
			ar = x
	_check(pz != null and ar != null, "hay amarres y armazón")
	if pz == null or ar == null:
		await _unload(lv)
		return
	lv._goal_check = Callable()
	var nave: Rescate.Nave = lv._nave
	var img: Image = Rescate.Nave.SPRITE.get_image()
	if img.is_compressed():
		img.decompress()
	var esc: float = img.get_width() / Rescate.Nave.ANCHO
	_check(nave.mordazas.size() == pz.nodes.size(), "una mordaza por amarre")
	for m: Dictionary in nave.mordazas:
		# el centro y el borde de la mordaza (21 px) pisan casco en todo el contorno
		var fuera: int = 0
		for i in 9:
			var q: Vector2 = m["p"] + (Vector2.ZERO if i == 0 else Vector2.from_angle(i * TAU / 8.0) * 14.0)
			var px := Vector2i(q * esc + Vector2(img.get_size()) * 0.5)
			if img.get_pixelv(px).a < 0.5:
				fuera += 1
		_check(fuera == 0, "mordaza %s sobre el casco (%d fuera)" % [m["p"], fuera])
	_check(ar.is_processing() and ar.get_index() > nave.get_index(), "el armazón se calcula tras la nave")
	# apagado: ni viga ni mordaza
	await _frames(3)
	_check(nave.mordazas.all(func(m: Dictionary) -> bool: return float(m["k"]) == 0.0), "sin encender no hay mordazas")
	pz.nodes[0].turn_on()
	await _frames(2)
	_check(float(nave.mordazas[0]["k"]) == 0.0, "la mordaza espera a que llegue la viga")
	await _wait_until(func() -> bool: return float(nave.mordazas[0]["k"]) >= 1.0, 2.0)
	_check(float(nave.mordazas[0]["k"]) >= 1.0 and float(nave.mordazas[2]["k"]) == 0.0, "se cierra solo la suya")
	pz.nodes[1].turn_on()
	pz.nodes[2].turn_on()
	await _wait_until(func() -> bool: return float(nave.mordazas[2]["k"]) >= 1.0, 2.0)
	# barrido: giro completo a ambos lados, vaivén y golpe. El punto anclado se vuelve a llevar al
	# casco desde la transformación con la que se dibuja: tiene que ser siempre el mismo píxel
	var peor: float = 0.0
	var origen: float = 0.0
	var a0: float = 0.0
	var a1: float = 0.0
	for i in 60:
		nave.giro = 1.0
		nave.giro_meta = 1.0
		nave._t = i * 0.25
		nave.sacudida = 1.0 if i % 3 == 0 else 0.0
		await get_tree().process_frame
		a0 = minf(a0, nave.angulo())
		a1 = maxf(a1, nave.angulo())
		for n: Variant in pz.nodes:
			var dib: Vector2 = (nave.transform * nave.postura).affine_inverse() * ar.hasta(n)
			peor = maxf(peor, dib.distance_to(nave.mordazas[n.order]["p"]))
			origen = maxf(origen, ar.desde(n).distance_to(n.transform * Entorno.Nodo.EMISOR))
	_check(a0 < -0.15 and a1 > 0.15, "el barrido cubre los dos lados (%.2f a %.2f)" % [a0, a1])
	_check(peor < 0.1 and origen < 0.1, "vigas unidas en ambos extremos (%.3f / %.3f px)" % [peor, origen])
	# apagar suelta primero la mordaza y luego recoge la viga
	pz.nodes[2].off()
	await _wait_until(func() -> bool: return float(ar._k[2]) <= 0.0, 2.0)
	_check(float(ar._k[2]) <= 0.0 and float(nave.mordazas[2]["k"]) == 0.0, "apagado, se recoge entera")
	# repetir la fase no deja vigas ni mordazas de antes
	lv.debug_phase("estabilizar")
	await _sin_escena(lv)
	_check(lv._nave != nave and lv._nave.mordazas.size() == 3 and lv._nave.mordazas.all(func(m: Dictionary) -> bool: return float(m["k"]) == 0.0), "al repetir la fase empieza limpia")
	# sin nave, el armazón no falla
	lv._goal_check = Callable()
	lv._nave.queue_free()
	await _frames(4)
	await _unload(lv)


## Recuerdos de Abin Sur con los controles del jugador, en desorden y con pulsaciones de más.
func _test_cap5_recuerdos() -> void:
	_case = "cap5 recuerdos"
	var antes: Array = (Game.progress.get("cap5_side", []) as Array).duplicate()
	Game.progress["cap5_side"] = []
	var lv: Node = await _cap5("side_tomar_re")
	var h: Hal = lv.hal
	var ms: Array = lv._memorias
	_check(ms.size() == 3 and ms.all(func(m: Variant) -> bool: return m.visible and not m.abierto), "tres cristales a la vista desde el principio")
	await _wait_until(func() -> bool: return lv.input_enabled(), 4.0)
	await _frames(2)
	_check(ms[0].guia and not ms[1].guia and not ms[2].guia, "se señala uno solo, el más cercano")
	await _pulsa("interact")
	_check(lv._recuerdos_abiertos() == 0, "lejos, investigar no abre nada")
	# pasa de largo del primero y empieza por el último
	lv.place_hal(ms[2].wx - 120.0, 240.0, 0.0)
	await _frames(3)
	_check(String(lv.hud.prompt).contains("El último registro") and lv.hud.prompt_bajo, "cartel propio desde el fondo del pasillo, por debajo del cristal")
	_check(ms[2].guia, "la flecha cambia al más cercano")
	var exp0: int = lv.pois_found
	await _pulsa("interact")
	await _pulsa("interact")
	_check(ms[2].abierto and lv._recuerdos_abiertos() == 1 and lv.pois_found == exp0 + 1, "abre a la primera; repetir no cuenta dos veces")
	_check(not ms[2].guia and ms[1].guia, "la flecha pasa al siguiente sin abrir")
	_check(not ms[2].abrir(), "un cristal abierto no se reabre")
	# flotando y sin esperar a que Tomar-Re acabe la frase
	lv.place_hal(ms[1].wx + 100.0, 60.0, 260.0)
	await _frames(3)
	await _pulsa("interact")
	_check(lv._recuerdos_abiertos() == 2, "también en vuelo y con la radio hablando")
	lv.place_hal(ms[0].wx + 60.0, 100.0, 0.0)
	await _frames(3)
	await _pulsa("interact")
	await _frames(3)
	_check(lv._recuerdos_abiertos() == 3 and String(lv.hud.objective).contains("3/3"), "tres de tres (%s)" % lv.hud.objective)
	_check(ms.all(func(m: Variant) -> bool: return not m.guia) and String(lv.hud.prompt).is_empty(), "sin flecha ni cartel al terminar")
	_check(not lv.cine.active, "el cierre espera a que Tomar-Re acabe")
	await _wait_until(func() -> bool: return lv.cine.active, 22.0)
	_check(lv.cine.active, "y entonces llega la escena final")
	await _sin_escena(lv)
	await _wait_until(func() -> bool: return lv.phase == "oa_archivo", 6.0)
	_check(lv.phase == "oa_archivo" and (Game.progress["cap5_side"] as Array).has("tomar_re"), "se guarda y vuelve al Archivo")
	# repetir la historia: cristales cerrados y la exploración no se duplica
	var exp1: int = lv.pois_found
	var tot1: int = lv.pois_total
	lv.debug_phase("side_tomar_re")
	await _sin_escena(lv)
	_check(lv._memorias.size() == 3 and lv._recuerdos_abiertos() == 0, "al repetir vuelven a estar cerrados")
	lv._abre_recuerdo(0)
	_check(lv.pois_found == exp1 and lv.pois_total == tot1, "repetir no infla la exploración")
	await _unload(lv)
	Game.progress["cap5_side"] = antes
	Game.save_game()


## Pulsa y suelta una acción como un jugador.
func _pulsa(accion: String, dur: float = 0.08) -> void:
	# al empezar el fotograma: tras un temporizador, «recién pulsada» ya habría pasado
	await get_tree().process_frame
	Input.action_press(accion)
	await _seconds(dur)
	Input.action_release(accion)
	await _seconds(0.12)


## Patrulla: los aros cuentan si Hal los atraviesa en pantalla, aunque vuele a otra
## profundidad o con los pies por debajo del centro.
func _test_cap5_aros() -> void:
	_case = "cap5 aros"
	var lv: Node = await _cap5("patrulla")
	var h: Hal = lv.hal
	var ci: Vuelo.Circuito = null
	for x: Variant in lv._decor:
		if x is Vuelo.Circuito:
			ci = x
	# [caso, profundidad de Hal, altura respecto a la del aro, cuenta]
	for c: Array in [
		["centrado", 150.0, -90.0, true],
		["cuerpo dentro, pies bajo el borde", 150.0, -200.0, true],
		["cuerpo dentro, pies sobre el centro", 150.0, 45.0, true],
		["pies en el borde de arriba", 150.0, 105.0, true],
		["al fondo, alineado en pantalla", 10.0, -230.0, true],
		["en primer plano, alineado en pantalla", 255.0, 15.0, true],
		["claramente por encima", 150.0, 180.0, false],
		["claramente por debajo", 150.0, -330.0, false],
		["misma altitud pero muy desviado en pantalla", 0.0, 80.0, false],
	]:
		ci.reset()
		var g: Vuelo.Puerta = ci.gates[0]
		ci._px = g.wx - 40.0
		h.wx = g.wx + 40.0
		h.wz = float(c[1])
		h.alt = g.alt + float(c[2])
		ci._process(0.016)
		_check((ci.idx == 1) == bool(c[3]), "aro: %s" % c[0])
	await _unload(lv)


## Patrulla: la baliza siete se recoloca con clic derecho sin elegir PLATAFORMA, mire Hal
## hacia donde mire; después vuelve la construcción que llevaba.
func _test_cap5_clic_derecho() -> void:
	_case = "cap5 clic derecho"
	var lv: Node = await _cap5("patrulla")
	lv.debug_phase("cumplir")
	var h: Hal = lv.hal
	var siete: Node2D = null
	for x: Variant in lv.targets:
		if x.get("en_rumbo") != null:
			siete = x
	lv.place_hal(siete.wx - 380.0, 150.0, siete.alt - 110.0)
	await _wait_until(func() -> bool: return lv.input_enabled(), 4.0)
	h.set_construct(0)
	h.facing = -1  # de espaldas a la baliza
	for i in 4:
		if siete.en_rumbo:
			break
		for down: bool in [true, false]:
			var ev := InputEventMouseButton.new()
			ev.button_index = MOUSE_BUTTON_RIGHT
			ev.pressed = down
			ev.position = Vector2(960, 540)
			ev.global_position = ev.position
			Input.parse_input_event(ev)
			await _seconds(0.15)
		await _seconds(1.2)
	_check(siete.en_rumbo, "el clic derecho lanza el gancho a la baliza siete")
	_check(h.construct == 0, "vuelve a la construcción de antes (%d)" % h.construct)
	Controls.using_gamepad = false
	var pista: String = lv.hud.baliza_text() if lv.hud.has_method("baliza_text") else ""
	_check(pista.contains("CLIC DERECHO") and pista.contains("K") and not pista.contains("PLATAFORMA"), "la pista pide solo clic derecho o K (%s)" % pista)
	Controls.using_gamepad = true
	pista = lv.hud.baliza_text() if lv.hud.has_method("baliza_text") else ""
	_check(pista.contains("RB") and not pista.contains("CLIC"), "con mando, la pista pide RB (%s)" % pista)
	Controls.using_gamepad = false
	_check(lv.hud.gancho_text().contains("PLATAFORMA"), "el rescate sigue pidiendo PLATAFORMA")
	await _unload(lv)


## Los tramos con construcciones se pueden completar con los controles reales.
func _test_cap5_controles() -> void:
	_case = "cap5 controles: baliza"
	var lv: Node = await _cap5("patrulla")
	lv.debug_phase("cumplir")
	var h: Hal = lv.hal
	var siete: Node2D = null
	for x: Variant in lv.targets:
		if x.get("en_rumbo") != null:
			siete = x
	lv.place_hal(siete.wx - 380.0, 150.0, siete.alt - 110.0)
	await _wait_until(func() -> bool: return lv.input_enabled(), 4.0)
	await _pulsa("c5")
	for i in 4:
		if not siete.en_rumbo:
			await _pulsa("attack_heavy", 0.3)
			await _seconds(1.2)
	_check(siete.en_rumbo, "el gancho alcanza la baliza siete")
	await _unload(lv)
	_case = "cap5 controles: amarres"
	lv = await _cap5("estabilizar")
	h = lv.hal
	var pz: Entorno.Puzle = null
	for x: Variant in lv._decor:
		if x is Entorno.Puzle:
			pz = x
	await _wait_until(func() -> bool: return lv.input_enabled(), 4.0)
	for paso: Array in [[960.0, 480.0, "c5", "attack_heavy", 260.0], [1600.0, 20.0, "", "shield", 90.0], [2240.0, 480.0, "c4", "attack_light", 260.0]]:
		var antes: int = pz.lit_count()
		lv.place_hal(float(paso[0]) - float(paso[4]), 150.0, maxf(70.0, float(paso[1])))
		if String(paso[2]) != "":
			await _pulsa(String(paso[2]))
		for i in 4:
			if pz.lit_count() == antes:
				await _pulsa(String(paso[3]), 1.4 if paso[3] == "shield" else 0.3)
				await _seconds(0.7)
		_check(pz.lit_count() == antes + 1, "amarre %.0f con %s (%d)" % [paso[0], paso[3], pz.lit_count()])
	await _unload(lv)
	_case = "cap5 controles: puente"
	lv = await _cap5("pasajeros")
	lv.place_hal(1930.0, 150.0)
	await _wait_until(func() -> bool: return lv.input_enabled(), 4.0)
	await _pulsa("c5")
	await _pulsa("attack_light")
	var br: Construcciones.Brecha = null
	for x: Variant in lv._decor:
		if x is Construcciones.Brecha:
			br = x
	_check(br != null, "hay brecha")
	await _wait_until(func() -> bool: return br.crossed >= 1, 8.0)
	_check(br.crossed >= 1, "con el puente cruzan (%d)" % br.crossed)
	await _unload(lv)
	_case = "cap5 controles: aros"
	lv = await _cap5("patrulla")
	await _wait_until(func() -> bool: return lv.input_enabled(), 4.0)
	var ci: Vuelo.Circuito = null
	for x: Variant in lv._decor:
		if x is Vuelo.Circuito:
			ci = x
	lv.hal.alt = 330.0
	Input.action_press("move_right")
	await _wait_until(func() -> bool: return ci.idx >= 1, 4.0)
	Input.action_release("move_right")
	_check(ci.idx >= 1, "en crucero también cuenta el aro")
	await _unload(lv)


## Viaje entre planetas: el destino se monta una vez, en negro, y la pantalla se abre después.
func _test_viaje() -> void:
	for saltado: bool in [false, true]:
		_case = "viaje " + ("saltado" if saltado else "entero")
		var lv: Node = await _cap5("causa")
		var visto: Array = []     # opacidad del telón cada vez que se monta el destino
		var ref: Array = [null]
		var tr: Viaje.Trayecto = Viaje.rumbo_a(lv, "oa", [], func() -> void:
			visto.append((ref[0] as Viaje.Telon).opacidad())
			lv._start_phase("oa_plataforma"))
		ref[0] = tr.telon
		var telon: Viaje.Telon = tr.telon
		var id: int = telon.get_instance_id()
		_check(lv.hal.state == "cutscene" and absf(lv.hal.alt - 330.0) < 12.0, "Hal vuela hacia el planeta")
		_check(is_equal_approx(lv._cam_y, 440.0), "el plano empieza ya encuadrado")
		if saltado:
			await _seconds(0.3)
			lv.cine.skip()
			_check(visto.is_empty(), "al saltar, cierra a negro antes de montar")
		else:
			Engine.time_scale = 5.0
			await _wait_until(func() -> bool: return lv.hal.rig.scale.x < 0.5, 6.0)
			_check(lv.hal.rig.scale.x < 0.5 and visto.is_empty(), "Hal se aleja con el planeta en cuadro")
		await _wait_until(func() -> bool: return not visto.is_empty(), 6.0)
		_check(visto.size() == 1 and visto[0] >= 0.999, "el destino se monta en negro (%s)" % [visto])
		_check(lv.phase == "oa_plataforma" and lv.hal.rig.scale == Vector2.ONE, "llega a su tamaño")
		_check(is_instance_valid(telon) and telon.opacidad() > 0.5, "la pantalla sigue cerrada al montar")
		await _wait_until(func() -> bool: return not is_instance_id_valid(id), 4.0)
		Engine.time_scale = 1.0
		_check(not is_instance_id_valid(id) and visto.size() == 1, "se abre y se retira el telón")
		await _unload(lv)

	_case = "viaje interrumpido"
	var lv2: Node = await _cap5("causa")
	var llamadas: Array = [0]
	var tr2: Viaje.Trayecto = Viaje.rumbo_a(lv2, "qward", [], func() -> void: llamadas[0] += 1)
	var id2: int = tr2.telon.get_instance_id()
	await _seconds(0.2)
	lv2.cine.skip()
	await _frames(2)
	lv2._start_phase("localizar")
	await _wait_until(func() -> bool: return not is_instance_id_valid(id2), 3.0)
	_check(llamadas[0] == 0 and lv2.phase == "localizar", "otra fase cancela la llegada")
	_check(not is_instance_id_valid(id2) and not lv2._blacking, "sin negro pendiente")
	await _unload(lv2)


## 2011: G'nort al fondo y sin ser enano, Kilowog con su talla y Ch'p flotando a la altura del pecho.
func _reparto_2011(rigs: Array) -> void:
	var por: Dictionary = {}
	for r: HalRig in rigs:
		por[(r as LanternRig).look if r is LanternRig else "hal"] = r
	_check(por.size() == 6, "2011: seis figuras distintas (%s)" % str(por.keys()))
	var alto := func(k: String) -> float:
		var r: HalRig = por[k]
		return ((r.body_xf * (r.J["r_foot"] as Vector2)).y - (r.body_xf * (r.J["head"] as Vector2)).y) * r.scale.y
	var y_de := func(k: String, j: String) -> float:
		var r: HalRig = por[k]
		return r.position.y + (r.body_xf * (r.J[j] as Vector2)).y * r.scale.y
	var rel: float = alto.call("gnort") / alto.call("hal")
	_check(rel > 0.6 and rel < 0.85 and alto.call("gnort") > alto.call("katma") * 0.85, "2011: G'nort al fondo sin quedar enano (%.2f)" % rel)
	_check(alto.call("kilowog") > alto.call("tomar_re"), "2011: Kilowog más grande que la fila de atrás")
	_check(absf(y_de.call("chp", "chest") - y_de.call("hal", "chest")) < 70.0, "2011: Ch'p a la altura del pecho de Hal")
	for k: String in por:
		var r: HalRig = por[k]
		_check((r.material != null) == (k != "hal"), "2011: solo Hal queda nítido (%s)" % k)
		_check(k == "hal" or r.scale.y * r.size_mul < 3.0, "2011: %s más atrás que Hal" % k)
	_check(alto.call("chp") < alto.call("gnort") * 0.6, "2011: Ch'p, pequeño junto a los demás")
	_check(y_de.call("chp", "r_foot") < y_de.call("hal", "pelvis") + 60.0, "2011: Ch'p flota, no pisa")


## Prólogo del Capítulo 5: tiempos y frases intactos, un plano por año sin acumular los viejos,
## figuras sobre el diálogo y retrato con margen dentro de su cuadro.
func _test_cap5_prologo() -> void:
	_case = "cap5 prólogo"
	var lv: Node = await _load("res://scenes/Cap05.tscn", "cap5")
	lv.debug_phase("prologo")
	await _frames(2)
	var tiempos: Array = []
	for p: Array in lv.cine._steps:
		tiempos.append(p[3] if p[0] == "line" else (p[1] if p[0] == "wait" else p[0]))
	var esperado: Array = [0.9, 3.6]
	for i in 6:
		esperado.append_array(["call", 0.7, 3.2])
	esperado.append_array(["call", 0.9, "call", 3.2])
	_check(tiempos == esperado, "los tiempos de la escena no cambian (%s)" % str(tiempos))
	var F: GDScript = load("res://scripts/levels/cap05_flashback.gd")
	var h: CanvasLayer = lv._hitos
	lv.cine.play([["wait", 60.0]])
	for i in 6:
		h.mostrar(i)
		await _seconds(0.45)
		var rigs: Array = h._escena.find_children("*", "Node2D", true, false).filter(func(n: Node) -> bool: return n is RigBase)
		_check(h._ano.text == F.ANOS[i] and not rigs.is_empty(), "%s: plano montado" % F.ANOS[i])
		for r: RigBase in rigs:
			_check(r.position.y <= 340.0 and absf(r.position.x) < 900.0, "%s: figura fuera de cuadro (%s)" % [F.ANOS[i], r.position])
		if i == 4:
			_reparto_2011(rigs)
	# dos cambios seguidos: manda el último y no queda ningún plano suelto
	h.mostrar(1)
	h.mostrar(5)
	await _seconds(0.95)
	_check(h._ano.text == "2012" and h._velo.color.a < 0.01, "el último cambio manda y se abre del negro")
	_check(h.get_children().filter(func(n: Node) -> bool: return n is Node2D).size() == 1, "los planos viejos se liberan")
	_check(h._ano.get_theme_font("font") != load("res://fonts/JetBrainsMono.ttf"), "el año no usa la letra de terminal")
	for clave: String in F.FIGURAS:
		_check(clave.get_slice("_", 0) in F.ANOS, "%s: año desconocido" % clave)
	var hud: Node = lv.hud
	for vp: Vector2 in [Vector2(1920, 1080), Vector2(1920, 1440), Vector2(2560, 1080)]:
		for texto: String in ["Sí.", "Una frase larga de las que ocupan varias líneas en el cuadro. ".repeat(6)]:
			var caja: Rect2 = hud._dialog_box(vp, texto)
			_check(Rect2(Vector2.ZERO, vp).grow(-20.0).encloses(caja), "cuadro dentro de la pantalla (%s)" % caja)
			var lado: float = hud.CINE_HALF + 10.0
			var c: Vector2 = caja.position + Vector2(hud.CINE_AIRE + hud.CINE_HALF, caja.size.y * 0.5)
			_check(caja.grow(-12.0).encloses(Rect2(c - Vector2(lado, lado), Vector2(lado, lado) * 2.0)), "retrato con margen en su cuadro")
	# saltarlo encadena los planos en el mismo fotograma: no puede quedar ninguno a la vista
	for i in 6:
		h.mostrar(i)
	h.cerrar(0.6)
	await _wait_until(func() -> bool: return not is_instance_valid(h) or not h._negro.visible, 1.0)
	_check(is_instance_valid(h) and h.get_children().all(func(n: Node) -> bool: return not (n is Node2D) or not n.visible), "al saltarlo no queda ningún plano viejo a la vista")
	await _wait_until(func() -> bool: return not is_instance_valid(h), 1.0)
	_check(not is_instance_valid(h), "el prólogo se cierra")
	await _unload(lv)


## Cierre del Capítulo 5: de la terraza a Korugar y a la cartela, sin reiniciar la música.
func _test_viaje_cap5() -> void:
	_case = "viaje cap5"
	var lv: Node = await _cap5("aviso")
	await _wait_until(func() -> bool: return lv.phase == "destino", 4.0)
	var trayectos: Array = lv._decor.filter(func(n: Variant) -> bool: return is_instance_valid(n) and n is Viaje.Trayecto)
	_check(lv.phase == "destino" and trayectos.size() == 1, "el despegue lleva al viaje común")
	if trayectos.size() == 1:
		_check(trayectos[0].planeta == "korugar", "rumbo a Korugar")
		var telon: Viaje.Telon = trayectos[0].telon
		var pistas: int = Sfx.musica.reproducciones
		var amb: int = Sfx.ambiente.reproducciones
		lv.cine.skip()
		await _wait_until(func() -> bool: return lv._end_card != null, 3.0)
		_check(lv._end_card != null and telon.cerrado(), "la cartela sale sobre negro")
		await _wait_until(func() -> bool: return lv.finished, 8.0)
		_check(lv.finished and is_instance_valid(telon) and telon.cerrado(), "sigue en negro en los resultados")
		_check(Sfx.musica.tema_actual == "cierre" and Sfx.musica.reproducciones == pistas, "la música no se reinicia")
		_check(Sfx.ambiente.reproducciones == amb, "ni el ambiente")
	await _unload(lv)


## Menú: Archivo → Operaciones enseña los expedientes y oculta los que faltan.
func _test_menu_operaciones() -> void:
	_case = "menú operaciones"
	var antes: Array = (Game.progress.get(Expedientes.CLAVE, []) as Array).duplicate()
	Game.progress[Expedientes.CLAVE] = ["luz_solida"]
	var t: Node = await _load("res://scenes/Title.tscn", "sim")
	t._archive_tab = "ops"
	var caja := VBoxContainer.new()
	t.add_child(caja)
	var md: Node = t._archive_detail(caja)
	await _frames(3)
	var abiertos: int = 0
	for e: Dictionary in md._items:
		abiertos += int(not bool(e["locked"]))
	_check(md._items.size() == Expedientes.LISTA.size() and abiertos == 1, "todas las fichas, una abierta (%d, %d)" % [md._items.size(), abiertos])
	var tabs := UTabs.new()
	tabs.setup([["A", "a"], ["B", "b"], ["C", "", false], ["D", "d"], ["E", "", false]], "a")
	t.add_child(tabs)
	await _frames(2)
	_check(tabs.button_for("b").find_valid_focus_neighbor(SIDE_RIGHT) == tabs.button_for("d"), "→ salta la pestaña desactivada")
	_check(tabs.button_for("d").find_valid_focus_neighbor(SIDE_LEFT) == tabs.button_for("b"), "← vuelve a la anterior")
	await _unload(t)
	Game.progress[Expedientes.CLAVE] = antes
	Game.save_game()


# ------------------------------------------------------------ Capítulo 6

func _cap6(p: String) -> Node:
	var lv: Node = await _load("res://scenes/Cap06.tscn", "cap6")
	lv.debug_phase(p)
	await _sin_escena(lv)
	return lv


func _interactua(lv: Node, id: String) -> bool:
	for p: Prop in lv.interactables.duplicate():
		if String(p.get_meta("id")) == id:
			lv.interactables.erase(p)  # como LevelBase al pulsar el botón
			lv.on_interact(id, p)
			return true
	return false


## Espera a que el nivel llegue a `fase`, saltando las escenas que salgan.
func _hasta_fase(lv: Node, fase: String, limite: float = 8.0) -> bool:
	await _wait_until(func() -> bool:
		if lv.cine.active and lv.phase != fase:
			lv.cine.skip()
		return lv.phase == fase, limite)
	return lv.phase == fase


## Guion: todas las voces del capítulo tienen ficha y están las frases pedidas.
func _test_cap6_guion() -> void:
	_case = "cap6 guion"
	var txt: String = FileAccess.get_file_as_string("res://scripts/levels/cap06.gd")
	var re := RegEx.create_from_string("\"line\", \"([^\"]+)\"|say\\(\"([^\"]+)\"")
	var voces: Dictionary = {}
	for m: RegExMatch in re.search_all(txt):
		voces[m.get_string(1) + m.get_string(2)] = true
	for v: String in voces:
		_check(Reparto.CAST.has(v), "%s: tiene ficha en el reparto" % v)
	for f: String in ["Green Lantern Hal Jordan, del Sector 2814. Solicito autorización para aterrizar.",
		"Entonces no tendrá ningún problema aquí.", "No, Katma. Tú no lo conoces como yo.", "Quizá ese sea precisamente el problema, Hal.",
		"La seguridad se convirtió en vigilancia. La justicia se convirtió en obediencia.", "El orden tiene un precio, Hal. Siempre lo ha tenido."]:
		_check(txt.contains(f), "está la frase «%s»" % f)


## Llegada: el pasillo escoltado acaba en la plataforma y solo el registro abre la ciudad.
func _test_cap6_llegada() -> void:
	_case = "cap6 llegada"
	var lv: Node = await _cap6("aproximacion")
	_check(lv.hal.guided and lv.guided_rings_total == 8, "vuelo guiado con ocho aros (%d)" % lv.guided_rings_total)
	for i in 6:
		lv.debug_phase("avanza")
		await _frames(2)
	_check(await _hasta_fase(lv, "plataforma"), "el pasillo termina en la plataforma")
	await _sin_escena(lv)
	_check(not lv.hal.guided and lv.hal.state != "cutscene", "Hal vuelve a tener el control")
	lv.place_hal(2800.0, 150.0)
	await _seconds(0.4)
	_check(lv.phase == "plataforma" and not lv._blacking, "sin registrarse no se entra en la ciudad")
	_check(_interactua(lv, "talk_oficial"), "se puede hablar con el oficial")
	await _sin_escena(lv)
	lv.place_hal(2800.0, 150.0)
	_check(await _hasta_fase(lv, "ciudad"), "registrado, se entra")
	await _unload(lv)


## Ciudad: las charlas callan al pasar un soldado y las tres escenas traen el mensaje de Katma.
func _test_cap6_ciudad() -> void:
	_case = "cap6 ciudad"
	var lv: Node = await _cap6("ciudad")
	_check(lv._charlas.size() == 3 and lv._soldados.size() == 2, "conversaciones y rondas")
	var ch: Hub.Charla = lv._charlas[0]
	var s: Node2D = lv._soldados[0]
	s.wx = 2300.0
	lv.place_hal(960.0, 150.0)
	await _wait_until(func() -> bool: return ch.i >= 0, 14.0)
	_check(ch.i >= 0, "los vecinos conversan cerca de Hal")
	s.wx = ch.gente[0].wx + 200.0
	await _frames(4)
	_check(ch.i < 0, "y callan cuando pasa un soldado")
	for id: String in ["talk_panadera", "look_camaras", "look_documentos"]:
		if not _interactua(lv, id):
			_check(_interactua(lv, id.replace("look_", "talk_")), "%s: existe" % id)
		_check(lv.phase == "ciudad", "sigue en la ciudad")
		await _frames(2)
		if lv.cine.active:
			lv.cine.skip()
		await _frames(2)
	_check(await _hasta_fase(lv, "senal"), "el mensaje de Katma lleva a la calle del canal")
	await _unload(lv)


## Saltar una escena con el fundido anterior aún abriéndose no deja la fase parada.
func _test_cap6_saltar_en_fundido() -> void:
	_case = "cap6 saltar en fundido"
	var lv: Node = await _cap6("senal")
	_check(_interactua(lv, "puerta"), "la puerta del canal")
	await _wait_until(func() -> bool: return lv.phase == "encuentro", 4.0)
	await _frames(3)
	_check(lv._blacking and lv.cine.active, "la escena empieza durante el fundido")
	lv.cine.skip()
	await _wait_until(func() -> bool: return lv.phase == "localizar", 6.0)
	_check(lv.phase == "localizar", "y saltarla lleva a la fase siguiente")
	await _unload(lv)


## Vigilancia: lo que ve un ojo es su haz; por la espalda se contiene, de frente se da el aviso.
func _test_vigilancia() -> void:
	_case = "vigilancia"
	var lv: Node = await _cap6("llamada")
	lv.interactables.clear()
	var r: Vigilancia.Red = Vigilancia.red(lv)
	var fallos: Array = [0]
	r.on_alarma = func() -> void: fallos[0] += 1
	var c: Vigilancia.Camara = r.camara(1000.0, 60.0, 430.0, PI * 0.5, PI * 0.5)
	lv.place_hal(1000.0, 60.0)
	_check(c.ve(lv.hal) > 0.0, "bajo la cámara, ve a Hal")
	lv.place_hal(1500.0, 60.0)
	_check(c.ve(lv.hal) == 0.0, "fuera del haz, no")
	lv.place_hal(1000.0, 60.0)
	await _wait_until(func() -> bool: return fallos[0] > 0, 6.0)
	_check(fallos[0] == 1 and r.sospecha < 0.2, "quedarse bajo la luz da la alarma, una vez")
	c.take_hit({"dmg": 1.0, "dir": 1})
	_check(c.apagado and c.ve(lv.hal) >= 0.0 and not c.is_target(), "un golpe la apaga")
	r.reinicia()
	await _seconds(1.8)
	_check(fallos[0] == 1 and r.sospecha == 0.0, "apagada ya no ve")
	var p: Vigilancia.Patrulla = r.patrulla(1400.0, 1401.0, 60.0)
	p.facing = 1
	lv.place_hal(1500.0, 60.0)
	p.take_hit({"dmg": 5.0, "dir": 1})
	_check(not p.apagado and r.sospecha > 0.2, "de frente se cubre y avisa")
	p.facing = 1
	lv.place_hal(1300.0, 60.0)
	p.take_hit({"dmg": 5.0, "dir": 1})
	_check(p.estado == "contenido" and is_instance_valid(p), "por la espalda queda contenido, no herido")
	p.libera()
	_check(p.estado == "ronda" and p.is_target(), "un compañero puede soltarlo")
	var s: Vigilancia.Sensor = r.sensor(800.0, 0.0, 300.0, 1.0, 1.0)
	s.reloj = 0.2
	_check(s.luce(), "sensor encendido")
	s.reloj = 1.2
	_check(not s.luce(), "y apagado a su tiempo")
	await _unload(lv)


## Los cinco objetivos de la Administración, uno detrás de otro.
func _test_cap6_instalacion() -> void:
	_case = "cap6 objetivo 1"
	var antes: Dictionary = Game.progress.duplicate(true)
	Game.progress[Expedientes.CLAVE] = []
	var lv: Node = await _cap6("localizar")
	lv.red.activa = false
	for r: Actor in lv._repetidores:
		lv.place_hal(r.wx, 100.0, r.alt)
		await _wait_until(func() -> bool:
			lv.hal.alt = r.alt
			lv.hal.valt = 0.0
			return r.leido, 4.0)
		_check(r.leido, "repetidor a %.0f medido al quedarse a su altura" % r.alt)
	_check(await _hasta_fase(lv, "infiltracion", 14.0), "las tres señales localizan la instalación")
	await _sin_escena(lv)

	_case = "cap6 objetivo 2"
	lv.place_hal(2000.0, 150.0)
	await _frames(3)
	_check(lv._punto == 1, "punto de control en la galería")
	lv.red.on_alarma.call()
	await _wait_until(func() -> bool: return absf(lv.hal.wx - 1950.0) < 5.0, 3.0)
	_check(absf(lv.hal.wx - 1950.0) < 5.0 and lv.phase == "infiltracion", "la alarma devuelve al último punto")
	await _wait_until(func() -> bool: return not lv._blacking, 4.0)
	lv.place_hal(lv.ESCOTILLA.x, 150.0, lv.ESCOTILLA.y)
	_check(await _hasta_fase(lv, "registros"), "por el conducto se entra en el archivo")
	await _sin_escena(lv)

	_case = "cap6 objetivo 3"
	var pz: Entorno.Puzle = null
	for x: Variant in lv._decor:
		if is_instance_valid(x) and x is Entorno.Puzle:
			pz = x
	_check(pz != null and pz.nodes.size() == 3, "tres cierres")
	_check(not _interactua(lv, "prueba_kor_detenciones"), "sin abrirlos no hay pruebas que copiar")
	for n: Variant in pz.nodes:
		n.turn_on()
		await _frames(2)
	await _wait_until(func() -> bool: return lv.interactables.size() >= 5, 4.0)
	_check(lv.interactables.size() == 5, "aparecen las cinco pruebas (%d)" % lv.interactables.size())
	for d: Array in lv.PRUEBAS:
		_interactua(lv, "prueba_" + String(d[0]))
		await _frames(2)
	_check(Expedientes.recogidos(6) == 5, "cinco expedientes en el Archivo (%d)" % Expedientes.recogidos(6))
	_check(await _hasta_fase(lv, "colaboradores", 45.0), "salta la alarma y toca el muelle")
	await _sin_escena(lv)

	_case = "cap6 objetivo 4"
	var g: Actor = lv._grupo
	var t: Actor = lv._torretas[0]
	g.wx = t.wx - 100.0
	lv.place_hal(g.wx + 20.0, g.wz)
	var hp: float = g.hp
	await _wait_until(func() -> bool: return g.hp < hp, 6.0)
	_check(g.hp < hp, "sin cubrirlos, la torreta los hiere")
	t._reloj = 0.0
	hp = g.hp
	await _wait_until(func() -> bool:
		lv.hal.shielding = true
		return t.paradas > 0, 6.0)
	_check(t.paradas > 0 and is_equal_approx(g.hp, hp), "con el escudo al lado no les llega")
	_check(g.cubiertos, "mientras disparan, se agachan")
	for x: Actor in lv._torretas:
		x.rompe()
	g.wx = g.meta_x - 60.0
	lv.place_hal(g.wx, g.wz)
	_check(await _hasta_fase(lv, "escape", 14.0), "a salvo, queda salir")
	await _sin_escena(lv)

	_case = "cap6 objetivo 5"
	var im: Impulso.Red = lv._impulso
	_check(im != null and im.columnas.size() == 5 and lv.walls.size() == 5, "cinco columnas, cada una con su cortina")
	await get_tree().create_timer(0.6).timeout
	_check(not im.corre and is_equal_approx(im.left, im.limite), "el reloj no corre hasta usar la primera")
	var muro: float = im.columnas[0].cortina.wx
	_check(lv.clamp_walls(muro + 60.0, muro - 60.0) == muro - 48.0, "ni con un tirón de fotogramas se cruza")
	# la cortina frena a Hal dentro del ancho de su columna, a cualquier altura
	lv.hal.can_fly = true
	lv.place_hal(im.columnas[0].wx - 150.0, 150.0, 600.0)
	Input.action_press("move_right")
	await _wait_until(func() -> bool: return lv.hal.vx < 5.0 and lv.hal.wx > im.columnas[0].wx, 2.0)
	_check(im.idx == 0 and not im.lanzando() and absf(lv.hal.wx - im.columnas[0].wx) < Impulso.SEMI, "por encima de la luz solo está la cortina")
	Input.action_press("descend")
	await _wait_until(func() -> bool: return im.lanzando(), 2.0)
	Input.action_release("descend")
	_check(im.lanzando(), "bajando pegado a la cortina se entra en la columna")
	var antes_r: float = im.left
	await _wait_until(func() -> bool: return im.idx == 1, 3.0)
	_check(im.idx == 1 and lv.hal.state == "free" and lv.hal.wx > im.columnas[0].cortina.wx, "y deja a Hal al otro lado, con el mando")
	_check(antes_r - im.left < 0.1, "cargar y lanzar no gasta reloj")
	Input.action_release("move_right")
	im.left = 0.01
	await _wait_until(func() -> bool: return im.fails == 1 and not im._espera, 4.0)
	_check(im.idx == 1 and absf(lv.hal.wx - im.columnas[0].salida.x) < 5.0 and im.left >= 4.0 * im.por_columna, "sin tiempo se sigue desde la última columna (%.1f s)" % im.left)
	im.left = im.limite
	await _wait_until(func() -> bool: return not lv._blacking and lv.input_enabled(), 4.0)
	# volando de verdad: la dirección mantenida y subiendo o bajando hacia la luz
	Input.action_press("move_right")
	await _wait_until(func() -> bool:
		if not is_instance_valid(im) or im.done:
			return true
		var c: Impulso.Columna = im.columnas[im.idx]
		var d: float = c.base + 100.0 - lv.hal.alt
		for a: String in ["ascend", "descend"]:
			Input.action_release(a)
		if absf(d) > 60.0 and not im.lanzando():
			Input.action_press("ascend" if d > 0.0 else "descend")
		return false, 40.0)
	for a: String in ["move_right", "ascend", "descend"]:
		Input.action_release(a)
	_check(im.done and im.left > 3.0, "se sale volando con margen (%.1f de %.0f s)" % [im.left, im.limite])
	_check(await _hasta_fase(lv, "refugio", 10.0), "fuera del distrito")
	await _sin_escena(lv)

	_case = "cap6 cuaderno"
	_check(_interactua(lv, "diario"), "el cuaderno del soldado está en el refugio")
	await _sin_escena(lv)
	_check(Expedientes.recogidos(6) == 6, "seis expedientes de Korugar")
	_check(not _interactua(lv, "diario"), "no se recoge dos veces")
	_check(_interactua(lv, "katma"), "Katma espera")
	_check(await _hasta_fase(lv, "emboscada", 10.0), "la discusión acaba con la Guardia en la calle")
	await _unload(lv)
	# con todo recogido, repetir el capítulo no bloquea nada
	lv = await _cap6("refugio")
	_check(not _interactua(lv, "diario") and _interactua(lv, "katma"), "repetido: sin cuaderno y con salida")
	await _unload(lv)
	Game.progress = antes
	Game.save_game()


## Volver tras una alarma deja a Hal en un sitio seguro: quien se para a pensar no salta otra.
func _test_cap6_puntos_seguros() -> void:
	for f: String in ["senal", "localizar", "infiltracion"]:
		_case = "cap6 puntos seguros " + f
		var lv: Node = await _cap6(f)
		var vuelve: Callable = lv.red.on_alarma.get_bound_arguments()[1]
		var alarmas: Array = [0]
		lv.red.on_alarma = func() -> void: alarmas[0] += 1
		for i in {"senal": 1, "localizar": 3, "infiltracion": lv.PUNTOS.size()}[f]:
			if f == "localizar" and i > 0:
				lv._repetidores[i - 1].leido = true
			elif f == "infiltracion":
				lv._punto = i
			vuelve.call()
			lv.red.reinicia()
			alarmas[0] = 0
			Engine.time_scale = 3.0
			await get_tree().create_timer(12.0).timeout
			Engine.time_scale = 1.0
			_check(alarmas[0] == 0, "en el punto %d nadie lo ve (%d alarmas, x %.0f, altura %.0f)" % [i, alarmas[0], lv.hal.wx, lv.hal.alt])
		await _unload(lv)


## Emboscada: tres oleadas; en la última, la Guardia de Sinestro.
func _test_cap6_emboscada() -> void:
	_case = "cap6 emboscada"
	var lv: Node = await _cap6("emboscada")
	for i in 2:
		_check(lv._oleada == i + 1 and lv.enemies_alive() >= 3, "oleada %d (%d enemigos)" % [i + 1, lv.enemies_alive()])
		for e: Variant in lv.enemies.duplicate():
			if is_instance_valid(e):
				e._surrender()
		await _wait_until(func() -> bool:
			if lv.cine.active:
				lv.cine.skip()
			return lv._oleada == i + 2 and lv.enemies_alive() >= 3, 6.0)
	var guardias: Array = lv.enemies.filter(func(e: Variant) -> bool: return e is GuardiaSinestro)
	_check(guardias.size() == 2, "dos guardias (%d)" % guardias.size())
	await _sin_escena(lv)
	_check(is_instance_valid(lv._aliada) and lv._aliada.activo(), "Katma sigue peleando")
	for e: Variant in lv.enemies.duplicate():
		if is_instance_valid(e):
			e._surrender()
	await _wait_until(func() -> bool: return lv.cine.active, 3.0)
	_check(lv._aliada.hace == "fuera", "al acabar, Katma deja la línea de combate")
	_check(await _hasta_fase(lv, "comandante", 8.0) and lv.katma == null, "y el duelo empieza sin ella")
	for g: Variant in guardias:
		_check(g.rig is GuardiaSinestro.Rig and g.max_hp > 0.0, "con su propio uniforme")
	await _unload(lv)


## Katma pelea: abre guardias por la espalda, cubre del fuego cruzado, ata, y nunca remata.
func _test_cap6_katma() -> void:
	_case = "cap6 katma"
	var lv: Node = await _cap6("emboscada")
	var a: Aliado = lv._aliada
	var q: Escuadra = lv._escuadra
	lv.clear_enemies()
	lv._goal_text = ""
	lv._goal_check = Callable()
	q._pon("respiro")
	q.set_process(false)
	lv.place_hal(1500.0, 150.0)
	lv.spawn_real([["heavy", 1800, 150]], lv.FRIO)
	var h: SoldadoKorugar = lv.enemies[-1]
	h.cd = 99.0
	a._cd["flanco"] = 0.0
	await _wait_until(func() -> bool: return h.guard_broken_t > 0.0, 5.0)
	_check(h.guard_broken_t > 0.0 and lv.katma.wx > h.wx, "rodea al antidisturbios y le abre la guardia")
	for i in 30:
		a._golpea(h, 50.0, -1, 0.1)
	_check(not h.dead and h.hp >= h.max_hp * 0.11, "no remata (%.0f de %.0f)" % [h.hp, h.max_hp])
	lv.clear_enemies()
	lv.spawn_real([["infantry", 1900, 150]], lv.FRIO)
	var s: SoldadoKorugar = lv.enemies[-1]
	s.hp = s.max_hp * 0.2
	for i in 60:
		a._golpea(s, 8.0, 1, 0.1)
	_check(not s.surrendered and not s.dead, "ni hace que se rindan")
	s.hp = s.max_hp
	s._set_state("approach")
	for k: String in a._cd:
		a._cd[k] = 99.0
	a._cd["atadura"] = 0.0
	a._deja()
	s._begin("shoot", 3.0)
	await _wait_until(func() -> bool: return a.hace == "atadura", 1.0)
	_check(a.hace == "atadura" and s.state == "hurt", "encierra al que iba a disparar")
	await _wait_until(func() -> bool: return a.hace == "", 4.0)
	_check(not lv.katma.has_meta("holding"), "y suelta la burbuja")
	# cúpula: cubriendo a Hal, como en el juego
	a._empieza("cobertura")
	a._lado = 1.0
	a._levanta_cupula()
	lv.place_hal(lv.katma.wx + 60.0, lv.katma.wz, lv.katma.alt)
	var hp: float = lv.hal.hp
	lv.hal.invuln = 0.0
	lv.enemy_attack_box([lv.hal.wx - 100.0, lv.hal.wx + 100.0, lv.hal.wz, 90.0, 0.0, 300.0], null, {"dmg": 20.0, "dir": 1})
	_check(lv.hal.hp == hp and a.cubre_a(lv.hal), "su cúpula para lo que cae del cielo")
	var p: Projectile = lv.spawn_projectile(1, Vector3(lv.katma.wx + 330.0, lv.katma.wz, lv.katma.alt + 100.0), Vector3(-900, 0, 0), 8.0)
	await _wait_until(func() -> bool: return not is_instance_valid(p), 1.0)
	_check(not is_instance_valid(p) and lv.hal.hp == hp, "y los disparos")
	a._deja()
	for i in 20:
		a._mueve(0.05, Vector3(-700.0, 0.0, 0.0))
	_check(lv.katma.facing == -1 and lv.katma.rig.root_rot < -0.8, "hacia la izquierda vuela de cara")
	a.clava(true)
	_check(not a.activo() and a.hace == "clavada", "clavada, no ayuda")
	a.clava(false)
	_check(a.activo() and a._cupula == null, "liberada, vuelve")
	await _unload(lv)


## Escuadra: una maniobra cada vez, avisada, que se corta golpeando a quien la hace.
func _test_cap6_escuadra() -> void:
	_case = "cap6 escuadra"
	var lv: Node = await _cap6("emboscada")
	var q: Escuadra = lv._escuadra
	lv._aliada.set_process(false)
	for e: Variant in lv.enemies:
		e._set_state("approach")
		e.cd = 99.0
	q.lanza("cruzado")
	await _wait_until(func() -> bool: return q._paso == "avisa", 4.0)
	var t: Array = q._tir.duplicate()
	_check(t.size() == 2 and (t[0].wx - lv.hal.wx) * (t[1].wx - lv.hal.wx) < 0.0, "uno a cada lado de Hal")
	var bl: Vector3 = q._blanco
	var n: int = lv.projectiles.size()
	lv.hal.alt = 400.0
	lv.hal.valt = 0.0
	await _frames(5)
	_check(q._blanco == bl and lv.projectiles.size() == n, "la línea avisa antes de disparar y no persigue")
	t[0].take_hit({"dmg": 1.0, "dir": 1, "stun": 0.8})
	await _frames(3)
	_check(q._tir.size() == 1, "golpear a uno corta su fuego")
	await _wait_until(func() -> bool: return q.tiempo == "respiro", 5.0)
	_check(q.tiempo == "respiro" and t.all(func(x: SoldadoKorugar) -> bool: return x.orden == ""), "después, un respiro")
	lv.clear_enemies()
	lv.spawn_real([["heavy", 1900, 150], ["infantry", 2050, 150]], lv.FRIO)
	var h: SoldadoKorugar = lv.enemies[-2]
	var s: SoldadoKorugar = lv.enemies[-1]
	lv.place_hal(1400.0, 150.0)
	for e: SoldadoKorugar in [h, s]:
		e._set_state("approach")
		e.cd = 99.0
	h.facing = -1
	q.lanza("paves")
	await _frames(3)
	var hp: float = s.hp
	s.take_hit({"dmg": 10.0, "dir": 1})
	_check(s.hp == hp and s.orden == "tras", "de frente, el escudo cubre al de detrás")
	s.take_hit({"dmg": 1.0, "dir": -1})
	_check(s.hp < hp, "por la espalda, no")
	s._set_state("approach")
	s.stun = 0.0
	h.guard_broken_t = 2.0
	await _frames(3)
	_check(q.maniobra == "" and s.orden == "", "rota la guardia, se deshace la formación")
	lv._aliada.set_process(true)
	s._set_state("approach")
	q.lanza("supresion")
	await _wait_until(func() -> bool: return lv._aliada.hace == "clavada", 3.0)
	_check(lv._aliada.hace == "clavada", "la supresión clava a Katma")
	s.take_hit({"dmg": 1.0, "dir": -1, "stun": 0.8})
	await _frames(3)
	_check(lv._aliada.activo(), "y golpear al tirador la libera")
	await _unload(lv)


## Comandante Dren: cerrado de frente, ventana tras atacar, emisores, tropa que duda, rendición.
func _test_cap6_comandante() -> void:
	_case = "cap6 comandante"
	var lv: Node = await _cap6("comandante")
	var b: ComandanteBoss = lv.jefe
	_check(lv.hud.boss == b and b.state == "acecho", "empieza el duelo")
	_check(lv.katma == null and lv.allies.is_empty() and lv.enemies_alive() == 0, "Hal está solo con él")
	# el ciclo sale siempre en el mismo orden
	for f in [1, 3]:
		b.fase = f
		b._paso_ciclo = 0
		var visto: Array = []
		for k in 3:
			lv.place_hal(b.wx - 500.0, b.wz)
			b._pon("acecho")
			b._cd = 0.0
			b._acecha(0.016, lv.hal)
			visto.append(b.atk)
		_check(visto == ComandanteBoss.CICLO[f].slice(0, 3), "fase %d en orden (%s)" % [f, visto])
	b._cadena = 0
	b._descubre()
	_check(b.state == "acecho", "en la fase 3 encadena")
	b._descubre()
	_check(b.en_ventana(), "y al segundo se descubre")
	b.fase = 1
	b._paso_ciclo = 0
	lv.place_hal(b.wx - 300.0, b.wz)
	b._pon("acecho")
	b.facing = -1
	var hp: float = b.hp
	b.take_hit({"dmg": 20.0, "dir": 1})
	_check(b.hp == hp, "de frente no le entra nada")
	b.take_hit({"dmg": 20.0, "dir": 1, "breaks_guard": true})
	_check(b.hp == hp and b.en_ventana(), "un golpe que rompe la guardia abre la ventana")
	b.take_hit({"dmg": 20.0, "dir": 1})
	_check(b.hp < hp - 20.0, "en la ventana recibe más daño")
	b.hp = b.max_hp * 0.67
	b.take_hit({"dmg": 300.0, "dir": 1})
	_check(b.fase == 2 and b.blindado() and b.hp > b.max_hp * 0.5, "segunda fase, con emisores")
	hp = b.hp
	b.take_hit({"dmg": 50.0, "dir": 1})
	_check(b.hp == hp, "con los emisores en pie, invulnerable")
	for e: Variant in b.emisores:
		e.pulled(lv.hal)
	_check(not b.blindado() and b.state == "aturdido", "rotos los dos, queda aturdido")
	b.hp = b.max_hp * 0.34
	b.take_hit({"dmg": 300.0, "dir": 1})
	_check(b.fase == 3 and b.hp > 0.0, "tercera fase")
	await _frames(3)
	_check(lv.enemies_alive() == 0 and lv._tropa.all(func(x: Variant) -> bool: return x.get("pose") == lv.FIRMES), "sus soldados dejan de obedecer")
	b._pon("expuesto")
	var antes: String = lv.hal.state
	lv.hal.state = "dead"
	b.take_hit({"dmg": 900.0, "dir": 1})
	_check(b.state != "rendido", "con Hal caído, un disparo suelto no gana el duelo")
	lv.hal.state = antes
	b.take_hit({"dmg": 900.0, "dir": 1})
	_check(b.state == "rendido" and b.surrendered and is_instance_valid(b), "se rinde, no muere")
	_check(not b.is_target() and lv.hud.boss == null, "deja de ser objetivo")
	await _frames(2)
	lv.hal.hp = 1.0
	lv.strike_at(lv.hal.wx, lv.hal.wz, 0.1, 200.0, 50.0, Color.WHITE)
	await _frames(12)
	_check(lv.cine.active and lv.hal.hp > 0.0, "la artillería que venía de camino no mata a Hal en la escena")
	_check(await _hasta_fase(lv, "llamada", 10.0), "y se abre el camino")
	await _unload(lv)


## Llamada y final: contesta Sinestro, y el capítulo se cierra en negro y guardado.
func _test_cap6_final() -> void:
	_case = "cap6 final"
	var antes: Dictionary = Game.progress.duplicate(true)
	Game.progress.erase("cap6_done")
	var lv: Node = await _cap6("llamada")
	_check(_interactua(lv, "llamar"), "la llamada la hace el jugador")
	await _wait_until(func() -> bool: return lv._npcs.any(func(n: Variant) -> bool: return is_instance_valid(n) and n.has_meta("holograma")), 10.0)
	_check(lv._npcs.any(func(n: Variant) -> bool: return is_instance_valid(n) and n.has_meta("holograma")), "aparece Sinestro")
	_check(await _hasta_fase(lv, "final"), "tras la llamada, el mirador")
	lv.cine.skip()
	await _wait_until(func() -> bool: return lv._end_card != null, 6.0)
	_check(lv._end_card != null and bool(Game.progress.get("cap6_done", false)), "capítulo completado y guardado")
	await _unload(lv)
	Game.progress = antes
	Game.save_game()


# ------------------------------------------------------------ Capítulo 7

func _cap7(p: String) -> Node:
	var lv: Node = await _load("res://scenes/Cap07.tscn", "cap7")
	lv.debug_phase(p)
	await _sin_escena(lv)
	return lv


## Guion: voces con ficha, frases pedidas y nada que adelante el Capítulo 8.
func _test_cap7_guion() -> void:
	_case = "cap7 guion"
	var txt: String = FileAccess.get_file_as_string("res://scripts/levels/cap07.gd")
	var re := RegEx.create_from_string("\"line\", \"([^\"]+)\"|say\\(\"([^\"]+)\"|say_once\\(\"[^\"]+\", \"([^\"]+)\"")
	var voces: Dictionary = {}
	for m: RegExMatch in re.search_all(txt):
		voces[m.get_string(1) + m.get_string(2) + m.get_string(3)] = true
	for v: String in voces:
		_check(Reparto.CAST.has(v), "%s: tiene ficha en el reparto" % v)
	for f: String in ["Porque es mi hogar.", "No. Pero voy a hacerlo.", "Entonces tendremos que hablar cuando regreses."]:
		_check(txt.contains(f), "está la frase «%s»" % f)
	var habla: String = ""
	for m: RegExMatch in RegEx.create_from_string("\"line\", \"[^\"]+\", \"([^\"]+)\"").search_all(txt):
		habla += m.get_string(1).to_lower() + "\n"
	for f: String in ["amarillo", "qward", "john stewart"]:
		_check(not habla.contains(f), "nadie habla de «%s»" % f)
	_check(Expedientes.de_cap(7).size() == 7, "siete expedientes clasificados")
	var lv: Node = await _cap7("refugio")
	for f: String in lv.phases():
		_check(MapaMusical.FASES[7].has(f), "%s: tiene música" % f)
	var ids: Array = (lv.FICHAS + lv.ORDENES).map(func(x: Array) -> String: return x[0])
	for e: Dictionary in Expedientes.de_cap(7):
		_check(ids.has(e["id"]) and lv.phases().has(e["zona"]), "%s: se recoge en el capítulo" % e["id"])
	await _unload(lv)


## Refugio y resistencia: hay que mirar las tres pruebas y oír las cuatro posturas.
func _test_cap7_refugio() -> void:
	_case = "cap7 refugio"
	var lv: Node = await _cap7("refugio")
	for id: String in ["detenciones", "traslados"]:
		_check(_interactua(lv, "look_" + id), "se puede revisar «%s»" % id)
		await _sin_escena(lv)
	await _frames(5)
	_check(lv.phase == "refugio" and lv.hud.objective.contains("(2/3)"), "con dos no basta (%s)" % lv.hud.objective)
	_interactua(lv, "look_trabajos")
	_check(await _hasta_fase(lv, "resistencia", 10.0), "revisadas las tres, Hal decide quedarse")
	await _sin_escena(lv)
	_case = "cap7 resistencia"
	for id: String in ["obrera", "maestra", "exfuncionario"]:
		_check(_interactua(lv, "talk_" + id), "se puede hablar con %s" % id)
		await _sin_escena(lv)
	await _frames(5)
	_check(lv.phase == "resistencia" and lv._goal_check.is_valid(), "falta una postura por oír")
	_interactua(lv, "talk_comerciante")
	_check(await _hasta_fase(lv, "localizar", 10.0), "oídas las cuatro, hay una pista")
	await _unload(lv)


## Objetivo 1 · el transporte: su foco descubre a Hal, no se puede apagar y se retoma en un control.
func _test_cap7_convoy() -> void:
	_case = "cap7 objetivo 1"
	var lv: Node = await _cap7("localizar")
	var c: Actor = lv._convoy
	_check(not c.is_target() and not c.pide_gancho(), "el transporte no se ataca")
	c.rumbo = PI - 0.12
	lv.place_hal(c.wx - 560.0, 130.0)
	_check(c.ve(lv.hal) > 0.0, "de cerca, su foco ve a Hal")
	lv.place_hal(c.wx - 560.0, 130.0, 620.0)
	_check(c.ve(lv.hal) == 0.0, "por encima, no")
	lv.place_hal(c.wx - 1100.0, 130.0)
	_check(c.ve(lv.hal) == 0.0, "de lejos, tampoco")
	c.wx = 2299.0
	lv.place_hal(1500.0, 130.0, 620.0)
	await _wait_until(func() -> bool: return c.hechas == 1, 3.0)
	_check(c.hechas == 1 and c.parado(), "para en el primer control")
	c.wx = 3000.0
	c._espera = 0.0
	lv.red.on_alarma.call()
	await _wait_until(func() -> bool: return absf(lv.hal.wx - (c.ultima - 1000.0)) < 30.0, 3.0)
	_check(lv.phase == "localizar" and c.wx < 2900.0 and absf(lv.hal.wx - (c.ultima - 1000.0)) < 30.0, "descubierto, se retoma desde ese control")
	await _wait_until(func() -> bool: return not lv._blacking, 4.0)
	_check(lv.red.sospecha == 0.0, "y sin sospecha")
	# perderlo de vista tampoco obliga a empezar de cero
	c.wx = lv.hal.wx + 2400.0
	c._espera = 0.0
	await _wait_until(func() -> bool: return lv._blacking, 2.0)
	await _wait_until(func() -> bool: return not lv._blacking, 4.0)
	_check(lv.phase == "localizar" and c.wx - lv.hal.wx < 1500.0, "si se pierde, vuelve a tenerlo cerca")
	c.wx = c.destino - 5.0
	c.hechas = 3
	c._espera = 0.0
	lv.place_hal(c.destino - 1000.0, 130.0, 620.0)
	_check(await _hasta_fase(lv, "seguridad", 10.0), "el transporte lleva a la instalación")
	await _unload(lv)


## Objetivos 2 y 3 · sistemas de seguridad y registros de prisioneros.
func _test_cap7_registros() -> void:
	_case = "cap7 objetivo 2"
	var antes: Dictionary = Game.progress.duplicate(true)
	Game.progress[Expedientes.CLAVE] = []
	var lv: Node = await _cap7("seguridad")
	var r: Investigacion.Rastreo = null
	for x: Variant in lv._decor:
		if is_instance_valid(x) and x is Investigacion.Rastreo:
			r = x
	_check(r != null and r.total() == 4, "cuatro sistemas que identificar")
	lv.red.activa = false
	for t: Investigacion.Rastro in r.traces:
		_check(not t.found, "«%s» no se da por visto" % t.label)
		t.revealed = true
		lv.place_hal(t.wx, t.wz)
		await _wait_until(func() -> bool: return t.found, 3.0)
	_check(r.found == 4, "identificados los cuatro")
	_check(await _hasta_fase(lv, "prisioneros", 25.0), "y se entra")
	await _sin_escena(lv)
	_case = "cap7 objetivo 3"
	_check(not _interactua(lv, "exp_kor_periodistas"), "cerrados, no hay nada que copiar")
	for x: Variant in lv._decor:
		if is_instance_valid(x) and x is Entorno.Puzle:
			for n: Variant in x.nodes:
				n.turn_on()
				await _frames(2)
	await _wait_until(func() -> bool: return lv.interactables.size() >= 3, 4.0)
	for f: Array in lv.FICHAS:
		_check(_interactua(lv, "exp_" + String(f[0])), "se copia %s" % f[0])
		await _frames(2)
	_check(Expedientes.recogidos(7) == 3, "tres expedientes en el Archivo (%d)" % Expedientes.recogidos(7))
	_check(await _hasta_fase(lv, "desaparecidos", 30.0), "los registros señalan los pabellones")
	await _unload(lv)
	Game.progress = antes
	Game.save_game()


## Objetivo 4 · hay que llegar hasta cada reja.
func _test_cap7_pabellones() -> void:
	_case = "cap7 objetivo 4"
	var lv: Node = await _cap7("desaparecidos")
	_check(lv._rejas.size() == 4 and lv._hallados() == 0, "cuatro pabellones sin identificar")
	_check(lv._grupos.all(func(g: Variant) -> bool: return g.encerrado) and lv._cerrojos.is_empty(), "todavía no se abre nada")
	lv.red.activa = false
	for r: Actor in lv._rejas:
		lv.place_hal(r.wx, 150.0)
		await _wait_until(func() -> bool: return r.hallado, 4.0)
		_check(r.hallado, "pabellón %d encontrado" % r.numero)
	_check(await _hasta_fase(lv, "liberar", 25.0), "Reth reconoce a Katma y se pasa a abrir")
	await _unload(lv)


## Objetivo 5 · en silencio nadie se entera; a golpes, alarma, refuerzos y fuego sobre el grupo.
func _test_cap7_liberar() -> void:
	_case = "cap7 objetivo 5"
	var lv: Node = await _cap7("liberar")
	_check(lv._cerrojos.size() == 4 and lv._grupos.size() == 4, "cuatro pabellones cerrados")
	lv.place_hal(300.0, 150.0)
	lv._cerrojos[0].take_hit({"dmg": 6.0, "c": Entorno.ESPADA})
	await _frames(3)
	_check(lv._rejas[0].abre and not lv._en_alarma and lv.enemies_alive() == 0, "la ESPADA abre sin ruido")
	_check(not lv._grupos[0].encerrado and lv._grupos[0].silencio, "y el grupo sale")
	var g: Actor = lv._grupos[0]
	for o: Variant in lv.red.ojos:
		o.apagado = true
	lv.place_hal(g.wx, 150.0)
	var x0: float = g.wx
	await _seconds(0.6)
	_check(g.wx > x0 + 20.0, "camina con Hal")
	lv.place_hal(300.0 if g.wx > 900.0 else 3000.0, 150.0)
	await _frames(2)
	x0 = g.wx
	await _seconds(0.3)
	_check(is_equal_approx(g.wx, x0), "y sin él espera")
	# los presos también se ven
	var cam_: Vigilancia.Ojo = lv.red.ojos[1]
	cam_.apagado = false
	g.wx = cam_.wx
	cam_.rumbo = PI * 0.5
	cam_.desde = PI * 0.5
	cam_.hasta = PI * 0.5
	lv.red._gracia = 0.0
	lv.red.sospecha = 0.0
	await _seconds(0.4)
	_check(lv.red.sospecha > 0.02 and cam_.viendo, "una cámara también ve al grupo (%.2f)" % lv.red.sospecha)
	_check(not lv._hubo_alarma, "sin que haya saltado nada todavía")
	cam_.apagado = true
	g.wx = g.meta_x - 4.0
	lv.place_hal(g.wx - 40.0, 150.0)
	await _wait_until(func() -> bool: return lv._libres.size() == 1, 3.0)
	_check(lv._libres == [0] and lv._silencio == 1 and lv.saved == lv.DETENIDOS, "a salvo y en silencio")

	_case = "cap7 alarma"
	lv.place_hal(lv._rejas[1].wx, 150.0)
	for k in 3:
		lv._cerrojos[1].take_hit({"dmg": 8.0, "c": Entorno.PUNO})
	await _frames(2)
	_check(lv._en_alarma and lv.enemies_alive() >= 2, "a golpes salta la alarma y llegan refuerzos (%d)" % lv.enemies_alive())
	_check(lv.phase == "liberar" and lv.hal.state != "dead", "pero la misión sigue")
	var g2: Actor = lv._grupos[1]
	_check(g2.alarma and not g2.silencio, "el grupo se cubre")
	lv.place_hal(g2.wx, 150.0)
	var hp: float = g2.hp
	lv.hal.shielding = true
	lv._descarga(g2)
	_check(g2.hp == hp, "con el ESCUDO al lado no les llega")
	lv.hal.shielding = false
	lv._descarga(g2)
	_check(g2.hp < hp, "sin él, sí")
	lv.debug_phase("matar")
	await _wait_until(func() -> bool: return not lv._en_alarma, 5.0)
	_check(not lv._en_alarma and lv.red.activa and not g2.alarma, "sin refuerzos, vuelve la calma")

	_case = "cap7 grupo perdido"
	lv.hal.invuln = 0.0
	var bajas: int = lv.deaths
	g2.danar(999.0)
	await _frames(2)
	_check(g2.perdidos, "se puede perder a un grupo")
	_check(lv.hal.invuln > 2.0, "y Hal no puede caer mientras se repite")
	lv._grupo_fin(false, 2)
	_check(lv.deaths == bajas + 1, "dos pérdidas seguidas cuentan una vez")
	await _wait_until(func() -> bool: return is_instance_valid(lv._grupos[1]) and lv._grupos[1] != g2, 8.0)
	_check(lv._grupos[1].encerrado and lv._grupos[1].hp == 100.0, "se repite ese pabellón")
	_check(lv._libres == [0] and lv._grupos[0].a_salvo and lv._cerrojos.size() == 3, "los que ya salieron siguen a salvo")
	for i in [1, 2, 3]:
		lv._grupos[i].encerrado = false
		lv._grupos[i].wx = lv._grupos[i].meta_x - 2.0
		lv.place_hal(lv._grupos[i].wx, 150.0)
		await _wait_until(func() -> bool: return lv._libres.has(i), 3.0)
	_check(lv.saved == 96, "noventa y seis (%d)" % lv.saved)
	_check(await _hasta_fase(lv, "guardia", 12.0), "fuera todos, llega la Guardia")
	await _unload(lv)


## Si ven a los presos salta la alarma aunque Hal esté lejos; a golpes contra las cámaras, también.
func _test_cap7_delatan() -> void:
	_case = "cap7 delatan"
	var lv: Node = await _cap7("liberar")
	lv._cerrojos[0].take_hit({"dmg": 6.0, "c": Entorno.ESPADA})
	for o: Variant in lv.red.ojos:
		o.apagado = true
	var g: Actor = lv._grupos[0]
	var c: Vigilancia.Ojo = lv.red.ojos[1]
	c.apagado = false
	c.wx = g.wx
	c.desde = PI * 0.5
	c.hasta = PI * 0.5
	c.rumbo = PI * 0.5
	lv.place_hal(g.wx + 1500.0, 150.0)
	lv.red._gracia = 0.0
	_check(c.ve(lv.hal) == 0.0 and c.ve(g) > 0.0, "la cámara solo ve a los presos")
	await _wait_until(func() -> bool: return lv._en_alarma, 6.0)
	_check(lv._en_alarma and lv._hubo_alarma, "y acaba dando la alarma")
	lv._cerrojos[1].take_hit({"dmg": 6.0, "c": Entorno.ESPADA})
	_check(not lv._grupos[1].silencio, "abrir en plena alarma no es salir en silencio")
	await _unload(lv)
	_case = "cap7 golpes"
	lv = await _cap7("liberar")
	lv.red._gracia = 0.0
	for k in 2:
		var o: Vigilancia.Ojo = lv.red.ojos[k]
		o.take_hit({"dmg": 8.0, "c": Entorno.CANON})
	await _frames(3)
	_check(lv._en_alarma, "dos golpes seguidos se oyen en toda la galería")
	await _unload(lv)


## Unidad de élite: tres oleadas con Katma y el soldado que se rinde sin que nadie lo hiera.
func _test_cap7_guardia() -> void:
	_case = "cap7 guardia"
	var lv: Node = await _cap7("guardia")
	_check(is_instance_valid(lv._aliada) and is_instance_valid(lv._escuadra), "Katma pelea y ellos se coordinan")
	_check(lv.enemies.any(func(e: Variant) -> bool: return e is GuardiaSinestro) and lv.enemies.any(func(e: Variant) -> bool: return e is Drone), "escudos y drones")
	for i in 3:
		await _wait_until(func() -> bool: return lv.enemies_alive() > 0, 3.0)
		_check(lv.hud.objective.contains("%d/3" % (i + 1)), "oleada %d (%s)" % [i + 1, lv.hud.objective])
		lv.debug_phase("matar")
		await _frames(4)
	await _wait_until(func() -> bool: return is_instance_valid(lv._soldado), 3.0)
	await _sin_escena(lv)
	var s: Captura.Armado = lv._soldado
	_check(s != null and s.state == "armado", "queda uno, armado")
	var tiros: int = lv.projectiles.size()
	lv.place_hal(s.wx - 300.0, s.wz)
	await _seconds(0.5)
	_check(lv.projectiles.size() <= tiros, "no dispara")
	s.take_hit({"dmg": 50.0, "c": Entorno.PUNO})
	_check(s.state == "armado", "a golpes no hay nada que hacer")
	s.take_hit({"dmg": 6.0, "c": Entorno.ESPADA})
	await _wait_until(func() -> bool: return lv.cine.active, 2.0)
	_check(s.state == "desarmado" and s.rig.surrender and lv.targets.find(s) < 0, "desarmado y a salvo de más golpes")
	_check(await _hasta_fase(lv, "katma", 10.0), "se marcha por su pie")
	await _sin_escena(lv)
	_check(_interactua(lv, "mesa"), "Katma cuenta su historia cuando Hal se queda")
	_check(await _hasta_fase(lv, "general", 12.0), "y el general se dirige a la ciudad")
	await _unload(lv)


## General Orvak: patio por sectores, combate directo y sistemas de apoyo.
func _test_cap7_general() -> void:
	_case = "cap7 general 1"
	var lv: Node = await _cap7("general")
	var b: GeneralBoss = lv.jefe
	_check(lv.hud.boss == b and b.state == "tribuna" and not b.is_target(), "manda desde la tribuna, fuera de alcance")
	_check(b.en_pie() == 3, "tres balizas")
	lv.place_hal(b.sector_x(1), 150.0)
	b._tropa_t = 99.0
	await _wait_until(func() -> bool: return b.cerco.estado == "aviso", 5.0)
	_check(b.cerco.estado == "aviso" and b.cerco.sector == 1, "avisa en el sector que pisa Hal (%d)" % b.cerco.sector)
	var hp: float = lv.hal.hp
	await _wait_until(func() -> bool: return lv.hal.hp < hp, 4.0)
	_check(b.cerco.estado == "activo" and lv.hal.hp < hp, "y quien se queda se quema")
	lv.hal.hp = lv.hal.max_hp
	b.cerco._suelta()
	b.cerco._reloj = 99.0
	var hb: float = b.hp
	b.sistemas[1].take_hit({"dmg": 80.0})
	_check(not b.niega(1) and b.niega(0) and b.hp < hb, "sin baliza, ese sector queda libre")
	b.cerco._reloj = 0.0
	b.cerco.estado = ""
	await _frames(3)
	_check(b.cerco.sector != 1, "el cerco se va a otro sector")
	b._oleadas = 0
	b._tropa_t = 0.0
	await _wait_until(func() -> bool: return lv.enemies_alive() == 2, 2.0)
	_check(lv.enemies_alive() == 2, "llama a la tropa")
	for s: GeneralBoss.Sistema in b.sistemas.duplicate():
		s.rompe()

	_case = "cap7 general 2"
	_check(b.fase == 2 and is_equal_approx(b.hp, b.max_hp * GeneralBoss.FASE_2), "sin patio, baja él")
	await _wait_until(func() -> bool: return b.state == "acecho", 3.0)
	_check(b.alt == 0.0 and b.is_target() and lv.enemies_alive() == 0, "en el suelo y a solas")
	_check(b.rig.general and b.rig.calor < 0.05, "blindaje cerrado: rejillas apagadas")
	b._pon("expuesto")
	await _wait_until(func() -> bool: return b.rig.calor > 0.95, 1.0)
	_check(b.en_ventana() and b.rig.calor > 0.95, "al purgar se encienden, y ahí se le pega")
	for f in [2, 3]:
		b.fase = f
		b._paso_ciclo = 0
		var visto: Array = []
		for k in 3:
			lv.place_hal(b.wx - 500.0, b.wz)
			b._pon("acecho")
			b._cd = 0.0
			b._acecha(0.016, lv.hal)
			visto.append(b.atk)
		_check(visto == GeneralBoss.CICLO[f].slice(0, 3), "fase %d en orden (%s)" % [f, visto])
	b.fase = 2
	lv.place_hal(b.wx - 500.0, b.wz, 400.0)
	b._paso_ciclo = 0
	b._pon("acecho")
	b._cd = 0.0
	b._acecha(0.016, lv.hal)
	_check(b.atk == "canon", "con Hal en alto, le apunta")
	b._pon("acecho")
	b._cd = 9.0
	hb = b.hp
	b.take_hit({"dmg": 20.0, "dir": 1})
	var poco: float = hb - b.hp
	b._purga()
	hb = b.hp
	b.take_hit({"dmg": 20.0, "dir": 1})
	_check(poco > 0.0 and hb - b.hp > poco * 3.0, "recibe mucho más mientras purga (%.0f frente a %.0f)" % [hb - b.hp, poco])
	b.hp = b.max_hp * 0.37
	b.take_hit({"dmg": 900.0, "dir": 1})

	_case = "cap7 general 3"
	_check(b.fase == 3 and b.en_pie() == 3 and is_equal_approx(b.hp, b.max_hp * GeneralBoss.FASE_3), "tercera fase con tres sistemas")
	hb = b.hp
	b.take_hit({"dmg": 50.0, "dir": 1})
	_check(b.hp == hb, "con el blindaje en pie no le entra nada")
	b.sistemas[0].take_hit({"dmg": 90.0})
	_check(b.state == "aturdido" and not b.vivo("blindaje"), "roto el blindaje, queda aturdido")
	b.take_hit({"dmg": 900.0, "dir": 1})
	_check(b.hp > 0.0 and b.state != "rendido", "pero los otros dos lo sostienen")
	b._tropa_t = 0.0
	b._pon("acecho")
	b.stun = 0.0
	b._cd = 9.0
	await _wait_until(func() -> bool: return lv.enemies_alive() == 2, 2.0)
	_check(lv.enemies.all(func(e: Variant) -> bool: return e is Drone), "el mando llama a los drones")
	b.sistemas[1].rompe()
	b.sistemas[2].rompe()
	_check(not b.niega(0) and not b.niega(2), "sin cerco, el patio es seguro")
	b.cerco.estado = "activo"
	lv.hal.state = "dead"
	b.take_hit({"dmg": 900.0, "dir": 1})
	_check(b.state != "rendido", "con Hal caído, un disparo suelto no gana el duelo")
	lv.hal.state = "free"
	b.take_hit({"dmg": 900.0, "dir": 1})
	_check(b.state == "rendido" and b.surrendered and is_instance_valid(b), "cae, pero no muere")
	await _frames(3)
	_check(b.cerco.estado == "", "no queda ningún sector encendido durante la escena")
	_check(not b.is_target() and lv.hud.boss == null and lv.enemies_alive() == 0, "se acabó el combate")
	_check(await _hasta_fase(lv, "archivos", 10.0), "y su clave abre el archivo central")
	await _unload(lv)
	# caer ante el general repite el duelo entero, sin restos del anterior
	lv = await _cap7("general")
	lv.jefe.sistemas[0].rompe()
	lv.retry_phase()
	await _frames(3)
	await _sin_escena(lv)
	_check(lv.jefe.fase == 1 and lv.jefe.en_pie() == 3 and lv.hud.boss == lv.jefe, "al reintentar, empieza de nuevo")
	await _unload(lv)


## Archivo central, despedida y viaje a Oa: cierre en negro, guardado y sin tocar nada del 8.
func _test_cap7_final() -> void:
	_case = "cap7 archivos"
	var antes: Dictionary = Game.progress.duplicate(true)
	Game.progress.erase("cap7_done")
	Game.progress[Expedientes.CLAVE] = []
	var lv: Node = await _cap7("archivos")
	for f: Array in lv.ORDENES:
		_check(_interactua(lv, "exp_" + String(f[0])), "se lee %s" % f[0])
		await _frames(2)
	_check(Expedientes.recogidos(7) == 4, "cuatro clasificados más (%d)" % Expedientes.recogidos(7))
	_check(await _hasta_fase(lv, "despedida", 40.0), "la firma lleva al mirador")
	_case = "cap7 regreso"
	_check(await _hasta_fase(lv, "regreso", 14.0), "despedida y despegue hacia Oa")
	_check(lv.sky_mode == "space", "cruza el espacio (%s)" % lv.sky_mode)
	await _frames(3)
	lv.cine.skip()
	await _wait_until(func() -> bool: return lv._end_card != null, 6.0)
	_check(lv._end_card != null and bool(Game.progress.get("cap7_done", false)), "capítulo completado y guardado")
	_check(lv.get_children().any(func(n: Node) -> bool: return n is Viaje.Telon and n.cerrado()), "y la pantalla se queda en negro")
	await _unload(lv)
	Game.progress = antes
	Game.save_game()


## La sospecha acumulada sin que un haz vea a Hal también da la alarma, y olvidarla sigue siendo posible.
func _test_vigilancia_acumulada() -> void:
	_case = "vigilancia acumulada"
	var lv: Node = await _cap6("infiltracion")
	var n: Array = [0]
	lv.red.on_alarma = func() -> void: n[0] += 1
	for o: Variant in lv.red.ojos:
		o.apagado = true
	lv.red._gracia = 0.0
	lv.red.sospechar(0.4)
	await _seconds(0.3)
	_check(n[0] == 0 and lv.red.sospecha < 0.4, "un solo aviso se va olvidando")
	lv.red.sospecha = 0.0
	lv.red.sospechar(0.5)
	lv.red.sospechar(0.5)
	await _frames(3)
	_check(n[0] == 1 and lv.red.sospecha == 0.0, "dos sensores seguidos dan la alarma, una vez (%d)" % n[0])
	# dos actores a cada lado de una cortina no la están cruzando
	var s: Vigilancia.Sensor = null
	for o: Variant in lv.red.ojos:
		if o is Vigilancia.Sensor and s == null:
			s = o
	s.apagado = false
	s.reloj = 0.0
	s.bajo = 0.0
	lv.red._gracia = 0.0
	lv.red.sospecha = 0.0
	var a := Actor.new()
	var b := Actor.new()
	a.wx = s.wx - 120.0
	b.wx = s.wx + 120.0
	for i in 4:
		s.ve(a)
		s.ve(b)
	_check(s.luce() and lv.red.sospecha == 0.0, "cada cual a su lado, nadie cruza")
	a.wx = s.wx + 120.0
	_check(s.ve(a) > 0.0 and lv.red.sospecha >= 0.5, "y quien cruza, se nota")
	a.free()
	b.free()
	await _unload(lv)


## El ruido solo cuenta donde el nivel lo pide: en el Capítulo 6 los golpes no se oyen.
func _test_vigilancia_ruido() -> void:
	_case = "vigilancia ruido"
	var lv: Node = await _cap7("liberar")
	var o: Vigilancia.Ojo = lv.red.ojos[1]
	lv.red._gracia = 0.0
	o.take_hit({"dmg": 8.0, "c": Entorno.ESPADA})
	_check(o.apagado and lv.red.sospecha == 0.0, "la ESPADA no se oye")
	o.apagado = false
	o.take_hit({"dmg": 8.0, "c": Entorno.CANON})
	_check(lv.red.sospecha >= 0.5, "el CAÑÓN, sí")
	lv.red.sospecha = 0.0
	lv.red.ruido = 0.0
	o.apagado = false
	o.take_hit({"dmg": 8.0, "c": Entorno.CANON})
	_check(lv.red.sospecha == 0.0, "sin `ruido`, no cuenta")
	await _unload(lv)
