extends Node2D
## BATMAN: GOTHAM 2012 — EAST END (Fase 1, primera misión con el traje).
## Batman sigue la pista de los cargamentos de armas de Oswald Cobblepot por la
## calle Grant, en contacto por radio con Alfred Pennyworth. Construye el
## escenario por código y gestiona etapas, checkpoints, clima, iluminación y
## las tres cinemáticas del nivel (CinematicManager).

const LEVEL_LEFT := -40.0
const LEVEL_RIGHT := 7060.0
const INTERIOR_X := 5440.0

const CHECKPOINTS := {
	"inicio": Vector2(820, -566),   # cornisa del edificio gótico
	"patio": Vector2(1360, 0),
	"calle": Vector2(3090, 0),
	"almacen": Vector2(4960, 0),
	"alijo": Vector2(6150, 0),
}

var world: Node2D
var player: PlayerController
var camera: GameCamera
var director: CombatDirector
var hud: GameHUD
var pause_menu: PauseMenu
var canvas_mod: CanvasModulate
var sky_mat: ShaderMaterial
var floor_mat: ShaderMaterial
var skylines: Array = []
var rain: CPUParticles2D
var rain_back: CPUParticles2D
var splash: CPUParticles2D

var courtyard: Array = []
var street: Array = []
var warehouse: Array = []
var gate: SolidBlock
var arena_l: SolidBlock
var arena_r: SolidBlock
var door: SolidBlock
var cache_block: SolidBlock
var clues: Dictionary = {}
var trajectory: TrajectoryLine

var stage: int = 0
var arena_locked: bool = false
var hints_shown: Dictionary = {}
var lightning_t: float = 9.0
var base_modulate := Color(0.4, 0.45, 0.56)
var cinematic: bool = false
var deduction_tries: int = 0
var finished: bool = false
var _inside: bool = false


func _ready() -> void:
	GameState.level = self
	GameState.in_level = true
	MissionManager.reset()
	DialogueManager.clear()
	if not GameState.continue_requested:
		GameState.health = GameState.max_health
	_build_sky()
	world = Node2D.new()
	world.name = "World"
	add_child(world)
	canvas_mod = CanvasModulate.new()
	canvas_mod.color = base_modulate
	add_child(canvas_mod)
	director = CombatDirector.new()
	add_child(director)
	_build_backgrounds()
	_build_ground()
	_build_player()
	_build_alley()
	_build_courtyard()
	_build_street()
	_build_warehouse()
	_build_weather()
	_build_ui()
	_restore_progress()
	AudioManager.set_music_state("explore")
	AudioManager.set_rain(true, -9.0)
	if GameState.checkpoint_id == "inicio" and not GameState.flags.get("intro_done", false):
		_play_intro()
	else:
		hud.fade_from_black(1.2)
		hud.title_card("EAST END", "Punto de control · " + GameState.checkpoint_id.capitalize())


# =================================================================== construcción

func _build_sky() -> void:
	var layer := CanvasLayer.new()
	layer.layer = -20
	add_child(layer)
	var rect := ColorRect.new()
	rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	sky_mat = ShaderMaterial.new()
	sky_mat.shader = load("res://scenes/shaders/sky.gdshader")
	rect.material = sky_mat
	layer.add_child(rect)


func _build_backgrounds() -> void:
	var defs := [
		[0.1, Color("#0a0d14"), 520.0, 1150.0, 0.05, 11, true],
		[0.25, Color("#0c1018"), 420.0, 900.0, 0.08, 23, false],
		[0.45, Color("#0f131b"), 320.0, 720.0, 0.11, 37, false],
	]
	for d in defs:
		var s := SkylineLayer.new()
		s.scroll = d[0]
		s.color = d[1]
		s.min_h = d[2]
		s.max_h = d[3]
		s.window_density = d[4]
		s.seed_ = d[5]
		s.landmark = d[6]
		s.base_y = 140.0
		s.span_from = -1500.0
		s.span_to = 7600.0 * float(d[0]) + 1700.0
		s.window_color = Color(0.85, 0.62, 0.32, 0.35 + float(d[0]))
		world.add_child(s)
		skylines.append(s)
	# niebla lejana y cercana
	_fog(Rect2(-1200, -1500, 9600, 1560), -8, 0.42, Color(0.38, 0.45, 0.55, 0.55), 2.2)
	_fog(Rect2(-1200, -420, 9600, 470), 6, 0.3, Color(0.45, 0.52, 0.6, 0.35), 4.0)


func _fog(r: Rect2, z: int, density: float, col: Color, scale: float) -> void:
	var f := ColorRect.new()
	f.position = r.position
	f.size = r.size
	f.mouse_filter = Control.MOUSE_FILTER_IGNORE
	f.z_index = z
	var m := ShaderMaterial.new()
	m.shader = load("res://scenes/shaders/fog.gdshader")
	m.set_shader_parameter("density", density)
	m.set_shader_parameter("fog_color", col)
	m.set_shader_parameter("scale", scale)
	f.material = m
	world.add_child(f)


func _build_ground() -> void:
	var ground := StaticBody2D.new()
	ground.collision_layer = 1
	ground.collision_mask = 0
	var cs := CollisionShape2D.new()
	var r := RectangleShape2D.new()
	r.size = Vector2(9600, 800)
	cs.shape = r
	cs.position = Vector2(3500, 400)
	ground.add_child(cs)
	world.add_child(ground)
	var curb := GroundArt.new()
	world.add_child(curb)
	var wet := ColorRect.new()
	wet.position = Vector2(-1200, 14)
	wet.size = Vector2(9600, 900)
	wet.mouse_filter = Control.MOUSE_FILTER_IGNORE
	wet.z_index = 8
	floor_mat = ShaderMaterial.new()
	floor_mat.shader = load("res://scenes/shaders/wet_floor.gdshader")
	wet.material = floor_mat
	world.add_child(wet)
	WorldPieces.block(world, LEVEL_LEFT - 60.0, 0, Vector2(120, 2600), "wall", false)
	WorldPieces.block(world, LEVEL_RIGHT + 20.0, 0, Vector2(40, 2600), "wall", false)


