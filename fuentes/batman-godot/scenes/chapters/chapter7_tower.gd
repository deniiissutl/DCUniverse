extends ChapterLevel
## CAPÍTULO 7 · ACTO 7B — LA TORRE DE MEZCLAS Y EL SABOTAJE QUÍMICO (23:52 HRS).
## Batman entra por la escotilla de mantenimiento. Edward Nygma lo recibe en las
## pantallas de la torre y lanza su «prueba intelectual definitiva»: el
## protocolo de sobrecarga.
##   1. La sala de bombas (base de la torre): mercenarios de guardia; sigilo
##      depredador o combate. Al caer el último, la compuerta de la torre se abre.
##   2. Sobrecarga: el manómetro sube hacia la línea roja. Batman trepa por las
##      plataformas sobre las cubas con la Batgarra y sigue las tuberías con la
##      Visión Detective: las que llevan presión a la chimenea brillan en ámbar
##      (cuatro), las de señuelo en acero (dos). Un Batarang bloquea cada
##      válvula; un señuelo dispara la presión. Si llega al límite crítico, la
##      torre vomita una nube de prueba y el tramo se reinicia.
##   3. Con las cuatro válvulas bloqueadas: subir a la salida de la pasarela central.
## Punto de control al empezar cada tramo.

const P := preload("res://scenes/chapters/chapter7_piezas.gd")
const GOLD := Color("#C9A24B")
const GREEN := Color("#00FF66")

const LEVEL_R := 4200.0
const CEIL_Y := -2300.0
const START_X := 220.0
const DOOR_X := 1820.0
const VAT_A := 1990.0
const VAT_B := 4180.0
const EXIT_X := 1800.0
const EXIT_Y := -2050.0
const CHIMNEY_X := 4150.0
## Subida a la salida: plataformas [x, y, ancho] y su anclaje [x, y]
const TIERS := [
	[2150.0, -420.0, 500.0, 2170.0], [3000.0, -700.0, 500.0, 3020.0], [3700.0, -1050.0, 420.0, 3720.0],
	[3050.0, -1400.0, 500.0, 3530.0], [2200.0, -1750.0, 600.0, 2780.0], [1700.0, -2050.0, 520.0, 2180.0],
]
## Válvulas: [x, y, real]
const VALVES := [
	[2900.0, -560.0, true], [2480.0, -640.0, false], [3990.0, -1240.0, true],
	[3820.0, -860.0, false], [3300.0, -1620.0, true], [2060.0, -1930.0, true],
]
## Escalera metálica de la plataforma 5 a la salida: pie, peldaños, huella y tabica
const STAIR_FOOT_X := 2600.0
const STAIR_STEPS := 3
const STAIR_RUN := 100.0
const STAIR_RISE := 75.0
const START_PRESSURE := 0.25
const RISE := 1.0 / 85.0          # por segundo, con las cuatro válvulas abiertas
const REAL_DROP := 0.08
const DECOY_SPIKE := 0.12

var stage: int = 0   # 0 intro · 1 sala de bombas · 2 sobrecarga · 3 salida · 4 fin
var guards: Array = []
var valves: Array = []
var vents: Array = []
var pool: P.ChemPool
var door: SolidBlock
var exit_point: StoryPoint
var exit_door: ExitDoor
var trace: P.DetTrace
var screen: P.BroadcastScreen
var gauge: P.PressureGauge
var pressure: float = START_PRESSURE
var _checkpoint := Vector2(START_X, 0)
var _safe_pos := Vector2(START_X, 0)
var _failing: bool = false
var _alarm: bool = false
var _pool_cd: float = 0.0
var _taunt_t: float = 10.0
var _taunt_i: int = 0
var _hinted: Dictionary = {}
var _alarm_t: float = 0.0

const TAUNTS := [
	"Tic, tac. ¿Sabes lo que tienen en común una tubería y un mentiroso? Que los dos acaban reventando.",
	"Cuatro de seis. La lógica es sencilla. La presión, no tanto.",
	"Sigue el flujo, detective. Siempre hay que seguir el flujo. Del dinero, del gas… de los secretos.",
	"¿Notas el calor? Es la ciudad conteniendo el aliento.",
]


