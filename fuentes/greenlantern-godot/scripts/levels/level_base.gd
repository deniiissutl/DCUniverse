class_name LevelBase
extends Node2D
## Base común de todos los niveles jugables (prueba técnica, capítulos y
## desafíos). Reúne los sistemas compartidos para no duplicarlos:
##   · mundo 2.5D, fondo con parallax y suelo dibujado (estilo por nivel)
##   · cámara de combate con encuadre dinámico y zoom, límites suaves
##   · oleadas de enemigos, proyectiles, objetivos, fichas de ataque
##   · vuelo guiado por eventos, anillos, minas y formaciones
##   · puntos de interés (investigar), muros y fosos
##   · diálogos (HUD) y cinemáticas (Cinematic), puntuación y resultados
## Cada nivel hereda y rellena las fases, las líneas de diálogo (`lines`) y los
## «ganchos» on_* que necesite.

const FLOOR_Y := Actor.FLOOR_Y
const DEPTH := Actor.DEPTH
## Margen que la cámara puede mostrar más allá del límite de la arena: así Hal
## nunca queda pegado al borde de la pantalla.
const CAM_MARGIN := 280.0

var hal: Hal
var world: Node2D
var cam: Camera2D
var hud: Node
var pause_menu: CanvasLayer
var cine: Cinematic
var bounds := Vector2(0, 1900)
var fondo_min: float = 0.0       # hasta dónde se puede ir al fondo (rejas y muros con relieve)
var phase: String = ""
var phase_t: float = 0.0
var _atmo: ColorRect = null      # capa de atmósfera (atmosfera.gdshader)
var _danger: float = 0.0
var enemies: Array = []
var _music_t: float = 0.0  # cada 0,5 s la música se adapta a los enemigos vivos
var targets: Array = []          # objetos golpeables además de los enemigos
var projectiles: Array = []
var platforms: Array = []
var tokens: Array = []
var pits: Array = []             # Vector2(x0, x1)
var walls: Array = []            # Prop que bloquean el paso mientras sigan en pie
var interactables: Array = []    # Prop "poi": se investigan con el botón de golpe
var field := Vector2(-1, -1)     # campo inhibidor activo [x0, x1]
var waves: Array = []
var wave_i: int = 0
var guided_speed: float = 900.0
var boss: Node2D = null
var finished: bool = false
## Diálogos del nivel: clave -> [quién, texto, duración]. Los ganchos on_*
## los usan con say_line(); si una clave no existe, no se dice nada.
var lines: Dictionary = {}
var _shake: float = 0.0
var _hitstop: bool = false
var _input_lock: float = 0.0
var _cam_y: float = 560.0
var _cam_zoom: float = 1.0
var _lines_said: Dictionary = {}
var _will_line_t: float = 0.0
var _guided_events: Array = []
var _guided_i: int = 0
var _surrenders: int = 0
var _construct_dmg: Dictionary = {}   # construcción -> daño reciente (adaptación)
var _floor: Node2D
var _bg: Array = []
var _poi_near: Prop = null
var ambiente: Ambiente = null   # luz y aire del escenario

## Puntuación por categorías (evaluación híbrida del capítulo).
var score := {"combat": 0, "constructs": 0, "explore": 0, "flight": 0, "objectives": 0}
var rings_total: int = 0
var rings_taken: int = 0
var crystals_total: int = 0
var crystals_taken: int = 0
var kills: int = 0
var combo: int = 0
var combo_t: float = 0.0
var combo_best: int = 0
var time_total: float = 0.0
var deaths: int = 0


func _ready() -> void:
	# cada escena pone su propio ambiente (los capítulos 3-8 lo hacen por fase)
	Sfx.ambient("", 1.5)
	_build_background()
	_floor = Node2D.new()
	_floor.z_index = -50
	_floor.draw.connect(_draw_floor)
	add_child(_floor)
	ambiente = Ambiente.new()
	ambiente.level = self
	add_child(ambiente)
	world = Node2D.new()
	add_child(world)
	cam = Camera2D.new()
	cam.position = Vector2(960, 560)
	add_child(cam)
	cam.make_current()
	hal = Hal.new()
	hal.level = self
	hal.wx = 300.0
	hal.wz = 150.0
	_configure_hal(hal)
	world.add_child(hal)
	hud = preload("res://scripts/hud.gd").new()
	hud.level = self
	add_child(hud)
	cine = Cinematic.new()
	cine.level = self
	add_child(cine)
	pause_menu = preload("res://scripts/pause.gd").new()
	pause_menu.level = self
	add_child(pause_menu)
	_build_atmosphere()
	Controls.set_enabled(true)
	_setup()


func _exit_tree() -> void:
	Engine.time_scale = 1.0
	Controls.set_enabled(false)


## Para cada nivel: capacidades iniciales de Hal (anillo, vuelo, construcciones).
func _configure_hal(_h: Hal) -> void:
	pass


## Para cada nivel: arranque (primera fase).
func _setup() -> void:
	pass


func input_enabled() -> bool:
	return _input_lock <= 0.0 and not finished and not cine.active


func lock_input(t: float) -> void:
	_input_lock = maxf(_input_lock, t)


## Quita cualquier bloqueo pendiente: al empezar una fase nueva, el bloqueo
## largo de la escena anterior (lock_input(99)) no debe sobrevivir.
func unlock_input() -> void:
	_input_lock = 0.0


# ---------------------------------------------------------------- fondo

## Cielos con estrellas que centellean (shader), salvo en el perfil bajo.
const TWINKLE_SKIES := ["cielo_noche.png", "espacio.png"]

## Capas de parallax: [textura, scroll_scale, posición, tamaño de repetición, escala].
func _bg_layers() -> Array:
	return []


func _build_background() -> void:
	var idx: int = 0
	for L in _bg_layers():
		if Game.perf() >= 2 and L.size() > 5 and bool(L[5]):
			idx += 1
			continue   # capa opcional: se omite en el perfil bajo
		var p := Parallax2D.new()
		p.scroll_scale = L[1]
		p.scroll_offset = Vector2.ZERO
		if (L[3] as Vector2).x > 0.0:
			p.repeat_size = Vector2((L[3] as Vector2).x * float(L[4]), 0)
			p.repeat_times = 3
		p.z_index = -100 + idx
		var s := Sprite2D.new()
		s.texture = load(L[0])
		if Game.perf() < 2 and String(L[0]).get_file() in TWINKLE_SKIES:
			var m := ShaderMaterial.new()
			m.shader = preload("res://shaders/centelleo.gdshader")
			s.material = m
		s.centered = false
		s.position = L[2]
		s.scale = Vector2(L[4], L[4])
		p.add_child(s)
		add_child(p)
		_bg.append(p)
		idx += 1


