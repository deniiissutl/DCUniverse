extends ChapterLevel
## CAPÍTULO 7 · ACTO 7C — ENFRENTAMIENTO DEFINITIVO CONTRA ENYGMA (23:56 HRS).
## La pasarela central de Ace Chemicals, sobre la gran cuba. Edward Nygma emite
## desde su cabina blindada: a medianoche, toda Gotham sabrá quién es Batman.
## Derrota rápida en tres impactos: cada fase termina con Enygma fuera de su
## cabina, aturdido sobre la pasarela, y un golpe de Batman.
##   Fase 1: dos torretas del techo (el humo las ciega), una oleada corta y dos
##           paneles de control de la cabina que se abren a ratos: Batarang.
##   Fase 2: Enygma pierde los nervios: electrifica la pasarela por tramos,
##           baja dos nodos colgantes (Batgarra) y manda otra oleada.
##   Fase 3: el acertijo final. La emisión arranca; tres paneles con tres
##           respuestas. Batarang a la correcta antes de que la barra se llene.
##   Final:  Enygma acorralado amenaza con pulsar el botón… y no lo hace: si
##           toda Gotham lo supiera, el secreto dejaría de ser suyo. Batman
##           apaga la planta y lo entrega esposado a Jim Gordon y al GCPD en
##           las puertas de Ace Chemicals (enlace con el Capítulo 8).
## Punto de control al empezar cada fase.

const P := preload("res://scenes/chapters/chapter7_piezas.gd")
const R := preload("res://scenes/chapters/chapter5_rotunda.gd")
const A := preload("res://scenes/chapters/chapter7_ace_art.gd")
const GOLD := Color("#C9A24B")
const GREEN := Color("#00FF66")

const LEVEL_R := 3800.0
const CEIL_Y := -1000.0
const CABIN_X := 3000.0
const CABIN_Y := -460.0
const ENTRY_X := 300.0
const DAZE_X := 2640.0
const GATE_X := 5000.0
const BROADCAST_TIME := 75.0

const RIDDLE := "Si me compartes, dejo de existir. ¿Qué soy?"
const ANSWERS := [["UNA PROMESA", false, Vector2(770.0, -650.0)], ["UN SECRETO", true, Vector2(2540.0, -600.0)], ["UNA MÁSCARA", false, Vector2(3520.0, -600.0)]]

var stage: int = 0   # 0 intro · 1-3 fases · 4 final
var hits: int = 0
var cabin: P.ControlCabin
var nygma: StoryActor
var screen: P.BroadcastScreen
var turrets: Array = []
var nodes1: Array = []
var nodes2: Array = []
var traps: Array = []
var panels: Array = []
var wave1: Array = []
var wave2: Array = []
var strike: StoryPoint
var gate_layers: Array = []   # planta y Batseñal de la escena final
var traces: Array = []   # rastreo de la Visión Detective por fase: nodos de pared, colgantes, paneles
var _checkpoint := Vector2(ENTRY_X + 200.0, 0)
var _failing: bool = false
var _exposed: bool = false
var _taunt_t: float = 12.0
var _taunt_i: int = 0
var _trap_t: float = 3.0
var _trap_i: int = 0
var _hinted_wave: bool = false
var _broadcast: float = 0.0

const TAUNTS_1 := [
	"¿Sabes qué es lo mejor de esta pasarela? Que solo tiene dos salidas, y las dos son mías.",
	"Las torretas no piensan, detective. Por eso no se equivocan.",
	"Cuatro minutos. Toda Gotham afinando el oído. ¿Qué cara pondrá Lucius Fox?",
	"Los paneles de la cabina, murciélago. Están a la vista. Como tú, desde hace apenas unas semanas.",
]
const TAUNTS_2 := [
	"¡Deja de romper mis cosas! ¡Cada nodo es una obra de arte!",
	"¡Esto no es un combate, es un examen! ¡Y lo estás suspendiendo con violencia!",
	"¡El suelo! ¡Mira el suelo, Bruce! …Uy. ¿Lo he dicho en voz alta?",
	"¡Nadie me gana en mi propia planta! ¡NADIE!",
]
const TAUNTS_3 := [
	"Tic, tac. La respuesta está en la pregunta. Siempre lo está.",
	"Piénsalo bien. Un error y la barra corre más que tú.",
	"Tres paneles. Una verdad. Qué metáfora tan bonita para tu vida, ¿verdad?",
]


func _ready() -> void:
	area_name = "ACE CHEMICALS · PASARELA CENTRAL"
	setup_base(-100.0, LEVEL_R, Color(0.52, 0.54, 0.6))
	build_storm_sky(Vector2(0.62, 0.1))
	var art := P.AceArt.new()
	art.mode = "walkway"
	art.from_x = -400.0
	art.to_x = LEVEL_R + 400.0
	art.top_y = CEIL_Y - 400.0
	world.add_child(art)
	build_ground(Color("#1c1f24"), Color("#020305"), false)
	_build_room()
	_build_gates()
	build_player("batman", _checkpoint)
	player.armor_mul = 0.6
	camera.limit_top = int(CEIL_Y - 60.0)
	build_ui()
	GameState.usable_gadgets = ["disco", "humo"]
	GameState.gadget_index = 0
	GameState.smoke_charges = maxi(GameState.smoke_charges, 4)
	player.died.connect(_on_player_died)
	AudioManager.set_rain(true, -24.0)
	AudioManager.set_music_state("tension")
	var cp: int = int(GameState.flags.get("ch7c_cp", 0))
	if cp >= 1:
		_quick_start(cp)
	else:
		_play_intro()


# =================================================================== escenario

