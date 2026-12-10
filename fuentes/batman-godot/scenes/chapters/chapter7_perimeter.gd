extends ChapterLevel
## CAPÍTULO 7 · ACTO 7A — PERÍMETRO INDUSTRIAL DE ACE CHEMICALS (23:40 HRS).
## La noche siguiente a la huida bajo la comisaría. Edward Nygma ha tomado Ace
## Chemicals con sus mercenarios y retiene al turno de noche. A medianoche
## emitirá «su respuesta» (que Bruce Wayne es Batman) a todas las pantallas de
## Gotham. El GCPD de Jim Gordon cerca la planta, pero no puede entrar.
##   1. El patio: investigación forense de cuatro pistas con la Visión
##      Detective (cisterna, válvula forzada, fibra de emisión y credencial de
##      un operario) bajo un foco de vigilancia y fugas de vapor tóxico.
##      Deducción: Enygma prepara la sobrecarga de la Torre de Mezclas.
##   2. Los tejados: subida vertical con la Batgarra, planeo con la capa sobre
##      el canal de vertidos y sigilo depredador contra los francotiradores
##      (otro foco barre los tejados).
##   3. La escotilla de mantenimiento: acceso a la Torre de Mezclas.
## Punto de control al empezar cada tramo.

const P := preload("res://scenes/chapters/chapter7_piezas.gd")
const A := preload("res://scenes/chapters/chapter7_ace_art.gd")
const GOLD := Color("#C9A24B")
const GREEN := Color("#00FF66")

const LEVEL_R := 6900.0
const START_X := 320.0
const ROOF_X := 3200.0
const POOL_A := 3560.0
const POOL_B := 6560.0
const HATCH_X := 6420.0
## Tejados: [x, ancho, altura]
const ROOFS := [[3300.0, 520.0, -520.0], [4050.0, 460.0, -820.0], [5150.0, 520.0, -560.0], [5900.0, 700.0, -1000.0]]

var stage: int = 0   # 0 intro · 1 patio · 2 tejados · 3 escotilla · 4 salida
var yard: Array = []
var snipers: Array = []
var lights: Array = []
var vents: Array = []
var clues: Array = []
var pool: P.ChemPool
var hatch: StoryPoint
var screen: P.BroadcastScreen
var trace: P.DetTrace
var _checkpoint := Vector2(START_X, 0)
var _safe_pos := Vector2(START_X, 0)
var _failing: bool = false
var _alarm: bool = false
var _tries: int = 0
var _pool_cd: float = 0.0
var _hinted: Dictionary = {}
var _clock: float = 0.0


func _ready() -> void:
	area_name = "ACE CHEMICALS · PERÍMETRO INDUSTRIAL"
	setup_base(-400.0, LEVEL_R, Color(0.42, 0.46, 0.58))
	build_storm_sky(Vector2(0.8, 0.12))
	lightning = true
	build_skylines([
		[0.08, Color("#090c13"), 560.0, 1150.0, 0.05, 701, true],
		[0.2, Color("#0b0f17"), 420.0, 900.0, 0.07, 703, false],
	])
	# la planta por capas (lejana y cercana, con el gran cartel sobre el patio)
	# y la Batseñal en las nubes
	for d in [[0.3, Color("#0b0f15"), 0.5, 7301, INF], [0.55, Color("#0f141b"), 1.0, 7302, 1900.0 * 0.55]]:
		var layer := A.AcePlantLayer.new()
		layer.scroll = float(d[0])
		layer.col = d[1]
		layer.detail = float(d[2])
		layer.seed_ = int(d[3])
		layer.sign_at = float(d[4])
		layer.fit(-400.0, LEVEL_R)
		world.add_child(layer)
		parallax.append(layer)
	var sig := A.BatSignalSky.new()
	world.add_child(sig)
	parallax.append(sig)
	var art := P.AceArt.new()
	art.mode = "exterior"
	art.from_x = -400.0
	art.to_x = LEVEL_R + 400.0
	world.add_child(art)
	build_ground(Color("#191c20"), Color("#020305"), true)
	_build_yard()
	_build_roofs()
	build_player("batman", _checkpoint)
	frame_street_camera()
	player.armor_mul = 0.6
	camera.limit_top = -1950
	_build_guards()
	var k: float = 0.45 if GameState.low_gfx() else 1.0
	add_rain(int(1100 * k), Color(0.68, 0.76, 0.86, 0.3), 16, 1.0)
	add_rain(int(500 * k), Color(0.5, 0.58, 0.7, 0.15), -6, 0.6)
	add_splash()
	build_ui()
	GameState.usable_gadgets = ["disco", "humo"]
	GameState.gadget_index = 0
	GameState.smoke_charges = maxi(GameState.smoke_charges, 3)
	player.died.connect(_on_player_died)
	AudioManager.set_rain(true, -8.0)
	AudioManager.set_music_state("tension")
	var cp: int = int(GameState.flags.get("ch7a_cp", 0))
	if cp >= 2:
		_quick_start(cp)
	else:
		_play_intro()


