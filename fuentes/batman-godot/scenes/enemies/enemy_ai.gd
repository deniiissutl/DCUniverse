class_name Thug
extends CharacterBody2D
## EnemyAI — patrulla, sospecha, investigación, búsqueda, combate coordinado,
## aturdimiento, miedo progresivo y descubrimiento de compañeros caídos.

signal enemy_neutralized(silent: bool)
signal alerted

enum Kind { THUG, BRUTE, ARMED }
enum St { PATROL, WAIT, SUSPICIOUS, INVESTIGATE, SEARCH, COMBAT, STUNNED, TAKEDOWN, KO }

const GRAVITY := 2050.0

const BARKS := {
	"idle": ["Esta lluvia no va a parar nunca.", "Cobblepot paga tarde, como siempre.", "Dicen que hay un murciélago cazando en los tejados.", "Odio este barrio.", "¿Cuánto falta para el cambio de turno?"],
	"suspicious": ["¿Hola?", "¿Quién anda ahí?", "He visto algo…", "¿Eh?"],
	"alert": ["¡Ahí está!", "¡Es él! ¡A por él!", "¡Todos aquí!", "¡Lo tengo!"],
	"body": ["¡Han tumbado a uno!", "¡Está inconsciente! ¡Atentos!", "¡Eh! ¡Despierta!"],
	"nervous": ["No me gusta esto…", "Vigilad los tejados.", "Quédate cerca, ¿vale?", "Algo nos está cazando."],
	"terrified": ["¡Aléjate de mí!", "¡No… no es humano!", "¡No quiero acabar como ellos!"],
	"search": ["Se ha esfumado.", "Revisad las sombras.", "Sé que sigues aquí."],
	"lost": ["Nada. Volved a vuestros puestos.", "Ojos abiertos."],
	"noise": ["¿Qué ha sido eso?", "Voy a echar un vistazo.", "¿Has oído eso?"],
	"power": ["¿Quién ha cortado la luz?", "¡El generador! ¡Id a mirar!"],
	"blast": ["¡¿Qué demonios ha sido eso?!", "¡Explosión en el lateral!"],
}

@export var kind: Kind = Kind.THUG
@export var enemy_id: String = ""
@export var display_name: String = ""
@export var patrol_min: float = -200.0
@export var patrol_max: float = 200.0
@export var post: bool = false
@export var post_facing: int = 1
@export var group_tag: String = ""
## Aspecto con nombre (HumanRig.LOOKS: "league", "ducard"…); vacío = matón de Cobblepot.
@export var look: String = ""
## Arma cuerpo a cuerpo: "" (puños), "knife", "pipe" o "bat".
@export var weapon: String = ""

## Frases del enemigo; se puede sustituir (p. ej. discípulos de la Liga).
var barks: Dictionary = BARKS

var rig: ThugRig
var st: int = St.PATROL
var st_time: float = 0.0
var facing: int = 1
var hp: int = 4
var max_hp: int = 4
var start_pos: Vector2
var detect: float = 0.0
var nervous: bool = false
var terrified: bool = false
var discovered: bool = false
var looking_up: float = 0.0
var player: PlayerController = null
var last_seen: Vector2 = Vector2.ZERO
var lost_timer: float = 0.0
var investigate_pos: Vector2 = Vector2.ZERO
var wait_time: float = 0.0
var attack_phase: int = 0
var attack_timer: float = 0.0
var attack_cd: float = 0.8
var has_token: bool = false
var stun_time: float = 0.0
var guard_broken: float = 0.0
var bark_text: String = ""
var bark_time: float = 0.0
var bark_cd: float = 0.0
var aim_time: float = 0.0
var reload: float = 0.0
var disarmed: bool = false
var walk_phase: float = 0.0
var hit_react: float = 0.0
var director: CombatDirector = null
var _rng := RandomNumberGenerator.new()


func _ready() -> void:
	add_to_group("enemies")
	collision_layer = 0
	set_collision_layer_value(3, true)
	collision_mask = 0
	set_collision_mask_value(1, true)
	floor_snap_length = 8.0
	var cs := CollisionShape2D.new()
	var cap := CapsuleShape2D.new()
	cap.radius = 22.0 if kind != Kind.BRUTE else 28.0
	cap.height = 168.0 if kind != Kind.BRUTE else 200.0
	cs.shape = cap
	cs.position = Vector2(0, -cap.height * 0.5)
	add_child(cs)
	_rng.seed = hash(enemy_id + str(global_position))
	if look == "droid":
		rig = DroidRig.new()
	elif look != "":
		var hr := HumanRig.new()
		hr.look_id = look
		rig = hr
	else:
		rig = ThugRig.new()
	rig.setup(int(kind), int(_rng.randi()))
	rig.weapon = weapon
	add_child(rig)
	z_index = 2
	max_hp = 4
	if kind == Kind.BRUTE:
		max_hp = 9
	elif kind == Kind.ARMED:
		max_hp = 3
	hp = max_hp
	start_pos = global_position
	facing = post_facing if post else 1
	_set_st(St.WAIT if post else St.PATROL)
	attack_cd = _rng.randf_range(0.6, 1.4)


