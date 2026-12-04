extends ChapterLevel
## CAPÍTULO 3 · ACTO 3A — TORRE WAYNE, GOTHAM, 2012 (09:00 HRS).
## Bruce Wayne (30 años, 1,96 m), con el hombro izquierdo aún vendado tras la
## bala del .38, llega a Empresas Wayne. Cruza el vestíbulo, sube a la planta 52,
## escucha a la junta sin dejarse ver y se reúne con Lucius Fox (54 años) para
## desviar tres partidas de I+D con contabilidad fantasma antes de bajar al
## subnivel secreto de Ciencias Aplicadas.

const GOLD := Color("#C9A24B")
const STEEL := Color("#8FB3C4")
# vestíbulo (planta baja)
const LOBBY_DOOR := 140.0
const RECEPTION_X := 980.0
const LOBBY_LIFT_X := 1880.0
# planta 52
const FLOOR52_X := 2560.0
const TALK_XS := [3150.0, 4000.0, 4850.0]
const OFFICE_DOOR_X := 5560.0
const TERMINAL_X := 6020.0
const LUCIUS_X := 6180.0
const LIFT_X := 6330.0

var lucius: StoryActor
var lobby: TowerLobby
var floor52: ExecutiveFloor
var points: Dictionary = {}
var talks: Array = []
var intel: Dictionary = {}
var _stage: int = 0   # 0 vestíbulo · 1 planta 52 · 2 reunión · 3 contabilidad · 4 salida
var _ledger: GhostLedger


func _ready() -> void:
	area_name = "TORRE WAYNE · EMPRESAS WAYNE · 2012"
	setup_base(0.0, 6420.0, Color(0.6, 0.62, 0.68))
	lobby = TowerLobby.new()
	lobby.width = 2200.0
	world.add_child(lobby)
	floor52 = ExecutiveFloor.new()
	floor52.position = Vector2(2300, 0)
	floor52.width = 4120.0
	world.add_child(floor52)
	build_ground(Color("#2a2d33"), Color("#0b0c0f"), false)
	# tabique entre el vestíbulo y la planta 52 (en realidad, 51 plantas de altura)
	WorldPieces.block(world, 2250.0, 0, Vector2(120, 2600), "wall", false).visible = false
	_build_lights()
	build_player("civilian", Vector2(LOBBY_DOOR + 60.0, 0))
	(player.rig as HumanRig).apply_look("bruce_suit")
	player.locked = ["attack", "takedown", "counter", "dodge"]
	camera.y_offset = -230.0
	camera.limit_right = 2200
	lucius = actor("lucius", Vector2(LUCIUS_X, 0), -1)
	lucius.set_pose("upright")
	_build_staff()
	_build_points()
	_build_talks()
	build_ui()
	AudioManager.set_music_state("explore")
	AudioManager.set_rain(true, -24.0)
	_play_intro()


# =================================================================== escenario

func _build_lights() -> void:
	for x in [400.0, 1100.0, 1700.0]:
		var l := CeilingLight.new()
		l.position = Vector2(x, -760)
		l.warm = true
		world.add_child(l)
	for x in [2900.0, 3600.0, 4300.0, 5000.0, 5900.0]:
		var l2 := CeilingLight.new()
		l2.position = Vector2(x, -620)
		world.add_child(l2)


func _build_staff() -> void:
	# personal del vestíbulo: recepción y seguridad (sin nombre: decorado vivo)
	var rec := actor("executive_f", Vector2(RECEPTION_X + 70.0, 0), -1)
	rec.set_pose("upright")
	var guard := actor("gcpd", Vector2(LOBBY_LIFT_X - 160.0, 0), 1)
	guard.set_look("executive")
	guard.set_pose("upright")
	var walker := actor("executive", Vector2(600, 0), 1)
	walker.follow_speed = 90.0
	walker.walk_to(1500.0, 70.0)


func _build_points() -> void:
	points["recepcion"] = _point(RECEPTION_X, "Hablar con recepción", Vector2(0, -260))
	points["ascensor"] = _point(LOBBY_LIFT_X, "Ascensor ejecutivo · Planta 52", Vector2(0, -360))
	points["despacho"] = _point(OFFICE_DOOR_X, "Despacho de Lucius Fox", Vector2(0, -360))
	points["terminal"] = _point(TERMINAL_X, "Terminal privado de Lucius Fox", Vector2(0, -230))
	points["bajar"] = _point(LIFT_X, "Ascensor privado · Ciencias Aplicadas", Vector2(0, -360))
	for k in ["ascensor", "despacho", "terminal", "bajar"]:
		(points[k] as StoryPoint).enabled = false
	(points["recepcion"] as StoryPoint).used.connect(_play_reception)
	(points["ascensor"] as StoryPoint).used.connect(_play_elevator)
	(points["despacho"] as StoryPoint).used.connect(_play_meeting)
	(points["terminal"] as StoryPoint).used.connect(_open_ledger)
	(points["bajar"] as StoryPoint).used.connect(_play_descent)


func _point(x: float, lbl: String, marker: Vector2) -> StoryPoint:
	var p := StoryPoint.new()
	p.position = Vector2(x, 0)
	p.label = lbl
	p.reach = 130.0
	p.marker_offset = marker
	world.add_child(p)
	return p


