extends ChapterLevel
## CAPÍTULO 4 · ACTO 4A — INFILTRACIÓN EN EL PUERTO, MUELLE 14 (02:40 HRS).
## Batman deja el Batmóvil en las sombras y entra en el puerto de Gotham, donde
## los hombres de Oswald Cobblepot cargan un envío de armas. Nivel depredador
## amplio con grúas, pilas de contenedores, focos y guardias armados:
##   1. Patio de contenedores: siete vigilantes (fusiles, tuberías y un
##      acorazado) bajo los focos. Atalayas en las grúas, derribos silenciosos,
##      derribos desde arriba y un generador para apagar los focos. Cada caído
##      dispara el miedo de los que quedan.
##   2. El cargamento: tres pruebas con la Visión Detective y una deducción:
##      las armas salen del depósito de pruebas del GCPD.
##   3. Las grúas del Muelle 14: tiradores en las pasarelas, un acorazado y
##      focos sobre el último tramo antes del Almacén 14.
##   4. Asomarse al Almacén 14: Cobblepot está dentro (enlaza con el Acto 4B).

const GOLD := Color("#C9A24B")
const RED := Color("#DC2626")
const STEEL := Color("#8FB3C4")

const YARD_X := 800.0
const PIER_X := 4380.0
const GATE_X := 5420.0
const CRANE_ZONE_X := 5600.0
const WH_X := 8560.0
const LEVEL_R := 9500.0

var stage: int = 0   # 0 intro · 1 patio · 2 pruebas · 3 grúas · 4 almacén · 5 salida
var yard: Array = []
var cranes_group: Array = []
var gate: SolidBlock
var door_point: StoryPoint
var clues: Array = []
var yard_lamps: Array = []
var crane_lamps: Array = []
var _checkpoint := Vector2(260, -430)
var _failing: bool = false
var _alarm: bool = false
var _alarm2: bool = false
var _deduction_tries: int = 0
var _down_count: Dictionary = {}


func _ready() -> void:
	area_name = "MUELLE 14 · PUERTO DE GOTHAM · 2012"
	setup_base(-120.0, LEVEL_R, Color(0.36, 0.41, 0.53))
	build_storm_sky(Vector2(0.3, 0.14))
	build_skylines([
		[0.08, Color("#090c13"), 520.0, 1100.0, 0.05, 401, true],
		[0.22, Color("#0b0f17"), 420.0, 860.0, 0.07, 409, false],
	])
	var harbor := HarborBackdrop.new()
	harbor.from_x = -1600.0
	harbor.to_x = LEVEL_R + 1600.0
	world.add_child(harbor)
	fog(Rect2(-1600, -1500, LEVEL_R + 3200.0, 1560), -8, 0.42, Color(0.36, 0.43, 0.54, 0.55), 2.2)
	build_ground(Color("#17191e"), Color("#020305"), true)
	_build_entry()
	_build_yard()
	_build_pier()
	_build_crane_zone()
	_build_warehouse()
	build_player("batman", _checkpoint)
	frame_street_camera()
	player.armor_mul = 0.6
	_build_guards()
	fog(Rect2(-1600, -420, LEVEL_R + 3200.0, 470), 6, 0.3, Color(0.45, 0.52, 0.6, 0.32), 4.0)
	add_rain(1200, Color(0.68, 0.76, 0.86, 0.3), 16, 1.0)
	add_rain(600, Color(0.5, 0.58, 0.7, 0.15), -6, 0.6)
	add_splash()
	lightning = true
	build_ui()
	GameState.usable_gadgets = ["disco", "humo"]
	GameState.gadget_index = 0
	GameState.smoke_charges = maxi(GameState.smoke_charges, 3)
	player.died.connect(_on_player_died)
	AudioManager.set_music_state("tension")
	AudioManager.set_rain(true, -8.0)
	_play_intro()


# =================================================================== escenario

