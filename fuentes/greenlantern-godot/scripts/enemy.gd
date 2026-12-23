class_name Enemy
extends Actor
## Enemigo base 2.5D + soldados del ejército de Korugar recreados por el
## simulador de Oa. kind: "infantry" (fusil, mantiene distancia) o "heavy"
## (escudo frontal que solo rompen los golpes pesados, embestidas y golpes
## por encima). Las proyecciones del miedo del Capítulo 1 reutilizan la
## misma IA con otro aspecto (ShadeRig): "shade" (garras, cuerpo a cuerpo),
## "shade_caster" (descargas a distancia), "shade_brute" (guardia frontal) y
## "shade_boss" (la Gran Sombra). La IA pide «fichas» de ataque al nivel (más en dificultades
## altas), rodea a Hal según su tendencia de flanqueo y algunos soldados se
## rinden cuando el combate está perdido.

const POSES := {
	"idle": {"lean": 0.05, "head": 0.0, "l_sh": 0.9, "l_el": 1.3, "r_sh": 1.2, "r_el": 0.5, "l_hip": -0.2, "l_knee": 0.25, "r_hip": 0.3, "r_knee": 0.2, "drop": 0.0},
	"aim": {"lean": 0.0, "head": 0.0, "l_sh": 1.35, "l_el": 0.3, "r_sh": 1.55, "r_el": 0.05, "l_hip": -0.25, "l_knee": 0.3, "r_hip": 0.35, "r_knee": 0.3, "drop": 4.0},
	"raise": {"lean": -0.2, "head": 0.1, "l_sh": 2.7, "l_el": 0.4, "r_sh": 2.8, "r_el": 0.3, "l_hip": -0.25, "l_knee": 0.3, "r_hip": 0.35, "r_knee": 0.3, "drop": 2.0},
	"smash": {"lean": 0.45, "head": -0.2, "l_sh": 1.2, "l_el": 0.2, "r_sh": 1.1, "r_el": 0.1, "l_hip": -0.5, "l_knee": 0.4, "r_hip": 0.6, "r_knee": 0.8, "drop": 14.0},
	"guard": {"lean": 0.12, "head": -0.05, "l_sh": 1.4, "l_el": 0.7, "r_sh": 1.3, "r_el": 0.8, "l_hip": -0.35, "l_knee": 0.4, "r_hip": 0.45, "r_knee": 0.35, "drop": 8.0},
	"hurt": {"lean": -0.4, "head": 0.35, "l_sh": -0.5, "l_el": 0.8, "r_sh": -0.2, "r_el": 0.9, "l_hip": -0.1, "l_knee": 0.4, "r_hip": 0.3, "r_knee": 0.5, "drop": 6.0},
	# tumbado: el cuerpo va recto y es el giro del esqueleto completo lo que lo
	# deja en el suelo (sin doblarse por la cintura hacia atrás)
	# derrota de las sombras: se desploman de rodillas, brazos caídos (no en pose de ataque)
	"collapse": {"lean": 0.75, "head": 0.55, "l_sh": -0.15, "l_el": 0.25, "r_sh": 0.1, "r_el": 0.3, "l_hip": 1.25, "l_knee": 1.9, "r_hip": 0.9, "r_knee": 2.1, "drop": 30.0},
	"recoil": {"lean": -0.45, "head": 0.4, "l_sh": -0.6, "l_el": 0.4, "r_sh": -0.4, "r_el": 0.5, "l_hip": -0.1, "l_knee": 0.3, "r_hip": 0.25, "r_knee": 0.35, "drop": 4.0},
	"down": {"lean": 0.0, "head": 0.15, "l_sh": 0.35, "l_el": 0.5, "r_sh": -0.25, "r_el": 0.6, "l_hip": 0.08, "l_knee": 0.25, "r_hip": -0.1, "r_knee": 0.4, "drop": 0.0},
	"surrender": {"lean": -0.05, "head": 0.15, "l_sh": 2.9, "l_el": 0.5, "r_sh": 3.0, "r_el": 0.4, "l_hip": -0.1, "l_knee": 0.1, "r_hip": 0.1, "r_knee": 0.1, "drop": 0.0},
	"charge": {"lean": 0.55, "head": -0.3, "l_sh": 1.3, "l_el": 0.6, "r_sh": 1.2, "r_el": 0.7, "l_hip": -0.7, "l_knee": 0.4, "r_hip": 0.8, "r_knee": 1.0, "drop": 10.0},
}

