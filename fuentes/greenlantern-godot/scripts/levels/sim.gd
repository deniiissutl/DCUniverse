extends LevelBase
## PRUEBA TÉCNICA — Centro de entrenamiento de Oa (2007).
## Kilowog somete a Hal a una simulación completa: combate contra varios
## enemigos a la vez, guardias blindadas, barrera, foso con campo inhibidor,
## combate aéreo, circuito de vuelo guiado y un Coloso de máquina pesada.
## Game.mission: "sim" (todo), "vuelo" (solo el circuito), "coloso" (jefe).

var barrier: Prop = null


func _bg_layers() -> Array:
	return [
		# espacio: 2048x1152 a escala 1.9 cubre de y=-900 a y=1290 (pantalla entera
		# también con la cámara alejada; antes quedaba una franja vacía abajo)
		["res://assets/art/espacio.png", Vector2(0.04, 0.05), Vector2(-400, -900), Vector2(2048, 0), 1.9],
		["res://assets/art/planeta.png", Vector2(0.07, 0.07), Vector2(1250, -320), Vector2(0, 0), 0.6, true],
		["res://assets/art/oa_lejos.png", Vector2(0.18, 0.25), Vector2(0, 40), Vector2(2400, 0), 1.0],
		["res://assets/art/oa_cerca.png", Vector2(0.38, 0.45), Vector2(0, 230), Vector2(2400, 0), 1.0],
	]


func _configure_hal(h: Hal) -> void:
	h.unlock_all()


func _setup() -> void:
	lines = {
		"guard": ["KILOWOG", "¡Rebota! Rompe la guardia con el MARTILLO o ataca desde arriba.", 3.4],
		"guard_ok": ["KILOWOG", "¡Así se hace!", 1.8],
		"barrier_bounce": ["KILOWOG", "Puñetazos no. Golpe PESADO con el puño: un martillo.", 3.0],
		"generator": ["KILOWOG", "Generador fuera. Ingenioso, poozer.", 2.6],
		"will_empty": ["KILOWOG", "Sin voluntad no hay construcción. ¡Concéntrate!", 2.6],
		"dead": ["KILOWOG", "¡Arriba, poozer! Otra vez.", 2.4],
		"surrender": ["KILOWOG", "Se rinde. Un buen Linterna sabe cuándo dejar de golpear.", 3.0],
		"all_constructs": ["KILOWOG", "Las seis construcciones. Ya empiezas a pensar como un Linterna.", 3.2],
		"platform_ok": ["KILOWOG", "¡Eso es! Constrúyete el camino.", 2.4],
	}
	match Game.mission:
		"vuelo":
			_start_phase("guided")
		"coloso":
			_start_phase("boss")
		_:
			_start_phase("intro")


func results_info() -> Dictionary:
	var title: String = {"sim": "SIMULACIÓN SUPERADA", "vuelo": "CIRCUITO COMPLETADO", "coloso": "COLOSO DERROTADO"}.get(Game.mission, "MISIÓN COMPLETADA")
	return {"title": title, "sub": "Centro de entrenamiento de Oa", "key": Game.mission, "replay": "res://scenes/Sim.tscn", "next": ""}


# ---------------------------------------------------------------- fases

