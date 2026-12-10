extends ChapterLevel
## CAPÍTULO 8 · ACTO 8A — REGRESO Y REFLEXIÓN EN LA BATCUEVA (01:40 HRS).
## Una hora después de entregar a Edward Nygma al GCPD en Ace Chemicals, el
## Batmóvil vuelve a la Batcueva. Bruce se retira la capucha delante de Alfred y
## repasa sus primeras semanas en Gotham:
##   1. Recorrido libre por la cueva evolucionada: la vitrina de trofeos (coloca
##      el módulo verde de Enygma junto al paraguas de Cobblepot), la armería y
##      el simulador holográfico (dos rondas de sparring con mercenarios de luz).
##   2. Alfred advierte que Nygma conoce la identidad de Bruce Wayne; Bruce
##      explica que el ego narcisista de Enygma garantiza su silencio.
##   3. La Batcomputadora: sella los tres casos y activa el protocolo final.
##   4. La Batseñal sobre las nubes de Gotham: Jim Gordon da las gracias.

const GOLD := Color("#C9A24B")
const STEEL := Color("#8FB3C4")
const GREEN := Color("#00FF66")
const OX := 0.0

var stage: int = 0   # 0 intro · 1 recorrido · 2 expediente · 3 cierre
var cave: Dictionary = {}
var alfred: StoryActor
var points: Dictionary = {}
var seen: Dictionary = {}
var sim: CombatSimulator
var case_ui: CaseFileUI
var _sim_rounds_shown: int = 0


func _ready() -> void:
	area_name = "LA BATCUEVA · MANSIÓN WAYNE"
	setup_base(OX + BatcaveKit.LEFT, OX + BatcaveKit.RIGHT, Color(0.56, 0.6, 0.7))
	cave = BatcaveKit.build(self, OX)
	build_ground(Color("#161a20"), Color("#020305"), false)
	build_player("batman", Vector2(OX + BatcaveKit.CAR_X + 420.0, 0))
	frame_street_camera()
	camera.limit_top = -1300
	player.armor_mul = 0.5
	add_snow(60, Color(0.7, 0.78, 0.9, 0.1), -3, 0.6)   # polvo en suspensión bajo los focos
	build_ui()
	GameState.usable_gadgets = ["disco", "humo"]
	GameState.gadget_index = 0
	player.died.connect(_on_player_died)
	sim = cave["sim"]
	sim.round_started.connect(func(n: int) -> void:
		MissionManager.update_detail("Simulación · ronda %d/%d" % [n, sim.rounds_total]))
	sim.finished.connect(_on_sim_finished)
	(cave["armory"] as BatcaveKit.ArmoryCase).set_suit(false)
	(cave["trophy"] as BatcaveKit.TrophyCase).module_in = false
	alfred = actor("alfred", Vector2(OX + BatcaveKit.COMPUTER_X - 400.0, 0), -1)
	alfred.set_pose("upright")
	_build_points()
	AudioManager.set_rain(false)
	AudioManager.set_music_state("explore")
	if int(GameState.flags.get("ch8a_cp", 0)) >= 1:
		_quick_start()
	else:
		_play_intro()


# =================================================================== escenario

func _build_points() -> void:
	points["vitrina"] = _point(OX + BatcaveKit.TROPHY_X, "Vitrina de trofeos", Vector2(0, -470))
	points["armeria"] = _point(OX + BatcaveKit.ARMORY_X, "Armería", Vector2(0, -370))
	points["simulador"] = _point(OX + BatcaveKit.SIM_X, "Simulador de combate", Vector2(0, -400))
	points["ordenador"] = _point(OX + BatcaveKit.COMPUTER_X, "Cerrar el expediente de Enygma", Vector2(0, -460))
	(points["ordenador"] as StoryPoint).enabled = false
	for k in ["vitrina", "armeria", "simulador"]:
		(points[k] as StoryPoint).enabled = false
	(points["vitrina"] as StoryPoint).used.connect(_on_trophies)
	(points["armeria"] as StoryPoint).used.connect(_on_armory)
	(points["simulador"] as StoryPoint).used.connect(_on_simulator)
	(points["ordenador"] as StoryPoint).used.connect(_on_computer)


