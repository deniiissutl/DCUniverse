extends ChapterLevel
## CAPÍTULO 6 · ACTO 6B — LA GUARIDA SECRETA DE ENYGMA (04:21 HRS).
## La base de operaciones de Edward Nygma, escondida en los niveles sellados
## del viejo metro bajo la comisaría central: servidores, monitores con las
## cámaras de toda Gotham, paneles de acertijos y trampas de voltaje. Verde
## esmeralda y oro apagado.
##   1. Sala de servidores: una barrera de voltaje corta el paso. La Visión
##      Detective sigue los circuitos: dos relés la alimentan, dos son
##      señuelos que descargan sobre Batman. Batarang a los buenos.
##   2. El foso: suelo electrificado. Batgarra de anclaje en anclaje entre
##      columnas de voltaje que disparan en ciclos; al final, la Batgarra
##      frontal derriba un bastidor sobre la rejilla y la cortocircuita.
##   3. Sala de vigilancia: oleada de mercenarios y un panel de acertijo que
##      abre la puerta de la terminal.
##   4. Terminal principal: Batman cruza los archivos abiertos y descubre que
##      Nygma terminó de descifrar la contabilidad fantasma de Ciencias
##      Aplicadas, fecha a fecha con las apariciones de Batman.
## Punto de control al empezar cada tramo.

const P := preload("res://scenes/chapters/chapter6_piezas.gd")
const GOLD := Color("#C9A24B")
const STEEL := Color("#8FB3C4")
const GREEN := Color("#00FF66")
const RED := Color("#DC2626")

const LEVEL_R := 7800.0
const CEIL_Y := -1100.0
const BARRIER_X := 2520.0
const PIT_A_X := 2800.0
const PIT_B_X := 3900.0
const PIT_END_X := 4700.0
const RACK_X := 4300.0
const WATCH_X := 4950.0
const RIDDLE_X := 6250.0
const VAULT_X := 6400.0
const TERMINAL_X := 7200.0

var stage: int = 0   # 0 intro · 1 relés · 2 foso · 3 oleada · 4 acertijo · 5 terminal · 6 salida
var barrier: Node2D
var relays: Array = []
var floor_a: Node2D
var floor_b: Node2D
var columns: Array = []
var curtain: Node2D
var curtain_block: SolidBlock
var rack: Node2D
var watch_wave: Array = []
var guards: Array = []
var riddle_point: StoryPoint
var vault: SolidBlock
var terminal: StoryPoint
var monitors: Node2D
var files_ui: FilesUI
var _checkpoint := Vector2(300.0, 0)
var _pit_safe := Vector2(PIT_A_X - 120.0, 0)
var _failing: bool = false
var _zapping: bool = false
var _feeds_left: int = 2
var _riddle_tries: int = 0


func _ready() -> void:
	area_name = "LA GUARIDA DE ENYGMA · BAJO EL GCPD"
	setup_base(-100.0, LEVEL_R, Color(0.42, 0.56, 0.48))
	build_storm_sky(Vector2(0.5, -0.5))
	var art := P.LairArt.new()
	art.from_x = -400.0
	art.to_x = LEVEL_R + 400.0
	art.ceil_y = CEIL_Y
	art.labels = [[700.0, "SERVIDORES"], [3000.0, "SUBESTACIÓN · 11 KV"], [5100.0, "VIGILANCIA"], [6700.0, "TERMINAL"]]
	world.add_child(art)
	build_ground(Color("#141a16"), Color("#020305"), false)
	_build_servers()
	_build_pit()
	_build_watch()
	build_player("batman", _checkpoint)
	player.armor_mul = 0.6
	camera.limit_top = int(CEIL_Y - 40.0)
	_build_guards()
	add_snow(40, Color(0.5, 1.0, 0.7, 0.07), 7, 0.4)   # polvo en la luz de los monitores
	build_ui()
	GameState.usable_gadgets = ["disco", "humo"]
	GameState.gadget_index = 0
	GameState.smoke_charges = maxi(GameState.smoke_charges, 3)
	player.died.connect(_on_player_died)
	AudioManager.set_rain(false)
	AudioManager.set_music_state("tension")
	var cp: int = int(GameState.flags.get("ch6b_cp", 0))
	if cp >= 2:
		_quick_start(cp)
	else:
		_play_intro()


# =================================================================== escenario