# =================================================================== escenario

func _build_yard() -> void:
	# cisterna, contenedores y la torreta de vigilancia del patio
	WorldPieces.block(world, 1300.0, 0, Vector2(420, 200), "container")
	WorldPieces.block(world, 880.0, 0, Vector2(220, 240), "container")
	WorldPieces.block(world, 2300.0, 0, Vector2(240, 260), "container")
	WorldPieces.block(world, 2960.0, 0, Vector2(260, 260), "container")
	WorldPieces.hook(world, 2960.0, -260.0)
	WorldPieces.hook(world, 2300.0, -260.0)
	WorldPieces.platform(world, 1780.0, -620.0, 200.0, "catwalk")
	WorldPieces.hook(world, 1800.0, -620.0)
	WorldPieces.gargoyle(world, 1500.0, -560.0, 1, "beam")
	WorldPieces.gargoyle(world, 2620.0, -600.0, -1, "beam")
	for x in [650.0, 2050.0, 2800.0]:
		var l := WorldPieces.lamp(world, x, 0, 360.0, false, 380.0)
		l.color = Color(1.0, 0.8, 0.55)
	var s1 := P.AceSearchlight.new()
	s1.position = Vector2(1880.0, -660.0)
	s1.a_from = deg_to_rad(55.0)
	s1.a_to = deg_to_rad(128.0)
	s1.reach = 1250.0
	s1.speed = 0.5
	s1.spotted.connect(_on_spotted.bind(1))
	world.add_child(s1)
	lights.append(s1)
	for p in [[1640.0, 0.0, 0.0], [2470.0, 0.0, 1.6]]:
		var v := P.SteamVent.new()
		v.position = Vector2(float(p[0]), float(p[1]))
		v.phase = float(p[2])
		world.add_child(v)
		vents.append(v)
	# las cuatro pruebas
	clues = [
		_clue("ace_cisterna", "cisterna", Vector2(1060.0, 0)),
		_clue("ace_valvula", "valvula", Vector2(1960.0, 0)),
		_clue("ace_cable", "cable", Vector2(2700.0, 0)),
		_clue("ace_credencial", "credencial", Vector2(2960.0, -260.0)),
	]
	var doc := InteractableTypes.Document.new()
	doc.doc_id = "doc_ace_turnos"
	doc.position = Vector2(780.0, -240.0)
	world.add_child(doc)
	# pantalla pirata en la fachada: cuenta atrás hasta la medianoche
	screen = P.BroadcastScreen.new()
	screen.position = Vector2(2350.0, -980.0)
	screen.size_px = Vector2(560, 300)
	world.add_child(screen)
	# Visión Detective: la fibra de la emisión une cada prueba con la pantalla
	trace = P.DetTrace.new()
	for k in clues.size():
		var c: Node2D = clues[k]
		var lane: float = -6.0 - k * 7.0
		var mx: float = 2350.0 + (k - 1.5) * 12.0
		var cp: Vector2 = c.global_position
		trace.links.append([c, PackedVector2Array([cp + Vector2(0, -20), Vector2(cp.x, lane), Vector2(mx, lane), Vector2(mx, -830.0)])])
	world.add_child(trace)