func setup_refs(p: PlayerController, d: CombatDirector) -> void:
	player = p
	director = d


func _set_st(s: int) -> void:
	if st == St.COMBAT and s != St.COMBAT:
		_release_token()
		if director != null:
			director.unregister(self)
	st = s
	st_time = 0.0
	attack_phase = 0
	if s == St.COMBAT and director != null:
		director.register(self)


func _release_token() -> void:
	if has_token and director != null:
		director.release(self)
	has_token = false


# ================================================================ bucle

## Límites de navegación (x global): el enemigo nunca los cruza por su
## cuenta. Con avoid_ledges tampoco camina hacia un vacío (tejados, pasarelas).
var nav_min_x: float = -INF
var nav_max_x: float = INF
var avoid_ledges: bool = false
## Un abatido queda inerte al tocar el suelo (los jefes con guion propio no).
var settle_ko: bool = true
## Segundos máximos en St.TAKEDOWN antes de forzar el KO.
const TAKEDOWN_TIMEOUT := 1.6


func _physics_process(delta: float) -> void:
	st_time += delta
	bark_time = maxf(0.0, bark_time - delta)
	bark_cd = maxf(0.0, bark_cd - delta)
	looking_up = maxf(0.0, looking_up - delta)
	hit_react = maxf(0.0, hit_react - delta)
	guard_broken = maxf(0.0, guard_broken - delta)
	terrified = nervous and GameState.fear_level >= 65.0
	if st != St.KO and not is_on_floor():
		velocity.y = minf(velocity.y + GRAVITY * delta, 1500.0)

	match st:
		St.PATROL:
			_st_patrol(delta)
		St.WAIT:
			_st_wait(delta)
		St.SUSPICIOUS:
			_st_suspicious(delta)
		St.INVESTIGATE:
			_st_investigate(delta)
		St.SEARCH:
			_st_search(delta)
		St.COMBAT:
			_st_combat(delta)
		St.STUNNED:
			velocity.x = move_toward(velocity.x, 0.0, 1500.0 * delta)
			stun_time -= delta
			if stun_time <= 0.0:
				_set_st(St.COMBAT)
		St.TAKEDOWN:
			velocity.x = 0.0
			# red de seguridad: si el derribo no se completó (Batman fue
			# interrumpido o desapareció), el enemigo queda abatido igualmente
			if st_time > TAKEDOWN_TIMEOUT:
				knockout(true)
		St.KO:
			velocity.x = move_toward(velocity.x, 0.0, 1200.0 * delta)
			if not is_on_floor():
				velocity.y = minf(velocity.y + GRAVITY * delta, 1500.0)
			elif settle_ko and st_time > 1.2:
				# abatido y en el suelo: queda inerte en su sitio (sin física ni
				# máquina de estados) hasta que un reinicio explícito lo reviva
				velocity = Vector2.ZERO
				_update_pose(delta)
				set_physics_process(false)
				return
	if st != St.KO:
		_apply_nav_limits()
	move_and_slide()
	if st in [St.PATROL, St.WAIT, St.SUSPICIOUS, St.INVESTIGATE, St.SEARCH]:
		_perceive(delta)
		_look_for_bodies()
	_update_pose(delta)
	queue_redraw()


# ================================================================ percepción

func _can_see_player() -> bool:
	if player == null or not is_instance_valid(player):
		return false
	if player.state == PlayerController.S.DEAD:
		return false
	var vis: float = player.get_visibility()
	if vis <= 0.01:
		return false
	var eye: Vector2 = global_position + Vector2(facing * 10.0, -150.0)
	var target: Vector2 = player.chest_position()
	var d: Vector2 = target - eye
	var base_range: float = 560.0
	if nervous:
		base_range = 720.0
	var rng: float = base_range * vis
	if player.is_on_perch():
		# solo quien mira hacia arriba puede ver una atalaya
		if looking_up <= 0.0 or absf(d.x) > 240.0:
			return false
		rng = 520.0
	elif d.y < -280.0 and looking_up <= 0.0:
		return false
	if d.x * facing < -30.0:
		# a la espalda: solo muy cerca y si no está agachado
		if d.length() > 70.0 or player.crouching:
			return false
	if d.length() > rng:
		return false
	return _line_clear(eye, target)


