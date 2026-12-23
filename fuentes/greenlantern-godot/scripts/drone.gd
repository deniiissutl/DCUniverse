class_name Drone
extends Enemy
## Dron militar de Korugar (aéreo) e interceptor del circuito de vuelo.
## kind = "drone": flota cerca de Hal, rodea y dispara ráfagas de 3.
## kind = "interceptor": nave rápida en formación (persecución, cerco,
## dispersión, concentración) durante el vuelo guiado.

var pattern: String = "persecucion"
var anchor := Vector2.ZERO        # (x relativa a la cámara, altura) de la formación
var phase: float = 0.0
var burst_left: int = 0
var _t: float = 0.0
var _bob: float = 0.0
var _orbit: float = 0.0
var korugar: bool = false         # modelo del ejército de Korugar (`DronKorugar`)
var _incl: float = 0.0
var _vx: float = 0.0
var _px: float = INF
var _punteria: float = 0.4
var _carga: float = 0.0
var _retro: float = 0.0


func _ready() -> void:
	flying = true
	agile = true
	draw_shadow = kind != "interceptor"
	shadow_r = 30.0
	shadow_alpha = 0.25
	var m: float = Game.ai("hp")
	if kind == "interceptor":
		max_hp = 14.0 * m
		points = 120
	else:
		max_hp = 24.0 * m
		points = 150
		_orbit = randf() * TAU
	hp = max_hp
	cd = randf_range(1.0, 2.0)
	_bob = randf() * TAU
	state = "approach"
	sync_pos()


## Acero y carmín, como la tropa de los capítulos 6, 7 y 8. El del simulador sigue igual.
func uniforme_korugar() -> void:
	korugar = kind == "drone"
	if not korugar:
		return
	shadow_r = 40.0
	# repartidos alrededor de Hal y a alturas distintas, para que no se amontonen
	var n: int = 0
	for e: Variant in level.enemies:
		if is_instance_valid(e) and e is Drone and e != self and not (e as Drone).dead:
			n += 1
	_orbit = 0.6 + n * TAU * 0.29
	_bob = n * PI * 0.8


## Boca del cañón en el mundo (x, altura).
func boca() -> Vector2:
	var p: Vector2 = DronKorugar.ROTULA + Vector2.from_angle(_punteria) * DronKorugar.BOCA
	p = DronKorugar.postura(float(facing), _incl) * p * depth_scale()
	return Vector2(wx + p.x, alt - p.y)


## Solo aspecto: inclinación al volar, cañón que sigue a Hal, carga y retroceso.
func _anima(delta: float) -> void:
	if delta <= 0.0:
		return
	_vx = lerpf(_vx, 0.0 if is_inf(_px) else (wx - _px) / delta, minf(1.0, delta * 8.0))
	_px = wx
	_retro = move_toward(_retro, 0.0, delta * 9.0)
	var caida: float = (0.35 + dissolve * 1.6) * -float(facing) if dead else 0.0
	var gol: float = sin(_t * 26.0) * 0.16 if stun > 0.0 else 0.0
	_incl = lerpf(_incl, clampf(_vx / 2600.0, -0.26, 0.26) + gol + caida, minf(1.0, delta * 9.0))
	_carga = move_toward(_carga, 1.0 if state == "windup" and not dead else 0.0, delta * (4.0 if state == "windup" else 7.0))
	if not dead and level != null and level.hal != null:
		var h: Actor = level.hal
		var d := Vector2(absf(h.wx - wx), alt - (h.alt + 100.0) + (h.wz - wz))
		_punteria = lerp_angle(_punteria, clampf(d.angle(), -0.35, 1.25), minf(1.0, delta * 10.0))


func box() -> Array:
	if kind == "interceptor":
		return [wx - 60.0, wx + 60.0, wz, 60.0, alt - 30.0, alt + 30.0]
	return [wx - 40.0, wx + 40.0, wz, 40.0, alt - 30.0, alt + 40.0]


func _process(delta: float) -> void:
	_t += delta
	st_t += delta
	stun = maxf(0.0, stun - delta)
	cd = maxf(0.0, cd - delta)
	flash = maxf(0.0, flash - delta * 5.0)
	if dead:
		dissolve += delta * 2.0
		alt = maxf(0.0, alt - 500.0 * delta)
		wx += vx * delta
		if korugar:
			_anima(delta)
		sync_pos()
		if dissolve > 1.0:
			queue_free()
		return
	if level == null or level.hal == null:
		return
	if kind == "interceptor":
		_interceptor(delta)
	else:
		_drone(delta)
	if korugar:
		_anima(delta)
	sync_pos()


