class_name SinestroBoss
extends Actor
## Thaal Sinestro en el duelo de entrenamiento del Capítulo 2 (anillo verde).
## Combate de precisión: guarda la distancia, anuncia cada ataque y castiga
## los errores. No se le derrota: al llegar a SURRENDER_K de vida (o si Hal
## cae) el nivel cierra el duelo con la escena en la que Sinestro gana.
##   espada:   se lanza con una hoja de luz (bloqueable con el ESCUDO)
##   ráfaga:   tres proyectiles certeros con anticipación (bloquear y devolver)
##   cerco:    constructos que golpean donde está Hal (hay que esquivar)
##   desvío:   detiene los golpes rápidos de frente y contraataca; el golpe
##             pesado (martillo, embestida) rompe su guardia
##   abanico:  cinco hojas de luz aparecen tras él y salen una a una
##   maza:     un martillo de luz gigante cae del cielo sobre Hal (SinestroFx)
##   jaula:    barrotes de luz se cierran alrededor de Hal (SinestroFx)
##   destello: si Hal se le pega, reaparece al otro lado y ataca sin pausa
## Con DOMINIO_K de vida pasa a la segunda fase: se eleva, suelta una onda y
## encadena los ataques más deprisa (más maza y jaula).

const SURRENDER_K := 0.45
const DOMINIO_K := 0.75
const GREEN := Color(0.45, 1.0, 0.6)
const CORE := Color(0.88, 1.0, 0.92)
const FAN := 5
const POSES := Hal.POSES

var rig: LanternRig
var hp: float = 420.0
var max_hp: float = 420.0
var dead: bool = false
var surrendered: bool = false
var token: bool = false
var points: int = 0
var state: String = "intro"
var st_t: float = 0.0
var facing: int = -1
var vx: float = 0.0
var cd: float = 1.2
var stun: float = 0.0
var atk: String = ""
var _shots: int = 0
var _hit_done: bool = false
var _parry_cd: float = 0.0
var _t: float = 0.0
var _blade: float = 0.0          # 0..1 hoja de luz visible
var yielded: bool = false
var dominio: bool = false        # segunda fase
var _aura: float = 0.4           # intensidad del aura de energía
var _trail: Array = []           # estelas: [posición global, vida]
var _blink_cd: float = 2.0
var _walk_ph: float = 0.0


func _ready() -> void:
	shadow_r = 40.0
	max_hp = 420.0 * Game.ai("hp")
	hp = max_hp
	rig = LanternRig.new().setup("sinestro")
	add_child(rig)
	rig.set_pose(POSES["idle"], 100.0)
	rig.snap_pose()
	sync_pos()


func box() -> Array:
	return [wx - 28.0, wx + 28.0, wz, 30.0, alt + 10.0, alt + 185.0]


func is_target() -> bool:
	return not dead and not yielded and state not in ["intro", "dominio"]


func _process(delta: float) -> void:
	_t += delta
	st_t += delta
	stun = maxf(0.0, stun - delta)
	_parry_cd = maxf(0.0, _parry_cd - delta)
	_blink_cd = maxf(0.0, _blink_cd - delta)
	_blade = move_toward(_blade, 1.0 if atk == "espada" and state in ["windup", "attack"] else 0.0, delta * 6.0)
	rig.ring_glow = maxf(rig.ring_glow, _blade * 0.6)
	var aura_to: float = 1.0 if state in ["windup", "attack", "dominio"] else (0.75 if dominio else 0.5)
	_aura = move_toward(_aura, aura_to, delta * 3.0)
	for tr in _trail:
		tr[1] -= delta * 3.0
	_trail = _trail.filter(func(tr: Array) -> bool: return tr[1] > 0.0)
	if absf(vx) > 800.0 and Engine.get_process_frames() % 2 == 0:
		_trail.append([global_position, 1.0])
	if level == null or level.hal == null:
		return
	var hal: Hal = level.hal
	if state in ["intro", "won"] or level.cine.active or yielded:
		rig.set_pose(POSES["idle"] if alt < 2.0 else POSES["hover"], 6.0)
		_settle(delta)
		rig.facing = facing
		sync_pos()
		queue_redraw()
		return
	match state:
		"idle":
			_approach(delta, hal)
		"windup":
			_windup(hal)
		"attack":
			_attack(delta, hal)
		"dominio":
			_dominio_tick(delta, hal)
		"recover":
			vx = move_toward(vx, 0.0, 2400.0 * delta)
			wx += vx * delta
			_move_pose("ready", absf(vx), delta)
			if st_t > 0.42:
				_set_state("idle")
		"parry":
			rig.set_pose(POSES["block"], 22.0)
			if st_t > 0.22:
				# contraataque inmediato: la hoja sale sin aviso largo
				_begin("espada", 0.18)
		"hurt":
			vx = move_toward(vx, 0.0, 1800.0 * delta)
			wx += vx * delta
			rig.set_pose(POSES["hurt"], 14.0)
			if stun <= 0.0:
				# tras recibir, recupera la distancia de un salto
				vx = -facing * 700.0
				_set_state("recover")
	wx = clampf(wx, level.bounds.x + 60.0, level.bounds.y - 60.0)
	rig.facing = facing
	sync_pos()
	queue_redraw()