func _build_player() -> void:
	player = PlayerController.new()
	player.position = CHECKPOINTS.get(GameState.checkpoint_id, CHECKPOINTS["inicio"])
	world.add_child(player)
	player.died.connect(_on_player_died)
	camera = GameCamera.new()
	camera.limit_left = int(LEVEL_LEFT - 20.0)
	camera.limit_right = int(LEVEL_RIGHT + 20.0)
	camera.limit_bottom = 220
	camera.limit_top = -1700
	camera.target = player
	world.add_child(camera)
	camera.make_current()
	camera.snap_to_target()
	GameState.camera = camera


func _enemy(id: String, kind: int, x: float, pmin: float, pmax: float, post: bool = false, face: int = 1, display: String = "") -> Thug:
	var e := Thug.new()
	e.enemy_id = id
	e.kind = kind
	e.patrol_min = pmin
	e.patrol_max = pmax
	e.post = post
	e.post_facing = face
	e.display_name = display
	e.position = Vector2(x, 0)
	world.add_child(e)
	e.setup_refs(player, director)
	return e


func _build_alley() -> void:
	WorldPieces.building(world, -220, 640, -760, "brick", false, 3)
	WorldPieces.platform(world, 300, -170, 190, "metal")
	WorldPieces.platform(world, 470, -330, 190, "metal")
	WorldPieces.building(world, 700, 600, -560, "gothic", true, 5)
	WorldPieces.gargoyle(world, 1270, -560, 1)
	WorldPieces.hook(world, 712, -560)
	WorldPieces.lamp(world, 560, 0)
	WorldPieces.block(world, 960, 0, Vector2(180, 100), "dumpster")
	_document("doc_prensa", Vector2(560, -330))


func _build_courtyard() -> void:
	WorldPieces.building(world, 1300, 600, -380, "deco", true, 9)
	WorldPieces.gargoyle(world, 1880, -380, 1)
	WorldPieces.hook(world, 1312, -380)
	WorldPieces.building(world, 1900, 400, -900, "brick", false, 13)
	WorldPieces.building(world, 2300, 500, -480, "gothic", true, 17)
	WorldPieces.gargoyle(world, 2320, -480, -1)
	WorldPieces.gargoyle(world, 2780, -480, 1)
	var l2: StreetLamp = WorldPieces.lamp(world, 1700, 0)
	var l3: StreetLamp = WorldPieces.lamp(world, 2450, 0)
	l3.faulty = true
	WorldPieces.block(world, 2060, 0, Vector2(130, 110), "crate")
	WorldPieces.block(world, 2620, 0, Vector2(110, 80), "crate")
	var fb := InteractableTypes.FuseBox.new()
	fb.position = Vector2(2160, 0)
	fb.lamps = [l2, l3]
	fb.noise_radius = 700.0
	world.add_child(fb)
	var cam := InteractableTypes.SecurityCamera.new()
	cam.position = Vector2(2870, -330)
	cam.player_ref = player
	world.add_child(cam)
	_document("doc_cobblepot", Vector2(2550, -480))
	gate = WorldPieces.block(world, 2995, 0, Vector2(40, 1500), "gate", true)
	courtyard = [
		_enemy("c1", Thug.Kind.THUG, 1600, -160, 320),
		_enemy("c2", Thug.Kind.THUG, 2230, 0, 0, true, -1),
		_enemy("c3", Thug.Kind.ARMED, 2560, -220, 160),
	]


func _build_street() -> void:
	WorldPieces.building(world, 3000, 700, -420, "brick", true, 21)
	WorldPieces.hook(world, 3014, -420)
	WorldPieces.gargoyle(world, 3690, -420, 1)
	WorldPieces.platform(world, 3720, -330, 320, "billboard")
	WorldPieces.hook(world, 3734, -330)
	WorldPieces.building(world, 4200, 700, -640, "deco", true, 29)
	WorldPieces.gargoyle(world, 4212, -640, -1)
	WorldPieces.hook(world, 4886, -640)
	WorldPieces.lamp(world, 3450, 0)
	WorldPieces.lamp(world, 4620, 0)
	WorldPieces.block(world, 3300, 0, Vector2(120, 90), "crate")
	var barrel := FireBarrel.new()
	barrel.position = Vector2(3900, 0)
	world.add_child(barrel)
	_document("doc_parte", Vector2(3880, -330))
	arena_l = WorldPieces.block(world, 3170, 0, Vector2(20, 1600), "invisible", false)
	arena_r = WorldPieces.block(world, 4940, 0, Vector2(20, 1600), "invisible", false)
	street = [
		_enemy("s1", Thug.Kind.THUG, 3790, 0, 0, true, 1),
		_enemy("s2", Thug.Kind.THUG, 4000, 0, 0, true, -1),
		_enemy("s3", Thug.Kind.BRUTE, 4090, 0, 0, true, -1),
		_enemy("s4", Thug.Kind.ARMED, 4460, -160, 260),
		_enemy("s5", Thug.Kind.THUG, 3690, 0, 0, true, 1),
	]
	for e in street:
		(e as Thug).alerted.connect(_on_street_alert)


