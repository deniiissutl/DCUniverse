extends Node2D
## PRUEBA TÉCNICA — Centro de entrenamiento de Oa (2007).
## Kilowog somete a Hal a una simulación completa: combate contra varios
## enemigos a la vez, guardias blindadas, barrera, foso con campo inhibidor,
## combate aéreo, circuito de vuelo guiado y un Coloso de máquina pesada.
## Game.mission: "sim" (todo), "vuelo" (solo el circuito), "coloso" (jefe).

const FLOOR_Y := Actor.FLOOR_Y
const DEPTH := Actor.DEPTH

var hal: Hal
var world: Node2D
var cam: Camera2D
var hud: Node
var pause_menu: CanvasLayer
var bounds := Vector2(0, 1900)
var phase: String = ""
var phase_t: float = 0.0
var enemies: Array = []
var targets: Array = []          # objetos golpeables además de los enemigos
var projectiles: Array = []
var platforms: Array = []
var tokens: Array = []
var pits: Array = []             # [x0, x1]
var field := Vector2(-1, -1)     # campo inhibidor activo [x0, x1]
var waves: Array = []
var wave_i: int = 0
var guided_speed: float = 900.0
var boss: Coloso = null
var barrier: Prop = null
var finished: bool = false
var _shake: float = 0.0
var _hitstop: bool = false
var _input_lock: float = 0.0
var _cam_y: float = 560.0
var _lines_said: Dictionary = {}
var _will_line_t: float = 0.0
var _guided_events: Array = []
var _guided_i: int = 0
var _surrenders: int = 0
var _construct_dmg: Dictionary = {}   # construcción -> daño reciente (para el Coloso)
var _floor: Node2D
var _bg: Array = []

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
	_build_background()
	_floor = Node2D.new()
	_floor.z_index = -50
	_floor.draw.connect(_draw_floor)
	add_child(_floor)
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
	world.add_child(hal)
	hud = preload("res://scripts/hud.gd").new()
	hud.level = self
	add_child(hud)
	pause_menu = preload("res://scripts/pause.gd").new()
	pause_menu.level = self
	add_child(pause_menu)
	Controls.set_enabled(true)
	match Game.mission:
		"vuelo":
			_start_phase("guided")
		"coloso":
			_start_phase("boss")
		_:
			_start_phase("intro")


func _exit_tree() -> void:
	Engine.time_scale = 1.0
	Controls.set_enabled(false)


func input_enabled() -> bool:
	return _input_lock <= 0.0 and not finished


# ---------------------------------------------------------------- fondo

func _build_background() -> void:
	var layers := [
		["res://assets/art/espacio.png", Vector2(0.04, 0.05), Vector2(-300, -560), Vector2(2048, 0), 1.25],
		["res://assets/art/planeta.png", Vector2(0.07, 0.07), Vector2(1250, -320), Vector2(0, 0), 0.6],
		["res://assets/art/oa_lejos.png", Vector2(0.18, 0.25), Vector2(0, 40), Vector2(2400, 0), 1.0],
		["res://assets/art/oa_cerca.png", Vector2(0.38, 0.45), Vector2(0, 230), Vector2(2400, 0), 1.0],
	]
	var idx: int = 0
	for L in layers:
		if Game.perf() >= 2 and idx == 1:
			idx += 1
			continue
		var p := Parallax2D.new()
		p.scroll_scale = L[1]
		p.scroll_offset = Vector2.ZERO
		if (L[3] as Vector2).x > 0.0:
			p.repeat_size = Vector2((L[3] as Vector2).x * float(L[4]), 0)
			p.repeat_times = 3
		p.z_index = -100 + idx
		var s := Sprite2D.new()
		s.texture = load(L[0])
		s.centered = false
		s.position = L[2]
		s.scale = Vector2(L[4], L[4])
		p.add_child(s)
		add_child(p)
		_bg.append(p)
		idx += 1


