extends ChapterLevel
## CAPÍTULO 6 · ACTO 6A — ACCESO SUBTERRÁNEO BAJO EL GCPD (03:52 HRS).
## Alfred trianguló la señal maestra del hackeo de WayneTech hasta el subsuelo
## de la comisaría central. Jim Gordon espera a Batman en las calderas; desde
## ahí, Batman baja solo a los túneles tapiados del viejo metro.
##   1. Archivo muerto: la Visión Detective revela la fibra de WayneTech que
##      Enygma robó y tendió a escondidas. Lleva a un archivador falso con una
##      cerradura electrónica oculta, protegida por un sensor de proximidad.
##   2. Túneles del viejo metro: sensores de proximidad en las paredes
##      (agacharse reduce su radio; revelados, un Batarang los apaga) y la
##      estación clausurada, tomada por mercenarios de Enygma (sigilo y miedo).
##   3. Compuerta blindada: cerradura de doble relé. Los relés están ocultos
##      tras rejillas: Visión Detective para verlos, Batarang para cortarlos.
## Punto de control al empezar cada tramo.

const P := preload("res://scenes/chapters/chapter6_piezas.gd")
const GOLD := Color("#C9A24B")
const STEEL := Color("#8FB3C4")
const GREEN := Color("#00FF66")
const RED := Color("#DC2626")

const LEVEL_R := 7400.0
const CEIL_Y := -980.0
const BOILER_X := 900.0
const ARCHIVE_X := 1500.0
const CABINET_X := 2990.0
const TUNNEL_X := 3100.0
const STATION_X := 4300.0
const CORRIDOR_X := 5850.0
const DOOR_X := 7100.0

var stage: int = 0   # 0 intro · 1 archivo · 2 túneles y estación · 3 compuerta · 4 salida
var gordon: StoryActor
var fiber: Node2D
var cabinet: FalseCabinet
var cabinet_block: SolidBlock
var lock1: KeypadLock
var lock2: KeypadLock
var door: SolidBlock
var lair_point: StoryPoint
var sensors: Array = []
var relays: Array = []
var station: Array = []
var _checkpoint := Vector2(1300.0, 0)
var _failing: bool = false
var _alarm: bool = false
var _fiber_seen: bool = false
var _relays_cut: int = 0


func _ready() -> void:
	area_name = "COMISARÍA CENTRAL · NIVELES INFERIORES"
	setup_base(-100.0, LEVEL_R, Color(0.5, 0.52, 0.6))
	build_storm_sky(Vector2(0.5, -0.5))
	var art := PrecinctArt.new()
	art.from_x = -400.0
	art.to_x = LEVEL_R + 400.0
	art.ceil_y = CEIL_Y
	world.add_child(art)
	build_ground(Color("#1a1c20"), Color("#020305"), false)
	_build_boiler_and_archive()
	_build_tunnel()
	_build_corridor()
	build_player("batman", _checkpoint)
	player.armor_mul = 0.6
	camera.limit_top = int(CEIL_Y - 40.0)
	_build_station_guards()
	add_snow(50, Color(0.85, 0.8, 0.7, 0.08), 7, 0.5)   # polvo en el haz de las linternas
	build_ui()
	GameState.usable_gadgets = ["disco", "humo"]
	GameState.gadget_index = 0
	GameState.smoke_charges = maxi(GameState.smoke_charges, 3)
	player.died.connect(_on_player_died)
	AudioManager.set_rain(false)
	AudioManager.set_music_state("tension")
	var cp: int = int(GameState.flags.get("ch6a_cp", 0))
	if cp >= 2:
		_quick_start(cp)
	else:
		_play_intro()


# =================================================================== escenario