func _start_phase(p: String) -> void:
	phase = p
	phase_t = 0.0
	clear_enemies()
	waves = []
	wave_i = 0
	match p:
		"intro":
			bounds = Vector2(0, 2300)
			hal.wx = 300.0
			hal.wz = 150.0
			hal.alt = 0.0
			hud.objective = "Supera la simulación de Kilowog"
			add_crystal(1250.0, 60.0, 560.0)
			say("KILOWOG", "Bienvenido al centro de entrenamiento, poozer. Aquí no hay atajos.", 4.0)
			say("KILOWOG", "El anillo responde a tu voluntad. Si dudas, se apaga.", 3.6)
			hud.hint("move")
			waves = [[["infantry", 1500, 70], ["infantry", 1600, 200], ["infantry", 1100, 40]],
				[["infantry", 1550, 80], ["heavy", 1650, 160], ["infantry", 200, 220]]]
			lock_input(0.6)
		"barrier":
			bounds = Vector2(0, 2300)
			hud.objective = "Abre paso a través de la barrera"
			var b := add_prop("barrier", 2040.0, 130.0, 0.0)
			b.hp = 50.0
			barrier = b
			pits = [Vector2(2320, 2900)]
			field = Vector2(2160, 3000)
			var gen := add_prop("generator", 3120.0, 60.0, 0.0)
			gen.hp = 40.0
			add_crystal(2610.0, 230.0, 40.0)
			say("KILOWOG", "Esa barrera no cede a puñetazos. Piensa en grande.", 3.6)
			hud.hint("heavy")
		"arena_b":
			bounds = Vector2(2900, 5200)
			field = Vector2(-1, -1)
			hud.objective = "Neutraliza el escuadrón mixto"
			add_crystal(4700.0, 10.0, 480.0)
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
			end_guided()
			bounds = Vector2(10000, 12800)
			hal.wx = 10350.0
			hal.wz = 140.0
			hal.alt = 380.0
			hal.valt = 0.0
			hal.max_alt = 700.0
			hud.objective = "Derrota al Coloso de entrenamiento"
			cam.position.x = 10350.0 + 600.0
			var c := Coloso.new()
			c.level = self
			c.wx = 12000.0
			c.wz = 130.0
			world.add_child(c)
			boss = c
			for prt in c.parts():
				targets.append(prt)
			hud.boss = c
			Sfx.music("musica_jefe")
			say("KILOWOG", "Última prueba: una máquina pesada de antimateria, sacada de los archivos del Cuerpo.", 4.2)
			say("KILOWOG", "Reactor en el lomo, núcleo en el pecho. Rómpelos y caerá.", 3.6)
			lock_input(0.5)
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
				finish()
			else:
				Game.flash_fade(0.8)
				_start_phase("boss")
		"boss":
			finish()


func _phase_process(_delta: float) -> void:
	match phase:
		"intro", "arena_b":
			if run_waves():
				if phase == "intro":
					say("KILOWOG", "No está mal, para ser un humano.", 2.6)
				else:
					say("KILOWOG", "¡Arriba, Jordan! ¡Al circuito de vuelo!", 3.0)
				add_score("objectives", 300)
				_advance()
		"barrier":
			if hal.wx > 3020.0 and bounds.y > 3000.0:
				_advance()
		"guided":
			run_guided()


func _on_wave_spawned(n: int) -> void:
	if phase == "intro" and n == 2:
		say("KILOWOG", "Ahora uno blindado. Su escudo no cede a golpes rápidos: rómpelo con algo pesado.", 4.0)
		hud.hint("switch")


# ---------------------------------------------------------------- vuelo guiado

func _setup_guided() -> void:
	var events: Array = []
	var ev := func(t: float, f: Callable) -> void: events.append([t, f])
	for i in 6:
		var a: float = 300.0 + sin(i * 0.9) * 220.0
		ev.call(1.5 + i * 1.3, spawn_ring.bind(a))
	ev.call(9.5, func() -> void: spawn_formation("persecucion", 4))
	ev.call(10.0, func() -> void: say("KILOWOG", "¡Interceptores! Dispara con el cañón.", 2.6))
	for i in 5:
		var a2: float = 450.0 + cos(i * 1.1) * 260.0
		ev.call(17.0 + i * 1.2, spawn_ring.bind(a2))
		ev.call(17.6 + i * 1.2, func() -> void: spawn_mine(a2 + (180.0 if i % 2 == 0 else -180.0)))
	ev.call(24.5, func() -> void: spawn_formation("cerco", 6))
	ev.call(25.0, func() -> void: say("KILOWOG", "Te cierran por arriba y por abajo. ¡Muévete!", 2.6))
	ev.call(32.5, func() -> void: spawn_formation("dispersion", 5))
	for i in 6:
		var a3: float = 200.0 + float(i % 3) * 230.0
		ev.call(38.5 + i * 1.0, spawn_ring.bind(a3))
		ev.call(38.9 + i * 1.0, func() -> void: spawn_mine(760.0 - a3 + 60.0))
	ev.call(45.5, func() -> void: spawn_formation("concentracion", 6))
	ev.call(55.0, func() -> void: say("KILOWOG", "Circuito completado. Aterriza en la plataforma.", 2.6))
	ev.call(57.5, func() -> void: _advance())
	begin_guided(6000.0, events)
	hud.objective = "Circuito de vuelo: atraviesa los anillos"
	hud.hint("guided")
	Sfx.music("musica_combate")
	say("KILOWOG", "¡Circuito de vuelo! Cruza los anillos y no pierdas el ritmo.", 3.6)