## Perfil de `Ambiente` que toca ahora («» = ninguno: espacio, vuelo o decorado con luz propia).
func perfil_ambiente() -> String:
	return ""


## Viñeta y aviso de poca vida (shader a pantalla completa bajo el HUD). En el
## perfil bajo no se crea: es una capa transparente más que mezclar.
func _build_atmosphere() -> void:
	if Game.perf() >= 2:
		return
	var layer := CanvasLayer.new()
	layer.layer = 5
	add_child(layer)
	_atmo = ColorRect.new()
	_atmo.set_anchors_preset(Control.PRESET_FULL_RECT)
	_atmo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var m := ShaderMaterial.new()
	m.shader = preload("res://shaders/atmosfera.gdshader")
	_atmo.material = m
	layer.add_child(_atmo)


func _update_atmosphere(delta: float) -> void:
	if _atmo == null:
		return
	var low: float = 0.0
	if hal.has_ring and hal.state != "dead" and not finished:
		low = clampf((0.35 - hal.hp / hal.max_hp) / 0.25, 0.0, 1.0)
	_danger = move_toward(_danger, low, delta * 2.0)
	(_atmo.material as ShaderMaterial).set_shader_parameter("danger", _danger)


func set_bg_visible(i: int, on: bool) -> void:
	if i >= 0 and i < _bg.size():
		(_bg[i] as Parallax2D).visible = on


## Tiñe una capa del fondo (luz del atardecer, noche...).
func tint_bg(i: int, col: Color) -> void:
	if i >= 0 and i < _bg.size():
		(_bg[i] as Parallax2D).modulate = col


## Golpe de área anunciado: aviso en el suelo y, tras `delay`, impacto.
func strike_at(x: float, z: float, delay: float, r: float, dmg: float, col: Color) -> void:
	telegraph_world(x, z, 0.0, delay, col)
	var ph: String = phase
	await get_tree().create_timer(delay).timeout
	# anunciado en otra fase: ya no cae
	if not is_inside_tree() or finished or phase != ph:
		return
	burst("boom", x, z, 30.0, col, 0.9)
	Sfx.play("explode", -10.0, 0.1, 1.4)
	enemy_attack_box([x - r, x + r, z, r * 0.45, 0.0, 200.0], null, {"dmg": dmg, "dir": 1 if hal.wx > x else -1})


# ---------------------------------------------------------------- suelo

## ¿Se dibuja el suelo? (no en vuelo guiado ni en escenas sin suelo).
func _floor_visible() -> bool:
	return not hal.guided


## Dónde empieza el suelo, si la fase enseña su borde (`Ambiente` no pinta nada antes).
const SIN_BORDE := -1.0e6


func suelo_desde() -> float:
	return SIN_BORDE


func _draw_floor() -> void:
	if not _floor_visible():
		return
	var vr: Rect2 = _visible_rect()
	var x0: float = vr.position.x - 100.0
	var x1: float = vr.end.x + 100.0
	var back: float = FLOOR_Y - 18.0
	var front: float = FLOOR_Y + DEPTH + 70.0
	_draw_under(x0, x1, front)
	# la losa se corta en los fosos
	var segs: Array = [[x0, x1]]
	for p in pits:
		var nsegs: Array = []
		for s in segs:
			if p.y <= s[0] or p.x >= s[1]:
				nsegs.append(s)
			else:
				if p.x > s[0]:
					nsegs.append([s[0], p.x])
				if p.y < s[1]:
					nsegs.append([p.y, s[1]])
		segs = nsegs
	for s in segs:
		_draw_ground(float(s[0]), float(s[1]), back, front)
	for p in pits:
		if p.y < x0 or p.x > x1:
			continue
		_draw_pit(Rect2(p.x, back, p.y - p.x, front - back + 26.0))
	if field.x >= 0.0:
		_draw_field(front)
	_draw_bounds(back, front)


func _draw_under(x0: float, x1: float, front: float) -> void:
	_floor.draw_rect(Rect2(x0, front, x1 - x0, 700), Color(0.0, 0.03, 0.02, 1.0))


## Estilo por defecto: plataforma de piedra y metal de Oa. Grandes losas con
## juntas biseladas (no una malla), un canal de energía incrustado, bordillo
## al fondo y un frente macizo con paneles; los pilones marcan las juntas.
const SLAB := 480.0