func _build_boiler_and_archive() -> void:
	# calderas: lámparas colgantes cálidas
	for x in [500.0, 1150.0]:
		var l := WorldPieces.lamp(world, x, -620.0, 360.0, true, 200.0)
		l.color = Color(1.0, 0.78, 0.5)
	# archivo muerto: estanterías con pasarela superior y fluorescentes que fallan
	WorldPieces.platform(world, 1640.0, -440.0, 1060.0, "catwalk")
	for x in [1680.0, 2660.0]:
		WorldPieces.hook(world, x, -440.0)
	for x in [1800.0, 2450.0]:
		var f := WorldPieces.lamp(world, x, -700.0, 330.0, true, 120.0)
		f.color = Color(0.78, 0.88, 1.0)
		f.faulty = true
	var doc := InteractableTypes.Document.new()
	doc.doc_id = "doc_guarida"
	doc.position = Vector2(1760.0, 0)
	world.add_child(doc)
	# la fibra robada: entra por el techo de las calderas y muere en el archivador falso
	var fl := P.FiberLine.new()
	fl.points = PackedVector2Array([Vector2(260.0, CEIL_Y + 40.0), Vector2(1500.0, CEIL_Y + 60.0), Vector2(2860.0, CEIL_Y + 60.0),
		Vector2(2860.0, -300.0), Vector2(2950.0, -300.0)])
	world.add_child(fl)
	fiber = fl
	# archivador falso (bloquea el paso hasta abrir la cerradura) y su teclado
	cabinet_block = WorldPieces.block(world, CABINET_X, 0, Vector2(80, -CEIL_Y), "wall", false)
	cabinet_block.visible = false
	cabinet = FalseCabinet.new()
	cabinet.position = Vector2(CABINET_X, 0)
	world.add_child(cabinet)
	lock1 = KeypadLock.new()
	lock1.position = Vector2(CABINET_X - 70.0, 0)
	lock1.needs_detective = true
	lock1.hidden_panel = true
	lock1.enabled = false
	lock1.used.connect(_on_lock1)
	world.add_child(lock1)
	# primer sensor: vigila la cerradura
	_sensor(Vector2(2700.0, -250.0))


func _build_tunnel() -> void:
	# túneles: sensores en las paredes y luces de emergencia
	_sensor(Vector2(3560.0, -250.0))
	_sensor(Vector2(3960.0, -230.0))
	for x in [3400.0, 4100.0]:
		var l := WorldPieces.lamp(world, x, -640.0, 300.0, true, 80.0)
		l.color = Color(1.0, 0.45, 0.35)
	# estación clausurada: pasarela de mantenimiento, vigas y vagón abandonado
	WorldPieces.platform(world, 4500.0, -480.0, 900.0, "catwalk")
	for x in [4540.0, 5360.0]:
		WorldPieces.hook(world, x, -480.0)
	for p in [[4320.0, -700.0, 1], [5000.0, -760.0, -1], [5680.0, -700.0, -1]]:
		WorldPieces.gargoyle(world, float(p[0]), float(p[1]), int(p[2]), "beam")
	WorldPieces.block(world, 4850.0, 0, Vector2(150, 110), "crate")
	WorldPieces.block(world, 5450.0, 0, Vector2(120, 160), "crate")
	for x in [4600.0, 5300.0]:
		var l2 := WorldPieces.lamp(world, x, -880.0, 380.0, true, 140.0)
		l2.color = Color(0.95, 0.85, 0.6)
	var vent := InteractableTypes.VentEntry.new()
	vent.position = Vector2(4380.0, 0)
	vent.path = PackedVector2Array([Vector2(4380.0, -30), Vector2(4380.0, -40), Vector2(5150.0, -40), Vector2(5150.0, -30)])
	world.add_child(vent)


func _build_corridor() -> void:
	_sensor(Vector2(6150.0, -250.0))
	_sensor(Vector2(6560.0, -230.0))
	var l := WorldPieces.lamp(world, 6350.0, -700.0, 340.0, true, 120.0)
	l.color = Color(1.0, 0.45, 0.35)
	l.faulty = true
	WorldPieces.platform(world, 6200.0, -460.0, 300.0, "metal")
	WorldPieces.hook(world, 6240.0, -460.0)
	# los dos relés ocultos que alimentan la cerradura de la compuerta
	for p in [[6330.0, -760.0], [6880.0, -700.0]]:
		var r := P.Relay.new()
		r.position = Vector2(float(p[0]), float(p[1]))
		r.concealed = true
		r.enabled = false
		r.cable = PackedVector2Array([Vector2(float(p[0]), float(p[1]) + 44.0), Vector2(float(p[0]), CEIL_Y + 120.0), Vector2(DOOR_X - 60.0, CEIL_Y + 120.0), Vector2(DOOR_X - 60.0, -360.0)])
		r.cut.connect(_on_relay_cut)
		world.add_child(r)
		relays.append(r)
	door = WorldPieces.block(world, DOOR_X, 0, Vector2(90, -CEIL_Y), "door", false)
	lock2 = KeypadLock.new()
	lock2.position = Vector2(DOOR_X - 110.0, 0)
	lock2.label = "Abrir la compuerta"
	lock2.enabled = false
	lock2.used.connect(_on_lock2)
	world.add_child(lock2)
	lair_point = StoryPoint.new()
	lair_point.label = "Entrar en la guarida"
	lair_point.position = Vector2(DOOR_X + 160.0, 0)
	lair_point.enabled = false
	lair_point.marker_offset = Vector2(0, -320)
	lair_point.used.connect(_play_outro)
	world.add_child(lair_point)
	var glow := LairGlow.new()
	glow.position = Vector2(DOOR_X, 0)
	world.add_child(glow)


