extends Node
## Ejecutor de pruebas: abre una misión, simula entradas por guion y guarda
## capturas. Uso:
##   Godot --path . res://pruebas/Runner.tscn -- mision=sim guion=combate shots=DIR
##   Capítulo 1: escena=cap1 guion=capitulo | guion=prologo
##   Shaders: escena=cap1 guion=visual fase=jefe (con ventana)
##   Retratos del Capítulo 1: escena=cap1 guion=retratos (estado de cada PNG y
##   una captura de cada uno en el diálogo y en la radio)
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
	var scenes := {"title": "res://scenes/Title.tscn", "sim": "res://scenes/Sim.tscn", "cap1": "res://scenes/Cap01.tscn"}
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
			# recorre las secciones del menú principal (con escena=title)
			return [[1.2, "shot"], [1.4, "call:menu_desafios"], [2.2, "shot"], [2.3, "call:menu_foco"], [3.0, "shot"],
				[3.1, "call:menu_archivo"], [3.9, "shot"], [4.0, "call:menu_opciones"], [4.8, "shot"], [4.9, "call:menu_libre"], [5.7, "shot"], [6.0, "end"]]
		"fase":
			# salta a la fase indicada con fase=NOMBRE y la deja correr unos segundos
			var fp: Array = [[0.5, "call:" + String(args.get("fase", "desierto"))], [2.0, "shot"], [6.0, "shot"], [12.0, "shot"], [18.0, "shot"], [float(args.get("dur", "8")), "end"]]
			if String(args.get("saltar", "1")) == "1":
				fp.insert(1, [1.0, "call:skip"])
			return fp
		"tactil":
			return [[1.5, "shot"], [2.0, "end"]]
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
		elif step.size() > 2:
			if step[2]:
				Input.action_press(act)
			else:
				Input.action_release(act)


func _call(what: String) -> void:
	if level == null:
		return
	match what:
		"menu_desafios", "menu_archivo", "menu_opciones", "menu_libre":
			var k: int = ["menu_campana", "menu_libre", "menu_desafios", "menu_archivo", "menu_opciones"].find(what)
			(level._section_btns[k] as Button).grab_focus()
			(level._section_btns[k] as Button).pressed.emit()
		"menu_foco":
			# foco en la segunda tarjeta del panel (estado encima/foco)
			for c in level._content.get_children():
				if c is PanelContainer and c.focus_mode != Control.FOCUS_NONE:
					c.grab_focus()
					break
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