func _ready() -> void:
	area_name = "ACE CHEMICALS · TORRE DE MEZCLAS"
	setup_base(-100.0, LEVEL_R, Color(0.5, 0.52, 0.56))
	build_storm_sky(Vector2(0.5, -0.5))
	var art := P.AceArt.new()
	art.mode = "tower"
	art.from_x = -400.0
	art.to_x = LEVEL_R + 400.0
	art.top_y = CEIL_Y - 200.0
	world.add_child(art)
	build_ground(Color("#1a1d21"), Color("#020305"), false)
	_build_base()
	_build_tower()
	build_player("batman", _checkpoint)
	player.armor_mul = 0.6
	camera.limit_top = int(CEIL_Y - 60.0)
	_build_guards()
	add_snow(40 if not GameState.low_gfx() else 15, Color(0.9, 0.85, 0.55, 0.06), 7, 0.5)   # vapores en suspensión
	build_ui()
	gauge = P.PressureGauge.new()
	gauge.set_anchors_preset(Control.PRESET_FULL_RECT)
	gauge.mouse_filter = Control.MOUSE_FILTER_IGNORE
	gauge.visible = false
	add_ui(gauge)
	GameState.usable_gadgets = ["disco", "humo"]
	GameState.gadget_index = 0
	GameState.smoke_charges = maxi(GameState.smoke_charges, 3)
	player.died.connect(_on_player_died)
	AudioManager.set_rain(true, -26.0)
	AudioManager.set_music_state("tension")
	var cp: int = int(GameState.flags.get("ch7b_cp", 0))
	if cp >= 2:
		_quick_start(cp)
	else:
		_play_intro()


# =================================================================== escenario

func _build_base() -> void:
	WorldPieces.block(world, -40.0, 0, Vector2(80, -CEIL_Y), "wall", false)
	# sala de bombas: pasarela, vigas para el sigilo y cajas de cobertura
	WorldPieces.platform(world, 900.0, -460.0, 600.0, "catwalk")
	WorldPieces.hook(world, 920.0, -460.0)
	WorldPieces.hook(world, 1480.0, -460.0)
	for x in [700.0, 1300.0]:
		WorldPieces.gargoyle(world, x, -760.0, 1 if x < 1000.0 else -1, "beam")
	WorldPieces.block(world, 460.0, 0, Vector2(130, 120), "crate")
	WorldPieces.block(world, 1640.0, 0, Vector2(140, 150), "crate")
	for x in [500.0, 1250.0]:
		var l := WorldPieces.lamp(world, x, -820.0, 360.0, true, 160.0)
		l.color = Color(1.0, 0.82, 0.55)
	var v := P.SteamVent.new()
	v.position = Vector2(1060.0, 0)
	v.phase = 1.0
	world.add_child(v)
	vents.append(v)
	# compuerta de la torre (se abre al despejar la sala de bombas): sube solo
	# hasta la plataforma de la salida, por detrás de la compuerta «PASARELA
	# CENTRAL», para no taparle el marco, el rótulo ni el marcador
	door = WorldPieces.block(world, DOOR_X, 0, Vector2(80, -float(TIERS[5][1]) - 14.0), "door", false)
	door.z_index = -2
	# pantalla gigante de la torre
	screen = P.BroadcastScreen.new()
	screen.position = Vector2(1100.0, -1300.0)
	screen.size_px = Vector2(640, 360)
	world.add_child(screen)