func _build_servers() -> void:
	WorldPieces.block(world, 40.0, 0, Vector2(80, -CEIL_Y), "door", false)
	var mon := P.LairMonitors.new()
	mon.cols = 3
	mon.rows = 2
	mon.position = Vector2(420.0, -360.0)
	world.add_child(mon)
	for x in [600.0, 1400.0, 2200.0]:
		var l := WorldPieces.lamp(world, x, -900.0, 380.0, true, 160.0)
		l.color = Color(0.45, 1.0, 0.65)
	var gl := WorldPieces.lamp(world, 1800.0, -880.0, 300.0, true, 140.0)
	gl.color = Color(0.95, 0.75, 0.4)
	WorldPieces.platform(world, 800.0, -460.0, 300.0, "metal")
	WorldPieces.hook(world, 840.0, -460.0)
	WorldPieces.platform(world, 1700.0, -560.0, 400.0, "metal")
	WorldPieces.hook(world, 1740.0, -560.0)
	WorldPieces.hook(world, 2060.0, -560.0)
	barrier = P.ArcBarrier.new()
	barrier.position = Vector2(BARRIER_X, 0)
	barrier.height = -CEIL_Y
	world.add_child(barrier)
	# cuatro relés: dos alimentan la barrera, dos son señuelos que descargan
	var defs := [[900.0, -700.0, false], [1350.0, -480.0, true], [1900.0, -820.0, false], [2250.0, -420.0, true]]
	for d in defs:
		var r := P.Relay.new()
		var x: float = float(d[0])
		var y: float = float(d[1])
		r.position = Vector2(x, y)
		r.feeds = bool(d[2])
		r.enabled = false
		if r.feeds:
			r.cable = PackedVector2Array([Vector2(x, y - 44.0), Vector2(x, CEIL_Y + 110.0), Vector2(BARRIER_X, CEIL_Y + 110.0), Vector2(BARRIER_X, CEIL_Y + 22.0)])
		else:
			r.cable = PackedVector2Array([Vector2(x, y - 44.0), Vector2(x, CEIL_Y + 150.0), Vector2(420.0, CEIL_Y + 150.0), Vector2(420.0, -560.0)])
		r.cut.connect(_on_relay_cut.bind(r))
		world.add_child(r)
		relays.append(r)


func _build_pit() -> void:
	floor_a = P.LiveFloor.new()
	floor_a.position = Vector2(PIT_A_X, 0)
	floor_a.width = PIT_B_X - PIT_A_X
	world.add_child(floor_a)
	floor_b = P.LiveFloor.new()
	floor_b.position = Vector2(PIT_B_X, 0)
	floor_b.width = PIT_END_X - PIT_B_X
	world.add_child(floor_b)
	# anclajes sobre el foso y columnas de voltaje en ciclo
	WorldPieces.platform(world, 2880.0, -420.0, 200.0, "metal")
	WorldPieces.hook(world, 2900.0, -420.0)
	WorldPieces.platform(world, 3300.0, -640.0, 180.0, "metal")
	WorldPieces.hook(world, 3320.0, -640.0)
	WorldPieces.platform(world, 3720.0, -460.0, 200.0, "metal")
	WorldPieces.hook(world, 3740.0, -460.0)
	for d in [[3150.0, 0.0], [3600.0, 1.6]]:
		var c := P.ArcColumn.new()
		c.position = Vector2(float(d[0]), 0)
		c.height = -CEIL_Y
		c.offset = float(d[1])
		world.add_child(c)
		columns.append(c)
	curtain = P.ArcColumn.new()
	curtain.position = Vector2(RACK_X + 140.0, 0)
	curtain.height = -CEIL_Y
	curtain.permanent = true
	world.add_child(curtain)
	# la cortina de voltaje es un muro hasta que se cortocircuita la rejilla
	curtain_block = WorldPieces.block(world, RACK_X + 140.0, 0, Vector2(60, -CEIL_Y), "wall", false)
	curtain_block.visible = false
	rack = P.HangingRack.new()
	rack.position = Vector2(RACK_X, -500.0)
	rack.ceil_y = CEIL_Y
	rack.fallen.connect(_on_rack_fallen)
	world.add_child(rack)
	for x in [3000.0, 4200.0]:
		var l := WorldPieces.lamp(world, x, -980.0, 420.0, true, 80.0)
		l.color = Color(0.45, 1.0, 0.65)