func _build_entry() -> void:
	# almacén de entrada: Batman llega por la azotea
	WorldPieces.building(world, -120, 640, -420, "warehouse", true, 421)
	_ladder(560.0, 420.0, -70.0)
	WorldPieces.gargoyle(world, 470, -420, 1)


func _stack(x: float, w: float, levels: int) -> void:
	for i in levels:
		WorldPieces.block(world, x, -250.0 * i, Vector2(w, 250), "container")
	# la Batgarra deja a Batman de pie sobre la pila
	WorldPieces.hook(world, x, -250.0 * levels)


func _build_yard() -> void:
	# pilas de contenedores separadas por pasillos: abajo patrullan, arriba
	# vigilan los tiradores; la Batgarra sube a Batman a cada pila
	_stack(1000.0, 300.0, 1)
	_stack(1700.0, 340.0, 2)
	_stack(2600.0, 340.0, 2)
	_stack(3500.0, 300.0, 1)
	_stack(4100.0, 340.0, 2)
	WorldPieces.block(world, 2830, 0, Vector2(120, 110), "crate", true)
	# grúas pórtico con su pieza de carga colgando (atalayas)
	for c in [[2150.0, -700.0], [3500.0, -760.0]]:
		var cr := Crane.new()
		cr.position = Vector2(float(c[0]), 0)
		cr.hook_y = float(c[1])
		world.add_child(cr)
		WorldPieces.gargoyle(world, float(c[0]), float(c[1]), 1, "beam")
	# focos sobre los pasillos
	for x in [1340.0, 2150.0, 3120.0]:
		var l := WorldPieces.lamp(world, x, 0, 540.0, false, 580.0)
		l.color = Color(0.86, 0.92, 1.0)
		l.light.color = l.color
		l.energy = 1.5
		yard_lamps.append(l)
	# generador de los focos (corta los dos primeros)
	var fb := InteractableTypes.FuseBox.new()
	fb.position = Vector2(1960, 0)
	fb.label = "Sabotear el generador de los focos"
	fb.lamps = [yard_lamps[0], yard_lamps[1]]
	fb.on_cut = func() -> void:
		DialogueManager.say("ALFRED", "Medio patio a oscuras. Ahora mismo deben de estar preguntándose quién no ha pagado la factura.")
	world.add_child(fb)
	_document("doc_muelle14", Vector2(2600, -500))


func _build_pier() -> void:
	# el cargamento en el borde del muelle: tres pruebas
	WorldPieces.block(world, 4560, 0, Vector2(150, 110), "cache", true)
	WorldPieces.block(world, 4900, 0, Vector2(180, 120), "cache", true)
	var lamp := WorldPieces.lamp(world, 4740, 0, 420.0, false, 420.0)
	lamp.color = Color(1.0, 0.82, 0.55)
	lamp.light.color = lamp.color
	lamp.faulty = true
	clues.append(_clue("manifiesto_gcpd", "papers", Vector2(4470, 0), Vector2(0, -20)))
	clues.append(_clue("fusiles_gcpd", "rifle", Vector2(4760, 0), Vector2(0, -20)))
	clues.append(_clue("radio_gcpd", "radio", Vector2(5120, 0), Vector2(0, -20)))
	for c in clues:
		(c as Interactable).enabled = false
	gate = WorldPieces.block(world, GATE_X, 0, Vector2(70, 900), "gate")