func _build_tower() -> void:
	pool = P.ChemPool.new()
	pool.position = Vector2(VAT_A, 0)
	pool.width = VAT_B - VAT_A
	world.add_child(pool)
	for t in TIERS:
		WorldPieces.platform(world, float(t[0]), float(t[1]), float(t[2]), "metal")
		WorldPieces.hook(world, float(t[3]), float(t[1]))
	for k in VALVES.size():
		var d: Array = VALVES[k]
		var va := P.Valve.new()
		va.position = Vector2(float(d[0]), float(d[1]))
		va.real = bool(d[2])
		var top: float = CEIL_Y + 120.0 + k * 22.0
		if va.real:
			va.pipe = PackedVector2Array([va.position + Vector2(0, -22), Vector2(va.position.x, top), Vector2(CHIMNEY_X, top)])
		else:
			va.pipe = PackedVector2Array([va.position + Vector2(0, -22), Vector2(va.position.x, top), Vector2(DOOR_X + 120.0, top)])
		va.blocked.connect(_on_valve)
		world.add_child(va)
		valves.append(va)
	# chimenea: colector de las tuberías reales
	var ch := ChimneyArt.new()
	ch.position = Vector2(CHIMNEY_X, CEIL_Y + 100.0)
	world.add_child(ch)
	for p in [[3250.0, -700.0, Vector2.UP, 0.4], [3560.0, -1470.0, Vector2.LEFT, 1.8], [2520.0, -1750.0, Vector2.UP, 2.9]]:
		var sv := P.SteamVent.new()
		sv.position = Vector2(float(p[0]), float(p[1]))
		sv.dir = p[2]
		sv.phase = float(p[3])
		sv.length = 280.0
		world.add_child(sv)
		vents.append(sv)
	for x in [2600.0, 3600.0]:
		var l := WorldPieces.lamp(world, x, -1900.0, 420.0, true, 200.0)
		l.color = Color(1.0, 0.9, 0.55)
	# salida: compuerta estanca apoyada en la plataforma superior, a la que
	# también se llega por una escalera metálica desde la plataforma anterior
	exit_door = ExitDoor.new()
	exit_door.position = Vector2(EXIT_X, EXIT_Y)
	world.add_child(exit_door)
	var stairs := StairArt.new()
	stairs.position = Vector2(STAIR_FOOT_X, float(TIERS[4][1]))
	world.add_child(stairs)
	for k in STAIR_STEPS:
		WorldPieces.platform(world, STAIR_FOOT_X - (k + 1) * STAIR_RUN - 10.0, float(TIERS[4][1]) - (k + 1) * STAIR_RISE, STAIR_RUN + 20.0, "none")
	exit_point = StoryPoint.new()
	exit_point.label = "Salir a la pasarela central"
	exit_point.position = Vector2(EXIT_X, EXIT_Y)
	exit_point.reach = 150.0
	exit_point.marker_offset = Vector2(0, -300)
	exit_point.enabled = false
	exit_point.used.connect(_play_outro)
	world.add_child(exit_point)


func _guard(id: String, x: float, y: float, kind_: Thug.Kind, weapon_: String, pmin: float, pmax: float, post_: bool, face: int) -> Thug:
	var e := Thug.new()
	e.enemy_id = id
	e.kind = kind_
	e.weapon = weapon_
	e.display_name = "Mercenario de Enygma"
	e.patrol_min = pmin - x
	e.patrol_max = pmax - x
	e.post = post_
	e.post_facing = face
	e.position = Vector2(x, y)
	world.add_child(e)
	e.setup_refs(player, director)
	# no salen de la sala de bombas ni se tiran de la pasarela a las cubas
	e.nav_max_x = DOOR_X - 70.0
	e.avoid_ledges = true
	if y < -10.0:
		e.set_collision_mask_value(5, true)   # se sostiene en la pasarela
	e.enemy_neutralized.connect(_on_guard_down.bind(e))
	e.alerted.connect(_on_alert)
	return e


func _build_guards() -> void:
	guards = [
		_guard("ch7b_g1", 650.0, 0.0, Thug.Kind.THUG, "pipe", 420.0, 900.0, false, 1),
		_guard("ch7b_g2", 1150.0, -460.0, Thug.Kind.ARMED, "", 920.0, 1480.0, false, -1),
		_guard("ch7b_g3", 1400.0, 0.0, Thug.Kind.BRUTE, "", 1400.0, 1400.0, true, -1),
		_guard("ch7b_g4", 1550.0, 0.0, Thug.Kind.THUG, "knife", 1200.0, 1720.0, false, -1),
	]