func _build_watch() -> void:
	monitors = P.LairMonitors.new()
	monitors.position = Vector2(5600.0, -430.0)
	world.add_child(monitors)
	WorldPieces.platform(world, 5050.0, -500.0, 300.0, "metal")
	WorldPieces.hook(world, 5090.0, -500.0)
	WorldPieces.platform(world, 6000.0, -500.0, 260.0, "metal")
	WorldPieces.hook(world, 6040.0, -500.0)
	for x in [5200.0, 6100.0]:
		var l := WorldPieces.lamp(world, x, -900.0, 400.0, true, 140.0)
		l.color = Color(0.95, 0.75, 0.4)
	riddle_point = StoryPoint.new()
	riddle_point.label = "Responder al acertijo de la puerta"
	riddle_point.position = Vector2(RIDDLE_X, 0)
	riddle_point.reach = 150.0
	riddle_point.enabled = false
	riddle_point.marker_offset = Vector2(0, -360)
	riddle_point.used.connect(_open_riddle)
	world.add_child(riddle_point)
	var panel := RiddlePanel.new()
	panel.position = Vector2(RIDDLE_X, 0)
	world.add_child(panel)
	vault = WorldPieces.block(world, VAULT_X, 0, Vector2(90, -CEIL_Y), "door", false)
	# terminal principal
	var big := P.LairMonitors.new()
	big.cols = 5
	big.rows = 3
	big.position = Vector2(TERMINAL_X, -300.0)
	world.add_child(big)
	terminal = StoryPoint.new()
	terminal.label = "Analizar la terminal de Enygma"
	terminal.position = Vector2(TERMINAL_X, 0)
	terminal.reach = 170.0
	terminal.enabled = false
	terminal.marker_offset = Vector2(0, -320)
	terminal.used.connect(_open_files)
	world.add_child(terminal)
	var desk := TerminalDesk.new()
	desk.position = Vector2(TERMINAL_X, 0)
	world.add_child(desk)
	var tl := WorldPieces.lamp(world, TERMINAL_X, -940.0, 520.0, true, 200.0)
	tl.color = Color(0.45, 1.0, 0.65)
	WorldPieces.block(world, LEVEL_R - 40.0, 0, Vector2(80, -CEIL_Y), "wall", false)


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
	e.enemy_neutralized.connect(func(silent: bool) -> void: GameState.add_fear(5.0 if silent else 3.0))
	return e


func _build_guards() -> void:
	# dos centinelas en la sala de servidores (sigilo opcional)
	guards = [
		_guard("ch6b_s1", 1200.0, 0.0, Thug.Kind.THUG, "pipe", 1000.0, 1600.0, false, 1),
		_guard("ch6b_s2", 1900.0, -560.0, Thug.Kind.THUG, "", 1720.0, 2080.0, false, -1),
	]


func _spawn_watch_wave() -> void:
	watch_wave = [
		_guard("ch6b_w1", 5750.0, 0.0, Thug.Kind.THUG, "bat", 5750.0, 5750.0, true, -1),
		_guard("ch6b_w2", 5950.0, 0.0, Thug.Kind.THUG, "knife", 5950.0, 5950.0, true, -1),
		_guard("ch6b_w3", 6150.0, 0.0, Thug.Kind.BRUTE, "", 6150.0, 6150.0, true, -1),
		_guard("ch6b_w4", 6060.0, -500.0, Thug.Kind.ARMED, "", 6060.0, 6060.0, true, -1),
	]
	for e in watch_wave:
		(e as Thug).go_combat(true)


# =================================================================== guion

func _play_intro() -> void:
	var C = CinematicManager
	busy = true
	player.global_position = Vector2(220.0, 0)
	player.facing = 1
	await C.begin(camera, player, {"black": true})
	await C.camera_cut(Vector2(700.0, -520.0), 0.62)
	C.caption("LA GUARIDA DE ENYGMA · BAJO LA COMISARÍA CENTRAL", "04:21 HRS · Niveles sellados del viejo metro")
	await C.fade_in(2.4)
	await C.camera_to(Vector2(1500.0, -560.0), 0.6, 3.0)
	await C.line("BATMAN_TRAJE", "Alfred. Estoy dentro.", "serio")
	await C.line("ALFRED", "Le recibo… entrecortado, señor. ¿Qué ve?", "preocupado")
	await C.line("BATMAN_TRAJE", "Servidores. Cientos. Y una cámara en cada esquina de Gotham: la comisaría, Torre Wayne, el museo… los muelles.", "analiza")
	await C.line("ALFRED", "Ha estado mirando la ciudad entera desde el sótano de la policía. Qué ironía tan poco británica.", "sarcastico")
	C.sfx("hack", -6.0)
	await C.camera_to(Vector2(BARRIER_X - 200.0, -560.0), 0.72, 1.6)
	await C.line("ENYGMA_GUARIDA", "Si estás oyendo esta grabación, has encontrado mi casa. ¡Enhorabuena! Las reglas no cambian: los circuitos no mienten… pero no todos llevan adonde crees.", "sonrisa")
	await C.line("BATMAN_TRAJE", "La barrera bebe de dos de esos relés. Los otros son señuelos.", "analiza")
	C.hide_dialogue()
	await C.camera_to(player.global_position + Vector2(220, -190), 1.0, 1.4)
	await C.end()
	busy = false
	_start_relays()


func _start_relays() -> void:
	stage = 1
	_checkpoint = Vector2(300.0, 0)
	_feeds_left = 2
	for r in relays:
		(r as Node2D).set("enabled", true)
	MissionManager.set_objective("La guarida de Enygma", "Sigue los circuitos y corta los relés que alimentan la barrera")
	hud.hint("%s Visión Detective · %s Batarang" % [InputSetup.label_for("detective"), InputSetup.label_for("gadget_use")])
	_save_cp(1)