func _build_crane_zone() -> void:
	# pasarelas de las grúas con tiradores
	WorldPieces.platform(world, 5980, -360, 520, "catwalk")
	_ladder(5940.0, 360.0, 90.0)
	WorldPieces.platform(world, 7080, -360, 520, "catwalk")
	_ladder(7640.0, 360.0, -90.0)
	_stack(6800.0, 260.0, 1)   # hueco de 170 px a cada lado para bajar al generador
	_stack(8180.0, 300.0, 2)
	WorldPieces.block(world, 6300, 0, Vector2(130, 100), "crate", true)
	WorldPieces.block(world, 7420, 0, Vector2(120, 110), "crate", true)
	var cr := Crane.new()
	cr.position = Vector2(6740, 0)
	cr.hook_y = -720.0
	world.add_child(cr)
	WorldPieces.gargoyle(world, 6740, -720, -1, "beam")
	WorldPieces.hook(world, 6000, -360)
	WorldPieces.hook(world, 7590, -360)
	for x in [6200.0, 7820.0]:
		var l := WorldPieces.lamp(world, x, 0, 520.0, false, 560.0)
		l.color = Color(0.86, 0.92, 1.0)
		l.light.color = l.color
		l.energy = 1.5
		crane_lamps.append(l)
	var fb := InteractableTypes.FuseBox.new()
	fb.position = Vector2(6480, 0)
	fb.label = "Sabotear el generador de las grúas"
	fb.lamps = crane_lamps.duplicate()
	world.add_child(fb)


func _build_warehouse() -> void:
	var wh := WorldPieces.building(world, WH_X, LEVEL_R - WH_X + 40.0, -560, "warehouse", true, 414)
	wh.z_index = -3
	var sign := WarehouseSign.new()
	sign.position = Vector2(WH_X + 260.0, -470)
	world.add_child(sign)
	WorldPieces.gargoyle(world, WH_X + 40.0, -560, -1)
	door_point = StoryPoint.new()
	door_point.position = Vector2(WH_X + 180.0, 0)
	door_point.label = "Asomarse al Almacén 14"
	door_point.reach = 150.0
	door_point.marker_offset = Vector2(0, -240)
	door_point.enabled = false
	world.add_child(door_point)
	door_point.used.connect(_play_outro)


func _ladder(x: float, h: float, top_off: float) -> FireLadder:
	var l := FireLadder.new()
	l.position = Vector2(x, 0)
	l.height = h
	l.top_offset = top_off
	world.add_child(l)
	return l


func _document(id: String, pos: Vector2) -> void:
	if id in GameState.documents or not GameState.DOCUMENTS.has(id):
		return
	var d := InteractableTypes.Document.new()
	d.doc_id = id
	d.position = pos
	world.add_child(d)


func _clue(id: String, look_: String, pos: Vector2, anchor_: Vector2) -> InteractableTypes.Clue:
	var c := InteractableTypes.Clue.new()
	c.clue_id = id
	c.look = look_
	c.position = pos
	c.anchor = anchor_
	c.on_scanned = _on_clue_scanned
	world.add_child(c)
	return c


func _guard(id: String, x: float, y: float, kind_: Thug.Kind, weapon_: String, pmin: float, pmax: float, post_: bool, face: int, display: String) -> Thug:
	var e := Thug.new()
	e.enemy_id = id
	e.kind = kind_
	e.weapon = weapon_
	e.display_name = display
	# la ruta se da en coordenadas del mundo; el Thug la guarda relativa a su inicio
	e.patrol_min = pmin - x
	e.patrol_max = pmax - x
	e.post = post_
	e.post_facing = face
	e.position = Vector2(x, y)
	world.add_child(e)
	e.setup_refs(player, director)
	e.enemy_neutralized.connect(_on_guard_down.bind(e))
	return e


