class_name Coloso
extends Actor
## Coloso de Qward recreado por el simulador (jefe del prototipo).
## Máquina industrial cuadrúpeda asimétrica, unas 3 veces la altura de Hal.
## Mecánica por componentes:
##   · Reactor industrial (lomo trasero): destruirlo reduce su movilidad y
##     anula el pisotón sísmico.
##   · Núcleo de antimateria (pecho): destruirlo desactiva el rayo
##     experimental de barrido.
##   · Chasis: recibe poco daño hasta que caen los dos componentes.
## Adaptación: analiza la construcción que más daño le hace y blinda sus
## placas contra ella; la adaptación consume recursos y abre una rejilla de
## refrigeración vulnerable en el lomo (daño doble) hasta que se sobrecarga.

class Part:
	extends RefCounted
	var boss: Coloso
	var id: String
	var hp: float
	var max_hp: float
	var flash: float = 0.0

	func _init(b: Coloso, i: String, h: float) -> void:
		boss = b
		id = i
		hp = h
		max_hp = h

	func is_target() -> bool:
		if boss.dead:
			return false
		if id == "vent":
			return boss.adapted >= 0
		return hp > 0.0

	func box() -> Array:
		return boss.part_box(id)

	func take_hit(info: Dictionary) -> bool:
		return boss.hit_part(self, info)


var facing: int = -1
var dead: bool = false
var is_big: bool = true
var hull: Part
var reactor: Part
var core: Part
var vent: Part
var state: String = "intro"
var st_t: float = 0.0
var cd: float = 3.0
var walk_ph: float = 0.0
var adapted: int = -1
var adapt_t: float = 0.0
var adapt_clock: float = 0.0
var overload_t: float = 0.0
var flash: float = 0.0
var death_t: float = 0.0
var _t: float = 0.0
var _last: String = ""
# pisotón
var shock_r: float = -1.0
var shock_hit: bool = false
var shock_x: float = 0.0
var shock_z: float = 0.0
# rayo
var beam_z: float = 0.0
var beam_alt: float = 0.0
var beam_hit_t: float = 0.0
# manotazo
var swat_done: bool = false


func _ready() -> void:
	shadow_r = 300.0
	shadow_alpha = 0.5
	var m: float = Game.ai("hp")
	hull = Part.new(self, "hull", 380.0 * m)
	reactor = Part.new(self, "reactor", 210.0 * m)
	core = Part.new(self, "core", 230.0 * m)
	vent = Part.new(self, "vent", 9999.0)
	sync_pos()


func parts() -> Array:
	return [core, reactor, vent, hull]


func components_down() -> int:
	return int(reactor.hp <= 0.0) + int(core.hp <= 0.0)


## Caja de cada pieza en coordenadas de juego.
func part_box(id: String) -> Array:
	var f: float = float(facing)
	match id:
		"core":
			var x: float = wx + f * 150.0
			return [x - 60.0, x + 60.0, wz, 90.0, 230.0, 350.0]
		"reactor":
			var x2: float = wx - f * 200.0
			return [x2 - 75.0, x2 + 75.0, wz, 100.0, 380.0, 520.0]
		"vent":
			return [wx - 70.0, wx + 70.0, wz, 100.0, 470.0, 560.0]
	return [wx - 250.0, wx + 250.0, wz, 110.0, 120.0, 500.0]


func box() -> Array:
	return part_box("hull")


func is_target() -> bool:
	return not dead


# ---------------------------------------------------------------- daño