func _on_relay_cut(feeds: bool, r: Node2D) -> void:
	if stage != 1:
		return
	if not feeds:
		# señuelo: la trampa de voltaje descarga sobre Batman
		AudioManager.play("zap", player.global_position, 0.0)
		FX.sparks(world, player.chest_position())
		player.receive_attack(15, r, "melee")
		DialogueManager.say("ENYGMA", "¡Señuelo! ¿Cuántas veces tengo que decirte que mires antes de lanzar?")
		return
	_feeds_left -= 1
	barrier.set("flicker", 1.2)
	if _feeds_left > 0:
		hud.toast_msg("ALIMENTACIÓN DE LA BARRERA · 1 / 2")
		return
	barrier.set("active", false)
	AudioManager.play("scan_done", Vector2.INF, -4.0)
	MissionManager.complete_current()
	var clean: bool = true
	for x in relays:
		if not bool((x as Node2D).get("feeds")) and bool((x as Node2D).get("dead")):
			clean = false
	GameState.add_intelligence(2 if clean else 1)
	if clean:
		hud.toast_msg("SIN TOCAR UN SOLO SEÑUELO · INT +2")
	DialogueManager.say("ENYGMA", "Bien, bien. El foso es más divertido. No toques el suelo… Es broma. Sí, tócalo. Por favor.")
	DialogueManager.say("ALFRED", "Ese suelo lleva voltaje para encender medio Gotham, señor. Por arriba.")
	_start_pit()


func _start_pit() -> void:
	stage = 2
	_checkpoint = Vector2(PIT_A_X - 120.0, 0)
	MissionManager.set_objective("La subestación", "Cruza el foso electrificado")
	hud.hint("%s Batgarra · espera a que las columnas se apaguen" % InputSetup.label_for("grapple"))
	_save_cp(2)


func _on_rack_fallen() -> void:
	floor_b.call("short_out")
	curtain.set("active", false)
	curtain_block.open()
	GameState.add_fear(3.0)
	if stage == 2:
		DialogueManager.say("BATMAN", "Bastidor sobre la rejilla. Cortocircuito.")


func _start_watch() -> void:
	stage = 3
	_checkpoint = Vector2(WATCH_X, 0)
	_spawn_watch_wave()
	AudioManager.set_music_state("combat")
	DialogueManager.say("ENYGMA", "¡Despertad, inútiles! ¡Os pago para que nadie pase de ahí!")
	MissionManager.set_objective("Sala de vigilancia", "Reduce a los mercenarios de Enygma")
	MissionManager.track_enemies(watch_wave, "Mercenarios reducidos", _on_watch_done)
	_save_cp(3)


func _on_watch_done() -> void:
	if stage != 3:
		return
	stage = 4
	MissionManager.complete_current()
	AudioManager.set_music_state("tension")
	riddle_point.enabled = true
	riddle_point.done = false
	DialogueManager.say("BATMAN", "Una puerta. Y un panel con un acertijo, cómo no.")
	MissionManager.set_objective("Sala de vigilancia", "Resuelve el acertijo de la puerta")


func _open_riddle() -> void:
	if stage != 4:
		return
	player.lock(true)
	hud.show_deduction(
		"ACERTIJO · «Mil pies me pisan cada día y ninguno sabe lo que guardo. Soy techo para unos y suelo para otros.» ¿Qué soy?",
		PackedStringArray([
			"Las calderas de la comisaría: calientan a todos y nadie las mira.",
			"El suelo de la comisaría central: el techo de esta guarida.",
			"La azotea del GCPD: el suelo de la Bat-señal.",
		]),
		1,
		_on_riddle)


func _on_riddle(correct: bool) -> void:
	_riddle_tries += 1
	if not correct:
		AudioManager.play("zap", player.global_position, 0.0)
		FX.sparks(world, player.chest_position())
		player.receive_attack(10, riddle_point, "melee")
		DialogueManager.say("ENYGMA", "¡Incorrecto! Piensa dónde estás, detective. Literalmente.")
		get_tree().create_timer(2.0).timeout.connect(func() -> void:
			if stage == 4:
				riddle_point.enabled = true
				riddle_point.done = false)
		return
	stage = 5
	GameState.add_intelligence(2 if _riddle_tries == 1 else 1)
	MissionManager.complete_current()
	vault.open()
	DialogueManager.say("ENYGMA", "Correcto. Estás justo debajo de los pies de Jim Gordon. ¿A que tiene gracia?")
	_start_terminal()


func _start_terminal() -> void:
	stage = 5
	_checkpoint = Vector2(VAULT_X + 140.0, 0)
	terminal.enabled = true
	terminal.done = false
	MissionManager.set_objective("La terminal de Enygma", "Analiza los archivos abiertos en la terminal principal")
	_save_cp(4)