func _draw_floor() -> void:
	if phase == "guided" or phase == "guided_end":
		return
	var vr: Rect2 = _visible_rect()
	var x0: float = vr.position.x - 100.0
	var x1: float = vr.end.x + 100.0
	var back: float = FLOOR_Y - 18.0
	var front: float = FLOOR_Y + DEPTH + 70.0
	# abismo bajo la plataforma
	_floor.draw_rect(Rect2(x0, front, x1 - x0, 700), Color(0.0, 0.03, 0.02, 1.0))
	var g: Texture2D = RigBase.sprite("res://assets/art/glow.png")
	# losa de la plataforma (se corta en los fosos)
	var segs: Array = [[x0, x1]]
	for p in pits:
		var nsegs: Array = []
		for s in segs:
			if p[1] <= s[0] or p[0] >= s[1]:
				nsegs.append(s)
			else:
				if p[0] > s[0]:
					nsegs.append([s[0], p[0]])
				if p[1] < s[1]:
					nsegs.append([p[1], s[1]])
		segs = nsegs
	for s in segs:
		var a: float = s[0]
		var b: float = s[1]
		_floor.draw_rect(Rect2(a, back, b - a, front - back), Color(0.02, 0.09, 0.06))
		# franjas de profundidad
		for i in 7:
			var y: float = back + (front - back) * (float(i) / 6.0)
			_floor.draw_line(Vector2(a, y), Vector2(b, y), Color(0.2, 0.9, 0.5, 0.06 + i * 0.012), 2.0)
		# rejilla en perspectiva
		var step: float = 160.0
		var cx: float = cam.get_screen_center_position().x
		var start: float = floor(a / step) * step
		var x: float = start
		while x <= b:
			var dx: float = (x - cx) * 0.22
			var xa: float = clampf(x, a, b)
			var xb: float = clampf(x + dx, a, b)
			_floor.draw_line(Vector2(xa, back), Vector2(xb, front), Color(0.25, 1.0, 0.55, 0.09), 2.0)
			x += step
		# borde frontal luminoso y canto
		_floor.draw_rect(Rect2(a, front, b - a, 26), Color(0.05, 0.22, 0.13))
		_floor.draw_line(Vector2(a, front), Vector2(b, front), Color(0.45, 1.0, 0.65, 0.9), 4.0)
		_floor.draw_line(Vector2(a, back), Vector2(b, back), Color(0.45, 1.0, 0.65, 0.5), 3.0)
		# balizas del borde trasero
		var bx: float = ceil(a / 240.0) * 240.0
		while bx < b:
			_floor.draw_rect(Rect2(bx - 6, back - 34, 12, 34), Color(0.05, 0.16, 0.1))
			_floor.draw_circle(Vector2(bx, back - 38), 6.0, Color(0.5, 1.0, 0.7, 0.9))
			bx += 240.0
	# fosos: vacío con brillo inferior
	for p in pits:
		if p[1] < x0 or p[0] > x1:
			continue
		var r := Rect2(p[0], back, p[1] - p[0], front - back + 26.0)
		_floor.draw_rect(r, Color(0.0, 0.02, 0.015))
		if g != null:
			_floor.draw_texture_rect(g, Rect2(r.position + Vector2(0, r.size.y * 0.3), Vector2(r.size.x, r.size.y)), false, Color(0.2, 1.0, 0.5, 0.15))
	# campo inhibidor: cortina amarillenta vertical
	if field.x >= 0.0:
		var t: float = Time.get_ticks_msec() / 1000.0
		for i in 26:
			var fx: float = lerpf(field.x, field.y, float(i) / 25.0)
			var a2: float = 0.05 + 0.04 * sin(t * 3.0 + i)
			_floor.draw_line(Vector2(fx, front), Vector2(fx, FLOOR_Y - 900.0), Color(1.0, 0.9, 0.3, a2), 6.0)
		_floor.draw_line(Vector2(field.x, front), Vector2(field.x, FLOOR_Y - 900.0), Color(1.0, 0.9, 0.3, 0.35), 3.0)
		_floor.draw_line(Vector2(field.y, front), Vector2(field.y, FLOOR_Y - 900.0), Color(1.0, 0.9, 0.3, 0.35), 3.0)


func _visible_rect() -> Rect2:
	var sz: Vector2 = get_viewport_rect().size / cam.zoom
	var c: Vector2 = cam.get_screen_center_position()
	return Rect2(c - sz * 0.5, sz)


