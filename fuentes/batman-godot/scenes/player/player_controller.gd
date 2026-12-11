class_name PlayerController
extends CharacterBody2D
## PlayerController — movimiento con peso, combate de flujo libre, sigilo,
## batgarra, planeo, derribos, gadgets e interacción.

signal died

enum S { NORMAL, ATTACK, COUNTER, DODGE, HURT, TAKEDOWN, PERCH, GRAPPLE, VENT, THROW, SCAN, DEAD, LOCKED, STAGGER, CLIMB, SLIDE }

const GRAVITY := 2050.0
const WALK := 300.0
const RUN := 470.0
const SNEAK := 165.0
const JUMP_V := -860.0
## Deslizamiento (correr + agacharse): pasa bajo compuertas de ~125 px.
const SLIDE_H := 90.0
const SLIDE_TIME := 0.62
const SLIDE_V0 := 780.0
const SLIDE_V1 := 330.0
const GLIDE_FALL := 150.0
const GRAPPLE_RANGE := 720.0

## Perfil jugable: "batman" (traje completo), "training" (Bruce joven en el
## santuario de la Liga: combate y sigilo, sin gadgets ni capa) o "child"
## (Bruce con 8 años en 1990: solo caminar e interactuar) o "civilian" (Bruce
## Wayne en 2012, 1,96 m, ropa civil táctica oscura: sin capa, sin Kevlar y sin
## gadgets; parkour básico, sigilo, derribos y combate cuerpo a cuerpo).
@export var profile: String = "batman"
## Modo «Sin Blindaje» (Capítulo 2): golpes brutales, pero sin Kevlar cada
## impacto recibido duele mucho más.
@export var unarmored: bool = false
const UNARMORED_DAMAGE_MUL := 1.6
## Traje de Kevlar y fibra de carbono (Capítulo 3+): reduce el daño recibido y
## los impactos saltan en chispas contra las placas.
var armor_mul: float = 1.0
## Habilidades bloqueadas temporalmente (calibración de gadgets en el Cap. 3B).
var locked: Array = []
## Herido de bala (Capítulo 2C): movilidad reducida, salto corto y sin combate.
var wounded: bool = false
var _limp_t: float = 4.0
## Pose con nombre (HumanRig.pose) mientras el jugador está bloqueado en una cinemática.
var cine_pose: String = ""
## En cinemáticas: Batman se queda clavado donde lo ponen (vigas, cornisas) sin gravedad.
var cine_hold: bool = false
var rig: RigBase
var state: int = S.NORMAL
var state_time: float = 0.0
var facing: int = 1
var crouching: bool = false
var running: bool = false
var gliding: bool = false
var coyote: float = 0.0
var jump_buffer: float = 0.0
var invuln: float = 0.0
var counter_cd: float = 0.0
var throw_cd: float = 0.0
var step_timer: float = 0.0
var walk_phase: float = 0.0
var fall_peak_y: float = 0.0
var was_on_floor: bool = true
var drop_through: float = 0.0
var visibility: float = 1.0
var light_level: float = 0.0
var in_smoke: bool = false
var prompt: String = ""
var scan_progress: float = 0.0
var scan_target: Node = null
var in_combat_stance: float = 0.0

# ataque
var atk_heavy: bool = false
var atk_chain: int = 0
var atk_target: Node2D = null
var atk_hit_done: bool = false
var atk_hit_time: float = 0.12
var atk_duration: float = 0.3
var atk_lunge_x: float = 0.0
var atk_buffer: String = ""
## Tiempo desde el último golpe: la cadena jab · cruzado · patada se reinicia
## si el jugador deja de atacar.
var _atk_idle: float = 9.0
var counter_targets: Array = []
var takedown_target: Node2D = null
var takedown_from_air: bool = false
var takedown_start: Vector2
var perch_node: Node2D = null
var grapple_from: Vector2
var grapple_to: Vector2
var grapple_point: Node2D = null
var grapple_dur: float = 0.4
var vent_path: PackedVector2Array
var vent_t: float = 0.0
var vent_total: float = 1.0
var dodge_dir: int = 1
var glide_kicked: Dictionary = {}

var _shape: CollisionShape2D
var _stand_shape: CapsuleShape2D
var _slide_shape: CapsuleShape2D
var slide_dir: int = 1
var _slide_dust: float = 0.0
var _cine_last_x: float = 0.0
# trepar / agarrarse a cornisas
var climb_path: PackedVector2Array = PackedVector2Array()
var climb_dur: float = 0.35
var climb_ladder: bool = false
var _mantle_cd: float = 0.0


func _ready() -> void:
	add_to_group("player")
	collision_layer = 0
	set_collision_layer_value(2, true)
	collision_mask = 0
	set_collision_mask_value(1, true)
	set_collision_mask_value(5, true)
	floor_snap_length = 10.0
	floor_max_angle = deg_to_rad(50.0)
	_shape = CollisionShape2D.new()
	var cs := CapsuleShape2D.new()
	cs.radius = 24.0 if profile != "child" else 16.0
	cs.height = 176.0 if profile != "child" else 112.0
	if profile == "civilian":
		cs.height = 186.0
	_shape.shape = cs
	_shape.position = Vector2(0, -cs.height * 0.5)
	add_child(_shape)
	_stand_shape = cs
	_slide_shape = CapsuleShape2D.new()
	_slide_shape.radius = cs.radius
	_slide_shape.height = SLIDE_H
	if profile == "batman":
		rig = HeroRig.new()
	else:
		var hr := HumanRig.new()
		hr.look_id = {"child": "bruce_child", "civilian": "bruce_civil"}.get(profile, "bruce_training")
		hr.setup(0, 0)
		rig = hr
	add_child(rig)
	rig.z_index = 2
	z_index = 3


# ================================================================ bucle

func _physics_process(delta: float) -> void:
	state_time += delta
	invuln = maxf(0.0, invuln - delta)
	if state != S.ATTACK:
		_atk_idle += delta
	counter_cd = maxf(0.0, counter_cd - delta)
	throw_cd = maxf(0.0, throw_cd - delta)
	drop_through = maxf(0.0, drop_through - delta)
	set_collision_mask_value(5, drop_through <= 0.0 and state != S.GRAPPLE)
	prompt = ""
	# Durante una cinemática Batman no se mueve, pase lo que pase (un
	# reaparecer, un golpe en vuelo o una ventana de deducción que se cierra).
	if state != S.LOCKED and CinematicManager.active and CinematicManager.player == self:
		_set_state(S.LOCKED)

	match state:
		S.NORMAL:
			_st_normal(delta)
		S.ATTACK:
			_st_attack(delta)
		S.COUNTER:
			_st_counter(delta)
		S.DODGE:
			_st_dodge(delta)
		S.HURT, S.STAGGER:
			_apply_gravity(delta)
			velocity.x = move_toward(velocity.x, 0.0, 1800.0 * delta)
			move_and_slide()
			if state_time > (0.38 if state == S.HURT else 0.5):
				_set_state(S.NORMAL)
		S.TAKEDOWN:
			_st_takedown(delta)
		S.PERCH:
			_st_perch(delta)
		S.GRAPPLE:
			_st_grapple(delta)
		S.VENT:
			_st_vent(delta)
		S.THROW:
			_apply_gravity(delta)
			velocity.x = move_toward(velocity.x, 0.0, 2000.0 * delta)
			move_and_slide()
			if state_time > 0.32:
				_set_state(S.NORMAL)
		S.SCAN:
			_st_scan(delta)
		S.CLIMB:
			_st_climb(delta)
		S.SLIDE:
			_st_slide(delta)
		S.DEAD, S.LOCKED:
			if cine_hold and state == S.LOCKED:
				velocity = Vector2.ZERO
				_update_visibility()
				_update_pose(delta)
				return
			_apply_gravity(delta)
			velocity.x = move_toward(velocity.x, 0.0, 2000.0 * delta)
			move_and_slide()

	_update_visibility()
	_update_pose(delta)


## Habilidades disponibles según el perfil.
func can(ability: String) -> bool:
	if ability in locked:
		return false
	if ability == "slide" and profile != "batman":
		return false
	match profile:
		"child":
			return ability in ["interact"]
		"training":
			return not ability in ["grapple", "gadget", "detective", "glide", "drop_takedown", "mantle"]
		"civilian":
			if wounded:
				return ability in ["interact", "crouch", "jump", "mantle"]
			return not ability in ["grapple", "gadget", "detective", "glide", "drop_takedown"]
	return true