func _build_talks() -> void:
	var defs := [
		{"key": "finanzas", "topic": "FINANZAS", "lines": [
			["EJECUTIVO", "La auditoría de la junta solo revisa Mantenimiento de la Torre si pasa de un millón y medio."],
			["EJECUTIVA", "Y Logística portuaria salta con cualquier cosa por encima de un millón. Fox lo sabe mejor que nadie."],
			["EJECUTIVO", "Fox lo sabe todo. Por eso nadie le pregunta nada."]],
			"reveal": {"Mantenimiento de la Torre Wayne": true, "Logística portuaria": true},
			"toast": "INTELIGENCIA · Umbrales de Mantenimiento (1,5 M$) y Logística portuaria (1 M$)"},
		{"key": "idi", "topic": "I+D", "lines": [
			["EJECUTIVO", "Defensa Aplicada sigue tragándose el contrato cancelado del ejército. Tres millones por trimestre y ni una pregunta."],
			["EJECUTIVA", "Y Patentes caducadas aguanta dos. Fox la llama «el colchón»."],
			["EJECUTIVO", "Ciencias Aplicadas lleva cinco años olvidada en el sótano. Es el agujero perfecto."]],
			"reveal": {"Defensa Aplicada · contrato cancelado": true, "Patentes caducadas": true},
			"toast": "INTELIGENCIA · Umbrales de Defensa Aplicada (3 M$) y Patentes caducadas (2 M$)"},
		{"key": "junta", "topic": "LA JUNTA", "lines": [
			["EJECUTIVA", "Cumplimiento va a vigilar cualquier cuenta que reciba dinero dos veces seguidas."],
			["EJECUTIVO", "Y Fox abrió una filial de seguros marítimos en las Islas Caimán. Cuatro millones de margen, dicen."],
			["EJECUTIVA", "¿Y el heredero? Dicen que ha vuelto frío como un témpano. Ni fiestas ni prensa."],
			["EJECUTIVO", "Mejor. Un Wayne que no sale en las revistas es un Wayne que lee los balances."]],
			"reveal": {"Seguros marítimos · filial en las Islas Caimán": true, "Becas · Universidad de Gotham": true},
			"toast": "INTELIGENCIA · Filial de seguros (4 M$), becas (1,5 M$) y vigilancia de Cumplimiento"},
	]
	for i in defs.size():
		var t := Eavesdrop.new()
		t.position = Vector2(float(TALK_XS[i]), 0)
		t.def = defs[i]
		t.level = self
		world.add_child(t)
		t.build()
		t.done.connect(_on_talk_done)
		talks.append(t)
	# cobertura: macetas y columnas entre las conversaciones
	for x in [2980.0, 3330.0, 3820.0, 4180.0, 4680.0, 5020.0]:
		var c := Cover.new()
		c.position = Vector2(x, 0)
		c.plant = int(x) % 2 == 0
		world.add_child(c)


# =================================================================== guion

func _play_intro() -> void:
	var C = CinematicManager
	busy = true
	await C.begin(camera, player, {"black": true})
	await C.camera_cut(Vector2(900, -420), 0.8)
	C.caption("CAPÍTULO 3 · FORJANDO LA LEYENDA", "TORRE WAYNE · 09:00 HRS · Centro de Gotham")
	await C.fade_in(2.4)
	C.sfx("thunder", -14.0)
	lobby.press_flash = 1.0
	await C.camera_to(Vector2(LOBBY_DOOR + 200.0, -250), 1.25, 2.4)
	await C.line("BRUCE_HERIDO", "Seis puntos de sutura y tres horas de sueño. Suficiente para una reunión de directivos.", "serio")
	await C.line("ALFRED_TEL", "Le recuerdo que el hombro izquierdo no es decorativo, señor. Si alguien le da la mano, ofrezca la derecha. Y sonría, si recuerda cómo se hacía.", "sarcastico")
	await C.line("BRUCE_HERIDO", "Los fotógrafos de la puerta quieren al heredero de las fiestas, Alfred. No pienso darles nada.", "serio")
	await C.line("ALFRED_TEL", "Entonces les dará exactamente lo que no esperan: un Wayne que trabaja. La junta sufrirá un infarto colectivo.", "sarcastico")
	await C.line("BRUCE_HERIDO", "Lo que necesito está en el sótano de esta torre. Y la única persona que puede abrirlo es Lucius Fox.", "neutral")
	C.hide_dialogue()
	await C.camera_to(Vector2(RECEPTION_X, -300), 1.0, 1.6)
	C.mark(points["recepcion"], "RECEPCIÓN · TORRE WAYNE", GOLD, 0, Vector2(80, 230))
	await C.wait(1.6)
	C.clear_marks()
	await C.camera_to(Vector2(LOBBY_DOOR + 200.0, -230), 1.0, 1.2)
	await C.end()
	busy = false
	MissionManager.set_objective("Llega al despacho de Lucius Fox", "Preséntate en recepción")
	hud.hint("%s/%s  caminar · %s  hablar" % [InputSetup.label_for("move_left"), InputSetup.label_for("move_right"), InputSetup.label_for("interact")])