# =================================================================== guion

func _play_intro() -> void:
	var C = CinematicManager
	busy = true
	player.global_position = Vector2(START_X, 0)
	player.facing = 1
	await C.begin(camera, player, {"black": true})
	await C.camera_cut(Vector2(1100.0, -1100.0), 0.55)
	C.caption("ACE CHEMICALS · TORRE DE MEZCLAS", "23:52 HRS")
	await C.fade_in(0.6)
	C.sfx("hack", -4.0)
	await C.line("ENYGMA_ACE", "Bienvenido a la Torre de Mezclas. Seis plantas de cubas, tuberías y decisiones irreversibles. Me recuerda a ti.", "sonrisa")
	await C.camera_to(Vector2(900.0, -380.0), 0.8, 1.6)
	await C.line("MERCENARIO_ACE", "¿Ha dicho «bienvenido»? ¿A quién le habla?", "neutral")
	await C.camera_to(Vector2(START_X + 200.0, -240.0), 1.0, 1.2)
	await C.line("BATMAN_TRAJE", "Cuatro guardias. Uno arriba, armado.", "analiza")
	await C.line("ALFRED", "La compuerta de la torre no se abrirá mientras la sala de bombas siga custodiada, señor. Y Gordon ya está dentro del ala norte.", "preocupado")
	C.hide_dialogue()
	await C.end()
	busy = false
	_start_base()


func _start_base() -> void:
	stage = 1
	_checkpoint = Vector2(START_X, 0)
	_alarm = false
	MissionManager.set_objective("La sala de bombas", "Neutraliza a los mercenarios de la sala de bombas", "Opcional: que nadie dé la alarma")
	MissionManager.track_enemies(guards, "Mercenarios neutralizados", _on_base_done)
	hud.hint("%s agacharse · desde las vigas, derribo desde arriba" % InputSetup.label_for("crouch_stealth"))
	_save_cp(1)


func _on_alert() -> void:
	if _alarm or stage != 1:
		return
	_alarm = true
	AudioManager.set_music_state("combat")
	DialogueManager.say("ENYGMA", "¡Por fin algo de acción! Romped algo. Preferiblemente a él.")


func _on_guard_down(silent: bool, e: Thug) -> void:
	GameState.add_fear(5.0 if silent else 3.0)
	var alive: Array = []
	for g in guards:
		if is_instance_valid(g) and not (g as Thug).is_down():
			alive.append(g)
	if alive.size() > 0 and alive.size() <= 2:
		for g in alive:
			var th: Thug = g
			if not th.nervous:
				th.become_nervous(e.global_position)
				th.bark("nervous")


func _on_base_done() -> void:
	if stage != 1:
		return
	MissionManager.complete_current()
	if not _alarm:
		GameState.add_intelligence(1)
		hud.toast_msg("SALA DE BOMBAS DESPEJADA SIN DAR LA ALARMA · INT +1")
	_play_overload()


func _play_overload() -> void:
	stage = 2
	var C = CinematicManager
	busy = true
	await C.begin(camera, player)
	await C.camera_to(Vector2(1100.0, -1200.0), 0.6, 1.0)
	C.sfx("alarm", -4.0)
	C.shake(5.0, 0.5)
	await C.line("ENYGMA_ACE", "Bravo. Has tumbado a cuatro hombres en la oscuridad. Ahora veamos si sabes hacer algo más difícil: pensar con prisa.", "sonrisa")
	await C.line("ENYGMA_ACE", "Protocolo de sobrecarga activado. Seis válvulas de escape. Cuatro llevan el aliento de esta torre hasta la chimenea… y de la chimenea, al cielo de Gotham.", "sonrisa")
	await C.line("ENYGMA_ACE", "Las otras dos son para los impacientes. ¿Cuál es cuál? Esa es la pregunta.", "sonrisa")
	C.sfx("elevator", -4.0)
	door.open()
	await C.camera_to(Vector2(3000.0, -1100.0), 0.45, 1.6)
	await C.line("BATMAN_TRAJE", "Las tuberías con presión van a la chimenea. Las demás no van a ninguna parte.", "analiza")
	await C.line("ALFRED", "El manómetro de la torre está en mi pantalla, señor. Si llega a la línea roja, la nube saldrá sola. Bloquee las cuatro buenas.", "preocupado")
	C.hide_dialogue()
	await C.camera_to(player.global_position + Vector2(240, -200), 1.0, 1.0)
	await C.end()
	busy = false
	_start_overload()