func _open_files() -> void:
	if stage != 5 or files_ui != null:
		return
	busy = true
	player.lock(true)
	var layer := CanvasLayer.new()
	layer.layer = 15
	add_ui(layer)
	files_ui = FilesUI.new()
	files_ui.set_anchors_preset(Control.PRESET_FULL_RECT)
	layer.add_child(files_ui)
	files_ui.wrong.connect(func() -> void: AudioManager.play("block", Vector2.INF, -6.0))
	files_ui.linked.connect(func(_n: int) -> void: AudioManager.play("scan_done", Vector2.INF, -8.0))
	files_ui.done.connect(_on_files_done)
	MissionManager.update_detail("Cruza cada partida de Ciencias Aplicadas con su noche")


func _on_files_done() -> void:
	var t := files_ui.create_tween()
	t.tween_property(files_ui, "modulate:a", 0.0, 0.6)
	await t.finished
	files_ui.get_parent().queue_free()
	files_ui = null
	stage = 6
	MissionManager.complete_current()
	GameState.add_intelligence(1)
	GameState.add_document("doc_contabilidad")
	var C = CinematicManager
	await C.begin(camera, player)
	player.lock(false)
	await C.camera_to(Vector2(TERMINAL_X, -560.0), 0.8, 1.6)
	await C.line("BATMAN_TRAJE", "Lo ha descifrado. Cada partida opaca de Ciencias Aplicadas, cruzada con cada noche en que aparecí.", "analiza")
	await C.line("BATMAN_TRAJE", "No buscaba a Batman. Buscaba quién paga el traje.", "serio")
	C.sfx("radio", -8.0)
	await C.line("ALFRED", "…ñor… la señal… ¿qué ha encontrado?", "preocupado")
	await C.line("BATMAN_TRAJE", "Alfred. Si Nygma tiene esto… tiene a Bruce Wayne.", "ira")
	C.hide_dialogue()
	C.sfx("hack", -2.0)
	C.shake(3.0, 0.3)
	await C.wait(0.8)
	await C.fade_out(1.0)
	GameState.flags.erase("ch6b_cp")
	CampaignManager.cover()
	await C.end()
	finish_part()


## Continuar la partida desde un tramo ya alcanzado.
func _quick_start(cp: int) -> void:
	barrier.set("active", false)
	for r in relays:
		(r as Node2D).set("enabled", false)
		if bool((r as Node2D).get("feeds")):
			(r as Node2D).set("dead", true)
	for g in guards:
		(g as Thug).set_ko_immediate()
	if cp >= 3:
		floor_b.call("short_out")
		curtain.set("active", false)
		curtain_block.open()
		rack.set("down", true)
		rack.set("_k", 1.0)
	if cp >= 4:
		vault.open()
		player.global_position = Vector2(VAULT_X + 140.0, 0)
		_start_terminal()
	elif cp >= 3:
		player.global_position = Vector2(WATCH_X, 0)
		_start_watch()
	else:
		player.global_position = Vector2(PIT_A_X - 120.0, 0)
		_start_pit()
	camera.snap_to_target()
	hud.fade_from_black(0.8)
	hud.toast_msg("PUNTO DE CONTROL")


func _save_cp(n: int) -> void:
	GameState.flags["ch6b_cp"] = n
	CampaignManager.save_checkpoint()


# =================================================================== bucle

func level_process(_delta: float) -> void:
	if CinematicManager.active or busy or _failing or _zapping:
		return
	var px: float = player.global_position.x
	# barrera de voltaje: tocarla descarga y devuelve atrás
	if bool(barrier.get("active")):
		if absf(px - BARRIER_X) < 36.0:
			_zap("BARRERA DE VOLTAJE", Vector2(BARRIER_X - 260.0, 0), 10)
			return
		elif px > BARRIER_X + 30.0:
			player.global_position.x = BARRIER_X - 60.0
	# foso: suelo electrificado y columnas
	if floor_a.call("touches", player) or floor_b.call("touches", player):
		_zap("SUELO ELECTRIFICADO", _pit_safe, 15)
		return
	for c in columns + [curtain]:
		if (c as Node2D).call("hits", player):
			player.receive_attack(20, c, "melee")
			FX.sparks(world, player.chest_position())
	if stage == 2 and px > PIT_END_X + 160.0 and player.is_on_floor():
		MissionManager.complete_current()
		_start_watch()


func _zap(label: String, back_to: Vector2, dmg: int) -> void:
	_zapping = true
	AudioManager.play("zap", player.global_position, 0.0)
	FX.sparks(world, player.chest_position())
	GameState.apply_damage(dmg)
	GameState.shake(8.0, 0.3)
	hud.toast_msg(label)
	if GameState.health <= 0:
		_zapping = false
		player.receive_attack(1, barrier, "melee")
		return
	await hud.fade_to_black(0.35)
	player.revive_at(back_to)
	camera.snap_to_target()
	hud.fade_from_black(0.5)
	if label == "SUELO ELECTRIFICADO":
		DialogueManager.say("ALFRED", "Por arriba, señor. Los anclajes, y las columnas cuando se apaguen.")
	else:
		DialogueManager.say("ALFRED", "La barrera no se cruza, señor: se deja sin corriente.")
	_zapping = false