# ---------------------------------------------------------------- fases

func _start_phase(p: String) -> void:
	phase = p
	phase_t = 0.0
	_clear_enemies()
	waves = []
	wave_i = 0
	match p:
		"intro":
			bounds = Vector2(0, 1900)
			hal.wx = 300.0
			hal.wz = 150.0
			hal.alt = 0.0
			hud.objective = "Supera la simulación de Kilowog"
			_add_crystal(1250.0, 60.0, 560.0)
			say("KILOWOG", "Bienvenido al centro de entrenamiento, poozer. Aquí no hay atajos.", 4.0)
			say("KILOWOG", "El anillo responde a tu voluntad. Si dudas, se apaga.", 3.6)
			hud.hint("move")
			waves = [[["infantry", 1500, 70], ["infantry", 1600, 200], ["infantry", 1100, 40]],
				[["infantry", 1550, 80], ["heavy", 1650, 160], ["infantry", 200, 220]]]
			_input_lock = 0.6
		"barrier":
			bounds = Vector2(0, 2300)
			hud.objective = "Abre paso a través de la barrera"
			var b := _add_prop("barrier", 2040.0, 130.0, 0.0)
			b.hp = 50.0
			barrier = b
			pits = [Vector2(2320, 2900)]
			field = Vector2(2160, 3000)
			var gen := _add_prop("generator", 3120.0, 60.0, 0.0)
			gen.hp = 40.0
			_add_crystal(2610.0, 230.0, 40.0)
			say("KILOWOG", "Esa barrera no cede a puñetazos. Piensa en grande.", 3.6)
			hud.hint("heavy")
		"arena_b":
			bounds = Vector2(3000, 4950)
			field = Vector2(-1, -1)
			hud.objective = "Neutraliza el escuadrón mixto"
			_add_crystal(4700.0, 10.0, 480.0)
			say("KILOWOG", "Drones en el aire. Una espada corta más rápido que un puño.", 3.6)
			waves = [[["drone", 4500, 100, 380], ["drone", 4700, 200, 300], ["infantry", 4600, 60], ["infantry", 3200, 220]],
				[["heavy", 4600, 130], ["infantry", 4700, 40], ["infantry", 3100, 200], ["drone", 4400, 150, 420]]]
			if Game.diff() >= 2:
				(waves[1] as Array).append(["drone", 3300, 60, 360])
			if Game.diff() >= 3:
				(waves[1] as Array).append(["heavy", 3150, 120])
		"guided":
			_setup_guided()
		"boss":
			pits = []
			field = Vector2(-1, -1)
			hal.guided = false
			bounds = Vector2(10000, 12600)
			hal.wx = 10350.0
			hal.wz = 140.0
			hal.alt = 380.0
			hal.valt = 0.0
			hal.max_alt = 700.0
			hud.objective = "Derrota al Coloso de entrenamiento"
			cam.position.x = 10350.0 + 600.0
			boss = Coloso.new()
			boss.level = self
			boss.wx = 12000.0
			boss.wz = 130.0
			world.add_child(boss)
			for prt in boss.parts():
				targets.append(prt)
			hud.boss = boss
			Sfx.music("musica_jefe")
			say("KILOWOG", "Última prueba: una máquina pesada de antimateria, sacada de los archivos del Cuerpo.", 4.2)
			say("KILOWOG", "Reactor en el lomo, núcleo en el pecho. Rómpelos y caerá.", 3.6)
			_input_lock = 0.5
	if p in ["intro", "barrier", "arena_b"]:
		Sfx.music("musica_combate")
	_floor.queue_redraw()


func _advance() -> void:
	match phase:
		"intro":
			_start_phase("barrier")
		"barrier":
			_start_phase("arena_b")
		"arena_b":
			_start_phase("guided")
		"guided":
			if Game.mission == "vuelo":
				_finish()
			else:
				Game.flash_fade(0.8)
				_start_phase("boss")
		"boss":
			_finish()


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
	match phase:
		"intro", "arena_b":
			_run_waves()
		"barrier":
			if hal.wx > 3020.0 and bounds.y > 3000.0:
				_advance()
		"guided":
			_run_guided(delta)
	# campo inhibidor
	hal.flight_disabled = field.x >= 0.0 and hal.wx > field.x and hal.wx < field.y
	_update_crystals()
	_update_camera(delta)
	_floor.queue_redraw()


