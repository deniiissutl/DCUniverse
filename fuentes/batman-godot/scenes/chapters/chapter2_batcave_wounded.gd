extends ChapterLevel
## CAPÍTULO 2 · ACTO 2C — RETIRADA HERIDO Y LA BATCUEVA (02:05 → 03:40 HRS).
##   · Escape jugable: Bruce, con una bala del .38 en el hombro izquierdo,
##     cruza los callejones lluviosos del East End hasta su coche con movilidad
##     reducida, viñeta roja de pérdida de sangre y evitando los focos de las
##     patrullas, el helicóptero y las linternas del GCPD que acuden a los disparos.
##   · La Batcueva: Alfred Pennyworth extrae el proyectil y cose 18 puntos de
##     sutura (minijuego médico) y le envía a ver a Lucius Fox en la Torre Wayne.

const GOLD := Color("#C9A24B")
const RED := Color("#DC2626")
const POLICE := Color("#5b8fd6")

const CAR_X := 5150.0
const CAVE_X := 7800.0
const CHECKPOINTS := [120.0, 1560.0, 2980.0, 4380.0]

var stage: int = 0   # 0 huida · 1 coche · 2 Batcueva · 3 cierre
var lights_gcpd: Array = []     # Searchlight
var officers: Array = []        # [StoryActor, min_x, max_x]
var overlay: WoundOverlay
var surgery: SurgeryUI
var alfred: StoryActor
var car_point: StoryPoint
var exposure: float = 0.0
var blood: float = 100.0
var _checkpoint_i: int = 0
var _caught: bool = false
var _beat_t: float = 0.0
var _siren_t: float = 3.0


func _ready() -> void:
	area_name = "EAST END · RETIRADA · 2012"
	setup_base(-100.0, 8900.0, Color(0.34, 0.37, 0.5))
	build_storm_sky(Vector2(0.3, 0.1))
	build_skylines([
		[0.12, Color("#0a0d14"), 560.0, 1100.0, 0.05, 401, true],
		[0.3, Color("#0c1018"), 420.0, 880.0, 0.08, 409, false],
		[0.5, Color("#0f131b"), 320.0, 700.0, 0.11, 419, false],
	])
	fog(Rect2(-1600, -1500, 12000, 1560), -8, 0.42, Color(0.36, 0.43, 0.54, 0.55), 2.2)
	build_ground(Color("#15181e"), Color("#020305"), true)
	_build_streets()
	_build_cave()
	build_player("civilian", Vector2(CHECKPOINTS[0], 0))
	player.unarmored = true
	player.wounded = true
	(player.rig as HumanRig).wound = 0.8
	camera.limit_right = int(CAR_X + 400.0)
	fog(Rect2(-1600, -420, 12000, 470), 6, 0.3, Color(0.45, 0.52, 0.6, 0.35), 4.0)
	add_rain(1300, Color(0.68, 0.76, 0.86, 0.32), 16, 1.0)
	add_rain(700, Color(0.5, 0.58, 0.7, 0.16), -6, 0.6)
	add_splash()
	lightning = true
	build_ui()
	var ol := CanvasLayer.new()
	ol.layer = 5
	add_child(ol)
	overlay = WoundOverlay.new()
	overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ol.add_child(overlay)
	AudioManager.set_music_state("tension")
	AudioManager.set_rain(true, -8.0)
	_play_intro()


# =================================================================== escenario

func _build_streets() -> void:
	var art := BackAlleys.new()
	art.position = Vector2(-100, 0)
	world.add_child(art)
	# tramo 1: coche patrulla en el cruce, con el foco barriendo el callejón
	WorldPieces.block(world, 640, 0, Vector2(150, 96), "dumpster", true)
	WorldPieces.block(world, 980, 0, Vector2(150, 96), "dumpster", true)
	WorldPieces.block(world, 1290, 0, Vector2(100, 90), "crate", true)
	_police_car(1500.0, -1, deg_to_rad(188.0), deg_to_rad(212.0), 0.32)
	WorldPieces.lamp(world, 300, 0, 320.0)
	# tramo 2: helicóptero del GCPD; los toldos y rellanos dan cobertura
	for d in [[1780.0, 300.0], [2160.0, 260.0], [2520.0, 320.0], [2860.0, 240.0]]:
		WorldPieces.platform(world, d[0], -230, d[1], "metal")
	var heli := Searchlight.new()
	heli.heli = true
	heli.span_from = 1700.0
	heli.span_to = 3000.0
	heli.speed = 210.0
	heli.length = 1500.0
	heli.half_angle = deg_to_rad(5.5)
	heli.position = Vector2(1700, -1350)
	world.add_child(heli)
	lights_gcpd.append(heli)
	# tramo 3: agentes a pie con linternas; cajas para esconderse y una valla
	WorldPieces.block(world, 3260, 0, Vector2(110, 100), "crate", true)
	WorldPieces.block(world, 3620, 0, Vector2(150, 96), "dumpster", true)
	WorldPieces.block(world, 3980, 0, Vector2(110, 100), "crate", true)
	WorldPieces.block(world, 4170, 0, Vector2(90, 80), "crate", true)
	WorldPieces.block(world, 4280, 0, Vector2(40, 170), "fence", true)
	_officer(3420.0, 3180.0, 3860.0)
	_officer(3900.0, 3700.0, 4140.0)
	WorldPieces.lamp(world, 3500, 0, 300.0)
	# tramo 4: el coche de Bruce
	_police_car(4760.0, 1, deg_to_rad(-30.0), deg_to_rad(-8.0), 0.25)
	WorldPieces.block(world, 4600, 0, Vector2(130, 100), "crate", true)
	var car := BruceCar.new()
	car.position = Vector2(CAR_X, 0)
	world.add_child(car)
	car_point = StoryPoint.new()
	car_point.position = Vector2(CAR_X - 60.0, 0)
	car_point.label = "Subir al coche"
	car_point.reach = 150.0
	car_point.marker_offset = Vector2(0, -200)
	world.add_child(car_point)
	car_point.used.connect(_play_drive)