func _point(x: float, lbl: String, marker: Vector2) -> StoryPoint:
	var p := StoryPoint.new()
	p.position = Vector2(x, 0)
	p.label = lbl
	p.reach = 170.0
	p.marker_offset = marker
	world.add_child(p)
	return p


func _unmask() -> void:
	if player.rig is HeroRig:
		(player.rig as HeroRig).unmasked = true


# =================================================================== guion

func _play_intro() -> void:
	var C = CinematicManager
	busy = true
	var car: Node2D = cave["car"]
	var car_x: float = car.position.x
	car.position.x = car_x - 1100.0
	player.visible = false
	await C.begin(camera, player, {"black": true})
	await C.camera_cut(Vector2(OX + 120.0, -300.0), 0.8)
	C.caption("LA BATCUEVA · MANSIÓN WAYNE", "01:40 HRS · Una hora después de Ace Chemicals")
	C.sfx("engine", -4.0)
	var t := create_tween()
	t.tween_property(car, "position:x", car_x, 2.6).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	await C.fade_in(1.4)
	C.sfx("bats", -8.0)
	add_child(_bats())
	await C.wait(2.2)
	C.sfx("land", -6.0)
	player.global_position = Vector2(OX + BatcaveKit.CAR_X + 420.0, 0)
	player.facing = 1
	player.visible = true
	await C.camera_to(Vector2(OX + BatcaveKit.CAR_X + 700.0, -230.0), 1.1, 1.6)
	alfred.walk_to(OX + BatcaveKit.CAR_X + 640.0, 120.0)
	await C.wait(1.0)
	alfred.face(-1)
	await C.line("ALFRED_BATCUEVA", "Bienvenido a casa, señor. El té lleva tres horas enfriándose; lo he calentado dos veces, por principios.", "sarcastico")
	# Bruce se retira la capucha
	C.sfx("whoosh", -8.0)
	await C.wait(0.4)
	_unmask()
	await C.camera_to(Vector2(OX + BatcaveKit.CAR_X + 560.0, -250.0), 1.4, 0.8)
	await C.line("BRUCE_CUEVA", "Catorce operarios vivos. Nygma, esposado en un furgón del GCPD. Y la emisión no llegó a salir.", "serio")
	await C.line("ALFRED_BATCUEVA", "Y usted, con dos costillas que crujen al respirar. Lo apuntaré en la columna de las victorias, si insiste.", "sarcastico")
	await C.line("BRUCE_CUEVA", "Diecinueve noches, Alfred. Desde el callejón del East End hasta Ace Chemicals.", "neutral")
	await C.line("ALFRED_BATCUEVA", "Diecinueve noches, un hombro cosido, un pingüino en libertad y un teniente que le debe la mandíbula. Para tres semanas de oficio, no está nada mal.", "neutral")
	await C.line("BRUCE_CUEVA", "Antes de cerrar el caso quiero repasarlo todo. Las piezas. Los errores.", "serio")
	await C.line("ALFRED_BATCUEVA", "Naturalmente. Tiene la vitrina, la armería y el simulador. Yo tengo el botiquín. Avíseme cuando necesite que le cosa algo.", "sarcastico")
	C.hide_dialogue()
	await C.camera_to(Vector2(OX + BatcaveKit.ARMORY_X, -420.0), 0.8, 1.6)
	C.mark(points["vitrina"], "VITRINA DE TROFEOS", GOLD, 0, Vector2(120, 360))
	C.mark(points["armeria"], "ARMERÍA", STEEL, 1, Vector2(120, 500))
	await C.wait(1.6)
	C.clear_marks()
	await C.camera_to(Vector2(OX + BatcaveKit.SIM_X, -360.0), 0.85, 1.4)
	C.mark(points["simulador"], "SIMULADOR HOLOGRÁFICO", STEEL, 0, Vector2(200, 300))
	await C.wait(1.4)
	C.clear_marks()
	await C.camera_to(player.global_position + Vector2(160, -200), 1.0, 1.2)
	await C.end()
	alfred.walk_to(OX + BatcaveKit.COMPUTER_X - 400.0, 110.0)
	alfred.face(-1)
	busy = false
	_start_tour()