func _build_warehouse() -> void:
	WorldPieces.building(world, 4980, 400, -420, "warehouse", true, 31)
	WorldPieces.hook(world, 4994, -420)
	WorldPieces.lamp(world, 5180, 0)
	# fondo interior y techo
	WorldPieces.building(world, INTERIOR_X, LEVEL_RIGHT - INTERIOR_X + 20.0, -760, "warehouse", false, 41)
	WorldPieces.block(world, (INTERIOR_X + LEVEL_RIGHT) * 0.5, -760, Vector2(LEVEL_RIGHT - INTERIOR_X + 60.0, 60), "wall", true)
	# muro frontal: remate, punto débil, tramo medio y puerta magnética
	WorldPieces.block(world, 5420, -640, Vector2(40, 120), "wall", true)
	var weak: SolidBlock = WorldPieces.block(world, 5420, -400, Vector2(40, 240), "weak", true)
	WorldPieces.block(world, 5420, -260, Vector2(40, 140), "wall", true)
	door = WorldPieces.block(world, 5420, 0, Vector2(40, 260), "door", true)
	var charge := InteractableTypes.WeakWallCharge.new()
	charge.position = Vector2(5360, -420)
	charge.wall = weak
	world.add_child(charge)
	# conducto de ventilación
	var vent := InteractableTypes.VentEntry.new()
	vent.position = Vector2(5290, 0)
	vent.path = PackedVector2Array([Vector2(5290, -40), Vector2(5290, -330), Vector2(5560, -330), Vector2(5640, -402)])
	world.add_child(vent)
	# interior
	WorldPieces.platform(world, INTERIOR_X, -400, 1060, "catwalk")
	WorldPieces.hook(world, INTERIOR_X + 30.0, -400)
	WorldPieces.hook(world, 6480, -400)
	WorldPieces.gargoyle(world, 5960, -640, 1, "beam")
	WorldPieces.gargoyle(world, 6460, -640, 1, "beam")
	WorldPieces.gargoyle(world, 6880, -640, 1, "beam")
	var l7: StreetLamp = WorldPieces.lamp(world, 5800, -470, 400.0, true)
	var l8: StreetLamp = WorldPieces.lamp(world, 6300, -470, 400.0, true)
	var l9: StreetLamp = WorldPieces.lamp(world, 6800, -470, 400.0, true)
	WorldPieces.block(world, 5900, 0, Vector2(140, 120), "crate")
	WorldPieces.block(world, 6200, 0, Vector2(100, 80), "crate")
	cache_block = WorldPieces.block(world, 6880, 0, Vector2(240, 150), "cache")
	var fb2 := InteractableTypes.FuseBox.new()
	fb2.label = "Cortar el suministro del almacén"
	fb2.position = Vector2(5080, 0)
	fb2.lamps = [l7, l8, l9]
	fb2.noise_radius = 1300.0
	fb2.on_cut = func() -> void:
		door.open()
		GameState.flags["ruta"] = "apagón"
		get_tree().call_group("enemies", "become_nervous", Vector2(5420, 0))
	world.add_child(fb2)
	warehouse = [
		_enemy("w1", Thug.Kind.ARMED, 5900, -200, 300, false, 1, "Lugarteniente de Cobblepot"),
		_enemy("w2", Thug.Kind.THUG, 6380, -220, 220),
		_enemy("w3", Thug.Kind.THUG, 6690, 0, 0, true, -1),
	]
	# pruebas
	clues["sangre"] = _clue("sangre", "blood", Vector2(6540, 0), Vector2.ZERO)
	clues["casquillos"] = _clue("casquillos", "casings", Vector2(6390, -400), Vector2.ZERO)
	clues["impacto"] = _clue("impacto", "hole", Vector2(6756, -72), Vector2(0, 72))
	clues["telefono"] = _clue("telefono", "phone", Vector2(6690, 0), Vector2.ZERO)
	trajectory = TrajectoryLine.new()
	trajectory.from = Vector2(6390, -440)
	trajectory.to = Vector2(6756, -72)
	world.add_child(trajectory)


func _document(id: String, pos: Vector2) -> void:
	if id in GameState.documents or not GameState.DOCUMENTS.has(id):
		return
	var d := InteractableTypes.Document.new()
	d.doc_id = id
	d.position = pos
	world.add_child(d)


func _clue(id: String, look: String, pos: Vector2, anchor: Vector2) -> InteractableTypes.Clue:
	var c := InteractableTypes.Clue.new()
	c.clue_id = id
	c.look = look
	c.position = pos
	c.anchor = anchor
	c.on_scanned = _on_clue_scanned
	world.add_child(c)
	if id in GameState.clues:
		c.scanned = true
		c.enabled = false
	return c


func _build_weather() -> void:
	rain = _rain_emitter(1300, Color(0.68, 0.76, 0.86, 0.32), 16, 1.0)
	rain_back = _rain_emitter(700, Color(0.5, 0.58, 0.7, 0.16), -6, 0.6)
	splash = CPUParticles2D.new()
	splash.amount = 140
	splash.lifetime = 0.28
	splash.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	splash.emission_rect_extents = Vector2(1150, 2)
	splash.direction = Vector2(0, -1)
	splash.spread = 50.0
	splash.initial_velocity_min = 70.0
	splash.initial_velocity_max = 170.0
	splash.gravity = Vector2(0, 900)
	splash.scale_amount_min = 1.5
	splash.scale_amount_max = 2.5
	splash.color = Color(0.7, 0.78, 0.88, 0.4)
	splash.local_coords = false
	splash.z_index = 9
	world.add_child(splash)