func _draw_ground(a: float, b: float, back: float, front: float) -> void:
	var cx: float = cam.get_screen_center_position().x
	var skew := func(x: float) -> float: return x + (x - cx) * 0.22
	# losa: degradado del fondo (en sombra) al frente (más luz)
	var c_back := Color(0.036, 0.062, 0.064)
	var c_front := Color(0.088, 0.125, 0.128)
	_floor.draw_primitive(PackedVector2Array([Vector2(a, back), Vector2(b, back), Vector2(b, front), Vector2(a, front)]),
		PackedColorArray([c_back, c_back, c_front, c_front]), PackedVector2Array())
	# losas alternas un punto más claras y juntas biseladas en perspectiva
	var x: float = floor(a / SLAB) * SLAB
	while x <= b:
		var x2: float = x + SLAB
		if int(round(x / SLAB)) % 2 == 0:
			var q := PackedVector2Array([Vector2(clampf(x, a, b), back), Vector2(clampf(x2, a, b), back),
				Vector2(clampf(skew.call(x2), a, b), front), Vector2(clampf(skew.call(x), a, b), front)])
			_floor.draw_primitive(q, PackedColorArray([Color(1, 1, 1, 0.0), Color(1, 1, 1, 0.0), Color(0.8, 1, 0.9, 0.035), Color(0.8, 1, 0.9, 0.035)]), PackedVector2Array())
		if x >= a and x <= b:
			var fx: float = clampf(skew.call(x), a, b)
			_floor.draw_line(Vector2(x, back), Vector2(fx, front), Color(0.0, 0.02, 0.015, 0.6), 4.0)
			_floor.draw_line(Vector2(x + 3.0, back), Vector2(fx + 4.0, front), Color(0.55, 1.0, 0.78, 0.08), 1.5)
		x = x2
	# canal de energía incrustado a media profundidad
	var my: float = back + (front - back) * 0.56
	var mh: float = (front - back) * 0.09
	_floor.draw_rect(Rect2(a, my, b - a, mh), Color(0.008, 0.035, 0.026, 0.85))
	_floor.draw_line(Vector2(a, my), Vector2(b, my), Color(0.0, 0.0, 0.0, 0.5), 2.0)
	_floor.draw_line(Vector2(a, my + mh), Vector2(b, my + mh), Color(0.55, 1.0, 0.75, 0.18), 1.5)
	_floor.draw_line(Vector2(a, my + mh * 0.5), Vector2(b, my + mh * 0.5), Color(0.3, 1.0, 0.6, 0.22), 2.0)
	var mx: float = floor(a / SLAB) * SLAB + SLAB * 0.5
	while mx <= b + SLAB:
		var px: float = lerpf(mx, skew.call(mx), 0.56)
		if px > a + 30.0 and px < b - 30.0:
			_floor.draw_rect(Rect2(px - 28.0, my + mh * 0.5 - 3.0, 56.0, 6.0), Color(0.5, 1.0, 0.7, 0.55))
		mx += SLAB
	# bordillo del fondo
	_floor.draw_rect(Rect2(a, back - 12.0, b - a, 12.0), Color(0.045, 0.105, 0.085))
	_floor.draw_line(Vector2(a, back - 12.0), Vector2(b, back - 12.0), Color(0.5, 1.0, 0.7, 0.3), 2.0)
	_floor.draw_line(Vector2(a, back), Vector2(b, back), Color(0.0, 0.02, 0.015, 0.7), 3.0)
	# frente macizo: cara en sombra con paneles y arista iluminada
	var lip: float = 30.0
	var f_top := Color(0.06, 0.125, 0.115)
	var f_bot := Color(0.015, 0.036, 0.036)
	_floor.draw_primitive(PackedVector2Array([Vector2(a, front), Vector2(b, front), Vector2(b, front + lip), Vector2(a, front + lip)]),
		PackedColorArray([f_top, f_top, f_bot, f_bot]), PackedVector2Array())
	var px2: float = floor(a / (SLAB * 0.5)) * SLAB * 0.5
	while px2 <= b:
		var sx: float = skew.call(px2)
		if sx >= a and sx <= b:
			_floor.draw_line(Vector2(sx, front + 3.0), Vector2(sx, front + lip), Color(0.0, 0.02, 0.01, 0.8), 3.0)
			if sx + 120.0 < b:
				_floor.draw_rect(Rect2(sx + 90.0, front + 12.0, 60.0, 4.0), Color(0.35, 1.0, 0.6, 0.22))
		px2 += SLAB * 0.5
	_floor.draw_line(Vector2(a, front), Vector2(b, front), Color(0.5, 1.0, 0.74, 0.5), 2.5)
	# pilones en las juntas del fondo
	var bx: float = ceil(a / SLAB) * SLAB
	while bx < b:
		_floor.draw_primitive(PackedVector2Array([Vector2(bx - 11, back - 12), Vector2(bx + 11, back - 12), Vector2(bx + 6, back - 58), Vector2(bx - 6, back - 58)]),
			PackedColorArray([Color(0.04, 0.12, 0.085), Color(0.04, 0.12, 0.085), Color(0.07, 0.19, 0.13), Color(0.07, 0.19, 0.13)]), PackedVector2Array())
		_floor.draw_rect(Rect2(bx - 8, back - 64, 16, 6), Color(0.08, 0.22, 0.15))
		_floor.draw_circle(Vector2(bx, back - 70), 5.0, Color(0.55, 1.0, 0.75, 0.9))
		bx += SLAB


func _draw_pit(r: Rect2) -> void:
	_floor.draw_rect(r, Color(0.0, 0.02, 0.015))
	var g: Texture2D = RigBase.sprite("res://assets/art/glow.png")
	if g != null:
		_floor.draw_texture_rect(g, Rect2(r.position + Vector2(0, r.size.y * 0.3), Vector2(r.size.x, r.size.y)), false, Color(0.2, 1.0, 0.5, 0.15))


func _draw_field(front: float) -> void:
	var t: float = Time.get_ticks_msec() / 1000.0
	for i in 26:
		var fx: float = lerpf(field.x, field.y, float(i) / 25.0)
		var a2: float = 0.05 + 0.04 * sin(t * 3.0 + i)
		_floor.draw_line(Vector2(fx, front), Vector2(fx, FLOOR_Y - 900.0), Color(1.0, 0.9, 0.3, a2), 6.0)
	_floor.draw_line(Vector2(field.x, front), Vector2(field.x, FLOOR_Y - 900.0), Color(1.0, 0.9, 0.3, 0.35), 3.0)
	_floor.draw_line(Vector2(field.y, front), Vector2(field.y, FLOOR_Y - 900.0), Color(1.0, 0.9, 0.3, 0.35), 3.0)


## Los límites de la arena se ven (no son paredes invisibles): una cortina
## tenue que se intensifica cuando Hal se acerca.
func _draw_bounds(back: float, front: float) -> void:
	if is_inf(bounds.x) or is_inf(bounds.y):
		return
	for side in [bounds.x, bounds.y]:
		var d: float = absf(hal.wx - float(side))
		var k: float = clampf(1.0 - d / 520.0, 0.0, 1.0)
		if k <= 0.0:
			continue
		var col: Color = _bounds_color()
		# cortina de luz que se apaga hacia fuera y hacia arriba (antes, cinco rayas sueltas)
		var fuera: float = float(side) + (-90.0 if float(side) == bounds.x else 90.0)
		var c0 := Color(col, 0.2 * k)
		var nada := Color(col, 0.0)
		for tramo: Array in [[back - 520.0, back, nada, c0], [back, front + 20.0, c0, c0]]:
			_floor.draw_primitive(PackedVector2Array([Vector2(side, tramo[0]), Vector2(fuera, tramo[0]), Vector2(fuera, tramo[1]), Vector2(side, tramo[1])]),
				PackedColorArray([tramo[2], nada, nada, tramo[3]]), PackedVector2Array())
		_floor.draw_line(Vector2(side, back), Vector2(side, front), Color(col, 0.34 * k), 2.0)


func _bounds_color() -> Color:
	return Color(0.45, 1.0, 0.65)