func hit_part(p: Part, info: Dictionary) -> bool:
	if dead or state == "intro":
		return false
	var dmg: float = float(info.get("dmg", 5.0))
	var c: int = int(info.get("c", -1))
	if adapted >= 0 and c == adapted and p.id != "vent":
		dmg *= 0.25
		level.burst("guard", (float(p.box()[0]) + float(p.box()[1])) * 0.5, wz, (float(p.box()[4]) + float(p.box()[5])) * 0.5, Color(0.8, 0.5, 1.0), 1.0)
		Sfx.play("block", -6.0, 0.05, 0.5)
	level.record_construct_damage(c, dmg)
	p.flash = 1.0
	flash = 0.6
	var center := Vector3((float(p.box()[0]) + float(p.box()[1])) * 0.5, wz, (float(p.box()[4]) + float(p.box()[5])) * 0.5)
	level.burst("spark", center.x, center.y + 60.0, center.z, Color(1.0, 0.7, 0.35) if p.id == "reactor" else Color(0.7, 0.5, 1.0), 1.2)
	match p.id:
		"vent":
			hull.hp -= dmg * 2.0
			level.burst("text", center.x, center.y, center.z + 80.0, Color(0.9, 0.7, 1.0), 0.8, "x2")
		"hull":
			hull.hp -= dmg * (1.0 if components_down() >= 2 else 0.3)
		_:
			if p.hp > 0.0:
				p.hp -= dmg
				if p.hp <= 0.0:
					_component_destroyed(p)
	if hull.hp <= 0.0 and not dead:
		_die()
	return true


func _component_destroyed(p: Part) -> void:
	p.hp = 0.0
	var b: Array = p.box()
	level.burst("boom", (float(b[0]) + float(b[1])) * 0.5, wz + 60.0, (float(b[4]) + float(b[5])) * 0.5, Color(1.0, 0.6, 0.3) if p.id == "reactor" else Color(0.75, 0.45, 1.0), 2.0)
	Sfx.play("explode", 0.0)
	level.shake(22.0)
	level.hitstop(0.12)
	level.on_boss_component(p.id)
	_set_state("stagger")


func _die() -> void:
	dead = true
	_set_state("dying")
	level.on_boss_defeated()
	Sfx.play("explode", 2.0, 0.0, 0.7)


# ---------------------------------------------------------------- IA

func _set_state(s: String) -> void:
	state = s
	st_t = 0.0