func _settle(delta: float) -> void:
	vx = move_toward(vx, 0.0, 2000.0 * delta)
	wx += vx * delta


## En el suelo camina (ciclo de piernas y brazos, como Hal) en vez de
## deslizarse; en el aire flota. `base` es la postura en reposo.
func _move_pose(base: String, speed: float, delta: float) -> void:
	if alt > 2.0:
		rig.set_pose(POSES["hover"], 10.0)
		return
	if speed < 35.0:
		rig.set_pose(POSES[base], 10.0)
		return
	# hacia atrás (retrocede para guardar distancia) el paso se invierte
	var back: bool = signf(vx) != float(facing) and absf(vx) > 35.0
	_walk_ph += delta * (6.0 + speed / 60.0) * (-1.0 if back else 1.0)
	var s: float = sin(_walk_ph)
	var p: Dictionary = (POSES[base] as Dictionary).duplicate()
	p["l_hip"] = -s * 0.55
	p["r_hip"] = s * 0.55
	p["l_knee"] = 0.25 + maxf(0.0, s) * 0.9
	p["r_knee"] = 0.25 + maxf(0.0, -s) * 0.9
	p["lean"] = 0.16 if not back else 0.0
	p["drop"] = absf(cos(_walk_ph)) * -4.0
	rig.set_pose(p, 18.0)


func _set_state(s: String) -> void:
	state = s
	st_t = 0.0


## Guarda una distancia media, sigue la profundidad y la altura de Hal y
## elige el ataque según la distancia (con algo de azar).
func _approach(delta: float, hal: Hal) -> void:
	facing = 1 if hal.wx > wx else -1
	var dist: float = absf(hal.wx - wx)
	var want: float = 300.0
	var dir: float = signf(hal.wx - wx)
	var target_x: float = hal.wx - dir * want
	vx = move_toward(vx, clampf((target_x - wx) * 3.0, -520.0, 520.0), 2600.0 * delta)
	wx += vx * delta
	var z0: float = wz
	wz = move_toward(wz, hal.wz, 220.0 * delta)
	var ta: float = maxf(0.0, hal.alt - 10.0) if hal.alt > 60.0 else 0.0
	alt = move_toward(alt, ta, 420.0 * delta)
	_move_pose("ready", Vector2(vx, (wz - z0) / maxf(delta, 0.001)).length(), delta)
	# si Hal se le pega, desaparece y reaparece al otro lado
	if dist < 170.0 and _blink_cd <= 0.0:
		_blink(hal)
		return
	cd -= delta
	if cd > 0.0:
		return
	var r: float = randf()
	var heavy_k: float = 0.32 if dominio else 0.16
	if r < heavy_k:
		if randf() < 0.55:
			_begin("maza", 0.55)
		else:
			_begin("jaula", 0.4)
	elif dist < 480.0 and r < 0.55:
		_begin("espada", Game.ai("reaction") * 0.9 + 0.25)
	elif r < 0.75:
		_begin("abanico", Game.ai("reaction") + 0.45)
	elif r < 0.9:
		_begin("rafaga", Game.ai("reaction") + 0.3)
	else:
		_begin("cerco", 0.35)


## Destello: deja una estela, reaparece al otro lado de Hal y ataca al
## instante con la hoja.
func _blink(hal: Hal) -> void:
	_blink_cd = 3.2 if not dominio else 2.2
	var side: float = signf(wx - hal.wx)
	if side == 0.0:
		side = 1.0
	var nx: float = clampf(hal.wx - side * 300.0, level.bounds.x + 80.0, level.bounds.y - 80.0)
	level.burst("ring", wx, wz, alt, GREEN, 0.7)
	level.burst("spark", wx, wz, alt + 110.0, GREEN, 1.2)
	for i in 6:
		var p: Vector2 = Vector2(lerpf(wx, nx, float(i) / 5.0), Actor.screen_y(wz, alt))
		_trail.append([get_parent().to_global(p), 0.6 + float(i) * 0.08])
	wx = nx
	vx = 0.0
	facing = 1 if hal.wx > wx else -1
	sync_pos()
	level.burst("ring", wx, wz, alt, CORE, 0.9)
	Sfx.play("whoosh", -3.0, 0.05, 1.2)
	_begin("espada", 0.22)


