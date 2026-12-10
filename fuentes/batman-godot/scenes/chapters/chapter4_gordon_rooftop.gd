extends ChapterLevel
## CAPÍTULO 4 · ACTO 4C — PACTO EN LA AZOTEA CON JIM GORDON (23:52 HRS).
## La noche siguiente, Batman cruza los tejados del distrito central hacia la
## comisaría del GCPD mientras un helicóptero de la policía barre la zona con
## su foco (si te ilumina demasiado tiempo, vuelves al último tejado). En la
## azotea, bajo la lluvia, Jim Gordon espera junto a un viejo foco antiaéreo con
## un murciélago recortado en chapa: la Bat-señal. Allí sellan su alianza.

const GOLD := Color("#C9A24B")
const RED := Color("#DC2626")
const STEEL := Color("#8FB3C4")

const HQ_X := 4800.0
const HQ_ROOF := -760.0
const SIGNAL_X := 5660.0
const MEET_X := 5080.0
const LEVEL_R := 6300.0
## [x izquierda, ancho, altura de la azotea, estilo, semilla]
const ROOFS := [
	[-100.0, 800.0, -520.0, "brick", 451],
	[1000.0, 700.0, -640.0, "gothic", 453],
	[1960.0, 640.0, -560.0, "deco", 457],
	[2880.0, 620.0, -700.0, "gothic", 461],
	[3780.0, 720.0, -600.0, "brick", 463],
]

var heli: Helicopter
var signal_lamp: BatSignal
var gordon: StoryActor
var stage: int = 0   # 0 intro · 1 tejados · 2 pacto
var _checkpoint := Vector2(200, -520)
var _caught: float = 0.0
var _warned: bool = false
var _resetting: bool = false
var _spotted_n: int = 0


func _ready() -> void:
	area_name = "DISTRITO CENTRAL · COMISARÍA DEL GCPD"
	setup_base(-200.0, LEVEL_R, Color(0.36, 0.41, 0.53))
	build_storm_sky(Vector2(0.18, 0.1))
	build_skylines([
		[0.08, Color("#090c13"), 620.0, 1250.0, 0.06, 471, true],
		[0.2, Color("#0b0f17"), 480.0, 980.0, 0.08, 473, false],
		[0.36, Color("#0e121a"), 380.0, 800.0, 0.1, 479, false],
	])
	fog(Rect2(-1600, -1800, LEVEL_R + 3200.0, 1860), -8, 0.4, Color(0.36, 0.43, 0.54, 0.55), 2.2)
	build_ground(Color("#15181e"), Color("#020305"), true)
	_build_roofs()
	_build_hq()
	build_player("batman", _checkpoint)
	player.armor_mul = 0.6
	camera.limit_top = -2700
	heli = Helicopter.new()
	heli.x_min = 1100.0
	heli.x_max = 4500.0
	heli.position = Vector2(2200, -1250)
	world.add_child(heli)
	fog(Rect2(-1600, -420, LEVEL_R + 3200.0, 470), 6, 0.28, Color(0.45, 0.52, 0.6, 0.32), 4.0)
	add_rain(1300, Color(0.68, 0.76, 0.86, 0.32), 16, 1.0)
	add_rain(650, Color(0.5, 0.58, 0.7, 0.16), -6, 0.6)
	add_splash()
	lightning = true
	build_ui()
	GameState.usable_gadgets = ["disco", "humo"]
	GameState.gadget_index = 0
	player.died.connect(_on_player_died)
	AudioManager.set_music_state("explore")
	AudioManager.set_rain(true, -6.0)
	_play_intro()


# =================================================================== escenario

func _build_roofs() -> void:
	for r in ROOFS:
		var x: float = r[0]
		var w: float = r[1]
		var ry: float = r[2]
		WorldPieces.building(world, x, w, ry, String(r[3]), true, int(r[4]))
		# cornisas para la Batgarra en ambos extremos y una gárgola de atalaya
		WorldPieces.hook(world, x + 14.0, ry)
		WorldPieces.hook(world, x + w - 14.0, ry)
		WorldPieces.gargoyle(world, x + w - 40.0, ry, 1)
		var tank := WaterTower.new()
		tank.position = Vector2(x + w * 0.45, ry)
		world.add_child(tank)
	# escaleras de incendios para volver a los tejados desde la calle
	for lx in [980.0, 1940.0, 2860.0, 3760.0, HQ_X - 20.0]:
		var l := FireLadder.new()
		l.position = Vector2(lx, 0)
		l.height = 560.0
		l.top_offset = 60.0
		world.add_child(l)
	for x in [850.0, 1830.0, 2740.0, 3640.0, 4650.0]:
		WorldPieces.lamp(world, x, 0, 400.0)