func _set_state(s: int) -> void:
	if state == S.SLIDE and s != S.SLIDE:
		_use_shape(_stand_shape)
	# un derribo interrumpido (disparo, cinemática, muerte…) nunca deja al
	# enemigo a medias: se completa con la misma derrota definitiva
	if state == S.TAKEDOWN and s != S.TAKEDOWN and takedown_target != null:
		_resolve_takedown_ko()
	state = s
	state_time = 0.0
	if s != S.NORMAL:
		gliding = false


func _apply_gravity(delta: float) -> void:
	if not is_on_floor():
		velocity.y = minf(velocity.y + GRAVITY * delta, 1500.0)


# ================================================================ NORMAL

func _st_normal(delta: float) -> void:
	var dir: float = Input.get_axis("move_left", "move_right")
	var on_floor: bool = is_on_floor()
	# deslizamiento: agacharse en plena carrera
	if on_floor and Input.is_action_just_pressed("crouch_stealth") and absf(velocity.x) > 380.0 and can("slide"):
		_start_slide()
		return
	crouching = Input.is_action_pressed("crouch_stealth") and on_floor and can("crouch")
	running = Input.is_action_pressed("run") and not crouching and can("run")
	var spd: float = SNEAK if crouching else (RUN if running else WALK)
	if profile == "child":
		spd = 150.0
	elif wounded:
		spd = 115.0 if crouching else 150.0
		_limp(delta, dir)
	if absf(dir) > 0.15:
		facing = 1 if dir > 0.0 else -1
	var accel: float = 3400.0 if on_floor else 1600.0
	velocity.x = move_toward(velocity.x, dir * spd, accel * delta)

	# planeo con la capa
	gliding = false
	if not on_floor and velocity.y > 0.0 and Input.is_action_pressed("jump") and state_time > 0.05 and can("glide"):
		gliding = true
		velocity.y = minf(velocity.y + GRAVITY * 0.12 * delta, GLIDE_FALL)
		velocity.x = move_toward(velocity.x, facing * 520.0, 900.0 * delta)
		_check_glide_kick()
	else:
		_apply_gravity(delta)
		glide_kicked.clear()

	if on_floor:
		coyote = 0.12
	else:
		coyote -= delta
	# ↓ sobre una pasarela o plataforma atravesable: dejarse caer (también ↓ + saltar)
	if on_floor and Input.is_action_just_pressed("move_down") and _on_platform():
		drop_through = 0.3
		position.y += 4.0
		coyote = 0.0
	if Input.is_action_just_pressed("jump") and can("jump"):
		jump_buffer = 0.15
	else:
		jump_buffer -= delta
	if jump_buffer > 0.0 and coyote > 0.0:
		jump_buffer = 0.0
		coyote = 0.0
		if Input.is_action_pressed("move_down") and _on_platform():
			drop_through = 0.3
			position.y += 4.0
		else:
			velocity.y = JUMP_V * (0.66 if wounded else 1.0)
			AudioManager.play("whoosh", global_position, -14.0)
	if Input.is_action_just_released("jump") and velocity.y < -250.0:
		velocity.y *= 0.55

	if not on_floor:
		fall_peak_y = minf(fall_peak_y, global_position.y)
	move_and_slide()
	_landing_check()
	_mantle_cd = maxf(0.0, _mantle_cd - delta)
	if not is_on_floor() and absf(dir) > 0.3 and velocity.y > -380.0 and can("mantle") and _mantle_cd <= 0.0:
		if _try_mantle(1 if dir > 0.0 else -1):
			return

	# pasos y ruido
	if is_on_floor() and absf(velocity.x) > 60.0:
		if rig is HumanRig:
			# perfiles humanos (niño, entrenamiento, civil): cadencia según su zancada real
			walk_phase += delta * absf(velocity.x) * PI / (_stride() * (0.7 if crouching else (1.25 if running else 1.0)))
		else:
			walk_phase += delta * absf(velocity.x) / (34.0 if not crouching else 26.0)
		step_timer -= delta
		if step_timer <= 0.0:
			step_timer = 0.28 if running else 0.42
			if not crouching:
				AudioManager.play("step", global_position, -20.0 if not running else -14.0, 0.2)
				if running:
					GameState.make_noise(global_position, 230.0, "pasos")
	_handle_actions()


func _on_platform() -> bool:
	if not is_on_floor():
		return false
	var c: KinematicCollision2D = get_last_slide_collision()
	if c == null:
		return false
	var col: Object = c.get_collider()
	return col is CollisionObject2D and (col as CollisionObject2D).get_collision_layer_value(5)


func _landing_check() -> void:
	var on_floor: bool = is_on_floor()
	if on_floor and not was_on_floor:
		var fall: float = global_position.y - fall_peak_y
		if fall > 280.0:
			AudioManager.play("land", global_position, -6.0)
			FX.dust(get_parent(), global_position)
			if not Input.is_action_pressed("crouch_stealth"):
				GameState.make_noise(global_position, 340.0, "caída")
			GameState.shake(4.0, 0.15)
		fall_peak_y = global_position.y
	if on_floor:
		fall_peak_y = global_position.y
	was_on_floor = on_floor


func _handle_actions() -> void:
	# prioridades: interacción/derribo > ataques > gadgets
	var td: Node2D = _find_takedown_target() if can("takedown") else null
	var inter: Node = _find_interactable()
	if td != null:
		prompt = "%s  Derribo silencioso" % InputSetup.label_for("takedown")
	elif inter != null:
		var lbl: String = inter.call("get_label")
		var hold: float = inter.call("get_hold")
		prompt = "%s  %s%s" % [InputSetup.label_for("interact"), lbl, " (mantén)" if hold > 0.0 else ""]
	else:
		var pt: Node2D = _find_pull_target() if can("grapple") else null
		var gp: Node2D = _find_grapple_point() if can("grapple") else null
		if pt != null:
			prompt = "%s  Batgarra · %s" % [InputSetup.label_for("grapple"), String(pt.call("pull_label")) if pt.has_method("pull_label") else "arrancar el paraguas"]
		elif gp != null and is_on_floor():
			prompt = "%s  Batgarra" % InputSetup.label_for("grapple")

	if td != null and (Input.is_action_just_pressed("takedown") or Input.is_action_just_pressed("interact")):
		_start_takedown(td, false)
		return
	if Input.is_action_just_pressed("interact"):
		if inter != null:
			var hold2: float = inter.call("get_hold")
			if hold2 <= 0.0:
				inter.call("interact", self)
			else:
				scan_target = inter
				scan_progress = 0.0
				_set_state(S.SCAN)
			return
	if not can("attack"):
		return
	if Input.is_action_just_pressed("attack_light"):
		_start_attack(false)
	elif Input.is_action_just_pressed("attack_heavy"):
		_start_attack(true)
	elif Input.is_action_just_pressed("counter"):
		_start_counter()
	elif Input.is_action_just_pressed("dodge"):
		_start_dodge()
	elif Input.is_action_just_pressed("grapple") and can("grapple"):
		_try_grapple()
	elif Input.is_action_just_pressed("gadget_use") and can("gadget"):
		_use_gadget()
	elif Input.is_action_just_pressed("gadget_next") and can("gadget"):
		GameState.cycle_gadget()
	if Input.is_action_just_pressed("detective") and can("detective"):
		GameState.toggle_detective()


# ================================================================ combate

func _enemies() -> Array:
	return get_tree().get_nodes_in_group("enemies")


func _find_attack_target() -> Node2D:
	var best: Node2D = null
	var best_score: float = 1e9
	for e in _enemies():
		var en: Node2D = e
		if not en.call("is_hittable"):
			continue
		var d: Vector2 = en.global_position - global_position
		if absf(d.y) > 130.0:
			continue
		var dist: float = absf(d.x)
		var in_front: bool = signf(d.x) == float(facing) or dist < 40.0
		var held_dir: float = Input.get_axis("move_left", "move_right")
		var max_r: float = 380.0 if in_front else 200.0
		if absf(held_dir) > 0.3 and signf(d.x) == signf(held_dir):
			max_r = 420.0
			in_front = true
		if dist > max_r:
			continue
		var score: float = dist + (0.0 if in_front else 160.0)
		if score < best_score:
			best_score = score
			best = en
	return best