func _begin(k: String, windup: float) -> void:
	atk = k
	_shots = 0
	_hit_done = false
	_set_state("windup")
	set_meta("windup", windup)
	level.telegraph(self, windup)
	rig.ring_glow = 1.0
	Sfx.play("construct", -8.0, 0.05, 0.9 if k == "espada" else 1.2)


func _windup(hal: Hal) -> void:
	facing = 1 if hal.wx > wx else -1
	match atk:
		"espada":
			rig.set_pose(POSES["slash_a"], 14.0)
		"maza", "jaula":
			rig.set_pose(POSES["raise"], 12.0)
			alt = move_toward(alt, 60.0, 300.0 * get_process_delta_time())
		_:
			rig.set_pose(POSES["cast"], 14.0)
	if st_t >= float(get_meta("windup", 0.4)):
		_set_state("attack")
		match atk:
			"espada":
				vx = facing * 1500.0
				Sfx.play("slash", -4.0, 0.05, 0.9)
			"cerco":
				# tres impactos seguidos que persiguen la posición de Hal
				for i in 3:
					_cerco_strike(i * 0.45)
			"maza":
				_spawn_fx("maza", hal.wx + hal.vx * 0.3, hal.wz, 0.85, 1.4, 14.0, 125.0)
			"jaula":
				_spawn_fx("jaula", hal.wx + hal.vx * 0.2, hal.wz, 0.7, 1.3, 10.0, 105.0)
				if dominio:
					# segunda jaula donde Hal suele escapar
					_spawn_fx("jaula", hal.wx + signf(hal.wx - wx) * 260.0, hal.wz, 1.0, 1.6, 10.0, 105.0)


func _spawn_fx(k: String, x: float, z: float, delay: float, life: float, dmg: float, r: float) -> SinestroFx:
	var fx := SinestroFx.new()
	fx.kind = k
	fx.level = level
	fx.wx = clampf(x, level.bounds.x + 80.0, level.bounds.y - 80.0)
	fx.wz = clampf(z, 10.0, Actor.DEPTH - 10.0)
	fx.delay = delay
	fx.life = life
	fx.dmg = dmg
	fx.radius = r
	level.world.add_child(fx)
	return fx


func _cerco_strike(delay: float) -> void:
	await get_tree().create_timer(delay).timeout
	if not is_inside_tree() or yielded or level.finished:
		return
	var hal: Hal = level.hal
	level.strike_at(hal.wx + hal.vx * 0.25, hal.wz, 0.6, 95.0, 9.0, Color(0.45, 1.0, 0.55))


func _attack(delta: float, hal: Hal) -> void:
	match atk:
		"espada":
			rig.set_pose(POSES["slash_b"], 18.0)
			wx += vx * delta
			vx = move_toward(vx, 0.0, 3600.0 * delta)
			if not _hit_done:
				var x0: float = wx if facing > 0 else wx - 150.0
				var hb: Array = [x0, x0 + 150.0, wz, 45.0, alt + 20.0, alt + 190.0]
				if Actor.overlap(hb, hal.box()):
					_hit_done = true
					level.enemy_attack_box(hb, self, {"dmg": 12.0, "dir": facing})
			if st_t > 0.3:
				_end_attack()
		"rafaga":
			rig.set_pose(POSES["cast"], 18.0)
			if _shots < 3 and st_t >= _shots * 0.16:
				_shoot(hal)
				_shots += 1
			if st_t > 0.6:
				_end_attack()
		"cerco":
			rig.set_pose(POSES["raise"], 10.0)
			if st_t > 1.3:
				_end_attack()
		"abanico":
			rig.set_pose(POSES["cast"], 18.0)
			if _shots < FAN and st_t >= _shots * 0.11:
				_fire_blade(hal, _shots)
				_shots += 1
			if st_t > 0.75:
				_end_attack()
		"maza", "jaula":
			rig.set_pose(POSES["cast"], 10.0)
			if st_t > 0.9:
				_end_attack()