## Altura del tejado de almacén bajo «x» (0 = suelo del patio).
func _roof_y_at(x: float) -> float:
	for r in ROOFS:
		if x >= float(r[0]) and x <= float(r[0]) + float(r[1]):
			return float(r[2])
	return 0.0


func _build_roofs() -> void:
	for i in ROOFS.size():
		var r: Array = ROOFS[i]
		WorldPieces.building(world, float(r[0]), float(r[1]), float(r[2]), "warehouse", true, 7300 + i)
	# anclajes de la subida (el tejado 3 no tiene: se llega planeando)
	WorldPieces.hook(world, 3330.0, -520.0)
	WorldPieces.hook(world, 4070.0, -820.0)
	WorldPieces.hook(world, 5920.0, -1000.0)
	WorldPieces.hook(world, 6560.0, -1000.0)
	# gárgolas para el sigilo depredador, cada una sobre una chimenea de
	# ladrillo anclada al tejado del almacén que tiene debajo
	for g in [[4300.0, -1080.0, 1], [5420.0, -820.0, -1], [6250.0, -1270.0, -1]]:
		var gg: Gargoyle = WorldPieces.gargoyle(world, float(g[0]), float(g[1]), int(g[2]))
		gg.support = _roof_y_at(float(g[0])) - float(g[1])
	# canal de vertidos bajo los tejados
	pool = P.ChemPool.new()
	pool.position = Vector2(POOL_A, 0)
	pool.width = POOL_B - POOL_A
	world.add_child(pool)
	# vapor en los tejados y el foco que barre desde el último
	for p in [[4330.0, -820.0, 0.8], [5460.0, -560.0, 2.2]]:
		var v := P.SteamVent.new()
		v.position = Vector2(float(p[0]), float(p[1]))
		v.phase = float(p[2])
		v.length = 300.0
		world.add_child(v)
		vents.append(v)
	var s2 := P.AceSearchlight.new()
	s2.position = Vector2(6050.0, -1060.0)
	s2.a_from = deg_to_rad(158.0)
	s2.a_to = deg_to_rad(204.0)
	s2.reach = 1500.0
	s2.speed = 0.4
	s2.phase = 1.0
	s2.spotted.connect(_on_spotted.bind(2))
	world.add_child(s2)
	lights.append(s2)
	for x in [3560.0, 5410.0]:
		var l := WorldPieces.lamp(world, x, -1000.0 if x < 4000.0 else -800.0, 300.0, true, 90.0)
		l.color = Color(1.0, 0.55, 0.35)
		l.faulty = true
	# la escotilla de mantenimiento de la Torre de Mezclas
	hatch = StoryPoint.new()
	hatch.label = "Forzar la escotilla de mantenimiento"
	hatch.hold = 1.0
	hatch.position = Vector2(HATCH_X, -1000.0)
	hatch.marker_offset = Vector2(0, -260)
	hatch.enabled = false
	hatch.used.connect(_play_outro)
	world.add_child(hatch)
	var ha := HatchArt.new()
	ha.position = Vector2(HATCH_X, -1000.0)
	world.add_child(ha)


func _clue(id: String, look_: String, pos: Vector2) -> P.EvidenceClue:
	var c := P.EvidenceClue.new()
	c.clue_id = id
	c.look = look_
	c.position = pos
	c.on_scanned = _on_clue_scanned
	c.enabled = false
	world.add_child(c)
	return c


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
	# límites de navegación: los del patio no pasan del canal de vertidos y los
	# de los tejados no se tiran de su azotea
	e.avoid_ledges = true
	if y < -10.0:
		e.set_collision_mask_value(5, true)   # se sostienen en las azoteas (plataformas)
	if y > -10.0:
		e.nav_max_x = POOL_A - 90.0
	else:
		for r in ROOFS:
			if x >= float(r[0]) and x <= float(r[0]) + float(r[1]):
				e.nav_min_x = float(r[0]) + 40.0
				e.nav_max_x = float(r[0]) + float(r[1]) - 40.0
	e.enemy_neutralized.connect(_on_guard_down.bind(e))
	e.alerted.connect(_on_alert)
	return e