func _build_guards() -> void:
	yard = [
		_guard("ch4_p1", 1340.0, 0.0, Thug.Kind.ARMED, "", 1340.0, 1340.0, true, -1, "Vigilante armado"),
		_guard("ch4_p2", 1950.0, 0.0, Thug.Kind.THUG, "pipe", 1950.0, 2380.0, false, 1, "Estibador de Cobblepot"),
		_guard("ch4_p3", 1700.0, -500.0, Thug.Kind.ARMED, "", 1700.0, 1700.0, true, -1, "Tirador en los contenedores"),
		_guard("ch4_p4", 3250.0, 0.0, Thug.Kind.ARMED, "", 3250.0, 3250.0, true, -1, "Vigilante armado"),
		_guard("ch4_p5", 3790.0, 0.0, Thug.Kind.THUG, "knife", 3790.0, 3790.0, true, -1, "Estibador de Cobblepot"),
		_guard("ch4_p6", 4100.0, -500.0, Thug.Kind.ARMED, "", 4100.0, 4100.0, true, -1, "Tirador en los contenedores"),
		_guard("ch4_p7", 2940.0, 0.0, Thug.Kind.BRUTE, "", 2940.0, 3180.0, false, 1, "Capataz acorazado"),
	]
	cranes_group = [
		_guard("ch4_g1", 6250.0, -360.0, Thug.Kind.ARMED, "", 6030.0, 6460.0, false, 1, "Tirador de la pasarela"),
		_guard("ch4_g2", 7350.0, -360.0, Thug.Kind.ARMED, "", 7120.0, 7560.0, false, -1, "Tirador de la pasarela"),
		_guard("ch4_g3", 6000.0, 0.0, Thug.Kind.THUG, "bat", 5700.0, 6200.0, false, 1, "Estibador de Cobblepot"),
		_guard("ch4_g4", 7100.0, 0.0, Thug.Kind.BRUTE, "", 7100.0, 7100.0, true, -1, "Capataz acorazado"),
		_guard("ch4_g5", 7820.0, 0.0, Thug.Kind.ARMED, "", 7820.0, 7820.0, true, -1, "Vigilante del almacén"),
	]
	for e in yard:
		(e as Thug).alerted.connect(_on_alert.bind(1))
	for e in cranes_group:
		(e as Thug).alerted.connect(_on_alert.bind(3))
		# la segunda zona no despierta hasta que Batman cruza la verja
		(e as Thug).set_physics_process(false)


# =================================================================== guion · llegada

func _play_intro() -> void:
	var C = CinematicManager
	busy = true
	await C.begin(camera, player, {"black": true})
	await C.camera_cut(Vector2(2300, -620), 0.62)
	C.caption("MUELLE 14 · PUERTO DE GOTHAM", "02:40 HRS · El cargamento de Oswald Cobblepot")
	await C.fade_in(2.6)
	C.sfx("thunder", -10.0)
	await C.camera_to(Vector2(2300, -420), 0.6, 3.0)
	await C.line("ALFRED", "El Batmóvil está a cubierto detrás de los silos, señor. A su izquierda, el patio de contenedores; al fondo, el Almacén 14.", "neutral")
	C.scan(true)
	for i in yard.size():
		var e: Thug = yard[i]
		var lbl: String = "ARMADO" if e.kind == Thug.Kind.ARMED else ("ACORAZADO" if e.kind == Thug.Kind.BRUTE else "VIGILANTE")
		C.mark(e, lbl, RED if e.kind == Thug.Kind.ARMED else GOLD, i % 2)
	await C.line("BATMAN_TRAJE", "Siete hombres. Cuatro fusiles. Dos tiradores encima de los contenedores y focos en las grúas.", "analiza")
	await C.line("ALFRED", "Y ni un solo coche patrulla en todo el puerto. Para ser el muelle con más denuncias de Gotham, la policía lo tiene muy descuidado.", "sarcastico")
	await C.line("BATMAN_TRAJE", "No es descuido. Es un contrato.", "serio")
	C.clear_marks()
	C.scan(false)
	await C.camera_to(player.global_position + Vector2(160, -160), 1.15, 2.2)
	await C.line("ALFRED", "Entonces rescíndalo con discreción. Si alguien da la voz de alarma, Cobblepot sacará la mercancía por mar antes de que usted llegue al almacén.", "preocupado")
	await C.line("BATMAN_TRAJE", "Nadie va a dar la alarma. Que tengan miedo de la oscuridad.", "serio")
	C.hide_dialogue()
	await C.end()
	busy = false
	stage = 1
	AudioManager.set_music_state("explore")
	MissionManager.set_objective("Infiltración en el Puerto", "Neutraliza a los vigilantes del patio de contenedores", "Opcional: que nadie dé la alarma")
	MissionManager.track_enemies(yard, "Vigilantes neutralizados", _on_yard_done)
	hud.hint("%s Batgarra a grúas y contenedores · %s derribo silencioso por la espalda o desde una atalaya · %s Visión Detective" % [
		InputSetup.label_for("grapple"), InputSetup.label_for("takedown"), InputSetup.label_for("detective")])


