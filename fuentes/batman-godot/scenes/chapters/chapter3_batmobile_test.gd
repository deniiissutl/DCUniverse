extends ChapterLevel
## CAPÍTULO 3 · ACTO 3C — PRUEBA DEL BATMÓVIL MILITAR (23:40 HRS).
## Lucius Fox presenta el chasis MV-T: blindaje pesado capaz de soportar
## calibre .50, blindaje reactivo y propulsor. Batman lo conduce por los túneles
## abandonados del metro de Gotham hacia la salida de los muelles:
##   · escombros (salto hidráulico o embestida con propulsor),
##   · vigas bajas (no saltar debajo),
##   · desprendimientos del techo (blindaje reactivo),
##   · prueba de fuego de calibre .50 (blindaje reactivo en cada ráfaga),
##   · vagones abandonados (solo el propulsor los atraviesa),
##   · tramos de vía hundidos (rampa + propulsor para saltarlos).
## Final: Batman aparca en las sombras frente al puerto, listo para el
## tráfico de armas de Oswald Cobblepot (Capítulo 4).

const GOLD := Color("#C9A24B")
const STEEL := Color("#8FB3C4")
const RED := Color("#DC2626")
const TRACK_END := 43400.0
const EXIT_X := 43000.0
const PARK_X := 44050.0

var car: Batmobile
var car_hud: CarHUD
var tunnel_segments: Array = []
var obstacles: Array = []
var gaps: Array = []           # [x0, x1]
var ramps: Array = []          # [x0, x1, h]  (sube de 0 a -h)
var checkpoints: Array = [600.0, 11000.0, 22000.0, 33000.0]
var _cp: float = 600.0
var _section: int = 0
var _failing: bool = false
var _done: bool = false
var _rain_on: bool = false
var _said: Dictionary = {}
var _engine: AudioStreamPlayer
var hangar: Hangar
var harbor: Harbor


func _ready() -> void:
	area_name = "TÚNELES ABANDONADOS DE GOTHAM · PRUEBA DEL BATMÓVIL"
	setup_base(-400.0, PARK_X + 900.0, Color(0.48, 0.52, 0.6))
	_build_track()
	build_player("batman", Vector2(-200, 0))
	player.visible = false
	player.process_mode = Node.PROCESS_MODE_DISABLED
	car = Batmobile.new()
	car.level = self
	car.position = Vector2(-120, 0)
	world.add_child(car)
	camera.target = car
	camera.look_ahead = 520.0
	camera.y_offset = -230.0
	camera.limit_top = -1100
	camera.snap_to_target()
	build_ui()
	hud.vehicle_mode = true
	car_hud = CarHUD.new()
	car_hud.car = car
	car_hud.level = self
	add_ui(car_hud)
	GameState.max_health = 100
	GameState.health = 100
	AudioManager.set_rain(false)
	AudioManager.set_music_state("tension")
	_engine = AudioManager.make_loop("engine")
	_engine.play()
	_play_intro()


# =================================================================== pista

func _build_track() -> void:
	hangar = Hangar.new()
	hangar.position = Vector2(-400, 0)
	world.add_child(hangar)
	# huecos de vía hundida (con rampa delante) y túnel por segmentos
	for gx in [16500.0, 20600.0, 30800.0, 39000.0]:
		_gap(gx, 540.0)
	var x: float = 400.0
	while x < EXIT_X:
		var s := TunnelSegment.new()
		s.position = Vector2(x, 0)
		s.level = self
		s.seed_ = int(x)
		world.add_child(s)
		tunnel_segments.append(s)
		x += 1000.0
	for lx in range(700, int(EXIT_X), 700):
		var l := TunnelLamp.new()
		l.position = Vector2(float(lx), -650)
		l.broken = (lx / 700) % 5 == 3
		world.add_child(l)
	harbor = Harbor.new()
	harbor.position = Vector2(EXIT_X, 0)
	world.add_child(harbor)
	# TRAMO 1 · escombros y vigas (aprender salto, propulsor y vigas bajas)
	for ox in [1800.0, 3200.0, 5600.0, 7600.0, 9400.0]:
		_obs(Rubble, ox)
	for ox in [4300.0, 6800.0, 10200.0]:
		_obs(Beam, ox)
	# TRAMO 2 · desprendimientos y vía hundida
	for ox in [12300.0, 13400.0, 15000.0, 18000.0, 18700.0]:
		_obs(Debris, ox)
	for ox in [14200.0, 19500.0]:
		_obs(Rubble, ox)
	# TRAMO 3 · prueba de fuego del calibre .50 y vagones
	for ox in [23500.0, 24700.0, 26200.0, 28800.0]:
		_obs(Turret, ox)
	_obs(Beam, 25500.0)
	_obs(Rubble, 29600.0)
	for ox in [27500.0, 32000.0]:
		_obs(Barricade, ox)
	# TRAMO 4 · todo a la vez hasta la salida de los muelles
	for ox in [34200.0, 37900.0, 41200.0]:
		_obs(Debris, ox)
	_obs(Rubble, 34900.0)
	for ox in [35800.0, 40200.0]:
		_obs(Turret, ox)
	for ox in [36800.0, 41900.0]:
		_obs(Barricade, ox)


func _gap(x0: float, w: float) -> void:
	gaps.append([x0, x0 + w])
	ramps.append([x0 - 380.0, x0, 130.0])


func _obs(kind: Variant, x: float) -> Node2D:
	var o: Node2D = kind.new()
	o.position = Vector2(x, 0)
	o.set("level", self)
	world.add_child(o)
	obstacles.append(o)
	return o


## Altura del suelo en x (0 = vía; negativo = rampa; INF = hueco).
func floor_y(x: float) -> float:
	for g in gaps:
		if x > float(g[0]) and x < float(g[1]):
			return INF
	for r in ramps:
		if x >= float(r[0]) and x <= float(r[1]):
			return -float(r[2]) * (x - float(r[0])) / (float(r[1]) - float(r[0]))
	return 0.0


# =================================================================== guion