func _start_attack(heavy: bool) -> void:
	if state == S.ATTACK:
		atk_buffer = "heavy" if heavy else "light"
		return
	atk_heavy = heavy
	atk_target = _find_attack_target()
	atk_hit_done = false
	if heavy:
		atk_hit_time = 0.22
		atk_duration = 0.5
		# derribo especial con combo alto
		if GameState.combo_count >= 6 and atk_target != null:
			atk_hit_time = 0.18
			atk_duration = 0.55
	else:
		# jab (0) · cruzado (1) · patada de remate (2)
		atk_chain = (atk_chain + 1) % 3 if _atk_idle < 0.45 else 0
		atk_hit_time = 0.11
		atk_duration = 0.27 if atk_chain < 2 else 0.33
	_atk_idle = 0.0
	if atk_target != null:
		var dx: float = atk_target.global_position.x - global_position.x
		facing = 1 if dx > 0.0 else -1
		atk_lunge_x = atk_target.global_position.x - facing * 78.0
	else:
		atk_lunge_x = global_position.x + facing * 30.0
	_set_state(S.ATTACK)
	AudioManager.play("whoosh", global_position, -10.0)


func _st_attack(delta: float) -> void:
	_apply_gravity(delta)
	if state_time < atk_hit_time + 0.02:
		var want: float = clampf((atk_lunge_x - global_position.x) * 14.0, -1500.0, 1500.0)
		velocity.x = want
	else:
		velocity.x = move_toward(velocity.x, 0.0, 3000.0 * delta)
	move_and_slide()
	if not atk_hit_done and state_time >= atk_hit_time:
		atk_hit_done = true
		_resolve_attack()
	# búfer de entrada amplio: encadenar no exige clavar el fotograma
	if state_time >= atk_duration * 0.3 and Input.is_action_just_pressed("attack_light"):
		atk_buffer = "light"
	if state_time >= atk_duration * 0.3 and Input.is_action_just_pressed("attack_heavy"):
		atk_buffer = "heavy"
	if Input.is_action_just_pressed("counter"):
		_start_counter()
		return
	if Input.is_action_just_pressed("dodge") and state_time > atk_hit_time:
		_start_dodge()
		return
	if state_time >= atk_duration:
		_set_state(S.NORMAL)
		if atk_buffer != "":
			var b: String = atk_buffer
			atk_buffer = ""
			_start_attack(b == "heavy")


func _resolve_attack() -> void:
	var targets: Array = []
	if atk_target != null and is_instance_valid(atk_target) and atk_target.call("is_hittable"):
		if atk_target.global_position.distance_to(global_position) < 150.0:
			targets.append(atk_target)
	if targets.is_empty():
		for e in _enemies():
			var en: Node2D = e
			var d: Vector2 = en.global_position - global_position
			if en.call("is_hittable") and absf(d.y) < 100.0 and signf(d.x) == float(facing) and absf(d.x) < 125.0:
				targets.append(en)
				break
	if targets.is_empty():
		return
	for t in targets:
		var en: Node2D = t
		var kind: String = "heavy" if atk_heavy else "light"
		var finisher: bool = not atk_heavy and atk_chain == 2
		var dmg: int = 2 if atk_heavy else 1
		if unarmored:
			# brutalidad marcial: la patada de remate y el golpe pesado hunden
			dmg += 1 if (atk_heavy or finisher) else 0
		if atk_heavy and GameState.combo_count >= 6:
			kind = "special"
			dmg = 99
		var res: String = en.call("take_hit", dmg, kind, facing)
		var hp: Vector2 = en.global_position + Vector2(-facing * 20.0, -120.0)
		if res == "blocked":
			AudioManager.play("block", hp)
			FX.sparks(get_parent(), hp)
			GameState.break_combo()
			_set_state(S.STAGGER)
			velocity.x = -facing * 380.0
			return
		GameState.register_hit(7.0 if atk_heavy else (5.0 if finisher else 4.0))
		AudioManager.play("hit_heavy" if (atk_heavy or finisher) else "hit_light", hp, -3.0 if finisher else 0.0)
		FX.hit(get_parent(), hp, atk_heavy or finisher)
		if res == "ko":
			# el golpe que tumba pesa más: pausa y temblor extra
			GameState.shake(11.0, 0.18)
			GameState.hitstop(0.09, 0.06)
		elif atk_heavy or finisher:
			GameState.shake(9.0 if atk_heavy else 6.0, 0.14)
			GameState.hitstop(0.07 if atk_heavy else 0.05)
		else:
			GameState.shake(4.0, 0.12)
			GameState.hitstop(0.035)
		if finisher and res == "hit" and en.get("velocity") != null:
			en.set("velocity", Vector2(facing * 360.0, -60.0))
		if kind == "special":
			GameState.combo_count = 0


func _start_counter() -> void:
	if counter_cd > 0.0:
		return
	var threats: Array = []
	for e in _enemies():
		var en: Node2D = e
		if en.call("is_telegraphing") and en.global_position.distance_to(global_position) < 330.0:
			threats.append(en)
	if threats.is_empty():
		counter_cd = 0.55
		_set_state(S.STAGGER)
		state_time = 0.25
		return
	counter_targets = threats
	for t in threats:
		(t as Node).call("countered")
	var first: Node2D = threats[0]
	facing = 1 if first.global_position.x > global_position.x else -1
	atk_lunge_x = first.global_position.x - facing * 76.0
	invuln = 0.55
	_set_state(S.COUNTER)
	AudioManager.play("counter", global_position)


func _st_counter(delta: float) -> void:
	_apply_gravity(delta)
	if state_time < 0.14:
		velocity.x = clampf((atk_lunge_x - global_position.x) * 14.0, -1600.0, 1600.0)
	else:
		velocity.x = move_toward(velocity.x, 0.0, 3000.0 * delta)
	move_and_slide()
	if state_time >= 0.16 and not counter_targets.is_empty():
		var hit_all: Array = counter_targets
		counter_targets = []
		for t in hit_all:
			if is_instance_valid(t):
				var en: Node2D = t
				en.call("take_hit", 3 if unarmored else 2, "counter", 1 if en.global_position.x > global_position.x else -1)
				GameState.register_hit(9.0)
				FX.hit(get_parent(), en.global_position + Vector2(0, -120), true)
		GameState.stats["counters"] = int(GameState.stats["counters"]) + hit_all.size()
		AudioManager.play("hit_heavy", global_position)
		GameState.shake(8.0, 0.15)
		GameState.hitstop(0.09, 0.05)
	if state_time >= 0.42:
		_set_state(S.NORMAL)


func _start_dodge() -> void:
	var dir: float = Input.get_axis("move_left", "move_right")
	dodge_dir = facing if absf(dir) < 0.2 else (1 if dir > 0.0 else -1)
	facing = dodge_dir
	invuln = 0.32
	_set_state(S.DODGE)
	AudioManager.play("whoosh", global_position, -6.0)


func _st_dodge(delta: float) -> void:
	_apply_gravity(delta)
	velocity.x = dodge_dir * lerpf(760.0, 280.0, state_time / 0.34)
	move_and_slide()
	rig.root_rot = dodge_dir * TAU * clampf(state_time / 0.34, 0.0, 1.0)
	if state_time >= 0.34:
		rig.root_rot = 0.0
		_set_state(S.NORMAL)


func receive_attack(damage: int, attacker: Node2D, kind: String = "melee") -> bool:
	if state == S.DEAD or state == S.VENT:
		return false
	# derribo en curso (también desde gárgola o en picado): Batman está
	# comprometido en la animación y no se le puede interrumpir
	if state == S.TAKEDOWN:
		return false
	if CinematicManager.active and CinematicManager.player == self:
		return false
	if invuln > 0.0 or state == S.DODGE:
		return false
	if state == S.COUNTER and attacker in counter_targets:
		return false
	if kind == "bullet" and in_smoke:
		return false
	if unarmored:
		# sin Kevlar: cada impacto entra entero
		damage = int(round(damage * UNARMORED_DAMAGE_MUL))
	elif armor_mul < 1.0:
		damage = maxi(1, int(round(damage * armor_mul)))
		FX.sparks(get_parent(), global_position + Vector2(facing * 10.0, -130.0))
		AudioManager.play("block", global_position, -8.0)
	GameState.apply_damage(damage)
	rig.flash = 1.0
	GameState.shake(10.0, 0.2)
	GameState.hitstop(0.05, 0.12)
	AudioManager.play("hit_heavy", global_position, -2.0)
	FX.hit(get_parent(), global_position + Vector2(0, -120), false)
	if perch_node != null:
		perch_node = null
	if GameState.health <= 0:
		_die()
		return true
	facing = 1 if attacker.global_position.x > global_position.x else -1
	velocity = Vector2(-facing * 420.0, -180.0)
	invuln = 0.5
	_set_state(S.HURT)
	return true