func level_process(_delta: float) -> void:
	if CinematicManager.active or busy:
		return
	var px: float = player.global_position.x
	if stage == 3 and px > GATE_X + 120.0 and not _alarm2 and cranes_group.size() > 0 and not (cranes_group[0] as Thug).is_physics_processing():
		for e in cranes_group:
			(e as Thug).set_physics_process(true)
		_checkpoint = Vector2(GATE_X + 200.0, 0)
		DialogueManager.say("ALFRED", "Tiradores en las pasarelas de las grúas, señor. El generador de los focos está entre los dos brazos.")


## Cada caído alimenta el miedo de los que quedan (sistema de miedo).
func _on_guard_down(silent: bool, e: Thug) -> void:
	GameState.add_fear(5.0 if silent else 3.0)
	var group: Array = yard if e in yard else cranes_group
	var key: int = 1 if group == yard else 3
	var alive: Array = []
	for g in group:
		if is_instance_valid(g) and not (g as Thug).is_down():
			alive.append(g)
	_down_count[key] = group.size() - alive.size()
	if alive.size() > 0 and alive.size() <= int(ceil(group.size() * 0.5)):
		for g in alive:
			var th: Thug = g
			if not th.nervous:
				th.become_nervous(e.global_position)
				th.bark("nervous")
	if alive.size() == 2 and key == 1 and not _alarm:
		DialogueManager.say("ESCOLTA", "¿Hola? ¿Rocco? ¡Contesta! …Esto no me gusta nada.")


func _on_alert(zone: int) -> void:
	if zone == 1 and (_alarm or stage != 1):
		return
	if zone == 3 and (_alarm2 or stage != 3):
		return
	if zone == 1:
		_alarm = true
	else:
		_alarm2 = true
	AudioManager.set_music_state("combat")
	DialogueManager.say("ALFRED", "Le han visto. Rompa la línea de tiro: detrás de los contenedores los fusiles no sirven de nada.")


func _on_yard_done() -> void:
	if stage != 1:
		return
	stage = 2
	MissionManager.complete_current()
	AudioManager.set_music_state("explore")
	_checkpoint = Vector2(PIER_X - 80.0, 0)
	if not _alarm:
		GameState.add_intelligence(1)
		hud.toast_msg("PATIO DESPEJADO SIN DAR LA ALARMA · INT +1")
		DialogueManager.say("ALFRED", "Ni una alarma. Los dos últimos temblaban tanto que casi se desarman solos.")
	else:
		DialogueManager.say("ALFRED", "Patio despejado. Ruidoso, pero el barco sigue amarrado.")
	for c in clues:
		(c as Interactable).enabled = true
	MissionManager.set_objective("El cargamento", "Analiza el envío del muelle con la Visión Detective (0/3)")
	hud.hint("%s Visión Detective · mantén %s sobre cada prueba para analizarla" % [InputSetup.label_for("detective"), InputSetup.label_for("interact")])


# =================================================================== pruebas y deducción

func _on_clue_scanned(id: String) -> void:
	var info: Dictionary = GameState.CLUES.get(id, {})
	hud.show_analysis(String(info.get("title", "")), String(info.get("text", "")))
	var n: int = 0
	for c in clues:
		if (c as InteractableTypes.Clue).scanned:
			n += 1
	MissionManager.update_detail("Analiza el envío del muelle con la Visión Detective (%d/3)" % n)
	if n >= 3 and stage == 2:
		get_tree().create_timer(2.2).timeout.connect(_start_deduction)


func _start_deduction() -> void:
	if stage != 2:
		return
	player.lock(true)
	hud.show_deduction(
		"DEDUCCIÓN · ¿De dónde salen las armas de Cobblepot?",
		PackedStringArray([
			"Las roba de un cuartel del ejército y las esconde entre la carga del puerto.",
			"Son armas incautadas por el GCPD: alguien del depósito de pruebas se las vende y la comisaría deja el muelle sin patrullas.",
			"Las fabrica en el Almacén 14 con piezas de contrabando que llegan por mar.",
		]),
		1,
		_on_deduction)