func _build_hq() -> void:
	WorldPieces.building(world, HQ_X, LEVEL_R - HQ_X + 40.0, HQ_ROOF, "gothic", true, 481)
	WorldPieces.hook(world, HQ_X + 14.0, HQ_ROOF)
	WorldPieces.gargoyle(world, HQ_X + 60.0, HQ_ROOF, -1)
	var sign := HQSign.new()
	sign.position = Vector2(HQ_X + 520.0, HQ_ROOF + 160.0)
	world.add_child(sign)
	signal_lamp = BatSignal.new()
	signal_lamp.position = Vector2(SIGNAL_X, HQ_ROOF)
	world.add_child(signal_lamp)
	gordon = actor("gordon", Vector2(SIGNAL_X - 150.0, HQ_ROOF), 1)
	gordon.set_pose("upright")


# =================================================================== guion

func _play_intro() -> void:
	var C = CinematicManager
	busy = true
	await C.begin(camera, player, {"black": true})
	await C.camera_cut(Vector2(SIGNAL_X - 300.0, HQ_ROOF - 700.0), 0.55)
	C.caption("GOTHAM · DISTRITO CENTRAL", "23:52 HRS · La noche siguiente")
	await C.fade_in(2.4)
	await C.wait(1.2)
	await C.camera_to(Vector2(2200, -900), 0.6, 2.6)
	C.sfx("radio", -8.0)
	await C.line("ALFRED", "La comisaría central, señor. Cinco manzanas de tejados y un helicóptero del GCPD barriendo la zona: alguien ha denunciado a un hombre murciélago.", "sarcastico")
	await C.line("BATMAN_TRAJE", "Gordon me espera en la azotea.", "serio")
	await C.line("ALFRED", "O espera a que el sargento de anoche le ponga unas esposas a ese hombre murciélago. ¿Ha considerado que pueda ser una trampa?", "preocupado")
	await C.line("BATMAN_TRAJE", "Si es una trampa, quiero ver quién la tiende.", "analiza")
	await C.camera_to(player.global_position + Vector2(200, -170), 1.0, 2.0)
	C.hide_dialogue()
	await C.end()
	busy = false
	stage = 1
	MissionManager.set_objective("Pacto en la Azotea", "Llega a la azotea de la comisaría central", "Que no te atrape el foco del helicóptero")
	hud.hint("Mantén %s en el aire para planear entre tejados · %s Batgarra a las cornisas · el foco del helicóptero no debe iluminarte" % [
		InputSetup.label_for("jump"), InputSetup.label_for("grapple")])


func level_process(delta: float) -> void:
	if CinematicManager.active or busy or stage != 1:
		return
	var p: Vector2 = player.global_position
	# puntos de control al llegar a cada tejado
	for r in ROOFS:
		var x: float = r[0]
		if p.x > x + 60.0 and p.x < x + float(r[1]) - 60.0 and absf(p.y - float(r[2])) < 30.0 and x + 120.0 > _checkpoint.x:
			_checkpoint = Vector2(x + 120.0, float(r[2]))
	# foco del helicóptero
	var lit: bool = Geometry2D.is_point_in_polygon(player.chest_position(), heli.cone_global()) and not player.get("in_smoke")
	heli.alarm = clampf(_caught / 0.8, 0.0, 1.0)
	if lit:
		_caught += delta
		if not _warned and _caught > 0.25:
			_warned = true
			hud.toast_msg("FOCO DEL HELICÓPTERO · SAL DE LA LUZ")
			AudioManager.play("detect", Vector2.INF, -4.0)
		if _caught > 0.8:
			_spotted()
	else:
		_caught = maxf(0.0, _caught - delta * 0.8)
		if _caught <= 0.0:
			_warned = false
	if p.x > HQ_X + 120.0 and absf(p.y - HQ_ROOF) < 40.0:
		_play_pact()