func _line_clear(a: Vector2, b: Vector2) -> bool:
	var space: PhysicsDirectSpaceState2D = get_world_2d().direct_space_state
	var q := PhysicsRayQueryParameters2D.create(a, b, 1)
	q.exclude = [get_rid()]
	var hit: Dictionary = space.intersect_ray(q)
	return hit.is_empty()


func _perceive(delta: float) -> void:
	if _can_see_player():
		var dist: float = global_position.distance_to(player.global_position)
		var rate: float = 1.1 + clampf(1.0 - dist / 600.0, 0.0, 1.0) * 2.6
		if nervous:
			rate *= 1.35
		rate *= maxf(player.get_visibility(), 0.25)
		var before: float = detect
		detect = minf(1.0, detect + rate * delta)
		last_seen = player.global_position
		if detect >= 1.0:
			go_combat(true)
			return
		if detect > 0.32 and before <= 0.32:
			AudioManager.play("detect", global_position, -8.0)
		if detect > 0.32 and st != St.SUSPICIOUS:
			_set_st(St.SUSPICIOUS)
			bark("suspicious")
	else:
		detect = maxf(0.0, detect - delta * 0.35)


func _look_for_bodies() -> void:
	if st == St.SUSPICIOUS:
		return
	for e in get_tree().get_nodes_in_group("enemies"):
		var o: Thug = e
		if o == self or o.st != St.KO or o.discovered:
			continue
		var d: Vector2 = o.global_position - global_position
		if absf(d.x) > 520.0 or absf(d.y) > 200.0 or d.x * facing < 0.0:
			continue
		if not _line_clear(global_position + Vector2(0, -150), o.global_position + Vector2(0, -30)):
			continue
		o.discovered = true
		investigate_pos = o.global_position
		_set_st(St.INVESTIGATE)
		bark("body")
		AudioManager.play("alert", global_position, -6.0)
		get_tree().call_group("enemies", "become_nervous", global_position)
		GameState.add_fear(6.0)
		return


func hear_noise(pos: Vector2, radius: float, source: String = "") -> void:
	if st in [St.KO, St.TAKEDOWN, St.STUNNED, St.COMBAT]:
		return
	if global_position.distance_to(pos) > radius:
		return
	investigate_pos = Vector2(pos.x, global_position.y)
	if st != St.INVESTIGATE:
		_set_st(St.INVESTIGATE)
		if source == "apagón":
			bark("power")
		elif source == "explosión":
			bark("blast")
			nervous = true
		else:
			bark("noise")


func become_nervous(_from: Vector2) -> void:
	if st == St.KO:
		return
	if not nervous:
		nervous = true
		if st in [St.PATROL, St.WAIT] and _rng.randf() < 0.6:
			bark("nervous")


func go_combat(spread: bool) -> void:
	if st in [St.KO, St.TAKEDOWN]:
		return
	if st != St.COMBAT:
		var was_combat: bool = st == St.COMBAT
		_set_st(St.COMBAT)
		detect = 1.0
		lost_timer = 0.0
		if not was_combat:
			bark("terrified" if terrified else "alert")
			alerted.emit()
			GameState.stats["alerts"] = int(GameState.stats["alerts"]) + 1
	if spread:
		AudioManager.play("alert", global_position, -4.0)
		for e in get_tree().get_nodes_in_group("enemies"):
			var o: Thug = e
			if o != self and o.st != St.KO and o.global_position.distance_to(global_position) < 950.0:
				o.call_deferred("go_combat", false)


# ================================================================ estados

func _st_patrol(delta: float) -> void:
	var spd: float = 95.0 * (1.2 if nervous else 1.0)
	var lo: float = start_pos.x + patrol_min
	var hi: float = start_pos.x + patrol_max
	velocity.x = facing * spd
	walk_phase += delta * spd / 30.0
	if (facing > 0 and global_position.x >= hi) or (facing < 0 and global_position.x <= lo) or is_on_wall():
		wait_time = _rng.randf_range(0.7, 1.4) if nervous else _rng.randf_range(1.4, 2.6)
		_set_st(St.WAIT)
	if nervous and _rng.randf() < delta * 0.25:
		looking_up = 1.4
	if bark_cd <= 0.0 and _rng.randf() < delta * 0.03:
		bark("nervous" if nervous else "idle")