func _play_reception() -> void:
	busy = true
	var C = CinematicManager
	await C.begin(camera, player)
	player.facing = 1
	await C.camera_to(Vector2(RECEPTION_X - 40.0, -230), 1.4, 1.2)
	await C.line("RECEPCIÓN", "¿Señor… Wayne? Disculpe, nadie nos avisó de que vendría en persona. La junta no tiene reunión hasta el jueves.", "neutral")
	await C.line("BRUCE_HERIDO", "No vengo a ver a la junta. Vengo a ver a Lucius Fox.", "serio")
	await C.line("RECEPCIÓN", "El señor Fox… le está esperando, al parecer. Planta 52. Su tarjeta de acceso ejecutivo, señor.", "neutral")
	C.sfx("ui_select", -6.0)
	C.hide_dialogue()
	await C.end()
	busy = false
	hud.toast_msg("TARJETA EJECUTIVA · ACCESO A LA PLANTA 52")
	MissionManager.update_detail("Toma el ascensor ejecutivo")
	points["ascensor"].enabled = true


func _play_elevator() -> void:
	busy = true
	var C = CinematicManager
	await C.begin(camera, player)
	await C.camera_to(Vector2(LOBBY_LIFT_X, -300), 1.3, 1.0)
	C.sfx("elevator", -4.0)
	lobby.lift_open = true
	await C.wait(0.6)
	await C.fade_out(0.8)
	# subida de 52 plantas
	player.global_position = Vector2(FLOOR52_X, -4)
	camera.limit_left = int(2340.0)
	camera.limit_right = int(right_x + 20.0)
	camera.snap_to_target()
	_stage = 1
	C.caption("PLANTA 52 · DIRECCIÓN EJECUTIVA", "Empresas Wayne · Los despachos de la junta")
	await C.camera_cut(Vector2(FLOOR52_X + 500.0, -330), 0.9)
	await C.fade_in(1.2)
	C.sfx("elevator", -10.0)
	await C.camera_to(Vector2(4000, -330), 0.75, 2.4)
	await C.line("BRUCE_HERIDO", "Tres corrillos de directivos entre el ascensor y el despacho de Fox. La gente habla más de la cuenta cuando cree que nadie escucha.", "analiza")
	await C.line("BRUCE_HERIDO", "Umbrales de auditoría, cuentas vigiladas, agujeros en el presupuesto… Si voy a esconder dinero, necesito saber dónde mira la junta.", "serio")
	C.hide_dialogue()
	await C.camera_to(Vector2(FLOOR52_X + 200.0, -240), 1.0, 1.4)
	await C.end()
	busy = false
	MissionManager.complete_current()
	MissionManager.set_objective("Escucha a la junta sin que te vean", "Conversaciones escuchadas: 0/3", "Opcional: cada conversación revela umbrales de auditoría para la contabilidad fantasma")
	points["despacho"].enabled = true
	hud.hint("Acércate a los corrillos y quédate fuera de su mirada · %s agacharse · las macetas y columnas te cubren · el despacho de Fox está al fondo" % InputSetup.label_for("crouch_stealth"))


func _on_talk_done(t: Eavesdrop) -> void:
	for k in (t.def["reveal"] as Dictionary).keys():
		intel[k] = true
	GameState.add_intelligence(1)
	GameState.flags["ch3_intel_" + String(t.def["key"])] = true
	hud.toast_msg(String(t.def["toast"]))
	var n: int = 0
	for x in talks:
		if (x as Eavesdrop).finished:
			n += 1
	if _stage == 1:
		MissionManager.update_detail("Conversaciones escuchadas: %d/3 · Ve al despacho de Lucius Fox cuando quieras" % n)