func _on_deduction(correct: bool) -> void:
	_deduction_tries += 1
	if not correct:
		hud.show_analysis("No encaja", "Repasa las pruebas: el sello del albarán, las etiquetas amarillas de los fusiles y lo que dice la radio de la policía.")
		get_tree().create_timer(2.6).timeout.connect(_start_deduction)
		return
	GameState.add_intelligence(2 if _deduction_tries == 1 else 1)
	GameState.flags["ch4_deduccion"] = true
	MissionManager.complete_current()
	_play_deduction()


func _play_deduction() -> void:
	var C = CinematicManager
	busy = true
	await C.begin(camera, player)
	await C.camera_to(Vector2(4800, -220), 1.05, 1.6)
	await C.line("BATMAN_TRAJE", "Albaranes del depósito de pruebas, fusiles con etiquetas del GCPD y una radio en la frecuencia del puerto.", "analiza")
	await C.line("ALFRED", "¿Insinúa que la policía de Gotham le vende a Cobblepot las armas que le incauta?", "preocupado")
	await C.line("BATMAN_TRAJE", "Las incauta, las registra… y se las devuelve a buen precio. Por eso nadie patrulla este muelle.", "ira")
	await C.line("ALFRED", "Encantador. ¿Queda algún policía en esta ciudad que no esté en la nómina del señor Cobblepot?", "sarcastico")
	await C.line("BATMAN_TRAJE", "Uno. La central acaba de ordenar que se ignore su aviso. Teniente Jim Gordon.", "analiza")
	await C.line("ALFRED", "Un hombre honrado en el GCPD. Debe de sentirse muy solo.", "neutral")
	C.hide_dialogue()
	await C.camera_to(Vector2(GATE_X, -300), 0.9, 1.4)
	gate.open()
	C.sfx("hack", -4.0)
	await C.wait(1.0)
	await C.end()
	busy = false
	stage = 3
	_checkpoint = Vector2(GATE_X - 160.0, 0)
	MissionManager.set_objective("Las grúas del Muelle 14", "Neutraliza a los tiradores de las grúas antes de llegar al Almacén 14", "Opcional: apaga los focos de las grúas")
	MissionManager.track_enemies(cranes_group, "Hombres de Cobblepot neutralizados", _on_cranes_done)


func _on_cranes_done() -> void:
	if stage != 3:
		return
	stage = 4
	MissionManager.complete_current()
	AudioManager.set_music_state("tension")
	_checkpoint = Vector2(WH_X - 200.0, 0)
	if not _alarm2:
		GameState.add_intelligence(1)
		hud.toast_msg("GRÚAS DESPEJADAS EN SILENCIO · INT +1")
	DialogueManager.say("ALFRED", "Ya no queda nadie fuera. Cobblepot está dentro del Almacén 14, y por los gritos, no está de buen humor.")
	door_point.enabled = true
	MissionManager.set_objective("El Almacén 14", "Asómate al Almacén 14")


# =================================================================== salida

func _play_outro() -> void:
	if stage != 4:
		return
	stage = 5
	var C = CinematicManager
	busy = true
	await C.begin(camera, player)
	player.cine_pose = ""
	await C.camera_to(Vector2(WH_X + 420.0, -360), 0.95, 2.0)
	C.sfx("hit_heavy", -8.0)
	C.shake(4.0, 0.3)
	await C.line("COBBLEPOT_MUELLE", "¡¿Cómo que no contesta nadie en el patio?! ¡Os pago para vigilar, no para echar la siesta bajo la lluvia!", "ira")
	await C.line("ESCOLTA", "Señor Cobblepot… dicen que hay algo en los tejados. Algo grande.", "miedo")
	await C.line("COBBLEPOT_MUELLE", "¡Lo único grande en este muelle es mi paciencia, y se está acabando! ¡Cargad las cajas en el barco! ¡YA!", "ira")
	await C.camera_to(player.global_position + Vector2(80, -170), 1.2, 1.6)
	await C.line("BATMAN_TRAJE", "Está aquí. En persona.", "serio")
	await C.line("ALFRED", "Oswald Cobblepot no confía su mercancía a nadie. Bien: usted tampoco piensa confiársela a él.", "neutral")
	C.hide_dialogue()
	await C.fade_out(1.4)
	CampaignManager.cover()
	await C.end()
	finish_part()