func _sensor(pos: Vector2) -> void:
	var s := P.ProximitySensor.new()
	s.position = pos
	s.tripped.connect(_on_tripped.bind(s))
	world.add_child(s)
	sensors.append(s)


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
	e.enemy_neutralized.connect(_on_guard_down.bind(e))
	return e


func _build_station_guards() -> void:
	station = [
		_guard("ch6_t1", 4650.0, 0.0, Thug.Kind.THUG, "pipe", 4420.0, 5000.0, false, 1),
		_guard("ch6_t2", 4900.0, -480.0, Thug.Kind.ARMED, "", 4560.0, 5360.0, false, -1),
		_guard("ch6_t3", 5620.0, 0.0, Thug.Kind.BRUTE, "", 5620.0, 5620.0, true, -1),
		_guard("ch6_t4", 5200.0, 0.0, Thug.Kind.THUG, "knife", 5100.0, 5700.0, false, -1),
	]
	for e in station:
		(e as Thug).alerted.connect(_on_alert)
		(e as Thug).set_physics_process(false)


# =================================================================== guion

func _play_intro() -> void:
	var C = CinematicManager
	busy = true
	gordon = actor("gordon", Vector2(BOILER_X - 320.0, 0), 1)
	gordon.set_pose("upright")
	player.global_position = Vector2(220.0, 0)
	player.facing = 1
	player.visible = false
	await C.begin(camera, player, {"black": true})
	await C.camera_cut(Vector2(BOILER_X - 100.0, -420.0), 0.72)
	C.caption("COMISARÍA CENTRAL DEL GCPD · NIVELES INFERIORES", "03:52 HRS · Calderas y archivo muerto")
	await C.fade_in(2.4)
	gordon.walk_to(BOILER_X + 40.0, 80.0)
	await C.camera_to(Vector2(BOILER_X, -380.0), 0.8, 2.4)
	await C.line("GORDON_SÓTANO", "Calderas apagadas desde marzo… y este sótano sigue zumbando como una central eléctrica.", "serio")
	gordon.teleport(BOILER_X + 40.0)
	gordon.face(1)
	# Batman sale de la sombra, a su espalda
	player.global_position = Vector2(BOILER_X - 140.0, 0)
	player.facing = 1
	player.visible = true
	C.sfx("whoosh", -6.0)
	await C.line("BATMAN_TRAJE", "Porque no son las calderas.", "serio")
	gordon.face(-1)
	C.shake(3.0, 0.2)
	await C.line("GORDON_SÓTANO", "¡Por el amor de…! Un día de estos me vas a provocar un infarto.", "preocupado")
	await C.line("GORDON_SÓTANO", "He sacado los planos de 1974. Debajo del archivo muerto pasa la línea 3 del metro, tapiada con hormigón. Nadie ha bajado ahí en casi cuarenta años.", "serio")
	await C.camera_to(Vector2(1900.0, CEIL_Y + 200.0), 0.7, 1.8)
	await C.line("BATMAN_TRAJE", "Alguien sí. Y ha traído su propio cableado.", "analiza")
	await C.camera_to(Vector2(BOILER_X - 60.0, -360.0), 0.85, 1.4)
	await C.line("GORDON_SÓTANO", "Voy contigo.", "serio")
	await C.line("BATMAN_TRAJE", "No. Si alguien de arriba baja y no te encuentra aquí, hará preguntas. Vigila la escalera.", "serio")
	await C.line("GORDON_SÓTANO", "Odio cuando tienes razón. La radio no pasa del archivo: a partir de ahí, estás solo.", "neutral")
	await C.line("ALFRED", "Le recibo, señor, aunque no por mucho tiempo con tanto hormigón encima. La señal maestra sale de algún punto bajo sus pies.", "preocupado")
	C.hide_dialogue()
	await C.camera_to(player.global_position + Vector2(220, -190), 1.0, 1.2)
	await C.end()
	busy = false
	_start_archive()