func _rain_emitter(amount: int, col: Color, z: int, speed_mul: float) -> CPUParticles2D:
	var r := CPUParticles2D.new()
	r.amount = amount
	r.lifetime = 0.75
	r.preprocess = 0.75
	r.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	r.emission_rect_extents = Vector2(1500, 10)
	r.direction = Vector2(-0.16, 1.0)
	r.spread = 2.0
	r.initial_velocity_min = 1700.0 * speed_mul
	r.initial_velocity_max = 2100.0 * speed_mul
	r.gravity = Vector2(0, 500)
	r.texture = FX.streak_texture()
	r.particle_flag_align_y = true
	r.scale_amount_min = 1.0
	r.scale_amount_max = 1.6
	r.color = col
	r.local_coords = false
	r.z_index = z
	world.add_child(r)
	return r


func _build_ui() -> void:
	hud = GameHUD.new()
	GameState.ui_parent(self).add_child(hud)
	hud.bind_player(player)
	pause_menu = PauseMenu.new()
	GameState.ui_parent(self).add_child(pause_menu)


# =================================================================== progreso

func _restore_progress() -> void:
	for e in get_tree().get_nodes_in_group("enemies"):
		var t: Thug = e
		if t.enemy_id in GameState.ko_enemies:
			t.set_ko_immediate()
	match GameState.checkpoint_id:
		"inicio":
			stage = 0
			MissionManager.set_objective("PATRULLA NOCTURNA", "Sigue la pista del cargamento de Cobblepot hasta el patio Hollis")
		"patio":
			stage = 0
		"calle":
			stage = 2
		"almacen":
			stage = 4
		"alijo":
			stage = 6
	if _all_down(courtyard):
		gate.open()
		if stage < 2:
			stage = 2
	if stage >= 2:
		MissionManager.set_objective("PATRULLA NOCTURNA", "Avanza hacia la calle Grant")
	if stage >= 4:
		MissionManager.set_objective("ALMACÉN HOLLIS & GRANT", "Entra en el almacén")
	if stage >= 6:
		_enter_investigation(false)
	if GameState.clues.has("casquillos") and GameState.clues.has("impacto"):
		trajectory.revealed = true


func _all_down(arr: Array) -> bool:
	for e in arr:
		if not (e as Thug).is_down():
			return false
	return true


func _set_checkpoint(id: String) -> void:
	if GameState.checkpoint_id == id:
		return
	GameState.checkpoint_id = id
	GameState.save_game()
	hud.toast_msg("PUNTO DE CONTROL · PARTIDA GUARDADA")


func _process(delta: float) -> void:
	if camera == null:
		return
	var cc: Vector2 = camera.get_screen_center_position()
	for s in skylines:
		(s as SkylineLayer).update_scroll(cc)
	sky_mat.set_shader_parameter("cam_x", cc.x)
	var vr: Rect2 = get_viewport().get_visible_rect()
	var gp: Vector2 = get_viewport().get_canvas_transform() * Vector2(0, 0)
	floor_mat.set_shader_parameter("horizon_y", clampf(gp.y / vr.size.y, 0.0, 1.2))
	_inside = player.global_position.x > INTERIOR_X + 10.0 and player.global_position.y > -780.0
	var rain_on: bool = cc.x < INTERIOR_X + 300.0 and not _inside
	rain.global_position = cc + Vector2(150, -760)
	rain_back.global_position = cc + Vector2(150, -760)
	splash.global_position = Vector2(cc.x, 2)
	rain.emitting = rain_on
	rain_back.emitting = rain_on
	splash.emitting = rain_on
	_lightning(delta, rain_on)
	if not _in_cinematic():
		_update_stage()
		_update_hints()
		_update_music()
	if Input.is_action_just_pressed("pause") and not _in_cinematic() and not finished and not hud.modal_open():
		pause_menu.open()


func _in_cinematic() -> bool:
	return cinematic or CinematicManager.active


func _lightning(delta: float, outside: bool) -> void:
	lightning_t -= delta
	if lightning_t > 0.0:
		return
	lightning_t = randf_range(10.0, 22.0)
	if not outside:
		AudioManager.play("thunder", Vector2.INF, -12.0, 0.1)
		return
	var t := create_tween()
	t.tween_method(_set_flash, 0.0, 1.0, 0.05)
	t.tween_method(_set_flash, 1.0, 0.2, 0.12)
	t.tween_method(_set_flash, 0.2, 0.8, 0.05)
	t.tween_method(_set_flash, 0.8, 0.0, 0.5)
	get_tree().create_timer(randf_range(0.5, 1.6)).timeout.connect(func() -> void: AudioManager.play("thunder", Vector2.INF, -2.0, 0.1))


func _set_flash(v: float) -> void:
	sky_mat.set_shader_parameter("flash", v)
	canvas_mod.color = base_modulate.lerp(Color(0.85, 0.9, 1.0), v * 0.55)


func _update_music() -> void:
	if director.in_combat():
		AudioManager.set_music_state("combat")
	else:
		var tense: bool = false
		for e in get_tree().get_nodes_in_group("enemies"):
			var t: Thug = e
			if t.st in [Thug.St.SUSPICIOUS, Thug.St.INVESTIGATE, Thug.St.SEARCH]:
				tense = true
				break
		AudioManager.set_music_state("tension" if tense else "explore")