func _spotted() -> void:
	if _resetting:
		return
	_resetting = true
	busy = true
	_spotted_n += 1
	AudioManager.play("alert", Vector2.INF, -2.0)
	DialogueManager.say("GCPD", "Unidad aérea a central: ¡tengo algo en los tejados! ¡Una figura con capa!")
	await get_tree().create_timer(0.9).timeout
	await hud.fade_to_black(0.5)
	_caught = 0.0
	_warned = false
	heli.position.x = clampf(_checkpoint.x + 1500.0, heli.x_min, heli.x_max)
	heli.dir = 1
	player.revive_at(_checkpoint)
	camera.snap_to_target()
	hud.fade_from_black(0.6)
	if _spotted_n == 1:
		DialogueManager.say("ALFRED", "Eso ha estado cerca. El foco barre en péndulo, señor: espere a que se aleje y cruce detrás de él.")
	busy = false
	_resetting = false


func _on_player_died() -> void:
	_spotted()


func _play_pact() -> void:
	if stage != 1:
		return
	stage = 2
	MissionManager.complete_current()
	var C = CinematicManager
	busy = true
	await C.begin(camera, player)
	heli.leave()
	AudioManager.set_music_state("tension")
	# la Bat-señal se enciende sobre las nubes
	await C.camera_to(Vector2(SIGNAL_X - 120.0, HQ_ROOF - 180.0), 1.2, 1.6)
	gordon.face(1)
	gordon.set_pose("tend")
	C.sfx("spark", -4.0)
	signal_lamp.switch_on()
	await C.wait(0.6)
	gordon.set_pose("upright")
	await C.camera_to(Vector2(SIGNAL_X - 500.0, HQ_ROOF - 1050.0), 0.6, 2.8)
	await C.wait(0.8)
	await C.line("GORDON", "Un foco antiaéreo del almacén de material y un trozo de chapa recortada. No es muy sutil.", "neutral")
	# Batman aparece a su espalda, entre las sombras de la gárgola
	player.global_position = Vector2(gordon.global_position.x - 170.0, HQ_ROOF)
	player.facing = 1
	player.cine_pose = ""
	await C.camera_to(Vector2(gordon.global_position.x - 80.0, HQ_ROOF - 170.0), 1.35, 2.2)
	await C.line("BATMAN_TRAJE", "No lo es.", "serio")
	gordon.face(-1)
	C.shake(3.0, 0.2)
	await C.line("GORDON", "¡Dios…! ¿Siempre apareces así?", "preocupado")
	await C.line("BATMAN_TRAJE", "Cobblepot.", "serio")
	await C.line("GORDON", "Salió antes de que se secara la tinta del atestado. Las cajas volvieron al depósito y dentro de un mes desaparecerán otra vez. El sargento cobra de él. El capitán, también.", "serio")
	await C.line("GORDON", "Y yo no puedo probar nada. Cada informe que firmo se pierde en un cajón.", "preocupado")
	await C.line("BATMAN_TRAJE", "Yo puedo encontrar las pruebas. No puedo llevarlas ante un juez.", "analiza")
	await C.line("GORDON", "Y yo no puedo hacer lo que tú haces sin acabar en el fondo de la bahía.", "neutral")
	var pick: int = await C.choice("BATMAN_TRAJE", "¿Cómo sellas el pacto con Gordon?", PackedStringArray([
		"Una sola regla: nadie muere. Te entrego a los culpables vivos; tú haces que la ley los alcance.",
		"No confío en el GCPD. Confío en ti. Nadie más sabrá de esto.",
	]))
	if pick == 0:
		GameState.flags["ch4_pacto"] = "regla"
		await C.line("BATMAN_TRAJE", "Una sola regla: nadie muere. Te entrego a los culpables vivos. Tú haces que la ley los alcance.", "serio")
		await C.line("GORDON", "Vivos y con pruebas. Eso es más de lo que me ha dado nadie en esta comisaría en diez años.", "neutral")
	else:
		GameState.flags["ch4_pacto"] = "confianza"
		GameState.add_intelligence(1)
		await C.line("BATMAN_TRAJE", "No confío en el GCPD. Confío en ti. Nadie más sabrá de esto.", "serio")
		await C.line("GORDON", "Entonces somos dos contra toda la comisaría. Me han hecho peores ofertas.", "neutral")
	await C.line("GORDON", "Tú me traes la verdad; yo me encargo de que no se pierda en un cajón. De igual a igual.", "serio")
	gordon.set_pose("tend")
	C.sfx("type", -8.0)
	await C.line("GORDON", "Toma. Una copia de mi informe sobre el Muelle 14: todas las detenciones anuladas este año. El original no saldrá nunca de la mesa del sargento.", "neutral")
	GameState.add_document("doc_gordon")
	gordon.set_pose("upright")
	gordon.face(1)
	await C.camera_to(Vector2(SIGNAL_X - 300.0, HQ_ROOF - 700.0), 0.75, 2.2)
	await C.line("GORDON", "Si te necesito, encenderé esto.", "neutral")
	await C.line("BATMAN_TRAJE", "Lo veré.", "serio")
	C.sfx("thunder", -6.0)
	flash_sky(1.0)
	player.visible = false
	await C.wait(0.5)
	gordon.face(-1)
	await C.camera_to(Vector2(gordon.global_position.x - 60.0, HQ_ROOF - 170.0), 1.3, 1.2)
	await C.line("GORDON", "…Ni un ruido. Pues claro que no.", "neutral")
	C.hide_dialogue()
	await C.camera_to(Vector2(SIGNAL_X - 500.0, HQ_ROOF - 1100.0), 0.55, 3.0)
	await C.line("ALFRED", "Un policía honrado y un hombre vestido de murciélago. Gotham no sabe lo que le espera, señor.", "neutral")
	await C.line("BATMAN_TRAJE", "Es un comienzo.", "serio")
	C.hide_dialogue()
	await C.wait(1.0)
	await C.fade_out(1.6)
	await C.chapter_card("CAPÍTULO 4 COMPLETADO · CORRUPCIÓN Y ALIADOS", "CAPÍTULO 5", "El hackeo de Enygma y el Museo de Gotham", 4.0)
	CampaignManager.cover()
	await C.end()
	finish_part()