func _start_overload() -> void:
	stage = 2
	_checkpoint = Vector2(DOOR_X + 90.0, 0)
	pressure = START_PRESSURE
	_taunt_t = 9.0
	_alarm_t = 0.0
	for v in valves:
		(v as P.Valve).restore()
		(v as P.Valve).enabled = true
	gauge.visible = true
	gauge.value = pressure
	AudioManager.set_music_state("combat")
	MissionManager.set_objective("Sobrecarga de la torre", "Bloquea con Batarangs las válvulas que llevan presión a la chimenea")
	hud.hint("%s Visión Detective: sigue las tuberías · %s Batarang · %s Batgarra" % [InputSetup.label_for("detective"), InputSetup.label_for("gadget_use"), InputSetup.label_for("grapple")])
	_save_cp(2)


func _real_left() -> int:
	var n: int = 0
	for v in valves:
		if (v as P.Valve).real and not (v as P.Valve).dead:
			n += 1
	return n


func _on_valve(real: bool) -> void:
	if stage != 2:
		return
	if real:
		pressure = maxf(0.0, pressure - REAL_DROP)
		var left: int = _real_left()
		hud.toast_msg("VÁLVULA BLOQUEADA · %d / 4" % (4 - left))
		if left == 3:
			DialogueManager.say("ENYGMA", "¡Eh! ¡Esa me la había…! Bien. Una. Te quedan tres y no te queda tiempo.")
		elif left == 1:
			DialogueManager.say("ALFRED", "Una más, señor. La presión ya no sube tan deprisa.")
		if left == 0:
			_valves_done()
	else:
		pressure = minf(1.0, pressure + DECOY_SPIKE)
		GameState.shake(8.0, 0.4)
		hud.toast_msg("SEÑUELO · LA PRESIÓN SE DISPARA")
		DialogueManager.say("ENYGMA", "¡Ja! ¡Incorrecto! ¿Ves? Por eso hay que pensar ANTES de lanzar cosas.")


func _valves_done() -> void:
	stage = 3
	MissionManager.complete_current()
	AudioManager.set_music_state("tension")
	AudioManager.play("scan_done", Vector2.INF, -2.0)
	_checkpoint = player.global_position if player.is_on_floor() else Vector2(DOOR_X + 90.0, 0)
	GameState.add_intelligence(1)
	exit_point.enabled = true
	exit_door.open = true
	hud.det_counter = ""
	MissionManager.set_objective("La pasarela central", "Sube a la compuerta de la pasarela central")
	DialogueManager.say("ENYGMA", "No. No, no, no. ¡NO! ¡Eso era un acertijo de nivel ocho! ¡Nadie lo resuelve a golpe de Batarang!")
	DialogueManager.say("GORDON", "Tengo a los catorce operarios fuera. Todos vivos. Lo que tengas que hacer ahí arriba, hazlo ya.")
	_save_cp(3)


func _play_outro() -> void:
	if stage != 3:
		return
	stage = 4
	var C = CinematicManager
	busy = true
	gauge.visible = false
	await C.begin(camera, player)
	await C.camera_to(Vector2(EXIT_X + 100.0, EXIT_Y - 220.0), 0.9, 1.0)
	C.sfx("hack", -4.0)
	await C.line("ENYGMA_ACE", "De acuerdo. Has aprobado el examen escrito. Ven a la pasarela central: el oral lo hacemos en persona.", "ira")
	await C.line("ALFRED", "Quedan seis minutos para la medianoche, señor.", "preocupado")
	await C.line("BATMAN_TRAJE", "Me sobran cinco.", "serio")
	C.hide_dialogue()
	player.cine_pose = "walk"
	var t := create_tween()
	t.tween_property(player, "global_position:x", EXIT_X, 0.8)
	await C.fade_out(0.6)
	player.cine_pose = ""
	GameState.flags.erase("ch7b_cp")
	CampaignManager.cover()
	await C.end()
	finish_part()