func _update_stage() -> void:
	var px: float = player.global_position.x
	match stage:
		0:
			if px > 1330.0:
				stage = 1
				_set_checkpoint("patio")
				MissionManager.set_objective("PATIO HOLLIS", "Neutraliza a los vigías", "Opcional: que no salte ninguna alarma")
				MissionManager.track_enemies(courtyard, "Vigías neutralizados", _on_courtyard_clear)
				DialogueManager.say_lines([
					["ALFRED", "Tres vigías en el patio, señor. La cámara de la esquina está conectada a su red: si le ve, lo sabrán todos."],
					["ALFRED", "La caja de fusibles junto al muro alimenta las farolas. Oscuridad a la carta, cortesía de una compañía eléctrica que aquí no cobra a nadie."],
					["BATMAN", "Entendido."],
				])
		2:
			if px > 3120.0:
				stage = 3
				_set_checkpoint("calle")
				MissionManager.set_objective("CALLE GRANT", "Despeja la calle")
				MissionManager.track_enemies(street, "Matones neutralizados", _on_street_clear)
				if not GameState.flags.get("cine_calle", false):
					_play_street_briefing()
		4:
			if px > 4980.0:
				stage = 5
				_set_checkpoint("almacen")
				MissionManager.set_objective("ALMACÉN HOLLIS & GRANT", "Entra en el almacén", "Rutas: conducto · apagón · pared debilitada")
				DialogueManager.say_lines([
					["ALFRED", "Cerradura magnética. Tiene opciones: el conducto de ventilación, cortar la corriente… o la pared del lateral, que lleva podrida desde antes de que usted naciera."],
					["ALFRED", "Dentro está el lugarteniente que lleva las cuentas de Cobblepot en el East End. Si puede, tráigalo dormido: los inconscientes no avisan a nadie."],
				])
		5:
			if _inside:
				stage = 6
				MissionManager.set_objective("ALMACÉN HOLLIS & GRANT", "Neutraliza a la guardia del almacén")
				MissionManager.track_enemies(warehouse, "Guardias neutralizados", _on_warehouse_clear)
	# bloqueo de la arena en la calle
	if arena_locked and _all_down(street):
		_unlock_arena()


func _on_courtyard_clear() -> void:
	gate.open()
	stage = 2
	MissionManager.set_objective("PATRULLA NOCTURNA", "Avanza hacia la calle Grant")
	var clean: bool = int(GameState.stats["alerts"]) == 0
	if clean:
		GameState.flags["patio_fantasma"] = true
		DialogueManager.say("ALFRED", "Ni una alarma. Esos tres contarán historias de fantasmas en los bares del puerto durante semanas.")
	else:
		DialogueManager.say("ALFRED", "Patio despejado. Algo ruidoso, pero despejado. La verja ya está abierta, señor.")


func _on_street_alert() -> void:
	if arena_locked or _all_down(street):
		return
	var px: float = player.global_position.x
	if px > arena_l.global_position.x + 20.0 and px < arena_r.global_position.x - 20.0:
		arena_locked = true
		arena_l.set_enabled(true)
		arena_r.set_enabled(true)
		hud.hint("EMBOSCADA · No hay salida hasta que caigan todos")


func _unlock_arena() -> void:
	arena_locked = false
	arena_l.set_enabled(false)
	arena_r.set_enabled(false)


func _on_street_clear() -> void:
	_unlock_arena()
	stage = 4
	MissionManager.set_objective("ALMACÉN HOLLIS & GRANT", "Llega al almacén al final de la calle")
	if GameState.fear_level > 55.0:
		DialogueManager.say("ALFRED", "Las radios de los hombres de Cobblepot no hablan de otra cosa. Le tienen miedo, señor. Úselo.")
	else:
		DialogueManager.say("ALFRED", "Calle despejada. El almacén Hollis & Grant está al final.")


func _on_warehouse_clear() -> void:
	stage = 6
	_set_checkpoint("alijo")
	_enter_investigation(true)


func _enter_investigation(with_dialogue: bool) -> void:
	stage = 7
	MissionManager.set_objective("EL ALIJO", "Investiga la escena con la visión detective (%s)" % InputSetup.label_for("detective"))
	_refresh_clue_count()
	if with_dialogue:
		DialogueManager.say_lines([
			["ALFRED", "Aquí ha pasado algo, y hace poco. Huele a pólvora hasta por la radio."],
			["ALFRED", "Active la visión detective. Observe antes de concluir: es lo único en lo que Henri Ducard y yo estaríamos de acuerdo."],
		])


func _refresh_clue_count() -> void:
	var n: int = 0
	for id in clues.keys():
		if id in GameState.clues:
			n += 1
	MissionManager.update_detail("Pruebas analizadas (%d/%d)" % [n, clues.size()])
	if n >= clues.size() and stage == 7:
		stage = 8
		get_tree().create_timer(1.2).timeout.connect(_start_deduction)


func _on_clue_scanned(id: String) -> void:
	var info: Dictionary = GameState.CLUES[id]
	hud.show_analysis(String(info["title"]), String(info["text"]))
	if GameState.clues.has("casquillos") and GameState.clues.has("impacto") and not trajectory.revealed:
		trajectory.revealed = true
		get_tree().create_timer(0.6).timeout.connect(func() -> void: hud.show_analysis("Trayectoria reconstruida", "Los casquillos y el impacto coinciden: el disparo salió de la pasarela, hacia abajo, contra alguien junto al alijo."))
	if stage >= 7:
		_refresh_clue_count()


func _start_deduction() -> void:
	player.lock(true)
	hud.show_deduction(
		"DEDUCCIÓN · ¿Qué ocurrió en el almacén?",
		PackedStringArray([
			"Una redada policial salió mal y los agentes se llevaron parte de las armas.",
			"Alguien disparó desde la pasarela contra un comprador, que huyó herido. El resto del cargamento sale esta noche por el Muelle 14.",
			"Los hombres de Cobblepot se pelearon entre ellos y destruyeron el envío.",
		]),
		1,
		_on_deduction
	)