func _process(delta: float) -> void:
	_t += delta
	st_t += delta
	flash = maxf(0.0, flash - delta * 4.0)
	for p in parts():
		p.flash = maxf(0.0, p.flash - delta * 5.0)
	if level == null or level.hal == null:
		sync_pos()
		return
	var hal: Hal = level.hal
	_update_shock(delta, hal)
	if state == "dying":
		death_t += delta
		if int(death_t * 6.0) != int((death_t - delta) * 6.0):
			level.burst("boom", wx + randf_range(-250, 250), wz + 60.0, randf_range(120, 500), Color(1.0, 0.7, 0.4), randf_range(0.8, 1.6))
			Sfx.play("explode", -4.0, 0.2)
			level.shake(10.0)
		modulate.a = clampf(2.6 - death_t, 0.0, 1.0)
		sync_pos()
		if death_t > 2.8:
			queue_free()
		return
	_update_adaptation(delta)
	match state:
		"intro":
			if st_t > 2.4:
				_set_state("walk")
		"walk":
			_walk(delta, hal)
			if cd <= 0.0:
				_pick_attack(hal)
		"stagger":
			if st_t > 1.4:
				_set_state("walk")
		"overload":
			if st_t > 2.2:
				_set_state("walk")
		"stomp":
			if st_t > 0.9 and shock_r < 0.0 and not shock_hit:
				shock_r = 40.0
				shock_x = wx + facing * 140.0
				shock_z = wz
				level.shake(18.0)
				Sfx.play("stomp", 0.0)
				level.burst("ring", shock_x, shock_z, 0.0, Color(1.0, 0.6, 0.3), 3.0)
			if st_t > 1.6:
				shock_hit = false
				_end_attack(2.0)
		"beam_charge":
			beam_alt = lerpf(beam_alt, hal.alt + 100.0, clampf(delta * 1.5, 0, 1))
			beam_z = lerpf(beam_z, hal.wz, clampf(delta * 1.2, 0, 1))
			if st_t > 1.15:
				_set_state("beam")
				Sfx.play("beam", 0.0)
				level.shake(6.0)
		"beam":
			beam_alt = lerpf(beam_alt, hal.alt + 100.0, clampf(delta * 0.35, 0, 1))
			beam_hit_t = maxf(0.0, beam_hit_t - delta)
			var hb: Array = hal.box()
			var in_front: bool = (hal.wx - wx) * facing > 0.0
			if in_front and absf(hal.wz - beam_z) < 60.0 and absf((float(hb[4]) + float(hb[5])) * 0.5 - beam_alt) < 70.0 and beam_hit_t <= 0.0:
				beam_hit_t = 0.35
				level.enemy_hits_hal(null, {"dmg": 12.0, "dir": facing})
			if st_t > 1.0:
				_end_attack(2.4)
		"missiles":
			if st_t > 0.5 and int(get_meta("fired", 0)) < 4 and st_t > 0.5 + float(get_meta("fired", 0)) * 0.22:
				var n: int = int(get_meta("fired", 0))
				set_meta("fired", n + 1)
				var from := Vector3(wx - facing * 20.0 + n * 20.0, wz + (n - 1.5) * 30.0, 520.0)
				var pr: Projectile = level.spawn_projectile(1, from, Vector3(facing * 150.0, (n - 1.5) * 40.0, 520.0), 9.0, {"radius": 14.0, "kind": "missile", "homing": 1.6 + Game.diff() * 0.3, "life": 6.0, "hp": 6.0})
				pr.vel = Vector3(facing * 180.0 + randf_range(-60, 60), (n - 1.5) * 50.0, 480.0)
				Sfx.play("whoosh", -6.0, 0.1, 1.5)
			if st_t > 1.8:
				set_meta("fired", 0)
				_end_attack(1.6)
		"swat":
			if st_t > 0.45 and not swat_done:
				swat_done = true
				var x0: float = wx + facing * 120.0
				var r: Array = [x0, x0 + facing * 330.0]
				r.sort()
				level.enemy_attack_box([r[0], r[1], wz, 120.0, 280.0, 700.0], null, {"dmg": 16.0, "dir": facing})
				Sfx.play("hammer", -2.0, 0.05, 0.6)
			if st_t > 1.0:
				_end_attack(1.2)
	sync_pos()
	z_index = clampi(int(wz) + 10, -100, 4000)


func _walk(delta: float, hal: Hal) -> void:
	var dx: float = hal.wx - wx
	var want_f: int = 1 if dx > 0.0 else -1
	if want_f != facing and absf(dx) > 260.0:
		facing = want_f
	var desired: float = hal.wx - facing * 460.0
	var speed: float = 95.0 if reactor.hp > 0.0 else 38.0
	if overload_t > 0.0:
		speed *= 0.3
	var mv: float = clampf(desired - wx, -1.0, 1.0) * speed if absf(desired - wx) > 30.0 else 0.0
	wx = clampf(wx + mv * delta, level.bounds.x + 220.0, level.bounds.y - 220.0)
	wz = move_toward(wz, clampf(hal.wz, 90.0, 170.0), 25.0 * delta)
	if absf(mv) > 1.0:
		walk_ph += delta * speed / 30.0
	cd -= delta


func _pick_attack(hal: Hal) -> void:
	var opts: Array = ["missiles"]
	var dist: float = absf(hal.wx - wx)
	if reactor.hp > 0.0 and hal.alt < 120.0 and dist < 900.0:
		opts += ["stomp", "stomp"]
	if core.hp > 0.0 and (hal.wx - wx) * facing > 0.0:
		opts += ["beam", "beam"]
	if hal.alt > 260.0 and dist < 420.0:
		opts += ["swat", "swat", "swat"]
	if opts.size() > 1:
		opts.erase(_last)
	var a: String = opts[randi() % opts.size()]
	_last = a
	match a:
		"stomp":
			_set_state("stomp")
			level.telegraph_world(wx + facing * 140.0, wz, 0.0, 0.9, Color(1.0, 0.6, 0.3))
			Sfx.play("alarm", -10.0, 0.0, 0.7)
		"beam":
			beam_alt = hal.alt + 100.0
			beam_z = hal.wz
			_set_state("beam_charge")
			Sfx.play("adapt", -6.0, 0.0, 0.6)
		"missiles":
			set_meta("fired", 0)
			_set_state("missiles")
		"swat":
			swat_done = false
			_set_state("swat")
			level.telegraph(self, 0.45)