var kind: String = "infantry"
## Comportamiento: "infantry" (distancia), "melee" (cuerpo a cuerpo) o "heavy".
var role: String = "infantry"
var fear: bool = false          # proyección del miedo (no se rinde, se deshace)
var is_big: bool = false
var rig: SoldierRig
var hp: float = 40.0
var max_hp: float = 40.0
var facing: int = -1
var state: String = "spawn"
var st_t: float = 0.0
var vx: float = 0.0
var vz: float = 0.0
var valt: float = 0.0
var stun: float = 0.0
var cd: float = 1.0
var token: bool = false
var agile: bool = false
var flying: bool = false
var guard_up: bool = false
var guard_broken_t: float = 0.0
var side: int = 1               # lado preferido respecto a Hal (flanqueo)
var depth_off: float = 0.0
var flash: float = 0.0
var dissolve: float = 0.0
var dead: bool = false
var _died_lying: bool = false
var surrendered: bool = false
var points: int = 100
var _walk: float = 0.0
var fall_dir: int = 1           # hacia dónde cae al ser derribado
var _death_fx: bool = false
var _ember_t: float = 0.0


func _ready() -> void:
	shadow_r = 40.0
	var m: float = Game.ai("hp")
	role = {"heavy": "heavy", "shade": "melee", "shade_caster": "infantry", "shade_brute": "heavy", "shade_boss": "heavy"}.get(kind, "infantry")
	fear = kind.begins_with("shade")
	is_big = kind == "shade_boss"
	match kind:
		"heavy", "shade_brute":
			max_hp = 95.0 * m
			points = 250
			guard_up = true
		"shade_boss":
			max_hp = 520.0 * m
			points = 2000
			guard_up = true
		"shade":
			max_hp = 34.0 * m
			points = 80
		_:
			max_hp = 40.0 * m
	hp = max_hp
	if fear:
		var sr := ShadeRig.new()
		sr.form = {"shade": "shade", "shade_caster": "caster", "shade_brute": "brute", "shade_boss": "boss"}[kind]
		rig = sr
	else:
		rig = SoldierRig.new()
	rig.heavy = role == "heavy"
	rig.size_mul = 2.3 if is_big else (1.3 if role == "heavy" else 1.1)
	add_child(rig)
	rig.set_pose(POSES["idle"], 100.0)
	rig.snap_pose()
	rig.holo = 1.0
	side = 1 if randf() < 0.5 else -1
	depth_off = randf_range(-40.0, 40.0)
	cd = randf_range(0.6, 1.6)
	sync_pos()


func box() -> Array:
	var w: float = 60.0 if is_big else (34.0 if role == "heavy" else 26.0)
	var h: float = 360.0 if is_big else (210.0 if role == "heavy" else 180.0)
	return [wx - w, wx + w, wz, 30.0, alt, alt + h]


func is_target() -> bool:
	return not dead and not surrendered


func _process(delta: float) -> void:
	st_t += delta
	stun = maxf(0.0, stun - delta)
	cd = maxf(0.0, cd - delta)
	flash = maxf(0.0, flash - delta * 5.0)
	guard_broken_t = maxf(0.0, guard_broken_t - delta)
	rig.flash = flash
	if dead:
		_death_step(delta)
		return
	if surrendered:
		dissolve += delta * 0.6
		rig.modulate.a = clampf(1.2 - dissolve, 0.0, 1.0)
		rig.holo = 0.5
		rig.surrender = true
		rig.set_pose(POSES["surrender"], 8.0)
		rig.root_rot = lerpf(rig.root_rot, 0.0, clampf(delta * 8.0, 0.0, 1.0))
		_gravity(delta)
		sync_pos()
		if dissolve > 1.2:
			queue_free()
		return
	_gravity(delta)
	if level != null and level.cine != null and level.cine.active:
		# durante las cinemáticas los enemigos esperan
		rig.set_pose(POSES["guard" if role == "heavy" else "idle"], 8.0)
		rig.facing = facing
		sync_pos()
		return
	_think(delta)
	if role == "heavy":
		var want: float = 1.0 if guard_up and guard_broken_t <= 0.0 and state in ["approach", "guard", "idle"] else 0.0
		rig.guard = move_toward(rig.guard, want, delta * 4.0)
		rig.guard_broken = guard_broken_t
	rig.facing = facing
	sync_pos()