func _st_wait(delta: float) -> void:
	velocity.x = move_toward(velocity.x, 0.0, 1200.0 * delta)
	if post:
		# vigía fijo: mira alrededor periódicamente
		if st_time > 3.2:
			facing = -facing
			st_time = 0.0
			if nervous:
				looking_up = 1.2
		if bark_cd <= 0.0 and _rng.randf() < delta * 0.03:
			bark("nervous" if nervous else "idle")
		return
	if st_time > wait_time:
		facing = -facing
		if nervous:
			looking_up = 1.0
		_set_st(St.PATROL)


func _st_suspicious(delta: float) -> void:
	velocity.x = move_toward(velocity.x, 0.0, 1200.0 * delta)
	if last_seen != Vector2.ZERO:
		facing = 1 if last_seen.x > global_position.x else -1
	if detect <= 0.05 and st_time > 1.0:
		investigate_pos = last_seen
		_set_st(St.INVESTIGATE)
	elif st_time > 1.8 and detect < 0.6:
		investigate_pos = last_seen
		_set_st(St.INVESTIGATE)


func _st_investigate(delta: float) -> void:
	var dx: float = investigate_pos.x - global_position.x
	if absf(dx) > 30.0 and st_time < 9.0 and not is_on_wall():
		facing = 1 if dx > 0.0 else -1
		velocity.x = facing * 150.0
		walk_phase += delta * 150.0 / 30.0
	else:
		velocity.x = 0.0
		_set_st(St.SEARCH)
		bark("search")


func _st_search(delta: float) -> void:
	velocity.x = move_toward(velocity.x, 0.0, 1200.0 * delta)
	if int(st_time / 1.1) % 2 == 1:
		facing = -1 if int(st_time / 2.2) % 2 == 0 else 1
	if int(st_time * 2.0) % 5 == 0:
		looking_up = 0.4
	if st_time > 5.0:
		bark("lost")
		nervous = true
		_set_st(St.PATROL)
		facing = 1 if start_pos.x > global_position.x else -1


func _st_combat(delta: float) -> void:
	if player == null or not is_instance_valid(player) or player.state == PlayerController.S.DEAD:
		velocity.x = 0.0
		return
	attack_cd = maxf(0.0, attack_cd - delta)
	reload = maxf(0.0, reload - delta)
	var p: Vector2 = player.global_position
	var dx: float = p.x - global_position.x
	var dist: float = absf(dx)
	var seen: bool = player.get_visibility() > 0.05 and _line_clear(global_position + Vector2(0, -150), player.chest_position())
	var unreachable: bool = (global_position.y - p.y) > 170.0
	if seen and not unreachable:
		lost_timer = 0.0
		last_seen = p
	else:
		lost_timer += delta
		if lost_timer > (2.5 if player.get_visibility() <= 0.05 else 5.0):
			investigate_pos = last_seen
			_set_st(St.SEARCH)
			bark("search")
			return
	if attack_phase == 0:
		facing = 1 if dx > 0.0 else -1

	var is_gunner: bool = kind == Kind.ARMED and not disarmed
	if attack_phase != 0:
		_process_attack(delta, dist)
		return

	if is_gunner and dist > 170.0:
		# mantener distancia y apuntar
		var want: float = 0.0
		if dist < 380.0:
			want = -facing * 160.0
		elif dist > 700.0:
			want = facing * 170.0
		velocity.x = move_toward(velocity.x, want, 900.0 * delta)
		walk_phase += delta * absf(velocity.x) / 30.0
		if seen and reload <= 0.0:
			aim_time += delta
			if aim_time > (1.1 if not terrified else 1.5):
				_fire()
		else:
			aim_time = maxf(0.0, aim_time - delta * 2.0)
		return
	aim_time = 0.0

	if unreachable:
		velocity.x = move_toward(velocity.x, facing * 120.0 if dist > 60.0 else 0.0, 900.0 * delta)
		if bark_cd <= 0.0:
			bark_text = "¡Baja aquí si te atreves!"
			bark_time = 2.0
			bark_cd = 6.0
		return

	if not has_token and attack_cd <= 0.0 and director != null:
		has_token = director.request_token(self)
	var slot_x: float
	if has_token:
		slot_x = p.x - facing * 82.0
	else:
		slot_x = p.x + (director.slot_offset(self, p.x) if director != null else -facing * 240.0)
	var mdx: float = slot_x - global_position.x
	var spd: float = 230.0 if not terrified else 170.0
	if kind == Kind.BRUTE:
		spd = 170.0
	if absf(mdx) > 18.0:
		velocity.x = move_toward(velocity.x, signf(mdx) * spd, 1400.0 * delta)
		walk_phase += delta * absf(velocity.x) / 30.0
	else:
		velocity.x = move_toward(velocity.x, 0.0, 1400.0 * delta)
	if has_token and dist < 118.0 and attack_cd <= 0.0:
		attack_phase = 1
		attack_timer = 0.0