func _play_meeting() -> void:
	busy = true
	_stage = 2
	var C = CinematicManager
	await C.begin(camera, player)
	for t in talks:
		(t as Eavesdrop).active = false
	floor52.office_open = true
	C.sfx("hack", -12.0)
	if CinematicManager.skipping:
		player.global_position.x = LUCIUS_X - 260.0
	else:
		player.global_position.x = OFFICE_DOOR_X + 60.0
	player.facing = 1
	await C.camera_to(Vector2(LUCIUS_X - 160.0, -260), 1.3, 1.6)
	lucius.look_at_x(player.global_position.x)
	await C.line("LUCIUS", "Señor Wayne. Doce años desaparecido y entra en mi despacho a las nueve en punto, sin cita, sin prensa y sujetándose el brazo izquierdo como quien lleva seis puntos de sutura.", "neutral")
	await C.line("BRUCE_HERIDO", "Un accidente de escalada.", "neutral")
	await C.line("LUCIUS", "Naturalmente. En Gotham las montañas suelen disparar calibre .38.", "sarcastico")
	await C.line("BRUCE_HERIDO", "Necesito material que no exista en ningún balance, Lucius. Blindaje, herramientas, un vehículo. Y nadie en la junta puede saberlo.", "serio")
	await C.line("LUCIUS", "La junta me paga para que los números cuadren. Usted me pide que cuadren… y que además desaparezcan.", "neutral")
	var pick: int = await C.choice("BRUCE_HERIDO", "¿Cómo convences a Lucius Fox?", PackedStringArray([
		"«No le voy a decir para qué es. Así, si alguien pregunta, usted no sabrá mentir.»",
		"«Es dinero de mi familia. Quiero que sirva para algo más que para fiestas.»",
	]))
	if pick == 0:
		GameState.add_intelligence(1)
		GameState.flags["ch3_lucius"] = "negacion"
		await C.line("LUCIUS", "Negación plausible. Por fin un Wayne que entiende cómo funciona esta empresa.", "neutral")
	else:
		GameState.add_fear(4.0)
		GameState.flags["ch3_lucius"] = "legado"
		await C.line("LUCIUS", "Thomas Wayne decía lo mismo del hospital. Le costó tres consejos de administración y nunca se arrepintió.", "neutral")
	await C.line("LUCIUS", "Tengo tres partidas de I+D del programa militar cancelado: un blindaje de Kevlar multicapa, un cinturón táctico con su batgarra y un chasis blindado que el ejército consideró «demasiado caro».", "neutral")
	await C.line("LUCIUS", "Para que pasen a Ciencias Aplicadas sin dejar rastro fiscal hay que repartirlas entre cuentas pantalla. Sin pasarse de ningún umbral de auditoría. Y rápido: Cumplimiento hace su ronda a media mañana.", "neutral")
	var known: int = intel.size()
	if known >= 6:
		await C.line("BRUCE_HERIDO", "Mantenimiento, 1,5. Logística, 1. Defensa Aplicada, 3. Patentes, 2. Y una filial de seguros en las Caimán con 4 de margen.", "analiza")
		await C.line("LUCIUS", "…Lleva diez minutos en el edificio. Recuérdeme que nunca hable delante de usted en el ascensor.", "sarcastico")
	elif known > 0:
		await C.line("BRUCE_HERIDO", "He oído algunas cifras en el pasillo. Sus directivos hablan demasiado.", "analiza")
		await C.line("LUCIUS", "Lo sé. Por eso nunca les cuento nada importante.", "neutral")
	else:
		await C.line("LUCIUS", "Le daré estimaciones de cada umbral. Si se pasa, el sistema de la junta lo delatará… y yo anularé la orden antes de que nadie la lea. Tres veces, como mucho.", "neutral")
	await C.line("LUCIUS", "Mi terminal es suyo, señor Wayne. Contabilidad fantasma. Mi especialidad.", "neutral")
	C.hide_dialogue()
	await C.camera_to(Vector2(TERMINAL_X, -240), 1.35, 1.0)
	await C.end()
	busy = false
	MissionManager.complete_current()
	MissionManager.set_objective("Contabilidad fantasma", "Usa el terminal de Lucius Fox: desvía las 3 partidas de I+D")
	points["terminal"].enabled = true


func _rounds() -> Array:
	var K := func(n: String) -> bool: return intel.has(n)
	var acc := func(n: String, d: String, lim: float, hint: String, bad: bool = false) -> Dictionary:
		return {"name": n, "desc": d, "limit": lim, "known": K.call(n), "hint": hint, "bad": bad}
	return [
		{"item": "Prototipo NS-9 · Blindaje de Kevlar multicapa y placas de fibra de carbono", "amount": 6.0, "time": 150.0,
			"rule": "LUCIUS: «Reparta 6 millones. Ningún umbral superado y la Fundación no puede pagar material militar.»",
			"accounts": [
				acc.call("Mantenimiento de la Torre Wayne", "Reparaciones, ascensores y climatización", 1.5, "entre 1 y 2 M$"),
				acc.call("Defensa Aplicada · contrato cancelado", "Restos del programa militar del ejército", 3.0, "entre 2 y 4 M$"),
				acc.call("Patentes caducadas", "Mantenimiento de licencias sin explotar", 2.0, "entre 1,5 y 3 M$"),
				acc.call("Fundación Wayne · Filantropía", "INCOHERENTE: no puede financiar material militar", 5.0, "—", true),
				acc.call("Logística portuaria", "Transporte de mercancías por los muelles", 1.0, "entre 0,5 y 2 M$"),
			]},
		{"item": "Cinturón táctico, Batgarra y microcable de grafeno de alta tensión", "amount": 4.5, "time": 140.0, "halve_used": true,
			"rule": "LUCIUS: «Cumplimiento vigila las cuentas que acaban de recibir dinero: su umbral baja a la mitad.»",
			"accounts": [
				acc.call("Mantenimiento de la Torre Wayne", "Reparaciones, ascensores y climatización", 1.5, "entre 1 y 2 M$"),
				acc.call("Defensa Aplicada · contrato cancelado", "Restos del programa militar del ejército", 3.0, "entre 2 y 4 M$"),
				acc.call("Patentes caducadas", "Mantenimiento de licencias sin explotar", 2.0, "entre 1,5 y 3 M$"),
				acc.call("Becas · Universidad de Gotham", "Investigación en materiales compuestos", 1.5, "entre 1 y 2 M$"),
				acc.call("Logística portuaria", "Transporte de mercancías por los muelles", 1.0, "entre 0,5 y 2 M$"),
			]},
		{"item": "Chasis militar MV-T «Batmóvil» · blindaje contra calibre .50 y propulsor", "amount": 12.0, "time": 170.0,
			"rule": "LUCIUS: «Doce millones. Casi todo el margen que nos queda: no hay sitio para errores.»",
			"accounts": [
				acc.call("Mantenimiento de la Torre Wayne", "Reparaciones, ascensores y climatización", 1.5, "entre 1 y 2 M$"),
				acc.call("Defensa Aplicada · contrato cancelado", "Restos del programa militar del ejército", 3.0, "entre 2 y 4 M$"),
				acc.call("Patentes caducadas", "Mantenimiento de licencias sin explotar", 2.0, "entre 1,5 y 3 M$"),
				acc.call("Becas · Universidad de Gotham", "Investigación en materiales compuestos", 1.5, "entre 1 y 2 M$"),
				acc.call("Logística portuaria", "Transporte de mercancías por los muelles", 1.0, "entre 0,5 y 2 M$"),
				acc.call("Seguros marítimos · filial en las Islas Caimán", "Sociedad pantalla de Lucius Fox", 4.0, "entre 3 y 5 M$"),
				acc.call("Fundación Wayne · Filantropía", "INCOHERENTE: no puede financiar un vehículo blindado", 6.0, "—", true),
			]},
	]