# =================================================================== muerte

func _on_player_died() -> void:
	if _failing:
		return
	_failing = true
	busy = true
	DialogueManager.clear()
	DialogueManager.say("ALFRED", "¿Señor? …El Kevlar no es un plan, señor. Vuelva a las sombras.")
	await get_tree().create_timer(1.6).timeout
	await hud.fade_to_black(0.6)
	director.clear()
	GameState.heal_full()
	GameState.break_combo()
	var group: Array = yard if stage <= 1 else (cranes_group if stage == 3 else [])
	for e in group:
		if is_instance_valid(e):
			(e as Thug).reset_to_start()
	player.revive_at(_checkpoint)
	camera.snap_to_target()
	hud.fade_from_black(0.8)
	hud.toast_msg("REINTENTO · LOS CAÍDOS SIGUEN EN EL SUELO")
	AudioManager.set_music_state("explore")
	await get_tree().create_timer(0.6).timeout
	if stage == 1:
		_alarm = false
		MissionManager.track_enemies(yard, "Vigilantes neutralizados", _on_yard_done)
	elif stage == 3:
		_alarm2 = false
		MissionManager.track_enemies(cranes_group, "Hombres de Cobblepot neutralizados", _on_cranes_done)
	_failing = false
	busy = false


# =================================================================== arte

## Fondo del puerto: agua negra con reflejos, un carguero atracado y grúas lejanas.
class HarborBackdrop:
	extends Node2D
	var from_x: float = 0.0
	var to_x: float = 1000.0
	var _t: float = 0.0

	func _ready() -> void:
		z_index = -6

	func _process(delta: float) -> void:
		_t += delta
		queue_redraw()

	func _draw() -> void:
		# lámina de agua en el horizonte, entre el muelle y la bahía
		draw_rect(Rect2(from_x, -110, to_x - from_x, 110), Color("#05080d"))
		var x: float = from_x
		var i: int = 0
		while x < to_x:
			var y: float = -96.0 + fmod(float(i) * 37.0, 80.0)
			var w: float = 40.0 + fmod(float(i) * 53.0, 120.0)
			var a: float = 0.06 + 0.05 * sin(_t * 1.6 + float(i))
			draw_line(Vector2(x, y), Vector2(x + w, y), Color(0.56, 0.7, 0.77, a), 2.0)
			x += 90.0
			i += 1
		# cargueros amarrados (siluetas)
		for sx in [1900.0, 6400.0]:
			var hull := PackedVector2Array([Vector2(sx - 900, -110), Vector2(sx + 900, -110), Vector2(sx + 980, -330), Vector2(sx - 960, -330)])
			draw_colored_polygon(hull, Color("#0a0d13"))
			draw_rect(Rect2(sx + 380, -560, 260, 230), Color("#0c1017"))
			draw_rect(Rect2(sx + 430, -640, 60, 80), Color("#0c1017"))
			for k in 6:
				draw_rect(Rect2(sx + 400 + k * 38, -520, 18, 12), Color(0.85, 0.62, 0.32, 0.25 if k % 3 != 1 else 0.05))
			for k in 7:
				draw_rect(Rect2(sx - 820 + k * 170, -420, 150, 90), Color("#0d1118").lightened(0.02 * float(k % 3)))
		# grúas lejanas
		for cx in [800.0, 4600.0, 8800.0]:
			var c := Color("#0b0e14")
			draw_line(Vector2(cx - 60, -110), Vector2(cx - 60, -1150), c, 10.0)
			draw_line(Vector2(cx + 60, -110), Vector2(cx + 60, -1150), c, 10.0)
			draw_line(Vector2(cx - 400, -1150), Vector2(cx + 700, -1150), c, 14.0)
			if int(_t * 1.2 + cx) % 2 == 0:
				draw_circle(Vector2(cx + 700, -1150), 5.0, Color(0.86, 0.15, 0.15, 0.7))