func _visible_rect() -> Rect2:
	var sz: Vector2 = get_viewport_rect().size / cam.zoom
	var c: Vector2 = cam.get_screen_center_position()
	return Rect2(c - sz * 0.5, sz)


# ---------------------------------------------------------------- bucle

func _process(delta: float) -> void:
	if not finished:
		time_total += delta
	phase_t += delta
	_input_lock = maxf(0.0, _input_lock - delta)
	_will_line_t = maxf(0.0, _will_line_t - delta)
	combo_t = maxf(0.0, combo_t - delta)
	if combo_t <= 0.0:
		combo = 0
	_decay_construct_damage(delta)
	_clean_lists()
	_update_atmosphere(delta)
	_music_t -= delta
	if _music_t <= 0.0:
		_music_t = 0.5
		Sfx.amenaza(enemies.size())
	_phase_process(delta)
	hal.flight_disabled = field.x >= 0.0 and hal.wx > field.x and hal.wx < field.y
	_update_crystals()
	_update_interactables()
	_update_camera(delta)
	_floor.queue_redraw()


## Para cada nivel: lógica de la fase actual.
func _phase_process(_delta: float) -> void:
	pass


# ---------------------------------------------------------------- oleadas

## Recorre las oleadas de `waves`. Devuelve true cuando ya no quedan.
func run_waves() -> bool:
	if enemies.size() > 0:
		return false
	if wave_i < waves.size():
		if phase_t < 1.2 and wave_i == 0:
			return false
		spawn_wave(waves[wave_i])
		wave_i += 1
		_on_wave_spawned(wave_i)
		return false
	return true


func _on_wave_spawned(_n: int) -> void:
	pass


func spawn_wave(w: Array) -> void:
	for e in w:
		var en: Enemy = make_enemy(e)
		en.level = self
		en.wx = float(e[1])
		en.wz = float(e[2])
		world.add_child(en)
		enemies.append(en)
		_on_enemy_spawned(en)
	Sfx.play("construct", -10.0, 0.0, 0.6)


## Crea un enemigo a partir de [tipo, x, z, (altura)].
func make_enemy(e: Array) -> Enemy:
	var k: String = e[0]
	if k == "drone":
		var d := Drone.new()
		d.kind = "drone"
		d.alt = float(e[3]) if e.size() > 3 else 320.0
		return d
	var en := Enemy.new()
	en.kind = k
	if e.size() > 3:
		en.alt = float(e[3])
	return en


func _on_enemy_spawned(en: Enemy) -> void:
	burst("ring", en.wx, en.wz, 0.0, Color(1.0, 0.85, 0.3), 0.6)


func clear_enemies() -> void:
	for e in enemies:
		if is_instance_valid(e):
			e.queue_free()
	enemies.clear()
	for p in projectiles:
		if is_instance_valid(p):
			p.queue_free()
	projectiles.clear()
	tokens.clear()


func _clean_lists() -> void:
	enemies = enemies.filter(func(e): return is_instance_valid(e) and not e.dead and not e.surrendered)
	projectiles = projectiles.filter(func(p): return is_instance_valid(p))
	platforms = platforms.filter(func(p): return is_instance_valid(p))
	tokens = tokens.filter(func(e): return is_instance_valid(e) and not e.dead and e.token)
	# is_instance_valid antes que «is»: un objetivo ya liberado (mina del vuelo
	# guiado) no se puede comprobar con «is»
	targets = targets.filter(func(t): return is_instance_valid(t))
	walls = walls.filter(func(w): return is_instance_valid(w) and not w.dead)
	interactables = interactables.filter(func(p): return is_instance_valid(p) and not p.taken)


# ---------------------------------------------------------------- vuelo guiado

## Empieza un tramo de vuelo guiado en cam_x con la lista de eventos [t, Callable].
func begin_guided(cam_x: float, events: Array, alt: float = 380.0) -> void:
	pits = []
	field = Vector2(-1, -1)
	hal.guided = true
	hal.state = "free"
	hal.shielding = false
	hal.guided_cam_x = cam_x
	hal.wx = cam_x - 450.0
	hal.alt = alt
	hal.vx = 0.0
	bounds = Vector2(-INF, INF)
	cam.position = Vector2(cam_x + 200.0, 400.0)
	# run_guided avanza en orden y se para en el primer evento futuro: si la
	# lista no está ordenada por tiempo, un diálogo tardío retiene los anillos
	# anteriores y luego salen todos a la vez. Orden estable por tiempo.
	var order: Array = []
	for i in events.size():
		order.append([float(events[i][0]), i, events[i][1]])
	order.sort_custom(func(x: Array, y: Array) -> bool: return x[0] < y[0] or (x[0] == y[0] and x[1] < y[1]))
	_guided_events = order.map(func(e: Array) -> Array: return [e[0], e[2]])
	_guided_i = 0
	phase_t = 0.0
	# el contador del tramo muestra el total real desde el primer fotograma
	guided_rings_total = 0
	for e in _guided_events:
		if (e[1] as Callable).get_method() in RING_SPAWNERS:
			guided_rings_total += 1
	guided_rings_base = rings_taken
	rings_total += guided_rings_total
	_rings_planned = guided_rings_total


func end_guided() -> void:
	hal.guided = false
	hal.rig.root_rot = 0.0
	_guided_events = []


func run_guided() -> void:
	while _guided_i < _guided_events.size() and phase_t >= float(_guided_events[_guided_i][0]):
		(_guided_events[_guided_i][1] as Callable).call()
		_guided_i += 1
	for t in world.get_children():
		if t is Prop:
			var pr: Prop = t
			if pr.is_queued_for_deletion():
				continue   # de un tramo anterior: se libera al acabar el fotograma
			if pr.kind == "ring" and not pr.taken and not pr.missed:
				if hal.wx >= pr.wx:
					if ring_aligned(pr):
						pr.taken = true
						pr.set_meta("tt", pr.t)
						rings_taken += 1
						add_score("flight", 150)
						Sfx.play("ring", -4.0)
					else:
						pr.missed = true
				elif pr.wx < hal.guided_cam_x - 1400.0:
					pr.queue_free()
			elif pr.kind in ["mine", "rock"] and not pr.dead:
				var rad: float = 70.0 if pr.kind == "mine" else pr.radius
				var hy: float = hal.alt + 90.0
				var inside: bool = absf(hy - pr.alt) < rad + 10.0
				if pr.kind == "rock":
					# el peñasco ocupa desde su cima hasta el suelo (o hasta el techo)
					inside = hy < pr.alt + rad * 0.8 if bool(pr.get_meta("ground", true)) else hy > pr.alt - rad * 0.8
					rad *= 0.75
				if absf(hal.wx - pr.wx) < rad and inside:
					pr.dead = true
					burst("boom", pr.wx, pr.wz, pr.alt, Color(1.0, 0.75, 0.3), 0.8)
					Sfx.play("explode", -6.0)
					hal.hurt({"dmg": 10.0, "dir": -1})
				elif pr.wx < hal.guided_cam_x - 1400.0:
					pr.queue_free()