func _play_intro() -> void:
	var C = CinematicManager
	busy = true
	car.control = false
	await C.begin(camera, null, {"black": true})
	var lucius := actor("lucius", Vector2(-420, 0), 1)
	lucius.set_pose("upright")
	var bat := actor("bruce_suit", Vector2(-330, 0), 1)
	bat.visible = false
	await C.camera_cut(Vector2(-120, -260), 1.1)
	C.caption("HANGAR DE VEHÍCULOS · CIENCIAS APLICADAS", "23:40 HRS · Chasis MV-T · Prototipo militar")
	await C.fade_in(2.4)
	hangar.lights_on = true
	C.sfx("hack", -6.0)
	await C.camera_to(Vector2(-60, -200), 1.35, 2.2)
	await C.line("LUCIUS_RADIO", "El MV-T. Chasis de acero balístico y placas cerámicas: aguanta calibre .50 sin despeinarse. El ejército pidió un puente móvil; mis ingenieros se emocionaron un poco.", "neutral")
	await C.line("LUCIUS_RADIO", "Blindaje reactivo: una descarga eléctrica endurece las placas medio segundo justo antes del impacto. Propulsor de poscombustión para saltos cortos. Muy cortos. Intente no comprobar cuánto.", "neutral")
	await C.line("BATMAN_TRAJE", "¿Ruta?", "serio")
	await C.line("LUCIUS_RADIO", "Los túneles de la vieja línea del metro. Llevan veinte años abandonados y salen junto a los muelles. Hay escombros, vigas caídas y tramos de vía hundidos.", "neutral")
	await C.line("LUCIUS_RADIO", "Y he instalado unas torretas de prueba con munición del .50 en la mitad del recorrido. Para calibrar el blindaje. Es un procedimiento estándar.", "sarcastico")
	await C.line("BATMAN_TRAJE", "Estándar.", "neutral")
	await C.line("LUCIUS_RADIO", "En mi departamento, sí. Buena suerte, señor Wayne.", "neutral")
	C.hide_dialogue()
	C.sfx("boost", -4.0)
	C.shake(6.0, 0.6)
	car.rev = 1.0
	await C.wait(0.8)
	await C.end()
	lucius.queue_free()
	bat.queue_free()
	_zoom_out()
	busy = false
	car.control = true
	_section = 1
	MissionManager.set_objective("Prueba del Batmóvil · Tramo 1/4", "Atraviesa los escombros de la vieja línea del metro")
	hud.hint("%s acelerar · %s frenar · %s salto hidráulico · %s propulsor · %s blindaje reactivo" % [
		InputSetup.label_for("move_right"), InputSetup.label_for("move_left"), InputSetup.label_for("jump"),
		InputSetup.label_for("run"), InputSetup.label_for("counter")])


## Cámara algo más abierta para conducir a gran velocidad (tras el zoom de la cinemática).
func _zoom_out() -> void:
	await get_tree().create_timer(0.35).timeout
	var t := create_tween()
	t.tween_property(camera, "zoom", Vector2(0.8, 0.8), 0.8).set_trans(Tween.TRANS_SINE)


func level_process(delta: float) -> void:
	if car == null:
		return
	# sonido del motor según la velocidad
	if _engine != null:
		var k: float = clampf(car.vx / 1600.0, 0.0, 1.2)
		_engine.pitch_scale = 0.55 + k * 0.9 + car.rev * 0.3
		_engine.volume_db = lerpf(_engine.volume_db, -10.0 + k * 6.0 if not _done else -30.0, clampf(delta * 3.0, 0.0, 1.0))
	if busy or _done:
		return
	# la cámara se abre con la velocidad (propulsor a fondo = más pista a la vista)
	if car.control:
		var sp: float = clampf((car.vx - car.CRUISE) / (car.BOOST - car.CRUISE), 0.0, 1.0)
		var z: float = lerpf(camera.zoom.x, 0.8 - sp * 0.07, clampf(delta * 1.8, 0.0, 1.0))
		camera.zoom = Vector2(z, z)
	# puntos de control y tramos
	for i in checkpoints.size():
		if car.position.x > float(checkpoints[i]) and _cp < float(checkpoints[i]):
			_cp = float(checkpoints[i])
			_enter_section(i + 1)
	if car.position.x > EXIT_X - 400.0 and not _rain_on:
		_rain_on = true
		add_rain(260, Color(0.7, 0.78, 0.9, 0.35), 20, 1.0)
		AudioManager.set_rain(true, -8.0)
		lightning = true
	if car.position.x > TRACK_END and not _done:
		_finish()
	if car.position.y > 420.0:
		_fail("EL BATMÓVIL HA CAÍDO A LA VÍA INFERIOR")
	elif GameState.health <= 0:
		_fail("INTEGRIDAD DEL CHASIS CRÍTICA")


func _enter_section(n: int) -> void:
	if n <= _section:
		return
	_section = n
	MissionManager.complete_current()
	match n:
		2:
			MissionManager.set_objective("Prueba del Batmóvil · Tramo 2/4", "Desprendimientos: activa el blindaje reactivo · salta el tramo hundido con el propulsor")
			_say("LUCIUS FOX", "El techo de este tramo está a punto de ceder. Cuando vea polvo caer, blindaje reactivo. Y la vía está hundida más adelante: rampa y propulsor a fondo.")
		3:
			MissionManager.set_objective("Prueba del Batmóvil · Tramo 3/4", "Prueba de fuego del calibre .50 · blindaje reactivo en cada ráfaga")
			_say("LUCIUS FOX", "Torretas del .50 activas. Cuando la retícula se ponga roja, endurezca las placas. Y ese vagón no se aparta: solo el propulsor lo atraviesa.")
		4:
			MissionManager.set_objective("Prueba del Batmóvil · Tramo 4/4", "Llega a la salida de los muelles")
			_say("LUCIUS FOX", "Último tramo. La salida da a los muelles del East End. Todo lo que ha aprendido, a la vez.")


func _say(who: String, text: String) -> void:
	DialogueManager.clear()
	DialogueManager.say(who, text)


## Avisos de radio de Lucius (una vez por clave).
func radio_once(key: String, who: String, text: String) -> void:
	if _said.has(key):
		return
	_said[key] = true
	_say(who, text)


func _fail(why: String) -> void:
	if _failing:
		return
	_failing = true
	busy = true
	car.control = false
	hud.toast_msg(why)
	AudioManager.play("crash", Vector2.INF, -4.0)
	await get_tree().create_timer(0.9).timeout
	await hud.fade_to_black(0.5)
	GameState.health = GameState.max_health
	GameState._emit_stats()
	car.reset_at(_cp)
	for o in obstacles:
		if (o as Node2D).position.x > _cp and o.has_method("reset"):
			o.call("reset")
	camera.snap_to_target()
	hud.fade_from_black(0.6)
	radio_once("fail_%d" % _section, "LUCIUS FOX", "Reinicio la simulación desde el último punto de control. El chasis es caro, señor Wayne; los conductores, más.")
	await get_tree().create_timer(0.5).timeout
	car.control = true
	busy = false
	_failing = false