func _build_room() -> void:
	WorldPieces.block(world, 40.0, 0, Vector2(80, -CEIL_Y), "door", false)
	WorldPieces.block(world, LEVEL_R - 40.0, 0, Vector2(80, -CEIL_Y), "wall", false)
	# la cabina de Enygma sobre su pedestal
	WorldPieces.block(world, CABIN_X, 0, Vector2(380, -CABIN_Y), "pedestal")
	cabin = P.ControlCabin.new()
	cabin.position = Vector2(CABIN_X, CABIN_Y)
	world.add_child(cabin)
	nygma = actor("nygma", Vector2(CABIN_X - 60.0, CABIN_Y), -1)
	nygma.set_pose("upright")
	nygma.z_index = 2
	# pasarelas superiores para moverse por altura
	WorldPieces.platform(world, 560.0, -520.0, 420.0, "metal")
	WorldPieces.hook(world, 600.0, -520.0)
	WorldPieces.hook(world, 940.0, -520.0)
	WorldPieces.platform(world, 1700.0, -620.0, 360.0, "metal")
	WorldPieces.hook(world, 1740.0, -620.0)
	WorldPieces.hook(world, 2020.0, -620.0)
	WorldPieces.platform(world, CABIN_X - 190.0, CABIN_Y - 320.0, 380.0, "metal")
	WorldPieces.hook(world, CABIN_X - 170.0, CABIN_Y - 320.0)
	WorldPieces.hook(world, CABIN_X + 170.0, CABIN_Y - 320.0)
	WorldPieces.platform(world, 3360.0, -400.0, 320.0, "metal")
	WorldPieces.hook(world, 3380.0, -400.0)
	WorldPieces.hook(world, 3660.0, -400.0)
	WorldPieces.gargoyle(world, 1260.0, -380.0, 1, "beam")
	for x in [900.0, 2150.0]:
		var l := WorldPieces.lamp(world, x, -880.0, 380.0, true, 120.0)
		l.color = Color(1.0, 0.88, 0.6)
	var bl := WorldPieces.lamp(world, CABIN_X, CEIL_Y + 10.0, 520.0, true, 140.0)
	bl.color = Color(0.55, 1.0, 0.75)
	screen = P.BroadcastScreen.new()
	screen.position = Vector2(1300.0, -780.0)
	screen.size_px = Vector2(500, 280)
	screen.countdown = "00:04:00"
	world.add_child(screen)
	for x in [1100.0, 2250.0]:
		var t := R.Turret.new()
		t.position = Vector2(x, CEIL_Y + 250.0)
		t.mount = 250.0
		world.add_child(t)
		turrets.append(t)
	for p in [[300.0, -640.0, 0.0], [3660.0, -700.0, 1.6]]:
		var n := R.WallNode.new()
		n.position = Vector2(float(p[0]), float(p[1]))
		n.phase_off = float(p[2])
		n.destroyed.connect(_on_node_down)
		world.add_child(n)
		nodes1.append(n)
	for x in [1450.0, 2450.0]:
		var h := R.HangingNode.new()
		h.position = Vector2(x, -470.0)
		h.ceil_y = CEIL_Y
		h.destroyed.connect(_on_node_down)
		world.add_child(h)
		nodes2.append(h)
	for x in [520.0, 1150.0, 1800.0, 2350.0]:
		var f := R.FloorTrap.new()
		f.position = Vector2(x, 0)
		world.add_child(f)
		traps.append(f)
	for a in ANSWERS:
		var pn := P.AnswerPanel.new()
		pn.text = String(a[0])
		pn.correct = bool(a[1])
		pn.position = a[2]
		pn.chosen.connect(_on_answer)
		world.add_child(pn)
		panels.append(pn)
	# Visión Detective: cada nodo y cada panel cablea la cabina de Enygma
	for group in [nodes1, nodes2, panels]:
		var tr := P.DetTrace.new()
		tr.mark = group != panels
		tr.active = false
		for k in group.size():
			var n: Node2D = group[k]
			var lane: float = CABIN_Y - 340.0 - traces.size() * 12.0 - k * 6.0
			var cx: float = CABIN_X + (k - 0.5) * 60.0
			tr.links.append([n, PackedVector2Array([n.global_position, Vector2(n.global_position.x, lane), Vector2(cx, lane), Vector2(cx, CABIN_Y - 300.0)])])
		world.add_child(tr)
		traces.append(tr)
	strike = StoryPoint.new()
	strike.label = "Golpear a Enygma"
	strike.position = Vector2(DAZE_X, 0)
	strike.reach = 150.0
	strike.one_shot = false
	strike.marker_offset = Vector2(0, -260)
	strike.marker_color = Color("#DC2626")
	strike.enabled = false
	strike.used.connect(_on_strike)
	world.add_child(strike)


## Las puertas de Ace Chemicals (escena final, fuera de la zona jugable): la
## planta por capas detrás y la Batseñal en las nubes, ocultas hasta el final.
func _build_gates() -> void:
	var g := GatesArt.new()
	g.position = Vector2(GATE_X, 0)
	world.add_child(g)
	for d in [[0.3, Color("#0b0f15"), 0.5, 7701], [0.55, Color("#0f141b"), 1.0, 7702]]:
		var layer := A.AcePlantLayer.new()
		layer.scroll = float(d[0])
		layer.col = d[1]
		layer.detail = float(d[2])
		layer.seed_ = int(d[3])
		layer.fit(GATE_X - 1200.0, GATE_X + 1800.0)
		layer.visible = false
		world.add_child(layer)
		parallax.append(layer)
		gate_layers.append(layer)
	var sig := A.BatSignalSky.new()
	sig.visible = false
	world.add_child(sig)
	parallax.append(sig)
	gate_layers.append(sig)


func _thug(id: String, x: float, kind_: Thug.Kind, weapon_: String) -> Thug:
	var e := Thug.new()
	e.enemy_id = id
	e.kind = kind_
	e.weapon = weapon_
	e.display_name = "Mercenario de Enygma"
	e.post = true
	e.post_facing = -1 if x > player.global_position.x else 1
	e.position = Vector2(x, 0)
	e.nav_min_x = 160.0
	e.nav_max_x = CABIN_X - 230.0
	world.add_child(e)
	e.setup_refs(player, director)
	e.enemy_neutralized.connect(func(silent: bool) -> void: GameState.add_fear(5.0 if silent else 3.0))
	return e