func _quick_start() -> void:
	_unmask()
	player.global_position = Vector2(OX + BatcaveKit.COMPUTER_X - 320.0, 0)
	player.facing = 1
	camera.snap_to_target()
	(cave["trophy"] as BatcaveKit.TrophyCase).module_in = true
	for k in ["vitrina", "armeria", "simulador"]:
		seen[k] = true
		(points[k] as StoryPoint).done = true
		(points[k] as StoryPoint).enabled = false
	MissionManager.set_objective("Cierra la noche en la Batcueva", "")
	_tour_done()


func _start_tour() -> void:
	stage = 1
	for k in ["vitrina", "armeria", "simulador"]:
		(points[k] as StoryPoint).enabled = true
	MissionManager.set_objective("Cierra la noche en la Batcueva", "Repasa la campaña en la cueva (0/3)")
	hud.hint("%s/%s  caminar · %s  examinar" % [InputSetup.label_for("move_left"), InputSetup.label_for("move_right"), InputSetup.label_for("interact")])


func _mark_seen(key: String) -> void:
	seen[key] = true
	MissionManager.update_detail("Repasa la campaña en la cueva (%d/3)" % seen.size())
	if seen.size() >= 3:
		GameState.flags["ch8a_cp"] = 1
		CampaignManager.save_checkpoint()
		_tour_done()


func _tour_done() -> void:
	stage = 2
	(points["ordenador"] as StoryPoint).enabled = true
	MissionManager.update_detail("Cierra el expediente de Enygma en la Batcomputadora")
	DialogueManager.say("ALFRED", "El expediente de Enygma le espera, señor. Cuanto antes lo cierre, antes podré cerrar yo los ojos.")


# ------------------------------------------------------------------ puntos

func _on_trophies() -> void:
	busy = true
	var C = CinematicManager
	await C.begin(camera, player)
	player.facing = 1 if OX + BatcaveKit.TROPHY_X > player.global_position.x else -1
	await C.camera_to(Vector2(OX + BatcaveKit.TROPHY_X, -300.0), 1.3, 1.0)
	await C.line("BRUCE_CUEVA", "El paraguas de Cobblepot. Lucius dice que el cañón aún dispara. Gordon dice que, como prueba, no vale nada: sus abogados ya lo han dejado en la calle.", "neutral")
	C.sfx("armor", -6.0)
	(cave["trophy"] as BatcaveKit.TrophyCase).module_in = true
	await C.wait(0.5)
	await C.line("BRUCE_CUEVA", "Y el módulo de Nygma. El primer acertijo que dejó en mis pantallas. Todavía late en verde.", "serio")
	await C.line("BRUCE_CUEVA", "La bala del .38 de mi primera patrulla. Sin traje. No vuelvo a salir así.", "serio")
	await C.line("ALFRED_BATCUEVA", "Un pequeño museo de malas decisiones ajenas. Su madre habría preferido cuadros, señor.", "sarcastico")
	await C.line("BRUCE_CUEVA", "Ella habría entendido por qué están aquí. Para no olvidar cómo piensan.", "neutral")
	await C.end()
	busy = false
	_mark_seen("vitrina")