func _open_ledger() -> void:
	busy = true
	_stage = 3
	player.lock(true)
	player.facing = 1
	hud.hint("")
	_ledger = GhostLedger.new()
	add_child(_ledger)
	_ledger.start(_rounds())
	_ledger.finished.connect(_on_ledger_done)


func _on_ledger_done(clean: int, strikes: int) -> void:
	GameState.flags["ch3_contabilidad_limpia"] = clean
	if clean == 3:
		GameState.add_intelligence(2)
	busy = true
	var C = CinematicManager
	await C.begin(camera, player)
	await C.camera_to(Vector2((TERMINAL_X + LUCIUS_X) * 0.5, -250), 1.4, 1.0)
	lucius.look_at_x(player.global_position.x)
	if strikes == 0:
		await C.line("LUCIUS", "Veintidós millones y medio evaporados sin una sola alerta. Si algún día se cansa de ser millonario, tiene futuro en mi departamento.", "neutral")
	else:
		await C.line("LUCIUS", "Un par de alertas que nadie leerá nunca. He visto auditores peores. Muchos.", "sarcastico")
	await C.line("BRUCE_HERIDO", "¿Y Cumplimiento?", "neutral")
	await C.line("LUCIUS", "Cumplimiento verá ascensores reparados, becas universitarias y seguros marítimos. Gotham necesita las tres cosas, ¿no cree?", "neutral")
	await C.line("LUCIUS", "Ahora, si me acompaña, le enseñaré en qué se ha gastado el dinero. Ciencias Aplicadas. Subnivel tres. No sale en los planos del edificio.", "neutral")
	C.hide_dialogue()
	await C.end()
	busy = false
	_stage = 4
	MissionManager.complete_current()
	MissionManager.set_objective("Baja a Ciencias Aplicadas", "Ascensor privado de Lucius Fox")
	points["bajar"].enabled = true
	lucius.follow_target = player
	lucius.follow_offset = 160.0
	lucius.follow_mirror = false


func _play_descent() -> void:
	busy = true
	var C = CinematicManager
	await C.begin(camera, player)
	lucius.follow_target = null
	lucius.walk_to(LIFT_X - 150.0, 140.0)
	player.facing = 1
	await C.camera_to(Vector2(LIFT_X - 120.0, -260), 1.35, 1.2)
	C.sfx("elevator", -6.0)
	await C.line("LUCIUS", "Un ascensor privado que no figura en ningún plano y una contraseña que solo conocemos su padre y yo. Él la eligió.", "neutral")
	await C.line("BRUCE_HERIDO", "¿Cuál es?", "neutral")
	await C.line("LUCIUS", "«Martha». Bajamos.", "neutral")
	C.hide_dialogue()
	await C.fade_out(1.4)
	await C.chapter_card("CAPÍTULO 3 · FORJANDO LA LEYENDA", "CIENCIAS APLICADAS", "Subnivel 3 · Torre Wayne", 3.2)
	CampaignManager.cover()
	await C.end()
	finish_part()


func level_process(_delta: float) -> void:
	if lucius.follow_target != null and absf(lucius.global_position.x - player.global_position.x) > 700.0:
		lucius.teleport(player.global_position.x + 200.0)


# =================================================================== piezas