func _police_car(x: float, face: int, a0: float, a1: float, spd: float) -> void:
	var pc := PoliceCar.new()
	pc.position = Vector2(x, 0)
	pc.face = face
	world.add_child(pc)
	var sl := Searchlight.new()
	sl.position = Vector2(x + face * 30.0, -122)
	sl.sweep_from = a0
	sl.sweep_to = a1
	sl.speed = spd
	sl.length = 1150.0
	sl.half_angle = deg_to_rad(6.0)
	world.add_child(sl)
	lights_gcpd.append(sl)


func _officer(x: float, x0: float, x1: float) -> void:
	var o := actor("gcpd", Vector2(x, 0), 1)
	o.set_pose("walk")
	o.walk_to(x1, 70.0)
	var sl := Searchlight.new()
	sl.flashlight = true
	sl.length = 470.0
	sl.half_angle = deg_to_rad(14.0)
	sl.follow = o
	world.add_child(sl)
	lights_gcpd.append(sl)
	officers.append([o, x0, x1])


func _build_cave() -> void:
	var cave := CaveArt.new()
	cave.position = Vector2(CAVE_X - 1100.0, 0)
	world.add_child(cave)
	var lamp := WorldPieces.lamp(world, CAVE_X - 20.0, -430, 520.0, true)
	lamp.color = Color(1.0, 0.86, 0.66)
	alfred = actor("alfred", Vector2(CAVE_X + 110.0, 0), -1)
	alfred.set_pose("tend")


# =================================================================== huida

func _play_intro() -> void:
	var C = CinematicManager
	busy = true
	player.facing = 1
	await C.begin(camera, player, {"black": true})
	await C.camera_cut(Vector2(300, -240), 1.2)
	C.caption("EAST END · GOTHAM", "02:05 HRS · Herida de bala del .38 en el hombro izquierdo")
	player.cine_pose = "hold_shoulder"
	await C.fade_in(2.0)
	C.sfx("siren", -6.0)
	await C.camera_to(Vector2(1100, -260), 0.8, 2.6)
	C.mark(lights_gcpd[0], "PATRULLA DEL GCPD · FOCO", POLICE, 0, Vector2(60, 60))
	await C.line("GCPD", "Unidad 12 en el cruce de la calle Grant. Barriendo callejones con el foco. Sin rastro del tirador.", "neutral")
	C.clear_marks()
	await C.camera_to(Vector2(player.global_position.x + 120.0, -200), 1.3, 1.6)
	await C.line("BRUCE_CIVIL", "Cuatro manzanas. Sin correr. Sin que me vean.", "dolor")
	await C.line("ALFRED_TEL", "Y sin desangrarse, si me permite añadir algo a la lista. Mantenga la presión sobre la herida.", "preocupado")
	C.hide_dialogue()
	player.cine_pose = ""
	await C.end()
	busy = false
	stage = 0
	MissionManager.set_objective("Retirada herido", "Llega a tu coche sin que te vea el GCPD")
	hud.hint("Evita los focos y las linternas del GCPD · %s agáchate tras la cobertura · las escaleras y toldos te tapan del helicóptero" % InputSetup.label_for("crouch_stealth"))


func level_process(delta: float) -> void:
	_update_officers()
	if stage != 0:
		overlay.exposure = move_toward(overlay.exposure, 0.0, delta)
		return
	if busy or CinematicManager.active or _caught:
		return
	# punto de control
	for i in range(CHECKPOINTS.size() - 1, -1, -1):
		if i > _checkpoint_i and player.global_position.x > float(CHECKPOINTS[i]):
			_checkpoint_i = i
			blood = maxf(blood, 55.0)
			hud.toast_msg("PUNTO DE CONTROL")
			break
	# pérdida de sangre
	blood = maxf(0.0, blood - delta * (0.32 if absf(player.velocity.x) > 20.0 else 0.2))
	# exposición a los focos
	var crouched: bool = player.crouching
	var probe: Vector2 = player.global_position + Vector2(0, -55.0 if crouched else -120.0)
	var lit: bool = false
	for l in lights_gcpd:
		if (l as Searchlight).exposes(probe):
			lit = true
			break
	if lit:
		exposure = minf(1.0, exposure + delta * (0.75 if crouched else 1.35))
	else:
		exposure = maxf(0.0, exposure - delta * 0.6)
	overlay.exposure = exposure
	overlay.blood = blood / 100.0
	# latido y sirenas
	_beat_t -= delta
	if _beat_t <= 0.0:
		_beat_t = lerpf(0.55, 1.2, blood / 100.0)
		AudioManager.play("heartbeat", Vector2.INF, lerpf(-4.0, -14.0, blood / 100.0), 0.0)
		overlay.pulse()
	_siren_t -= delta
	if _siren_t <= 0.0:
		_siren_t = randf_range(7.0, 12.0)
		AudioManager.play("siren", Vector2.INF, -16.0, 0.05)
	if exposure >= 1.0:
		_caught_by("¡Alto! ¡Policía de Gotham! ¡Las manos donde pueda verlas!")
	elif blood <= 0.0:
		_caught_by("")


func _update_officers() -> void:
	for o in officers:
		var a: StoryActor = o[0]
		if a.pose_name != "walk" and a.pose_name != "idle":
			continue
		if not a._walking:
			var goal: float = float(o[1]) if absf(a.global_position.x - float(o[2])) < 4.0 else float(o[2])
			a.set_pose("walk")
			a.walk_to(goal, 70.0)


func _caught_by(text: String) -> void:
	_caught = true
	busy = true
	if text != "":
		AudioManager.play("alert", Vector2.INF, -4.0)
		DialogueManager.say("GCPD", text)
	else:
		DialogueManager.say("ALFRED", "¿Señor? Ha perdido demasiada sangre… Respire. Vuelva a intentarlo desde la última esquina.")
	player.lock(true)
	player.cine_pose = "kneel"
	await get_tree().create_timer(1.6).timeout
	await hud.fade_to_black(0.6)
	player.cine_pose = ""
	player.lock(false)
	player.revive_at(Vector2(float(CHECKPOINTS[_checkpoint_i]), 0))
	exposure = 0.0
	blood = maxf(blood, 60.0)
	camera.snap_to_target()
	hud.fade_from_black(0.8)
	hud.toast_msg("REINTENTO · EL GCPD NO DEBE VERTE")
	await get_tree().create_timer(0.6).timeout
	_caught = false
	busy = false


