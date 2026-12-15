extends Node
## Ejecutor de pruebas: abre una misión, simula entradas por guion y guarda
## capturas. Uso:
##   Godot --path . res://pruebas/Runner.tscn -- mision=sim guion=combate shots=DIR
##   Capítulo 1: escena=cap1 guion=capitulo | guion=prologo | guion=intro (los demás empiezan en el vuelo)
##   Shaders: escena=cap1 guion=visual fase=jefe (con ventana)
##   Retratos del Capítulo 1: escena=cap1 guion=retratos (estado de cada PNG y
##   una captura de cada uno en el diálogo y en la radio)
##   Capítulo 2: escena=cap2 guion=fase fase=llegada|camara|construcciones|circuito|combate|duelo|descanso|noche
##   o guion=capitulo2 (todas las fases seguidas, con capturas)
##   Capítulos 3-8: escena=cap3..cap8 guion=recorrido (todo el capítulo) | guion=fase fase=NOMBRE
##   Menú principal (escena=title): guion=menu (teclado/mando) | guion=raton
## Sin ventana (--headless) solo comprueba que no haya errores de ejecución.

var args := {}
var level: Node
var t: float = 0.0
var shot_i: int = 0
var script_name: String = "combate"
var plan: Array = []
var plan_i: int = 0


func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		var kv: PackedStringArray = a.split("=")
		if kv.size() == 2:
			args[kv[0]] = kv[1]
	Game.mission = String(args.get("mision", "sim"))
	Game.settings["difficulty"] = int(args.get("dif", "1"))
	if args.has("touch"):
		Game.settings["touch"] = int(args["touch"])
		Game.settings["touch_tutorial_done"] = true
	script_name = String(args.get("guion", "combate"))
	# el Capítulo 1 empieza en el vuelo salvo en el guion de la introducción
	if script_name != "intro" and String(args.get("intro", "0")) != "1":
		Game.set_meta("gl_sin_intro", true)
	var scenes := {"title": "res://scenes/Title.tscn", "sim": "res://scenes/Sim.tscn", "cap1": "res://scenes/Cap01.tscn", "cap2": "res://scenes/Cap02.tscn"}
	for n in range(3, 9):
		scenes["cap%d" % n] = "res://scenes/Cap%02d.tscn" % n
	var path: String = String(scenes.get(String(args.get("escena", "sim")), "res://scenes/Sim.tscn"))
	_boot.call_deferred(path)
	plan = _plan(script_name)


## El ejecutor no es la escena actual: así sobrevive a los cambios de escena.
func _boot(path: String) -> void:
	var sc: Node = (load(path) as PackedScene).instantiate()
	get_tree().root.add_child(sc)
	get_tree().current_scene = sc


