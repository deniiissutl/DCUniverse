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

const SURRENDER_K := 0.45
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
	return not dead and not yielded and state != "intro"


func _process(delta: float) -> void:
	_t += delta
	st_t += delta
	stun = maxf(0.0, stun - delta)
	_parry_cd = maxf(0.0, _parry_cd - delta)
	_blade = move_toward(_blade, 1.0 if atk == "espada" and state in ["windup", "attack"] else 0.0, delta * 6.0)
	rig.ring_glow = maxf(rig.ring_glow, _blade * 0.6)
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
		"recover":
			vx = move_toward(vx, 0.0, 2400.0 * delta)
			wx += vx * delta
			rig.set_pose(POSES["ready"], 10.0)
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
	wz = move_toward(wz, hal.wz, 220.0 * delta)
	var ta: float = maxf(0.0, hal.alt - 10.0) if hal.alt > 60.0 else 0.0
	alt = move_toward(alt, ta, 420.0 * delta)
	rig.set_pose(POSES["hover"] if alt > 2.0 else POSES["ready"], 10.0)
	cd -= delta
	if cd > 0.0:
		return
	var r: float = randf()
	if dist < 480.0 and r < 0.5:
		_begin("espada", Game.ai("reaction") * 0.9 + 0.25)
	elif r < 0.8:
		_begin("rafaga", Game.ai("reaction") + 0.3)
	else:
		_begin("cerco", 0.35)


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
		_:
			rig.set_pose(POSES["cast"], 14.0)
	if st_t >= float(get_meta("windup", 0.4)):
		_set_state("attack")
		if atk == "espada":
			vx = facing * 1500.0
			Sfx.play("slash", -4.0, 0.05, 0.9)
		elif atk == "cerco":
			# tres impactos seguidos que persiguen la posición de Hal
			for i in 3:
				_cerco_strike(i * 0.45)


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
	cd = Game.ai("cooldown") * randf_range(0.7, 1.1)
	_set_state("recover")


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