func _play_drive() -> void:
	stage = 1
	busy = true
	var C = CinematicManager
	MissionManager.complete_current()
	await C.begin(camera, player)
	player.facing = 1
	player.cine_pose = "hold_shoulder"
	await C.camera_to(Vector2(CAR_X, -180), 1.25, 1.2)
	await C.line("BRUCE_CIVIL", "Alfred. Estoy en el coche.", "dolor")
	await C.line("ALFRED_TEL", "Gracias a Dios. Venga por el túnel de servicio, no por la verja: la prensa sigue acampada esperando al playboy.", "preocupado")
	C.hide_dialogue()
	C.sfx("whoosh", -6.0)
	await C.fade_out(1.4)
	overlay.visible = false
	C.caption("LA BATCUEVA", "Bajo la Mansión Wayne · 03:40 HRS", 5.5)
	# la Batcueva, bajo la Mansión Wayne
	for w in weather:
		(w as CPUParticles2D).emitting = false
	if splash != null:
		splash.emitting = false
	lightning = false
	AudioManager.set_rain(true, -26.0)
	AudioManager.set_music_state("explore")
	canvas_mod.color = Color(0.32, 0.36, 0.44)
	base_modulate = canvas_mod.color
	camera.limit_right = int(right_x + 20.0)
	camera.limit_left = int(CAVE_X - 1100.0)
	for l in lights_gcpd:
		(l as Node2D).visible = false
	player.global_position = Vector2(CAVE_X - 20.0, 0)
	player.facing = 1
	player.cine_pose = "sit_pain"
	(player.rig as HumanRig).wound = 1.0
	alfred.face(-1)
	alfred.set_pose("tend")
	await C.camera_cut(Vector2(CAVE_X + 40.0, -200), 1.35)
	await C.wait(0.6)
	await C.fade_in(1.8)
	await C.line("ALFRED_CUEVA", "Siéntese. No, no se haga el héroe: siéntese. La camilla es de 1940 y aguanta mejor que usted.", "preocupado")
	await C.line("ALFRED_CUEVA", "Muerda esto. Es cuero de Córdoba: su abuelo lo usaba para los caballos.", "sarcastico")
	C.hide_dialogue()
	await C.camera_to(Vector2(CAVE_X + 40.0, -150), 1.8, 1.0)
	await C.end()
	player.lock(true)
	player.cine_pose = "sit_pain"
	_start_surgery()


# =================================================================== minijuego médico

func _start_surgery() -> void:
	stage = 2
	busy = true
	camera.set("manual", true)
	MissionManager.set_objective("La Batcueva", "Aguanta mientras Alfred extrae la bala y cose la herida")
	var layer := CanvasLayer.new()
	layer.layer = 40
	add_child(layer)
	surgery = SurgeryUI.new()
	surgery.set_anchors_preset(Control.PRESET_FULL_RECT)
	layer.add_child(surgery)
	surgery.finished.connect(_on_surgery_done)
	surgery.flinch.connect(func() -> void:
		player.rig.flash = 0.5
		player.cine_pose = "sit_pain")
	surgery.extracted.connect(func() -> void:
		player.cine_pose = "sit"
		AudioManager.play("block", Vector2.INF, -10.0))


func _on_surgery_done() -> void:
	(player.rig as HumanRig).wound = 0.35
	await get_tree().create_timer(0.6).timeout
	var t := surgery.create_tween()
	t.tween_property(surgery, "modulate:a", 0.0, 0.6)
	await t.finished
	surgery.get_parent().queue_free()
	camera.set("manual", false)
	player.lock(false)
	MissionManager.complete_current()
	_play_closing()


func _play_closing() -> void:
	stage = 3
	var C = CinematicManager
	await C.begin(camera, player)
	player.cine_pose = "sit"
	alfred.set_pose("upright")
	await C.camera_to(Vector2(CAVE_X + 50.0, -220), 1.3, 1.2)
	await C.line("ALFRED_CUEVA", "Dieciocho puntos de sutura en el hombro. Espero que el plomo de calibre .38 haya resultado más persuasivo que mis advertencias, señor Wayne.", "sarcastico")
	await C.line("BRUCE_CIVIL", "Un .38, Alfred. El mismo calibre que…", "dolor")
	await C.line("ALFRED_CUEVA", "Lo sé, señor. Lo pensé en cuanto vi el orificio.", "preocupado")
	await C.line("ALFRED_CUEVA", "Una actuación sublime, señor Wayne. Pero si su plan maestro consiste en detener todas las balas de Gotham con su clavícula, me temo que nos quedaremos sin heredero antes del viernes.", "sarcastico")
	await C.line("BRUCE_CIVIL", "Los puños no bastan. Sin blindaje y sin apoyo, la próxima vez no vuelvo.", "serio")
	await C.line("ALFRED_CUEVA", "Por fin una conclusión que no tengo que coserle. Acuda mañana mismo a ver a Lucius Fox en la Torre Wayne.", "neutral")
	await C.line("ALFRED_CUEVA", "El señor Fox lleva años guardando en Ciencias Aplicadas prototipos que la junta considera un despilfarro. Sospecho que le hará ilusión que alguien los use.", "sarcastico")
	C.hide_dialogue()
	# los murciélagos de la cueva alzan el vuelo: Bruce levanta la vista
	player.cine_pose = "sit"
	var swarm := BatSwarm.new()
	swarm.position = Vector2(CAVE_X + 80.0, -560)
	world.add_child(swarm)
	C.sfx("bats", -2.0)
	C.sfx("whoosh", -6.0)
	await C.camera_to(Vector2(CAVE_X + 80.0, -560), 0.9, 2.4)
	await C.line("BRUCE_CIVIL", "…Murciélagos.", "analiza")
	await C.line("ALFRED_CUEVA", "Viven aquí desde antes que su familia, señor. Y pagan exactamente el mismo alquiler.", "sarcastico")
	await C.line("BRUCE_CIVIL", "Lucius Fox. Torre Wayne. A primera hora.", "serio")
	C.hide_dialogue()
	await C.fade_out(2.0)
	await C.chapter_card("CAPÍTULO 2 · COMPLETADO", "EL REGRESO A GOTHAM", "18 puntos de sutura · Mañana: Lucius Fox en la Torre Wayne", 3.4)
	await C.chapter_card("DESBLOQUEADO", "CAPÍTULO 3 · FORJANDO LA LEYENDA", "Torre Wayne · Contabilidad fantasma, traje de Kevlar y fibra de carbono", 3.4)
	CampaignManager.cover()
	await C.end()
	finish_part()