func _on_deduction(correct: bool) -> void:
	deduction_tries += 1
	if not correct:
		hud.show_analysis("No encaja", "Repasa las pruebas: ¿desde dónde se disparó? ¿Quién se fue por su propio pie? ¿Qué dice el teléfono?")
		get_tree().create_timer(2.4).timeout.connect(_start_deduction)
		return
	GameState.add_intelligence(3 if deduction_tries == 1 else 1)
	GameState.flags["deduccion"] = true
	MissionManager.set_objective("EL ALIJO", "Decide qué hacer con el cargamento")
	DialogueManager.say_lines([
		["BATMAN", "Un comprador se negó a pagar. Le dispararon desde la pasarela y el resto del cargamento sale a las tres por el Muelle 14."],
		["ALFRED", "Entonces Cobblepot estará allí en persona: no confía su mercancía a nadie. ¿Y qué hacemos con lo que queda aquí?"],
	])
	DialogueManager.queue_finished.connect(_ask_cache_choice, CONNECT_ONE_SHOT)


func _ask_cache_choice() -> void:
	DialogueManager.choice_made.connect(_on_cache_choice, CONNECT_ONE_SHOT)
	DialogueManager.ask("¿Qué haces con el alijo?", PackedStringArray([
		"Destruirlo con gel explosivo",
		"Ocultar un rastreador y dejar que lo muevan",
	]))


func _on_cache_choice(idx: int) -> void:
	if idx == 0:
		GameState.flags["alijo"] = "destruido"
		cache_block.destroy()
		AudioManager.play("explosion", cache_block.global_position)
		GameState.shake(20.0, 0.6)
		GameState.add_fear(20.0)
		DialogueManager.say_lines([
			["ALFRED", "Eso lo han oído hasta en los muelles. Cobblepot ya sabe que va usted a por él."],
			["BATMAN", "Que lo sepa. Que no duerma."],
		])
	else:
		GameState.flags["alijo"] = "rastreado"
		GameState.add_intelligence(2)
		AudioManager.play("hack", cache_block.global_position)
		DialogueManager.say_lines([
			["ALFRED", "Señal limpia. Los satélites de WayneTech la seguirán adonde vaya. Paciencia, entonces. No es su virtud favorita."],
			["BATMAN", "Estoy aprendiendo."],
		])
	DialogueManager.queue_finished.connect(_end_mission, CONNECT_ONE_SHOT)


func _end_mission() -> void:
	finished = true
	MissionManager.finish("East End asegurado")
	GameState.flags["prologo_completado"] = true
	GameState.save_game()
	await get_tree().create_timer(1.0).timeout
	await _play_finale()
	var st: Dictionary = GameState.stats
	var lines: Array = [
		["Tiempo", GameState.format_time(float(st["time"]))],
		["Derribos silenciosos", str(st["silent"])],
		["Enemigos neutralizados", str(st["takedowns"])],
		["Contraataques", str(st["counters"])],
		["Combo máximo", "x%d" % GameState.best_combo],
		["Alarmas", str(st["alerts"])],
		["Expedientes", "%d/%d" % [GameState.documents.size(), GameState.DOCUMENTS.size()]],
		["Miedo · Inteligencia", "%d%% · %d" % [int(GameState.fear_level), GameState.intelligence]],
		["Ruta al almacén", String(GameState.flags.get("ruta", "puerta")).capitalize()],
		["El alijo", String(GameState.flags.get("alijo", "-")).capitalize()],
	]
	hud.show_summary("EAST END · MISIÓN COMPLETADA", "Los muelles de Cobblepot esperan. Continúa en el Capítulo 4: Corrupción y aliados.", lines, _return_to_title)


func _return_to_title() -> void:
	GameState.in_level = false
	get_tree().change_scene_to_file(GameState.TITLE_SCENE)


# =================================================================== jugador

func _on_player_died() -> void:
	AudioManager.play("alert", Vector2.INF, -6.0)
	await get_tree().create_timer(1.6).timeout
	await hud.fade_to_black(0.6)
	for e in get_tree().get_nodes_in_group("enemies"):
		(e as Thug).reset_to_start()
	director.clear()
	_unlock_arena()
	GameState.heal_full()
	GameState.break_combo()
	player.revive_at(CHECKPOINTS.get(GameState.checkpoint_id, CHECKPOINTS["inicio"]))
	camera.snap_to_target()
	hud.fade_from_black(0.8)
	hud.toast_msg("REINTENTANDO DESDE EL PUNTO DE CONTROL")


# =================================================================== guía contextual

func _update_hints() -> void:
	var px: float = player.global_position.x
	var py: float = player.global_position.y
	var L = InputSetup
	if not hints_shown.has("mov"):
		_hint_once("mov", "%s/%s moverse · %s correr · %s saltar" % [L.label_for("move_left"), L.label_for("move_right"), L.label_for("run"), L.label_for("jump")])
	elif px < 700.0 and py > -100.0:
		_hint_once("esc", "Sube por la escalera de incendios · %s batgarra hacia cornisas" % L.label_for("grapple"))
	elif px > 1050.0 and px < 1300.0 and py < -500.0:
		_hint_once("gar", "Las gárgolas son atalayas: %s para engancharte · mantén %s en el aire para planear" % [L.label_for("grapple"), L.label_for("jump")])
	elif px > 1330.0 and px < 1700.0:
		_hint_once("sig", "%s agacharse · en la oscuridad eres casi invisible · %s visión detective · %s derribo silencioso" % [L.label_for("crouch_stealth"), L.label_for("detective"), L.label_for("takedown")])
	elif px > 3150.0 and px < 3500.0:
		_hint_once("com", "%s golpe · %s golpe pesado · %s contraataque al ver el aviso · %s esquivar" % [L.label_for("attack_light"), L.label_for("attack_heavy"), L.label_for("counter"), L.label_for("dodge")])
	elif px > 3500.0 and px < 4800.0 and stage == 3:
		_hint_once("gad", "%s lanzar batarang · %s cambiar gadget (humo)" % [L.label_for("gadget_use"), L.label_for("gadget_next")])


