class_name DucardBoss
extends Thug
## Henri Ducard / Ra's al Ghul — duelo de la Espada de Lázaro (Capítulo 1).
## Reutiliza EnemyAI (percepción, golpes, aturdimiento, poses) y sustituye el
## combate: mantiene la distancia, sufre tics espasmódicos por los Pozos de
## Lázaro y lanza embestidas veloces con aviso de contraataque. Desvía con la
## espada todo golpe salvo justo después de un contraataque. El duelo se gana
## al bloquear y castigar tres estocadas.

signal strike_blocked(count: int)
signal duel_won

const STRIKES_TO_WIN := 3
const DUEL_BARKS := {
	"taunt": ["¡Demasiado lento!", "La rabia te hace predecible.", "¿Eso es lo que te enseñó Gotham?", "¡Otra vez!"],
	"hurt": ["¡Bien!", "Así… ahora piensa.", "Mejor. Pero no basta."],
	"tic": ["…", "¡Hhh…!", "¡Siglos de sangre!"],
}

var dueling: bool = false
var blocked_strikes: int = 0
var _lunge_t: float = 0.0
var _lunge_hit: bool = false
var _windup: float = 0.55
var _tic_cd: float = 2.0
var _double: bool = false
var _won: bool = false
var _jit: float = 0.0


func _ready() -> void:
	settle_ko = false
	look = "ducard"
	kind = Kind.THUG
	enemy_id = "ducard"
	display_name = "Henri Ducard"
	super()
	max_hp = 999
	hp = max_hp
	post = true
	_set_st(St.WAIT)


func start_duel() -> void:
	dueling = true
	blocked_strikes = 0
	_won = false
	detect = 1.0
	_set_st(St.COMBAT)
	attack_cd = 1.2


func reset_duel(pos: Vector2) -> void:
	global_position = pos
	velocity = Vector2.ZERO
	dueling = false
	_won = false
	blocked_strikes = 0
	attack_phase = 0
	_set_st(St.WAIT)


func _physics_process(delta: float) -> void:
	if not dueling:
		# en guardia, sin percibir ni patrullar
		st_time += delta
		bark_time = maxf(0.0, bark_time - delta)
		if not is_on_floor():
			velocity.y = minf(velocity.y + GRAVITY * delta, 1500.0)
		velocity.x = 0.0
		move_and_slide()
		if player != null and is_instance_valid(player):
			facing = 1 if player.global_position.x > global_position.x else -1
		rig.facing = facing
		rig.set_pose(HumanRig.named_pose("guard_sword", st_time) if not _won else HumanRig.named_pose("bow", st_time), 8.0)
		queue_redraw()
		return
	super(delta)


func _st_combat(delta: float) -> void:
	if player == null or not is_instance_valid(player) or player.state == PlayerController.S.DEAD:
		velocity.x = move_toward(velocity.x, 0.0, 2000.0 * delta)
		return
	attack_cd = maxf(0.0, attack_cd - delta)
	_tic_cd -= delta
	var dx: float = player.global_position.x - global_position.x
	var dist: float = absf(dx)
	if attack_phase != 0:
		_process_attack(delta, dist)
		return
	facing = 1 if dx > 0.0 else -1
	# tic espasmódico de los Pozos de Lázaro
	if _tic_cd <= 0.0:
		_tic_cd = _rng.randf_range(2.5, 4.5)
		_jit = 3.0
		hit_react = 0.12
		_say("tic")
	else:
		_jit = move_toward(_jit, 0.0, delta * 8.0)
	# rodear a media distancia
	var want: float = 0.0
	if dist < 220.0:
		want = -facing * 240.0
	elif dist > 320.0:
		want = facing * 260.0
	velocity.x = move_toward(velocity.x, want, 1800.0 * delta)
	walk_phase += delta * absf(velocity.x) / 26.0
	if attack_cd <= 0.0 and dist < 360.0:
		attack_phase = 1
		attack_timer = 0.0
		_windup = _rng.randf_range(0.48, 0.66) if not _double else 0.36
		AudioManager.play("detect", global_position, -10.0)


func _update_pose(delta: float) -> void:
	super(delta)
	# tics espasmódicos de los Pozos de Lázaro
	rig.jitter = _jit


func _windup_time() -> float:
	return _windup


func _process_attack(delta: float, _dist: float) -> void:
	attack_timer += delta
	match attack_phase:
		1:
			velocity.x = move_toward(velocity.x, 0.0, 2400.0 * delta)
			_jit = 1.2
			if attack_timer >= _windup:
				attack_phase = 2
				attack_timer = 0.0
				_lunge_hit = false
				facing = 1 if player.global_position.x > global_position.x else -1
				AudioManager.play("whoosh", global_position, -2.0)
		2:
			# embestida veloz con la espada
			velocity.x = facing * 1150.0
			var d: float = absf(player.global_position.x - global_position.x)
			if not _lunge_hit and d < 120.0 and absf(player.global_position.y - global_position.y) < 100.0:
				_lunge_hit = true
				player.receive_attack(16, self, "melee")
			if attack_timer >= 0.26:
				attack_phase = 3
				attack_timer = 0.0
		3:
			velocity.x = move_toward(velocity.x, 0.0, 3200.0 * delta)
			if attack_timer >= 0.4:
				attack_phase = 0
				_jit = 0.0
				# feroz: a veces encadena una segunda embestida inmediata
				_double = not _double and _rng.randf() < 0.35
				attack_cd = 0.15 if _double else _rng.randf_range(0.8, 1.5)
				if _rng.randf() < 0.4:
					_say("taunt")


func is_telegraphing() -> bool:
	return dueling and st == St.COMBAT and attack_phase == 1


func countered() -> void:
	# estocada bloqueada: queda expuesto a los golpes contundentes
	attack_phase = 0
	_double = false
	_jit = 0.0
	blocked_strikes += 1
	strike_blocked.emit(blocked_strikes)
	_set_st(St.STUNNED)
	stun_time = 1.7
	attack_cd = 1.0
	if blocked_strikes >= STRIKES_TO_WIN:
		stun_time = 0.9
		get_tree().create_timer(0.85).timeout.connect(_win)


func take_hit(dmg: int, hit_kind: String, from_dir: int) -> String:
	if not dueling or _won:
		return "none"
	if st != St.STUNNED:
		# desvía con la espada y castiga la impaciencia
		facing = -from_dir
		rig.flash = 0.4
		bark_text = "Predecible."
		bark_time = 1.0
		FX.sparks(get_parent(), global_position + Vector2(facing * 50.0, -110.0))
		return "blocked"
	rig.flash = 1.0
	hit_react = 0.2
	velocity.x = from_dir * (240.0 if hit_kind == "light" else 420.0)
	if hit_kind in ["heavy", "counter"]:
		GameState.add_fear(2.0)
	if _rng.randf() < 0.5:
		_say("hurt")
	return "hit"


func can_be_silent_takedown(_p: Node2D) -> bool:
	return false


func can_be_drop_takedown() -> bool:
	return false


func hear_noise(_pos: Vector2, _radius: float, _source: String = "") -> void:
	pass


func knockout(_silent: bool) -> void:
	pass   # Ra's al Ghul no cae: el duelo termina al bloquear tres estocadas


func _win() -> void:
	if _won:
		return
	_won = true
	dueling = false
	attack_phase = 0
	_set_st(St.WAIT)
	duel_won.emit()


func _say(cat: String) -> void:
	var arr: Array = DUEL_BARKS.get(cat, [])
	if arr.is_empty():
		return
	bark_text = arr[_rng.randi() % arr.size()]
	bark_time = 1.4