func _windup_time() -> float:
	var w: float = 0.62
	match weapon:
		"knife":
			w = 0.5
		"pipe":
			w = 0.68
		"bat":
			w = 0.78
	if kind == Kind.BRUTE:
		w = 0.8
	if terrified:
		w += 0.22
	return w


func _process_attack(delta: float, dist: float) -> void:
	attack_timer += delta
	velocity.x = move_toward(velocity.x, 0.0, 1600.0 * delta)
	match attack_phase:
		1:
			if attack_timer >= _windup_time():
				attack_phase = 2
				attack_timer = 0.0
				velocity.x = facing * 260.0
		2:
			if attack_timer >= 0.08:
				if dist < 135.0 and absf(player.global_position.y - global_position.y) < 90.0:
					var dmg: int = 12
					match weapon:
						"knife":
							dmg = 14
						"pipe":
							dmg = 16
						"bat":
							dmg = 18
					if kind == Kind.BRUTE:
						dmg = 22
					player.receive_attack(dmg, self, "melee")
				AudioManager.play("whoosh", global_position, -8.0)
				attack_phase = 3
				attack_timer = 0.0
		3:
			if attack_timer >= 0.45:
				attack_phase = 0
				attack_cd = _rng.randf_range(1.0, 1.9)
				_release_token()


func _fire() -> void:
	aim_time = 0.0
	reload = 1.8
	var muzzle: Vector2 = rig.joint_global("r_hand") + Vector2(facing * 24.0, 0)
	AudioManager.play("gunshot", global_position)
	GameState.shake(3.0, 0.1)
	FX.burst(get_parent(), muzzle, Color(1.0, 0.8, 0.4), 8, 300.0, 0.12, 4.0, 0.0)
	GameState.make_noise(global_position, 900.0, "disparo")
	var hit_chance: float = 0.85 if not terrified else 0.45
	if _rng.randf() < hit_chance and _line_clear(muzzle, player.chest_position()):
		player.receive_attack(18, self, "bullet")


# ================================================================ recepción de golpes

func is_hittable() -> bool:
	return st != St.KO and st != St.TAKEDOWN


func is_down() -> bool:
	return st == St.KO


func is_in_combat() -> bool:
	return st == St.COMBAT or st == St.STUNNED


func is_telegraphing() -> bool:
	return st == St.COMBAT and attack_phase == 1


func can_be_silent_takedown(p: Node2D) -> bool:
	if st == St.STUNNED:
		return true
	if not st in [St.PATROL, St.WAIT, St.INVESTIGATE, St.SEARCH, St.SUSPICIOUS]:
		return false
	if st == St.SUSPICIOUS and detect > 0.7:
		return false
	var behind: bool = (p.global_position.x - global_position.x) * facing < 15.0
	return behind


func can_be_drop_takedown() -> bool:
	return st in [St.PATROL, St.WAIT, St.INVESTIGATE, St.SEARCH, St.SUSPICIOUS, St.STUNNED]


func take_hit(dmg: int, hit_kind: String, from_dir: int) -> String:
	if not is_hittable():
		return "none"
	# el acorazado bloquea golpes rápidos frontales
	if kind == Kind.BRUTE and hit_kind == "light" and st != St.STUNNED and guard_broken <= 0.0:
		facing = -from_dir
		rig.flash = 0.4
		if st != St.COMBAT:
			go_combat(true)
		bark_text = "¡Ja! ¿Eso es todo?"
		bark_time = 1.2
		return "blocked"
	if kind == Kind.ARMED and not disarmed and (hit_kind == "heavy" or hit_kind == "counter"):
		disarmed = true
		rig.has_gun = false
		FX.sparks(get_parent(), global_position + Vector2(0, -100))
	if kind == Kind.BRUTE and (hit_kind == "heavy" or hit_kind == "counter"):
		guard_broken = 2.2
	hp -= dmg
	rig.flash = 1.0
	hit_react = 0.22
	attack_phase = 0
	_release_token()
	velocity.x = from_dir * (260.0 if hit_kind != "heavy" else 420.0)
	if hp <= 0:
		knockout(false)
		return "ko"
	if hit_kind == "stun" or hit_kind == "glide":
		stun(2.4 if hit_kind == "stun" else 1.6)
	elif st != St.COMBAT and st != St.STUNNED:
		go_combat(true)
	elif hit_kind == "heavy" and kind == Kind.BRUTE:
		stun(1.4)
	return "hit"