func _finish() -> void:
	_done = true
	busy = true
	car.control = false
	car.autopilot_to = PARK_X
	MissionManager.complete_current()
	var C = CinematicManager
	await get_tree().create_timer(1.0).timeout
	await C.begin(camera, null)
	camera.zoom = Vector2(0.8, 0.8)
	await C.camera_to(Vector2(PARK_X - 200.0, -380), 0.75, 3.2)
	car.lights = false
	C.sfx("thunder", -8.0)
	await C.wait(0.6)
	await C.camera_to(Vector2(PARK_X + 500.0, -420), 0.9, 2.4)
	C.mark(harbor, "MUELLE 14 · ALMACÉN DE OSWALD COBBLEPOT", RED, 0, Vector2(900, 520))
	await C.wait(1.4)
	C.clear_marks()
	await C.line("LUCIUS_RADIO", "Telemetría completa. Blindaje intacto, propulsor al cuarenta por ciento y un conductor que ha batido el récord del circuito. El único, de hecho.", "neutral")
	await C.line("ALFRED_TEL", "Si ha terminado de jugar con el coche del señor Fox, el GCPD acaba de recibir otro aviso de disparos en el Muelle 14. Nadie ha enviado a ninguna patrulla.", "neutral")
	await C.line("BATMAN_TRAJE", "Cajas de Cobblepot, guardias armados y policías que miran hacia otro lado.", "analiza")
	await C.line("ALFRED_TEL", "Oswald Cobblepot no tolera los retrasos en sus entregas. Usted, señor, va a ser un retraso considerable.", "sarcastico")
	await C.line("BATMAN_TRAJE", "Que Gotham siga creyendo que no existo. Una noche más.", "serio")
	C.hide_dialogue()
	await C.camera_to(Vector2(PARK_X, -240), 1.4, 2.0)
	await C.wait(0.8)
	await C.fade_out(1.6)
	await C.chapter_card("CAPÍTULO 3 COMPLETADO · FORJANDO LA LEYENDA", "SIGUIENTE · CAPÍTULO 4", "Corrupción y aliados · Los muelles de Oswald Cobblepot", 4.0)
	CampaignManager.cover()
	if _engine != null:
		_engine.stop()
		_engine.queue_free()
	await C.end()
	finish_part()


func _exit_tree() -> void:
	if is_instance_valid(_engine):
		_engine.queue_free()


# =================================================================== Batmóvil