# =================================================================== piezas

## Helicóptero del GCPD con foco de búsqueda que barre en péndulo.
class Helicopter:
	extends Node2D
	var x_min: float = 0.0
	var x_max: float = 1000.0
	var speed: float = 210.0
	var dir: int = 1
	## 0..1: el foco se vuelve rojo mientras ilumina a Batman.
	var alarm: float = 0.0
	var _t: float = 0.0
	var _angle: float = 0.0
	var _light: PointLight2D
	var _leaving: bool = false
	const BEAM_LEN := 1350.0
	const BEAM_HALF := 170.0

	func _ready() -> void:
		z_index = 12
		_light = PointLight2D.new()
		_light.texture = FX.radial_texture()
		_light.texture_scale = 3.2
		_light.color = Color(0.9, 0.95, 1.0)
		_light.energy = 1.4
		add_child(_light)

	func leave() -> void:
		_leaving = true

	func _process(delta: float) -> void:
		_t += delta
		if _leaving:
			position += Vector2(520.0, -240.0) * delta
			_light.energy = move_toward(_light.energy, 0.0, delta)
		else:
			position.x += dir * speed * delta
			if position.x > x_max:
				dir = -1
			elif position.x < x_min:
				dir = 1
			position.y = -1250.0 + sin(_t * 0.9) * 30.0
			_angle = sin(_t * 0.75) * 0.42
		_light.position = _beam_dir() * (BEAM_LEN - 120.0) + Vector2(0, 40)
		_light.color = Color(0.9, 0.95, 1.0).lerp(Color(1.0, 0.3, 0.25), alarm)
		queue_redraw()

	func _beam_dir() -> Vector2:
		return Vector2(sin(_angle), cos(_angle))

	## Cono del foco en coordenadas globales.
	func cone_global() -> PackedVector2Array:
		if _leaving:
			return PackedVector2Array()
		var o: Vector2 = global_position + Vector2(0, 40)
		var d: Vector2 = _beam_dir()
		var n: Vector2 = d.orthogonal()
		var e: Vector2 = o + d * BEAM_LEN
		return PackedVector2Array([o - n * 14.0, e - n * BEAM_HALF, e + n * BEAM_HALF, o + n * 14.0])

	func _draw() -> void:
		var o := Vector2(0, 40)
		var d: Vector2 = _beam_dir()
		var n: Vector2 = d.orthogonal()
		var e: Vector2 = o + d * BEAM_LEN
		var col: Color = Color(0.85, 0.92, 1.0).lerp(Color(1.0, 0.35, 0.3), alarm)
		if not _leaving:
			draw_colored_polygon(PackedVector2Array([o - n * 14.0, e - n * BEAM_HALF, e + n * BEAM_HALF, o + n * 14.0]), Color(col.r, col.g, col.b, 0.07 + alarm * 0.08))
			draw_colored_polygon(PackedVector2Array([o - n * 8.0, e - n * BEAM_HALF * 0.45, e + n * BEAM_HALF * 0.45, o + n * 8.0]), Color(col.r, col.g, col.b, 0.06))
		# fuselaje, cola y rotor
		var body := Color("#101318")
		draw_colored_polygon(PackedVector2Array([Vector2(-70, -10), Vector2(60, -20), Vector2(90, 10), Vector2(60, 34), Vector2(-60, 30)]), body)
		draw_line(Vector2(-60, 0), Vector2(-200, -16), body, 12.0)
		draw_line(Vector2(-200, -16), Vector2(-212, -44), body, 6.0)
		var blade: float = cos(_t * 40.0) * 140.0
		draw_line(Vector2(-blade, -30), Vector2(blade, -30), Color(0.2, 0.22, 0.26, 0.8), 3.0)
		draw_line(Vector2(0, -30), Vector2(0, -12), body, 6.0)
		draw_line(Vector2(-60, 44), Vector2(50, 44), body, 3.0)
		draw_string(UIKit.mono_font(), Vector2(-40, 18), "GCPD", HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Color(0.7, 0.78, 0.9, 0.6))
		var blink: bool = int(_t * 2.0) % 2 == 0
		draw_circle(Vector2(-212, -44), 4.0, Color(1.0, 0.2, 0.2, 0.9 if blink else 0.2))
		draw_circle(Vector2(80, 8), 6.0, Color(1.0, 1.0, 0.95, 0.95))