func _die() -> void:
	_set_state(S.DEAD)
	velocity = Vector2(-facing * 300.0, -250.0)
	GameState.stats["deaths"] = int(GameState.stats["deaths"]) + 1
	died.emit()


func revive_at(pos: Vector2) -> void:
	global_position = pos
	velocity = Vector2.ZERO
	perch_node = null
	rig.visible = true
	rig.root_rot = 0.0
	if rig is HeroRig:
		(rig as HeroRig).reset_cape()
	_shape.set_deferred("disabled", false)
	_set_state(S.NORMAL)
	invuln = 1.5


func _check_glide_kick() -> void:
	for e in _enemies():
		var en: Node2D = e
		if glide_kicked.has(en.get_instance_id()):
			continue
		if en.call("is_hittable") and en.global_position.distance_to(global_position + Vector2(0, -40)) < 110.0:
			glide_kicked[en.get_instance_id()] = true
			en.call("take_hit", 1, "glide", facing)
			AudioManager.play("hit_heavy", en.global_position)
			FX.hit(get_parent(), en.global_position + Vector2(0, -110), true)
			GameState.register_hit(10.0)
			velocity.y = -380.0


# ================================================================ derribos

func _find_takedown_target() -> Node2D:
	for e in _enemies():
		var en: Node2D = e
		var d: Vector2 = en.global_position - global_position
		if absf(d.x) < 105.0 and absf(d.y) < 70.0 and en.call("can_be_silent_takedown", self):
			return en
	return null


func _start_takedown(target: Node2D, from_air: bool) -> void:
	takedown_target = target
	takedown_from_air = from_air
	takedown_start = global_position
	facing = 1 if target.global_position.x > global_position.x else -1
	target.call("begin_takedown", self)
	perch_node = null
	_set_state(S.TAKEDOWN)


func _st_takedown(delta: float) -> void:
	if takedown_target == null or not is_instance_valid(takedown_target):
		_set_state(S.NORMAL)
		return
	var tpos: Vector2 = takedown_target.global_position + Vector2(-facing * 62.0, 0.0)
	if takedown_from_air:
		var k: float = clampf(state_time / 0.42, 0.0, 1.0)
		var p: Vector2 = takedown_start.lerp(tpos, k)
		p.y -= sin(k * PI) * 120.0
		global_position = p
		velocity = Vector2.ZERO
		if k >= 1.0 and state_time < 0.5:
			AudioManager.play("land", global_position)
			GameState.shake(10.0, 0.2)
			FX.dust(get_parent(), global_position)
		if state_time >= 0.75:
			_finish_takedown()
		return
	_apply_gravity(delta)
	velocity.x = clampf((tpos.x - global_position.x) * 10.0, -600.0, 600.0)
	move_and_slide()
	if state_time >= 0.95:
		_finish_takedown()


func _finish_takedown() -> void:
	_resolve_takedown_ko()
	_set_state(S.NORMAL)


## Derrota definitiva del objetivo del derribo (en suelo, desde gárgola o en
## picado): la misma rutina que un KO en combate, que lo cuenta como abatido.
func _resolve_takedown_ko() -> void:
	var t: Node2D = takedown_target
	takedown_target = null
	if t == null or not is_instance_valid(t):
		return
	t.call("knockout", true)
	AudioManager.play("takedown", global_position)
	GameState.stats["silent"] = int(GameState.stats["silent"]) + 1
	GameState.add_fear(14.0 if not takedown_from_air else 18.0)
	GameState.make_noise(global_position, 140.0, "derribo")


# ================================================================ gancho / atalaya

## Batgarra con dirección frontal estricta: solo cuentan los anclajes situados
## DELANTE de Batman (según «facing») y dentro de un cono amplio hacia delante y
## arriba. Un anclaje detrás nunca se elige, aunque sea el más cercano: para
## engancharse hacia atrás hay que darse la vuelta primero. Dentro del cono no
## hace falta apuntar: gana el más cercano, con una ligera preferencia por los
## que quedan en diagonal (unos 50° de elevación), que son los más naturales.
## Margen «encima»: un anclaje casi vertical (menos de GRAPPLE_ABOVE_TOL px por
## detrás) cuenta como delante, porque subir en vertical no lanza hacia atrás.
const GRAPPLE_ABOVE_TOL := 24.0
const GRAPPLE_MIN_RISE := 60.0
const GRAPPLE_MIN_ELEV := deg_to_rad(8.0)
const GRAPPLE_BEST_ELEV := deg_to_rad(50.0)


func _find_grapple_point() -> Node2D:
	var best: Node2D = null
	var best_d: float = 1e9
	for g in get_tree().get_nodes_in_group("grapple_points"):
		var gn: Node2D = g
		if gn == perch_node or not gn.is_visible_in_tree():
			continue
		var lp: Vector2 = gn.call("land_position")
		var d: Vector2 = lp - global_position
		var dist: float = d.length()
		if dist > GRAPPLE_RANGE:
			continue
		var rise: float = -d.y                 # altura del anclaje sobre Batman
		var ahead: float = d.x * float(facing)  # avance en la dirección en la que mira
		if rise < GRAPPLE_MIN_RISE:
			continue
		if ahead < -GRAPPLE_ABOVE_TOL:
			continue                           # detrás de Batman: prohibido
		var elev: float = atan2(rise, maxf(ahead, 0.0))
		if elev < GRAPPLE_MIN_ELEV:
			continue                           # demasiado rasante: fuera del cono
		var score: float = dist * (1.0 + 0.45 * absf(elev - GRAPPLE_BEST_ELEV))
		if score < best_d:
			best_d = score
			best = gn
	return best


## Anclaje frontal activo (se recalcula cada fotograma para la retícula).
var grapple_target: Node2D = null
var _reticle_t: float = 0.0


func _update_grapple_target(delta: float) -> void:
	var prev: Node2D = grapple_target
	grapple_target = null
	if state in [S.NORMAL, S.PERCH] and can("grapple") and not CinematicManager.active:
		grapple_target = _find_grapple_point()
	if grapple_target != prev:
		_reticle_t = 0.0
	_reticle_t += delta


## Enemigo al que la Batgarra puede arrancarle la guardia (el paraguas de
## Cobblepot): tiene prioridad sobre los anclajes.
func _find_pull_target() -> Node2D:
	if state != S.NORMAL or not is_on_floor():
		return null
	for e in _enemies():
		if (e as Node).has_method("can_be_grapple_pulled") and e.call("can_be_grapple_pulled", self):
			return e
	# objetos del escenario que la Batgarra arranca (nodos de control de Enygma…)
	for n in get_tree().get_nodes_in_group("pull_targets"):
		if n.call("can_be_grapple_pulled", self):
			return n
	return null


var pull_target: Node2D = null


func _try_grapple() -> void:
	var pt: Node2D = _find_pull_target()
	if pt != null:
		pull_target = pt
		facing = 1 if pt.global_position.x > global_position.x else -1
		pt.call("grapple_pull", self)
		AudioManager.play("grapple", global_position)
		GameState.register_hit(6.0)
		_set_state(S.THROW)
		return
	var gp: Node2D = _find_grapple_point()
	if gp == null:
		return
	grapple_point = gp
	grapple_from = global_position
	grapple_to = gp.call("land_position")
	grapple_dur = 0.18 + grapple_from.distance_to(grapple_to) / 1500.0
	# nunca se gira hacia atrás: un anclaje casi vertical conserva la orientación
	if absf(grapple_to.x - grapple_from.x) > GRAPPLE_ABOVE_TOL:
		facing = 1 if grapple_to.x > grapple_from.x else -1
	perch_node = null
	_set_state(S.GRAPPLE)
	AudioManager.play("grapple", global_position)