class Batmobile:
	extends Node2D
	## Física propia de conducción lateral: aceleración con peso, salto
	## hidráulico, propulsor con energía, blindaje reactivo con recarga,
	## suspensión, inclinación del chasis, ruedas que giran y partículas.
	var level: Node
	var control: bool = false
	var autopilot_to: float = -1.0
	var vx: float = 0.0
	var vy: float = 0.0
	var on_ground: bool = true
	var boosting: bool = false
	var energy: float = 100.0
	var armor_t: float = 0.0
	var armor_cd: float = 0.0
	var invuln: float = 0.0
	var rev: float = 0.0
	var lights: bool = true
	var facing: int = 1
	var _susp: float = 0.0
	var _susp_v: float = 0.0
	var _jump_cd: float = 0.0
	var _wheel_a: float = 0.0
	var _body: Sprite2D
	var _rear: Sprite2D
	var _front: Sprite2D
	var _flame: CPUParticles2D
	var _sparks_t: float = 0.0
	var _head: PointLight2D
	var _boost_light: PointLight2D
	var _armor_fx: float = 0.0
	var _t: float = 0.0
	## 0..1: empuje del motor (llama de postcombustión al acelerar)
	var _thrust: float = 0.0
	var _prev_vx: float = 0.0
	## Margen para saltar justo al salir del borde de un hueco y salto
	## memorizado si se pulsa un instante antes de tocar el suelo.
	var _coyote: float = 0.0
	var _jump_buf: float = 0.0
	const G := 2300.0
	const CRUISE := 760.0
	const BOOST := 1300.0

	func _ready() -> void:
		z_index = 4
		var wt: Texture2D = RigBase.sprite("res://assets/sprites/props/wheel.png")
		_rear = Sprite2D.new()
		_rear.texture = wt
		_rear.scale = Vector2.ONE * 0.46
		_rear.position = Vector2(-200, -64)
		add_child(_rear)
		_front = Sprite2D.new()
		_front.texture = wt
		_front.scale = Vector2.ONE * 0.4
		_front.position = Vector2(200, -56)
		add_child(_front)
		_body = Sprite2D.new()
		_body.texture = RigBase.sprite("res://assets/sprites/props/batmobile.png")
		_body.offset = Vector2(0, -200)
		_body.scale = Vector2(0.5, 0.5)
		add_child(_body)
		_flame = CPUParticles2D.new()
		_flame.position = Vector2(-330, -84)
		_flame.amount = 70
		_flame.lifetime = 0.35
		_flame.direction = Vector2(-1, 0)
		_flame.spread = 8.0
		_flame.initial_velocity_min = 600.0
		_flame.initial_velocity_max = 900.0
		_flame.gravity = Vector2.ZERO
		_flame.scale_amount_min = 6.0
		_flame.scale_amount_max = 12.0
		var ramp := Gradient.new()
		ramp.set_color(0, Color(0.7, 0.9, 1.0, 1.0))
		ramp.add_point(0.3, Color(1.0, 0.6, 0.2, 0.9))
		ramp.set_color(1, Color(0.3, 0.2, 0.2, 0.0))
		_flame.color_ramp = ramp
		_flame.emitting = false
		_flame.local_coords = false
		add_child(_flame)
		_head = PointLight2D.new()
		_head.texture = FX.radial_texture()
		_head.texture_scale = 5.0
		_head.color = Color(1.0, 0.92, 0.75)
		_head.energy = 1.3
		_head.position = Vector2(560, -80)
		add_child(_head)
		_boost_light = PointLight2D.new()
		_boost_light.texture = FX.radial_texture()
		_boost_light.texture_scale = 3.0
		_boost_light.color = Color(1.0, 0.6, 0.3)
		_boost_light.energy = 0.0
		_boost_light.position = Vector2(-372, -84)
		add_child(_boost_light)
		for c in [_rear, _front, _body, _flame]:
			(c as CanvasItem).show_behind_parent = true

	func reset_at(x: float) -> void:
		position = Vector2(x, 0)
		vx = 0.0
		vy = 0.0
		on_ground = true
		energy = 100.0
		armor_t = 0.0
		armor_cd = 0.0
		invuln = 1.0
		rotation = 0.0

	func hit_rect() -> Rect2:
		return Rect2(position.x - 290.0, position.y - 165.0, 600.0, 160.0)

	## Bajos del chasis entre las ruedas (escombros: hay que pasar por encima).
	func under_rect() -> Rect2:
		return Rect2(position.x - 200.0, position.y - 70.0, 400.0, 65.0)

	func armored() -> bool:
		return armor_t > 0.0

	func damage(amount: int, at: Vector2) -> void:
		if invuln > 0.0:
			return
		if armored():
			FX.sparks(get_parent(), at)
			FX.flash(get_parent(), at, 1.2, Color(0.5, 0.85, 1.0))
			AudioManager.play("block", at, -2.0)
			GameState.shake(5.0, 0.15)
			_armor_fx = 1.0
			return
		GameState.apply_damage(amount)
		invuln = 0.35
		FX.sparks(get_parent(), at)
		FX.flash(get_parent(), at, 1.4)
		AudioManager.play("crash", at, -2.0)
		GameState.shake(12.0, 0.3)
		GameState.hitstop(0.06, 0.12)

	## Choque frontal que detiene el coche detrás de x.
	func stop_behind(x: float) -> void:
		position.x = x - 560.0
		vx = 0.0
		_susp_v = -300.0

	func _physics_process(delta: float) -> void:
		_t += delta
		invuln = maxf(0.0, invuln - delta)
		armor_cd = maxf(0.0, armor_cd - delta)
		armor_t = maxf(0.0, armor_t - delta)
		_jump_cd = maxf(0.0, _jump_cd - delta)
		_jump_buf = maxf(0.0, _jump_buf - delta)
		rev = maxf(0.0, rev - delta * 1.5)
		_armor_fx = maxf(0.0, _armor_fx - delta * 3.0)
		var lvl = level
		boosting = false
		if autopilot_to > 0.0:
			var d: float = autopilot_to - position.x
			vx = move_toward(vx, clampf(d * 1.6, 0.0, 700.0), 900.0 * delta)
		elif control:
			var thr: float = Input.get_axis("move_left", "move_right")
			var target: float = CRUISE * 0.55 + CRUISE * 0.45 * maxf(thr, 0.0)
			if thr < -0.2:
				target = -380.0   # marcha atrás para coger carrerilla
			if Input.is_action_pressed("run") and energy > 1.0:
				boosting = true
				target = BOOST
				energy = maxf(0.0, energy - 38.0 * delta)
				if Input.is_action_just_pressed("run"):
					AudioManager.play("boost", global_position, -4.0)
					GameState.shake(5.0, 0.2)
			var acc: float = 1500.0 if target > vx else (2600.0 if thr < -0.2 else 700.0)
			if boosting:
				acc = 2600.0
			if on_ground or boosting:
				vx = move_toward(vx, target, acc * delta)
			elif vx > 0.0:
				# en el aire: un poco de control (echar el peso atrás para frenar o
				# adelante para estirar el salto), sin robar el impulso del propulsor
				if thr < -0.2:
					vx = move_toward(vx, CRUISE * 0.45, 240.0 * delta)
				elif thr > 0.2 and vx < CRUISE:
					vx = move_toward(vx, CRUISE, 240.0 * delta)
			if Input.is_action_just_pressed("jump"):
				_jump_buf = 0.16
			if _jump_buf > 0.0 and (on_ground or _coyote > 0.0) and _jump_cd <= 0.0:
				vy = -1150.0
				on_ground = false
				_coyote = 0.0
				_jump_buf = 0.0
				_jump_cd = 0.5
				_susp_v = 400.0
				AudioManager.play("land", global_position, -2.0)
				FX.dust(get_parent(), global_position + Vector2(-200, 0))
				FX.dust(get_parent(), global_position + Vector2(200, 0))
			if Input.is_action_just_pressed("counter") and armor_cd <= 0.0:
				armor_t = 0.7
				armor_cd = 2.2
				_armor_fx = 1.0
				AudioManager.play("armor", global_position, -2.0)
		else:
			vx = move_toward(vx, 0.0, 1200.0 * delta)
		if not boosting:
			energy = minf(100.0, energy + 14.0 * delta)
		# integración vertical con el suelo (rampas y huecos)
		var prev_y: float = position.y
		var fy: float = lvl.floor_y(position.x)
		if on_ground and fy < INF and absf(position.y - fy) < 40.0:
			var ahead: float = lvl.floor_y(position.x + vx * delta)
			position.x += vx * delta
			if ahead < INF:
				vy = (ahead - fy) / maxf(delta, 0.001)
				position.y = ahead
			else:
				on_ground = false
				vy = minf(vy, 0.0)
		else:
			on_ground = false
			position.x += vx * delta
			vy = minf(vy + G * delta, 2200.0)
			position.y += vy * delta
			var fy2: float = lvl.floor_y(position.x)
			if fy2 < INF and position.y >= fy2 and prev_y <= fy2 + 30.0:
				if vy > 300.0:
					var k: float = clampf(vy / 1400.0, 0.3, 1.0)
					# aterriza de morro: chispas bajo el paragolpes delantero
					FX.sparks(get_parent(), global_position + Vector2(260, -8))
					FX.burst(get_parent(), global_position + Vector2(240, -4), Color(1.0, 0.78, 0.4), 12, 520.0, 0.35, 2.5, 1100.0)
					GameState.shake(10.0 * k, 0.2)
					AudioManager.play("land", global_position, -1.0)
					FX.dust(get_parent(), global_position + Vector2(-200, 0))
					FX.dust(get_parent(), global_position + Vector2(200, 0))
					FX.sparks(get_parent(), global_position + Vector2(0, -4))
					_susp_v = vy * 0.5
					# el golpe contra la vía roba algo de velocidad
					vx *= lerpf(0.97, 0.88, k)
				position.y = fy2
				vy = 0.0
				on_ground = true
		_coyote = 0.12 if on_ground else maxf(0.0, _coyote - delta)
		# suspensión con muelle
		_susp_v += (-_susp * 220.0 - _susp_v * 14.0) * delta
		_susp += _susp_v * delta
		_body.position.y = clampf(_susp * 0.06, -10.0, 14.0)
		rotation = lerp_angle(rotation, _target_tilt(), clampf(delta * (7.0 if on_ground else 3.0), 0.0, 1.0))
		# empuje del motor: crece al acelerar o con el propulsor
		var accel: float = (vx - _prev_vx) / maxf(delta, 0.0001)
		_prev_vx = vx
		var want: float = 1.0 if boosting else (clampf(accel / 900.0, 0.0, 0.75) if vx > 60.0 else 0.0)
		_thrust = move_toward(_thrust, want, delta * (6.0 if want > _thrust else 2.5))
		_wheel_a += vx * delta / 62.0
		_rear.rotation = _wheel_a
		_front.rotation = _wheel_a * 1.15
		_flame.emitting = boosting
		_boost_light.energy = lerpf(_boost_light.energy, 2.2 if boosting else 0.0, clampf(delta * 10.0, 0.0, 1.0))
		_head.energy = lerpf(_head.energy, 1.3 if lights else 0.0, clampf(delta * 3.0, 0.0, 1.0))
		# chispas de la carrocería rozando a máxima velocidad
		if boosting and on_ground:
			_sparks_t -= delta
			if _sparks_t <= 0.0:
				_sparks_t = 0.12
				FX.burst(get_parent(), global_position + Vector2(-280, -6), Color(1.0, 0.75, 0.4), 6, 420.0, 0.3, 2.5, 900.0)
		queue_redraw()

	## Ángulo del chasis: sigue la pendiente bajo las ruedas en el suelo, se
	## nivela en la subida del salto e inclina el morro hacia abajo al caer.
	func _target_tilt() -> float:
		if not on_ground:
			return 0.0 if vy < 0.0 else clampf(vy / 6000.0, 0.0, 0.14)
		var lvl = level
		# sobre una rampa: el chasis copia su pendiente (≈ -19°)
		for r in lvl.ramps:
			if position.x >= float(r[0]) - 60.0 and position.x <= float(r[1]) + 40.0:
				return atan2(-float(r[2]), float(r[1]) - float(r[0]))
		var yr: float = lvl.floor_y(position.x - 200.0)
		var yf: float = lvl.floor_y(position.x + 200.0)
		var yc: float = lvl.floor_y(position.x)
		if yr == INF:
			yr = yc
		if yf == INF:
			yf = yc
		if yr == INF or yf == INF:
			return 0.0
		return clampf(atan2(yf - yr, 400.0), deg_to_rad(-24.0), deg_to_rad(24.0))

	func _draw() -> void:
		# llama de postcombustión: cono azul-naranja que se alarga con el empuje
		if _thrust > 0.03:
			var n: Vector2 = Vector2(-330, -84)
			var L: float = (40.0 + 120.0 * _thrust) * (0.85 + 0.15 * sin(_t * 70.0))
			var outer := PackedVector2Array([n + Vector2(0, -14), n + Vector2(-L, 0), n + Vector2(0, 14)])
			var inner := PackedVector2Array([n + Vector2(0, -7), n + Vector2(-L * 0.55, 0), n + Vector2(0, 7)])
			draw_colored_polygon(outer, Color(1.0, 0.55, 0.2, 0.55 * _thrust + 0.2))
			draw_colored_polygon(inner, Color(0.7, 0.88, 1.0, 0.85))
			draw_circle(n, 9.0, Color(1, 0.95, 0.85, 0.9))
		if _armor_fx > 0.01 or armored():
			# placas reactivas cargadas: malla hexagonal azul
			var a: float = maxf(_armor_fx, 0.55 if armored() else 0.0)
			for i in 12:
				var x: float = -280.0 + i * 50.0
				var y: float = -110.0 + 30.0 * sin(i * 1.3 + _t * 8.0)
				var hx := PackedVector2Array()
				for k in 7:
					var ang: float = TAU * k / 6.0
					hx.append(Vector2(x, y) + Vector2(cos(ang), sin(ang)) * 22.0)
				draw_polyline(hx, Color(0.45, 0.85, 1.0, 0.55 * a), 2.0, true)
			draw_arc(Vector2(0, -100), 330.0, PI * 1.05, PI * 1.95, 40, Color(0.45, 0.85, 1.0, 0.6 * a), 4.0, true)