## Continuar la partida desde un tramo ya alcanzado.
func _quick_start(cp: int) -> void:
	for e in guards:
		(e as Thug).set_ko_immediate()
	door.open()
	if cp >= 3:
		for v in valves:
			var va: P.Valve = v
			va.enabled = true
			if va.real:
				va.dead = true
		stage = 2
		player.global_position = Vector2(float(TIERS[4][0]) + 100.0, float(TIERS[4][1]))
		_valves_done()
	else:
		player.global_position = Vector2(DOOR_X + 90.0, 0)
		_start_overload()
	_safe_pos = player.global_position
	camera.snap_to_target()
	hud.fade_from_black(0.6)
	hud.toast_msg("PUNTO DE CONTROL")


func _save_cp(n: int) -> void:
	GameState.flags["ch7b_cp"] = n
	CampaignManager.save_checkpoint()


# =================================================================== bucle

func level_process(delta: float) -> void:
	if CinematicManager.active or busy or _failing:
		return
	var pp: Vector2 = player.global_position
	for v in vents:
		if (v as P.SteamVent).hits(player):
			player.receive_attack(10, v, "melee")
			FX.burst(world, pp + Vector2(0, -90), Color(0.8, 0.86, 0.7, 0.5), 10, 200.0, 0.5, 8.0, -40.0)
	# un mercenario que acaba en las cubas queda fuera de combate al instante
	for g in guards:
		if is_instance_valid(g) and (g as Node2D).visible and pool.touches(g):
			_dissolve(g)
	# cubas: queman y devuelven al último punto seguro
	_pool_cd = maxf(0.0, _pool_cd - delta)
	if player.is_on_floor() and not pool.touches(player):
		_safe_pos = pp
	elif _pool_cd <= 0.0 and pool.touches(player):
		_pool_cd = 1.2
		_fall_in_pool()
	if stage == 2:
		# la presión sube más despacio con cada válvula bloqueada
		var left: int = _real_left()
		hud.det_counter = "VÁLVULAS: %d/4" % (4 - left)
		pressure = minf(1.0, pressure + RISE * (float(left) / 4.0) * delta)
		gauge.value = pressure
		_alarm_t -= delta
		if pressure >= 0.8 and _alarm_t <= 0.0:
			_alarm_t = 1.4
			AudioManager.play("alarm", Vector2.INF, -9.0)
			GameState.shake(2.5, 0.2)
		_taunt_t -= delta
		if _taunt_t <= 0.0:
			_taunt_t = 14.0
			DialogueManager.say("ENYGMA", String(TAUNTS[_taunt_i % TAUNTS.size()]))
			_taunt_i += 1
		if not _hinted.has("vision") and pp.x > DOOR_X + 300.0 and not GameState.detective_mode:
			_hinted["vision"] = true
			DialogueManager.say("ALFRED", "Las seis tuberías parecen iguales a simple vista, señor. La Visión Detective le dirá cuáles llevan presión.")
		if pressure >= 1.0:
			_overpressure()


func _dissolve(e: Thug) -> void:
	AudioManager.play("flame", e.global_position, -6.0)
	FX.burst(world, e.global_position + Vector2(0, -30), Color(P.CHEM.r, P.CHEM.g, P.CHEM.b, 0.7), 18, 300.0, 0.6, 6.0)
	e.dissolve()