func _end_attack(rest: float) -> void:
	cd = rest * Game.ai("cooldown") / 1.6
	_set_state("walk")


func _update_shock(delta: float, hal: Hal) -> void:
	if shock_r < 0.0:
		return
	shock_r += 950.0 * delta
	var d: float = Vector2(hal.wx - shock_x, (hal.wz - shock_z) * 2.2).length()
	if not shock_hit and hal.alt < 70.0 and absf(d - shock_r) < 70.0:
		shock_hit = true
		level.enemy_hits_hal(null, {"dmg": 15.0, "dir": 1 if hal.wx > shock_x else -1, "unblockable": true})
	if shock_r > 1300.0:
		shock_r = -1.0


func _update_adaptation(delta: float) -> void:
	if adapted >= 0:
		adapt_t -= delta
		if adapt_t <= 0.0:
			# la adaptación consume sus recursos: sobrecarga y queda aturdido
			adapted = -1
			overload_t = 2.2
			_set_state("overload")
			level.on_boss_overload()
			Sfx.play("explode", -8.0, 0.0, 1.6)
		return
	overload_t = maxf(0.0, overload_t - delta)
	adapt_clock += delta
	if adapt_clock >= Game.ai("adapt") and state == "walk":
		adapt_clock = 0.0
		var c: int = level.top_construct_damage()
		if c >= 0:
			adapted = c
			adapt_t = 12.0
			level.on_boss_adapted(c)
			Sfx.play("adapt", 0.0)


# ---------------------------------------------------------------- dibujo

func W(x: float, a: float) -> Vector2:
	return Vector2(x * facing, -a)