# =================================================================== obstáculos

class Rubble:
	extends Node2D
	## Escombros de hormigón: salto hidráulico por encima o embestida con propulsor.
	var level: Node
	var broken: bool = false
	var w: float = 150.0
	var h: float = 86.0

	func _ready() -> void:
		z_index = 5

	func reset() -> void:
		broken = false
		visible = true

	func _physics_process(_delta: float) -> void:
		if broken:
			return
		var car = level.car
		var r := Rect2(position.x - w * 0.5, -h, w, h)
		if car.under_rect().intersects(r):
			if car.boosting and car.vx > 1100.0:
				broken = true
				visible = false
				FX.burst(get_parent(), position + Vector2(0, -40), Color(0.5, 0.5, 0.52), 26, 700.0, 0.8, 8.0, 1500.0)
				FX.flash(get_parent(), position + Vector2(0, -40), 1.4, Color(1, 0.9, 0.8))
				AudioManager.play("crash", position, -2.0)
				GameState.shake(10.0, 0.2)
				GameState.hitstop(0.05, 0.15)
				car.vx *= 0.9
			else:
				car.damage(14, position + Vector2(-w * 0.5, -50))
				car.stop_behind(position.x - w * 0.5)
				level.radio_once("rubble", "LUCIUS FOX", "Escombros: salto hidráulico por encima… o propulsor y atraviéselos.")

	func _draw() -> void:
		var c := Color("#4a4d52")
		draw_colored_polygon(PackedVector2Array([Vector2(-w * 0.5, 0), Vector2(-w * 0.35, -h * 0.8), Vector2(-w * 0.05, -h), Vector2(w * 0.3, -h * 0.7), Vector2(w * 0.5, 0)]), c)
		draw_colored_polygon(PackedVector2Array([Vector2(-w * 0.2, 0), Vector2(0, -h * 0.55), Vector2(w * 0.25, -h * 0.3), Vector2(w * 0.4, 0)]), c.darkened(0.25))
		draw_line(Vector2(-w * 0.3, -h * 0.6), Vector2(w * 0.45, -h * 0.9), Color("#6b5b3a"), 4.0)
		draw_line(Vector2(-w * 0.35, -h * 0.8), Vector2(-w * 0.05, -h), Color(0.56, 0.7, 0.77, 0.25), 2.0)


class Beam:
	extends Node2D
	## Viga caída del techo: por debajo se pasa rodando; saltando, se choca.
	var level: Node
	const BOTTOM := -270.0

	func _ready() -> void:
		z_index = 6

	func reset() -> void:
		pass

	func _physics_process(_delta: float) -> void:
		var car = level.car
		var r := Rect2(position.x - 60.0, BOTTOM - 420.0, 120.0, 420.0)
		if car.hit_rect().intersects(r) and car.invuln <= 0.0:
			car.damage(12, Vector2(position.x, BOTTOM))
			car.vy = 380.0
			car.vx *= 0.6
			level.radio_once("beam", "LUCIUS FOX", "Las vigas bajas se pasan por debajo, señor Wayne. No por encima.")

	func _draw() -> void:
		draw_rect(Rect2(-60, BOTTOM - 420, 120, 420), Color("#2b2e33"))
		draw_rect(Rect2(-70, BOTTOM - 30, 140, 30), Color("#3a3d42"))
		var x: float = -60.0
		while x < 60.0:
			draw_colored_polygon(PackedVector2Array([Vector2(x, BOTTOM), Vector2(x + 14, BOTTOM), Vector2(x + 28, BOTTOM - 30), Vector2(x + 14, BOTTOM - 30)]), Color("#b8932f"))
			x += 28.0