func _on_armory() -> void:
	busy = true
	var C = CinematicManager
	await C.begin(camera, player)
	player.facing = 1 if OX + BatcaveKit.ARMORY_X > player.global_position.x else -1
	await C.camera_to(Vector2(OX + BatcaveKit.ARMORY_X + 80.0, -320.0), 1.2, 1.0)
	await C.line("BRUCE_CUEVA", "Dos impactos de fusil en la placa dorsal y quemaduras de ácido en la capa. El traje ha aguantado lo que yo no habría aguantado.", "serio")
	await C.line("ALFRED_BATCUEVA", "El señor Fox ya ha pedido placas nuevas. Bajo la partida de «ascensores», creo.", "sarcastico")
	await C.line("BRUCE_CUEVA", "Que sean más ligeras. En la pasarela, Nygma me oyó llegar por el ruido de las botas.", "neutral")
	await C.end()
	busy = false
	_mark_seen("armeria")


func _on_simulator() -> void:
	busy = true
	var C = CinematicManager
	await C.begin(camera, player)
	await C.camera_to(Vector2(OX + BatcaveKit.SIM_X, -300.0), 1.0, 1.0)
	C.sfx("zap", -8.0)
	await C.line("SIMULADOR", "RECREACIÓN · ACE CHEMICALS · MERCENARIOS DE ENYGMA · DOS RONDAS", "neutral")
	await C.line("BRUCE_CUEVA", "Otra vez. Sin la capucha.", "serio")
	await C.end()
	busy = false
	player.global_position = Vector2(OX + BatcaveKit.SIM_X, 0)
	sim.start(2)
	MissionManager.update_detail("Simulación · ronda 1/2")
	hud.hint("%s golpe · %s contraataque · %s esquivar" % [InputSetup.label_for("attack_light"), InputSetup.label_for("counter"), InputSetup.label_for("dodge")])


func _on_sim_finished(completed: bool) -> void:
	if completed:
		DialogueManager.say("SISTEMA", "SIMULACIÓN COMPLETADA · SIN DAÑOS ESTRUCTURALES")
		DialogueManager.say("ALFRED", "Si ya ha terminado de pegarle a la luz, señor, el resto de la cueva sigue aquí.")
		if not seen.has("simulador"):
			_mark_seen("simulador")
		return
	# abortada: se vuelve a ofrecer
	DialogueManager.say("ALFRED", "Sin la capucha, los golpes duelen igual. Respire y vuelva a intentarlo.")
	var p: StoryPoint = points["simulador"]
	p.done = false
	p.enabled = true
	MissionManager.update_detail("Repasa la campaña en la cueva (%d/3)" % seen.size())


func _on_player_died() -> void:
	sim.stop(false)
	await get_tree().create_timer(0.8).timeout
	GameState.heal_full()
	player.revive_at(Vector2(OX + BatcaveKit.SIM_X - 600.0, 0))


# ------------------------------------------------------------------ expediente