func _start_archive() -> void:
	stage = 1
	_checkpoint = Vector2(1300.0, 0)
	lock1.enabled = true
	MissionManager.set_objective("Bajo la comisaría", "Sigue la fibra robada hasta el acceso oculto del archivo muerto")
	hud.hint("%s Visión Detective · %s agacharse · %s Batarang" % [InputSetup.label_for("detective"), InputSetup.label_for("crouch_stealth"), InputSetup.label_for("gadget_use")])
	_save_cp(1)


func _on_lock1() -> void:
	if stage != 1:
		return
	AudioManager.play("hack", lock1.global_position, -4.0)
	AudioManager.play("scan_done", Vector2.INF, -6.0)
	cabinet.slide_open()
	cabinet_block.open()
	MissionManager.complete_current()
	GameState.add_intelligence(1)
	DialogueManager.say("ENYGMA", "Toc, toc. ¿Quién es? Un murciélago que no sabe llamar a la puerta. Pasa, pasa: el sótano es todo tuyo.")
	DialogueManager.say("GORDON", "¿Un archivador falso? ¿En mi comisaría? …Pienso pedir explicaciones a mantenimiento.")
	_start_tunnel()


func _start_tunnel() -> void:
	stage = 2
	_checkpoint = Vector2(TUNNEL_X + 60.0, 0)
	_alarm = false
	for e in station:
		(e as Thug).set_physics_process(true)
	AudioManager.set_music_state("explore")
	DialogueManager.say("ALFRED", "Le pierdo, señor… sensores de proximidad en las paredes… agáchese o…")
	MissionManager.set_objective("Túneles del viejo metro", "Cruza la estación clausurada y neutraliza a los mercenarios de Enygma", "Opcional: que nadie dé la alarma")
	MissionManager.track_enemies(station, "Mercenarios neutralizados", _on_station_done)
	_save_cp(2)


func _on_alert() -> void:
	if _alarm or stage != 2:
		return
	_alarm = true
	AudioManager.set_music_state("combat")
	DialogueManager.say("ENYGMA", "¡Visitas! ¿No os dije que vendría? Romped algo… preferiblemente a él.")


func _on_tripped(s: Node2D) -> void:
	if busy or _failing or CinematicManager.active:
		return
	AudioManager.play("alarm", s.global_position, -6.0)
	AudioManager.play("zap", player.global_position, -2.0)
	FX.sparks(world, player.chest_position())
	player.receive_attack(12, s, "melee")
	hud.toast_msg("SENSOR DE PROXIMIDAD")
	# el aviso llega a los mercenarios cercanos
	for e in get_tree().get_nodes_in_group("enemies"):
		var en: Node2D = e
		if en.global_position.distance_to(s.global_position) < 1800.0 and en.has_method("hear_noise"):
			en.call("hear_noise", player.global_position, 99999.0, "sensor")
	if stage == 2 and not _alarm:
		_on_alert()
	else:
		DialogueManager.say("ENYGMA", "Bip. Bip. ¿Lo oyes? Es el sonido de alguien que no mira dónde pisa.")


## Cada caído alimenta el miedo de los que quedan (sistema de miedo).
func _on_guard_down(silent: bool, e: Thug) -> void:
	GameState.add_fear(5.0 if silent else 3.0)
	if not e in station:
		return
	var alive: Array = []
	for g in station:
		if is_instance_valid(g) and not (g as Thug).is_down():
			alive.append(g)
	if alive.size() > 0 and alive.size() <= 2:
		for g in alive:
			var th: Thug = g
			if not th.nervous:
				th.become_nervous(e.global_position)
				th.bark("nervous")
	if alive.size() == 1 and not _alarm:
		DialogueManager.say("MERCENARIO", "¿Hola? ¿Seguís ahí? …Enygma dijo que aquí abajo no vendría nadie.")