class Debris:
	extends Node2D
	## Desprendimiento del techo: polvo de aviso, caída y blindaje reactivo.
	var level: Node
	var state: int = 0   # 0 espera · 1 aviso · 2 caída · 3 en el suelo
	var t: float = 0.0
	var y: float = -700.0
	var vy: float = 0.0
	var hit_done: bool = false

	func _ready() -> void:
		z_index = 7

	func reset() -> void:
		state = 0
		t = 0.0
		y = -700.0
		vy = 0.0
		hit_done = false
		visible = true

	func _physics_process(delta: float) -> void:
		var car = level.car
		match state:
			0:
				# cae justo cuando el coche va a pasar por debajo (según su velocidad)
				var eta: float = (position.x - 380.0 - car.position.x) / maxf(car.vx, 250.0)
				if eta > 0.0 and eta < 1.15:
					state = 1
					t = 0.0
					AudioManager.play("debris", position + Vector2(0, -600), -8.0)
					level.radio_once("debris", "LUCIUS FOX", "¡Desprendimiento! Blindaje reactivo… ahora.")
			1:
				t += delta
				if int(t * 20.0) % 3 == 0:
					FX.burst(get_parent(), position + Vector2(randf_range(-80, 80), -690), Color(0.6, 0.6, 0.6, 0.6), 3, 80.0, 0.8, 4.0, 900.0)
				if t > 0.55:
					state = 2
			2:
				vy += 3200.0 * delta
				y += vy * delta
				var r := Rect2(position.x - 110.0, y - 90.0, 220.0, 90.0)
				if not hit_done and car.hit_rect().intersects(r):
					hit_done = true
					car.damage(20, Vector2(position.x, y))
					if not car.armored():
						car.vx *= 0.55
				if y >= 0.0:
					y = 0.0
					state = 3
					t = 0.0
					FX.burst(get_parent(), position + Vector2(0, -20), Color(0.5, 0.5, 0.52), 30, 600.0, 0.9, 8.0, 1400.0)
					FX.dust(get_parent(), position)
					AudioManager.play("crash", position, -6.0)
					GameState.shake(8.0, 0.2)
			3:
				t += delta
				if t > 0.4:
					visible = false
		queue_redraw()

	func _draw() -> void:
		if state == 1:
			draw_rect(Rect2(-110, -12, 220, 6), Color(0.86, 0.15, 0.15, 0.4 + 0.4 * sin(t * 30.0)))
		if state >= 2:
			draw_colored_polygon(PackedVector2Array([Vector2(-110, y), Vector2(-90, y - 90), Vector2(60, y - 100), Vector2(110, y - 30), Vector2(100, y)]), Color("#4a4d52"))
			draw_line(Vector2(-90, y - 90), Vector2(60, y - 100), Color(0.56, 0.7, 0.77, 0.3), 2.0)
		# grieta del techo
		draw_line(Vector2(-120, -705), Vector2(120, -695), Color(0, 0, 0, 0.8), 6.0)


class Turret:
	extends Node2D
	## Torreta de pruebas con munición del calibre .50: retícula de aviso,
	## ráfaga de trazadoras y blindaje reactivo para aguantarla.
	var level: Node
	var state: int = 0   # 0 lista · 1 apuntando · 2 ráfaga · 3 recarga
	var t: float = 0.0
	var _tick: float = 0.0
	var _tracers: Array = []

	func _ready() -> void:
		z_index = 8

	func reset() -> void:
		state = 0
		t = 0.0

	func _physics_process(delta: float) -> void:
		var car = level.car
		var dx: float = car.position.x - position.x
		var in_range: bool = dx > -1000.0 and dx < 700.0
		t += delta
		match state:
			0:
				if in_range:
					state = 1
					t = 0.0
					AudioManager.play("alarm", position + Vector2(0, -640), -10.0)
					level.radio_once("turret", "LUCIUS FOX", "Retícula en rojo: blindaje reactivo justo antes de la ráfaga.")
			1:
				if t > 0.8:
					state = 2
					t = 0.0
			2:
				_tick -= delta
				if _tick <= 0.0:
					_tick = 0.09
					var aim: Vector2 = car.position + Vector2(randf_range(-200, 220), randf_range(-150, -40))
					_tracers.append([aim, 0.08])
					AudioManager.play("gunshot", position + Vector2(0, -640), -10.0, 0.15)
					if car.hit_rect().has_point(aim):
						car.damage(5, aim)
					else:
						FX.sparks(get_parent(), Vector2(aim.x, 0))
				if t > 0.55:
					state = 3
					t = 0.0
			3:
				if t > 1.1:
					state = 0
		for tr in _tracers:
			tr[1] = float(tr[1]) - delta
		_tracers = _tracers.filter(func(x: Array) -> bool: return float(x[1]) > 0.0)
		queue_redraw()

	func _draw() -> void:
		var base := Vector2(0, -660)
		draw_rect(Rect2(-40, -720, 80, 40), Color("#2b2e33"))
		draw_circle(base, 26.0, Color("#3a3d42"))
		var car = level.car
		var to: Vector2 = (car.position + Vector2(0, -100)) - global_position
		var dir: Vector2 = (to - base).normalized()
		draw_line(base, base + dir * 70.0, Color("#1a1c20"), 12.0)
		if state == 1:
			var c: Vector2 = to
			var k: float = 0.5 + 0.5 * sin(t * 40.0)
			draw_arc(c, 90.0 - t * 40.0, 0, TAU, 32, Color(0.86, 0.15, 0.15, 0.6 + 0.4 * k), 4.0, true)
			draw_line(base, c, Color(0.86, 0.15, 0.15, 0.25), 2.0)
		for tr in _tracers:
			var p: Vector2 = (tr[0] as Vector2) - global_position
			draw_line(base + dir * 70.0, p, Color(1.0, 0.85, 0.5, 0.9), 3.0)
			draw_circle(p, 8.0, Color(1.0, 0.9, 0.6, 0.8))


class Barricade:
	extends Node2D
	## Vagón de metro abandonado cruzado en la vía: solo el propulsor lo atraviesa.
	var level: Node
	var broken: bool = false
	const W := 460.0
	const H := 300.0

	func _ready() -> void:
		z_index = 5

	func reset() -> void:
		broken = false
		visible = true

	func _physics_process(_delta: float) -> void:
		if broken:
			return
		var car = level.car
		var r := Rect2(position.x - W * 0.5, -H, W, H)
		if car.hit_rect().intersects(r):
			if car.vx > 1100.0:
				broken = true
				visible = false
				for i in 4:
					FX.burst(get_parent(), position + Vector2(randf_range(-200, 200), -150), Color(0.35, 0.38, 0.42), 20, 900.0, 1.0, 10.0, 1600.0)
				FX.sparks(get_parent(), position + Vector2(-W * 0.5, -80))
				FX.explosion(get_parent(), position + Vector2(-W * 0.3, -120))
				AudioManager.play("crash", position, 0.0)
				GameState.shake(18.0, 0.4)
				GameState.hitstop(0.1, 0.08)
				car.vx *= 0.82
				car.damage(4, position)
			else:
				car.damage(15, position + Vector2(-W * 0.5, -80))
				car.stop_behind(position.x - W * 0.5)
				level.radio_once("barricade", "LUCIUS FOX", "Ese vagón pesa treinta toneladas. Retroceda, propulsor a fondo y atraviéselo.")

	func _draw() -> void:
		draw_rect(Rect2(-W * 0.5, -H, W, H - 30), Color("#3b4a42"))
		draw_rect(Rect2(-W * 0.5, -H, W, 18), Color("#2b3530"))
		for i in 5:
			draw_rect(Rect2(-W * 0.5 + 20 + i * 88, -H + 50, 64, 80), Color("#0c1012"))
		draw_rect(Rect2(-W * 0.5 + 10, -100, W - 20, 12), Color("#7a2020"))
		draw_string(UIKit.mono_font(), Vector2(-W * 0.5 + 20, -120), "LÍNEA 7 · FUERA DE SERVICIO", HORIZONTAL_ALIGNMENT_LEFT, -1, 20, Color(0.8, 0.75, 0.6, 0.6))
		for k in 2:
			draw_circle(Vector2(-W * 0.3 + k * W * 0.6, -18), 20.0, Color("#15171a"))