# =================================================================== guion

func _play_intro() -> void:
	var C = CinematicManager
	busy = true
	player.global_position = Vector2(ENTRY_X, 0)
	player.facing = 1
	await C.begin(camera, player, {"black": true})
	await C.camera_cut(Vector2(1800.0, -520.0), 0.5)
	C.caption("ACE CHEMICALS · PASARELA CENTRAL", "23:56 HRS · Cuatro minutos para la medianoche")
	await C.fade_in(0.6)
	C.sfx("elevator", -4.0)
	C.shake(4.0, 0.4)
	await C.camera_to(Vector2(CABIN_X - 60.0, CABIN_Y - 200.0), 1.0, 1.6)
	await C.line("NYGMA_ACE", "Bruce. ¿Puedo llamarte Bruce? Después de lo de anoche, creo que ya tenemos confianza.", "sonrisa")
	if String(GameState.flags.get("ch6_respuesta", "")) == "negar":
		await C.line("NYGMA_ACE", "«Te equivocas de hombre, Nygma.» Lo tengo grabado. Lo pondré de fondo mientras Gotham descubre que no me equivocaba.", "sonrisa")
	else:
		await C.line("NYGMA_ACE", "Anoche no dijiste nada. Silencio. Lo entiendo: es difícil hablar cuando alguien te ha leído entero.", "sonrisa")
	await C.line("BATMAN_TRAJE", "Las válvulas están bloqueadas, los operarios están fuera y tus hombres, en el suelo. Se acabó, Edward.", "serio")
	await C.line("NYGMA_ACE", "¿Se acabó? Querido, esto es el final. Y los finales tienen tres actos.", "sonrisa")
	C.sfx("alarm", -8.0)
	for t in turrets:
		(t as R.Turret).active = true
	await C.camera_to(Vector2(1700.0, CEIL_Y + 300.0), 0.6, 1.4)
	await C.line("NYGMA_ACE", "Primer acto: mi cabina. Dos paneles la sostienen y solo se abren cuando yo parpadeo. ¿Me ves parpadear?", "sonrisa")
	await C.line("ALFRED", "Las torretas fijan el blanco antes de disparar, señor. El humo debería cegarlas, igual que en el museo.", "preocupado")
	C.hide_dialogue()
	await C.camera_to(player.global_position + Vector2(240, -200), 0.85, 1.0)
	await C.end()
	busy = false
	_start_phase1()


func _set_trace(i: int) -> void:
	for k in traces.size():
		(traces[k] as P.DetTrace).active = k == i


func _start_phase1() -> void:
	stage = 1
	_set_trace(0)
	_exposed = false
	_checkpoint = Vector2(ENTRY_X + 200.0, 0)
	_taunt_t = 12.0
	_taunt_i = 0
	cabin.shield = 1.0
	cabin.rage = 0.0
	for t in turrets:
		(t as R.Turret).active = true
	for n in nodes1:
		(n as R.WallNode).armed = true
	AudioManager.set_music_state("combat")
	hud.boss_show("ENYGMA", [1.0 / 3.0, 2.0 / 3.0])
	hud.boss_set(1.0 - hits / 3.0)
	wave1 = [
		_thug("ch7c_a1", 1400.0, Thug.Kind.THUG, "pipe"),
		_thug("ch7c_a2", 1800.0, Thug.Kind.THUG, ""),
		_thug("ch7c_a3", 2200.0, Thug.Kind.THUG, "knife"),
	]
	for e in wave1:
		(e as Thug).go_combat(true)
	MissionManager.set_objective("La pasarela central", "Revienta los paneles de la cabina de Enygma")
	hud.hint("%s Batarang a los paneles abiertos · %s humo contra las torretas" % [InputSetup.label_for("gadget_use"), InputSetup.label_for("gadget_next")])
	_save_cp(1)


func _start_phase2() -> void:
	stage = 2
	_set_trace(1)
	_exposed = false
	_checkpoint = Vector2(1500.0, 0)
	_taunt_t = 6.0
	_taunt_i = 0
	_trap_t = 3.0
	cabin.shield = 1.0
	cabin.rage = 1.0
	for t in turrets:
		(t as R.Turret).active = false
	for n in nodes1:
		(n as R.WallNode).kill_silent()
	for h in nodes2:
		(h as R.HangingNode).lower()
	for f in traps:
		(f as R.FloorTrap).reset()
	wave2 = [
		_thug("ch7c_b1", 700.0, Thug.Kind.THUG, "bat"),
		_thug("ch7c_b2", 2000.0, Thug.Kind.BRUTE, ""),
		_thug("ch7c_b3", 2400.0, Thug.Kind.THUG, "knife"),
	]
	for e in wave2:
		(e as Thug).go_combat(true)
	MissionManager.set_objective("La pasarela central", "Arranca con la Batgarra los nodos colgantes")
	hud.hint("%s Batgarra: arranca los nodos · cuidado con la pasarela electrificada" % InputSetup.label_for("grapple"))
	hud.boss_set(1.0 - hits / 3.0)
	_save_cp(2)


func _start_phase3() -> void:
	stage = 3
	_set_trace(2)
	_exposed = false
	_checkpoint = Vector2(1500.0, 0)
	_taunt_t = 8.0
	_taunt_i = 0
	_trap_t = 4.0
	_broadcast = 0.0
	cabin.shield = 1.0
	cabin.rage = 1.0
	cabin.broadcast = 0.0
	for n in nodes1:
		(n as R.WallNode).kill_silent()
	for h in nodes2:
		(h as Node).set("dead", true)
	for f in traps:
		(f as R.FloorTrap).reset()
	(turrets[1] as R.Turret).active = true
	for pn in panels:
		(pn as P.AnswerPanel).enabled = true
		(pn as P.AnswerPanel).dead = false
	MissionManager.set_objective("El acertijo final", "«%s» · Batarang a la respuesta correcta" % RIDDLE)
	hud.boss_set(1.0 - hits / 3.0)
	_save_cp(3)