func _on_station_done() -> void:
	if stage != 2:
		return
	MissionManager.complete_current()
	AudioManager.set_music_state("tension")
	if not _alarm:
		GameState.add_intelligence(1)
		hud.toast_msg("ESTACIÓN DESPEJADA SIN DAR LA ALARMA · INT +1")
	_start_corridor()


func _start_corridor() -> void:
	stage = 3
	_checkpoint = Vector2(CORRIDOR_X, 0)
	_relays_cut = 0
	for r in relays:
		(r as Node2D).set("enabled", true)
	DialogueManager.say("BATMAN", "Una compuerta de doble relé. Los relés estarán cerca… y escondidos.")
	MissionManager.set_objective("La compuerta blindada", "Encuentra y corta los dos relés ocultos de la cerradura")
	_save_cp(3)


func _on_relay_cut(_feeds: bool) -> void:
	if stage != 3:
		return
	_relays_cut += 1
	AudioManager.play("scan_done", Vector2.INF, -8.0)
	if _relays_cut == 1:
		hud.toast_msg("RELÉ CORTADO · 1 / 2")
		return
	MissionManager.complete_current()
	GameState.add_intelligence(1)
	lock2.enabled = true
	MissionManager.set_objective("La compuerta blindada", "Abre la compuerta de la guarida")
	DialogueManager.say("ENYGMA", "Dos de dos. Me empiezas a caer bien, ¿sabes? Casi me da pena lo que viene.")


func _on_lock2() -> void:
	if stage != 3:
		return
	stage = 4
	var C = CinematicManager
	busy = true
	await C.begin(camera, player)
	await C.camera_to(Vector2(DOOR_X - 160.0, -420.0), 0.85, 1.2)
	C.sfx("elevator", -4.0)
	door.open()
	C.shake(4.0, 0.6)
	await C.wait(1.2)
	await C.line("ENYGMA_GUARIDA", "Bienvenido a casa, detective. Bueno… a la mía. Límpiate los pies: acabo de fregar.", "sonrisa")
	await C.line("ALFRED", "…ñor… le… cibo… ¿Sigue ahí?", "preocupado")
	await C.line("BATMAN_TRAJE", "Estoy en la puerta, Alfred. Voy a entrar.", "serio")
	C.hide_dialogue()
	await C.camera_to(player.global_position + Vector2(200, -190), 1.0, 1.0)
	await C.end()
	busy = false
	lair_point.enabled = true
	MissionManager.set_objective("La guarida de Enygma", "Entra en la guarida")


func _play_outro() -> void:
	if stage != 4:
		return
	var C = CinematicManager
	busy = true
	await C.begin(camera, player)
	player.cine_pose = "walk"
	var t := create_tween()
	t.tween_property(player, "global_position:x", DOOR_X + 300.0, 1.6)
	await C.camera_to(Vector2(DOOR_X + 160.0, -400.0), 0.9, 1.6)
	player.cine_pose = ""
	await C.fade_out(1.0)
	GameState.flags.erase("ch6a_cp")
	CampaignManager.cover()
	await C.end()
	finish_part()


## Continuar la partida desde un tramo ya alcanzado.
func _quick_start(cp: int) -> void:
	lock1.enabled = false
	lock1.done = true
	cabinet.slide_open()
	cabinet_block.open()
	(sensors[0] as Node2D).set("active", false)
	if cp >= 3:
		for e in station:
			(e as Thug).set_ko_immediate()
		player.global_position = Vector2(CORRIDOR_X, 0)
		_start_corridor()
	else:
		player.global_position = Vector2(TUNNEL_X + 60.0, 0)
		_start_tunnel()
	camera.snap_to_target()
	hud.fade_from_black(0.8)
	hud.toast_msg("PUNTO DE CONTROL")


func _save_cp(n: int) -> void:
	GameState.flags["ch6a_cp"] = n
	CampaignManager.save_checkpoint()


# =================================================================== bucle

func level_process(_delta: float) -> void:
	if CinematicManager.active or busy or _failing:
		return
	for s in sensors:
		(s as Node2D).call("check", player)
	if stage == 1 and not _fiber_seen and GameState.detective_mode and player.global_position.x > 600.0:
		_fiber_seen = true
		DialogueManager.say("BATMAN", "Fibra de WayneTech. Robada de un almacén de Torre Wayne… y tendida justo encima del despacho de Gordon.")