## Posición (local) de la hoja i del abanico, en arco tras los hombros.
func _fan_pos(i: int) -> Vector2:
	var ang: float = lerpf(-2.6, -0.55, float(i) / float(FAN - 1))
	return Vector2(-facing * 20.0, -150.0) + Vector2(cos(ang) * facing, sin(ang)) * 125.0


func _fire_blade(hal: Hal, i: int) -> void:
	var lp: Vector2 = _fan_pos(i)
	var from := Vector3(wx + lp.x, wz, alt - lp.y)
	var spread: float = (float(i) - 2.0) * 18.0
	var target := Vector3(hal.wx + hal.vx * 0.25 + spread, hal.wz, hal.alt + 100.0)
	var dir: Vector3 = (target - from).normalized()
	level.spawn_projectile(1, from, dir * 1250.0, 6.0, {"radius": 12.0, "kind": "lantern"})
	level.burst("spark", from.x, from.y, from.z, GREEN, 0.6)
	Sfx.play("shot", -7.0, 0.08, 1.1)


## Disparo certero: apunta adonde va a estar Hal.
func _shoot(hal: Hal) -> void:
	var lead: float = 0.3 + Game.ai("aim") * 0.4
	var target := Vector3(hal.wx + hal.vx * lead, hal.wz + hal.vz * lead, hal.alt + 105.0)
	var from := Vector3(wx + facing * 60.0, wz, alt + 120.0)
	var dir: Vector3 = (target - from).normalized()
	level.spawn_projectile(1, from, dir * 1150.0, 7.0, {"radius": 12.0, "kind": "lantern"})
	Sfx.play("shot", -6.0, 0.05, 0.8)


func _end_attack() -> void:
	atk = ""
	cd = Game.ai("cooldown") * randf_range(0.7, 1.1) * (0.65 if dominio else 1.0)
	_set_state("recover")


## Segunda fase: se eleva, suelta una onda de dominio que aparta a Hal y
## vuelve al combate más rápido.
func _start_dominio() -> void:
	dominio = true
	atk = ""
	stun = 0.0
	_set_state("dominio")
	rig.ring_glow = 1.0
	var w := _spawn_fx("onda", wx, wz, 0.0, 1.2, 0.0, 0.0)
	w.z_index = z_index - 1
	if level.has_method("on_sinestro_dominio"):
		level.on_sinestro_dominio()


func _dominio_tick(delta: float, hal: Hal) -> void:
	facing = 1 if hal.wx > wx else -1
	vx = move_toward(vx, 0.0, 2000.0 * delta)
	alt = move_toward(alt, 190.0 if st_t < 1.4 else 0.0, 380.0 * delta)
	rig.set_pose(POSES["raise"] if st_t < 1.4 else POSES["hover"], 8.0)
	rig.ring_glow = 1.0
	if st_t < 0.2:
		# la onda empuja a Hal
		hal.vx = signf(hal.wx - wx) * 900.0
	if st_t > 1.9:
		cd = 0.3
		_set_state("idle")


## Golpe de Hal. Desvía los golpes rápidos de frente (con contraataque); el
## golpe pesado rompe la guardia y lo aturde un instante.
func take_hit(info: Dictionary) -> bool:
	if not is_target():
		return false
	var dir: int = int(info.get("dir", 1))
	if bool(info.get("radial", false)):
		dir = 1 if wx > float(info.get("x", wx)) else -1
	var heavy: bool = bool(info.get("heavy", false))
	var from_front: bool = dir != facing
	var parry_k: float = 0.22 + Game.diff() * 0.07
	if not heavy and from_front and _parry_cd <= 0.0 and state in ["idle", "recover"] and randf() < parry_k:
		_parry_cd = 1.4
		_set_state("parry")
		Sfx.play("block", -3.0, 0.05, 1.3)
		level.burst("guard", wx - dir * 40.0, wz, alt + 120.0, Color(0.5, 1.0, 0.65), 1.0)
		if level.has_method("on_sinestro_parry"):
			level.on_sinestro_parry()
		return true
	var dmg: float = float(info.get("dmg", 6.0))
	hp = maxf(0.0, hp - dmg)
	rig.flash = 1.0
	level.burst("spark", wx, wz, alt + 120.0, Color(0.55, 1.0, 0.65), 0.9)
	if heavy or state != "attack":
		stun = 0.5 if heavy else 0.22
		vx = dir * (360.0 if heavy else 120.0)
		atk = ""
		_set_state("hurt")
	if not dominio and hp <= max_hp * DOMINIO_K and hp > max_hp * SURRENDER_K:
		_start_dominio()
		return true
	if hp <= max_hp * SURRENDER_K and not yielded:
		yielded = true
		atk = ""
		_set_state("won")
		if level.has_method("on_sinestro_yield"):
			level.on_sinestro_yield()
	return true