func _gravity(delta: float) -> void:
	if flying:
		return
	if alt > 0.0 or valt > 0.0:
		valt -= 1900.0 * delta
		alt += valt * delta
		if alt <= 0.0:
			alt = 0.0
			if state == "launched":
				# siempre acaba tumbado: antes, con caídas suaves, se quedaba
				# congelado en la pose de golpe
				_set_state("down")
				if level != null and valt < -500.0:
					level.burst("ring", wx, wz, 0.0, Color(1.0, 0.85, 0.3), 0.4)
			valt = 0.0
	wx += vx * delta
	wz = clampf(wz + vz * delta, float(level.fondo_min) if level != null else 0.0, DEPTH)
	vx = move_toward(vx, 0.0, 1400.0 * delta)
	vz = move_toward(vz, 0.0, 1400.0 * delta)
	if level != null:
		# los enemigos se quedan dentro de la arena (si entran desde fuera, avanzan hacia dentro)
		var lo: float = level.bounds.x + 40.0
		var hi: float = level.bounds.y - 40.0
		if wx < lo:
			wx = minf(lo, wx + 600.0 * delta)
		elif wx > hi:
			wx = maxf(hi, wx - 600.0 * delta)


## Lleva el esqueleto entero a tumbado (on) o de pie: giro alrededor de la
## cadera y desplazamiento para que el cuerpo quede apoyado en el suelo.
func _lie(delta: float, on: bool, speed: float) -> void:
	var k: float = clampf(delta * speed, 0.0, 1.0)
	var rot: float = 1.48 * fall_dir if on else 0.0
	var off := Vector2(0.0, 52.0 * rig.size_mul) if on else Vector2.ZERO
	rig.root_rot = lerpf(rig.root_rot, rot, k)
	rig.root_offset = rig.root_offset.lerp(off, k)


## Derrota: destello, caída limpia de cuerpo entero y disolución en chispas.
## Las colisiones se desactivan en el acto (is_target() ya es falso).
func _death_step(delta: float) -> void:
	if kind.begins_with("shade"):
		_shade_death_step(delta)
		return
	rig.set_pose(POSES["down"], 16.0)
	_lie(delta, true, 9.0 if alt <= 0.0 else 5.0)
	_gravity(delta)
	if st_t > 0.5:
		if not _death_fx:
			_death_fx = true
			level.burst("spark", wx + fall_dir * 50.0, wz, alt + 20.0, Color(1.0, 0.85, 0.35), 1.6)
			level.burst("ring", wx + fall_dir * 50.0, wz, 0.0, Color(1.0, 0.85, 0.35), 0.5)
		dissolve += delta * 2.2
		rig.holo = 0.4
		rig.modulate.a = clampf(1.0 - dissolve, 0.0, 1.0)
	sync_pos()
	if dissolve >= 1.0:
		queue_free()