func _on_player_died() -> void:
	if _failing:
		return
	_failing = true
	busy = true
	DialogueManager.clear()
	DialogueManager.say("ENYGMA", "¿Ya? Y yo que había preparado tantas sorpresas. Otra vez, otra vez.")
	await get_tree().create_timer(1.4).timeout
	await hud.fade_to_black(0.6)
	director.clear()
	GameState.heal_full()
	GameState.break_combo()
	if stage == 2:
		for e in station:
			if is_instance_valid(e):
				(e as Thug).reset_to_start()
		_alarm = false
		MissionManager.track_enemies(station, "Mercenarios neutralizados", _on_station_done)
	for s in sensors:
		(s as Node2D).set("_cool", 0.0)
	player.revive_at(_checkpoint)
	camera.snap_to_target()
	hud.fade_from_black(0.8)
	hud.toast_msg("REINTENTO · PUNTO DE CONTROL")
	AudioManager.set_music_state("explore" if stage == 2 else "tension")
	await get_tree().create_timer(0.6).timeout
	_failing = false
	busy = false


# =================================================================== piezas

## Sótano de la comisaría: sala de calderas de ladrillo, archivo muerto con
## estanterías y cajas, el muro tapiado del metro, el túnel de azulejos de la
## línea 3, la estación clausurada y el corredor de hormigón hasta la compuerta.
class PrecinctArt:
	extends Node2D
	var from_x: float = 0.0
	var to_x: float = 1000.0
	var ceil_y: float = -980.0

	func _ready() -> void:
		z_index = -5

	func _draw() -> void:
		var top: float = ceil_y - 500.0
		var tf: Font = UIKit.title_font()
		var mono: Font = UIKit.mono_font()
		draw_rect(Rect2(from_x, top, to_x - from_x, -top), Color("#08090b"))
		draw_rect(Rect2(from_x, top, to_x - from_x, ceil_y - top + 30), Color("#050506"))
		var rr := RandomNumberGenerator.new()
		rr.seed = 6100
		# --- sala de calderas (ladrillo, calderas y tuberías)
		_bricks(Rect2(from_x, ceil_y + 30, 1500.0 - from_x, -ceil_y - 30), Color(0.2, 0.13, 0.1), rr)
		for bx in [420.0, 1080.0]:
			draw_rect(Rect2(bx - 150, -520, 300, 500), Color("#1c1a18"))
			draw_arc(Vector2(bx, -520), 150.0, PI, TAU, 24, Color("#1c1a18"), 2.0, true)
			draw_colored_polygon(_semi(Vector2(bx, -520), 150.0), Color("#1c1a18"))
			for k in 5:
				draw_line(Vector2(bx - 150, -470 + k * 96), Vector2(bx + 150, -470 + k * 96), Color(0.36, 0.3, 0.22, 0.4), 3.0)
			draw_circle(Vector2(bx + 70, -320), 26.0, Color("#2b2823"))
			draw_arc(Vector2(bx + 70, -320), 26.0, 0.0, TAU, 20, Color(0.79, 0.63, 0.29, 0.5), 2.0, true)
			draw_line(Vector2(bx + 70, -320), Vector2(bx + 82, -336), Color(0.86, 0.15, 0.15, 0.8), 2.0)
			draw_rect(Rect2(bx - 20, ceil_y + 30, 40, -670.0 - (ceil_y + 30.0)), Color("#191715"))
		for k in 3:
			draw_line(Vector2(from_x, ceil_y + 90 + k * 30), Vector2(1500.0, ceil_y + 90 + k * 30), Color(0.12, 0.1, 0.08), 12.0 - k * 3)
		draw_string(tf, Vector2(160, ceil_y + 170), "SALA DE CALDERAS · GCPD", HORIZONTAL_ALIGNMENT_LEFT, -1, 26, Color(0.79, 0.63, 0.29, 0.3))
		# escalera hacia la comisaría
		for k in 8:
			draw_rect(Rect2(40 + k * 34, -40 - k * 70, 120, 14), Color("#17181b"))
		# --- archivo muerto (estanterías metálicas con cajas)
		draw_rect(Rect2(1500.0, ceil_y + 30, 1500.0, -ceil_y - 30), Color("#0b0c0f"))
		var x: float = 1540.0
		while x < 2960.0:
			draw_rect(Rect2(x, -880, 8, 880), Color("#1d2026"))
			draw_rect(Rect2(x + 252, -880, 8, 880), Color("#1d2026"))
			for sy in [-860.0, -660.0, -440.0, -230.0]:
				draw_rect(Rect2(x, sy, 260, 6), Color("#22262d"))
				var bx2: float = x + 10.0
				while bx2 < x + 240.0:
					var bw: float = rr.randf_range(30, 56)
					var bh: float = rr.randf_range(60, 130)
					draw_rect(Rect2(bx2, sy - bh, bw, bh), Color(0.33, 0.27, 0.2, 0.55) if rr.randf() < 0.7 else Color(0.2, 0.22, 0.24, 0.6))
					bx2 += bw + 4.0
			x += 300.0
		draw_string(tf, Vector2(1560, ceil_y + 170), "ARCHIVO MUERTO · 1974 — 2001", HORIZONTAL_ALIGNMENT_LEFT, -1, 26, Color(0.79, 0.63, 0.29, 0.3))
		draw_rect(Rect2(1700, -110, 200, 110), Color("#1a1916"))
		draw_rect(Rect2(1690, -120, 220, 14), Color("#2a2620"))
		# --- muro tapiado con la brecha y el túnel de azulejos
		_bricks(Rect2(3000.0, ceil_y + 30, 100.0, -ceil_y - 30), Color(0.22, 0.2, 0.18), rr)
		draw_rect(Rect2(3000.0, -420, 100, 420), Color("#060607"))
		draw_rect(Rect2(3100.0, ceil_y + 30, to_x - 3100.0, -ceil_y - 30), Color("#0d0f10"))
		var ty: float = ceil_y + 60.0
		while ty < -140.0:
			draw_line(Vector2(3100.0, ty), Vector2(to_x, ty), Color(0.6, 0.62, 0.58, 0.05), 1.0)
			ty += 36.0
		x = 3100.0
		while x < to_x:
			draw_line(Vector2(x, ceil_y + 60), Vector2(x, -140), Color(0.6, 0.62, 0.58, 0.04), 1.0)
			x += 72.0
		draw_rect(Rect2(3100.0, -200, to_x - 3100.0, 40), Color(0.45, 0.32, 0.12, 0.35))
		# rótulo de la estación clausurada y carteles viejos
		var plate := Rect2(4560, -760, 600, 90)
		draw_rect(plate.grow(6), Color("#1d1f22"))
		draw_rect(plate, Color(0.12, 0.2, 0.32))
		draw_string(tf, plate.position + Vector2(24, 60), "LÍNEA 3 · CLAUSURADA 1974", HORIZONTAL_ALIGNMENT_LEFT, -1, 36, Color(0.86, 0.86, 0.8, 0.7))
		for px in [3600.0, 4200.0, 5700.0]:
			draw_rect(Rect2(px, -560, 150, 210), Color(0.3, 0.26, 0.2, 0.35))
			draw_rect(Rect2(px + 12, -540, 126, 90), Color(0.18, 0.15, 0.12, 0.5))
		# vagón abandonado al fondo de la estación
		draw_rect(Rect2(4700, -420, 900, 300), Color("#14171a"))
		for k in 6:
			draw_rect(Rect2(4740 + k * 140, -380, 100, 90), Color(0.08, 0.1, 0.12))
		draw_string(mono, Vector2(4740, -150), "GOTHAM TRANSIT · 3-117", HORIZONTAL_ALIGNMENT_LEFT, -1, 18, Color(0.56, 0.7, 0.77, 0.25))
		# raíles
		draw_line(Vector2(3100.0, -20), Vector2(to_x, -20), Color(0.35, 0.33, 0.3, 0.5), 3.0)
		draw_line(Vector2(3100.0, -34), Vector2(to_x, -34), Color(0.35, 0.33, 0.3, 0.3), 2.0)
		# corredor de hormigón y la compuerta de Enygma
		draw_rect(Rect2(5850.0, ceil_y + 30, 1250.0, -ceil_y - 30), Color("#0c0e0d"))
		for k in 5:
			draw_rect(Rect2(5900.0 + k * 250, ceil_y + 30, 18, -ceil_y - 30), Color("#121514"))
		draw_string(tf, Vector2(6650, -820), "?", HORIZONTAL_ALIGNMENT_LEFT, -1, 220, Color(0.0, 1.0, 0.4, 0.07))

	func _bricks(r: Rect2, col: Color, rr: RandomNumberGenerator) -> void:
		draw_rect(r, col.darkened(0.55))
		var y: float = r.position.y
		var row: int = 0
		while y < r.end.y:
			var x: float = r.position.x - (32.0 if row % 2 == 1 else 0.0)
			while x < r.end.x:
				var bx: float = maxf(x, r.position.x)
				var bw: float = minf(x + 60.0, r.end.x) - bx
				if bw > 2.0:
					draw_rect(Rect2(bx, y + 2, bw - 3.0, 22), col.darkened(rr.randf_range(0.25, 0.5)))
				x += 64.0
			y += 26.0
			row += 1

	func _semi(c: Vector2, r: float) -> PackedVector2Array:
		var pts := PackedVector2Array()
		for k in 17:
			var a: float = PI + PI * float(k) / 16.0
			pts.append(c + Vector2(cos(a), sin(a)) * r)
		return pts