# =================================================================== piezas

class Searchlight:
	extends Node2D
	## Foco del GCPD: coche patrulla (barrido angular), helicóptero (barrido
	## horizontal desde el cielo) o linterna de un agente. La geometría (cajas,
	## contenedores, rellanos y toldos) bloquea el haz.
	var sweep_from: float = 0.0
	var sweep_to: float = 0.6
	var speed: float = 0.3
	var length: float = 900.0
	var half_angle: float = 0.1
	var heli: bool = false
	var span_from: float = 0.0
	var span_to: float = 1000.0
	var flashlight: bool = false
	var follow: StoryActor = null
	var angle: float = 0.0
	var _t: float = 0.0
	var _glow: PointLight2D

	func _ready() -> void:
		z_index = 7
		var m := CanvasItemMaterial.new()
		m.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
		material = m
		_glow = PointLight2D.new()
		_glow.texture = FX.radial_texture()
		_glow.texture_scale = 1.6 if not flashlight else 1.0
		_glow.energy = 1.3
		_glow.color = Color(0.85, 0.92, 1.0)
		add_child(_glow)
		angle = sweep_from

	func _process(delta: float) -> void:
		_t += delta
		if heli:
			var k: float = 0.5 - 0.5 * cos(_t * speed / maxf(span_to - span_from, 1.0) * PI)
			global_position.x = lerpf(span_from, span_to, k)
			angle = PI * 0.5 + sin(_t * 0.9) * 0.08
		elif flashlight and follow != null:
			global_position = follow.global_position + Vector2(follow.facing * 26.0, -118.0)
			angle = (0.0 if follow.facing > 0 else PI) + 0.18 * follow.facing + sin(_t * 1.7) * 0.06
		else:
			var k2: float = 0.5 - 0.5 * cos(_t * speed * PI)
			angle = lerp_angle(sweep_from, sweep_to, k2)
		_glow.position = _beam_end_local()
		queue_redraw()

	func _beam_end_local() -> Vector2:
		var dir := Vector2(cos(angle), sin(angle))
		var end_d: float = length
		if dir.y > 0.01:
			# el haz se aplasta contra el suelo de la calle
			end_d = minf(length, (0.0 - global_position.y) / dir.y)
		return dir * end_d

	func exposes(p: Vector2) -> bool:
		if not visible:
			return false
		var d: Vector2 = p - global_position
		if d.length() > length:
			return false
		var da: float = absf(angle_difference(angle, d.angle()))
		if da > half_angle:
			return false
		var q := PhysicsRayQueryParameters2D.create(global_position, p, 1 | 16)
		return get_world_2d().direct_space_state.intersect_ray(q).is_empty()

	func _draw() -> void:
		var end: Vector2 = _beam_end_local()
		var dist: float = end.length()
		var a1 := Vector2(cos(angle - half_angle), sin(angle - half_angle)) * dist
		var a2 := Vector2(cos(angle + half_angle), sin(angle + half_angle)) * dist
		var c0 := Color(0.75, 0.85, 1.0, 0.32)
		var c1 := Color(0.75, 0.85, 1.0, 0.04)
		draw_polygon(PackedVector2Array([Vector2.ZERO, a1, a2]), PackedColorArray([c0, c1, c1]))
		draw_circle(Vector2.ZERO, 6.0, Color(0.9, 0.95, 1.0, 0.8))
		if heli:
			# silueta del helicóptero con su luz de posición
			draw_rect(Rect2(-60, -26, 110, 30), Color("#0b0d12"))
			draw_line(Vector2(-120, -34), Vector2(110, -34), Color("#14171d"), 3.0)
			draw_line(Vector2(50, -14), Vector2(130, -20), Color("#0b0d12"), 6.0)
			if int(_t * 2.0) % 2 == 0:
				draw_circle(Vector2(-60, -6), 4.0, Color(1, 0.2, 0.2, 0.9))


class PoliceCar:
	extends Node2D
	## Coche patrulla del GCPD con las luces encendidas.
	var face: int = 1
	var _t: float = 0.0

	func _ready() -> void:
		z_index = 2

	func _process(delta: float) -> void:
		_t += delta
		queue_redraw()

	func _draw() -> void:
		var f: float = float(face)
		draw_colored_polygon(PackedVector2Array([Vector2(-140 * f, -20), Vector2(150 * f, -20), Vector2(150 * f, -70), Vector2(80 * f, -76), Vector2(40 * f, -118), Vector2(-70 * f, -118), Vector2(-110 * f, -76), Vector2(-140 * f, -70)]), Color("#e4e6ea"))
		draw_rect(Rect2(-140, -48, 290, 14), Color("#1b2a4a"))
		draw_string(UIKit.bold_font(), Vector2(-60, -52), "GCPD", HORIZONTAL_ALIGNMENT_LEFT, -1, 22, Color("#1b2a4a"))
		draw_colored_polygon(PackedVector2Array([Vector2(-60 * f, -80), Vector2(30 * f, -80), Vector2(10 * f, -110), Vector2(-50 * f, -110)]), Color("#1a2230"))
		for wx in [-90.0, 100.0]:
			draw_circle(Vector2(wx * f, -18), 22.0, Color("#0b0c0e"))
			draw_circle(Vector2(wx * f, -18), 9.0, Color("#3a3e45"))
		var on: bool = int(_t * 6.0) % 2 == 0
		draw_rect(Rect2(-40, -128, 36, 10), Color(1, 0.15, 0.15, 1.0 if on else 0.25))
		draw_rect(Rect2(4, -128, 36, 10), Color(0.25, 0.45, 1.0, 0.25 if on else 1.0))
		draw_circle(Vector2(-22, -123), 46.0, Color(1, 0.15, 0.15, 0.08 if on else 0.0))
		draw_circle(Vector2(22, -123), 46.0, Color(0.25, 0.45, 1.0, 0.0 if on else 0.08))