func _build_guards() -> void:
	yard = [
		_guard("ch7a_y1", 1000.0, 0.0, Thug.Kind.THUG, "pipe", 560.0, 1560.0, false, 1),
		_guard("ch7a_y2", 2500.0, 0.0, Thug.Kind.ARMED, "", 2050.0, 2800.0, false, -1),
		_guard("ch7a_y3", 3150.0, 0.0, Thug.Kind.BRUTE, "", 3150.0, 3150.0, true, -1),
	]
	snipers = [
		_guard("ch7a_s1", 4250.0, -820.0, Thug.Kind.ARMED, "", 4080.0, 4480.0, false, -1),
		_guard("ch7a_s2", 5400.0, -560.0, Thug.Kind.ARMED, "", 5180.0, 5640.0, false, 1),
		_guard("ch7a_s3", 6150.0, -1000.0, Thug.Kind.ARMED, "", 6150.0, 6150.0, true, -1),
		_guard("ch7a_s4", 6400.0, -1000.0, Thug.Kind.BRUTE, "", 6000.0, 6560.0, false, -1),
	]


# =================================================================== guion

func _play_intro() -> void:
	var C = CinematicManager
	busy = true
	player.global_position = Vector2(START_X, 0)
	player.facing = 1
	player.visible = false
	await C.begin(camera, player, {"black": true})
	await C.camera_cut(Vector2(1900.0, -820.0), 0.5)
	C.caption("ACE CHEMICALS · PERÍMETRO INDUSTRIAL", "23:40 HRS · Veinte minutos para la medianoche")
	await C.fade_in(0.4)
	C.sfx("thunder", -4.0)
	flash_sky(0.8)
	await C.camera_to(Vector2(2350.0, -900.0), 0.6, 2.0)
	screen.countdown = "00:20:00"
	C.sfx("hack", -4.0)
	await C.line("ENYGMA_ACE", "Buenas noches, Gotham. A medianoche, en todas vuestras pantallas: la respuesta a la pregunta que esta ciudad se hace desde hace apenas unas semanas. ¿Quién es el murciélago?", "sonrisa")
	await C.line("ENYGMA_ACE", "No cambiéis de canal. Bueno, podéis intentarlo.", "sonrisa")
	C.sfx("radio", -6.0)
	await C.line("GORDON_ACE_RADIO", "Tengo seis patrullas en la verja y un helicóptero sin permiso para sobrevolar. Hay catorce operarios del turno de noche ahí dentro. Si entramos a la fuerza…", "preocupado")
	# Batman aterriza junto a la valla, bajo la lluvia
	player.global_position = Vector2(START_X, 0)
	player.visible = true
	await C.camera_to(Vector2(START_X + 260.0, -260.0), 1.0, 1.4)
	C.sfx("land", -2.0)
	C.shake(3.0, 0.2)
	await C.line("BATMAN_TRAJE", "No entréis. Mantén a tus hombres en la verja, Jim.", "serio")
	await C.line("GORDON_ACE_RADIO", "Llevo toda la noche esperando oír eso. Y odiándolo. Por cierto, me sigue doliendo la mandíbula.", "neutral")
	await C.line("ALFRED", "Señor, la emisión saldrá por la antena de la sala de control, sobre la pasarela central. Y la torre de mezclas lleva una hora subiendo de temperatura.", "preocupado")
	await C.line("BATMAN_TRAJE", "Nygma no ha venido a Ace Chemicals solo por las antenas. Primero, el patio. Quiero saber qué ha traído.", "analiza")
	C.hide_dialogue()
	await C.camera_to(player.global_position + Vector2(240, -190), 1.0, 0.8)
	await C.end()
	busy = false
	_start_yard()


func _start_yard() -> void:
	stage = 1
	_checkpoint = Vector2(START_X, 0)
	for c in clues:
		if not (c as InteractableTypes.Clue).scanned:
			(c as Node).set("enabled", true)
	MissionManager.set_objective("El patio de Ace Chemicals", "Analiza las pistas del patio con la Visión Detective (0/4)", "Opcional: que el foco no te descubra")
	hud.det_counter = "PISTAS: %d/4" % _clues_done()
	hud.hint("%s Visión Detective · %s humo ciega el foco" % [InputSetup.label_for("detective"), InputSetup.label_for("gadget_next")])
	_save_cp(1)