func _play_phase2() -> void:
	var C = CinematicManager
	busy = true
	await C.begin(camera, player)
	await C.camera_to(Vector2(CABIN_X - 60.0, CABIN_Y - 200.0), 1.0, 1.0)
	cabin.rage = 1.0
	C.shake(6.0, 0.5)
	C.sfx("alarm", -4.0)
	await C.line("NYGMA_ACE", "Eso. Ha. Dolido. ¿Tienes idea de lo que cuesta esta cara en un primer plano?", "ira")
	await C.line("NYGMA_ACE", "Segundo acto. Se acabaron las cortesías. ¡Toca la pasarela, a ver qué pasa!", "ira")
	C.hide_dialogue()
	await C.camera_to(Vector2(1800.0, -420.0), 0.55, 1.2)
	C.sfx("zap", -4.0)
	await C.wait(0.6)
	await C.camera_to(player.global_position + Vector2(200, -200), 0.85, 0.9)
	await C.end()
	busy = false
	_start_phase2()


func _play_phase3() -> void:
	var C = CinematicManager
	busy = true
	await C.begin(camera, player)
	await C.camera_to(Vector2(CABIN_X - 60.0, CABIN_Y - 200.0), 1.0, 1.0)
	C.shake(5.0, 0.4)
	await C.line("NYGMA_ACE", "¡Basta! ¡BASTA! Muy bien. Tercer acto. El único que importa.", "ira")
	C.sfx("hack", -2.0)
	cabin.broadcast = 0.05
	await C.camera_to(Vector2(1900.0, -640.0), 0.5, 1.2)
	await C.line("NYGMA_ACE", "La emisión ya ha empezado. Cuando esa barra se llene, Gotham sabrá quién eres. A menos que respondas a una última pregunta.", "sonrisa")
	await C.line("NYGMA_ACE", "«%s»" % RIDDLE, "sonrisa")
	await C.line("BATMAN_TRAJE", "…", "analiza")
	await C.line("NYGMA_ACE", "Tres paneles, tres respuestas. Elige con cuidado: cada error acelera la emisión.", "sonrisa")
	C.hide_dialogue()
	await C.camera_to(player.global_position + Vector2(220, -220), 0.85, 0.9)
	await C.end()
	busy = false
	_start_phase3()


## Continuar la partida a mitad del enfrentamiento.
func _quick_start(cp: int) -> void:
	hits = cp - 1
	player.global_position = Vector2(ENTRY_X + 200.0, 0)
	if cp >= 3:
		player.global_position = Vector2(1500.0, 0)
		_start_phase3()
	elif cp == 2:
		player.global_position = Vector2(1500.0, 0)
		_start_phase2()
	else:
		_start_phase1()
	camera.snap_to_target()
	hud.fade_from_black(0.6)
	hud.toast_msg("PUNTO DE CONTROL")


func _on_node_down() -> void:
	AudioManager.play("explosion", Vector2.INF, -10.0)
	GameState.shake(8.0, 0.3)
	GameState.add_fear(4.0)
	_check_progress()


func _count_dead(arr: Array) -> int:
	var n: int = 0
	for x in arr:
		if x.get("dead"):
			n += 1
	return n


func _all_down(arr: Array) -> bool:
	for n in arr:
		if not n.get("dead"):
			return false
	return true


func _wave_down(arr: Array) -> bool:
	for e in arr:
		if is_instance_valid(e) and not (e as Thug).is_down():
			return false
	return true


func _check_progress() -> void:
	if busy or CinematicManager.active or _exposed:
		return
	if stage == 1 and _all_down(nodes1):
		if _wave_down(wave1):
			_expose()
		elif not _hinted_wave:
			_hinted_wave = true
			DialogueManager.say("ALFRED", "Los paneles han caído, señor. Acabe con esos mercenarios: Enygma no saldrá de la cabina mientras le cubran.")
	elif stage == 2 and _all_down(nodes2) and _wave_down(wave2):
		_expose()


func _on_answer(correct: bool) -> void:
	if stage != 3 or _exposed:
		return
	if correct:
		for pn in panels:
			(pn as P.AnswerPanel).enabled = false
		DialogueManager.say("BATMAN", "Un secreto. Y tú no sabes guardar ninguno.")
		_expose()
	else:
		_broadcast = minf(0.95, _broadcast + 0.18)
		GameState.shake(6.0, 0.3)
		for f in traps:
			if not (f as R.FloorTrap).busy():
				(f as R.FloorTrap).arm()
		DialogueManager.say("ENYGMA", "¡Incorrecto! ¡Qué delicia! La barra te lo agradece.")


## Fin de cada fase: la cabina se abre y Enygma cae aturdido a la pasarela.
func _expose() -> void:
	_exposed = true
	_set_trace(-1)
	hud.det_counter = ""
	var C = CinematicManager
	busy = true
	director.clear()
	for t in turrets:
		(t as R.Turret).active = false
	for f in traps:
		(f as R.FloorTrap).reset()
	await C.begin(camera, player)
	await C.camera_to(Vector2(CABIN_X - 200.0, CABIN_Y - 120.0), 0.95, 0.9)
	C.sfx("glass", 0.0)
	C.shake(8.0, 0.5)
	var tw := create_tween()
	tw.tween_property(cabin, "shield", 0.0, 0.5)
	FX.burst(world, Vector2(CABIN_X - 160.0, CABIN_Y - 140.0), Color(0.75, 0.9, 1.0, 0.8), 22, 480.0, 0.8, 4.0)
	await C.wait(0.5)
	# Enygma sale despedido de la cabina
	nygma.set_pose("run_away")
	C.sfx("whoosh", -4.0)
	var t2 := create_tween()
	t2.tween_property(nygma, "global_position", Vector2(DAZE_X, 0), 0.6).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	await t2.finished
	C.sfx("land", 0.0)
	C.shake(5.0, 0.2)
	nygma.set_pose("kneel")
	var lines := [
		"¡Ay! ¡Mi cabina! ¡Mi preciosa cabina!",
		"¡No! ¡Las gafas otra vez no! ¡Espera, espera, podemos negociarlo!",
		"No… no puede ser. Era la respuesta perfecta. ¡ERA PERFECTA!",
	]
	await C.line("NYGMA_ACE", String(lines[clampi(stage - 1, 0, 2)]), "ira")
	C.hide_dialogue()
	await C.camera_to(player.global_position + Vector2(220, -200), 0.9, 0.7)
	await C.end()
	busy = false
	strike.enabled = true
	strike.global_position = Vector2(DAZE_X, 0)
	MissionManager.set_objective("La pasarela central", "Enygma está aturdido: ¡golpéalo!")