## Tamaño de los anillos de vuelo (el caza del prólogo es más grande que Hal).
var ring_scale: float = 1.0
## Métodos que crean anillos en la lista del vuelo guiado: añádelos como
## `spawn_ring.bind(altura)` (no como lambda) para que se cuenten al empezar.
const RING_SPAWNERS := ["spawn_ring", "_speed_ring"]
## Contador del tramo guiado actual (HUD): total previsto y anillos que ya
## llevaba Hal al empezarlo.
var guided_rings_total: int = 0
var guided_rings_base: int = 0
var _rings_planned: int = 0


## ¿Pasa Hal por el anillo? Se compara la altura en pantalla (y = wz - alt),
## no solo la altitud: así cuenta lo que se ve aunque Hal vuele a otra
## profundidad que el anillo. La tolerancia crece con el tamaño del anillo.
func ring_aligned(pr: Prop) -> bool:
	var size: float = float(pr.get_meta("size", 1.0))
	var body: float = 90.0 * (1.0 + (size - 1.0) * 0.3)
	var hal_y: float = hal.wz - (hal.alt + body)
	var ring_y: float = pr.wz - pr.alt
	var dz: float = absf(hal.wz - pr.wz)
	return absf(hal_y - ring_y) < 110.0 * size and dz < 160.0 * size


func spawn_ring(a: float) -> Prop:
	var r := add_prop("ring", hal.guided_cam_x + 1500.0, 130.0, clampf(a, 140.0, 700.0))
	r.set_meta("size", ring_scale)
	r.z_index = 0
	# los anillos de la lista del tramo ya se contaron en begin_guided
	if _rings_planned > 0:
		_rings_planned -= 1
	else:
		rings_total += 1
	return r


func spawn_mine(a: float) -> Prop:
	var m := add_prop("mine", hal.guided_cam_x + 1500.0, 130.0, clampf(a, 120.0, 740.0))
	m.hp = 8.0
	targets.append(m)
	return m


func spawn_formation(pattern: String, n: int) -> void:
	n += maxi(0, Game.diff() - 1)
	for i in n:
		var d := Drone.new()
		d.kind = "interceptor"
		d.pattern = pattern
		d.level = self
		match pattern:
			"persecucion":
				d.anchor = Vector2(500.0 + i * 120.0, 200.0 + i * 130.0)
			"cerco":
				d.anchor = Vector2(450.0 + (i % 3) * 140.0, 120.0 if i < n / 2 else 720.0)
			"dispersion":
				d.anchor = Vector2(500.0 + (i % 2) * 120.0, 150.0 + i * (560.0 / maxf(1.0, n - 1)))
			_:
				d.anchor = Vector2(520.0 + (i % 2) * 160.0, 130.0 + i * (600.0 / maxf(1.0, n - 1)))
		d.phase = -i * 0.12
		d.wx = hal.guided_cam_x + 1300.0
		d.alt = d.anchor.y
		d.wz = 130.0
		world.add_child(d)
		enemies.append(d)
	Sfx.play("alarm", -12.0)


func clear_guided_props() -> void:
	for c in world.get_children():
		if c is Prop and (c as Prop).kind in ["ring", "mine", "rock"]:
			c.queue_free()


# ---------------------------------------------------------------- objetos

func add_prop(kind: String, x: float, z: float, a: float) -> Prop:
	var p := Prop.new()
	p.kind = kind
	p.level = self
	p.wx = x
	p.wz = z
	p.alt = a
	world.add_child(p)
	if kind in ["barrier", "generator", "boulder"]:
		targets.append(p)
	if kind in ["barrier", "boulder"]:
		walls.append(p)
	return p


func add_crystal(x: float, z: float, a: float) -> Prop:
	var c := add_prop("crystal", x, z, a)
	c.z_index = 0
	crystals_total += 1
	return c


## Punto de interés: Hal se acerca y lo investiga con el botón de golpe.
func add_poi(id: String, x: float, z: float, label: String) -> Prop:
	var p := add_prop("poi", x, z, 0.0)
	p.set_meta("id", id)
	p.set_meta("label", label)
	interactables.append(p)
	return p


func _update_crystals() -> void:
	for t in world.get_children():
		if t is Prop and (t as Prop).kind == "crystal" and not (t as Prop).taken:
			var c: Prop = t
			if Actor.overlap(c.box(), hal.box()):
				c.taken = true
				crystals_taken += 1
				add_score("explore", 400)
				burst("text", c.wx, c.wz, c.alt + 80.0, Color(0.7, 1.0, 0.8), 1.0, _crystal_label() % [crystals_taken, crystals_total])
				burst("ring", c.wx, c.wz, c.alt, Color(0.6, 1.0, 0.75), 0.6)
				Sfx.play("ring", -2.0, 0.0, 0.8)
				_on_crystal(c)
				c.queue_free()


func _crystal_label() -> String:
	return "CRISTAL %d/%d"


func _on_crystal(_c: Prop) -> void:
	pass


func _update_interactables() -> void:
	_poi_near = null
	if cine.active or hal.guided:
		hud.prompt = ""
		return
	var best: float = 170.0
	for p in interactables:
		var d: float = absf(p.wx - hal.wx) + absf(p.wz - hal.wz) * 0.8
		# un punto grande puede pedir más alcance («alcance») o dejarse usar en vuelo («techo»)
		d *= 170.0 / float(p.get_meta("alcance", 170.0))
		if d < best and hal.alt < float(p.get_meta("techo", 120.0)):
			best = d
			_poi_near = p
	hud.prompt = String(_poi_near.get_meta("label")) if _poi_near != null else ""