func _hint_once(id: String, text: String) -> void:
	if hints_shown.has(id):
		return
	hints_shown[id] = true
	hud.hint(text)


# =================================================================== cinemáticas

## 1 · INTRODUCCIÓN — plano aéreo de la lluvia sobre el East End, Alfred por
## radio sobre los hombres de Cobblepot en la calle Grant y zoom final sobre
## Batman en la cornisa antes de devolver el control.
func _play_intro() -> void:
	cinematic = true
	var C = CinematicManager
	await C.begin(camera, player, {"black": true})
	player.facing = 1
	await C.camera_cut(Vector2(2700, -1250), 0.55)
	C.caption("GOTHAM · EAST END · 23:47", "2012. Primera noche de Bruce Wayne con el traje de WayneTech.")
	C.sfx("thunder", -3.0)
	C.camera_to(Vector2(1500, -880), 0.62, 10.0, false)
	await C.fade_in(2.6)
	await C.wait(2.4)
	await C.line("ALFRED", "East End, señor. Cuarenta años de abandono y una tormenta que no piensa marcharse. Ha elegido usted el barrio con más encanto de Gotham.", "sarcastico")
	await C.line("BATMAN", "Los hombres de Cobblepot movieron un cargamento esta tarde por la calle Grant. Quiero saber adónde va.", "serio")
	C.camera_to(Vector2(3950, -420), 0.8, 3.6, false)
	await C.line("ALFRED", "Armas, si la policía portuaria no miente. Y suele mentir: el señor Cobblepot paga mejor que el Ayuntamiento.", "neutral")
	await C.line("ALFRED", "Le recuerdo lo que acordamos en la Batcueva: nadie muere esta noche. Ni ellos… ni usted.", "preocupado")
	C.hide_dialogue()
	C.sfx("thunder", -8.0)
	await C.camera_to(player.global_position + Vector2(40, -150), 1.65, 3.4)
	await C.line("BATMAN", "Nadie muere.", "serio")
	await C.line("ALFRED", "Y procure que no le vean. Los rumores trabajan mejor que los puños, y salen más baratos en vendas.", "sonrisa")
	await C.line("BATMAN", "Empiezo la patrulla.", "neutral")
	await C.end()
	cinematic = false
	GameState.flags["intro_done"] = true
	hud.title_card("PATRULLA NOCTURNA", "Sigue la pista del cargamento de Cobblepot")


## 2 · INTERMEDIA — observación táctica de la calle Grant con el visor de
## WayneTech: Batman analiza a los matones y relaciona las armas con WayneTech.
func _play_street_briefing() -> void:
	cinematic = true
	var C = CinematicManager
	await C.begin(camera, player)
	await C.camera_to(Vector2(3940, -250), 1.05, 2.4)
	C.scan(true)
	await C.wait(0.7)
	var row: int = 0
	for e in street:
		var t: Thug = e
		if t.is_down():
			continue
		match t.kind:
			Thug.Kind.BRUTE:
				C.mark(t, "ACORAZADO · KEVLAR · BLOQUEA GOLPES RÁPIDOS", UIKit.RED, row)
			Thug.Kind.ARMED:
				C.mark(t, "ARMADO · FUSIL · DESARMAR CON GOLPE PESADO", UIKit.RED, row)
			_:
				C.mark(t, "MATÓN", UIKit.STEEL, row)
		row = (row + 1) % 3
		await C.wait(0.25)
	await C.line("VISOR", "Cinco objetivos. Uno con blindaje corporal. Uno armado con fusil de asalto.", "analiza")
	await C.line("BATMAN", "El del chaleco lleva Kevlar de grado militar. Los golpes rápidos no le harán nada.", "analiza")
	C.camera_to(Vector2(4300, -280), 1.15, 3.0, false)
	await C.line("BATMAN", "Las cajas llevan el sello de una contrata de defensa que WayneTech rechazó el año pasado. Alguien desvió el envío antes de que llegara a los muelles.", "serio")
	await C.line("ALFRED", "Lucius sospechaba lo mismo. Dice que el visor que le diseñó puede leer los números de serie… si se acerca lo suficiente sin que le disparen.", "sarcastico")
	await C.line("BATMAN", "Primero el tirador. Después el del chaleco.", "ira")
	await C.line("ALFRED", "Aturdirlo primero y golpearlo fuerte después. Preferiblemente en ese orden, señor.", "neutral")
	C.scan(false)
	C.clear_marks()
	await C.end()
	cinematic = false
	GameState.flags["cine_calle"] = true