func _fall_in_pool() -> void:
	AudioManager.play("flame", player.global_position, -4.0)
	FX.burst(world, player.global_position + Vector2(0, -30), Color(P.CHEM.r, P.CHEM.g, P.CHEM.b, 0.7), 18, 300.0, 0.6, 6.0)
	var hp: int = GameState.health
	player.receive_attack(25, pool, "melee")
	if GameState.health <= 0 or hp <= 25:
		return
	await hud.fade_to_black(0.2)
	player.global_position = _safe_pos
	player.velocity = Vector2.ZERO
	camera.snap_to_target()
	hud.fade_from_black(0.3)


## La presión llega al límite: la torre suelta una nube de prueba y el tramo
## de la sobrecarga empieza de nuevo.
func _overpressure() -> void:
	if _failing:
		return
	_failing = true
	busy = true
	DialogueManager.clear()
	AudioManager.play("explosion", Vector2.INF, 0.0)
	GameState.shake(14.0, 0.8)
	FX.burst(world, Vector2(CHIMNEY_X - 60.0, CEIL_Y + 160.0), Color(P.CHEM.r, P.CHEM.g, P.CHEM.b, 0.5), 60, 500.0, 1.6, 18.0, -120.0)
	DialogueManager.say("ENYGMA", "Oh. Oh, vaya. Eso era solo la nube de ensayo, detective. La de verdad sale a medianoche. Otra vez.")
	await get_tree().create_timer(1.6).timeout
	await hud.fade_to_black(0.5)
	director.clear()
	GameState.heal_full()
	player.revive_at(Vector2(DOOR_X + 90.0, 0))
	_start_overload()
	_safe_pos = player.global_position
	camera.snap_to_target()
	hud.fade_from_black(0.6)
	hud.toast_msg("REINTENTO · LA PRESIÓN VUELVE A EMPEZAR")
	await get_tree().create_timer(0.5).timeout
	_failing = false
	busy = false


func _on_player_died() -> void:
	if _failing or stage >= 4:
		return
	_failing = true
	busy = true
	DialogueManager.clear()
	DialogueManager.say("ENYGMA", "¿Eso es todo? Esperaba más del hombre que me ha costado dos semanas de insomnio.")
	await get_tree().create_timer(1.4).timeout
	await hud.fade_to_black(0.6)
	director.clear()
	GameState.heal_full()
	GameState.break_combo()
	if stage == 1:
		for e in guards:
			if is_instance_valid(e) and not (e as Thug).is_down():
				(e as Thug).reset_to_start()
		_alarm = false
		MissionManager.track_enemies(guards, "Mercenarios neutralizados", _on_base_done)
	player.revive_at(_checkpoint)
	if stage == 2:
		_start_overload()
	_safe_pos = _checkpoint
	camera.snap_to_target()
	hud.fade_from_black(0.8)
	hud.toast_msg("REINTENTO · PUNTO DE CONTROL")
	await get_tree().create_timer(0.6).timeout
	_failing = false
	busy = false


# =================================================================== piezas

## Colector de la chimenea al que llegan las tuberías con presión.
class ChimneyArt:
	extends Node2D
	var _t: float = 0.0

	func _ready() -> void:
		z_index = 2

	func _process(delta: float) -> void:
		_t += delta
		queue_redraw()

	func _draw() -> void:
		draw_rect(Rect2(-40, -100, 80, 260), Color("#1a1e23"))
		draw_rect(Rect2(-40, -100, 80, 260), Color(0.79, 0.63, 0.29, 0.35), false, 2.0)
		draw_string(UIKit.mono_font(), Vector2(-120, 190), "COLECTOR · CHIMENEA 1", HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Color(0.79, 0.63, 0.29, 0.5))
		if GameState.detective_mode:
			# destino del rastreo: aquí desembocan las tuberías con presión
			draw_rect(Rect2(-46, -106, 92, 272), DetVision.hi(DetVision.CYAN, 0.6 + 0.3 * sin(_t * 4.0)), false, 3.0)



