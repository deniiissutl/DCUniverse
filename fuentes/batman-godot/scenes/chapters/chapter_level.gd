class_name ChapterLevel
extends Node2D
## Base común de los niveles de capítulo: cielo, mundo, suelo, jugador con
## perfil, cámara, HUD, menú de pausa, lluvia o nieve y parallax. Cada capítulo
## construye su escenario encima y dirige sus cinemáticas con CinematicManager.

## Nombre de la zona para el menú de pausa.
var area_name: String = "GOTHAM"
var is_chapter: bool = true

var world: Node2D
var player: PlayerController
var camera: GameCamera
var director: CombatDirector
var hud: GameHUD
var pause_menu: PauseMenu
var canvas_mod: CanvasModulate
var sky_mat: ShaderMaterial
var floor_mat: ShaderMaterial
var parallax: Array = []
var weather: Array = []          # emisores que siguen a la cámara
var splash: CPUParticles2D
var base_modulate := Color(0.4, 0.45, 0.56)
var left_x: float = 0.0
var right_x: float = 3000.0
var busy: bool = false           # bloquea la pausa (transiciones, cinemáticas)
var lightning: bool = false
var _lightning_t: float = 8.0


func setup_base(lx: float, rx: float, modulate_col: Color) -> void:
	GameState.level = self
	GameState.in_level = true
	MissionManager.reset()
	DialogueManager.clear()
	GameState.health = GameState.max_health
	left_x = lx
	right_x = rx
	base_modulate = modulate_col
	world = Node2D.new()
	world.name = "World"
	add_child(world)
	canvas_mod = CanvasModulate.new()
	canvas_mod.color = base_modulate
	add_child(canvas_mod)
	director = CombatDirector.new()
	add_child(director)


# ------------------------------------------------------------------ construcción

func build_storm_sky(moon: Vector2 = Vector2(0.7, 0.16)) -> void:
	var layer := CanvasLayer.new()
	layer.layer = -20
	add_child(layer)
	var rect := ColorRect.new()
	rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	sky_mat = ShaderMaterial.new()
	sky_mat.shader = load("res://scenes/shaders/sky.gdshader")
	sky_mat.set_shader_parameter("moon_pos", moon)
	rect.material = sky_mat
	layer.add_child(rect)


func build_skylines(defs: Array) -> void:
	# defs: [scroll, color, min_h, max_h, window_density, seed, landmark]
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
		s.span_from = left_x - 1500.0
		s.span_to = right_x * float(d[0]) + 2200.0
		s.window_color = Color(0.85, 0.62, 0.32, 0.35 + float(d[0]))
		world.add_child(s)
		parallax.append(s)


func build_ground(top_col: Color, body_col: Color, wet: bool) -> void:
	var ground := StaticBody2D.new()
	ground.collision_layer = 1
	ground.collision_mask = 0
	var cs := CollisionShape2D.new()
	var r := RectangleShape2D.new()
	r.size = Vector2(right_x - left_x + 4000.0, 800)
	cs.shape = r
	cs.position = Vector2((left_x + right_x) * 0.5, 400)
	ground.add_child(cs)
	world.add_child(ground)
	var art := GroundStrip.new()
	art.from_x = left_x - 1600.0
	art.to_x = right_x + 1600.0
	art.top_col = top_col
	art.body_col = body_col
	world.add_child(art)
	if wet:
		var w := ColorRect.new()
		w.position = Vector2(left_x - 1600.0, 14)
		w.size = Vector2(right_x - left_x + 3200.0, 900)
		w.mouse_filter = Control.MOUSE_FILTER_IGNORE
		w.z_index = 8
		floor_mat = ShaderMaterial.new()
		floor_mat.shader = load("res://scenes/shaders/wet_floor.gdshader")
		w.material = floor_mat
		world.add_child(w)
	# muros invisibles en los extremos
	WorldPieces.block(world, left_x - 60.0, 0, Vector2(120, 2600), "wall", false).visible = false
	WorldPieces.block(world, right_x + 60.0, 0, Vector2(120, 2600), "wall", false).visible = false


func build_player(profile: String, pos: Vector2) -> void:
	player = PlayerController.new()
	player.profile = profile
	player.position = pos
	world.add_child(player)
	camera = GameCamera.new()
	camera.limit_left = int(left_x - 20.0)
	camera.limit_right = int(right_x + 20.0)
	camera.limit_bottom = 220
	camera.limit_top = -1700
	camera.target = player
	world.add_child(camera)
	camera.make_current()
	camera.snap_to_target()
	GameState.camera = camera


## Encuadre de exteriores a pie de calle: con el límite inferior en 220 px la
## cámara no podía bajar y Batman quedaba con los pies al 80 % de la pantalla,
## encima del HUD. Con este ajuste el suelo queda a ~740 px de 1080.
func frame_street_camera() -> void:
	camera.y_offset = -200.0
	camera.limit_bottom = 340
	camera.snap_to_target()


func build_ui() -> void:
	hud = GameHUD.new()
	add_ui(hud)
	hud.bind_player(player)
	pause_menu = PauseMenu.new()
	add_ui(pause_menu)


## Interfaz del nivel (capas con texto): fuera del viewport del mundo cuando
## hay RenderHost, para que siga nítida en el Modo Rendimiento.
func add_ui(n: Node) -> void:
	GameState.ui_parent(self).add_child(n)