func _run_waves() -> void:
	if enemies.size() > 0:
		return
	if wave_i < waves.size():
		if phase_t < 1.2 and wave_i == 0:
			return
		_spawn_wave(waves[wave_i])
		wave_i += 1
		if phase == "intro" and wave_i == 2:
			say("KILOWOG", "Ahora uno blindado. Su escudo no cede a golpes rápidos: rómpelo con algo pesado.", 4.0)
			hud.hint("switch")
		return
	# oleadas terminadas
	if phase == "intro":
		say("KILOWOG", "No está mal, para ser un humano.", 2.6)
	elif phase == "arena_b":
		say("KILOWOG", "¡Arriba, Jordan! ¡Al circuito de vuelo!", 3.0)
	add_score("objectives", 300)
	_advance()


func _spawn_wave(w: Array) -> void:
	for e in w:
		var k: String = e[0]
		var en: Enemy
		if k == "drone":
			var d := Drone.new()
			d.kind = "drone"
			d.alt = float(e[3]) if e.size() > 3 else 320.0
			en = d
		else:
			en = Enemy.new()
			en.kind = k
		en.level = self
		en.wx = float(e[1])
		en.wz = float(e[2])
		world.add_child(en)
		enemies.append(en)
		burst("ring", en.wx, en.wz, 0.0, Color(1.0, 0.85, 0.3), 0.6)
	Sfx.play("construct", -10.0, 0.0, 0.6)


func _clear_enemies() -> void:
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
	targets = targets.filter(func(t): return is_instance_valid(t) if t is Object and not (t is RefCounted) else true)


# ---------------------------------------------------------------- vuelo guiado

func _setup_guided() -> void:
	pits = []
	field = Vector2(-1, -1)
	hal.guided = true
	hal.state = "free"
	hal.shielding = false
	hal.guided_cam_x = 6000.0
	hal.wx = 6000.0 - 450.0
	hal.alt = 380.0
	hal.vx = 0.0
	bounds = Vector2(-INF, INF)
	cam.position = Vector2(6200.0, 400.0)
	hud.objective = "Circuito de vuelo: atraviesa los anillos"
	hud.hint("guided")
	Sfx.music("musica_combate")
	say("KILOWOG", "¡Circuito de vuelo! Cruza los anillos y no pierdas el ritmo.", 3.6)
	_guided_events = []
	var ev := func(t: float, f: Callable) -> void: _guided_events.append([t, f])
	for i in 6:
		var a: float = 300.0 + sin(i * 0.9) * 220.0
		ev.call(1.5 + i * 1.3, func() -> void: _spawn_ring(a))
	ev.call(9.5, func() -> void: _spawn_formation("persecucion", 4))
	ev.call(10.0, func() -> void: say("KILOWOG", "¡Interceptores! Dispara con el cañón.", 2.6))
	for i in 5:
		var a2: float = 450.0 + cos(i * 1.1) * 260.0
		ev.call(17.0 + i * 1.2, func() -> void: _spawn_ring(a2))
		ev.call(17.6 + i * 1.2, func() -> void: _spawn_mine(a2 + (180.0 if i % 2 == 0 else -180.0)))
	ev.call(24.5, func() -> void: _spawn_formation("cerco", 6))
	ev.call(25.0, func() -> void: say("KILOWOG", "Te cierran por arriba y por abajo. ¡Muévete!", 2.6))
	ev.call(32.5, func() -> void: _spawn_formation("dispersion", 5))
	for i in 6:
		var a3: float = 200.0 + float(i % 3) * 230.0
		ev.call(38.5 + i * 1.0, func() -> void: _spawn_ring(a3))
		ev.call(38.9 + i * 1.0, func() -> void: _spawn_mine(760.0 - a3 + 60.0))
	ev.call(45.5, func() -> void: _spawn_formation("concentracion", 6))
	ev.call(55.0, func() -> void: say("KILOWOG", "Circuito completado. Aterriza en la plataforma.", 2.6))
	ev.call(57.5, func() -> void: _advance())
	_guided_i = 0