## Derrota de una sombra del miedo (proyección de energía, no un cuerpo):
## retrocede, se desploma de rodillas y se hunde en el suelo deshaciéndose en
## brasas. Sin colisión ni IA desde el golpe final (is_target() es falso), y
## sin quedar tumbada encima de otras.
func _shade_death_step(delta: float) -> void:
	var dur: float = 1.9 if is_big else 1.15
	var k: float = clampf(st_t / dur, 0.0, 1.0)
	if _died_lying:
		# derribado: termina de tumbarse y se deshace en el suelo, sin levantarse
		rig.set_pose(POSES["down"], 14.0)
		_lie(delta, true, 9.0)
	else:
		rig.root_rot = lerpf(rig.root_rot, 0.0, clampf(delta * 10.0, 0.0, 1.0))
		rig.root_offset = Vector2.ZERO
		if st_t < 0.18:
			rig.set_pose(POSES["recoil"], 22.0)
		else:
			rig.set_pose(POSES["collapse"], 7.0)
	# se funde con el suelo (aplastándose hacia los pies) y se apaga
	var m: float = smoothstep(0.25, 1.0, k)
	rig.scale = Vector2(1.0 + 0.35 * m, maxf(0.05, 1.0 - 0.9 * m))
	rig.holo = 0.35 + 0.65 * k
	rig.modulate.a = clampf(1.0 - smoothstep(0.35, 1.0, k), 0.0, 1.0)
	shadow_alpha = 0.35 * (1.0 - k)
	_gravity(delta)
	# brasas que suben mientras se deshace
	_ember_t -= delta
	if _ember_t <= 0.0 and k < 0.9 and level != null:
		_ember_t = 0.12 if not is_big else 0.08
		level.burst("spark", wx + randf_range(-30.0, 30.0) * rig.size_mul, wz, alt + randf_range(20.0, 120.0) * rig.size_mul * (1.0 - k), Color(1.0, 0.7, 0.3), 0.7 + (0.6 if is_big else 0.0))
	if not _death_fx and k > 0.3 and level != null:
		_death_fx = true
		level.burst("ring", wx, wz, 0.0, Color(1.0, 0.75, 0.35), 0.6 * rig.size_mul)
	sync_pos()
	if k >= 1.0:
		queue_free()


func _set_state(s: String) -> void:
	state = s
	st_t = 0.0


func _release_token() -> void:
	if token and level != null:
		level.release_token(self)
	token = false


# ---------------------------------------------------------------- IA

func _think(delta: float) -> void:
	var hal: Actor = level.hal if level != null else null
	if hal == null:
		return
	var react: float = Game.ai("reaction")
	match state:
		"spawn":
			rig.set_pose(POSES["idle"], 10.0)
			if st_t > 0.6:
				_set_state("approach")
		"hurt":
			rig.set_pose(POSES["hurt"], 20.0)
			if stun <= 0.0:
				_set_state("approach")
		"launched":
			rig.set_pose(POSES["hurt"], 12.0)
			rig.root_rot = lerpf(rig.root_rot, 0.6 * fall_dir, clampf(delta * 6.0, 0.0, 1.0))
		"down":
			rig.set_pose(POSES["down"], 14.0)
			# tumbado 0.75 s y se levanta girando de vuelta
			_lie(delta, st_t < 0.75, 10.0)
			if st_t > 1.15:
				rig.root_rot = 0.0
				rig.root_offset = Vector2.ZERO
				_set_state("approach")
		"approach", "guard", "idle":
			rig.root_rot = lerpf(rig.root_rot, 0.0, clampf(delta * 8.0, 0.0, 1.0))
			rig.root_offset = rig.root_offset.lerp(Vector2.ZERO, clampf(delta * 8.0, 0.0, 1.0))
			_approach(delta, hal, react)
		"windup":
			_windup(delta, hal)
		"charge":
			rig.set_pose(POSES["charge"], 18.0)
			vx = facing * 760.0
			var hb: Array = [wx - 40.0, wx + 40.0, wz, 40.0, 0.0, 210.0]
			if not atk_done and Actor.overlap(hb, hal.box()):
				atk_done = true
				level.enemy_hits_hal(self, {"dmg": 16.0, "dir": facing})
			if st_t > 0.55:
				_end_attack()
		"recover":
			if st_t > 0.5:
				_set_state("approach")


var atk_done: bool = false
var atk_kind: String = ""