func _on_strike() -> void:
	if not _exposed or busy or CinematicManager.active:
		return
	strike.enabled = false
	hits += 1
	hud.boss_set(1.0 - hits / 3.0)
	var C = CinematicManager
	busy = true
	director.clear()
	await C.begin(camera, player)
	player.global_position = Vector2(DAZE_X - 110.0, 0)
	player.facing = 1
	nygma.face(-1)
	await C.camera_to(Vector2(DAZE_X - 60.0, -200.0), 1.25, 0.5)
	player.cine_pose = "punch"
	C.sfx("hit_heavy", 0.0)
	C.shake(10.0, 0.3)
	GameState.hitstop(0.08, 0.1)
	nygma.set_pose("fallen")
	FX.hit(world, nygma.global_position + Vector2(0, -150), true)
	await C.wait(0.5)
	player.cine_pose = ""
	if hits < 3:
		var back := [
			"¡Uno! ¡Eso ha sido UNO! Y ni siquiera estaba preparado. ¡Otra vez desde la cabina!",
			"¡Dos…! Ah… vale. Vale. Me queda la mejor pregunta. ¡Y esa no se responde a puñetazos!",
		]
		await C.line("NYGMA_ACE", String(back[hits - 1]), "ira")
		# cortina de humo verde: vuelve a la cabina por la escalerilla del pedestal
		C.sfx("smoke", 0.0)
		FX.burst(world, nygma.global_position + Vector2(0, -90), Color(0.2, 0.9, 0.45, 0.55), 40, 320.0, 1.3, 14.0, 0.0)
		await C.wait(0.5)
		nygma.global_position = Vector2(CABIN_X - 60.0, CABIN_Y)
		nygma.set_pose("upright")
		nygma.face(-1)
		C.hide_dialogue()
		await C.end()
		busy = false
		if hits == 1:
			_play_phase2()
		else:
			_play_phase3()
	else:
		C.hide_dialogue()
		await C.end()
		_play_final()


func level_process(delta: float) -> void:
	if CinematicManager.active or busy or _failing or stage < 1 or stage > 3:
		return
	if _exposed:
		return
	if stage == 1:
		hud.det_counter = "PANELES: %d/%d" % [_count_dead(nodes1), nodes1.size()]
	elif stage == 2:
		hud.det_counter = "NODOS: %d/%d" % [_count_dead(nodes2), nodes2.size()]
	else:
		hud.det_counter = "ACERTIJO: 0/1"
	_taunt_t -= delta
	if _taunt_t <= 0.0:
		var arr: Array = TAUNTS_1 if stage == 1 else (TAUNTS_2 if stage == 2 else TAUNTS_3)
		DialogueManager.say("ENYGMA", String(arr[_taunt_i % arr.size()]))
		_taunt_i += 1
		_taunt_t = 15.0 if stage == 1 else 11.0
	for t in turrets:
		var tu: R.Turret = t
		if tu.fired_at(player):
			player.receive_attack(20, tu, "bullet")
	if stage >= 2:
		_trap_t -= delta
		if _trap_t <= 0.0:
			var f: R.FloorTrap = traps[_trap_i % traps.size()]
			var best: R.FloorTrap = f
			var bd: float = 1e9
			for ft in traps:
				var d: float = absf((ft as R.FloorTrap).global_position.x - player.global_position.x)
				if d < bd and not (ft as R.FloorTrap).busy():
					bd = d
					best = ft
			if _trap_i % 2 == 0:
				f = best
			if not f.busy():
				f.arm()
			_trap_i += 1
			_trap_t = 2.4 if stage == 2 else 3.4
		for ft in traps:
			if (ft as R.FloorTrap).shocks(player):
				player.receive_attack(15, ft, "melee")
	if stage == 3:
		_broadcast += delta / BROADCAST_TIME
		cabin.broadcast = _broadcast
		var left: int = maxi(0, int((1.0 - _broadcast) * 240.0))
		screen.countdown = "00:%02d:%02d" % [left / 60, left % 60]
		if _broadcast >= 1.0:
			_broadcast_fail()
	_check_progress()


## La barra de emisión se llena: Enygma corta en el último segundo para
## repetir su número (la fase se reinicia).
func _broadcast_fail() -> void:
	if _failing:
		return
	_failing = true
	busy = true
	DialogueManager.clear()
	AudioManager.play("hack", Vector2.INF, 0.0)
	GameState.shake(8.0, 0.4)
	DialogueManager.say("ENYGMA", "¡Ah, ah, ah! Todavía no. Un buen final se ensaya. Desde el principio, detective: la pregunta sigue en pie.")
	await get_tree().create_timer(1.6).timeout
	await hud.fade_to_black(0.5)
	director.clear()
	GameState.heal_full()
	player.revive_at(_checkpoint)
	_start_phase3()
	camera.snap_to_target()
	hud.fade_from_black(0.6)
	hud.toast_msg("REINTENTO · EL ACERTIJO FINAL")
	await get_tree().create_timer(0.5).timeout
	_failing = false
	busy = false