## Llamado por Hal al pulsar golpe: si hay algo que investigar, lo investiga.
func try_interact() -> bool:
	if _poi_near == null or not input_enabled():
		return false
	var p: Prop = _poi_near
	p.taken = true
	interactables.erase(p)
	_poi_near = null
	hud.prompt = ""
	Sfx.play("ui_ok", -6.0)
	on_interact(String(p.get_meta("id")), p)
	return true


func on_interact(_id: String, _p: Prop) -> void:
	pass


func add_world(n: Node) -> void:
	world.add_child(n)


func burst(kind: String, x: float, z: float, a: float, col: Color, size: float = 1.0, text: String = "") -> void:
	if kind == "spark" and Game.perf() >= 2 and randf() < 0.5:
		return
	var b := Burst.new()
	b.kind = kind
	b.wx = x
	b.wz = z
	b.alt = a
	b.color = col
	b.size = size
	b.text = text
	b.life = {"spark": 0.3, "boom": 0.7, "ring": 0.6, "text": 1.1, "guard": 0.3}.get(kind, 0.4)
	world.add_child(b)


func shake(amount: float) -> void:
	_shake = maxf(_shake, amount)


func hitstop(t: float) -> void:
	if _hitstop:
		return
	_hitstop = true
	Engine.time_scale = 0.08
	await get_tree().create_timer(t, true, false, true).timeout
	Engine.time_scale = 1.0
	_hitstop = false


func say(who: String, text: String, dur: float = 3.0, expr: String = "neutral") -> void:
	hud.say(who, text, dur, expr)


func say_once(key: String, who: String, text: String, dur: float = 3.0, expr: String = "neutral") -> void:
	if _lines_said.has(key):
		return
	_lines_said[key] = true
	say(who, text, dur, expr)


## Dice la línea `key` del diccionario `lines` (una sola vez si once).
func say_line(key: String, once: bool = true) -> void:
	if not lines.has(key):
		return
	var L: Array = lines[key]
	var dur: float = float(L[2]) if L.size() > 2 else 3.0
	var expr: String = String(L[3]) if L.size() > 3 else "neutral"
	if once:
		say_once(key, L[0], L[1], dur, expr)
	else:
		say(L[0], L[1], dur, expr)


func telegraph(e: Node2D, t: float) -> void:
	var b := Burst.new()
	b.kind = "text"
	b.text = "!"
	b.color = Color(1.0, 0.35, 0.3)
	b.size = 2.4
	b.life = maxf(0.25, t)
	var a: Actor = e as Actor
	b.wx = a.wx
	b.wz = a.wz
	b.alt = a.alt + (300.0 if e.get("is_big") == true else (95.0 if e is Drone else 230.0))
	world.add_child(b)


func telegraph_world(x: float, z: float, a: float, t: float, col: Color) -> void:
	var b := Burst.new()
	b.kind = "ring"
	b.wx = x
	b.wz = z
	b.alt = a
	b.color = col
	b.size = 1.4
	b.life = t
	world.add_child(b)


## Muros en pie (barreras, rocas): Hal no los cruza, ni volando.
## `antes`: dónde estaba al empezar el fotograma. Decide el lado, para que un tirón no lo cuele.
func clamp_walls(x: float, antes: float) -> float:
	for w in walls:
		if not is_instance_valid(w) or w.dead:
			continue
		if antes <= w.wx:
			x = minf(x, w.wx - 48.0)
		else:
			x = maxf(x, w.wx + 48.0)
	return x


func is_pit(x: float, _z: float) -> bool:
	for p in pits:
		if x > p.x and x < p.y:
			return true
	return false


func supported(x: float, z: float) -> bool:
	for p in platforms:
		if is_instance_valid(p) and (p as ConstructFx).supports(x, z):
			return true
	return false


func pit_respawn() -> Vector3:
	for p in pits:
		if hal.wx > p.x - 200.0 and hal.wx < p.y + 200.0:
			return Vector3(p.x - 90.0, 140.0, 0.0)
	return Vector3(hal.wx - 200.0, 140.0, 0.0)


func spawn_platform(x: float, z: float) -> void:
	if platforms.size() >= 3:
		var old: ConstructFx = platforms.pop_front()
		if is_instance_valid(old):
			old.life = old.t + 0.15
	var fx := ConstructFx.new()
	fx.kind = "platform"
	fx.life = 6.5
	fx.wx = x
	fx.wz = z
	fx.alt = 0.0
	world.add_child(fx)
	platforms.append(fx)
	if is_pit(x, z):
		say_line("platform_ok")


func spawn_projectile(team: int, from: Vector3, vel: Vector3, dmg: float, opts: Dictionary = {}) -> Projectile:
	var p := Projectile.new()
	p.team = team
	p.level = self
	p.wx = from.x
	p.wz = from.y
	p.alt = from.z
	p.vel = vel
	p.dmg = dmg
	p.radius = float(opts.get("radius", 12.0))
	p.kind = String(opts.get("kind", "bolt"))
	p.explode_r = float(opts.get("explode_r", 0.0))
	p.homing = float(opts.get("homing", 0.0))
	p.life = float(opts.get("life", 2.5))
	p.hp = float(opts.get("hp", 0.0))
	p.construct_id = int(opts.get("construct", 3))
	world.add_child(p)
	projectiles.append(p)
	return p


func projectile_step(p: Projectile) -> void:
	if p.alt <= 0.0 and p.vel.z <= 0.0 and p.t > 0.05:
		_projectile_end(p)
		return
	var pb: Array = p.my_box()
	if p.team == 0:
		for t in _all_targets():
			if t.is_target() and Actor.overlap(pb, t.box()):
				t.take_hit({"dmg": p.dmg, "c": p.construct_id, "dir": 1 if p.vel.x > 0.0 else -1, "knock": 140.0 if p.explode_r > 0.0 else 60.0, "stun": 0.5 if p.explode_r > 0.0 else 0.25, "heavy": p.explode_r > 0.0, "agile": 1.0})
				_on_player_hit(p.construct_id, p.explode_r > 0.0)
				_projectile_end(p)
				return
		for q in projectiles:
			if is_instance_valid(q) and q != p and q.team == 1 and q.hp > 0.0 and Actor.overlap(pb, q.my_box()):
				q.hp -= p.dmg
				if q.hp <= 0.0:
					burst("boom", q.wx, q.wz, q.alt, Color(1.0, 0.6, 0.3), 0.5)
					Sfx.play("explode", -10.0, 0.1, 1.5)
					add_score("combat", 30)
					q.queue_free()
				_projectile_end(p)
				return
	else:
		# con la cúpula puesta el disparo choca en su borde (ver Hal.shield_box)
		if Actor.overlap(pb, hal.shield_box() if hal.shielding else hal.box()):
			if hal.shielding:
				p.team = 0
				p.construct_id = 2
				p.vel = Vector3(-p.vel.x * 1.3, -p.vel.y, -p.vel.z * 0.5)
				p.homing = 0.0
				p.t = 0.0
				hal.block_t = hal._time
				hal.stats["blocks"] += 1
				Sfx.play("block", -3.0, 0.1, 1.2)
				burst("guard", p.wx, p.wz, p.alt, Color(0.6, 1.0, 0.7), 0.7)
				on_projectile_reflected()
				return
			if hal.hurt({"dmg": p.dmg, "dir": 1 if p.vel.x > 0.0 else -1}):
				_projectile_end(p)
			return