## Pruebas automáticas: salta directamente a una fase.
func debug_phase(p: String) -> void:
	_start_phase(p)
	if p == "barrier":
		hal.wx = 1800.0
	elif p == "arena_b":
		hal.wx = 3300.0


# ---------------------------------------------------------------- ganchos

func on_barrier_broken(b: Prop) -> void:
	super.on_barrier_broken(b)
	bounds = Vector2(0, 3250)
	say("HAL", "Pensar en grande. Entendido.", 2.2)
	say("KILOWOG", "Campo inhibidor: aquí no se vuela. Constrúyete un camino... o apaga ese generador.", 4.4)
	hud.hint("platform")


func retry_phase() -> void:
	super.retry_phase()
	var p: String = phase
	if p == "boss" and boss != null and is_instance_valid(boss):
		var c: Coloso = boss
		for prt in c.parts():
			targets.erase(prt)
		c.queue_free()
		boss = null
		hud.boss = null
	if p == "barrier":
		# la barrera y el generador conservan su estado; Hal vuelve al inicio del tramo
		hal.wx = 1800.0 if barrier != null and is_instance_valid(barrier) and not barrier.dead else 2200.0
		hal.wz = 140.0
		hal.alt = 0.0
		clear_enemies()
		return
	clear_guided_props()
	if p == "guided":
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
	if (boss as Coloso).components_down() >= 2:
		say("KILOWOG", "¡Está al descubierto! ¡Acaba con él!", 2.6)


func on_boss_adapted(c: int) -> void:
	hud.flash_adapt(c)
	say("KILOWOG", "¡Está analizando tu %s! Cambia de construcción... y busca la rejilla del lomo." % Hal.CONSTRUCTS[c], 3.8)


func on_boss_overload() -> void:
	say("KILOWOG", "¡Se ha sobrecargado! ¡Ahora!", 2.0)
	clear_construct_damage()


func on_boss_defeated() -> void:
	add_score("objectives", 1500)
	lock_input(99.0)
	say("KILOWOG", "Simulación superada. Puede que al final sirvas para algo, Jordan.", 4.0)
	await get_tree().create_timer(3.6).timeout
	if is_inside_tree():
		_advance()


# ---------------------------------------------------------------- evaluación

## Rango de 0 (D) a 1 (S) por categoría.
func evaluation() -> Dictionary:
	var st: Dictionary = hal.stats
	var used: int = (st["constructs"] as Dictionary).size()
	var e := {}
	var sim: bool = Game.mission == "sim"
	e["Combate"] = float(score["combat"]) / (3500.0 if sim else 1500.0) - float(st["dmg_taken"]) / 400.0
	e["Construcciones"] = (float(used) / 6.0) * 0.7 + float(score["constructs"]) / 3000.0 if sim else float(used) / 4.0
	e["Exploración"] = float(crystals_taken) / maxf(1.0, crystals_total) if crystals_total > 0 else 0.6
	e["Vuelo"] = float(rings_taken) / maxf(1.0, rings_total) if rings_total > 0 else clampf(float(st["air_time"]) / 40.0, 0.0, 1.0)
	e["Objetivos"] = clampf(1.0 - deaths * 0.2 - float(st["falls"]) * 0.05, 0.0, 1.0) * (1.0 if time_total < 900.0 else 0.8)
	return e