func _play_final() -> void:
	stage = 4
	var C = CinematicManager
	busy = true
	director.clear()
	for t in turrets:
		(t as R.Turret).active = false
	for f in traps:
		(f as R.FloorTrap).reset()
	hud.boss_set(0.0)
	await C.begin(camera, player)
	hud.boss_hide()
	AudioManager.set_music_state("tension")
	# Enygma, acorralado contra la consola con el mando de la emisión en la mano
	player.global_position = Vector2(DAZE_X - 100.0, 0)
	player.facing = 1
	nygma.global_position = Vector2(DAZE_X + 10.0, 0)
	nygma.face(-1)
	nygma.set_pose("pinned")
	player.cine_pose = "grab"
	await C.camera_cut(Vector2(DAZE_X - 40.0, -210.0), 1.3)
	C.sfx("hit_light", -2.0)
	await C.line("NYGMA_ACE", "Espera. Espera. Mira lo que tengo en la mano. Un botón. La emisión sigue abierta.", "ira")
	await C.line("NYGMA_ACE", "Lo pulso y, en tres segundos, toda Gotham sabe que Bruce Wayne se viste de murciélago. Tú decides cómo acaba esto.", "sonrisa")
	var pick: int = await C.choice("BATMAN_TRAJE", "¿Qué le dices a Enygma?", PackedStringArray([
		"Llamarle el farol: «Púlsalo.»",
		"Hacerle pensar: «¿Y después, Edward? ¿Quién será el más listo?»",
	]))
	if pick == 0:
		GameState.flags["ch7_final"] = "farol"
		await C.line("BATMAN_TRAJE", "Púlsalo.", "serio")
		await C.line("NYGMA_ACE", "¿Qu…? ¿Crees que no lo haré? ¡Lo haré! Lo… haré…", "ira")
	else:
		GameState.flags["ch7_final"] = "ego"
		GameState.add_intelligence(1)
		await C.line("BATMAN_TRAJE", "¿Y después qué, Edward? Mañana lo sabrá cualquier taxista. Cualquier idiota de Gotham tendrá tu respuesta.", "analiza")
		await C.line("NYGMA_ACE", "Cualquier… idiota…", "ira")
	await C.wait(0.6)
	await C.line("NYGMA_ACE", "Si se lo digo a todos… ya no es mío. Es de ellos. De los que no lo merecen. De los que jamás lo habrían descubierto.", "ira")
	await C.line("NYGMA_ACE", "Tres semanas. Tres semanas para resolver el mejor acertijo de mi vida. ¿Y regalarlo? ¿A Gotham?", "ira")
	await C.line("BATMAN_TRAJE", "Ahí está tu respuesta. Un secreto deja de existir si lo compartes. Y tú no soportas que deje de ser tuyo.", "serio")
	# Batman le quita el mando y apaga la planta
	C.sfx("block", 0.0)
	C.shake(4.0, 0.2)
	await C.wait(0.3)
	await C.camera_to(Vector2(CABIN_X - 60.0, CABIN_Y - 220.0), 1.0, 0.9)
	C.sfx("zap", -2.0)
	cabin.broadcast = 0.0
	screen.on = 0.0
	screen.countdown = "00:00:00"
	await C.wait(0.5)
	await C.line("ALFRED", "Emisión cortada, señor. La torre se estabiliza y las pantallas de Gotham… solo muestran la lluvia. Feliz medianoche.", "sonrisa")
	await C.line("BATMAN_TRAJE", "Avisa a Gordon. Bajo con un paquete.", "serio")
	C.hide_dialogue()
	await C.fade_out(0.6)
	player.cine_pose = ""
	# ---- las puertas de Ace Chemicals: la entrega al GCPD
	camera.limit_right = int(GATE_X + 1400.0)
	for l in gate_layers:
		(l as Node2D).visible = true
	add_rain(700 if not GameState.low_gfx() else 300, Color(0.68, 0.76, 0.86, 0.3), 16, 1.0)
	AudioManager.set_rain(true, -6.0)
	var gordon := actor("gordon", Vector2(GATE_X + 420.0, 0), -1)
	gordon.set_pose("upright")
	var cop1 := actor("gcpd", Vector2(GATE_X + 620.0, 0), -1)
	var cop2 := actor("gcpd", Vector2(GATE_X + 760.0, 0), -1)
	cop2.set_pose("aim")
	player.global_position = Vector2(GATE_X - 60.0, 0)
	player.facing = 1
	nygma.global_position = Vector2(GATE_X + 60.0, 0)
	nygma.face(1)
	nygma.set_pose("hands_back")
	nygma.z_index = 0
	await C.camera_cut(Vector2(GATE_X + 160.0, -260.0), 0.9)
	C.caption("ACE CHEMICALS · PUERTA PRINCIPAL", "00:03 HRS")
	await C.fade_in(0.6)
	C.sfx("siren", -10.0)
	await C.line("AGENTE_ACE", "¡Teniente! ¡Es él! Y trae a…", "preocupado")
	await C.line("GORDON_ACE", "Bajad las armas. Ya.", "serio")
	cop2.set_pose("upright")
	gordon.walk_to(GATE_X + 220.0, 110.0)
	await C.wait(1.0)
	await C.line("NYGMA_ACE", "¡Teniente Gordon! ¡Qué honor! ¿Quiere saber quién es? ¡Pregúntemelo! Una sola pregunta y le doy la respuesta del siglo.", "sonrisa")
	await C.line("GORDON_ACE", "No.", "neutral")
	await C.line("NYGMA_ACE", "¿…No?", "ira")
	await C.line("GORDON_ACE", "Tengo una regla, Nygma: no hago preguntas cuyas respuestas no necesito. Esposado, en una planta química y a cuarenta segundos de mi coche. Eso es todo lo que necesito saber.", "serio")
	# los agentes se lo llevan
	cop1.walk_to(GATE_X + 140.0, 140.0)
	await C.wait(0.8)
	nygma.face(-1)
	await C.line("NYGMA_ACE", "¡Lo sé! ¿Me oye, Gotham? ¡LO SÉ! Y ninguno de vosotros lo sabrá nunca. ¡Nunca! Es mío…", "ira")
	var t3 := create_tween()
	t3.tween_property(nygma, "global_position:x", GATE_X + 900.0, 2.2)
	cop1.walk_to(GATE_X + 960.0, 140.0)
	await C.camera_to(Vector2(GATE_X + 200.0, -240.0), 1.05, 1.2)
	await C.line("GORDON_ACE", "Catorce operarios vivos, una nube que nunca salió y un genio que no sabe callarse. Buena noche.", "neutral")
	await C.line("GORDON_ACE", "Por cierto… la mandíbula. Me debes una.", "neutral")
	await C.line("BATMAN_TRAJE", "Lo sé.", "serio")
	# Gordon se gira hacia los coches… y Batman ya no está
	gordon.face(1)
	await C.wait(0.6)
	C.sfx("whoosh", -6.0)
	player.visible = false
	await C.wait(0.6)
	gordon.face(-1)
	await C.line("GORDON_ACE", "…Ni siquiera me deja darle las gracias.", "neutral")
	C.sfx("radio", -6.0)
	await C.line("ALFRED", "Vuelva a casa, señor. La Batcueva le espera… y un té que lleva tres horas enfriándose.", "sonrisa")
	await C.line("BATMAN_TRAJE", "Voy, Alfred.", "serio")
	C.hide_dialogue()
	GameState.add_document("doc_ace_emision")
	await C.chapter_card("CAPÍTULO 7 COMPLETADO · EL CLÍMAX EN ACE CHEMICALS", "A CONTINUACIÓN · CAPÍTULO 8", "Epílogo en la Batcueva", 4.0)
	GameState.flags.erase("ch7c_cp")
	CampaignManager.cover()
	await C.end()
	finish_part()