func _approach(delta: float, hal: Actor, react: float) -> void:
	var dx: float = hal.wx - wx
	facing = 1 if dx > 0.0 else -1
	var flank: float = Game.ai("flank")
	var pref: float = {"infantry": 430.0, "melee": 110.0}.get(role, 230.0 if is_big else 150.0)
	# lado deseado: con flanqueo alto se reparten a ambos lados de Hal
	var want_side: int = side if randf() < flank or absf(dx) < 60.0 else (-1 if dx > 0.0 else 1)
	if flank < 0.25:
		want_side = -1 if dx > 0.0 else 1
	var tx: float = hal.wx + want_side * pref
	# no acorralar a Hal contra el borde: si el lado elegido queda fuera de la
	# arena, se cambia al lado abierto
	var lo: float = level.bounds.x + 90.0
	var hi: float = level.bounds.y - 90.0
	if tx < lo or tx > hi:
		want_side = -want_side
		side = want_side
		tx = clampf(hal.wx + want_side * pref, lo, hi)
	var tz: float = clampf(hal.wz + depth_off * (1.0 - flank * 0.5), 10.0, DEPTH - 10.0)
	var speed: float = {"infantry": 300.0, "melee": 340.0}.get(role, 150.0 if is_big else 170.0)
	var to := Vector2(tx - wx, (tz - wz) * 1.4)
	if to.length() > 30.0:
		var v: Vector2 = to.normalized() * speed
		wx += v.x * delta
		wz = clampf(wz + v.y * delta / 1.4, float(level.fondo_min), DEPTH)
		_walk += delta * 8.0
		var s: float = sin(_walk)
		var p: Dictionary = (POSES["guard" if role == "heavy" else "idle"] as Dictionary).duplicate()
		p["l_hip"] = -s * 0.45
		p["r_hip"] = s * 0.45
		p["l_knee"] = 0.25 + maxf(0.0, s) * 0.7
		p["r_knee"] = 0.25 + maxf(0.0, -s) * 0.7
		rig.set_pose(p, 14.0)
	else:
		rig.set_pose(POSES["guard" if role == "heavy" else "idle"], 10.0)
	# ¿atacar?
	if cd > 0.0 or st_t < react:
		return
	var dist: float = absf(dx)
	var dz: float = absf(hal.wz - wz)
	if role == "melee":
		if dist < 160.0 and dz < 55.0 and hal.alt < 140.0:
			if level.request_token(self):
				_begin("butt", 0.34 * (0.6 + react))
	elif role == "infantry":
		if dist < 150.0 and dz < 50.0 and hal.alt < 120.0:
			if level.request_token(self):
				_begin("butt", 0.36 * (0.6 + react))
		elif dist < 900.0 and dz < 90.0:
			if level.request_token(self):
				_begin("shoot", 0.55 * (0.5 + react))
	else:
		var reach: float = 330.0 if is_big else 210.0
		if is_big and dist > 380.0 and dist < 1400.0 and level.request_token(self):
			_begin("volley", 0.7 * (0.55 + react))
		elif is_big and hal.alt > 260.0 and dist < 700.0 and level.request_token(self):
			_begin("volley", 0.6 * (0.55 + react))
		elif dist < reach and dz < 70.0 and hal.alt < (300.0 if is_big else 170.0):
			if level.request_token(self):
				_begin("smash", 0.62 * (0.55 + react))
		elif dist > 320.0 and dist < 700.0 and dz < 50.0 and hal.alt < 100.0:
			if level.request_token(self):
				_begin("charge", 0.5 * (0.55 + react))


func _begin(k: String, windup: float) -> void:
	token = true
	atk_kind = k
	atk_done = false
	_set_state("windup")
	set_meta("windup", windup)
	rig.holo = 0.2
	if level != null:
		level.telegraph(self, windup)