func _st_grapple(_delta: float) -> void:
	velocity = Vector2.ZERO
	var fire_t: float = 0.12
	if state_time < fire_t:
		return
	var k: float = clampf((state_time - fire_t) / grapple_dur, 0.0, 1.0)
	var e: float = 1.0 - pow(1.0 - k, 2.2)
	var p: Vector2 = grapple_from.lerp(grapple_to, e)
	p.y -= sin(k * PI) * 40.0
	global_position = p
	if k >= 1.0:
		if grapple_point != null and grapple_point.call("is_perch"):
			perch_node = grapple_point
			_set_state(S.PERCH)
		else:
			velocity = Vector2(facing * 220.0, -420.0)
			fall_peak_y = global_position.y
			_set_state(S.NORMAL)


func _st_perch(_delta: float) -> void:
	velocity = Vector2.ZERO
	if perch_node == null or not is_instance_valid(perch_node):
		_set_state(S.NORMAL)
		return
	global_position = perch_node.call("land_position")
	var dir: float = Input.get_axis("move_left", "move_right")
	if absf(dir) > 0.5:
		facing = 1 if dir > 0.0 else -1
	# derribo desde las alturas
	var below: Node2D = null
	for e in _enemies():
		var en: Node2D = e
		var d: Vector2 = en.global_position - global_position
		if d.y > 80.0 and d.y < 760.0 and absf(d.x) < 230.0 and en.call("can_be_drop_takedown"):
			below = en
			break
	if below != null:
		var lbl: String = String(below.call("drop_label")) if below.has_method("drop_label") else "Derribo desde las alturas"
		prompt = "%s  %s" % [InputSetup.label_for("takedown"), lbl]
	else:
		prompt = "%s  Saltar  ·  %s  Soltarse" % [InputSetup.label_for("jump"), InputSetup.label_for("move_down")]
	if (Input.is_action_just_pressed("takedown") or Input.is_action_just_pressed("interact")) and below != null:
		_start_takedown(below, true)
		return
	if Input.is_action_just_pressed("jump"):
		perch_node = null
		velocity = Vector2(facing * 360.0, -620.0)
		fall_peak_y = global_position.y
		_set_state(S.NORMAL)
	elif Input.is_action_just_pressed("move_down") or Input.is_action_just_pressed("crouch_stealth"):
		perch_node = null
		velocity = Vector2(facing * 80.0, 0.0)
		fall_peak_y = global_position.y
		_set_state(S.NORMAL)
	elif Input.is_action_just_pressed("grapple"):
		_try_grapple()
	elif Input.is_action_just_pressed("gadget_use"):
		_use_gadget()
	if Input.is_action_just_pressed("detective"):
		GameState.toggle_detective()


# ================================================================ deslizamiento

func _start_slide() -> void:
	slide_dir = 1 if velocity.x > 0.0 else -1
	facing = slide_dir
	_use_shape(_slide_shape)
	_set_state(S.SLIDE)
	_slide_dust = 0.0
	AudioManager.play("whoosh", global_position, -6.0)
	FX.dust(get_parent(), global_position)


func _st_slide(delta: float) -> void:
	_apply_gravity(delta)
	var k: float = clampf(state_time / SLIDE_TIME, 0.0, 1.0)
	var v: float = lerpf(SLIDE_V0, SLIDE_V1, k * k)
	velocity.x = slide_dir * v
	move_and_slide()
	_slide_dust -= delta
	if _slide_dust <= 0.0 and is_on_floor():
		_slide_dust = 0.09
		FX.dust(get_parent(), global_position + Vector2(-slide_dir * 30.0, 0))
	# bajo una compuerta no se puede levantar: sigue deslizándose hasta salir
	if state_time >= SLIDE_TIME or not is_on_floor() and state_time > 0.2:
		if _can_stand():
			velocity.x = slide_dir * SLIDE_V1
			_set_state(S.NORMAL)
		elif is_on_wall():
			slide_dir = -slide_dir
			facing = slide_dir


func _use_shape(cs: CapsuleShape2D) -> void:
	if _shape.shape == cs:
		return
	_shape.shape = cs
	_shape.position = Vector2(0, -cs.height * 0.5)


## ¿Cabe Batman de pie aquí? (solo sólidos: las pasarelas atravesables no cuentan)
func _can_stand() -> bool:
	var params := PhysicsShapeQueryParameters2D.new()
	params.shape = _stand_shape
	params.collision_mask = 1
	params.exclude = [get_rid()]
	params.transform = Transform2D(0.0, global_position + Vector2(0, -_stand_shape.height * 0.5 - 2.0))
	return get_world_2d().direct_space_state.intersect_shape(params, 1).is_empty()


# ================================================================ conductos

func enter_vent(path: PackedVector2Array) -> void:
	vent_path = path
	var total: float = 0.0
	for i in range(1, path.size()):
		total += path[i].distance_to(path[i - 1])
	vent_total = maxf(total, 1.0)
	vent_t = 0.0
	rig.visible = false
	_shape.set_deferred("disabled", true)
	_set_state(S.VENT)
	AudioManager.play("vent", global_position)


func _st_vent(delta: float) -> void:
	velocity = Vector2.ZERO
	vent_t += delta * 340.0
	var acc: float = 0.0
	var pos: Vector2 = vent_path[vent_path.size() - 1]
	for i in range(1, vent_path.size()):
		var seg: float = vent_path[i].distance_to(vent_path[i - 1])
		if vent_t <= acc + seg:
			pos = vent_path[i - 1].lerp(vent_path[i], (vent_t - acc) / maxf(seg, 1.0))
			break
		acc += seg
	global_position = pos
	prompt = "Avanzando por el conducto…"
	if vent_t >= vent_total:
		rig.visible = true
		if rig is HeroRig:
			(rig as HeroRig).reset_cape()
		_shape.set_deferred("disabled", false)
		velocity = Vector2(facing * 150.0, -200.0)
		AudioManager.play("vent", global_position)
		_set_state(S.NORMAL)


# ================================================================ gadgets

func _use_gadget() -> void:
	if throw_cd > 0.0:
		return
	match GameState.current_gadget():
		"disco":
			throw_cd = 0.55
			var disc := StunDisc.new()
			var origin: Vector2 = global_position + Vector2(facing * 30.0, -128.0)
			var target: Node2D = _auto_aim()
			var dir := Vector2(facing, -0.02)
			if target != null:
				dir = (aim_point(target) - origin).normalized()
				facing = 1 if dir.x > 0.0 else -1
			disc.setup(origin, dir, self)
			get_parent().add_child(disc)
			_set_state(S.THROW)
			AudioManager.play("throw", global_position)
		"humo":
			if GameState.smoke_charges <= 0:
				GameState.toast.emit("SIN CARGAS DE HUMO")
				return
			GameState.smoke_charges -= 1
			throw_cd = 1.2
			var sm := SmokeCloud.new()
			sm.global_position = global_position + Vector2(facing * 40.0, -20.0)
			get_parent().add_child(sm)
			_set_state(S.THROW)
			GameState.gadget_changed.emit("humo")


## Punto al que apunta el batarang: el pecho de un enemigo o el blanco de un dron.
func aim_point(t: Node2D) -> Vector2:
	if t.has_method("aim_point"):
		return t.call("aim_point")
	return t.global_position + Vector2(0, -110)


func _auto_aim() -> Node2D:
	var best: Node2D = null
	var best_d: float = 950.0
	for e in get_tree().get_nodes_in_group("disc_targets"):
		var tg: Node2D = e
		if not tg.call("is_hittable"):
			continue
		var dd: Vector2 = tg.call("aim_point") - global_position
		if signf(dd.x) != float(facing) and absf(dd.x) > 30.0:
			continue
		if absf(dd.y) > 820.0:
			continue
		if dd.length() < best_d:
			best_d = dd.length()
			best = tg
	for e in _enemies():
		var en: Node2D = e
		if not en.call("is_hittable"):
			continue
		var d: Vector2 = en.global_position - global_position
		if signf(d.x) != float(facing) and absf(d.x) > 30.0:
			continue
		if absf(d.y) > 500.0:
			continue
		if d.length() < best_d:
			best_d = d.length()
			best = en
	return best


# ================================================================ escaneo / interacción

func _find_interactable() -> Node:
	var best: Node = null
	var best_d: float = 1e9
	for n in get_tree().get_nodes_in_group("interactables"):
		if n.call("can_interact", self):
			var d: float = (n as Node2D).global_position.distance_to(global_position)
			if d < best_d:
				best_d = d
				best = n
	return best