func _on_computer() -> void:
	if stage != 2:
		return
	busy = true
	var C = CinematicManager
	var comp: BatcaveKit.Batcomputer = cave["computer"]
	player.global_position = Vector2(OX + BatcaveKit.COMPUTER_X - 60.0, 0)
	player.facing = 1
	await C.begin(camera, player)
	alfred.walk_to(OX + BatcaveKit.COMPUTER_X - 240.0, 100.0)
	await C.camera_to(Vector2(OX + BatcaveKit.COMPUTER_X - 60.0, -330.0), 1.05, 1.2)
	C.sfx("type", -6.0)
	comp.mode = "case"
	await C.line("VISOR", "EXPEDIENTE · EDWARD NYGMA · ENYGMA · ESTADO: DETENIDO", "neutral")
	alfred.face(1)
	await C.line("ALFRED_BATCUEVA", "Antes de que lo archive, señor… Edward Nygma sabe quién es usted. Sabe dónde vive. Sabe dónde duerme, si es que duerme.", "preocupado")
	await C.line("BRUCE_CUEVA", "Lo sabe. Y nunca lo dirá.", "serio")
	await C.line("ALFRED_BATCUEVA", "Perdone que no comparta su fe en la discreción de un hombre que secuestró todas las pantallas de Gotham.", "preocupado")
	await C.line("BRUCE_CUEVA", "No es fe. Es su ego. Nygma no quiere que Gotham sepa quién es Batman: quiere ser el único que lo sabe.", "neutral")
	await C.line("BRUCE_CUEVA", "Si lo cuenta, la respuesta deja de ser suya. Cualquier periodista, cualquier taxista, cualquier idiota de Gotham tendría gratis lo que a él le costó tres semanas. Tendría que compartir el mérito de haber resuelto el mayor acertijo de la ciudad.", "serio")
	await C.line("ALFRED_BATCUEVA", "De modo que su secreto está a salvo… porque el único hombre que lo conoce es demasiado vanidoso para regalarlo.", "neutral")
	await C.line("BRUCE_CUEVA", "El candado más fuerte de Gotham. Y la llave la tiene él, en una celda, mirando la pared.", "serio")
	await C.line("ALFRED_BATCUEVA", "Recuérdeme no presentarle nunca a un psiquiatra.", "sarcastico")
	C.hide_dialogue()
	await C.end()
	_open_case_file()


func _open_case_file() -> void:
	if case_ui != null:
		return
	player.lock(true)
	var layer := CanvasLayer.new()
	layer.layer = 45
	add_ui(layer)
	case_ui = CaseFileUI.new()
	case_ui.set_anchors_preset(Control.PRESET_FULL_RECT)
	layer.add_child(case_ui)
	case_ui.closed.connect(_on_case_closed)
	MissionManager.update_detail("Sella los tres casos y activa el protocolo final")


func _on_case_closed() -> void:
	var t := case_ui.create_tween()
	t.tween_property(case_ui, "modulate:a", 0.0, 0.5)
	await t.finished
	case_ui.get_parent().queue_free()
	case_ui = null
	player.lock(false)
	stage = 3
	(cave["computer"] as BatcaveKit.Batcomputer).mode = "closed"
	GameState.add_document("doc_enygma")
	_play_closing()


func _play_closing() -> void:
	var C = CinematicManager
	busy = true
	await C.begin(camera, player)
	C.sfx("scan_done", -2.0)
	await C.line("VISOR", "GOTHAM · ARCHIVO CERRADO · PROTOCOLO FINAL ACTIVO: VIGILANCIA PASIVA DE LA CIUDAD", "neutral")
	await C.line("ALFRED_BATCUEVA", "Señor… mire la ciudad.", "neutral")
	C.hide_dialogue()
	var mouth: BatcaveKit.CaveMouth = cave["mouth"]
	await C.camera_to(Vector2(OX + BatcaveKit.MOUTH_X + 60.0, -420.0), 1.0, 2.4)
	C.sfx("spotlight", -4.0)
	var t := create_tween()
	t.tween_method(mouth.set_signal, 0.0, 1.0, 1.6)
	await C.wait(1.8)
	await C.line("BRUCE_CUEVA", "Gordon.", "neutral")
	await C.line("ALFRED_BATCUEVA", "¿Una emergencia?", "preocupado")
	await C.line("BRUCE_CUEVA", "No. Es su manera de dar las gracias. Esta noche, Gotham puede dormir.", "neutral")
	await C.line("ALFRED_BATCUEVA", "Entonces quizá su protector también. Arriba le esperan una cama y un amanecer, señor. Ninguno de los dos muerde.", "sarcastico")
	C.hide_dialogue()
	await C.wait(1.2)
	GameState.flags.erase("ch8a_cp")
	CampaignManager.cover()
	await C.end()
	finish_part()


func level_process(_delta: float) -> void:
	# Alfred mira hacia Bruce cuando está cerca
	if is_instance_valid(alfred) and not CinematicManager.active and absf(alfred.global_position.x - player.global_position.x) < 500.0:
		alfred.look_at_x(player.global_position.x)