func stun(t: float) -> void:
	if st == St.KO:
		return
	if st != St.COMBAT and st != St.STUNNED:
		go_combat(true)
	_release_token()
	_set_st(St.STUNNED)
	stun_time = t
	if kind == Kind.BRUTE:
		guard_broken = t + 0.6


func countered() -> void:
	attack_phase = 0
	_release_token()
	attack_cd = 1.2


func begin_takedown(_p: Node2D) -> void:
	_set_st(St.TAKEDOWN)
	velocity = Vector2.ZERO


func knockout(silent: bool) -> void:
	if st == St.KO:
		return
	_set_st(St.KO)
	discovered = false
	attack_phase = 0
	_release_token()   # el turno de ataque del director queda libre
	velocity.x = 0.0
	velocity.y = -120.0
	set_collision_layer_value(3, false)
	GameState.mark_ko(enemy_id)
	GameState.stats["takedowns"] = int(GameState.stats["takedowns"]) + 1
	enemy_neutralized.emit(silent)
	# los supervivientes se ponen nerviosos si quedan pocos
	var alive: int = 0
	for e in get_tree().get_nodes_in_group("enemies"):
		if e != self and not (e as Thug).is_down():
			alive += 1
	if not silent:
		GameState.add_fear(4.0)


func _apply_nav_limits() -> void:
	if (global_position.x <= nav_min_x and velocity.x < 0.0) or (global_position.x >= nav_max_x and velocity.x > 0.0):
		velocity.x = 0.0
	if avoid_ledges and is_on_floor() and absf(velocity.x) > 1.0:
		var ahead: Vector2 = global_position + Vector2(signf(velocity.x) * 46.0, -10.0)
		var q := PhysicsRayQueryParameters2D.create(ahead, ahead + Vector2(0, 90.0), collision_mask)
		if get_world_2d().direct_space_state.intersect_ray(q).is_empty():
			velocity.x = 0.0


## Saca al enemigo de la partida al instante (cae en el ácido): queda abatido,
## sin colisiones ni física, y se desvanece.
func dissolve() -> void:
	if not visible or modulate.a < 0.99:
		return
	if st != St.KO:
		knockout(false)
	set_collision_layer_value(3, false)
	collision_mask = 0
	velocity = Vector2.ZERO
	set_physics_process(false)
	var t := create_tween()
	t.tween_property(self, "modulate:a", 0.0, 0.6)
	t.tween_callback(hide)


func set_ko_immediate() -> void:
	st = St.KO
	discovered = true
	set_collision_layer_value(3, false)
	rig.root_rot = -PI * 0.5 * facing
	rig.root_offset = Vector2(0, 64)


func reset_to_start() -> void:
	if st == St.KO:
		return
	global_position = start_pos
	velocity = Vector2.ZERO
	detect = 0.0
	hp = max_hp
	facing = post_facing if post else 1
	_set_st(St.WAIT if post else St.PATROL)


## Reinicio completo (incluso si estaba KO): pruebas que se repiten desde cero.
func revive_full() -> void:
	if st == St.COMBAT or st == St.STUNNED:
		_set_st(St.WAIT)
	set_physics_process(true)
	set_collision_layer_value(3, true)
	st = St.WAIT
	discovered = false
	nervous = false
	rig.root_rot = 0.0
	rig.root_offset = Vector2.ZERO
	global_position = start_pos
	velocity = Vector2.ZERO
	detect = 0.0
	hp = max_hp
	bark_time = 0.0
	facing = post_facing if post else 1
	_set_st(St.WAIT if post else St.PATROL)


func bark(category: String) -> void:
	if bark_cd > 0.0 and category in ["idle", "nervous"]:
		return
	var arr: Array = barks.get(category, [])
	if arr.is_empty():
		return
	bark_text = arr[_rng.randi() % arr.size()]
	bark_time = 2.4
	bark_cd = 7.0


# ================================================================ poses y dibujo