## La Bat-señal: foco antiaéreo con un murciélago de chapa que proyecta su
## silueta sobre las nubes bajas de Gotham.
class BatSignal:
	extends Node2D
	var on: float = 0.0
	var _t: float = 0.0
	var _light: PointLight2D

	func _ready() -> void:
		z_index = 1
		_light = PointLight2D.new()
		_light.texture = FX.radial_texture()
		_light.texture_scale = 2.4
		_light.color = Color(1.0, 0.9, 0.65)
		_light.energy = 0.0
		_light.position = Vector2(-40, -150)
		add_child(_light)

	func switch_on() -> void:
		var t := create_tween()
		t.tween_property(self, "on", 1.0, 1.4).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_OUT)

	func _process(delta: float) -> void:
		_t += delta
		_light.energy = 1.8 * on
		queue_redraw()

	func _draw() -> void:
		var head := Vector2(-40, -150)
		var aim: Vector2 = Vector2(-0.42, -1.0).normalized()
		var n: Vector2 = aim.orthogonal()
		var far: Vector2 = head + aim * 1150.0
		if on > 0.01:
			# haz de luz hacia las nubes y la silueta del murciélago en ellas
			var flick: float = 0.92 + 0.08 * sin(_t * 17.0)
			draw_colored_polygon(PackedVector2Array([head - n * 34.0, far - n * 300.0, far + n * 300.0, head + n * 34.0]), Color(1.0, 0.9, 0.62, 0.09 * on * flick))
			draw_colored_polygon(PackedVector2Array([head - n * 20.0, far - n * 170.0, far + n * 170.0, head + n * 20.0]), Color(1.0, 0.92, 0.7, 0.07 * on * flick))
			var c: Vector2 = far
			var ell := PackedVector2Array()
			for i in 32:
				var a: float = TAU * float(i) / 32.0
				ell.append(c + Vector2(cos(a) * 330.0, sin(a) * 170.0))
			draw_colored_polygon(ell, Color(1.0, 0.88, 0.55, 0.42 * on * flick))
			var s: float = 2.2
			var bat := PackedVector2Array([
				Vector2(0, -26), Vector2(14, -40), Vector2(20, -18), Vector2(60, -34), Vector2(110, -18), Vector2(140, 8),
				Vector2(100, 2), Vector2(80, 22), Vector2(56, 6), Vector2(30, 32), Vector2(0, 56),
				Vector2(-30, 32), Vector2(-56, 6), Vector2(-80, 22), Vector2(-100, 2), Vector2(-140, 8),
				Vector2(-110, -18), Vector2(-60, -34), Vector2(-20, -18), Vector2(-14, -40),
			])
			var tb := PackedVector2Array()
			for v in bat:
				tb.append(c + v * s * Vector2(1.0, 0.9))
			draw_colored_polygon(tb, Color(0.02, 0.02, 0.03, 0.85 * on))
		# reflector sobre su trípode: tambor cónico, horquilla y lente
		var steel := Color("#2a2e35")
		draw_line(Vector2(-60, 0), Vector2(-34, -96), steel, 7.0)
		draw_line(Vector2(30, 0), Vector2(-20, -96), steel, 7.0)
		draw_line(Vector2(-14, 0), Vector2(-26, -96), steel, 5.0)
		draw_rect(Rect2(-46, -104, 40, 12), Color("#1c1f25"))
		var back: Vector2 = head - aim * 46.0
		var front: Vector2 = head + aim * 40.0
		# horquilla
		draw_line(Vector2(-26, -98), head - n * 40.0, Color("#3a3f47"), 5.0)
		draw_line(Vector2(-26, -98), head + n * 40.0, Color("#3a3f47"), 5.0)
		var drum := PackedVector2Array([back - n * 26.0, front - n * 36.0, front + n * 36.0, back + n * 26.0])
		draw_colored_polygon(drum, Color("#1c1f25"))
		draw_polyline(PackedVector2Array([drum[0], drum[1], drum[2], drum[3], drum[0]]), Color("#3a3f47"), 2.5)
		for k in 3:
			var q: Vector2 = back.lerp(front, 0.25 + 0.25 * k)
			var hw: float = lerpf(26.0, 36.0, 0.25 + 0.25 * k)
			draw_line(q - n * hw, q + n * hw, Color("#30353d"), 2.0)
		# lente: elipse vista de canto con el murciélago de chapa
		var lens := PackedVector2Array()
		for i in 20:
			var a: float = TAU * float(i) / 20.0
			lens.append(front + n * cos(a) * 36.0 + aim * sin(a) * 7.0)
		draw_colored_polygon(lens, Color(1.0, 0.9, 0.62, 0.25 + 0.7 * on))
		draw_line(front - n * 14.0, front + n * 14.0, Color(0.05, 0.05, 0.06, 0.9), 4.0)