class Eavesdrop:
	extends Node2D
	## Corrillo de dos directivos de la junta. Si Bruce se queda cerca sin que
	## lo vean (agachado o tras una maceta/columna) la barra se llena y se oye
	## la conversación. Cada pocos segundos uno de ellos mira a su alrededor
	## (aviso «?»): si te ve a la vista, se callan y la escucha retrocede.
	signal done(t: Eavesdrop)
	var def: Dictionary = {}
	var level: Node = null
	var a: StoryActor
	var b: StoryActor
	var progress: float = 0.0
	var finished: bool = false
	var active: bool = true
	var _line: int = 0
	var _glance_t: float = 4.0
	var _glance: float = 0.0
	var _warn: float = 0.0
	var _cool: float = 0.0
	var _t: float = 0.0
	const RADIUS := 330.0
	const TIME := 11.0

	func build() -> void:
		var lk := ["executive", "executive_f"]
		a = (level as ChapterLevel).actor(lk[0], global_position + Vector2(-60, 0), 1)
		b = (level as ChapterLevel).actor(lk[1], global_position + Vector2(60, 0), -1)
		a.set_pose("upright")
		b.set_pose("upright")
		z_index = 12
		_glance_t = randf_range(3.0, 5.0)

	func _player() -> PlayerController:
		return (level as ChapterLevel).player

	func _hidden(p: PlayerController) -> bool:
		if p.crouching:
			return true
		for c in get_tree().get_nodes_in_group("cover"):
			if absf((c as Node2D).global_position.x - p.global_position.x) < 70.0:
				return true
		return false

	func _process(delta: float) -> void:
		_t += delta
		queue_redraw()
		if finished or not active or (level as ChapterLevel).busy:
			return
		var p: PlayerController = _player()
		var d: float = absf(p.global_position.x - global_position.x)
		var near: bool = d < RADIUS
		_cool = maxf(0.0, _cool - delta)
		# miradas periódicas
		if _warn > 0.0:
			_warn -= delta
			if _warn <= 0.0:
				_glance = 1.7
				var who: StoryActor = a if p.global_position.x < global_position.x else b
				who.look_at_x(p.global_position.x)
		elif _glance > 0.0:
			_glance -= delta
			if near and not _hidden(p) and _cool <= 0.0:
				_caught()
			if _glance <= 0.0:
				a.face(1)
				b.face(-1)
				_glance_t = randf_range(3.5, 6.0)
		else:
			_glance_t -= delta
			if _glance_t <= 0.0 and near:
				_warn = 0.7
		if near and _cool <= 0.0 and _glance <= 0.0:
			progress = minf(1.0, progress + delta / TIME)
			var lines: Array = def["lines"]
			var want: int = int(progress * lines.size() + 0.001)
			while _line < mini(want, lines.size()):
				var l: Array = lines[_line]
				DialogueManager.say(String(l[0]), String(l[1]), 3.6)
				_line += 1
			if progress >= 1.0:
				finished = true
				AudioManager.play("scan_done", Vector2.INF, -6.0)
				done.emit(self)

	func _caught() -> void:
		_cool = 3.0
		progress = maxf(0.0, progress - 0.35)
		_line = int(progress * (def["lines"] as Array).size())
		DialogueManager.clear()
		DialogueManager.say("EJECUTIVO", ["¿Señor Wayne? ¿Necesita… algo?", "Ah. Señor Wayne. Nada, hablábamos del tiempo.", "Disculpe, no le habíamos visto. ¿Busca a alguien?"][randi() % 3], 2.6)
		AudioManager.play("detect", Vector2.INF, -6.0)

	func _draw() -> void:
		if finished:
			draw_string(UIKit.mono_font(), Vector2(-60, -300), "ESCUCHADO ✓", HORIZONTAL_ALIGNMENT_LEFT, -1, 18, Color(0.5, 0.86, 0.6, 0.8))
			return
		if not active:
			return
		var steel := Color("#8FB3C4")
		draw_string(UIKit.mono_font(), Vector2(-70, -330), "◉ " + String(def.get("topic", "")), HORIZONTAL_ALIGNMENT_LEFT, -1, 18, Color(steel, 0.75))
		draw_rect(Rect2(-80, -315, 160, 8), Color(0, 0, 0, 0.6))
		draw_rect(Rect2(-80, -315, 160 * progress, 8), Color("#C9A24B"))
		if _warn > 0.0 or _glance > 0.0:
			var c := Color("#DC2626") if _glance > 0.0 else Color("#C9A24B")
			draw_string(UIKit.title_font(), Vector2(-10, -350 - 6.0 * sin(_t * 10.0)), "?" if _warn > 0.0 else "!", HORIZONTAL_ALIGNMENT_LEFT, -1, 44, c)
		# radio de escucha
		draw_arc(Vector2.ZERO, 330.0, PI * 1.02, PI * 1.98, 40, Color(steel, 0.08), 2.0, true)


class Cover:
	extends Node2D
	## Maceta o columna de mármol: cubre a Bruce de las miradas de la junta.
	var plant: bool = true

	func _ready() -> void:
		add_to_group("cover")
		z_index = 5

	func _draw() -> void:
		if plant:
			draw_rect(Rect2(-34, -90, 68, 90), Color("#2b2f36"))
			draw_rect(Rect2(-38, -96, 76, 10), Color("#3a3f48"))
			for i in 9:
				var a: float = -PI * 0.5 + (i - 4) * 0.26
				var l: float = 120.0 + 40.0 * sin(i * 1.7)
				draw_line(Vector2(0, -92), Vector2(cos(a) * l * 0.6, -92 + sin(a) * l), Color("#1e3326"), 9.0, true)
		else:
			draw_rect(Rect2(-40, -560, 80, 560), Color("#33363c"))
			draw_rect(Rect2(-40, -560, 14, 560), Color(1, 1, 1, 0.05))
			draw_rect(Rect2(-48, -24, 96, 24), Color("#2a2c31"))