func _on_player_died() -> void:
	if _failing:
		return
	_failing = true
	busy = true
	DialogueManager.clear()
	DialogueManager.say("ENYGMA", "¡Respuesta incorrecta! Vuelve a intentarlo. Tengo todo el tiempo del mundo… tú no tanto.")
	await get_tree().create_timer(1.4).timeout
	await hud.fade_to_black(0.6)
	director.clear()
	GameState.heal_full()
	GameState.break_combo()
	if stage == 3:
		for e in watch_wave:
			if is_instance_valid(e) and not (e as Thug).is_down():
				(e as Thug).reset_to_start()
				(e as Thug).go_combat(true)
	player.revive_at(_checkpoint)
	camera.snap_to_target()
	hud.fade_from_black(0.8)
	hud.toast_msg("REINTENTO · PUNTO DE CONTROL")
	await get_tree().create_timer(0.6).timeout
	_failing = false
	busy = false


# =================================================================== piezas

## Panel de acertijo junto a la puerta de la terminal: «?» dorado y teclado.
class RiddlePanel:
	extends Node2D
	var _t: float = 0.0

	func _ready() -> void:
		z_index = -1

	func _process(delta: float) -> void:
		_t += delta
		queue_redraw()

	func _draw() -> void:
		var r := Rect2(-90, -420, 180, 230)
		draw_rect(r.grow(6), Color("#0a0d0b"))
		draw_rect(r, Color(0.0, 0.08, 0.04))
		draw_rect(r, Color(0.79, 0.63, 0.29, 0.6), false, 2.0)
		draw_string(UIKit.title_font(), Vector2(-34, -250), "?", HORIZONTAL_ALIGNMENT_LEFT, -1, 140, Color(0.79, 0.63, 0.29, 0.55 + 0.2 * sin(_t * 2.5)))
		draw_rect(Rect2(-40, -170, 80, 60), Color("#15171b"))
		for i in 3:
			for j in 4:
				draw_rect(Rect2(-34 + j * 18, -164 + i * 18, 12, 12), Color(0.0, 1.0, 0.4, 0.25))


## Consola de la terminal principal: teclado y silla vacía de Nygma.
class TerminalDesk:
	extends Node2D

	func _ready() -> void:
		z_index = -1

	func _draw() -> void:
		draw_rect(Rect2(-280, -110, 560, 18), Color("#1d211f"))
		draw_rect(Rect2(-260, -92, 20, 92), Color("#14171a"))
		draw_rect(Rect2(240, -92, 20, 92), Color("#14171a"))
		draw_rect(Rect2(-120, -126, 240, 16), Color("#0f1211"))
		draw_line(Vector2(-280, -110), Vector2(280, -110), Color(0.79, 0.63, 0.29, 0.4), 2.0)
		# silla de Nygma (respaldo con «?»)
		draw_rect(Rect2(-60, -150, 16, 150), Color("#1a1c1a"))
		draw_rect(Rect2(-90, -230, 70, 90), Color("#1f241f"))
		draw_string(UIKit.title_font(), Vector2(-70, -168), "?", HORIZONTAL_ALIGNMENT_LEFT, -1, 44, Color(0.0, 1.0, 0.4, 0.5))