## Compuerta estanca de la salida a la pasarela central: marco de acero sobre
## la plataforma superior, rótulo y luz de estado (roja cerrada, ámbar abierta).
class ExitDoor:
	extends Node2D
	var open: bool = false
	var _t: float = 0.0

	func _ready() -> void:
		z_index = -1

	func _process(delta: float) -> void:
		_t += delta
		queue_redraw()

	func _draw() -> void:
		var f: Font = UIKit.mono_font()
		# muro de la torre alrededor del vano, hasta el techo
		draw_rect(Rect2(-130, -250, 260, 250), Color("#14171b"))
		draw_rect(Rect2(-96, -226, 192, 226), Color("#0a0c0e"))
		# hoja de la compuerta (se recoge hacia arriba al abrirse)
		var lift: float = 150.0 if open else 0.0
		var leaf := Rect2(-86, -216 , 172, 216 - lift)
		draw_rect(leaf, Color("#2a2f36"))
		for k in 3:
			draw_line(Vector2(-86, -190 + k * 60), Vector2(86, -190 + k * 60), Color("#1e2228"), 3.0)
		if not open:
			draw_circle(Vector2(0, -110), 26.0, Color("#1c2026"))
			draw_arc(Vector2(0, -110), 26.0, 0.0, TAU, 24, Color("#3a4048"), 4.0)
		else:
			# luz de la pasarela al otro lado
			draw_rect(Rect2(-86, -216 + leaf.size.y, 172, lift), Color(1.0, 0.82, 0.5, 0.12))
		# bandas de aviso del marco
		for k in 6:
			var y0: float = -226.0 + k * 40.0
			draw_colored_polygon(PackedVector2Array([Vector2(-110, y0), Vector2(-96, y0), Vector2(-96, y0 + 20), Vector2(-110, y0 + 34)]), Color(0.79, 0.63, 0.29, 0.5))
			draw_colored_polygon(PackedVector2Array([Vector2(96, y0), Vector2(110, y0), Vector2(110, y0 + 34), Vector2(96, y0 + 20)]), Color(0.79, 0.63, 0.29, 0.5))
		# rótulo y luz de estado
		draw_rect(Rect2(-90, -246, 180, 18), Color("#0d0f12"))
		draw_string(f, Vector2(-82, -232), "PASARELA CENTRAL ▸", HORIZONTAL_ALIGNMENT_LEFT, -1, 13, Color(0.79, 0.63, 0.29, 0.8))
		var lit: bool = int(_t * 2.0) % 2 == 0
		var lc := Color(1.0, 0.72, 0.02) if open else Color(0.86, 0.15, 0.15)
		draw_circle(Vector2(112, -240), 6.0, Color(lc.r, lc.g, lc.b, 0.95 if lit or open else 0.35))
		if open and GameState.detective_mode:
			DetVision.outline_rect(self, Rect2(-96, -226, 192, 226), _t)


## Escalera metálica entre la plataforma 5 y la salida: zancas, huellas,
## barandilla y pies derechos. Los peldaños son plataformas atravesables.
class StairArt:
	extends Node2D

	func _ready() -> void:
		z_index = 1

	func _draw() -> void:
		var run: float = 100.0
		var rise: float = 75.0
		var n: int = 3
		var dark := Color("#2b3038")
		var top := Vector2(-(n + 1) * run, -(n + 1) * rise)
		# zanca diagonal y barandilla
		draw_line(Vector2(0, 6), top + Vector2(0, 6), Color("#1d2127"), 8.0)
		draw_line(Vector2(10, -96), top + Vector2(10, -96), dark, 3.0)
		draw_line(Vector2(5, -50), top + Vector2(5, -50), Color("#22262d"), 2.0)
		for k in n + 1:
			var p := Vector2(-k * run, -k * rise)
			draw_line(p + Vector2(10, 0), p + Vector2(10, -96), dark, 3.0)
		# huellas
		for k in n:
			var y: float = -(k + 1) * rise
			var x0: float = -(k + 1) * run - 10.0
			draw_rect(Rect2(x0, y, run + 20.0, 8), dark)
			draw_line(Vector2(x0, y), Vector2(x0 + run + 20.0, y), Color(0.56, 0.7, 0.77, 0.25), 1.5)