func _draw() -> void:
	super()
	var metal := Color("#2c2f37")
	var metal_hi := Color("#4a4f5c")
	var metal_dk := Color("#17191e")
	var rust := Color("#8a4a22")
	var fl: float = flash
	var lp: float = walk_ph
	# patas del lado lejano (más oscuras)
	_leg(-150.0, lp + PI, metal_dk, 0.75)
	_leg(150.0, lp, metal_dk, 0.75)
	# chasis
	var hull_pts := PackedVector2Array([W(-270, 300), W(-240, 470), W(-90, 520), W(120, 505), W(250, 440), W(280, 330),
		W(200, 230), W(-60, 210), W(-230, 230)])
	draw_colored_polygon(hull_pts, metal.lerp(Color.WHITE, fl * 0.3))
	draw_polyline(hull_pts + PackedVector2Array([hull_pts[0]]), metal_hi, 4.0, true)
	# placas y remaches
	for i in 5:
		var x: float = -200.0 + i * 90.0
		draw_line(W(x, 240), W(x + 20, 495 - absf(i - 2) * 12.0), metal_dk, 5.0, true)
	draw_line(W(-250, 300), W(270, 320), rust, 6.0, true)
	draw_line(W(-230, 420), W(230, 430), Color(metal_hi, 0.6), 3.0, true)
	# placas de adaptación (hexágonos violetas sobre el casco)
	if adapted >= 0:
		var pulse: float = 0.5 + 0.5 * sin(_t * 8.0)
		for i in 7:
			var c: Vector2 = W(-180.0 + i * 62.0, 360.0 + (i % 2) * 40.0)
			var hexp := PackedVector2Array()
			for k in 6:
				hexp.append(c + Vector2(cos(k * TAU / 6.0), sin(k * TAU / 6.0)) * 30.0)
			draw_colored_polygon(hexp, Color(0.6, 0.3, 1.0, 0.22 + pulse * 0.15))
			draw_polyline(hexp + PackedVector2Array([hexp[0]]), Color(0.8, 0.6, 1.0, 0.7), 2.0, true)
		# rejilla de refrigeración abierta (punto débil)
		var vc: Vector2 = W(0, 515)
		draw_rect(Rect2(vc - Vector2(70, 26), Vector2(140, 34)), Color(1.0, 0.95, 0.7, 0.85 + 0.15 * pulse))
		for k in 6:
			draw_line(vc + Vector2(-60 + k * 24, -26), vc + Vector2(-60 + k * 24, 8), metal_dk, 4.0)
		_glow(vc, 260.0, Color(1.0, 0.9, 0.5, 0.5 + pulse * 0.3))
	# cabeza / racimo de sensores
	var head := PackedVector2Array([W(240, 440), W(330, 430), W(345, 380), W(320, 330), W(250, 335)])
	draw_colored_polygon(head, metal_hi.darkened(0.2))
	draw_polyline(head + PackedVector2Array([head[0]]), metal_hi, 3.0, true)
	for k in 3:
		var ec: Vector2 = W(300 + k * 14, 400 - k * 18)
		var on: float = 1.0 if state != "beam_charge" else (0.5 + 0.5 * sin(_t * 40.0))
		draw_circle(ec, 7.0, Color(1.0, 0.3, 0.5, on))
	# cañón de brazo
	draw_line(W(150, 250), W(330, 215), metal_dk, 26.0, true)
	draw_line(W(150, 250), W(330, 215), metal, 16.0, true)
	# lanzamisiles en el lomo
	for k in 2:
		var mx: float = -70.0 + k * 70.0
		draw_rect(Rect2(W(mx, 560).x - (0 if facing > 0 else 60), W(mx, 560).y, 60, 44), metal_dk)
		draw_rect(Rect2(W(mx, 560).x - (0 if facing > 0 else 60) + 6, W(mx, 560).y + 6, 48, 10), rust)
	# reactor (lomo trasero)
	var rc: Vector2 = W(-200, 450)
	if reactor.hp > 0.0:
		draw_circle(rc, 66.0, metal_dk)
		draw_circle(rc, 52.0, Color(0.35, 0.12, 0.02).lerp(Color.WHITE, reactor.flash * 0.5))
		var heat: float = 0.6 + 0.4 * sin(_t * 6.0)
		draw_circle(rc, 34.0, Color(1.0, 0.5, 0.1, heat))
		draw_circle(rc, 16.0, Color(1.0, 0.9, 0.6))
		_glow(rc, 260.0, Color(1.0, 0.55, 0.2, 0.55))
		for k in 4:
			draw_line(rc + Vector2(cos(k * PI / 2 + _t), sin(k * PI / 2 + _t)) * 20.0, rc + Vector2(cos(k * PI / 2 + _t), sin(k * PI / 2 + _t)) * 52.0, metal_dk, 5.0)
	else:
		draw_circle(rc, 60.0, Color("#101114"))
		draw_arc(rc, 50.0, 0, TAU, 20, rust, 4.0)
		if randf() < 0.3:
			draw_circle(rc + Vector2(randf_range(-40, 40), randf_range(-40, 40)), randf_range(3, 8), Color(1.0, 0.7, 0.3))
	# núcleo de antimateria (pecho)
	var cc: Vector2 = W(150, 290)
	if core.hp > 0.0:
		var pul: float = 0.5 + 0.5 * sin(_t * 4.0)
		_glow(cc, 280.0, Color(0.6, 0.3, 1.0, 0.5 + pul * 0.2))
		draw_circle(cc, 58.0, metal_dk)
		draw_circle(cc, 46.0, Color(0.25, 0.08, 0.4).lerp(Color.WHITE, core.flash * 0.5))
		draw_arc(cc, 36.0, _t * 2.0, _t * 2.0 + PI * 1.4, 24, Color(0.05, 0.0, 0.1), 7.0, true)
		draw_circle(cc, 20.0, Color(0.85, 0.7, 1.0))
		draw_circle(cc, 10.0, Color(1, 1, 1))
	else:
		draw_circle(cc, 50.0, Color("#0c0b10"))
		draw_arc(cc, 40.0, 0, TAU, 20, Color(0.4, 0.2, 0.6, 0.6), 3.0)
	# patas cercanas
	_leg(-150.0, lp, metal, 1.0)
	_leg(150.0, lp + PI, metal, 1.0)
	# rayo de antimateria
	if state == "beam_charge" or state == "beam":
		var oy: float = (beam_z - wz) / maxf(depth_scale(), 0.01)
		var by: float = -beam_alt / maxf(depth_scale(), 0.01) + oy
		var start: Vector2 = W(330, 215)
		var end_x: float = 2600.0 * facing
		if state == "beam_charge":
			var a: float = 0.3 + 0.5 * float(int(st_t * 12.0) % 2)
			draw_line(start, Vector2(end_x, by), Color(0.85, 0.5, 1.0, a), 3.0, true)
			_glow(start, 120.0 + st_t * 120.0, Color(0.7, 0.4, 1.0, 0.8))
		else:
			var wv: float = 1.0 - absf(st_t - 0.5) * 0.6
			draw_line(start, Vector2(end_x, by), Color(0.55, 0.25, 1.0, 0.55), 70.0 * wv, true)
			draw_line(start, Vector2(end_x, by), Color(0.9, 0.8, 1.0, 0.95), 26.0 * wv, true)
			_glow(start, 300.0, Color(0.8, 0.5, 1.0, 0.9))
	# onda del pisotón (sobre el suelo)
	if shock_r > 0.0:
		var sc: float = maxf(depth_scale(), 0.01)
		var lc := Vector2((shock_x - wx) / sc, (shock_z - wz) / sc)
		draw_set_transform(lc, 0.0, Vector2(1.0, 0.45))
		draw_arc(Vector2.ZERO, shock_r / sc, 0, TAU, 64, Color(1.0, 0.65, 0.3, clampf(1.2 - shock_r / 1300.0, 0, 1)), 22.0, true)
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	if state == "stomp" and st_t < 0.9:
		_glow(W(150, 40), 220.0, Color(1.0, 0.5, 0.2, 0.3 + 0.3 * sin(st_t * 30.0)))