func _projectile_end(p: Projectile) -> void:
	if p.explode_r > 0.0 and p.team == 0:
		burst("boom", p.wx, p.wz, p.alt, Color(0.5, 1.0, 0.6), 1.2)
		Sfx.play("explode", -6.0)
		shake(8.0)
		var r: float = p.explode_r
		player_attack([p.wx - r, p.wx + r, p.wz, r * 0.6, p.alt - r, p.alt + r], {"dmg": p.dmg * 0.6, "c": 3, "heavy": true, "knock": 300.0, "lift": 160.0, "radial": true, "x": p.wx, "stun": 0.6, "dir": 1}, true)
	elif p.kind == "missile":
		burst("boom", p.wx, p.wz, p.alt, Color(1.0, 0.6, 0.3), 0.6)
		Sfx.play("explode", -9.0)
	else:
		burst("spark", p.wx, p.wz, p.alt, p.color(), 0.6)
	p.queue_free()


func _all_targets() -> Array:
	var out: Array = []
	for e in enemies:
		if is_instance_valid(e):
			out.append(e)
	for t in targets:
		if t is RefCounted or is_instance_valid(t):
			out.append(t)
	return out


## Ataque de Hal sobre una caja. Devuelve cuántos objetivos impactó.
func player_attack(hb: Array, info: Dictionary, from_explosion: bool = false) -> int:
	var n: int = 0
	var once: Dictionary = info.get("once", {})
	var only: Variant = info.get("only", null)
	for t in _all_targets():
		if only != null and t != only:
			continue
		if once.has(t):
			continue
		if not t.is_target():
			continue
		if Actor.overlap(hb, t.box()):
			if t.take_hit(info):
				n += 1
				if info.has("once"):
					once[t] = true
	if n > 0 and not from_explosion:
		_on_player_hit(int(info.get("c", 0)), bool(info.get("heavy", false)))
	return n


func _on_player_hit(c: int, heavy: bool) -> void:
	combo += 1
	combo_t = 1.6
	combo_best = maxi(combo_best, combo)
	hal.stats["hits"] += 1
	hal.stats["combo_max"] = combo_best
	if not heavy:
		hal.will = minf(hal.max_will, hal.will + 2.0)
	add_score("combat", 10 + mini(combo, 30) * 2)
	if c >= 0:
		add_score("constructs", 6 if heavy else 3)


func nearest_target(from: Actor, dir: int, max_x: float, max_z: float) -> Variant:
	var best: Variant = null
	var bd: float = INF
	for t in _all_targets():
		if not t.is_target():
			continue
		if t is Prop and (t as Prop).kind in ["barrier", "boulder"]:
			continue
		var b: Array = t.box()
		var tx: float = (float(b[0]) + float(b[1])) * 0.5
		var dx: float = tx - from.wx
		if dir != 0 and dx * dir < -10.0:
			continue
		if absf(dx) > max_x or absf(float(b[2]) - from.wz) > max_z + float(b[3]):
			continue
		var d: float = absf(dx) + absf(float(b[2]) - from.wz) * 1.5 + absf(float(b[4]) - from.alt) * 0.4
		if d < bd:
			bd = d
			best = t
	return best


func enemy_attack_box(hb: Array, _src: Variant, info: Dictionary) -> void:
	if Actor.overlap(hb, hal.box()):
		hal.hurt(info)


func enemy_hits_hal(_src: Variant, info: Dictionary) -> void:
	hal.hurt(info)


func request_token(e: Node) -> bool:
	if tokens.has(e):
		return true
	if tokens.size() < int(Game.ai("attackers")):
		tokens.append(e)
		return true
	return false


func release_token(e: Node) -> void:
	tokens.erase(e)


func can_surrender() -> bool:
	return _surrenders < 2 + Game.diff()


func add_score(cat: String, v: int) -> void:
	score[cat] = int(score[cat]) + v


func record_construct_damage(c: int, dmg: float) -> void:
	if c < 0:
		return
	_construct_dmg[c] = float(_construct_dmg.get(c, 0.0)) + dmg


func _decay_construct_damage(delta: float) -> void:
	for k in _construct_dmg.keys():
		_construct_dmg[k] = float(_construct_dmg[k]) * pow(0.93, delta)


func top_construct_damage() -> int:
	var best: int = -1
	var bv: float = 25.0
	for k in _construct_dmg.keys():
		if float(_construct_dmg[k]) > bv:
			bv = float(_construct_dmg[k])
			best = int(k)
	return best


func clear_construct_damage() -> void:
	_construct_dmg.clear()


# ---------------------------------------------------------------- ganchos

func on_construct_changed(_c: int) -> void:
	add_score("constructs", 2)


func on_construct_used(_c: int, _heavy: bool) -> void:
	if (hal.stats["constructs"] as Dictionary).size() >= hal.unlocked.size() and hal.unlocked.size() >= 3:
		say_line("all_constructs")


func on_enemy_down(e: Node, surrendered: bool) -> void:
	kills += 1
	var pts: int = int(e.get("points")) if e.get("points") != null else 100
	add_score("combat", pts + mini(combo, 20) * 10)
	if surrendered:
		_surrenders += 1
		add_score("objectives", 150)
		say_line("surrender")


func on_guard_blocked() -> void:
	say_line("guard")


func on_guard_broken() -> void:
	add_score("constructs", 80)
	say_line("guard_ok")


func on_barrier_bounce() -> void:
	say_line("barrier_bounce", false)


func on_barrier_broken(_b: Prop) -> void:
	add_score("constructs", 200)
	Sfx.play("explode", -2.0, 0.0, 1.2)