class CeilingLight:
	extends Node2D
	var warm: bool = false

	func _ready() -> void:
		z_index = -1
		var l := PointLight2D.new()
		l.texture = FX.radial_texture()
		l.texture_scale = 6.0
		l.energy = 0.9
		l.color = Color(1.0, 0.85, 0.65) if warm else Color(0.85, 0.92, 1.0)
		l.position = Vector2(0, 60)
		add_child(l)

	func _draw() -> void:
		draw_rect(Rect2(-90, -6, 180, 12), Color("#1c1f24"))
		draw_rect(Rect2(-80, 4, 160, 5), Color(1, 0.95, 0.85, 0.9))


class TowerLobby:
	extends Node2D
	## Vestíbulo de la Torre Wayne: fachada de cristal con la lluvia y los
	## flashes de la prensa, mármol negro, la «W» dorada, recepción y ascensores.
	var width: float = 2200.0
	var press_flash: float = 0.0
	var lift_open: bool = false
	var _t: float = 0.0
	var _next: float = 1.5
	var _lift: float = 0.0

	func _ready() -> void:
		z_index = -3

	func _process(delta: float) -> void:
		_t += delta
		_next -= delta
		if _next <= 0.0:
			_next = randf_range(0.6, 2.2)
			press_flash = 1.0
		press_flash = maxf(0.0, press_flash - delta * 6.0)
		_lift = move_toward(_lift, 1.0 if lift_open else 0.0, delta * 1.5)
		queue_redraw()

	func _draw() -> void:
		var gold := Color("#C9A24B")
		draw_rect(Rect2(0, -1400, width, 1400), Color("#121418"))
		# fachada de cristal (izquierda): calle mojada y prensa
		var gx: float = 0.0
		draw_rect(Rect2(gx, -900, 620, 900), Color("#0b1220").lerp(Color("#c8d4ea"), press_flash * 0.25))
		var rr := RandomNumberGenerator.new()
		rr.seed = 9
		for i in 40:
			var x: float = rr.randf() * 620.0
			var y0: float = fmod(rr.randf() * 900.0 + _t * rr.randf_range(500.0, 800.0), 900.0)
			draw_line(Vector2(x, -900 + y0), Vector2(x - 4, -900 + minf(y0 + 30.0, 900.0)), Color(0.7, 0.78, 0.9, 0.3), 1.5)
		for i in 5:
			var px: float = 90.0 + i * 110.0
			draw_rect(Rect2(px - 18, -170, 36, 170), Color("#05070a"))
			draw_circle(Vector2(px, -186), 18.0, Color("#05070a"))
			if press_flash > 0.3 and i == int(_t * 7.0) % 5:
				draw_circle(Vector2(px + 20, -150), 22.0 * press_flash, Color(1, 1, 1, press_flash))
		for i in 6:
			draw_line(Vector2(gx + i * 124.0, -900), Vector2(gx + i * 124.0, 0), Color("#2a2e36"), 8.0)
		draw_line(Vector2(0, -900), Vector2(620, -900), Color("#2a2e36"), 14.0)
		draw_string(UIKit.mono_font(), Vector2(40, -930), "EMPRESAS WAYNE · ACCESO PRINCIPAL", HORIZONTAL_ALIGNMENT_LEFT, -1, 22, Color(gold, 0.6))
		# muro de mármol negro con vetas y la W dorada
		draw_rect(Rect2(620, -1100, width - 620, 1100), Color("#16181c"))
		var vr := RandomNumberGenerator.new()
		vr.seed = 31
		for i in 26:
			var x0: float = 620.0 + vr.randf() * (width - 620.0)
			var y0: float = -1100.0 + vr.randf() * 1000.0
			draw_line(Vector2(x0, y0), Vector2(x0 + vr.randf_range(-160, 160), y0 + vr.randf_range(80, 260)), Color(1, 1, 1, 0.04), 2.0)
		var wx: float = 1300.0
		var wpts := PackedVector2Array([Vector2(-150, 0), Vector2(-90, 0), Vector2(-50, -120), Vector2(0, 20), Vector2(50, -120), Vector2(90, 0), Vector2(150, 0), Vector2(80, 200), Vector2(30, 200), Vector2(0, 100), Vector2(-30, 200), Vector2(-80, 200)])
		var w2 := PackedVector2Array()
		for p in wpts:
			w2.append(Vector2(wx, -880) + p * Vector2(1.0, -1.0) * 0.9 + Vector2(0, 90))
		draw_colored_polygon(w2, gold.darkened(0.15))
		draw_string(UIKit.title_font(), Vector2(wx - 230, -600), "WAYNE ENTERPRISES", HORIZONTAL_ALIGNMENT_LEFT, -1, 46, gold.darkened(0.25))
		# mostrador de recepción
		var rx: float = 980.0
		draw_rect(Rect2(rx - 40, -120, 260, 120), Color("#24272d"))
		draw_rect(Rect2(rx - 50, -130, 280, 14), Color("#3a3d44"))
		draw_line(Vector2(rx - 40, -60), Vector2(rx + 220, -60), gold.darkened(0.4), 3.0)
		draw_rect(Rect2(rx + 120, -170, 60, 40), Color("#0e1a26"))
		# ascensores ejecutivos
		for i in 2:
			var lx: float = 1760.0 + i * 240.0
			draw_rect(Rect2(lx - 90, -420, 180, 420), Color("#0e1013"))
			var gap: float = 80.0 * (_lift if i == 0 else 0.0)
			draw_rect(Rect2(lx - 86, -414, 84 - gap, 414), Color("#3b3f46"))
			draw_rect(Rect2(lx + 2 + gap, -414, 84 - gap, 414), Color("#3b3f46"))
			draw_rect(Rect2(lx - 90, -450, 180, 24), Color("#1b1d21"))
			draw_string(UIKit.mono_font(), Vector2(lx - 30, -432), "52 ▲" if i == 0 else "12 ▼", HORIZONTAL_ALIGNMENT_LEFT, -1, 18, Color(gold, 0.8))
		# suelo de mármol pulido con reflejo
		draw_rect(Rect2(0, -14, width, 14), Color("#202227"))