## Archivador falso que tapa la brecha del muro. Se desliza al abrir la cerradura.
class FalseCabinet:
	extends Node2D
	var open_k: float = 0.0

	func _ready() -> void:
		z_index = 2

	func slide_open() -> void:
		var t := create_tween()
		t.tween_property(self, "open_k", 1.0, 1.4).set_trans(Tween.TRANS_CUBIC)

	func _process(_delta: float) -> void:
		if open_k > 0.0 and open_k < 1.0:
			queue_redraw()

	func _draw() -> void:
		var off: float = -open_k * 170.0
		for k in 2:
			var r := Rect2(-60 + off, -560 + k * 280, 120, 280)
			draw_rect(r, Color("#272b31"))
			draw_rect(r, Color("#343941"), false, 2.0)
			for d in 3:
				draw_rect(Rect2(r.position.x + 10, r.position.y + 14 + d * 88, 100, 76), Color("#22262c"))
				draw_rect(Rect2(r.position.x + 48, r.position.y + 44 + d * 88, 24, 6), Color("#5a5f68"))


## Teclado de cerradura electrónica. «hidden_panel»: está tras un panel
## falso del archivador y solo se ve (y se puentea) con Visión Detective.
class KeypadLock:
	extends StoryPoint
	var hidden_panel: bool = false

	func _init() -> void:
		label = "Puentear la cerradura electrónica"
		hold = 1.2
		reach = 130.0
		marker_offset = Vector2(0, -330)

	func _ready() -> void:
		super._ready()
		z_index = 4

	func _draw() -> void:
		var visible_k: bool = not hidden_panel or GameState.detective_mode or done
		if visible_k:
			draw_rect(Rect2(-22, -300, 44, 64), Color("#15171b"))
			draw_rect(Rect2(-22, -300, 44, 64), Color(0.79, 0.63, 0.29, 0.5), false, 2.0)
			for r in 3:
				for c in 3:
					draw_rect(Rect2(-16 + c * 12, -290 + r * 14, 8, 10), Color("#2b2f36"))
			var led := Color(0.3, 1.0, 0.4) if done else Color(0.86, 0.15, 0.15)
			draw_circle(Vector2(14, -244), 3.0, led)
		if GameState.detective_mode and not done and enabled:
			draw_rect(Rect2(-30, -308, 60, 80), Color(1.0, 0.62, 0.15, 0.9), false, 2.0)
		super._draw()


## Resplandor verde que se filtra bajo la compuerta de la guarida.
class LairGlow:
	extends Node2D
	var _t: float = 0.0

	func _ready() -> void:
		z_index = -3

	func _process(delta: float) -> void:
		_t += delta
		queue_redraw()

	func _draw() -> void:
		var a: float = 0.06 + 0.03 * sin(_t * 2.2)
		draw_colored_polygon(PackedVector2Array([Vector2(0, -6), Vector2(380, -6), Vector2(380, -980), Vector2(0, -980)]), Color(0.0, 1.0, 0.4, a))
		draw_rect(Rect2(-260, -10, 260, 10), Color(0.0, 1.0, 0.4, a * 1.6))