func pulled(by: Actor) -> void:
	# el gancho apenas lo mueve: se suelta y recupera la distancia
	vx = (by.wx - wx) * 0.8
	stun = maxf(stun, 0.25)


func _draw() -> void:
	super()
	_draw_aura()
	_draw_trail()
	if atk == "abanico" and state in ["windup", "attack"]:
		_draw_fan()
	if _blade <= 0.02 or rig == null or rig.J.is_empty():
		return
	# hoja de luz desde la mano delantera
	var h: Vector2 = to_local(rig.joint_global("r_hand"))
	var e: Vector2 = to_local(rig.joint_global("r_elbow"))
	var d: Vector2 = (h - e).normalized()
	if d == Vector2.ZERO:
		d = Vector2(facing, 0)
	var n: Vector2 = d.orthogonal()
	var L: float = 130.0 * _blade
	var col := Color(0.45, 1.0, 0.6, 0.85 * _blade)
	draw_colored_polygon(PackedVector2Array([h + n * 5.0, h + d * L + n * 2.0, h + d * (L + 16.0), h + d * L - n * 2.0, h - n * 5.0]), col)
	draw_line(h, h + d * L, Color(0.9, 1.0, 0.92, _blade), 2.0, true)


## Aura de energía: halo verde pulsante, aro en el suelo y motas que suben.
func _draw_aura() -> void:
	var a: float = _aura
	if a <= 0.02:
		return
	var pulse: float = 0.5 + 0.5 * sin(_t * 6.0)
	var g: Texture2D = RigBase.sprite("res://assets/art/glow.png")
	if g != null:
		var s: float = (230.0 + 40.0 * pulse) * (0.8 + a * 0.5)
		draw_texture_rect(g, Rect2(Vector2(-s * 0.5, -100.0 - s * 0.5), Vector2(s, s * 1.15)), false, Color(GREEN, 0.48 * a))
	var foot: float = alt / maxf(depth_scale(), 0.01)
	draw_set_transform(Vector2(0, foot), 0.0, Vector2(1.0, 0.3))
	draw_arc(Vector2.ZERO, 62.0 + 12.0 * pulse, 0, TAU, 36, Color(GREEN, 0.55 * a), 3.0, true)
	draw_arc(Vector2.ZERO, 90.0 + 20.0 * pulse, 0, TAU, 36, Color(GREEN, 0.22 * a), 2.0, true)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	var n: int = int(12 * Game.fx_mul())
	for i in n:
		var ph: float = fmod(_t * 0.8 + float(i) * 0.137, 1.0)
		var x: float = sin(float(i) * 12.9 + _t * 1.3) * 55.0
		draw_circle(Vector2(x, -10.0 - ph * 240.0), 3.2 * (1.0 - ph) + 0.6, Color(CORE if i % 3 == 0 else GREEN, a * (1.0 - ph)))


## Estelas del destello y de la embestida: siluetas de luz que se apagan.
func _draw_trail() -> void:
	for tr in _trail:
		var p: Vector2 = to_local(tr[0])
		var k: float = clampf(tr[1], 0.0, 1.0)
		draw_line(p + Vector2(0, -25), p + Vector2(0, -150), Color(GREEN, 0.28 * k), 34.0, true)
		draw_circle(p + Vector2(0, -170), 17.0, Color(GREEN, 0.28 * k))
		draw_line(p + Vector2(0, -30), p + Vector2(0, -145), Color(CORE, 0.35 * k), 4.0, true)


## Hojas del abanico: aparecen durante el aviso y se van lanzando.
func _draw_fan() -> void:
	var grow: float = clampf(st_t / maxf(0.05, float(get_meta("windup", 0.4))), 0.0, 1.0) if state == "windup" else 1.0
	for i in FAN:
		if state == "attack" and i < _shots:
			continue
		var c: Vector2 = _fan_pos(i)
		var d := Vector2(facing, 0.12 * (float(i) - 2.0)).normalized()
		var n: Vector2 = d.orthogonal()
		var L: float = 54.0 * grow
		var pts := PackedVector2Array([c - d * L * 0.4, c + n * 7.0 * grow, c + d * L, c - n * 7.0 * grow])
		draw_colored_polygon(pts, Color(GREEN, 0.7 * grow))
		draw_line(c - d * L * 0.4, c + d * L, Color(CORE, grow), 2.0, true)