func enemy(id: String, look: String, x: float, pmin: float, pmax: float, post: bool, face: int, display: String) -> Thug:
	var e := Thug.new()
	e.enemy_id = id
	e.look = look
	e.kind = Thug.Kind.THUG
	e.patrol_min = pmin
	e.patrol_max = pmax
	e.post = post
	e.post_facing = face
	e.display_name = display
	e.position = Vector2(x, 0)
	world.add_child(e)
	e.setup_refs(player, director)
	return e


func actor(look: String, pos: Vector2, face: int = 1) -> StoryActor:
	var a := StoryActor.new()
	a.look = look
	a.position = pos
	a.facing = face
	world.add_child(a)
	return a


func fog(r: Rect2, z: int, density: float, col: Color, scale: float) -> void:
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


func add_rain(amount: int, col: Color, z: int, speed_mul: float) -> CPUParticles2D:
	var r := _emitter(amount, col, z)
	r.lifetime = 0.75
	r.preprocess = 0.75
	r.direction = Vector2(-0.16, 1.0)
	r.spread = 2.0
	r.initial_velocity_min = 1700.0 * speed_mul
	r.initial_velocity_max = 2100.0 * speed_mul
	r.gravity = Vector2(0, 500)
	r.texture = FX.streak_texture()
	r.particle_flag_align_y = true
	r.scale_amount_min = 1.0
	r.scale_amount_max = 1.6
	return r


func add_splash() -> void:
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


func add_snow(amount: int, col: Color, z: int, size: float) -> CPUParticles2D:
	var r := _emitter(amount, col, z)
	r.lifetime = 4.0
	r.preprocess = 4.0
	r.direction = Vector2(-0.35, 1.0)
	r.spread = 18.0
	r.initial_velocity_min = 90.0
	r.initial_velocity_max = 190.0
	r.gravity = Vector2(-10, 30)
	r.texture = FX.radial_texture()
	r.scale_amount_min = size * 0.04
	r.scale_amount_max = size * 0.09
	return r


func _emitter(amount: int, col: Color, z: int) -> CPUParticles2D:
	var r := CPUParticles2D.new()
	r.amount = amount
	r.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	r.emission_rect_extents = Vector2(1500, 10)
	r.color = col
	r.local_coords = false
	r.z_index = z
	world.add_child(r)
	weather.append(r)
	return r


# ------------------------------------------------------------------ bucle

func _process(delta: float) -> void:
	if camera == null:
		return
	var cc: Vector2 = camera.get_screen_center_position()
	for s in parallax:
		s.call("update_scroll", cc)
	if sky_mat != null:
		sky_mat.set_shader_parameter("cam_x", cc.x)
	if floor_mat != null:
		var vr: Rect2 = get_viewport().get_visible_rect()
		var gp: Vector2 = get_viewport().get_canvas_transform() * Vector2(0, 0)
		floor_mat.set_shader_parameter("horizon_y", clampf(gp.y / vr.size.y, 0.0, 1.2))
	for w in weather:
		(w as Node2D).global_position = cc + Vector2(150, -760)
	if splash != null:
		splash.global_position = Vector2(cc.x, 2)
	if lightning and sky_mat != null:
		_lightning(delta)
	level_process(delta)
	if Input.is_action_just_pressed("pause") and not busy and not CinematicManager.active and not hud.modal_open() and not pause_menu.is_open:
		pause_menu.open()


## Lógica propia de cada capítulo (sobrescribir).
func level_process(_delta: float) -> void:
	pass


func _lightning(delta: float) -> void:
	_lightning_t -= delta
	if _lightning_t > 0.0:
		return
	_lightning_t = randf_range(9.0, 18.0)
	flash_sky(1.0)
	get_tree().create_timer(randf_range(0.5, 1.4)).timeout.connect(func() -> void: AudioManager.play("thunder", Vector2.INF, -3.0, 0.1))


func flash_sky(strength: float) -> void:
	var t := create_tween()
	t.tween_method(_set_flash, 0.0, strength, 0.05)
	t.tween_method(_set_flash, strength, 0.2 * strength, 0.12)
	t.tween_method(_set_flash, 0.2 * strength, 0.8 * strength, 0.05)
	t.tween_method(_set_flash, 0.8 * strength, 0.0, 0.5)


func _set_flash(v: float) -> void:
	if sky_mat != null:
		sky_mat.set_shader_parameter("flash", v)
	canvas_mod.color = base_modulate.lerp(Color(0.85, 0.9, 1.0), v * 0.55)


## Cierra el nivel y deja que CampaignManager pase a la siguiente parte.
func finish_part() -> void:
	busy = true
	GameState.in_level = false
	# fin de la parte: Batman queda inmóvil hasta que cargue la siguiente escena
	if is_instance_valid(player):
		if player.has_method("lock"):
			player.call("lock", true)
		(player as Node).set_physics_process(false)
	CampaignManager.cover()
	CampaignManager.advance()


class GroundStrip:
	extends Node2D
	var from_x: float = -2000.0
	var to_x: float = 4000.0
	var top_col: Color = Color("#1a1d23")
	var body_col: Color = Color("#07080b")

	func _ready() -> void:
		z_index = -2

	func _draw() -> void:
		draw_rect(Rect2(from_x, -14, to_x - from_x, 18), top_col)
		draw_line(Vector2(from_x, -14), Vector2(to_x, -14), Color(0.56, 0.7, 0.77, 0.12), 2.0)
		var x: float = from_x
		while x < to_x:
			draw_line(Vector2(x, -14), Vector2(x, 4), top_col.darkened(0.35), 2.0)
			x += 160.0
		draw_rect(Rect2(from_x, 4, to_x - from_x, 900), body_col)