func _st_scan(delta: float) -> void:
	_apply_gravity(delta)
	velocity.x = move_toward(velocity.x, 0.0, 3000.0 * delta)
	move_and_slide()
	if scan_target == null or not is_instance_valid(scan_target) or not scan_target.call("can_interact", self):
		scan_progress = 0.0
		_set_state(S.NORMAL)
		return
	if not Input.is_action_pressed("interact"):
		scan_progress = 0.0
		_set_state(S.NORMAL)
		return
	var hold: float = scan_target.call("get_hold")
	scan_progress += delta / maxf(hold, 0.01)
	prompt = String(scan_target.call("get_label"))
	if scan_progress >= 1.0:
		scan_progress = 0.0
		var t: Node = scan_target
		scan_target = null
		_set_state(S.NORMAL)
		t.call("interact", self)


func lock(on: bool) -> void:
	if on:
		_set_state(S.LOCKED)
	elif state == S.LOCKED:
		cine_hold = false
		_set_state(S.NORMAL)


# ================================================================ parkour

## Busca una cornisa al alcance de las manos delante del jugador y se encarama.
func _try_mantle(d: int) -> bool:
	var space: PhysicsDirectSpaceState2D = get_world_2d().direct_space_state
	var reach: float = 150.0 if wounded else 250.0
	var front_x: float = global_position.x + d * (_shape.shape as CapsuleShape2D).radius * 1.9
	var from := Vector2(front_x, global_position.y - reach)
	var to := Vector2(front_x, global_position.y - 50.0)
	var q := PhysicsRayQueryParameters2D.create(from, to, 1 | 16)
	q.exclude = [get_rid()]
	var hit: Dictionary = space.intersect_ray(q)
	if hit.is_empty() or (hit["normal"] as Vector2).y > -0.7:
		return false
	var top: Vector2 = hit["position"]
	# hueco libre encima de la cornisa para el cuerpo entero
	var land := Vector2(front_x + d * 14.0, top.y - 1.0)
	var params := PhysicsShapeQueryParameters2D.new()
	params.shape = _shape.shape
	params.transform = Transform2D(0.0, land + _shape.position + Vector2(0, -2))
	params.collision_mask = 1
	params.exclude = [get_rid()]
	if not space.intersect_shape(params, 1).is_empty():
		return false
	climb_to(PackedVector2Array([Vector2(global_position.x, top.y + 20.0), land]), 0.55 if wounded else 0.3, false)
	AudioManager.play("land", global_position, -14.0)
	return true


## Trepa siguiendo una ruta (cornisa o escalera de incendios).
func climb_to(path: PackedVector2Array, duration: float, ladder: bool = true) -> void:
	climb_path = PackedVector2Array([global_position])
	climb_path.append_array(path)
	climb_dur = maxf(duration, 0.1)
	climb_ladder = ladder
	velocity = Vector2.ZERO
	if path.size() > 0:
		var last: Vector2 = path[path.size() - 1]
		if absf(last.x - global_position.x) > 4.0:
			facing = 1 if last.x > global_position.x else -1
	_set_state(S.CLIMB)


func _st_climb(_delta: float) -> void:
	velocity = Vector2.ZERO
	var k: float = clampf(state_time / climb_dur, 0.0, 1.0)
	var segs: int = climb_path.size() - 1
	if segs <= 0:
		_set_state(S.NORMAL)
		return
	var f: float = k * segs
	var i: int = mini(int(f), segs - 1)
	var e: float = f - i
	e = e * e * (3.0 - 2.0 * e)
	global_position = climb_path[i].lerp(climb_path[i + 1], e)
	if k >= 1.0:
		global_position = climb_path[segs]
		_mantle_cd = 0.25
		fall_peak_y = global_position.y
		_set_state(S.NORMAL)


## Herida de bala: cojera y punzadas de dolor que frenan la marcha.
func _limp(delta: float, dir: float) -> void:
	if absf(dir) < 0.2:
		return
	_limp_t -= delta
	if _limp_t <= 0.0:
		_limp_t = randf_range(5.0, 9.0)
		velocity.x *= 0.2
		rig.flash = 0.25
		GameState.shake(3.0, 0.15)
		_set_state(S.STAGGER)
		state_time = 0.15


# ================================================================ visibilidad

func _update_visibility() -> void:
	light_level = 0.0
	var probe: Vector2 = global_position + Vector2(0, -100)
	for l in get_tree().get_nodes_in_group("lights"):
		light_level = maxf(light_level, float(l.call("light_at", probe)))
	in_smoke = false
	for s in get_tree().get_nodes_in_group("smoke"):
		if s.call("contains", global_position + Vector2(0, -80)):
			in_smoke = true
	var shadow: bool = light_level < 0.22
	GameState.set_shadow_state(shadow)
	var v: float
	if state == S.VENT or in_smoke:
		v = 0.0
	elif state == S.PERCH:
		v = 0.12
	elif state == S.GRAPPLE:
		v = 0.5
	elif shadow:
		v = 0.18 if crouching else 0.45
	else:
		v = 0.65 if crouching else 1.0
		v *= lerpf(0.75, 1.0, light_level)
	visibility = v
	GameState.set_visibility(v)


func get_visibility() -> float:
	return visibility


func is_on_perch() -> bool:
	return state == S.PERCH


func chest_position() -> Vector2:
	return global_position + Vector2(0, -120)


# ================================================================ poses