func _windup(_delta: float, hal: Actor) -> void:
	var w: float = float(get_meta("windup", 0.5))
	match atk_kind:
		"shoot":
			rig.set_pose(POSES["aim"], 14.0)
			facing = 1 if hal.wx > wx else -1
			if st_t >= w:
				_shoot(hal)
				_end_attack()
		"butt":
			rig.set_pose(POSES["raise"] if st_t < w else POSES["smash"], 18.0)
			if st_t >= w and not atk_done:
				atk_done = true
				var r: Array = [wx, wx + facing * 140.0]
				r.sort()
				level.enemy_attack_box([r[0], r[1], wz, 45.0, 0.0, 190.0], self, {"dmg": 7.0 if fear else 9.0, "dir": facing})
				if fear:
					Sfx.play("slash", -8.0, 0.08, 0.6)
			if st_t >= w + 0.25:
				_end_attack()
		"smash":
			rig.set_pose(POSES["raise"] if st_t < w else POSES["smash"], 16.0)
			if st_t >= w and not atk_done:
				atk_done = true
				var reach2: float = 360.0 if is_big else 230.0
				var r2: Array = [wx + facing * 30.0, wx + facing * reach2]
				r2.sort()
				level.enemy_attack_box([r2[0], r2[1], wz, 80.0 if is_big else 60.0, 0.0, 380.0 if is_big else 220.0], self, {"dmg": 20.0 if is_big else 18.0, "dir": facing})
				level.shake(6.0)
				Sfx.play("hammer", -8.0, 0.05, 0.7)
			if st_t >= w + 0.4:
				_end_attack()
		"volley":
			rig.set_pose(POSES["aim"] if st_t < w else POSES["smash"], 14.0)
			facing = 1 if hal.wx > wx else -1
			if st_t >= w and not atk_done:
				atk_done = true
				for k in 3:
					var target := Vector3(hal.wx, hal.wz, hal.alt + 100.0 + (k - 1) * 90.0)
					var from := Vector3(wx + facing * 120.0, wz, alt + 260.0)
					level.spawn_projectile(1, from, (target - from).normalized() * (700.0 + k * 90.0), 9.0, {"radius": 16.0, "kind": "fear"})
				Sfx.play("enemy_shot", -2.0, 0.05, 0.6)
			if st_t >= w + 0.35:
				_end_attack()
		"charge":
			rig.set_pose(POSES["charge"], 10.0)
			facing = 1 if hal.wx > wx else -1
			if st_t >= w:
				wz = move_toward(wz, hal.wz, 30.0)
				_set_state("charge")
				Sfx.play("whoosh", -4.0, 0.05, 0.6)


func _shoot(hal: Actor) -> void:
	var lead: float = Game.ai("aim")
	var h: Hal = hal as Hal
	var target := Vector3(hal.wx + h.vx * 0.35 * lead, hal.wz + h.vz * 0.35 * lead, hal.alt + 110.0)
	var from := Vector3(wx + facing * 70.0, wz, alt + 118.0)
	var dir: Vector3 = (target - from).normalized()
	level.spawn_projectile(1, from, dir * (760.0 if fear else 900.0), 8.0, {"radius": 13.0 if fear else 11.0, "kind": "fear" if fear else "bolt"})
	Sfx.play("enemy_shot", -6.0)


func _end_attack() -> void:
	_release_token()
	cd = Game.ai("cooldown") * randf_range(0.8, 1.3)
	_set_state("recover")
	if role != "heavy":
		depth_off = randf_range(-50.0, 50.0)


# ---------------------------------------------------------------- daño