func _update_pose(_delta: float) -> void:
	rig.facing = facing
	var t: float = Time.get_ticks_msec() / 1000.0 + float(start_pos.x) * 0.01
	rig.jitter = 1.6 if (terrified and st == St.COMBAT) else 0.0
	var show_outline: bool = GameState.detective_mode and st != St.KO
	if show_outline:
		# Visión Detective: todo enemigo consciente en rojo (aturdido, en blanco)
		var oc: Color = DetVision.hi(DetVision.RED)
		if st == St.STUNNED:
			oc = Color(1, 1, 1)
		rig.outline = Color(oc.r, oc.g, oc.b, 0.9)
	else:
		rig.outline = Color(0, 0, 0, 0)
	if st == St.KO:
		rig.set_pose({"lean": 0.0, "head": 0.2, "l_sh": 2.6, "l_el": 0.3, "r_sh": 0.4, "r_el": 0.5, "l_hip": 0.1, "l_knee": 0.4, "r_hip": -0.15, "r_knee": 0.2, "drop": 0.0}, 6.0)
		rig.root_rot = lerpf(rig.root_rot, -PI * 0.5 * facing, 0.12)
		rig.root_offset = rig.root_offset.lerp(Vector2(0, 64), 0.12)
		return
	rig.root_rot = lerpf(rig.root_rot, 0.0, 0.2)
	rig.root_offset = rig.root_offset.lerp(Vector2.ZERO, 0.2)
	if hit_react > 0.0:
		rig.set_pose({"lean": -0.45, "head": -0.4, "l_sh": -0.5, "l_el": 0.6, "r_sh": 0.6, "r_el": 0.8, "l_hip": -0.25, "l_knee": 0.3, "r_hip": 0.2, "r_knee": 0.4}, 30.0)
		return
	match st:
		St.STUNNED:
			var w: float = sin(t * 5.0) * 0.18
			rig.set_pose({"lean": -0.15 + w, "head": 0.4 - w, "l_sh": 0.1, "l_el": 0.1, "r_sh": -0.1, "r_el": 0.2, "l_hip": 0.15, "l_knee": 0.3, "r_hip": -0.1, "r_knee": 0.4}, 8.0)
		St.TAKEDOWN:
			var w2: float = sin(t * 24.0) * 0.2
			rig.set_pose({"lean": -0.3 + w2, "head": -0.5, "l_sh": 2.4, "l_el": 0.8, "r_sh": 2.0, "r_el": 1.2, "l_hip": 0.3, "l_knee": 0.8, "r_hip": -0.2, "r_knee": 0.6}, 18.0)
		St.COMBAT:
			if kind == Kind.ARMED and not disarmed and attack_phase == 0 and absf(player.global_position.x - global_position.x) > 170.0:
				var aim_up: float = clampf((global_position.y - player.global_position.y) / 600.0, -0.4, 0.6)
				rig.set_pose({"lean": 0.05, "head": -0.05 - aim_up * 0.4, "r_sh": 1.55 + aim_up, "r_el": 0.0, "l_sh": 1.3 + aim_up, "l_el": 0.3, "l_hip": 0.3, "l_knee": 0.3, "r_hip": -0.2, "r_knee": 0.2}, 16.0)
			elif attack_phase == 1:
				var k: float = attack_timer / _windup_time()
				rig.set_pose({"lean": -0.25 - k * 0.1, "head": 0.0, "r_sh": -0.8 - k * 0.4, "r_el": 1.8, "l_sh": 0.9, "l_el": 1.2, "l_hip": 0.35, "l_knee": 0.4, "r_hip": -0.4, "r_knee": 0.3}, 14.0)
			elif attack_phase == 2:
				rig.set_pose({"lean": 0.45, "head": -0.1, "r_sh": 1.6, "r_el": 0.05, "l_sh": -0.3, "l_el": 0.6, "l_hip": 0.6, "l_knee": 0.6, "r_hip": -0.45, "r_knee": 0.2}, 40.0)
			elif absf(velocity.x) > 40.0:
				_walk_pose(1.2)
			elif terrified:
				rig.set_pose({"lean": -0.25, "head": -0.2, "l_sh": 1.9, "l_el": 1.9, "r_sh": 1.7, "r_el": 2.0, "l_hip": 0.2, "l_knee": 0.35, "r_hip": -0.25, "r_knee": 0.3}, 10.0)
			else:
				var b: float = sin(t * 4.0) * 0.04
				rig.set_pose({"lean": 0.15 + b, "head": -0.05, "l_sh": 0.7, "l_el": 1.7, "r_sh": 0.4, "r_el": 1.9, "l_hip": 0.35, "l_knee": 0.5, "r_hip": -0.3, "r_knee": 0.35}, 12.0)
		_:
			if absf(velocity.x) > 30.0:
				_walk_pose(1.0)
			else:
				var hd: float = -0.6 if looking_up > 0.0 else (0.15 if st == St.WAIT and not nervous else 0.0)
				var b2: float = sin(t * 1.8) * 0.02
				if st == St.SUSPICIOUS:
					rig.set_pose({"lean": 0.15, "head": -0.1, "l_sh": 0.3, "l_el": 1.0, "r_sh": 0.2, "r_el": 1.2, "l_hip": 0.25, "l_knee": 0.3, "r_hip": -0.15, "r_knee": 0.2}, 8.0)
				else:
					rig.set_pose({"lean": 0.02 + b2, "head": hd, "l_sh": -0.08, "l_el": 0.35, "r_sh": 0.15 if not rig.has_gun else 0.4, "r_el": 0.5 if not rig.has_gun else 0.9, "l_hip": 0.08, "l_knee": 0.1, "r_hip": -0.06, "r_knee": 0.08}, 6.0)