class BruceCar:
	extends Node2D
	## El coche discreto de Bruce Wayne: sedán negro sin matrícula a la vista.

	func _ready() -> void:
		z_index = 2

	func _draw() -> void:
		draw_colored_polygon(PackedVector2Array([Vector2(-170, -18), Vector2(170, -18), Vector2(176, -62), Vector2(110, -72), Vector2(60, -112), Vector2(-80, -112), Vector2(-130, -72), Vector2(-176, -62)]), Color("#08090c"))
		draw_colored_polygon(PackedVector2Array([Vector2(-70, -78), Vector2(50, -78), Vector2(36, -104), Vector2(-60, -104)]), Color("#141a24"))
		draw_line(Vector2(-176, -62), Vector2(176, -62), Color(0.56, 0.7, 0.77, 0.25), 2.0)
		for wx in [-110.0, 110.0]:
			draw_circle(Vector2(wx, -18), 24.0, Color("#050506"))
			draw_circle(Vector2(wx, -18), 10.0, Color("#2a2e35"))
		draw_rect(Rect2(160, -58, 14, 8), Color(1.0, 0.9, 0.7, 0.6))


class BackAlleys:
	extends Node2D
	## Callejones traseros del East End entre la calle Grant y el coche.

	func _ready() -> void:
		z_index = -4

	func _draw() -> void:
		draw_rect(Rect2(0, -1100, 5600, 1100), Color("#0a0c11"))
		var x: float = 0.0
		var r := RandomNumberGenerator.new()
		r.seed = 77
		while x < 5600.0:
			var w: float = r.randf_range(260.0, 520.0)
			var h: float = r.randf_range(520.0, 1000.0)
			draw_rect(Rect2(x, -h, w - 14.0, h), Color("#0d1016") if r.randf() < 0.5 else Color("#10131a"))
			var wy: float = -h + 50.0
			while wy < -180.0:
				var wx: float = x + 30.0
				while wx < x + w - 60.0:
					if r.randf() < 0.12:
						draw_rect(Rect2(wx, wy, 26, 36), Color(0.85, 0.62, 0.32, 0.22))
					wx += 64.0
				wy += 90.0
			x += w
		# toldos del tramo del helicóptero
		for d in [[1880.0, 300.0], [2260.0, 260.0], [2620.0, 320.0], [2960.0, 240.0]]:
			draw_colored_polygon(PackedVector2Array([Vector2(d[0], -236), Vector2(d[0] + d[1], -236), Vector2(d[0] + d[1] - 20, -212), Vector2(d[0] + 20, -212)]), Color("#2a1416"))


class CaveArt:
	extends Node2D
	## La Batcueva en 2012: roca húmeda, cascada, estalactitas, la camilla de
	## 1940, el instrumental de Alfred y una colonia de murciélagos.
	var _t: float = 0.0

	func _ready() -> void:
		z_index = -4

	func _process(delta: float) -> void:
		_t += delta
		queue_redraw()

	func _draw() -> void:
		var w: float = 2300.0
		draw_rect(Rect2(-300, -1400, w + 600, 1400), Color("#06080b"))
		var r := RandomNumberGenerator.new()
		r.seed = 1939
		# paredes de roca
		for i in 26:
			var x: float = r.randf_range(-300.0, w + 300.0)
			var y: float = r.randf_range(-1300.0, -80.0)
			var s: float = r.randf_range(80.0, 260.0)
			draw_colored_polygon(PackedVector2Array([Vector2(x, y), Vector2(x + s, y + s * 0.3), Vector2(x + s * 0.7, y + s), Vector2(x - s * 0.2, y + s * 0.8)]), Color("#0b0e12") if i % 2 == 0 else Color("#0e1116"))
		# estalactitas
		var x2: float = -300.0
		while x2 < w + 300.0:
			var h: float = r.randf_range(80.0, 260.0)
			draw_colored_polygon(PackedVector2Array([Vector2(x2, -1400), Vector2(x2 + 50, -1400), Vector2(x2 + 24, -1400 + h + 300)]), Color("#090b0f"))
			x2 += r.randf_range(70.0, 160.0)
		# cascada
		for i in 16:
			var cx: float = 160.0 + i * 9.0
			var off: float = fmod(_t * 520.0 + i * 47.0, 120.0)
			var y3: float = -1200.0 + off
			while y3 < -40.0:
				draw_line(Vector2(cx, y3), Vector2(cx + 1.0, y3 + 50.0), Color(0.55, 0.65, 0.78, 0.18), 2.0)
				y3 += 120.0
		draw_rect(Rect2(60, -30, 420, 30), Color(0.2, 0.28, 0.36, 0.35))
		# camilla de 1940 y bandeja de instrumental (bajo la lámpara)
		var tx: float = 1100.0
		draw_rect(Rect2(tx - 140, -64, 280, 14), Color("#3a3f46"))
		draw_rect(Rect2(tx - 140, -70, 280, 8), Color("#9aa3ad"))
		draw_rect(Rect2(tx - 128, -50, 10, 50), Color("#2a2e34"))
		draw_rect(Rect2(tx + 118, -50, 10, 50), Color("#2a2e34"))
		draw_rect(Rect2(tx + 220, -110, 110, 8), Color("#8f979f"))
		draw_rect(Rect2(tx + 270, -102, 8, 102), Color("#2a2e34"))
		for i in 5:
			draw_line(Vector2(tx + 230 + i * 18.0, -114), Vector2(tx + 240 + i * 18.0, -126), Color("#c9d2da"), 2.0)
		# murciélagos
		for i in 9:
			var bx: float = 900.0 + sin(_t * 0.6 + i * 1.3) * 520.0 + i * 30.0
			var by: float = -900.0 + cos(_t * 0.9 + i * 2.1) * 140.0
			var flap: float = sin(_t * 14.0 + i) * 8.0
			draw_polyline(PackedVector2Array([Vector2(bx - 18, by - flap), Vector2(bx - 6, by), Vector2(bx, by - 4), Vector2(bx + 6, by), Vector2(bx + 18, by - flap)]), Color("#020305"), 3.0)