func _bats() -> Node2D:
	var CaveScript = load("res://scenes/chapters/chapter2_batcave_wounded.gd")
	var b: Node2D = CaveScript.BatSwarm.new()
	b.position = Vector2(OX + 600.0, -620.0)
	return b


## Cierre del expediente en la Batcomputadora: tres casos que sellar
## (←/→ o clic para elegir, Interactuar para sellar) y el protocolo final
## (mantener Interactuar).
class CaseFileUI:
	extends Control
	signal closed

	const CASES := [
		["OSWALD COBBLEPOT", "MUELLE 14", "VIGILANCIA"],
		["GCPD · COMISARÍA CENTRAL", "J. GORDON", "ALIADO"],
		["EDWARD NYGMA", "ACE CHEMICALS", "ARCHIVADO"],
	]
	const PORTRAITS := ["cobblepot", "gordon", "nygma"]
	var sel: int = 0
	var sealed: Array = [false, false, false]
	var hold_k: float = 0.0
	var done: bool = false
	var _t: float = 0.0
	var _stamp: Array = [0.0, 0.0, 0.0]
	var _cards: Array = []

	func _ready() -> void:
		mouse_filter = Control.MOUSE_FILTER_STOP
		CinematicManager.ui_modal = true
		for i in 3:
			var f: PanelContainer = UIKit.portrait_frame(PORTRAITS[i], Vector2(150, 150), "neutral")
			add_child(f)
			_cards.append(f)
		_layout()
		resized.connect(_layout)

	func _exit_tree() -> void:
		CinematicManager.ui_modal = false

	func _layout() -> void:
		for i in _cards.size():
			(_cards[i] as Control).position = _card_rect(i).position + Vector2(85, 40)

	func _card_rect(i: int) -> Rect2:
		var w: float = 320.0
		var gap: float = 40.0
		var x0: float = size.x * 0.5 - (3.0 * w + 2.0 * gap) * 0.5
		return Rect2(x0 + i * (w + gap), size.y * 0.5 - 230.0, w, 380.0)

	func all_sealed() -> bool:
		return not (false in sealed)

	## Para las pruebas: sella todo y activa el protocolo.
	func solve() -> void:
		for i in 3:
			_seal(i)
		_finish()

	func _seal(i: int) -> void:
		if sealed[i]:
			return
		sealed[i] = true
		_stamp[i] = 1.0
		AudioManager.play("armor", Vector2.INF, -4.0)
		if all_sealed():
			sel = 3

	func _finish() -> void:
		if done:
			return
		done = true
		AudioManager.play("scan_done", Vector2.INF, -2.0)
		get_tree().create_timer(1.0).timeout.connect(func() -> void: closed.emit())

	func _gui_input(event: InputEvent) -> void:
		if done or not (event is InputEventMouseButton) or not (event as InputEventMouseButton).pressed:
			return
		var p: Vector2 = (event as InputEventMouseButton).position
		for i in 3:
			if _card_rect(i).has_point(p):
				sel = i
				_seal(i)

	func _process(delta: float) -> void:
		_t += delta
		for i in 3:
			_stamp[i] = maxf(0.0, float(_stamp[i]) - delta * 2.0)
		if not done:
			if not all_sealed():
				if Input.is_action_just_pressed("move_left") or Input.is_action_just_pressed("ui_left"):
					sel = posmod(sel - 1, 3)
					AudioManager.play("ui_move", Vector2.INF, -12.0, 0.0)
				if Input.is_action_just_pressed("move_right") or Input.is_action_just_pressed("ui_right"):
					sel = posmod(sel + 1, 3)
					AudioManager.play("ui_move", Vector2.INF, -12.0, 0.0)
				if Input.is_action_just_pressed("interact") or Input.is_action_just_pressed("ui_accept") or Input.is_action_just_pressed("jump"):
					_seal(sel)
			else:
				var press: bool = Input.is_action_pressed("interact") or Input.is_action_pressed("ui_accept") or Input.is_action_pressed("jump") or Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT)
				hold_k = clampf(hold_k + (delta / 1.0 if press else -delta * 2.0), 0.0, 1.0)
				if hold_k >= 1.0:
					_finish()
		queue_redraw()

	func _draw() -> void:
		draw_rect(Rect2(Vector2.ZERO, size), Color(0.008, 0.012, 0.02, 0.9))
		var m: Font = UIKit.mono_font()
		var tf: Font = UIKit.title_font()
		draw_string(tf, Vector2(size.x * 0.5 - 450, size.y * 0.5 - 290), "ARCHIVO DE GOTHAM", HORIZONTAL_ALIGNMENT_CENTER, 900, 40, GOLD)
		for i in 3:
			var r: Rect2 = _card_rect(i)
			var on: bool = i == sel and not all_sealed()
			var green: bool = i == 2
			var edge: Color = GREEN if green else STEEL
			draw_rect(r, Color(0.04, 0.06, 0.09, 0.95))
			draw_rect(r, Color(edge.r, edge.g, edge.b, 0.9 if on else 0.35), false, 3.0 if on else 1.5)
			draw_string(m, r.position + Vector2(16, 222), String(CASES[i][0]), HORIZONTAL_ALIGNMENT_CENTER, r.size.x - 32, 16, Color(0.9, 0.92, 0.95))
			draw_string(m, r.position + Vector2(16, 250), String(CASES[i][1]), HORIZONTAL_ALIGNMENT_CENTER, r.size.x - 32, 13, Color(edge.r, edge.g, edge.b, 0.7))
			if sealed[i]:
				# sello en diagonal
				var c: Vector2 = r.position + Vector2(r.size.x * 0.5, 315)
				var k: float = 1.0 + float(_stamp[i]) * 0.6
				var col: Color = GOLD if i != 2 else GREEN
				draw_set_transform(c, -0.12, Vector2(k, k))
				draw_rect(Rect2(-110, -24, 220, 48), Color(col.r, col.g, col.b, 0.9), false, 3.0)
				draw_string(tf, Vector2(-104, 12), String(CASES[i][2]), HORIZONTAL_ALIGNMENT_CENTER, 208, 26, col)
				draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
			elif on:
				var a: float = 0.5 + 0.5 * sin(_t * 5.0)
				draw_string(m, r.position + Vector2(16, 322), "%s  SELLAR" % InputSetup.label_for("interact"), HORIZONTAL_ALIGNMENT_CENTER, r.size.x - 32, 15, Color(GOLD.r, GOLD.g, GOLD.b, a))
		# protocolo final
		var pr := Rect2(size.x * 0.5 - 260, size.y * 0.5 + 190, 520, 64)
		var ready: bool = all_sealed()
		draw_rect(pr, Color(0.05, 0.07, 0.1, 0.95))
		draw_rect(Rect2(pr.position, Vector2(pr.size.x * hold_k, pr.size.y)), Color(GOLD.r, GOLD.g, GOLD.b, 0.35))
		draw_rect(pr, Color(GOLD.r, GOLD.g, GOLD.b, 0.9 if ready else 0.2), false, 2.0)
		var label: String = "PROTOCOLO FINAL" if not done else "GOTHAM · ARCHIVO CERRADO"
		draw_string(tf, pr.position + Vector2(0, 42), label, HORIZONTAL_ALIGNMENT_CENTER, pr.size.x, 28, GOLD if ready else Color(0.5, 0.5, 0.5))
		if ready and not done:
			draw_string(m, pr.position + Vector2(0, 92), "MANTÉN %s" % InputSetup.label_for("interact"), HORIZONTAL_ALIGNMENT_CENTER, pr.size.x, 14, Color(STEEL.r, STEEL.g, STEEL.b, 0.7))