func _update_pose(delta: float) -> void:
	rig.facing = facing
	var t: float = Time.get_ticks_msec() / 1000.0
	var combat_near: bool = false
	for e in _enemies():
		if e.call("is_in_combat") and (e as Node2D).global_position.distance_to(global_position) < 600.0:
			combat_near = true
			break
	in_combat_stance = move_toward(in_combat_stance, 1.0 if combat_near else 0.0, delta * 3.0)
	if rig is HeroRig:
		var hero := rig as HeroRig
		hero.glide = move_toward(hero.glide, 1.0 if gliding else 0.0, delta * 6.0)
		hero.crouch = move_toward(hero.crouch, 1.0 if (crouching and state == S.NORMAL and is_on_floor()) else 0.0, delta * 5.0)
		hero.visor_glow = 1.6 if GameState.detective_mode else 1.0
	match state:
		S.NORMAL:
			if not is_on_floor():
				if gliding:
					# planeo: cuerpo en ángulo aerodinámico, piernas juntas detrás y
					# brazos abiertos hacia atrás sujetando la capa como alas
					var flap: float = sin(t * 3.1) * 0.07
					rig.set_pose({"lean": 1.3 + sin(t * 2.6) * 0.04, "head": -0.78, "l_sh": -3.85 + flap, "l_el": 0.3, "r_sh": -3.05 - flap, "r_el": 0.2,
						"l_hip": -1.15, "l_knee": 0.25, "r_hip": -1.3, "r_knee": 0.1, "drop": -60.0}, 9.0)
				elif velocity.y < 0.0:
					rig.set_pose({"lean": 0.1, "head": 0.0, "l_sh": -0.5, "l_el": 0.6, "r_sh": 1.1, "r_el": 0.7, "l_hip": 0.95, "l_knee": 1.6, "r_hip": 0.15, "r_knee": 0.55, "drop": 0.0}, 14.0)
				else:
					rig.set_pose({"lean": -0.05, "head": 0.1, "l_sh": 1.7, "l_el": 0.5, "r_sh": 1.4, "r_el": 0.6, "l_hip": 0.35, "l_knee": 0.4, "r_hip": -0.1, "r_knee": 0.6, "drop": 0.0}, 8.0)
			elif absf(velocity.x) > 40.0:
				var s: float = sin(walk_phase)
				var c: float = cos(walk_phase)
				if crouching:
					# sigilo en marcha: agazapado, pasos cortos y brazos recogidos
					rig.set_pose({"lean": 0.72, "head": -0.5, "l_sh": -0.45 - s * 0.15, "l_el": 1.0, "r_sh": -0.1 + s * 0.15, "r_el": 0.2,
						"l_hip": 0.75 - s * 0.25, "l_knee": 2.15 + maxf(0.0, -c) * 0.3, "r_hip": 1.1 + s * 0.25, "r_knee": 2.2 + maxf(0.0, c) * 0.3, "drop": 0.0}, 16.0)
				elif running:
					rig.set_pose({"lean": 0.3, "head": -0.15, "l_sh": -0.8 * s, "l_el": 1.4, "r_sh": 0.8 * s, "r_el": 1.4, "l_hip": 0.15 + s * 0.85, "l_knee": 0.25 + maxf(0.0, -c) * 1.4, "r_hip": 0.15 - s * 0.85, "r_knee": 0.25 + maxf(0.0, c) * 1.4, "drop": 0.0}, 22.0)
				else:
					rig.set_pose({"lean": 0.1 + in_combat_stance * 0.1, "head": -0.05, "l_sh": -0.4 * s, "l_el": 0.4, "r_sh": 0.4 * s, "r_el": 0.4, "l_hip": 0.05 + s * 0.48, "l_knee": 0.1 + maxf(0.0, -c) * 0.75, "r_hip": 0.05 - s * 0.48, "r_knee": 0.1 + maxf(0.0, c) * 0.75, "drop": 0.0}, 20.0)
			elif crouching:
				# sigilo: centro de gravedad bajo, torso volcado hacia delante, rodilla
				# trasera casi en el suelo y la mano lejana apoyada para equilibrarse
				var br: float = sin(t * 1.6) * 0.015
				rig.set_pose({"lean": 0.78 + br, "head": -0.53, "l_sh": -0.63, "l_el": 0.25, "r_sh": -0.1, "r_el": 0.2,
					"l_hip": 0.75, "l_knee": 2.15, "r_hip": 1.1, "r_knee": 2.2, "drop": 0.0}, 12.0)
			else:
				var b: float = sin(t * 2.0) * 0.02
				var idle := {"lean": 0.05 + b, "head": -0.02, "l_sh": -0.12, "l_el": 0.3, "r_sh": 0.1, "r_el": 0.4, "l_hip": 0.1, "l_knee": 0.12, "r_hip": -0.08, "r_knee": 0.08, "drop": 0.0}
				var guard := {"lean": 0.2 + b, "head": -0.1, "l_sh": 0.55, "l_el": 1.9, "r_sh": 0.35, "r_el": 2.1, "l_hip": 0.38, "l_knee": 0.5, "r_hip": -0.28, "r_knee": 0.35, "drop": 0.0}
				rig.set_pose(_blend(idle, guard, in_combat_stance), 10.0)
		S.ATTACK:
			var wind: bool = state_time < atk_hit_time * 0.6
			if atk_heavy:
				if wind:
					# carga: codo abierto y brazo separado de la capucha para un golpe con más recorrido
					rig.set_pose({"lean": -0.05, "head": 0.0, "r_sh": 2.55, "r_el": 1.0, "l_sh": 0.6, "l_el": 1.4, "l_hip": 0.4, "l_knee": 0.5, "r_hip": -0.3, "r_knee": 0.3}, 24.0)
				else:
					rig.set_pose({"lean": 0.55, "head": -0.2, "r_sh": 1.05, "r_el": 0.15, "l_sh": -0.3, "l_el": 0.8, "l_hip": 0.75, "l_knee": 0.85, "r_hip": -0.45, "r_knee": 0.2}, 30.0)
			else:
				match atk_chain:
					0:
						if wind:
							rig.set_pose({"lean": 0.1, "r_sh": -0.25, "r_el": 2.1, "l_sh": 0.5, "l_el": 1.8}, 30.0)
						else:
							rig.set_pose({"lean": 0.32, "r_sh": 1.55, "r_el": 0.05, "l_sh": 0.35, "l_el": 1.9, "l_hip": 0.5, "l_knee": 0.45, "r_hip": -0.35, "r_knee": 0.25}, 34.0)
					1:
						if wind:
							rig.set_pose({"lean": 0.05, "l_sh": -0.3, "l_el": 2.0, "r_sh": 0.6, "r_el": 1.8}, 30.0)
						else:
							rig.set_pose({"lean": 0.38, "l_sh": 1.6, "l_el": 0.05, "r_sh": 0.2, "r_el": 2.0, "l_hip": 0.45, "l_knee": 0.4, "r_hip": -0.3, "r_knee": 0.2}, 34.0)
					_:
						if wind:
							rig.set_pose({"lean": -0.1, "r_hip": 0.9, "r_knee": 1.6, "l_hip": -0.1, "l_knee": 0.2, "l_sh": 0.8, "r_sh": -0.4}, 30.0)
						else:
							rig.set_pose({"lean": -0.25, "r_hip": 1.75, "r_knee": 0.1, "l_hip": -0.25, "l_knee": 0.25, "l_sh": 1.0, "l_el": 0.8, "r_sh": -0.6, "r_el": 0.5}, 34.0)
		S.COUNTER:
			if state_time < 0.1:
				rig.set_pose({"lean": -0.1, "l_sh": 1.9, "l_el": 1.7, "r_sh": 0.4, "r_el": 2.0, "l_hip": 0.3, "l_knee": 0.4, "r_hip": -0.2, "r_knee": 0.3}, 40.0)
			else:
				rig.set_pose({"lean": 0.45, "r_sh": 1.6, "r_el": 0.0, "l_sh": 1.2, "l_el": 1.2, "l_hip": 0.6, "l_knee": 0.6, "r_hip": -0.4, "r_knee": 0.25}, 34.0)
		S.DODGE:
			rig.set_pose({"lean": 0.9, "head": -0.4, "l_sh": 0.9, "l_el": 1.9, "r_sh": 0.7, "r_el": 2.0, "l_hip": 1.7, "l_knee": 2.5, "r_hip": 1.5, "r_knee": 2.4}, 30.0)
		S.HURT, S.STAGGER:
			rig.set_pose({"lean": -0.35, "head": -0.35, "l_sh": -0.6, "l_el": 0.5, "r_sh": 0.4, "r_el": 0.6, "l_hip": -0.2, "l_knee": 0.35, "r_hip": 0.15, "r_knee": 0.3}, 20.0)
		S.TAKEDOWN:
			var ph: int = int(state_time / 0.18) % 2
			if takedown_from_air and state_time < 0.42:
				rig.set_pose({"lean": 0.6, "head": -0.3, "l_sh": 1.7, "l_el": 0.4, "r_sh": 1.5, "r_el": 0.5, "l_hip": 1.1, "l_knee": 1.8, "r_hip": 0.6, "r_knee": 1.2}, 20.0)
			elif ph == 0:
				rig.set_pose({"lean": 0.55, "head": -0.2, "l_sh": 1.2, "l_el": 0.9, "r_sh": 1.0, "r_el": 1.5, "l_hip": 0.7, "l_knee": 1.0, "r_hip": -0.15, "r_knee": 0.4}, 24.0)
			else:
				rig.set_pose({"lean": 0.7, "head": -0.3, "l_sh": 1.1, "l_el": 1.0, "r_sh": 1.4, "r_el": 0.2, "l_hip": 0.8, "l_knee": 1.2, "r_hip": -0.2, "r_knee": 0.4}, 24.0)
		S.PERCH:
			var b2: float = sin(t * 1.5) * 0.03
			rig.set_pose({"lean": 0.55 + b2, "head": 0.25, "l_sh": 0.95, "l_el": 0.8, "r_sh": 0.6, "r_el": 1.1, "l_hip": 1.75, "l_knee": 2.7, "r_hip": 1.45, "r_knee": 2.5, "drop": 0.0}, 10.0)
		S.GRAPPLE:
			# lanzamiento de la batgarra: brazo adelantado (no pegado a la capucha),
			# codo algo abierto y el torso cargando hacia delante
			rig.set_pose({"lean": 0.08, "head": -0.3, "r_sh": 2.5, "r_el": 0.45, "l_sh": -0.5, "l_el": 0.7, "l_hip": 0.4, "l_knee": 0.6, "r_hip": -0.05, "r_knee": 0.3}, 22.0)
		S.THROW:
			if state_time < 0.08:
				rig.set_pose({"lean": -0.05, "r_sh": -0.7, "r_el": 1.6, "l_sh": 1.0, "l_el": 0.3}, 40.0)
			else:
				rig.set_pose({"lean": 0.25, "r_sh": 1.45, "r_el": 0.1, "l_sh": -0.3, "l_el": 0.6, "l_hip": 0.4, "l_knee": 0.4, "r_hip": -0.25, "r_knee": 0.2}, 34.0)
		S.CLIMB:
			var cp: float = sin(state_time * 16.0)
			if climb_ladder:
				rig.set_pose({"lean": 0.08, "head": -0.3, "l_sh": 2.6 + cp * 0.35, "l_el": 0.5, "r_sh": 2.6 - cp * 0.35, "r_el": 0.5, "l_hip": 0.6 + cp * 0.4, "l_knee": 1.1, "r_hip": 0.6 - cp * 0.4, "r_knee": 1.1, "drop": 0.0}, 18.0)
			elif state_time < climb_dur * 0.5:
				rig.set_pose({"lean": 0.25, "head": -0.4, "l_sh": 2.7, "l_el": 0.3, "r_sh": 2.5, "r_el": 0.4, "l_hip": 0.4, "l_knee": 0.9, "r_hip": 0.1, "r_knee": 0.5, "drop": 0.0}, 20.0)
			else:
				rig.set_pose({"lean": 0.6, "head": -0.1, "l_sh": 0.9, "l_el": 1.4, "r_sh": 0.7, "r_el": 1.5, "l_hip": 1.3, "l_knee": 1.9, "r_hip": 0.5, "r_knee": 0.9, "drop": 0.0}, 20.0)
		S.SLIDE:
			# deslizamiento: recostado hacia atrás, pierna delantera estirada y
			# la mano trasera rozando el suelo
			rig.set_pose({"lean": -1.0, "head": 0.55, "l_sh": 0.3, "l_el": -0.2, "r_sh": 2.2, "r_el": 0.3,
				"l_hip": 1.3, "l_knee": 2.4, "r_hip": 1.45, "r_knee": 0.1, "drop": 0.0}, 26.0)
		S.SCAN:
			rig.set_pose({"lean": 0.25, "head": 0.4, "r_sh": 1.2, "r_el": 1.6, "l_sh": 0.2, "l_el": 0.6, "l_hip": 0.6, "l_knee": 1.0, "r_hip": 0.1, "r_knee": 0.4}, 10.0)
		S.DEAD:
			rig.set_pose({"lean": -0.3, "head": -0.4, "l_sh": 1.0, "r_sh": 0.6, "l_hip": 0.2, "r_hip": -0.1, "l_knee": 0.4, "r_knee": 0.2}, 6.0)
			rig.root_rot = lerpf(rig.root_rot, -facing * PI * 0.5, delta * 5.0)
			rig.root_offset = rig.root_offset.lerp(Vector2(0, 62), delta * 5.0)
			return
		S.LOCKED:
			if cine_pose == "walk":
				# cadencia según el avance real y la zancada del rig: sin patinar
				var cine_v: float = absf(global_position.x - _cine_last_x) / maxf(delta, 0.0001)
				walk_phase += delta * cine_v * PI / _stride()
				rig.set_pose(HumanRig.walk_pose(walk_phase, clampf(cine_v / 90.0, 0.35, 1.0)), 16.0)
			elif cine_pose != "":
				rig.set_pose(HumanRig.named_pose(cine_pose, t), 6.0)
				if HumanRig.is_lying(cine_pose):
					rig.root_rot = lerpf(rig.root_rot, -facing * PI * 0.5, delta * 4.0)
					rig.root_offset = rig.root_offset.lerp(Vector2(0, 58.0 * rig.size_mul), delta * 4.0)
					return
			else:
				rig.set_pose({"lean": 0.05, "head": 0.05, "l_sh": -0.1, "l_el": 0.3, "r_sh": 0.1, "r_el": 0.35, "l_hip": 0.1, "l_knee": 0.1, "r_hip": -0.08, "r_knee": 0.08}, 8.0)
	if wounded and state in [S.NORMAL, S.STAGGER, S.CLIMB] and not crouching:
		# la mano derecha aprieta la herida del hombro izquierdo; el brazo izquierdo cuelga
		var lb: float = sin(walk_phase) * 0.04
		rig.set_pose({"lean": 0.2 + lb, "head": 0.12, "r_sh": 0.85, "r_el": 2.45, "l_sh": 0.1 + lb, "l_el": 0.15}, 12.0)
	if state != S.DODGE and state != S.DEAD:
		rig.root_rot = lerpf(rig.root_rot, 0.0, delta * 12.0)
		# en el planeo, ligera oscilación vertical con el viento
		var bob := Vector2(0.0, sin(t * 2.4) * 5.0) if (gliding and state == S.NORMAL) else Vector2.ZERO
		rig.root_offset = rig.root_offset.lerp(bob, delta * 10.0)
	_cine_last_x = global_position.x