class ExecutiveFloor:
	extends Node2D
	## Planta 52: ventanales con Gotham bajo la lluvia (panorama PNG), moqueta,
	## despachos acristalados de la junta y el despacho de Lucius Fox al fondo.
	var width: float = 4100.0
	var office_open: bool = false
	var _t: float = 0.0
	var _door: float = 0.0
	var _sky: Texture2D

	func _ready() -> void:
		z_index = -3
		_sky = RigBase.sprite("res://assets/sprites/props/skyline.png")

	func _process(delta: float) -> void:
		_t += delta
		_door = move_toward(_door, 1.0 if office_open else 0.0, delta)
		queue_redraw()

	func _draw() -> void:
		var gold := Color("#C9A24B")
		draw_rect(Rect2(0, -1300, width, 1300), Color("#1a1c21"))
		# ventanales de suelo a techo
		var wx: float = 60.0
		while wx < width - 200.0:
			var r := Rect2(wx, -900, 600, 820)
			if _sky != null:
				# paralaje: el panorama se desplaza más despacio que la planta
				var cam: Camera2D = get_viewport().get_camera_2d()
				var off: float = 0.0
				if cam != null:
					off = cam.get_screen_center_position().x * 0.12
				var src := Rect2(fmod(wx * 0.3 + off, 1400.0), 60.0, 560.0, 560.0)
				draw_texture_rect_region(_sky, r, src, Color(0.85, 0.88, 0.95))
			else:
				draw_rect(r, Color("#0b1424"))
			var rr := RandomNumberGenerator.new()
			rr.seed = int(wx)
			for i in 18:
				var x: float = r.position.x + rr.randf() * r.size.x
				var y0: float = fmod(rr.randf() * r.size.y + _t * rr.randf_range(300.0, 500.0), r.size.y)
				draw_line(Vector2(x, r.position.y + y0), Vector2(x - 2.0, r.position.y + minf(y0 + 22.0, r.size.y)), Color(0.75, 0.82, 0.92, 0.25), 1.2)
			draw_rect(r, Color("#2a2d33"), false, 10.0)
			draw_line(r.position + Vector2(300, 0), r.position + Vector2(300, 820), Color("#2a2d33"), 6.0)
			wx += 700.0
		# zócalo y moqueta
		draw_rect(Rect2(0, -80, width, 66), Color("#22252b"))
		draw_line(Vector2(0, -80), Vector2(width, -80), gold.darkened(0.55), 3.0)
		draw_rect(Rect2(0, -14, width, 14), Color("#2b1f22"))
		# despacho de Lucius Fox (fondo derecho): puerta de cristal y escritorio
		var ox: float = 3260.0
		draw_rect(Rect2(ox, -700, 12, 700), Color("#3a3e46"))
		var dw: float = 140.0 * (1.0 - _door)
		draw_rect(Rect2(ox + 12, -600, dw, 600), Color(0.6, 0.75, 0.85, 0.18))
		draw_string(UIKit.mono_font(), Vector2(ox - 210, -640), "L. FOX · DIRECTOR GENERAL", HORIZONTAL_ALIGNMENT_LEFT, -1, 20, Color(gold, 0.8))
		# escritorio y terminal
		var tx: float = 3720.0
		draw_rect(Rect2(tx - 140, -110, 420, 20), Color("#3a2c22"))
		draw_rect(Rect2(tx - 130, -90, 20, 90), Color("#2a1f18"))
		draw_rect(Rect2(tx + 250, -90, 20, 90), Color("#2a1f18"))
		draw_rect(Rect2(tx - 40, -230, 150, 100), Color("#0e1a26"))
		draw_rect(Rect2(tx - 34, -224, 138, 88), Color(0.1, 0.25, 0.35, 0.6 + 0.1 * sin(_t * 3.0)))
		for i in 6:
			draw_line(Vector2(tx - 28, -212 + i * 13), Vector2(tx - 28 + 40 + (i * 37) % 80, -212 + i * 13), Color(0.56, 0.7, 0.77, 0.6), 2.0)
		draw_rect(Rect2(tx + 20, -130, 30, 20), Color("#1a1c21"))
		# ascensor privado (oculto tras la librería)
		var lx: float = 4030.0
		draw_rect(Rect2(lx - 100, -430, 200, 430), Color("#1b1511"))
		for i in 6:
			draw_rect(Rect2(lx - 92, -420 + i * 68, 184, 6), Color("#3a2c22"))
			for j in 9:
				draw_rect(Rect2(lx - 90 + j * 20, -414 + i * 68, 14, 56), Color.from_hsv(0.05 + j * 0.03, 0.4, 0.25 + 0.05 * (j % 3)))