## 3 · FINAL — con la zona neutralizada, el teléfono desechable del alijo suena:
## Oswald Cobblepot al otro lado. Prueba de los muelles y enlace con el Capítulo 4.
func _play_finale() -> void:
	cinematic = true
	var C = CinematicManager
	await C.begin(camera, player)
	var phone: Vector2 = clues["telefono"].global_position if clues.has("telefono") else Vector2(6690, 0)
	await C.camera_to(phone + Vector2(-40, -150), 1.5, 2.2)
	C.mark(phone + Vector2(0, 6), "TELÉFONO DESECHABLE · LLAMADA ENTRANTE", UIKit.RED, 0, Vector2(70, 50))
	for i in 2:
		C.sfx("ring", -4.0)
		await C.wait(0.9)
	await C.line("VISOR", "Llamada entrante. Número oculto. Origen aproximado: Muelle 14.", "analiza")
	C.clear_marks()
	await C.line("COBBLEPOT", "¿Y bien? Llevo veinte minutos esperando a que alguien en ese almacén tenga la cortesía de informarme.", "arrogante")
	await C.wait(0.8)
	await C.line("COBBLEPOT", "¿Hola?… Respiras como un hombre que no trabaja para mí.", "arrogante")
	await C.camera_to(player.global_position + Vector2(30, -150), 1.9, 1.4)
	await C.line("BATMAN", "Tu cargamento no va a salir de Gotham, Cobblepot.", "ira")
	C.shake(4.0, 0.3)
	if String(GameState.flags.get("alijo", "")) == "destruido":
		await C.line("COBBLEPOT", "¡Has volado mi mercancía! ¿Tienes idea de lo que valía? Más que tu vida, te lo aseguro.", "ira")
	else:
		await C.line("COBBLEPOT", "Mis chicos me hablaban de un murciélago en los tejados. Creí que era el whisky barato el que hablaba.", "arrogante")
	await C.line("COBBLEPOT", "Escúcheme bien, sea usted quien sea: en esta ciudad hasta la lluvia me pide permiso para caer. Venga a los muelles, si se atreve. Le reservaré un sitio en el fondo de la bahía.", "arrogante")
	C.sfx("detect", -10.0)
	C.hide_dialogue()
	C.camera_to(Vector2(6900, -900), 0.7, 5.0, false)
	await C.wait(1.0)
	if String(GameState.flags.get("alijo", "")) == "rastreado":
		await C.line("ALFRED", "Encantador. El rastreador del alijo y la llamada apuntan al mismo sitio: Muelle 14.", "neutral")
	else:
		await C.line("ALFRED", "Encantador. He triangulado la llamada: Muelle 14, tal y como usted dedujo.", "neutral")
	await C.line("ALFRED", "Y algo más, señor: una patrulla del GCPD acaba de recibir orden de no acercarse a los muelles esta noche.", "preocupado")
	await C.line("BATMAN", "Entonces la policía también trabaja para él.", "serio")
	await C.line("ALFRED", "No toda. Hay un detective, Jim Gordon, que sigue devolviendo los sobres. Quizá merezca una visita… desde una azotea, como a usted le gusta.", "sarcastico")
	await C.line("BATMAN", "Primero, Cobblepot. Los muelles. Esta noche.", "serio")
	C.hide_dialogue()
	await C.fade_out(1.6)
	await C.chapter_card("BATMAN: GOTHAM 2012", "CAPÍTULO 4 · CORRUPCIÓN Y ALIADOS", "Continuará en los muelles de Gotham", 4.0)
	await C.fade_in(1.0)
	await C.end()
	cinematic = false


# =================================================================== clases auxiliares

class GroundArt:
	extends Node2D

	func _ready() -> void:
		z_index = -2

	func _draw() -> void:
		draw_rect(Rect2(-1200, -14, 9600, 18), Color("#1a1d23"))
		draw_line(Vector2(-1200, -14), Vector2(8400, -14), Color(0.56, 0.7, 0.77, 0.12), 2.0)
		var x: float = -1200.0
		while x < 8400.0:
			draw_line(Vector2(x, -14), Vector2(x, 4), Color("#111317"), 2.0)
			x += 160.0
		draw_rect(Rect2(-1200, 4, 9600, 900), Color("#07080b"))


class FireBarrel:
	extends Node2D
	var light: PointLight2D
	var _t: float = 0.0

	func _ready() -> void:
		add_to_group("lights")
		z_index = 1
		light = PointLight2D.new()
		light.texture = FX.radial_texture()
		light.texture_scale = 3.2
		light.color = Color(1.0, 0.55, 0.25)
		light.energy = 1.4
		light.position = Vector2(0, -110)
		light.shadow_enabled = true
		add_child(light)
		var fire := CPUParticles2D.new()
		fire.amount = 40
		fire.lifetime = 0.7
		fire.position = Vector2(0, -92)
		fire.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
		fire.emission_rect_extents = Vector2(22, 4)
		fire.direction = Vector2(0, -1)
		fire.spread = 12.0
		fire.initial_velocity_min = 60.0
		fire.initial_velocity_max = 130.0
		fire.gravity = Vector2(0, -60)
		fire.scale_amount_min = 6.0
		fire.scale_amount_max = 12.0
		var g := Gradient.new()
		g.set_color(0, Color(1.0, 0.85, 0.4, 0.9))
		g.set_color(1, Color(0.6, 0.1, 0.05, 0.0))
		fire.color_ramp = g
		add_child(fire)

	func light_at(p: Vector2) -> float:
		var d: float = (global_position + Vector2(0, -110)).distance_to(p)
		return clampf(1.0 - d / 300.0, 0.0, 1.0)

	func _process(delta: float) -> void:
		_t += delta
		light.energy = 1.25 + sin(_t * 17.0) * 0.12 + sin(_t * 7.3) * 0.1

	func _draw() -> void:
		draw_rect(Rect2(-26, -92, 52, 92), Color("#2b2220"))
		draw_line(Vector2(-26, -60), Vector2(26, -60), Color("#3a2d28"), 3.0)
		draw_line(Vector2(-26, -28), Vector2(26, -28), Color("#3a2d28"), 3.0)


class TrajectoryLine:
	extends Node2D
	var from: Vector2
	var to: Vector2
	var revealed: bool = false
	var _t: float = 0.0

	func _ready() -> void:
		z_index = 25

	func _process(delta: float) -> void:
		_t += delta
		queue_redraw()

	func _draw() -> void:
		if not revealed or not GameState.detective_mode:
			return
		var c := Color("#C9A24B")
		c.a = 0.6 + 0.3 * sin(_t * 3.0)
		draw_dashed_line(from, to, c, 3.0, 14.0)
		draw_circle(from, 6.0, c)
		draw_circle(to, 6.0, Color("#DC2626"))
		draw_string(UIKit.mono_font(), from.lerp(to, 0.5) + Vector2(20, -10), "TRAYECTORIA · 34°", HORIZONTAL_ALIGNMENT_LEFT, -1, 15, c)