func on_generator_down(_g: Prop) -> void:
	field = Vector2(-1, -1)
	add_score("explore", 250)
	add_score("constructs", 120)
	say_line("generator")


func on_projectile_reflected() -> void:
	say_line("reflect")


func on_will_empty() -> void:
	if _will_line_t > 0.0:
		return
	_will_line_t = 12.0
	say_line("will_empty", false)


func on_hal_hurt() -> void:
	combo = 0


func on_hal_dead() -> void:
	deaths += 1
	say_line("dead", false)
	await get_tree().create_timer(1.8).timeout
	if not is_inside_tree():
		return
	Game.flash_fade(0.7)
	await get_tree().create_timer(0.3).timeout
	retry_phase()


## Reinicia la sección actual tras una derrota. Cada nivel la concreta.
func retry_phase() -> void:
	hud.clear_comms()
	hal.heal_full()
	end_guided()


var _cambiando: bool = false

## Cambio de escenario con fundido: `build` monta la fase nueva cuando la pantalla ya está
## en negro (con Game.flash_fade se vería el corte antes de cerrarse). No hace nada si la
## fase cambió por otro lado mientras se cerraba.
func cambio_con_fundido(build: Callable, cierra: float = 0.3, abre: float = 0.5) -> void:
	if _cambiando:
		return
	_cambiando = true
	lock_input(cierra + 0.1)
	var ph: String = phase
	var tw := create_tween()
	tw.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)   # en pausa, el negro taparía el menú
	Game.toma_telon(tw)
	tw.tween_property(Game._fade, "color:a", 1.0, cierra)
	tw.tween_callback(func() -> void:
		_cambiando = false
		if phase == ph:
			build.call())
	tw.tween_property(Game._fade, "color:a", 0.0, abre)


# ---------------------------------------------------------------- final

## Datos para la pantalla de resultados.
func results_info() -> Dictionary:
	return {"title": "MISIÓN COMPLETADA", "sub": "", "key": Game.mission, "replay": "res://scenes/Sim.tscn", "next": ""}


func finish() -> void:
	if finished:
		return
	finished = true
	Controls.set_enabled(false)
	Sfx.tema("cierre", 1.0)
	Sfx.play("win", -2.0, 0.0)
	var res := preload("res://scripts/results.gd").new()
	res.level = self
	add_child(res)


## Evaluación de 0 a 1 por categoría (la pantalla de resultados la convierte en rangos).
func evaluation() -> Dictionary:
	return {}


static func rank_of(v: float) -> String:
	if v >= 0.92:
		return "S"
	if v >= 0.75:
		return "A"
	if v >= 0.55:
		return "B"
	if v >= 0.35:
		return "C"
	return "D"


func total_score() -> int:
	var t: int = 0
	for k in score.keys():
		t += int(score[k])
	return t


# ---------------------------------------------------------------- cámara

## Encuadre de combate: sigue a Hal mirando hacia delante, abre el plano
## (zoom) para que quepan los enemigos cercanos y puede asomarse más allá del
## límite de la arena para que Hal nunca quede pegado al borde.
func _update_camera(delta: float) -> void:
	var vs: Vector2 = get_viewport_rect().size
	var target := Vector2.ZERO
	var want_zoom: float = 1.0
	if cine.active and cine.cam_override:
		target = cine.cam_target
		want_zoom = cine.cam_zoom
		cam.position.x = lerpf(cam.position.x, target.x, clampf(delta * cine.cam_speed, 0.0, 1.0))
	elif hal.guided:
		target.x = hal.guided_cam_x + 260.0
		target.y = 560.0 - (hal.alt - 330.0) * 0.55
		cam.position.x = target.x
	else:
		# en crucero la cámara se adelanta: se ve antes lo que viene
		var focus: float = hal.wx + hal.facing * (120.0 + 300.0 * hal.crucero)
		var lo: float = hal.wx
		var hi: float = hal.wx
		var n: int = 0
		for e in enemies:
			if not is_instance_valid(e) or e.dead:
				continue
			if absf(e.wx - hal.wx) < 1500.0:
				lo = minf(lo, e.wx)
				hi = maxf(hi, e.wx)
				n += 1
		if n > 0:
			var spread: float = hi - lo + 520.0
			want_zoom = clampf(vs.x / spread, 0.8, 1.0)
			focus = lerpf(focus, (lo + hi) * 0.5, 0.45)
		if hal.alt > 380.0:
			want_zoom = minf(want_zoom, 0.88)
		var half: float = vs.x * 0.5 / _cam_zoom
		var lo_c: float = bounds.x + half - CAM_MARGIN
		var hi_c: float = bounds.y - half + CAM_MARGIN
		if hi_c < lo_c:
			target.x = (bounds.x + bounds.y) * 0.5
		else:
			target.x = clampf(focus, lo_c, hi_c)
		target.y = 560.0 - maxf(0.0, hal.alt - 180.0) * 0.8
		if boss != null and is_instance_valid(boss) and boss.get("dead") != true:
			want_zoom = minf(want_zoom, 0.9)
			target.x = clampf((hal.wx + boss.wx) * 0.5, lo_c, maxf(lo_c, hi_c))
			target.y = minf(target.y, 470.0)
		cam.position.x = lerpf(cam.position.x, target.x, clampf(delta * 4.5, 0.0, 1.0))
	target.y = clampf(target.y, 40.0, 640.0)
	# en cinemáticas, un plano lento (velocidad < 2,5) también acerca o aleja
	# despacio: retroceso suave de cámara, p. ej. en el juramento
	var zoom_rate: float = 2.5
	var y_rate: float = 4.0
	if cine.active and cine.cam_override and cine.cam_speed < 2.5:
		zoom_rate = cine.cam_speed
		y_rate = cine.cam_speed * 1.6
	_cam_y = lerpf(_cam_y, target.y, clampf(delta * y_rate, 0.0, 1.0))
	_cam_zoom = lerpf(_cam_zoom, want_zoom, clampf(delta * zoom_rate, 0.0, 1.0))
	cam.zoom = Vector2(_cam_zoom, _cam_zoom)
	cam.position.y = _cam_y
	_shake = maxf(0.0, _shake - delta * 40.0)
	cam.offset = Vector2(randf_range(-_shake, _shake), randf_range(-_shake, _shake)) if _shake > 0.5 else Vector2.ZERO