class BatSwarm:
	extends Node2D
	## Bandada de murciélagos que cruza la bóveda de la cueva: cada uno con su
	## aleteo, altura, velocidad y tamaño. Se elimina sola al terminar.
	const COUNT := 70
	const SPAN := 1500.0
	var _bats: Array = []
	var _t: float = 0.0

	func _ready() -> void:
		z_index = 6
		var r := RandomNumberGenerator.new()
		r.seed = 1939
		for i in COUNT:
			_bats.append({
				"x": -SPAN - r.randf_range(0.0, 1400.0),
				"y": r.randf_range(-420.0, 220.0),
				"v": r.randf_range(620.0, 1050.0),
				"s": r.randf_range(0.55, 1.35),
				"ph": r.randf_range(0.0, TAU),
				"f": r.randf_range(13.0, 19.0),
				"wob": r.randf_range(20.0, 70.0),
			})

	func _process(delta: float) -> void:
		_t += delta
		var alive: bool = false
		for b in _bats:
			b["x"] = float(b["x"]) + float(b["v"]) * delta
			if float(b["x"]) < SPAN + 200.0:
				alive = true
		if not alive:
			queue_free()
		queue_redraw()

	func _draw() -> void:
		for b in _bats:
			var x: float = float(b["x"])
			if x < -SPAN - 100.0 or x > SPAN + 100.0:
				continue
			var s: float = float(b["s"])
			var y: float = float(b["y"]) + sin(_t * 2.3 + float(b["ph"])) * float(b["wob"])
			var flap: float = sin(_t * float(b["f"]) + float(b["ph"]))
			_bat(Vector2(x, y), s, flap)

	func _bat(c: Vector2, s: float, flap: float) -> void:
		# alas con dedos y membrana festoneada; flap -1 (abajo) .. 1 (arriba)
		var col := Color(0.01, 0.012, 0.02, 0.95)
		var lift: float = -flap * 16.0 * s
		var span: float = 40.0 * s * (0.75 + 0.25 * absf(flap))
		for side in [-1.0, 1.0]:
			var tip: Vector2 = c + Vector2(side * span, lift)
			var mid: Vector2 = c + Vector2(side * span * 0.55, lift * 0.7 - 6.0 * s)
			var wing := PackedVector2Array([
				c + Vector2(side * 3.0 * s, -3.0 * s), mid, tip,
				c + Vector2(side * span * 0.78, lift * 0.6 + 6.0 * s),
				c + Vector2(side * span * 0.5, lift * 0.4 + 3.0 * s),
				c + Vector2(side * span * 0.25, lift * 0.2 + 7.0 * s),
				c + Vector2(side * 3.0 * s, 4.0 * s)])
			draw_colored_polygon(wing, col)
			# luz de contorno acero en el borde de ataque del ala
			draw_polyline(PackedVector2Array([wing[0], wing[1], wing[2]]), Color(0.56, 0.7, 0.77, 0.45), 1.2, true)
		draw_circle(c, 5.5 * s, col)
		# orejas
		draw_colored_polygon(PackedVector2Array([c + Vector2(-4, -3) * s, c + Vector2(-3, -10) * s, c + Vector2(-1, -4) * s]), col)
		draw_colored_polygon(PackedVector2Array([c + Vector2(4, -3) * s, c + Vector2(3, -10) * s, c + Vector2(1, -4) * s]), col)


class WoundOverlay:
	extends Control
	## Viñeta roja de pérdida de sangre, latido y medidores de sangre y de
	## exposición a los focos del GCPD.
	var blood: float = 1.0
	var exposure: float = 0.0
	var _pulse: float = 0.0
	var _tex: GradientTexture2D

	func _ready() -> void:
		var g := Gradient.new()
		g.set_color(0, Color(0.55, 0.0, 0.02, 0.0))
		g.add_point(0.62, Color(0.55, 0.0, 0.02, 0.0))
		g.add_point(0.86, Color(0.5, 0.0, 0.02, 0.55))
		g.set_color(g.get_point_count() - 1, Color(0.45, 0.0, 0.02, 1.0))
		_tex = GradientTexture2D.new()
		_tex.gradient = g
		_tex.fill = GradientTexture2D.FILL_RADIAL
		_tex.fill_from = Vector2(0.5, 0.5)
		_tex.fill_to = Vector2(1.0, 0.5)
		_tex.width = 256
		_tex.height = 256

	func pulse() -> void:
		_pulse = 1.0

	func _process(delta: float) -> void:
		_pulse = maxf(0.0, _pulse - delta * 2.6)
		queue_redraw()

	func _draw() -> void:
		var s: Vector2 = size
		# con la sangre llena la viñeta apenas se insinúa; se cierra al desangrarse
		var a: float = clampf(0.1 + (1.0 - blood) * 0.78 + _pulse * (0.1 + (1.0 - blood) * 0.12), 0.0, 0.95)
		draw_texture_rect(_tex, Rect2(Vector2.ZERO, s), false, Color(1, 1, 1, a))
		if exposure > 0.01:
			draw_rect(Rect2(Vector2.ZERO, s), Color(0.6, 0.75, 1.0, exposure * 0.12))
		var font: Font = UIKit.mono_font()
		var c := Vector2(s.x * 0.5, 54)
		# sangre
		draw_string(font, c + Vector2(-300, 0), "SANGRE", HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Color(0.86, 0.15, 0.15, 0.9))
		draw_rect(Rect2(c + Vector2(-220, -12), Vector2(200, 10)), Color(0.1, 0.05, 0.05, 0.8))
		draw_rect(Rect2(c + Vector2(-220, -12), Vector2(200 * blood, 10)), Color("#DC2626"))
		# exposición
		draw_string(font, c + Vector2(20, 0), "GCPD", HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Color(0.36, 0.56, 0.84, 0.9))
		draw_rect(Rect2(c + Vector2(76, -12), Vector2(200, 10)), Color(0.05, 0.07, 0.12, 0.8))
		draw_rect(Rect2(c + Vector2(76, -12), Vector2(200 * exposure, 10)), Color("#5b8fd6") if exposure < 0.7 else Color(0.9, 0.95, 1.0))