## Longitud de zancada del rig (avance por medio ciclo de paso).
func _stride() -> float:
	return maxf(2.0 * (rig.thigh + rig.shin) * sin(0.45) * rig.size_mul, 20.0)


func _blend(a: Dictionary, b: Dictionary, k: float) -> Dictionary:
	var out := {}
	for key in a.keys():
		out[key] = lerpf(float(a[key]), float(b.get(key, a[key])), k)
	return out


func _process(delta: float) -> void:
	_update_grapple_target(delta)
	queue_redraw()


func _draw() -> void:
	# cable de la batgarra
	if state == S.GRAPPLE and grapple_point != null:
		var hand: Vector2 = to_local(rig.joint_global("r_hand"))
		var tgt: Vector2 = to_local(grapple_point.call("land_position"))
		var k: float = clampf(state_time / 0.12, 0.0, 1.0)
		var tip: Vector2 = hand.lerp(tgt, k)
		draw_line(hand, tip, Color(0.75, 0.8, 0.86, 0.9), 2.0, true)
		draw_circle(tip, 4.0, Color(0.8, 0.85, 0.9))
	# tirón de la Batgarra contra un enemigo
	if state == S.THROW and pull_target != null and is_instance_valid(pull_target) and state_time < 0.3:
		var hand2: Vector2 = to_local(rig.joint_global("r_hand"))
		var tgt2: Vector2 = to_local(pull_target.call("aim_point") if pull_target.has_method("aim_point") else pull_target.global_position + Vector2(0, -110))
		var k2: float = clampf(state_time / 0.08, 0.0, 1.0)
		draw_line(hand2, hand2.lerp(tgt2, k2), Color(0.75, 0.8, 0.86, 0.9), 2.0, true)
	if grapple_target != null and is_instance_valid(grapple_target):
		_draw_grapple_reticle(to_local(grapple_target.call("land_position")))
	# anillo de escaneo
	if state == S.SCAN and scan_progress > 0.0:
		var c := Vector2(0, -230)
		draw_arc(c, 26.0, 0.0, TAU, 40, Color(0.56, 0.7, 0.77, 0.25), 4.0, true)
		draw_arc(c, 26.0, -PI * 0.5, -PI * 0.5 + TAU * scan_progress, 40, Color("#C9A24B"), 4.0, true)


## Retícula sutil sobre el anclaje frontal al que saldría disparada la Batgarra:
## cuatro esquinas de acero que se cierran al fijar el objetivo, punto dorado y
## una flecha diminuta que indica el lado del avance.
func _draw_grapple_reticle(c: Vector2) -> void:
	var steel := Color(0.56, 0.7, 0.77)
	var gold := Color("#C9A24B")
	var lock: float = clampf(_reticle_t / 0.18, 0.0, 1.0)
	var pulse: float = 0.5 + 0.5 * sin(_reticle_t * 5.0)
	var r: float = lerpf(30.0, 17.0, lock) + pulse * 2.0
	var arm: float = 7.0
	var a: float = 0.35 + 0.35 * lock
	for sx in [-1.0, 1.0]:
		for sy in [-1.0, 1.0]:
			var k := c + Vector2(sx * r, sy * r)
			draw_line(k, k - Vector2(sx * arm, 0), Color(steel.r, steel.g, steel.b, a), 2.0, true)
			draw_line(k, k - Vector2(0, sy * arm), Color(steel.r, steel.g, steel.b, a), 2.0, true)
	draw_circle(c, 3.0, Color(gold.r, gold.g, gold.b, 0.55 + 0.35 * pulse))
	# chevron hacia el lado en el que mira Batman
	var f: float = float(facing)
	var t := c + Vector2(f * (r + 10.0), 0)
	draw_polyline(PackedVector2Array([t + Vector2(-f * 4.0, -5), t, t + Vector2(-f * 4.0, 5)]), Color(gold.r, gold.g, gold.b, 0.45 * lock), 1.6, true)