func _save_cp(n: int) -> void:
	GameState.flags["ch7c_cp"] = n
	CampaignManager.save_checkpoint()


func _on_player_died() -> void:
	# Enygma ya ha caído: nada puede reabrir el combate ni devolver el control
	if _failing or stage >= 4:
		return
	_failing = true
	busy = true
	DialogueManager.clear()
	DialogueManager.say("ENYGMA", "¡Ja! ¿Esa era tu respuesta? Incorrecta. Otra vez desde el principio del acto.")
	await get_tree().create_timer(1.4).timeout
	await hud.fade_to_black(0.6)
	director.clear()
	GameState.heal_full()
	GameState.break_combo()
	strike.enabled = false
	_exposed = false
	nygma.global_position = Vector2(CABIN_X - 60.0, CABIN_Y)
	nygma.set_pose("upright")
	for f in traps:
		(f as R.FloorTrap).reset()
	for t in turrets:
		(t as R.Turret).reset()
	# los abatidos siguen abatidos: solo vuelven a su sitio los que quedan en pie
	var arr: Array = wave1 if stage == 1 else wave2
	if stage <= 2:
		for e in arr:
			if is_instance_valid(e) and not (e as Thug).is_down():
				(e as Thug).reset_to_start()
				(e as Thug).go_combat(false)
	if stage == 1:
		for n in nodes1:
			(n as R.WallNode).restore()
		cabin.shield = 1.0
	elif stage == 2:
		for h in nodes2:
			(h as R.HangingNode).restore()
		cabin.shield = 1.0
	else:
		_start_phase3()
	player.revive_at(_checkpoint)
	camera.snap_to_target()
	hud.fade_from_black(0.8)
	hud.toast_msg("REINTENTO · INICIO DEL ACTO")
	await get_tree().create_timer(0.6).timeout
	_failing = false
	busy = false


# =================================================================== piezas