class SurgeryUI:
	extends Control
	## Minijuego médico de la Batcueva.
	##   1. Extracción: mantén las pinzas de Alfred sobre el proyectil mientras
	##      el pulso de Bruce tiembla (izquierda/derecha).
	##   2. Sutura: 18 puntos. Pulsa cuando la aguja pase por la marca dorada.
	signal extracted
	signal flinch
	signal finished

	const STITCHES := 18
	const ALFRED_LINES := {
		0: "Las pinzas, señor. Usted ponga el pulso; yo pongo los cuarenta años de práctica.",
		1: "Calibre .38. Un revólver de callejón. Ahora, la aguja: no se mueva.",
		6: "Seis. Fui médico de campaña antes que mayordomo. Ninguno de los dos oficios incluía esto.",
		12: "Doce. Está sangrando sobre una camilla de 1940. El mobiliario de esta cueva tiene más historia que usted.",
		16: "Dos más. Piense en algo agradable. La junta directiva, por ejemplo.",
	}

	var phase: int = 0     # 0 extracción · 1 sutura · 2 terminado
	var extract_k: float = 0.0
	var tool_x: float = 0.5
	var target_x: float = 0.5
	var stitches: int = 0
	var needle: float = 0.0
	var needle_dir: float = 1.0
	var zone_c: float = 0.5
	var zone_w: float = 0.16
	var misses: int = 0
	var line_text: String = ""
	var line_t: float = 0.0
	var _t: float = 0.0
	var _shake: float = 0.0
	var _miss_flash: float = 0.0
	var _cool: float = 0.0
	var _rng := RandomNumberGenerator.new()

	func _ready() -> void:
		mouse_filter = Control.MOUSE_FILTER_STOP
		_rng.seed = 1803
		_say(String(ALFRED_LINES[0]))

	func _say(t: String) -> void:
		line_text = t
		line_t = 5.5

	## Teclas que dan un punto. Se leen en _input (el instante real de la
	## pulsación) y no en _process: con un bajón de FPS la aguja ya habría
	## avanzado y el acierto se perdía aunque estuviera sobre la marca dorada.
	const STITCH_ACTIONS := ["interact", "jump", "attack_light", "ui_accept"]
	var _hist: Array = []     # [tiempo, aguja] de los últimos ~0,15 s
	var _hit_flash: float = 0.0

	func _input(event: InputEvent) -> void:
		if phase != 1 or _cool > 0.0 or event.is_echo():
			return
		for a in STITCH_ACTIONS:
			if event.is_action_pressed(a):
				get_viewport().set_input_as_handled()
				_try_stitch()
				return

	func _on_zone(n: float) -> bool:
		# margen: la aguja dibujada tiene grosor y la imagen va un fotograma por detrás
		return absf(n - zone_c) <= zone_w * 0.5 + 0.018

	func _try_stitch() -> void:
		_cool = 0.12
		var hit: bool = _on_zone(needle)
		if not hit:
			for h in _hist:
				if _t - float(h[0]) <= 0.15 and _on_zone(float(h[1])):
					hit = true
					break
		if hit:
			stitches += 1
			_hit_flash = 1.0
			_hist.clear()
			AudioManager.play("stitch", Vector2.INF, -4.0, 0.1)
			zone_c = _rng.randf_range(0.18, 0.82)
			# la nueva marca nunca aparece justo debajo de la aguja
			if absf(zone_c - needle) < 0.15:
				zone_c = clampf(zone_c + (0.3 if zone_c < 0.5 else -0.3), 0.18, 0.82)
			zone_w = maxf(0.1, 0.17 - stitches * 0.004)
			if ALFRED_LINES.has(stitches):
				_say(String(ALFRED_LINES[stitches]))
			if stitches >= STITCHES:
				phase = 2
				AudioManager.play("scan_done", Vector2.INF, -8.0)
				_say("Dieciocho. Listo, señor. Puede volver a respirar.")
				finished.emit()
		else:
			misses += 1
			_shake = 1.0
			_miss_flash = 1.0
			AudioManager.play("hit_light", Vector2.INF, -10.0)
			flinch.emit()
			if misses % 3 == 1:
				_say("Quieto, señor. Si se mueve, le coso la camisa al hombro.")

	func _process(delta: float) -> void:
		_t += delta
		# un bajón de FPS no debe teletransportar la aguja ni las pinzas
		var dt: float = minf(delta, 1.0 / 30.0)
		line_t = maxf(0.0, line_t - delta)
		_shake = maxf(0.0, _shake - delta * 3.0)
		_miss_flash = maxf(0.0, _miss_flash - delta * 2.5)
		_hit_flash = maxf(0.0, _hit_flash - delta * 3.0)
		_cool = maxf(0.0, _cool - delta)
		match phase:
			0:
				# el temblor de Bruce desplaza el proyectil; las pinzas lo siguen
				target_x = 0.5 + sin(_t * 1.3) * 0.22 + sin(_t * 3.1 + 1.0) * 0.1
				var dir: float = Input.get_axis("move_left", "move_right")
				tool_x = clampf(tool_x + dir * dt * 0.75, 0.05, 0.95)
				var on: bool = absf(tool_x - target_x) < 0.08
				extract_k = clampf(extract_k + dt * (0.3 if on else -0.1), 0.0, 1.0)
				if not on and _rng.randf() < dt * 0.8:
					_shake = 0.6
				if extract_k >= 1.0:
					phase = 1
					AudioManager.play("block", Vector2.INF, -6.0)
					extracted.emit()
					_say(String(ALFRED_LINES[1]))
			1:
				_hist.append([_t, needle])
				while _hist.size() > 0 and _t - float(_hist[0][0]) > 0.15:
					_hist.pop_front()
				var spd: float = 0.62 + stitches * 0.028
				needle += needle_dir * spd * dt
				if needle > 1.0 or needle < 0.0:
					needle = clampf(needle, 0.0, 1.0)
					needle_dir = -needle_dir
		queue_redraw()

	func _draw() -> void:
		var s: Vector2 = size
		var gold := Color("#C9A24B")
		var steel := Color("#8FB3C4")
		var font: Font = UIKit.mono_font()
		var tf: Font = UIKit.title_font()
		# panel del primer plano quirúrgico
		var pr := Rect2(Vector2(s.x * 0.5 - 420, 120), Vector2(840, 560))
		draw_rect(Rect2(Vector2.ZERO, s), Color(0, 0, 0, 0.35))
		draw_rect(pr, Color("#020305"))
		draw_rect(pr, gold.darkened(0.3), false, 2.0)
		draw_string(tf, pr.position + Vector2(24, 44), "MESA MÉDICA · LA BATCUEVA", HORIZONTAL_ALIGNMENT_LEFT, -1, 26, gold)
		draw_string(font, pr.position + Vector2(24, 70), "HERIDA DE BALA · HOMBRO IZQUIERDO · CALIBRE .38", HORIZONTAL_ALIGNMENT_LEFT, -1, 14, steel)
		# hombro en primer plano
		var sh := pr.position + Vector2(420, 300) + Vector2(sin(_t * 40.0) * 4.0 * _shake, 0)
		draw_circle(sh, 150.0, Color("#b48468"))
		draw_circle(sh + Vector2(-28, -22), 112.0, Color("#c09478"))
		draw_circle(sh + Vector2(0, 10), 46.0, Color(0.45, 0.06, 0.06, 0.55))
		draw_circle(sh + Vector2(0, 10), 16.0, Color("#2a0505"))
		# incisión y puntos de sutura
		var a := sh + Vector2(-95, 10)
		var b := sh + Vector2(95, 10)
		draw_line(a, b, Color(0.35, 0.04, 0.05, 0.9), 3.0)
		for i in stitches:
			var k: float = (float(i) + 0.5) / float(STITCHES)
			var p: Vector2 = a.lerp(b, k)
			draw_line(p + Vector2(-4, -12), p + Vector2(4, 12), Color("#1a1a22"), 2.5)
		if phase == 0:
			# proyectil y pinzas
			var bul := sh + Vector2((target_x - 0.5) * 220.0, 10)
			draw_circle(bul, 7.0, Color("#8a7a5a"))
			var tip := sh + Vector2((tool_x - 0.5) * 220.0, 10 - 120.0 * (1.0 - extract_k * 0.85))
			draw_line(tip + Vector2(-10, -180), tip + Vector2(-2, 0), Color("#c9d2da"), 4.0)
			draw_line(tip + Vector2(10, -180), tip + Vector2(2, 0), Color("#c9d2da"), 4.0)
			var bar := Rect2(pr.position + Vector2(120, 500), Vector2(600, 16))
			draw_rect(bar, Color(0.1, 0.1, 0.12))
			draw_rect(Rect2(bar.position, Vector2(bar.size.x * extract_k, 16)), gold)
			draw_string(font, bar.position + Vector2(0, -10), "EXTRACCIÓN DEL PROYECTIL · %s/%s mantén las pinzas sobre la bala" % [InputSetup.label_for("move_left"), InputSetup.label_for("move_right")], HORIZONTAL_ALIGNMENT_LEFT, -1, 15, steel)
		elif phase >= 1:
			var bar2 := Rect2(pr.position + Vector2(120, 500), Vector2(600, 22))
			draw_rect(bar2, Color(0.1, 0.1, 0.12))
			draw_rect(Rect2(bar2.position + Vector2(bar2.size.x * (zone_c - zone_w * 0.5), 0), Vector2(bar2.size.x * zone_w, 22)), Color(gold.r, gold.g, gold.b, 0.75))
			if _hit_flash > 0.0:
				draw_rect(bar2.grow(4.0 + 6.0 * (1.0 - _hit_flash)), Color(gold.r, gold.g, gold.b, 0.6 * _hit_flash), false, 2.0)
			var nx: float = bar2.position.x + bar2.size.x * needle
			draw_line(Vector2(nx, bar2.position.y - 8), Vector2(nx, bar2.end.y + 8), Color(0.9, 0.95, 1.0), 3.0)
			draw_string(font, bar2.position + Vector2(0, -12), "SUTURA · %s cuando la aguja cruce la marca dorada" % InputSetup.label_for("interact"), HORIZONTAL_ALIGNMENT_LEFT, -1, 15, steel)
			draw_string(tf, pr.position + Vector2(560, 44), "PUNTOS %d/%d" % [stitches, STITCHES], HORIZONTAL_ALIGNMENT_LEFT, -1, 26, gold)
		if _miss_flash > 0.0:
			draw_rect(pr, Color(0.86, 0.15, 0.15, 0.18 * _miss_flash))
		# Alfred habla durante la operación
		if line_t > 0.0 and line_text != "":
			var al: float = clampf(line_t / 0.4, 0.0, 1.0)
			var lr := Rect2(Vector2(s.x * 0.5 - 520, pr.end.y + 24), Vector2(1040, 92))
			draw_rect(lr, Color(0.008, 0.012, 0.02, 0.9 * al))
			draw_rect(lr, Color(gold.r, gold.g, gold.b, 0.6 * al), false, 1.5)
			draw_string(UIKit.bold_font(), lr.position + Vector2(20, 30), "ALFRED PENNYWORTH", HORIZONTAL_ALIGNMENT_LEFT, -1, 17, Color(gold.r, gold.g, gold.b, al))
			draw_multiline_string(UIKit.body_font(), lr.position + Vector2(20, 58), line_text, HORIZONTAL_ALIGNMENT_LEFT, 1000, 19, 2, Color(0.88, 0.9, 0.92, al))