## Golpe de Hal. Devuelve true si impactó (aunque lo bloquee la guardia).
func take_hit(info: Dictionary) -> bool:
	if dead or surrendered:
		return false
	var dir: int = int(info.get("dir", 1))
	if bool(info.get("radial", false)):
		dir = 1 if wx > float(info.get("x", wx)) else -1
	var dmg: float = float(info.get("dmg", 5.0))
	# guardia frontal del soldado pesado
	if role == "heavy" and guard_up and guard_broken_t <= 0.0 and state in ["approach", "guard", "idle", "recover"]:
		var from_front: bool = dir != facing
		var hal: Actor = level.hal
		var from_above: bool = hal != null and hal.alt > 170.0
		if from_front and not from_above:
			if bool(info.get("breaks_guard", false)) or (bool(info.get("heavy", false)) and int(info.get("c", 0)) == 5):
				guard_broken_t = 4.0
				Sfx.play("block", 0.0, 0.05, 0.6)
				level.burst("guard", wx - dir * -40.0, wz, alt + 120.0, Color(1.0, 0.85, 0.3), 1.4)
				level.burst("text", wx, wz, alt + 260.0, Color(1.0, 0.9, 0.4), 0.9, "¡GUARDIA ROTA!")
				level.on_guard_broken()
			else:
				Sfx.play("block", -4.0, 0.08)
				level.burst("guard", wx + dir * -40.0, wz, alt + 120.0, Color(1.0, 0.85, 0.3), 0.8)
				vx = dir * 120.0
				level.on_guard_blocked()
				return true
	if agile:
		dmg *= float(info.get("agile", 1.0))
	hp -= dmg
	flash = 1.0
	rig.holo = 0.7
	level.burst("spark", wx, wz, alt + 120.0, Color(0.55, 1.0, 0.65), 0.9)
	var knock: float = float(info.get("knock", 80.0))
	vx = dir * knock
	fall_dir = dir
	var stun_t: float = float(info.get("stun", 0.4))
	if role == "heavy" and not bool(info.get("heavy", false)):
		stun_t *= 0.4
		vx *= 0.4
	if hp <= 0.0:
		_die(info)
		return true
	# rendición: algunos soldados dejan de luchar cuando están perdidos
	if kind == "infantry" and hp < max_hp * 0.35 and randf() < 0.16 and level.can_surrender() and not bool(info.get("aliado", false)):
		_surrender()
		return true
	if state in ["windup", "charge"] and not bool(info.get("heavy", false)) and role == "heavy":
		return true   # el pesado no se interrumpe con golpes rápidos
	_release_token()
	stun = stun_t
	var lift: float = float(info.get("lift", 0.0))
	if is_big:
		# la Gran Sombra no cae ni sale despedida: solo los golpes pesados la frenan
		vx *= 0.2
		if level.has_method("on_boss_hit"):
			level.on_boss_hit(self)
		if bool(info.get("heavy", false)):
			stun = 0.25
			_set_state("hurt")
		return true
	if state in ["launched", "down"]:
		# ya está en el aire o en el suelo: el golpe no lo vuelve a elevar
		# ni lo levanta; solo alarga un poco el derribo
		if state == "down":
			st_t = minf(st_t, 0.3)
		return true
	if lift > 0.0 and role != "heavy":
		valt = lift
		alt = maxf(alt, 2.0)
		_set_state("launched")
	elif bool(info.get("down", false)):
		_set_state("down")
	else:
		_set_state("hurt")
	return true


func pulled(by: Actor) -> void:
	var tx: float = by.wx + (1.0 if wx > by.wx else -1.0) * 110.0
	vx = (tx - wx) * 3.2
	wz = lerpf(wz, by.wz, 0.6)
	if role == "heavy" and not is_big:
		guard_broken_t = maxf(guard_broken_t, 2.0)


func _die(info: Dictionary) -> void:
	# si cae estando tumbado o en el aire, la derrota sigue desde ahí
	_died_lying = state in ["launched", "down"] or alt > 2.0
	dead = true
	_release_token()
	_set_state("dead")
	fall_dir = int(info.get("dir", 1))
	if bool(info.get("radial", false)):
		fall_dir = 1 if wx > float(info.get("x", wx)) else -1
	vx = fall_dir * (160.0 if kind.begins_with("shade") else 300.0)
	vz = 0.0
	valt = minf(valt, 0.0) if alt > 2.0 else 0.0
	flash = 1.0
	rig.flash = 1.0
	level.burst("spark", wx, wz, alt + 100.0, Color(1.0, 0.85, 0.3), 1.4)
	Sfx.play("punch", -2.0, 0.05, 0.8)
	level.hitstop(0.06)
	level.shake(5.0)
	level.on_enemy_down(self, false)


func _surrender() -> void:
	surrendered = true
	_release_token()
	vx = 0.0
	Sfx.play("ui_ok", -10.0, 0.0, 0.7)
	level.burst("text", wx, wz, alt + 240.0, Color(1.0, 0.95, 0.6), 0.85, "SE RINDE")
	level.on_enemy_down(self, true)