# =================================================================== decorado

class TunnelSegment:
	extends Node2D
	## 1000 unidades de túnel del metro abandonado: bóveda de ladrillo, azulejos
	## rotos, vías, cables y agua en los huecos de la vía hundida.
	var level: Node
	var seed_: int = 0

	func _ready() -> void:
		z_index = -3

	func _draw() -> void:
		var r := RandomNumberGenerator.new()
		r.seed = seed_
		draw_rect(Rect2(0, -760, 1000, 760), Color("#121417"))
		# bóveda y costillas de hormigón
		draw_rect(Rect2(0, -820, 1000, 80), Color("#0b0c0e"))
		for i in 3:
			var x: float = 160.0 + i * 340.0
			draw_rect(Rect2(x - 26, -760, 52, 760), Color("#1b1d21"))
			draw_rect(Rect2(x - 26, -760, 8, 760), Color(1, 1, 1, 0.03))
		# azulejos
		var y: float = -560.0
		while y < -90.0:
			var x2: float = fmod(y * 0.37, 60.0)
			while x2 < 1000.0:
				if r.randf() < 0.85:
					draw_rect(Rect2(x2 + 2, y + 2, 56, 26), Color("#1e2226").lerp(Color("#2a3a38"), r.randf() * 0.25))
				x2 += 60.0
			y += 30.0
		draw_rect(Rect2(0, -330, 1000, 26), Color("#5a1a1a").darkened(0.4))
		# cables
		for k in 2:
			var pts := PackedVector2Array()
			for i in 11:
				pts.append(Vector2(i * 100.0, -700.0 + k * 22.0 + sin(i * 0.9 + k) * 8.0))
			draw_polyline(pts, Color("#0a0a0b"), 4.0, true)
		# vía y balasto (respetando los huecos)
		for i in 50:
			var xx: float = i * 20.0
			var gx: float = position.x + xx
			if level.floor_y(gx) == INF:
				continue
			var fy: float = level.floor_y(gx)
			draw_rect(Rect2(xx, fy - 4, 18, 8), Color("#2a2420"))
		var last_ok: bool = false
		var seg_start: float = 0.0
		for i in 101:
			var xx: float = i * 10.0
			var ok: bool = level.floor_y(position.x + xx) != INF
			if ok and not last_ok:
				seg_start = xx
			if (not ok or i == 100) and last_ok:
				var x0: float = seg_start
				var x1: float = xx
				var ya: float = level.floor_y(position.x + x0)
				var yb: float = level.floor_y(position.x + x1 - 10.0)
				draw_line(Vector2(x0, (ya if ya != INF else 0.0) - 8), Vector2(x1, (yb if yb != INF else 0.0) - 8), Color("#5a5f66"), 4.0)
				# suelo bajo la vía
				draw_rect(Rect2(x0, 0, x1 - x0, 900), Color("#0b0c0e"))
			last_ok = ok
		# rampas y agua en los huecos
		for rp in level.ramps:
			var a: float = float(rp[0]) - position.x
			var b: float = float(rp[1]) - position.x
			if b < 0.0 or a > 1000.0:
				continue
			draw_colored_polygon(PackedVector2Array([Vector2(a, 0), Vector2(b, -float(rp[2])), Vector2(b, 0)]), Color("#3a3d42"))
			draw_line(Vector2(a, 0), Vector2(b, -float(rp[2])), Color("#b8932f"), 4.0)
		for g in level.gaps:
			var a2: float = float(g[0]) - position.x
			var b2: float = float(g[1]) - position.x
			if b2 < 0.0 or a2 > 1000.0:
				continue
			draw_rect(Rect2(a2, 0, b2 - a2, 900), Color("#040506"))
			draw_rect(Rect2(a2, 300, b2 - a2, 600), Color("#0b1620"))
			draw_line(Vector2(a2, 300), Vector2(b2, 300), Color(0.56, 0.7, 0.77, 0.3), 2.0)
			draw_string(UIKit.mono_font(), Vector2(a2 + 20, -40), "▼ VÍA HUNDIDA", HORIZONTAL_ALIGNMENT_LEFT, -1, 20, Color("#DC2626"))


class TunnelLamp:
	extends Node2D
	var broken: bool = false
	var _l: PointLight2D
	var _t: float = 0.0

	func _ready() -> void:
		z_index = -2
		_l = PointLight2D.new()
		_l.texture = FX.radial_texture()
		_l.texture_scale = 5.0
		_l.color = Color(1.0, 0.8, 0.55)
		_l.energy = 1.0
		_l.position = Vector2(0, 50)
		add_child(_l)
		set_process(broken)

	func _process(delta: float) -> void:
		_t += delta
		_l.energy = 1.0 if fmod(_t, 2.3) > 0.25 or randf() < 0.3 else 0.1

	func _draw() -> void:
		draw_rect(Rect2(-40, 0, 80, 16), Color("#1b1d21"))
		draw_rect(Rect2(-32, 14, 64, 6), Color(1.0, 0.85, 0.6, 0.9))


class Hangar:
	extends Node2D
	## Hangar de vehículos de Ciencias Aplicadas: portón y focos.
	var lights_on: bool = false
	var _k: float = 0.0

	func _ready() -> void:
		z_index = -3
		for x in [100.0, 420.0, 740.0]:
			var l := PointLight2D.new()
			l.texture = FX.radial_texture()
			l.texture_scale = 5.5
			l.color = Color(0.85, 0.92, 1.0)
			l.position = Vector2(x, -600)
			l.energy = 0.0
			l.name = "L%d" % int(x)
			add_child(l)

	func _process(delta: float) -> void:
		_k = move_toward(_k, 1.0 if lights_on else 0.0, delta * 1.2)
		for c in get_children():
			if c is PointLight2D:
				(c as PointLight2D).energy = _k * 1.2
		queue_redraw()

	func _draw() -> void:
		draw_rect(Rect2(-200, -900, 1000, 900), Color("#16181c"))
		draw_rect(Rect2(-200, -14, 1000, 14), Color("#2a2d33"))
		for x in [100.0, 420.0, 740.0]:
			draw_rect(Rect2(x - 70, -640, 140, 12), Color("#1a1d22"))
			draw_rect(Rect2(x - 60, -628, 120, 5), Color(0.9, 0.97, 1.0, _k))
		draw_string(UIKit.mono_font(), Vector2(-120, -760), "HANGAR 2 · CHASIS MV-T · ACCESO RESTRINGIDO", HORIZONTAL_ALIGNMENT_LEFT, -1, 22, Color("#C9A24B"))
		var x2: float = -200.0
		while x2 < 800.0:
			draw_colored_polygon(PackedVector2Array([Vector2(x2, -40), Vector2(x2 + 30, -40), Vector2(x2 + 10, -14), Vector2(x2 - 20, -14)]), Color("#b8932f"))
			x2 += 60.0