func _walk_pose(amp: float) -> void:
	var s: float = sin(walk_phase)
	var c: float = cos(walk_phase)
	var hd: float = -0.6 if looking_up > 0.0 else 0.0
	rig.set_pose({"lean": 0.08 * amp, "head": hd, "l_sh": -0.4 * s * amp, "l_el": 0.4, "r_sh": 0.4 * s * amp, "r_el": 0.5, "l_hip": 0.05 + s * 0.45 * amp, "l_knee": 0.1 + maxf(0.0, -c) * 0.7 * amp, "r_hip": 0.05 - s * 0.45 * amp, "r_knee": 0.1 + maxf(0.0, c) * 0.7 * amp}, 18.0)


func _draw() -> void:
	var top := Vector2(0, -215 if kind != Kind.BRUTE else -255)
	var font: Font = UIKit.body_font()
	# indicador de estado
	if st == St.SUSPICIOUS or (st in [St.PATROL, St.WAIT, St.INVESTIGATE, St.SEARCH] and detect > 0.05):
		var k: float = clampf(detect, 0.0, 1.0)
		draw_arc(top, 14.0, -PI * 0.5, -PI * 0.5 + TAU * k, 24, Color("#C9A24B"), 3.0, true)
		draw_string(font, top + Vector2(-5, 7), "?", HORIZONTAL_ALIGNMENT_LEFT, -1, 22, Color("#C9A24B"))
	elif st == St.INVESTIGATE or st == St.SEARCH:
		draw_string(font, top + Vector2(-5, 7), "?", HORIZONTAL_ALIGNMENT_LEFT, -1, 22, Color(0.8, 0.8, 0.8, 0.7))
	elif st == St.COMBAT and attack_phase == 1:
		# aviso de contraataque: tres barras de acero que se cierran
		var k2: float = clampf(attack_timer / _windup_time(), 0.0, 1.0)
		var col := Color("#8FB3C4")
		col.a = 0.55 + 0.45 * sin(k2 * 30.0)
		for i in 3:
			var x: float = (i - 1) * 12.0 * (1.4 - k2)
			draw_line(top + Vector2(x - 4, -12), top + Vector2(x + 4, 12), col, 4.0, true)
		draw_arc(top, 22.0 - k2 * 6.0, 0, TAU, 28, Color(col.r, col.g, col.b, 0.4), 2.0, true)
	elif st == St.STUNNED:
		var tt: float = Time.get_ticks_msec() / 1000.0
		for i in 3:
			var a: float = tt * 4.0 + TAU * i / 3.0
			draw_circle(top + Vector2(cos(a) * 20.0, sin(a) * 6.0 + 10.0), 4.0, Color(1, 0.9, 0.6, 0.9))
	# láser del arma
	if st == St.COMBAT and kind == Kind.ARMED and not disarmed and aim_time > 0.15 and player != null:
		var from: Vector2 = to_local(rig.joint_global("r_hand")) + Vector2(facing * 22.0, 0)
		var to: Vector2 = to_local(player.chest_position())
		var a2: float = clampf(aim_time / 1.1, 0.0, 1.0)
		draw_line(from, from.lerp(to, 0.98), Color(0.86, 0.15, 0.15, 0.25 + a2 * 0.5), 1.5 + a2, true)
	# frases
	if bark_time > 0.0 and bark_text != "" and GameState.settings.get("subtitles", true):
		var alpha: float = clampf(bark_time / 0.4, 0.0, 1.0)
		var w: float = font.get_string_size(bark_text, HORIZONTAL_ALIGNMENT_LEFT, -1, 19).x
		var pos: Vector2 = top + Vector2(-w * 0.5, -26)
		draw_rect(Rect2(pos + Vector2(-8, -18), Vector2(w + 16, 26)), Color(0.01, 0.015, 0.03, 0.72 * alpha))
		draw_string(font, pos, bark_text, HORIZONTAL_ALIGNMENT_LEFT, -1, 19, Color(0.86, 0.86, 0.86, alpha))
	if display_name != "" and GameState.detective_mode and st != St.KO:
		draw_string(UIKit.mono_font(), top + Vector2(-60, -50), display_name.to_upper(), HORIZONTAL_ALIGNMENT_CENTER, 120, 15, Color("#C9A24B"))