## Depósito de agua de azotea (silueta).
class WaterTower:
	extends Node2D

	func _ready() -> void:
		z_index = -4

	func _draw() -> void:
		var c := Color("#0d1016")
		for lx in [-50.0, 50.0]:
			draw_line(Vector2(lx, 0), Vector2(lx * 0.8, -150), c, 6.0)
		draw_rect(Rect2(-70, -290, 140, 140), c)
		draw_colored_polygon(PackedVector2Array([Vector2(-80, -290), Vector2(0, -350), Vector2(80, -290)]), c)
		for k in 4:
			draw_line(Vector2(-70, -270 + k * 34), Vector2(70, -270 + k * 34), Color("#151922"), 2.0)


## Rótulo de piedra de la comisaría central.
class HQSign:
	extends Node2D

	func _ready() -> void:
		z_index = -2

	func _draw() -> void:
		draw_rect(Rect2(-330, -40, 660, 80), Color("#1a1d24"))
		draw_rect(Rect2(-330, -40, 660, 80), Color("#2a2f3a"), false, 4.0)
		draw_string(UIKit.title_font(), Vector2(-320, 14), "GCPD · COMISARÍA CENTRAL", HORIZONTAL_ALIGNMENT_CENTER, 640, 34, Color(0.79, 0.63, 0.29, 0.6))