func _plan(n: String) -> Array:
	# [tiempo, acción, pulsar(true)/soltar(false) | "shot" | "call:metodo"]
	match n:
		"combate":
			return [[1.0, "shot"], [1.2, "move_right", true], [2.4, "move_right", false], [2.5, "attack_light", true], [2.55, "attack_light", false],
				[2.7, "attack_light", true], [2.75, "attack_light", false], [2.8, "shot"], [3.0, "ascend", true], [3.6, "ascend", false], [3.7, "shot"],
				[3.8, "c2", true], [3.85, "c2", false], [4.0, "attack_heavy", true], [4.2, "shot"], [4.25, "attack_heavy", false],
				[4.5, "c1", true], [4.55, "c1", false], [4.6, "attack_heavy", true], [4.85, "shot"], [4.9, "attack_heavy", false],
				[5.5, "c4", true], [5.55, "c4", false], [5.6, "attack_light", true], [5.65, "attack_light", false], [5.7, "shot"],
				[6.0, "c3", true], [6.05, "c3", false], [6.1, "attack_heavy", true], [6.6, "shot"], [7.0, "attack_heavy", false],
				[7.2, "c6", true], [7.25, "c6", false], [7.3, "attack_heavy", true], [7.45, "shot"], [7.5, "attack_heavy", false],
				[8.5, "shot"], [9.0, "end"]]
		"fases":
			return [[0.5, "call:barrier"], [1.0, "shot"], [1.5, "call:arena_b"], [3.0, "shot"], [3.5, "call:guided"], [6.0, "shot"], [10.0, "shot"], [14.0, "shot"],
				[14.5, "call:boss"], [17.5, "shot"], [21.0, "shot"], [25.0, "shot"], [25.5, "call:win"], [27.0, "shot"], [28.0, "end"]]
		"capitulo":
			# Capítulo 1: una captura de cada fase (escena=cap1)
			return [[1.0, "shot"], [4.0, "shot"], [15.9, "shot"], [16.5, "call:desierto"], [17.2, "call:skip"], [17.6, "shot"],
				[17.8, "move_right", true], [19.6, "move_right", false], [19.8, "shot"], [20.5, "call:abin"], [23.5, "shot"], [27.0, "shot"],
				[28.0, "call:prueba"], [28.4, "call:skip"], [30.2, "shot"], [30.3, "attack_light", true], [30.35, "attack_light", false],
				[30.5, "attack_light", true], [30.55, "attack_light", false], [30.7, "shot"], [32.0, "call:jefe"], [33.5, "shot"],
				[34.0, "call:skip"], [36.0, "shot"], [37.0, "call:juramento"], [41.0, "shot"], [47.0, "shot"], [51.0, "shot"],
				[52.0, "call:vuelo"], [52.3, "call:skip"], [52.5, "ascend", true], [53.3, "ascend", false], [53.4, "move_right", true],
				[54.6, "shot"], [55.0, "move_right", false], [56.0, "call:ascenso"], [59.0, "shot"], [66.0, "shot"], [72.0, "shot"],
				[77.0, "shot"], [80.0, "end"]]
		"intro":
			# introducción del Capítulo 1 (2007, Hal sube al caza) sin saltar
			# el jugador camina hasta la escalerilla (auto) y sube con Interactuar
			var it: Array = [[5.0, "call:ir_caza"], [12.5, "call:embarcar"]]
			for i in 34:
				it.append([0.8 + i * 1.0, "shot"])
			for i in 8:
				it.append([12.9 + i * 0.35, "shot"])
			it.sort_custom(func(x, y): return float(x[0]) < float(y[0]))
			it.append([36.0, "end"])
			return it
		"juramento":
			# juramento sin saltar: transformación y retroceso de cámara
			var jp: Array = [[0.5, "call:juramento"]]
			for i in 30:
				jp.append([1.5 + i * 1.0, "shot"])
			jp.append([32.0, "end"])
			return jp
		"prologo":
			# recorrido completo del prólogo hasta el aterrizaje, sin saltos
			return [[3.0, "ascend", true], [3.5, "ascend", false], [20.0, "shot"], [34.0, "shot"], [40.0, "shot"], [52.0, "shot"],
				[53.0, "call:skip"], [54.0, "move_right", true], [58.0, "move_right", false], [58.5, "shot"], [60.0, "end"]]
		"prologo_fotos":
			# prólogo completo con capturas frecuentes (revisión visual del tramo del avión)
			var pp: Array = []
			for i in 24:
				pp.append([1.5 + i * 2.0, "shot"])
			# caída del caza: capturas seguidas
			for i in 26:
				pp.append([49.0 + i * 0.6, "shot"])
			pp.append([66.0, "end"])
			return pp
		"poses":
			# postura de Hal: reposo, caminando y guardia de combate (escena=cap1)
			return [[0.5, "call:desierto"], [0.8, "call:skip"], [2.0, "shot"], [2.2, "move_right", true], [2.7, "shot"], [2.85, "shot"],
				[3.0, "move_right", false], [3.5, "call:prueba"], [3.8, "call:skip"], [5.5, "shot"], [5.6, "attack_light", true],
				[5.65, "attack_light", false], [5.75, "shot"], [6.5, "end"]]
		"derrota":
			# fase=prueba|jefe: deja aparecer a los enemigos, los derrota y captura la secuencia
			return [[0.5, "call:" + String(args.get("fase", "prueba"))], [0.8, "call:skip"], [3.5, "shot"], [3.6, "call:matar"],
				[3.75, "shot"], [4.0, "shot"], [4.3, "shot"], [4.7, "shot"], [5.2, "shot"], [6.5, "shot"], [7.0, "end"]]
		"retratos":
			# hal_piloto, abin_sur, hal y kilowog en el cuadro de diálogo (152 px) y la radio (68 px)
			return [[0.3, "call:ret_estado"], [0.5, "call:desierto"], [0.8, "call:skip"],
				[1.2, "call:ret_HAL"], [2.4, "shot"], [2.6, "call:ret_ABIN SUR"], [3.8, "shot"],
				[4.0, "call:skip"], [4.2, "call:vuelo"], [4.5, "call:skip"],
				[5.0, "call:ret_HAL"], [6.2, "shot"], [6.4, "call:ret_KILOWOG"], [7.6, "shot"],
				[7.8, "call:skip"], [8.2, "call:ret_radio"], [9.4, "shot"], [10.0, "end"]]
		"abin":
			# escena de Abin Sur sin saltar: una captura por segundo
			var ab: Array = [[0.5, "call:abin"]]
			for i in 75:
				ab.append([2.0 + i * 1.0, "shot"])
			ab.append([78.0, "end"])
			return ab
		"titulo":
			return [[1.5, "shot"], [2.0, "end"]]
		"menu":
			# recorre el menú principal (escena=title) con eventos de navegación
			# reales (ui_*), como un teclado o un mando: secciones, entrar en el
			# contenido, moverse por él y volver
			return [[1.2, "shot"], [1.3, "ui:ui_right"], [1.4, "ui:ui_right"], [1.9, "shot"],
				[2.0, "ui:ui_cancel"], [2.1, "ui:ui_down"], [2.6, "shot"], [2.7, "ui:ui_down"], [2.8, "ui:ui_accept"], [3.3, "shot"],
				[3.4, "ui:ui_cancel"], [3.5, "ui:ui_down"], [3.6, "ui:ui_accept"], [3.7, "ui:ui_down"], [3.8, "ui:ui_down"], [4.3, "shot"],
				[4.4, "ui:ui_up"], [4.5, "ui:ui_right"], [4.6, "ui:ui_accept"], [5.1, "shot"],
				[5.2, "ui:ui_cancel"], [5.3, "ui:ui_down"], [5.4, "ui:ui_accept"], [5.5, "ui:ui_down"], [5.6, "ui:ui_down"], [5.7, "ui:ui_down"], [6.2, "shot"],
				[6.3, "ui:ui_cancel"], [6.4, "ui:ui_down"], [6.9, "shot"], [7.2, "end"]]
		"raton":
			# estados de ratón del menú (escena=title): encima de un elemento del
			# menú lateral y de una tarjeta de capítulo (el panel la previsualiza)
			return [[1.0, "mouse:300:503"], [1.6, "shot"], [1.7, "mouse:1067:745"], [2.3, "shot"], [2.6, "end"]]
		"capitulo2":
			# Capítulo 2: cada fase con su captura; el duelo acaba con Sinestro rindiendo a Hal (escena=cap2)
			var c2: Array = [[1.0, "shot"], [5.0, "shot"]]
			var tt: float = 6.0
			for f in ["llegada", "camara", "construcciones", "circuito", "combate", "duelo", "descanso", "noche"]:
				c2.append([tt, "call:" + f])
				c2.append([tt + 0.4, "call:skip"])
				c2.append([tt + 2.5, "shot"])
				if f == "duelo":
					c2.append([tt + 3.0, "call:rendir"])
					c2.append([tt + 3.5, "shot"])
				tt += 5.0
			c2.append([tt + 4.0, "shot"])
			c2.append([tt + 6.0, "end"])
			return c2
		"fase":
			# salta a la fase indicada con fase=NOMBRE y la deja correr unos segundos
			var fp: Array = [[0.5, "call:" + String(args.get("fase", "desierto"))], [2.0, "shot"], [6.0, "shot"], [12.0, "shot"], [18.0, "shot"], [float(args.get("dur", "8")), "end"]]
			if String(args.get("saltar", "1")) == "1":
				fp.insert(1, [1.0, "call:skip"])
			return fp
		"tactil":
			return [[1.5, "shot"], [2.0, "end"]]
		"recorrido":
			# Capítulos 3-8 (escena=capN): avanza solo por todas las fases
			# (salta cinemáticas, derrota enemigos y cumple objetivos) hasta el final
			var rc: Array = []
			var dur: float = float(args.get("dur", "150"))
			var tt2: float = 1.0
			while tt2 < dur:
				rc.append([tt2, "call:avanza"])
				if int(tt2 * 10.0) % 60 == 0:
					rc.append([tt2 + 0.3, "shot"])
				tt2 += 1.5
			rc.append([dur, "end"])
			return rc
		"visual":
			# shaders: cielo con centelleo, iris de transición y aviso de poca vida
			return [[0.5, "call:" + String(args.get("fase", "jefe"))], [0.8, "call:skip"], [2.0, "shot"], [2.6, "shot"],
				[2.8, "call:iris"], [2.9, "shot"], [3.0, "call:iris_fin"], [3.2, "call:vida_baja"], [4.5, "shot"], [5.0, "end"]]
	return [[5.0, "end"]]