func _drone(delta: float) -> void:
	var hal: Actor = level.hal
	facing = 1 if hal.wx > wx else -1
	if stun > 0.0:
		wx += vx * delta
		vx = move_toward(vx, 0.0, 900.0 * delta)
		alt = maxf(120.0, alt - 60.0 * delta)
		return
	_orbit += delta * (0.5 + Game.ai("flank") * 0.6)
	var tx: float = hal.wx + cos(_orbit) * 330.0
	var tz: float = clampf(hal.wz + sin(_orbit * 1.3) * 80.0, 10.0, DEPTH - 10.0)
	var ta: float = clampf(hal.alt + 170.0 + sin(_t * 2.0 + _bob) * 40.0, 150.0, 620.0)
	var spd: float = 2.2
	if state == "windup":
		spd = 0.6
	wx = lerpf(wx, tx, clampf(delta * spd, 0, 1))
	wz = lerpf(wz, tz, clampf(delta * spd, 0, 1))
	alt = lerpf(alt, ta, clampf(delta * spd, 0, 1))
	match state:
		"approach":
			if cd <= 0.0 and level.request_token(self):
				token = true
				_set_state("windup")
				level.telegraph(self, 0.5 * (0.5 + Game.ai("reaction")))
		"windup":
			if st_t > 0.5 * (0.5 + Game.ai("reaction")):
				burst_left = 3
				_set_state("fire")
		"fire":
			if burst_left > 0 and st_t > 0.12:
				st_t = 0.0
				burst_left -= 1
				var lead: float = Game.ai("aim")
				var h: Hal = hal as Hal
				var target := Vector3(hal.wx + h.vx * 0.3 * lead, hal.wz, hal.alt + 100.0)
				var from := Vector3(wx, wz, alt)
				if korugar:
					from = Vector3(boca().x, wz, boca().y)
					_retro = 1.0
				var tiro: Projectile = level.spawn_projectile(1, from, (target - from).normalized() * 820.0, 5.0, {"radius": 9.0})
				if korugar and tiro != null:
					tiro.tono = Color(1.0, 0.42, 0.34)
				Sfx.play("enemy_shot", -9.0, 0.1, 1.3)
			elif burst_left <= 0:
				_end_attack()
				_set_state("approach")


func _interceptor(delta: float) -> void:
	var cam_x: float = (level.hal as Hal).guided_cam_x
	var hal: Actor = level.hal
	phase += delta
	var x: float = anchor.x
	var a: float = anchor.y
	match pattern:
		"persecucion":
			# entra por detrás, adelanta a Hal y se queda delante
			x = lerpf(-1100.0, anchor.x, clampf(phase / 2.2, 0, 1))
			a = anchor.y + sin(phase * 2.0 + _bob) * 60.0
		"cerco":
			# llegan por arriba y por abajo y cierran sobre la altura de Hal
			x = lerpf(1200.0, anchor.x, clampf(phase / 1.6, 0, 1))
			a = lerpf(anchor.y, hal.alt + 80.0 + (anchor.y - 400.0) * 0.25, clampf((phase - 1.4) / 1.6, 0, 1))
		"dispersion":
			# grupo compacto que se abre en abanico
			x = lerpf(1200.0, anchor.x, clampf(phase / 1.5, 0, 1))
			a = lerpf(420.0, anchor.y, clampf((phase - 1.2) / 1.0, 0, 1))
		"concentracion":
			# entran abiertos y convergen hacia Hal
			x = lerpf(1200.0, anchor.x, clampf(phase / 1.8, 0, 1))
			a = lerpf(anchor.y, hal.alt + 100.0, clampf((phase - 1.0) / 2.0, 0, 1))
	# tras un rato se retiran hacia la izquierda
	if phase > 7.5:
		x -= (phase - 7.5) * 900.0
	if stun > 0.0:
		a -= 80.0 * delta
	wx = cam_x + x
	alt = a
	wz = 130.0
	facing = -1
	if cd <= 0.0 and phase > 1.6 and phase < 7.0 and x > -300.0:
		cd = Game.ai("cooldown") * randf_range(1.2, 2.0)
		var from := Vector3(wx - 40.0, wz, alt)
		var to := Vector3(hal.wx, hal.wz, hal.alt + 100.0)
		var spd: float = 700.0 + 400.0 * Game.ai("aim")
		level.spawn_projectile(1, from, (to - from).normalized() * spd + Vector3(float(level.guided_speed) * 0.85, 0, 0), 7.0, {"radius": 10.0})
		Sfx.play("enemy_shot", -10.0, 0.1, 1.4)
	if phase > 10.0:
		queue_free()