func _run_guided(_delta: float) -> void:
	while _guided_i < _guided_events.size() and phase_t >= float(_guided_events[_guided_i][0]):
		(_guided_events[_guided_i][1] as Callable).call()
		_guided_i += 1
	# anillos y minas
	for t in world.get_children():
		if t is Prop:
			var pr: Prop = t
			if pr.kind == "ring" and not pr.taken and not pr.missed:
				if hal.wx >= pr.wx:
					if absf(hal.alt + 90.0 - pr.alt) < 120.0:
						pr.taken = true
						pr.set_meta("tt", pr.t)
						rings_taken += 1
						add_score("flight", 150)
						Sfx.play("ring", -4.0)
					else:
						pr.missed = true
				elif pr.wx < hal.guided_cam_x - 1400.0:
					pr.queue_free()
			elif pr.kind == "mine" and not pr.dead:
				if absf(hal.wx - pr.wx) < 70.0 and absf(hal.alt + 90.0 - pr.alt) < 80.0:
					pr.dead = true
					burst("boom", pr.wx, pr.wz, pr.alt, Color(1.0, 0.75, 0.3), 0.8)
					Sfx.play("explode", -6.0)
					hal.hurt({"dmg": 10.0, "dir": -1})
				elif pr.wx < hal.guided_cam_x - 1400.0:
					pr.queue_free()


func _spawn_ring(a: float) -> void:
	var r := _add_prop("ring", hal.guided_cam_x + 1500.0, 130.0, clampf(a, 140.0, 700.0))
	r.z_index = 0
	rings_total += 1


func _spawn_mine(a: float) -> void:
	var m := _add_prop("mine", hal.guided_cam_x + 1500.0, 130.0, clampf(a, 120.0, 740.0))
	m.hp = 8.0
	targets.append(m)


func _spawn_formation(pattern: String, n: int) -> void:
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


# ---------------------------------------------------------------- utilidades

func _add_prop(kind: String, x: float, z: float, a: float) -> Prop:
	var p := Prop.new()
	p.kind = kind
	p.level = self
	p.wx = x
	p.wz = z
	p.alt = a
	world.add_child(p)
	if kind in ["barrier", "generator"]:
		targets.append(p)
	return p


func _add_crystal(x: float, z: float, a: float) -> void:
	var c := _add_prop("crystal", x, z, a)
	c.z_index = 0
	crystals_total += 1


func _update_crystals() -> void:
	for t in world.get_children():
		if t is Prop and (t as Prop).kind == "crystal" and not (t as Prop).taken:
			var c: Prop = t
			if Actor.overlap(c.box(), hal.box()):
				c.taken = true
				crystals_taken += 1
				add_score("explore", 400)
				burst("text", c.wx, c.wz, c.alt + 80.0, Color(0.7, 1.0, 0.8), 1.0, "CRISTAL %d/%d" % [crystals_taken, crystals_total])
				burst("ring", c.wx, c.wz, c.alt, Color(0.6, 1.0, 0.75), 0.6)
				Sfx.play("ring", -2.0, 0.0, 0.8)
				c.queue_free()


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


func say(who: String, text: String, dur: float = 3.0) -> void:
	hud.say(who, text, dur)


func say_once(key: String, who: String, text: String, dur: float = 3.0) -> void:
	if _lines_said.has(key):
		return
	_lines_said[key] = true
	say(who, text, dur)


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
	b.alt = a.alt + (300.0 if e is Coloso else 230.0)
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


## La barrera viva es un muro: Hal no puede cruzarla (ni volando).
func clamp_walls(x: float) -> float:
	if barrier != null and is_instance_valid(barrier) and not barrier.dead:
		return minf(x, barrier.wx - 48.0)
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
	# como mucho 3 plataformas a la vez: la más antigua se disuelve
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
		say_once("plat", "KILOWOG", "¡Eso es! Constrúyete el camino.", 2.4)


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
		# derribar misiles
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
		if Actor.overlap(pb, hal.box()):
			if hal.shielding:
				# el escudo devuelve el disparo
				p.team = 0
				p.construct_id = 2
				p.vel = Vector3(-p.vel.x * 1.3, -p.vel.y, -p.vel.z * 0.5)
				p.homing = 0.0
				p.t = 0.0
				hal.block_t = hal._time
				hal.stats["blocks"] += 1
				Sfx.play("block", -3.0, 0.1, 1.2)
				burst("guard", p.wx, p.wz, p.alt, Color(0.6, 1.0, 0.7), 0.7)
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
		if t is Prop and (t as Prop).kind == "barrier":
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