func _on_clue_scanned(id: String) -> void:
	var info: Dictionary = GameState.CLUES.get(id, {})
	hud.show_analysis(String(info.get("title", "")), String(info.get("text", "")))
	var n: int = _clues_done()
	MissionManager.update_detail("Analiza las pistas del patio con la Visión Detective (%d/4)" % n)
	hud.det_counter = "PISTAS: %d/4" % n
	if n == 2:
		DialogueManager.say("ENYGMA", "¿Rebuscando en mi basura? Qué poco elegante. Aunque reconozco que es tu especialidad.")
	if n >= 4 and stage == 1:
		get_tree().create_timer(2.2).timeout.connect(_start_deduction)


func _clues_done() -> int:
	var n: int = 0
	for c in clues:
		if (c as InteractableTypes.Clue).scanned:
			n += 1
	return n


func _start_deduction() -> void:
	if stage != 1:
		return
	player.lock(true)
	hud.show_deduction(
		"DEDUCCIÓN · ¿Qué prepara Enygma en Ace Chemicals?",
		PackedStringArray([
			"Un robo: vaciar las cisternas y vender los compuestos al mejor postor.",
			"La sobrecarga de la Torre de Mezclas: liberar una nube tóxica sobre Gotham mientras emite su revelación, con el turno de noche como rehenes.",
			"Volar la planta para borrar las pruebas de su guarida bajo la comisaría.",
		]),
		1,
		_on_deduction)


func _on_deduction(correct: bool) -> void:
	_tries += 1
	if not correct:
		hud.show_analysis("No encaja", "Relee las pistas: compuestos desviados a la torre, una válvula de seguridad precintada con su «?», fibra hasta la antena y operarios maniatados.")
		get_tree().create_timer(2.6).timeout.connect(_start_deduction)
		return
	player.lock(false)
	GameState.add_intelligence(2 if _tries == 1 else 1)
	GameState.flags["ch7_deduccion"] = true
	MissionManager.complete_current()
	_play_deduction()


func _play_deduction() -> void:
	var C = CinematicManager
	busy = true
	await C.begin(camera, player)
	await C.camera_to(Vector2(1900.0, -700.0), 0.75, 1.2)
	await C.line("BATMAN_TRAJE", "Compuestos clorados desviados a la Torre de Mezclas. Las válvulas de seguridad, precintadas. Y la chimenea apunta al centro.", "analiza")
	await C.line("BATMAN_TRAJE", "No le basta con decirle a Gotham quién soy. Quiere que la ciudad lo escuche con la nube encima.", "serio")
	await C.line("ALFRED", "Un acertijo con público cautivo. Muy propio de él, señor. Los operarios estarán en los vestuarios del ala norte: Gordon puede sacarlos si usted le despeja el camino.", "preocupado")
	C.sfx("radio", -6.0)
	await C.line("GORDON_ACE_RADIO", "Si los francotiradores de los tejados caen, entro por el ala norte. Dame una señal.", "serio")
	await C.line("BATMAN_TRAJE", "La tendrás. Voy por arriba.", "serio")
	C.hide_dialogue()
	await C.camera_to(Vector2(4600.0, -900.0), 0.6, 1.6)
	await C.camera_to(player.global_position + Vector2(240, -200), 1.0, 1.0)
	await C.end()
	busy = false
	_start_roofs()


func _start_roofs() -> void:
	stage = 2
	_checkpoint = Vector2(ROOF_X - 40.0, 0)
	_alarm = false
	AudioManager.set_music_state("explore")
	hud.det_counter = ""
	MissionManager.set_objective("Los tejados de la planta", "Neutraliza a los francotiradores de los tejados", "Opcional: que nadie dé la alarma")
	MissionManager.track_enemies(snipers, "Francotiradores neutralizados", _on_snipers_done)
	hud.hint("%s Batgarra · mantén %s en el aire: planear" % [InputSetup.label_for("grapple"), InputSetup.label_for("jump")])
	_save_cp(2)