func _leg(x: float, ph: float, col: Color, w: float) -> void:
	var lift: float = maxf(0.0, sin(ph)) * 50.0
	if state == "stomp" and x > 0.0 and w >= 1.0:
		lift = 140.0 * sin(clampf(st_t / 0.9, 0.0, 1.0) * PI)
	var step: float = cos(ph) * 40.0
	var hip: Vector2 = W(x, 280)
	var knee: Vector2 = W(x + 70.0 * signf(x) + step * 0.5, 170.0 + lift * 0.6)
	var foot: Vector2 = W(x + step, lift)
	draw_line(hip, knee, col.darkened(0.2), 46.0 * w, true)
	draw_line(hip, knee, col, 34.0 * w, true)
	draw_line(knee, foot, col.darkened(0.25), 38.0 * w, true)
	draw_line(knee, foot, col, 26.0 * w, true)
	draw_circle(knee, 26.0 * w, col.lightened(0.1))
	draw_circle(knee, 10.0 * w, Color(1.0, 0.55, 0.2, 0.8) if reactor.hp > 0.0 else Color(0.3, 0.2, 0.15))
	var ft := PackedVector2Array([foot + Vector2(-46, 0), foot + Vector2(-34, -26), foot + Vector2(34, -26), foot + Vector2(50, 0)])
	draw_colored_polygon(ft, col.darkened(0.3))


func _glow(c: Vector2, s: float, col: Color) -> void:
	var g: Texture2D = RigBase.sprite("res://assets/art/glow.png")
	if g == null or Game.perf() >= 2:
		return
	draw_texture_rect(g, Rect2(c - Vector2(s, s) * 0.5, Vector2(s, s)), false, col)