func _process(delta: float) -> void:
	t += delta
	level = get_tree().current_scene
	while plan_i < plan.size() and t >= float(plan[plan_i][0]):
		var step: Array = plan[plan_i]
		plan_i += 1
		var act: String = step[1]
		if act == "shot":
			_shot()
		elif act == "end":
			print("RUNNER OK t=%.1f" % t)
			get_tree().quit()
		elif act.begins_with("call:"):
			_call(act.substr(5))
		elif act.begins_with("mouse:"):
			# movimiento del ratón a un punto del lienzo 1920x1080
			var p: PackedStringArray = act.split(":")
			var mm := InputEventMouseMotion.new()
			mm.position = get_viewport().get_final_transform() * Vector2(float(p[1]), float(p[2]))
			mm.global_position = mm.position
			Input.parse_input_event(mm)
		elif act.begins_with("ui:"):
			# pulsación de navegación de interfaz (llega a la GUI como un mando)
			for on in [true, false]:
				var ev := InputEventAction.new()
				ev.action = act.substr(3)
				ev.pressed = on
				Input.parse_input_event(ev)
		elif step.size() > 2:
			if step[2]:
				Input.action_press(act)
			else:
				Input.action_release(act)


func _call(what: String) -> void:
	if level == null:
		return
	match what:
		"win":
			if level.has_method("finish"):
				level.finish()
		"skip":
			if level.get("cine") != null:
				level.cine.skip()
		"iris":
			# congela la transición a medias para capturarla (iris=0..1)
			Game._fade.color.a = float(args.get("iris", "0.5"))
		"iris_fin":
			Game._fade.color.a = 0.0
		"matar":
			# derrota de golpe a todos los enemigos (revisión de la animación de derrota)
			for e in level.enemies.duplicate():
				if is_instance_valid(e) and not e.dead:
					e.guard_broken_t = 5.0
					e.take_hit({"dmg": 9999.0, "dir": 1, "knock": 300.0, "c": 0})
		"vida_baja":
			if level.get("hal") != null:
				level.hal.hp = level.hal.max_hp * 0.12
		"ret_estado":
			for k in ["hal_piloto", "hal", "abin_sur", "kilowog"]:
				var tx: Texture2D = Reparto.tex(k)
				print("RETRATO %s: %s" % [k, ("PENDIENTE" if tx == null else ("OK %dx%d" % [tx.get_width(), tx.get_height()]) + ("" if tx.get_size() == Vector2(512, 512) else " (debe ser 512x512)"))])
		"ret_radio":
			level.hud.clear_comms()
			level.hud.say("KILOWOG", "¡Arriba, Jordan! ¡Al circuito de vuelo!", 6.0)
		_ when what.begins_with("ret_"):
			# una línea larga en el cuadro de cinemática con el retrato de ese personaje
			var who: String = what.substr(4)
			level.cine.play([["line", who, "Revisión de retrato: %s." % Reparto.cast(level.hud.cast_key(who))["name"], 30.0]], Callable(), true)
		_:
			if level.has_method("debug_phase"):
				level.debug_phase(what)


func _shot() -> void:
	var dir: String = String(args.get("shots", ""))
	if dir == "" or DisplayServer.get_name() == "headless":
		shot_i += 1
		return
	await RenderingServer.frame_post_draw
	var img: Image = get_viewport().get_texture().get_image()
	DirAccess.make_dir_recursive_absolute(dir)
	img.convert(Image.FORMAT_RGB8)
	img.save_png("%s/%s_%02d.png" % [dir, script_name, shot_i])
	shot_i += 1