func _on_snipers_done() -> void:
	if stage != 2:
		return
	stage = 3
	MissionManager.complete_current()
	AudioManager.set_music_state("tension")
	if not _alarm:
		GameState.add_intelligence(1)
		hud.toast_msg("TEJADOS DESPEJADOS SIN DAR LA ALARMA · INT +1")
	_checkpoint = Vector2(5960.0, -1000.0)
	hatch.enabled = true
	MissionManager.set_objective("La Torre de Mezclas", "Entra por la escotilla de mantenimiento")
	DialogueManager.say("BATMAN", "Gordon. Los tejados están limpios. Ala norte.")
	DialogueManager.say("GORDON", "Recibido. Entramos a por los operarios. Y tú… no dejes que ese loco abra la boca.")
	_save_cp(3)


func _on_spotted(which: int) -> void:
	if busy or _failing or CinematicManager.active:
		return
	var group: Array = yard if which == 1 else snipers
	for e in group:
		var th: Thug = e
		if is_instance_valid(th) and not th.is_down() and th.is_physics_processing():
			th.hear_noise(player.global_position, 99999.0, "foco")
	if not _hinted.has("foco%d" % which):
		_hinted["foco%d" % which] = true
		DialogueManager.say("ENYGMA", "¡Sonríe, que sales en la tele! Bueno… todavía no. A medianoche.")
	_on_alert()


func _on_alert() -> void:
	if _alarm or (stage != 1 and stage != 2):
		return
	_alarm = true
	AudioManager.set_music_state("combat")


func _on_guard_down(silent: bool, e: Thug) -> void:
	GameState.add_fear(5.0 if silent else 3.0)
	if not e in snipers:
		return
	var alive: Array = []
	for g in snipers:
		if is_instance_valid(g) and not (g as Thug).is_down():
			alive.append(g)
	if alive.size() > 0 and alive.size() <= 2:
		for g in alive:
			var th: Thug = g
			if not th.nervous:
				th.become_nervous(e.global_position)
				th.bark("nervous")
	if alive.size() == 1 and not _alarm:
		DialogueManager.say("MERCENARIO", "¿Torre dos? ¿Torre tres? …Responded, maldita sea. Nygma dijo que el murciélago entraría por la verja.")


func _play_outro() -> void:
	if stage != 3:
		return
	stage = 4
	var C = CinematicManager
	busy = true
	await C.begin(camera, player)
	await C.camera_to(Vector2(HATCH_X - 60.0, -1180.0), 1.0, 1.0)
	C.sfx("hack", -4.0)
	await C.wait(0.4)
	C.sfx("elevator", -6.0)
	await C.line("ENYGMA_ACE", "¿La escotilla de mantenimiento? Predecible. Elegante, pero predecible. Pasa, pasa: la torre te está esperando… y está de muy mal humor.", "sonrisa")
	await C.line("ALFRED", "Las lecturas de la torre se disparan, señor. Lo que sea que vaya a hacer, va a hacerlo ahora.", "preocupado")
	await C.line("BATMAN_TRAJE", "Entonces llego a tiempo.", "serio")
	C.hide_dialogue()
	player.cine_pose = "kneel"
	await C.wait(0.6)
	await C.fade_out(0.5)
	GameState.flags.erase("ch7a_cp")
	CampaignManager.cover()
	await C.end()
	finish_part()


## Continuar la partida desde un tramo ya alcanzado.
func _quick_start(cp: int) -> void:
	for c in clues:
		(c as InteractableTypes.Clue).scanned = true
		(c as Node).set("enabled", false)
	for e in yard:
		(e as Thug).set_ko_immediate()
	_clock = 80.0   # la cuenta atrás sigue donde iba (unos 12 minutos)
	if cp >= 3:
		for e in snipers:
			(e as Thug).set_ko_immediate()
		player.global_position = Vector2(5960.0, -1000.0)
		stage = 2
		_on_snipers_done()
	else:
		player.global_position = Vector2(ROOF_X - 40.0, 0)
		_start_roofs()
	_safe_pos = player.global_position
	camera.snap_to_target()
	hud.fade_from_black(0.6)
	hud.toast_msg("PUNTO DE CONTROL")