## Puerta principal de Ace Chemicals: edificio de administración con el gran
## cartel de neón, depósitos y chimenea al fondo, verja corredera abierta,
## garita, valla con concertina y las patrullas del GCPD con sus luces.
class GatesArt:
	extends Node2D
	var fx: GatesFX

	func _ready() -> void:
		z_index = -2
		var sign_ := A.AceSign.new()
		sign_.position = Vector2(-400.0, -470.0)
		sign_.scale_k = 0.82
		sign_.z_index = 1
		add_child(sign_)
		fx = GatesFX.new()
		fx.z_index = 2
		fx.stacks = [Vector2(1180.0, -1208.0), Vector2(1420.0, -1008.0)]
		fx.light_mask = 0   # emisivo: luces de las patrullas y vapor
		add_child(fx)
		queue_redraw()

	func _draw() -> void:
		var dark := Color("#10151b")
		var dark2 := Color("#151b22")
		# calzada mojada de la entrada (el suelo del nivel termina antes)
		draw_rect(Rect2(-1400.0, 0.0, 3800.0, 900.0), Color("#0b0d10"))
		draw_rect(Rect2(-1400.0, 0.0, 3800.0, 6.0), Color("#1c1f24"))
		var lx: float = -1300.0
		while lx < 2400.0:
			draw_rect(Rect2(lx, 60.0, 120.0, 6.0), Color(0.75, 0.68, 0.4, 0.18))   # línea de la calzada
			lx += 260.0
		# planta al fondo: chimeneas, depósitos y celosía
		A.D.chimney(self, 1180.0, 0.0, 1200.0, 110.0, 66.0, dark)
		A.D.chimney(self, 1420.0, 0.0, 1000.0, 90.0, 56.0, dark)
		A.D.cylinder(self, Rect2(320.0, -660.0, 230.0, 660.0), dark, A.ACID, 0.16)
		A.D.spiral(self, Rect2(320.0, -660.0, 230.0, 660.0), dark2)
		A.D.cylinder(self, Rect2(580.0, -540.0, 210.0, 540.0), dark, A.ACID, 0.16)
		A.D.truss(self, Vector2(880.0, 0.0), Vector2(880.0, -820.0), 50.0, dark2, 70.0)
		A.D.pipe_rack(self, 300.0, 1500.0, -430.0, 0.0, dark2, 3)
		A.D.hanging_walk(self, 540.0, 880.0, -600.0, -820.0, dark2)
		A.D.acid_glow(self, Vector2(620.0, -90.0), 520.0, 80.0, 0.07)
		# edificio de administración (soporta el cartel)
		var b := Rect2(-980.0, -470.0, 920.0, 470.0)
		draw_rect(b, Color("#12171d"))
		draw_line(b.position, Vector2(b.end.x, b.position.y), Color("#222a33"), 4.0)
		for row in 3:
			for col in 8:
				var lit: bool = (row * 8 + col) % 5 == 1 or (row * 8 + col) % 7 == 3
				draw_rect(Rect2(b.position.x + 50 + col * 108, b.position.y + 60 + row * 110, 60, 40), Color(A.SODIUM.r, A.SODIUM.g, A.SODIUM.b, 0.3) if lit else Color("#0b0e12"))
		draw_rect(Rect2(-620.0, -150.0, 200.0, 150.0), Color("#0a0d11"))
		draw_rect(Rect2(-660.0, -170.0, 280.0, 20.0), Color("#222a33"))
		# muro, pilares y verja corredera (abierta)
		draw_rect(Rect2(-60.0, -300.0, 60.0, 300.0), Color("#1a2027"))
		draw_rect(Rect2(360.0, -300.0, 60.0, 300.0), Color("#1a2027"))
		for px in [-30.0, 390.0]:
			draw_rect(Rect2(px - 14.0, -322.0, 28.0, 22.0), Color("#262d36"))
		var gx: float = -340.0
		while gx < -60.0:
			draw_line(Vector2(gx, -260.0), Vector2(gx, 0.0), Color("#232a32"), 4.0)
			gx += 26.0
		draw_line(Vector2(-340.0, -260.0), Vector2(-60.0, -260.0), Color("#232a32"), 6.0)
		draw_line(Vector2(-340.0, -130.0), Vector2(-60.0, -130.0), Color("#1d232a"), 4.0)
		# garita
		draw_rect(Rect2(440.0, -250.0, 160.0, 250.0), Color("#181d24"))
		draw_rect(Rect2(460.0, -220.0, 120.0, 70.0), Color(A.SODIUM.r, A.SODIUM.g, A.SODIUM.b, 0.28))
		draw_rect(Rect2(430.0, -270.0, 180.0, 20.0), Color("#232a32"))
		# valla con concertina
		var fx_: float = 620.0
		while fx_ < 2000.0:
			draw_line(Vector2(fx_, -230.0), Vector2(fx_, 0.0), Color("#1d232a"), 3.0)
			draw_arc(Vector2(fx_ + 25.0, -244.0), 14.0, 0.0, TAU, 10, Color(0.38, 0.42, 0.46, 0.35), 1.5)
			fx_ += 50.0
		draw_line(Vector2(620.0, -230.0), Vector2(2000.0, -230.0), Color("#1d232a"), 3.0)
		# patrullas del GCPD
		for k in 2:
			var cx: float = 820.0 + k * 360.0
			draw_rect(Rect2(cx - 150, -110, 300, 80), Color("#1b2333"))
			draw_rect(Rect2(cx - 90, -160, 170, 56), Color("#1b2333"))
			draw_rect(Rect2(cx - 80, -152, 70, 40), Color(0.3, 0.38, 0.5, 0.5))
			draw_rect(Rect2(cx + 2, -152, 70, 40), Color(0.3, 0.38, 0.5, 0.5))
			draw_rect(Rect2(cx - 150, -78, 300, 14), Color("#c8ccd4"))
			draw_string(UIKit.mono_font(), Vector2(cx - 40, -40), "GCPD", HORIZONTAL_ALIGNMENT_LEFT, -1, 22, Color("#1b2333"))
			for w in [-90.0, 90.0]:
				draw_circle(Vector2(cx + w, -28), 26.0, Color("#0b0c0e"))


## Luces de las patrullas (y su reflejo en el asfalto mojado) y el vapor de
## las chimeneas del fondo.
class GatesFX:
	extends Node2D
	var stacks: Array = []
	var _t: float = 0.0
	var _acc: float = 0.0
	var _low: bool = false

	func _ready() -> void:
		_low = GameState.low_gfx()

	func _process(delta: float) -> void:
		_t += delta
		_acc += delta
		if not _low or _acc >= 0.1:
			_acc = 0.0
			queue_redraw()

	func _draw() -> void:
		for k in 2:
			var cx: float = 820.0 + k * 360.0
			var on: bool = int(_t * 4.0 + k) % 2 == 0
			draw_rect(Rect2(cx - 40, -176, 36, 14), Color(0.86, 0.15, 0.15, 0.95 if on else 0.3))
			draw_rect(Rect2(cx + 4, -176, 36, 14), Color(0.2, 0.4, 0.95, 0.3 if on else 0.95))
			var glow := Color(0.86, 0.15, 0.15, 0.08) if on else Color(0.2, 0.4, 0.95, 0.08)
			A.D.puff(self, Vector2(cx, -170), 300.0, Color(glow.r, glow.g, glow.b, 0.3))
			# reflejo en el suelo mojado
			draw_rect(Rect2(cx - 220, 2, 440, 18), Color(glow.r, glow.g, glow.b, 0.22))
		# reflejo del neón del cartel en el charco de la entrada
		draw_rect(Rect2(-900.0, 2.0, 760.0, 14.0), Color(A.NEON.r, A.NEON.g, A.NEON.b, 0.1 + 0.03 * sin(_t * 9.0)))
		var puffs: int = 3 if _low else 6
		for i in stacks.size():
			A.D.steam(self, stacks[i], _t, puffs, i * 0.41, 300.0, 460.0)