# ---------------------------------------------------------------- avisos

func on_construct_changed(_c: int) -> void:
	add_score("constructs", 2)


func on_construct_used(c: int, heavy: bool) -> void:
	var used: Dictionary = hal.stats["constructs"]
	if used.size() == 6:
		say_once("all6", "KILOWOG", "Las seis construcciones. Ya empiezas a pensar como un Linterna.", 3.2)
	if c == 4 and not heavy and not is_pit(hal.wx, hal.wz) and phase == "barrier":
		pass


func on_enemy_down(e: Node, surrendered: bool) -> void:
	kills += 1
	var pts: int = int(e.get("points")) if e.get("points") != null else 100
	add_score("combat", pts + mini(combo, 20) * 10)
	if surrendered:
		_surrenders += 1
		add_score("objectives", 150)
		say_once("surr", "KILOWOG", "Se rinde. Un buen Linterna sabe cuándo dejar de golpear.", 3.0)


func on_guard_blocked() -> void:
	say_once("guard", "KILOWOG", "¡Rebota! Rompe la guardia con el MARTILLO o ataca desde arriba.", 3.4)


func on_guard_broken() -> void:
	add_score("constructs", 80)
	say_once("guardok", "KILOWOG", "¡Así se hace!", 1.8)


func on_barrier_bounce() -> void:
	say("KILOWOG", "Puñetazos no. Golpe PESADO con el puño: un martillo.", 3.0)


func on_barrier_broken(_b: Prop) -> void:
	bounds = Vector2(0, 3250)
	add_score("constructs", 200)
	Sfx.play("explode", -2.0, 0.0, 1.2)
	say("HAL", "Pensar en grande. Entendido.", 2.2)
	say("KILOWOG", "Campo inhibidor: aquí no se vuela. Constrúyete un camino... o apaga ese generador.", 4.4)
	hud.hint("platform")


func on_generator_down(_g: Prop) -> void:
	field = Vector2(-1, -1)
	add_score("explore", 250)
	add_score("constructs", 120)
	say("KILOWOG", "Generador fuera. Ingenioso, poozer.", 2.6)


func on_will_empty() -> void:
	if _will_line_t > 0.0:
		return
	_will_line_t = 12.0
	say("KILOWOG", "Sin voluntad no hay construcción. ¡Concéntrate!", 2.6)


func on_hal_hurt() -> void:
	combo = 0


func on_hal_dead() -> void:
	deaths += 1
	say("KILOWOG", "¡Arriba, poozer! Otra vez.", 2.4)
	await get_tree().create_timer(1.8).timeout
	if not is_inside_tree():
		return
	Game.flash_fade(0.7)
	await get_tree().create_timer(0.3).timeout
	retry_phase()


func retry_phase() -> void:
	hal.heal_full()
	hal.guided = false
	hal.rig.root_rot = 0.0
	var p: String = phase
	if p == "boss" and boss != null and is_instance_valid(boss):
		boss.queue_free()
		for prt in boss.parts():
			targets.erase(prt)
		boss = null
		hud.boss = null
	if p == "barrier":
		# la barrera y el generador conservan su estado; Hal vuelve al inicio del tramo
		hal.wx = 1900.0 if bounds.y < 3000.0 else 2200.0
		if bounds.y < 3000.0:
			hal.wx = 1800.0
		hal.wz = 140.0
		hal.alt = 0.0
		_clear_enemies()
		return
	for c in world.get_children():
		if c is Prop and (c as Prop).kind in ["ring", "mine"]:
			c.queue_free()
	if p == "guided":
		rings_total -= rings_taken
		rings_taken = 0
		rings_total = 0
	if p == "intro":
		hal.wx = 300.0
	elif p == "arena_b":
		hal.wx = 3150.0
		hal.alt = 0.0
	_start_phase(p)