func take_hit(info: Dictionary) -> bool:
	if dead:
		return false
	var dmg: float = float(info.get("dmg", 5.0)) * float(info.get("agile", 1.0))
	hp -= dmg
	flash = 1.0
	stun = float(info.get("stun", 0.3)) * 0.6
	vx = float(info.get("dir", 1)) * float(info.get("knock", 80.0)) * 0.8
	level.burst("spark", wx, wz, alt, Color(0.55, 1.0, 0.65), 0.8)
	if hp <= 0.0:
		dead = true
		_release_token()
		level.burst("boom", wx, wz, alt, Color(1.0, 0.7, 0.3), 0.7)
		Sfx.play("explode", -6.0, 0.1, 1.3)
		level.on_enemy_down(self, false)
	return true


func pulled(by: Actor) -> void:
	vx = (by.wx - wx) * 2.0
	alt = lerpf(alt, by.alt + 80.0, 0.5)
	stun = 0.8


func _draw() -> void:
	super()
	var a: float = clampf(1.0 - dissolve, 0.0, 1.0)
	var f := float(facing)
	var fl: Color = Color(1, 1, 1, flash * a)
	if kind == "interceptor":
		# caza de interceptación: punta de flecha negra y amarilla
		var body := PackedVector2Array([Vector2(-70, 0), Vector2(-20, -18), Vector2(30, -42), Vector2(45, -38), Vector2(30, -8),
			Vector2(55, 0), Vector2(30, 8), Vector2(45, 38), Vector2(30, 42), Vector2(-20, 18)])
		draw_line(Vector2(50, 0), Vector2(85 + randf_range(0, 25), 0), Color(1.0, 0.6, 0.2, a * 0.8), 10.0, true)
		draw_colored_polygon(body, Color(0.1, 0.1, 0.12, a))
		draw_polyline(body + PackedVector2Array([body[0]]), Color(0.95, 0.75, 0.2, a), 3.0, true)
		draw_circle(Vector2(-30, 0), 8.0, Color(1.0, 0.9, 0.4, a))
		if flash > 0.0:
			draw_colored_polygon(body, fl)
		return
	if korugar:
		DronKorugar.combate(self, {"lado": f, "incl": _incl, "punteria": _punteria, "carga": _carga, "retro": _retro,
			"golpe": flash, "luz": 0.0 if dead else (0.45 if stun > 0.0 else 1.0), "alfa": a, "t": _t + _bob})
		return
	# dron: disco con anillo de rotores y ojo amarillo
	var bob: float = sin(_t * 6.0) * 3.0
	draw_set_transform(Vector2(0, bob), 0.0, Vector2.ONE)
	var ring_c := Color(0.95, 0.75, 0.2, 0.35 * a)
	draw_set_transform(Vector2(0, bob - 26), 0.0, Vector2(1.0, 0.25))
	draw_arc(Vector2.ZERO, 50.0, 0, TAU, 32, ring_c, 10.0, true)
	draw_set_transform(Vector2(0, bob), 0.0, Vector2.ONE)
	var hull := PackedVector2Array([Vector2(-42, -12), Vector2(-26, -30), Vector2(26, -30), Vector2(42, -12), Vector2(30, 14), Vector2(-30, 14)])
	draw_colored_polygon(hull, Color(0.1, 0.1, 0.12, a))
	draw_polyline(hull + PackedVector2Array([hull[0]]), Color(0.3, 0.3, 0.34, a), 3.0, true)
	draw_rect(Rect2(-36, -14, 72, 6), Color(0.95, 0.75, 0.2, a))
	var eye: float = 1.0 if state != "windup" else 1.6 + 0.6 * sin(_t * 30.0)
	draw_circle(Vector2(18 * f, 0), 9.0 * eye, Color(1.0, 0.85, 0.2, a))
	draw_circle(Vector2(18 * f, 0), 4.0, Color(1, 1, 1, a))
	draw_line(Vector2(-20, 14), Vector2(-28, 34), Color(0.2, 0.2, 0.24, a), 4.0)
	draw_line(Vector2(20, 14), Vector2(28, 34), Color(0.2, 0.2, 0.24, a), 4.0)
	if flash > 0.0:
		draw_colored_polygon(hull, fl)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