## Archivo de Nygma en la terminal: cuatro partidas opacas de Ciencias
## Aplicadas a la izquierda, cuatro recortes de prensa a la derecha. Batman
## cruza cada partida con la noche que la delata (fecha y tema).
##   ▲▼ elige · ◄► cambia de columna · Interactuar cruza. También con ratón.
class FilesUI:
	extends Control
	signal linked(n: int)
	signal wrong
	signal done

	const LEDGER := [
		["03 MAR 2012", "FIBRA DE KEVLAR · LOTE DE GRADO MILITAR", "$1.200.000"],
		["21 MAR 2012", "PLACAS DE CARBONO · BLINDAJE LIGERO", "$860.000"],
		["02 ABR 2012", "VEHÍCULO TÁCTICO · «DADO DE BAJA»", "$4.700.000"],
		["18 ABR 2012", "LANZADOR NEUMÁTICO · CABLE DE ALTA TENSIÓN", "$340.000"],
	]
	const CLIPS := [
		["24 ABR", "«SALTA DE UN TEJADO A OTRO SIN ESCALERAS»"],
		["09 MAR", "«LE DISPARARON Y SIGUIÓ ANDANDO»"],
		["06 ABR", "«UN TANQUE NEGRO EN LOS TÚNELES DE GOTHAM»"],
		["27 MAR", "«LOS GOLPES NO LE HACEN NADA»"],
	]
	## partida i → recorte MATCH[i]
	const MATCH := [1, 3, 2, 0]
	const NOTES := [
		"Kevlar el 3 de marzo. Seis días después, un hombre al que las balas no tumban.",
		"Placas de carbono. Una semana más tarde, los golpes ya no le hacen nada.",
		"Un vehículo «dado de baja» el 2 de abril. El 6, un tanque negro bajo Gotham.",
		"Cable de alta tensión y un lanzador. Seis días después, vuela de tejado en tejado.",
	]

	var col: int = 0
	var sel_l: int = 0
	var sel_c: int = 0
	var picked: int = -1
	var pairs: Array = [-1, -1, -1, -1]
	var note: String = "Nygma ha marcado cuatro partidas. Cruza cada una con su noche."
	var finished: bool = false
	var _t: float = 0.0
	var _bad: float = 0.0
	var _ok: float = 0.0

	func _ready() -> void:
		mouse_filter = Control.MOUSE_FILTER_STOP

	func count() -> int:
		var n: int = 0
		for v in pairs:
			if int(v) >= 0:
				n += 1
		return n

	func _ledger_rect(i: int) -> Rect2:
		return Rect2(Vector2(size.x * 0.5 - 820, 250 + i * 150), Vector2(640, 124))

	func _clip_rect(i: int) -> Rect2:
		return Rect2(Vector2(size.x * 0.5 + 180, 250 + i * 150), Vector2(640, 124))

	## Cruza la partida «l» con el recorte «c».
	func try_link(l: int, c: int) -> bool:
		if finished or int(pairs[l]) >= 0 or c in pairs:
			return false
		if int(MATCH[l]) != c:
			_bad = 0.8
			note = "No encaja: la fecha o lo que se compró no cuadran con esa noche."
			wrong.emit()
			return false
		pairs[l] = c
		_ok = 0.8
		note = String(NOTES[l])
		linked.emit(count())
		if count() >= 4:
			finished = true
			note = "Lo ha descifrado. Cada partida. Cada noche."
			get_tree().create_timer(2.6).timeout.connect(func() -> void: done.emit())
		else:
			for k in 4:
				if int(pairs[k]) < 0:
					sel_l = k
					break
		return true

	func _process(delta: float) -> void:
		_t += delta
		_bad = maxf(0.0, _bad - delta)
		_ok = maxf(0.0, _ok - delta)
		if not finished:
			if Input.is_action_just_pressed("move_up") or Input.is_action_just_pressed("ui_up"):
				_move(-1)
			if Input.is_action_just_pressed("move_down") or Input.is_action_just_pressed("ui_down"):
				_move(1)
			if Input.is_action_just_pressed("move_left") or Input.is_action_just_pressed("ui_left"):
				col = 0
				AudioManager.play("ui_move", Vector2.INF, -12.0, 0.0)
			if Input.is_action_just_pressed("move_right") or Input.is_action_just_pressed("ui_right"):
				col = 1
				AudioManager.play("ui_move", Vector2.INF, -12.0, 0.0)
			if Input.is_action_just_pressed("interact") or Input.is_action_just_pressed("jump") or Input.is_action_just_pressed("ui_accept"):
				_confirm()
		queue_redraw()

	func _move(d: int) -> void:
		if col == 0:
			sel_l = posmod(sel_l + d, 4)
		else:
			sel_c = posmod(sel_c + d, 4)
		AudioManager.play("ui_move", Vector2.INF, -12.0, 0.0)

	func _confirm() -> void:
		if col == 0:
			if int(pairs[sel_l]) < 0:
				picked = sel_l
				col = 1
				AudioManager.play("ui_select", Vector2.INF, -8.0)
		elif picked >= 0:
			try_link(picked, sel_c)
			picked = -1
			col = 0

	func _gui_input(event: InputEvent) -> void:
		if finished or not (event is InputEventMouseButton) or not (event as InputEventMouseButton).pressed:
			return
		var mp: Vector2 = (event as InputEventMouseButton).position
		for i in 4:
			if _ledger_rect(i).has_point(mp):
				col = 0
				sel_l = i
				_confirm()
				return
			if _clip_rect(i).has_point(mp):
				col = 1
				sel_c = i
				if picked >= 0:
					_confirm()
				return

	func _draw() -> void:
		var s: Vector2 = size
		var gold := Color("#C9A24B")
		var steel := Color("#8FB3C4")
		var green := Color("#00FF66")
		var red := Color("#DC2626")
		var mono: Font = UIKit.mono_font()
		var tf: Font = UIKit.title_font()
		draw_rect(Rect2(Vector2.ZERO, s), Color(0.0, 0.03, 0.015, 0.96))
		for k in 30:
			var yy: float = fposmod(_t * 30.0 + k * 37.0, s.y)
			draw_line(Vector2(0, yy), Vector2(s.x, yy), Color(0.0, 1.0, 0.4, 0.025), 1.0)
		if _bad > 0.0:
			draw_rect(Rect2(Vector2.ZERO, s), Color(red.r, red.g, red.b, 0.1 * _bad))
		draw_string(tf, Vector2(s.x * 0.5 - 600, 130), "ARCHIVO DE E. NYGMA · CIENCIAS APLICADAS", HORIZONTAL_ALIGNMENT_CENTER, 1200, 34, Color(green.r, green.g, green.b, 0.9))
		draw_string(mono, Vector2(s.x * 0.5 - 820, 220), "PARTIDAS OPACAS · EMPRESAS WAYNE", HORIZONTAL_ALIGNMENT_LEFT, -1, 15, Color(steel.r, steel.g, steel.b, 0.7))
		draw_string(mono, Vector2(s.x * 0.5 + 180, 220), "AVISTAMIENTOS · PRENSA DE GOTHAM", HORIZONTAL_ALIGNMENT_LEFT, -1, 15, Color(steel.r, steel.g, steel.b, 0.7))
		# conexiones ya cruzadas
		for l in 4:
			var c: int = int(pairs[l])
			if c >= 0:
				var a: Vector2 = _ledger_rect(l).position + Vector2(640, 62)
				var b: Vector2 = _clip_rect(c).position + Vector2(0, 62)
				draw_line(a, b, Color(green.r, green.g, green.b, 0.75), 3.0, true)
				draw_circle(a, 6.0, green)
				draw_circle(b, 6.0, green)
		if picked >= 0:
			var a2: Vector2 = _ledger_rect(picked).position + Vector2(640, 62)
			var b2: Vector2 = _clip_rect(sel_c).position + Vector2(0, 62)
			draw_dashed_line(a2, b2, Color(gold.r, gold.g, gold.b, 0.6), 2.0, 12.0)
		for i in 4:
			var r: Rect2 = _ledger_rect(i)
			var on: bool = col == 0 and sel_l == i and not finished
			var done_l: bool = int(pairs[i]) >= 0
			draw_rect(r, Color(0.02, 0.06, 0.04))
			var bc: Color = green if done_l else (gold if on or picked == i else Color(steel.r, steel.g, steel.b, 0.35))
			draw_rect(r, bc, false, 3.0 if on or picked == i else 1.5)
			draw_string(mono, r.position + Vector2(22, 36), String(LEDGER[i][0]), HORIZONTAL_ALIGNMENT_LEFT, -1, 18, gold)
			draw_string(mono, r.position + Vector2(22, 72), String(LEDGER[i][1]), HORIZONTAL_ALIGNMENT_LEFT, -1, 17, Color(0.85, 0.9, 0.92))
			draw_string(mono, r.position + Vector2(22, 104), String(LEDGER[i][2]), HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Color(steel.r, steel.g, steel.b, 0.8))
			if done_l:
				draw_polyline(PackedVector2Array([r.position + Vector2(590, 40), r.position + Vector2(602, 54), r.position + Vector2(622, 26)]), green, 4.0, true)
		for i in 4:
			var r2: Rect2 = _clip_rect(i)
			var on2: bool = col == 1 and sel_c == i and not finished
			var used: bool = i in pairs
			draw_rect(r2, Color(0.08, 0.075, 0.06))
			var bc2: Color = green if used else (gold if on2 else Color(steel.r, steel.g, steel.b, 0.35))
			draw_rect(r2, bc2, false, 3.0 if on2 else 1.5)
			draw_string(mono, r2.position + Vector2(22, 36), String(CLIPS[i][0]) + " 2012 · GOTHAM GAZETTE", HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Color(steel.r, steel.g, steel.b, 0.8))
			draw_string(tf, r2.position + Vector2(22, 84), String(CLIPS[i][1]), HORIZONTAL_ALIGNMENT_LEFT, -1, 20, Color(0.9, 0.88, 0.82))
		# nota de Batman (análisis) y estado
		var nc: Color = red if _bad > 0.0 else (gold if not finished else green)
		draw_string(mono, Vector2(s.x * 0.5 - 820, s.y - 150), note, HORIZONTAL_ALIGNMENT_LEFT, 1640, 22, nc)
		if finished:
			var k: float = clampf(_t * 2.0, 0.0, 1.0)
			draw_string(tf, Vector2(s.x * 0.5 - 600, s.y - 80), "CIENCIAS APLICADAS · DESCIFRADO", HORIZONTAL_ALIGNMENT_CENTER, 1200, 34, Color(green.r, green.g, green.b, k))
		else:
			draw_string(mono, Vector2(s.x * 0.5 - 600, s.y - 80), "▲ ▼ ELEGIR  ·  ◄ ► COLUMNA  ·  %s CRUZAR" % InputSetup.label_for("interact"), HORIZONTAL_ALIGNMENT_CENTER, 1200, 16, Color(steel.r, steel.g, steel.b, 0.7))
			draw_string(mono, Vector2(s.x * 0.5 - 600, s.y - 50), "%d / 4" % count(), HORIZONTAL_ALIGNMENT_CENTER, 1200, 16, gold)