func on_boss_component(id: String) -> void:
	add_score("objectives", 400)
	if id == "reactor":
		say("KILOWOG", "¡Reactor fuera! Ya no puede pisotear.", 2.6)
	else:
		say("KILOWOG", "¡Núcleo apagado! Se acabó el rayo.", 2.6)
	if boss.components_down() >= 2:
		say("KILOWOG", "¡Está al descubierto! ¡Acaba con él!", 2.6)


func on_boss_adapted(c: int) -> void:
	hud.flash_adapt(c)
	say("KILOWOG", "¡Está analizando tu %s! Cambia de construcción... y busca la rejilla del lomo." % Hal.CONSTRUCTS[c], 3.8)


func on_boss_overload() -> void:
	say("KILOWOG", "¡Se ha sobrecargado! ¡Ahora!", 2.0)
	_construct_dmg.clear()


func on_boss_defeated() -> void:
	add_score("objectives", 1500)
	_input_lock = 99.0
	say("KILOWOG", "Simulación superada. Puede que al final sirvas para algo, Jordan.", 4.0)
	await get_tree().create_timer(3.6).timeout
	if is_inside_tree():
		_advance()


# ---------------------------------------------------------------- final

func _finish() -> void:
	if finished:
		return
	finished = true
	Controls.set_enabled(false)
	Sfx.music("musica_menu")
	Sfx.play("win", -2.0, 0.0)
	var res := preload("res://scripts/results.gd").new()
	res.level = self
	add_child(res)


## Rango de 0 (D) a 4 (S) por categoría.
func evaluation() -> Dictionary:
	var st: Dictionary = hal.stats
	var used: int = (st["constructs"] as Dictionary).size()
	var e := {}
	var sim: bool = Game.mission == "sim"
	# combate: aciertos, combo y daño recibido
	var c_score: float = float(score["combat"]) / (3500.0 if sim else 1500.0) - float(st["dmg_taken"]) / 400.0
	e["Combate"] = c_score
	e["Construcciones"] = (float(used) / 6.0) * 0.7 + float(score["constructs"]) / 3000.0 if sim else float(used) / 4.0
	e["Exploración"] = float(crystals_taken) / maxf(1.0, crystals_total) if crystals_total > 0 else 0.6
	e["Vuelo"] = float(rings_taken) / maxf(1.0, rings_total) if rings_total > 0 else clampf(float(st["air_time"]) / 40.0, 0.0, 1.0)
	e["Objetivos"] = clampf(1.0 - deaths * 0.2 - float(st["falls"]) * 0.05, 0.0, 1.0) * (1.0 if time_total < 900.0 else 0.8)
	return e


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

func _update_camera(delta: float) -> void:
	var vs: Vector2 = get_viewport_rect().size
	var target := Vector2.ZERO
	if hal.guided:
		target.x = hal.guided_cam_x + 260.0
		target.y = 560.0 - (hal.alt - 330.0) * 0.55
		cam.position.x = target.x
	else:
		var half: float = vs.x * 0.5
		target.x = clampf(hal.wx + hal.facing * 120.0, bounds.x + half, maxf(bounds.x + half, bounds.y - half))
		target.y = 560.0 - maxf(0.0, hal.alt - 180.0) * 0.8
		if boss != null and is_instance_valid(boss):
			target.x = clampf((hal.wx + boss.wx) * 0.5, bounds.x + half, bounds.y - half)
			target.y = minf(target.y, 470.0)
		cam.position.x = lerpf(cam.position.x, target.x, clampf(delta * 5.0, 0.0, 1.0))
	target.y = clampf(target.y, 60.0, 600.0)
	_cam_y = lerpf(_cam_y, target.y, clampf(delta * 4.0, 0.0, 1.0))
	cam.position.y = _cam_y
	_shake = maxf(0.0, _shake - delta * 40.0)
	cam.offset = Vector2(randf_range(-_shake, _shake), randf_range(-_shake, _shake)) if _shake > 0.5 else Vector2.ZERO