## Grúa pórtico en primer plano: patas, brazo, cabina y la pieza de carga
## colgando del cable (la atalaya es un Gargoyle de estilo «beam»).
class Crane:
	extends Node2D
	var hook_y: float = -700.0
	var _t: float = 0.0

	func _ready() -> void:
		z_index = -2

	func _process(delta: float) -> void:
		_t += delta
		if int(_t * 4.0) % 2 == 0:
			queue_redraw()

	func _draw() -> void:
		var steel := Color("#1d2128")
		var dark := Color("#13161b")
		var top: float = -1300.0
		for lx in [-260.0, 260.0]:
			draw_line(Vector2(lx, 0), Vector2(lx * 0.55, top), steel, 16.0)
		# celosía de las patas
		for k in 8:
			var y0: float = -k * 160.0
			var y1: float = y0 - 160.0
			var w0: float = 260.0 - (260.0 - 143.0) * (-y0 / 1300.0)
			var w1: float = 260.0 - (260.0 - 143.0) * (-y1 / 1300.0)
			draw_line(Vector2(-w0, y0), Vector2(-w1 * 0.95, y1), dark, 4.0)
			draw_line(Vector2(-w0, y0), Vector2(w1, y1), dark, 3.0)
			draw_line(Vector2(w0, y0), Vector2(-w1, y1), dark, 3.0)
		draw_rect(Rect2(-520, top - 40, 1500, 44), steel)
		for k in 15:
			var bx: float = -520.0 + k * 100.0
			draw_line(Vector2(bx, top - 40), Vector2(bx + 50, top + 4), dark, 3.0)
		draw_rect(Rect2(-80, top + 4, 160, 120), Color("#1a1e25"))
		draw_rect(Rect2(-60, top + 24, 120, 50), Color(0.85, 0.62, 0.32, 0.18))
		# cable hasta la pieza de carga
		draw_line(Vector2(0, top + 4), Vector2(0, hook_y - 300.0), Color("#2a2e35"), 3.0)
		draw_line(Vector2(-70, hook_y - 300.0), Vector2(70, hook_y - 300.0), steel, 8.0)
		var blink: bool = int(_t * 1.4) % 2 == 0
		draw_circle(Vector2(980, top - 20), 6.0, Color(0.86, 0.15, 0.15, 0.9 if blink else 0.25))
		draw_circle(Vector2(-520, top - 20), 6.0, Color(0.86, 0.15, 0.15, 0.25 if blink else 0.9))


## Rótulo del Almacén 14 con su bombilla parpadeante.
class WarehouseSign:
	extends Node2D
	var _t: float = 0.0

	func _ready() -> void:
		z_index = -2

	func _process(delta: float) -> void:
		_t += delta
		queue_redraw()

	func _draw() -> void:
		draw_rect(Rect2(-150, -60, 300, 90), Color("#16191f"))
		draw_rect(Rect2(-150, -60, 300, 90), Color("#2c3038"), false, 3.0)
		var on: bool = fmod(_t, 3.7) > 0.25
		draw_string(UIKit.title_font(), Vector2(-130, 12), "ALMACÉN 14", HORIZONTAL_ALIGNMENT_CENTER, 260, 40, Color(0.79, 0.63, 0.29, 0.85 if on else 0.3))
		draw_string(UIKit.mono_font(), Vector2(-130, -36), "COBBLEPOT IMPORTACIONES", HORIZONTAL_ALIGNMENT_CENTER, 260, 14, Color(0.56, 0.7, 0.77, 0.5))