class Harbor:
	extends Node2D
	## Salida del túnel a los muelles del East End: lluvia, grúas, contenedores,
	## el carguero y el almacén del Muelle 14 con las luces de Cobblepot.
	var _t: float = 0.0

	func _ready() -> void:
		z_index = -3
		for x in [1700.0, 2300.0]:
			var l := PointLight2D.new()
			l.texture = FX.radial_texture()
			l.texture_scale = 4.0
			l.color = Color(1.0, 0.75, 0.4)
			l.energy = 1.0
			l.position = Vector2(x, -320)
			add_child(l)

	func _process(delta: float) -> void:
		_t += delta
		queue_redraw()

	func _draw() -> void:
		# boca del túnel
		draw_rect(Rect2(0, -820, 120, 820), Color("#0b0c0e"))
		draw_rect(Rect2(120, -1400, 2800, 1400), Color("#0a1220"))
		# mar y reflejos
		draw_rect(Rect2(120, -120, 2800, 106), Color("#06101a"))
		for i in 30:
			var x: float = 140.0 + fmod(i * 97.0 + _t * 20.0, 2700.0)
			draw_line(Vector2(x, -80 + (i % 4) * 14), Vector2(x + 40, -80 + (i % 4) * 14), Color(1.0, 0.75, 0.4, 0.15), 2.0)
		# carguero
		draw_colored_polygon(PackedVector2Array([Vector2(1300, -120), Vector2(2700, -120), Vector2(2600, -320), Vector2(1380, -320)]), Color("#0d1014"))
		draw_rect(Rect2(2300, -520, 220, 200), Color("#0f1216"))
		for i in 6:
			draw_rect(Rect2(1450 + i * 140, -420, 120, 100), [Color("#3a1a1a"), Color("#1a2a3a"), Color("#2a2a1a")][i % 3].darkened(0.3))
		# grúas
		for gx in [800.0, 1150.0]:
			draw_rect(Rect2(gx, -900, 30, 900), Color("#14171c"))
			draw_line(Vector2(gx, -880), Vector2(gx + 520, -880), Color("#14171c"), 18.0)
			draw_line(Vector2(gx + 400, -880), Vector2(gx + 400, -560), Color("#0e1014"), 3.0)
			draw_circle(Vector2(gx + 15, -910), 6.0, Color(0.86, 0.15, 0.15, 0.6 + 0.4 * sin(_t * 3.0)))
		# almacén del Muelle 14
		draw_rect(Rect2(1600, -520, 900, 520), Color("#15181d"))
		draw_colored_polygon(PackedVector2Array([Vector2(1580, -520), Vector2(2050, -640), Vector2(2520, -520)]), Color("#111418"))
		draw_string(UIKit.title_font(), Vector2(1880, -440), "MUELLE 14", HORIZONTAL_ALIGNMENT_LEFT, -1, 44, Color("#C9A24B").darkened(0.35))
		for i in 4:
			draw_rect(Rect2(1660 + i * 210, -300, 140, 200), Color(1.0, 0.75, 0.4, 0.18 + 0.05 * sin(_t * 2.0 + i)))
		# muelle
		draw_rect(Rect2(120, -14, 2800, 14), Color("#2a2620"))
		draw_rect(Rect2(120, -14, 1100, 14), Color("#24272c"))


class CarHUD:
	extends CanvasLayer
	## Telemetría del Batmóvil en el estilo WAYNETECH DARK-OS: velocidad,
	## integridad del chasis, propulsor y estado del blindaje reactivo.
	var car: Batmobile
	var level: Node
	var _c: Control

	func _ready() -> void:
		layer = 12
		_c = Control.new()
		_c.set_anchors_preset(Control.PRESET_FULL_RECT)
		_c.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_c.draw.connect(_draw_hud)
		add_child(_c)

	func _process(_delta: float) -> void:
		_c.queue_redraw()

	func _draw_hud() -> void:
		if car == null or CinematicManager.active:
			return
		var vs: Vector2 = _c.size
		var k: float = vs.y / 1080.0
		var mono: Font = UIKit.mono_font()
		var title_f: Font = UIKit.title_font()
		var o := Vector2(vs.x - 470.0 * k, vs.y - 290.0 * k)
		_c.draw_rect(Rect2(o, Vector2(440, 254) * k), Color(0.008, 0.012, 0.02, 0.82))
		_c.draw_rect(Rect2(o, Vector2(440, 254) * k), Color(0.56, 0.7, 0.77, 0.35), false, 1.0)
		var shield_col: Color = Color("#8FB3C4").lightened(0.3)
		var kmh: int = int(maxf(car.vx, 0.0) * 0.16)
		_c.draw_string(title_f, o + Vector2(24, 78) * k, "%03d" % kmh, HORIZONTAL_ALIGNMENT_LEFT, -1, int(64 * k), Color("#C9A24B"))
		_c.draw_string(mono, o + Vector2(170, 76) * k, "KM/H", HORIZONTAL_ALIGNMENT_LEFT, -1, int(20 * k), Color(0.56, 0.7, 0.77, 0.8))
		_c.draw_string(mono, o + Vector2(24, 26) * k, "MV-T · TELEMETRÍA", HORIZONTAL_ALIGNMENT_LEFT, -1, int(15 * k), Color(0.56, 0.7, 0.77, 0.7))
		var rows := [
			["CHASIS", float(GameState.health) / float(GameState.max_health), Color("#DC2626") if GameState.health < 35 else Color(0.85, 0.9, 0.95)],
			["PROPULSOR", car.energy / 100.0, Color(1.0, 0.6, 0.25) if car.boosting else Color("#C9A24B")],
			["BLINDAJE", 1.0 if car.armored() else 1.0 - car.armor_cd / 2.2, shield_col],
		]
		for i in rows.size():
			var y: float = 110.0 + i * 38.0
			_c.draw_string(mono, o + Vector2(24, y + 14) * k, String(rows[i][0]), HORIZONTAL_ALIGNMENT_LEFT, -1, int(16 * k), Color(0.56, 0.7, 0.77, 0.8))
			_c.draw_rect(Rect2(o + Vector2(150, y) * k, Vector2(260, 16) * k), Color(1, 1, 1, 0.06))
			_c.draw_rect(Rect2(o + Vector2(150, y) * k, Vector2(260 * clampf(float(rows[i][1]), 0.0, 1.0), 16) * k), rows[i][2])
		var st: String = "ACTIVO" if car.armored() else ("LISTO · %s" % InputSetup.label_for("counter") if car.armor_cd <= 0.0 else "RECARGANDO")
		# estado del blindaje bajo su barra, alineado a la derecha (no se solapa)
		_c.draw_string(mono, o + Vector2(150, 236) * k, st, HORIZONTAL_ALIGNMENT_RIGHT, 260.0 * k, int(15 * k), shield_col if car.armor_cd <= 0.0 or car.armored() else Color(0.56, 0.7, 0.77, 0.5))