func _save_cp(n: int) -> void:
	GameState.flags["ch7a_cp"] = n
	CampaignManager.save_checkpoint()


# =================================================================== bucle

func level_process(delta: float) -> void:
	# cuenta atrás de la emisión en la pantalla de la fachada
	if stage >= 1 and stage <= 3:
		_clock += delta
		var left: int = maxi(60, 20 * 60 - int(_clock * 6.0))   # 1 s de juego = 6 s del reloj
		screen.countdown = "00:%02d:%02d" % [left / 60, left % 60]
	if CinematicManager.active or busy or _failing:
		return
	var pp: Vector2 = player.global_position
	for s in lights:
		(s as P.AceSearchlight).watch(player, delta)
	for v in vents:
		if (v as P.SteamVent).hits(player):
			player.receive_attack(10, v, "melee")
			FX.burst(world, pp + Vector2(0, -90), Color(0.8, 0.86, 0.7, 0.5), 10, 200.0, 0.5, 8.0, -40.0)
	# un mercenario que acaba en el canal queda fuera de combate al instante
	for g in yard + snipers:
		if is_instance_valid(g) and (g as Node2D).visible and pool.touches(g):
			_dissolve(g)
	# canal de vertidos: quema y devuelve al último punto seguro
	_pool_cd = maxf(0.0, _pool_cd - delta)
	if player.is_on_floor() and not pool.touches(player):
		_safe_pos = pp
	elif _pool_cd <= 0.0 and pool.touches(player):
		_pool_cd = 1.2
		_fall_in_pool()
	if stage == 2 and not _hinted.has("planeo") and pp.x > 4300.0 and pp.y < -700.0:
		_hinted["planeo"] = true
		DialogueManager.say("ALFRED", "El siguiente tejado está demasiado lejos para saltar, señor. La capa, por favor: el canal de abajo no perdona.")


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


func _on_player_died() -> void:
	if _failing or stage >= 4:
		return
	_failing = true
	busy = true
	DialogueManager.clear()
	DialogueManager.say("ENYGMA", "¿Ya está? ¿El gran detective, derrotado por un patio? Otra vez. Y esta vez, piensa.")
	await get_tree().create_timer(1.4).timeout
	await hud.fade_to_black(0.6)
	director.clear()
	GameState.heal_full()
	GameState.break_combo()
	var group: Array = yard if stage == 1 else snipers
	for e in group:
		if is_instance_valid(e) and not (e as Thug).is_down():
			(e as Thug).reset_to_start()
	if stage == 2:
		_alarm = false
		MissionManager.track_enemies(snipers, "Francotiradores neutralizados", _on_snipers_done)
	for s in lights:
		(s as P.AceSearchlight).reset()
	player.revive_at(_checkpoint)
	_safe_pos = _checkpoint
	camera.snap_to_target()
	hud.fade_from_black(0.8)
	hud.toast_msg("REINTENTO · PUNTO DE CONTROL")
	AudioManager.set_music_state("explore" if stage == 2 else "tension")
	await get_tree().create_timer(0.6).timeout
	_failing = false
	busy = false


# =================================================================== piezas

## Escotilla de mantenimiento en el tejado de la torre.
class HatchArt:
	extends Node2D

	func _ready() -> void:
		z_index = 2

	func _draw() -> void:
		draw_rect(Rect2(-60, -26, 120, 26), Color("#20252c"))
		draw_rect(Rect2(-50, -22, 100, 18), Color("#14171b"))
		for k in 5:
			draw_line(Vector2(-44 + k * 22, -20), Vector2(-44 + k * 22, -6), Color("#2d333b"), 3.0)
		draw_rect(Rect2(-60, -26, 120, 26), Color(0.79, 0.63, 0.29, 0.4), false, 2.0)
		draw_string(UIKit.mono_font(), Vector2(-56, -34), "TORRE DE MEZCLAS · ACCESO 7", HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Color(0.79, 0.63, 0.29, 0.45))
