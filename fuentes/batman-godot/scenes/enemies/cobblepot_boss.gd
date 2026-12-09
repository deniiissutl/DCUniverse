class_name CobblepotBoss
extends Thug
## Oswald Cobblepot / El Pingüino — enfrentamiento en el Muelle 14 (Capítulo 4).
## Reutiliza EnemyAI (física, golpes, aturdimiento, poses) con un combate propio
## basado en su paraguas trucado:
##   · Disparo del paraguas: apunta con un láser rojo y dispara una ráfaga.
##     No se contraataca: hay que esquivar, cubrirse en el humo o romper la
##     línea de tiro. Con la ira, dispara dos veces seguidas.
##   · Estocada con la punta del paraguas: aviso de contraataque; el
##     contraataque lo deja aturdido y expuesto.
##   · Escudo: abre el paraguas blindado y bloquea los golpes frontales. Se
##     rompe con un Batarang (lo cierra de golpe y lo aturde) o golpeándolo
##     por la espalda tras esquivar por encima.
## Tres fases según la vida: en la 2 y la 3 entra en cólera (temperamento
## explosivo), acelera sus ataques y llama a sus escoltas (señal phase_changed).

signal phase_changed(phase: int)
signal health_changed(frac: float)
signal defeated
signal shield_broken

const MAX_BOSS_HP := 24
const BOSS_BARKS := {
	"taunt": ["¡Ese envío vale más que tu vida!", "¡Un disfraz de murciélago! Qué vulgaridad.", "¡Nadie toca la mercancía del señor Cobblepot!", "¡Te haré un abrigo con esa capa!"],
	"hurt": ["¡Mi esmoquin!", "¡Animal!", "¡Esto lo vas a pagar muy caro!", "¡¿Sabes cuánto cuesta esta seda?!"],
	"rage": ["¡¡BASTA!! ¡Se acabaron los modales!", "¡¿SABES QUIÉN SOY YO?! ¡SOY EL DUEÑO DE ESTE MUELLE!", "¡¡INÚTILES!! ¡TRAEDME SU CABEZA!"],
	"shield": ["¡Ja! Seda blindada.", "Sigue intentándolo, encanto.", "¡Golpea, golpea!"],
	"shoot": ["¡Baila!", "¡Quieto ahí!", "¡A ver si vuelas!"],
	"broken": ["¡Mi paraguas!", "¡Nooo! ¡Es de Milán!"],
}

var engaged: bool = false
var boss_hp: int = MAX_BOSS_HP
var phase: int = 1
var shielding: float = 0.0
var _shot_aim: float = 0.0
var _shots_left: int = 0
var _shield_cd: float = 3.0
var _shot_cd: float = 2.0
var _move_t: float = 0.0
var _won: bool = false
var _rage_t: float = 0.0


func _ready() -> void:
	look = "cobblepot"
	kind = Kind.THUG
	enemy_id = "cobblepot"
	display_name = "Oswald Cobblepot"
	barks = {}
	super()
	max_hp = 999
	hp = max_hp
	post = true
	_set_st(St.WAIT)


func engage() -> void:
	engaged = true
	_won = false
	detect = 1.0
	_set_st(St.COMBAT)
	attack_cd = 1.4
	_shot_cd = 1.6


## Recoloca al jefe. hp/phase_ > 0 lo dejan en el punto de control de una fase
## de cólera ya alcanzada (reintento tras morir sin repetir el combate entero).
func reset_boss(pos: Vector2, hp: int = MAX_BOSS_HP, phase_: int = 1) -> void:
	global_position = pos
	velocity = Vector2.ZERO
	engaged = false
	_won = false
	boss_hp = clampi(hp, 1, MAX_BOSS_HP)
	phase = clampi(phase_, 1, 3)
	shielding = 0.0
	_shots_left = 0
	attack_phase = 0
	(rig as HumanRig).umbrella_open = 0.0
	set_collision_layer_value(3, true)
	rig.root_rot = 0.0
	rig.root_offset = Vector2.ZERO
	_set_st(St.WAIT)
	health_changed.emit(float(boss_hp) / float(MAX_BOSS_HP))


func _physics_process(delta: float) -> void:
	var hr := rig as HumanRig
	hr.umbrella_flash = maxf(0.0, hr.umbrella_flash - delta * 6.0)
	_rage_t = maxf(0.0, _rage_t - delta)
	if not engaged:
		# esperando: fuma apoyado en el paraguas, sin percibir ni patrullar
		st_time += delta
		bark_time = maxf(0.0, bark_time - delta)
		if not is_on_floor():
			velocity.y = minf(velocity.y + GRAVITY * delta, 1500.0)
		velocity.x = 0.0
		move_and_slide()
		if player != null and is_instance_valid(player) and st != St.KO:
			facing = 1 if player.global_position.x > global_position.x else -1
		rig.facing = facing
		if st == St.KO:
			_update_pose(delta)
		else:
			rig.set_pose(HumanRig.named_pose("hands_back", st_time), 6.0)
		hr.umbrella_open = move_toward(hr.umbrella_open, 0.0, delta * 4.0)
		queue_redraw()
		return
	super(delta)
	hr.umbrella_open = move_toward(hr.umbrella_open, 1.0 if shielding > 0.0 and st == St.COMBAT else 0.0, delta * 7.0)


func _st_combat(delta: float) -> void:
	if player == null or not is_instance_valid(player) or player.state == PlayerController.S.DEAD:
		velocity.x = move_toward(velocity.x, 0.0, 2000.0 * delta)
		shielding = 0.0
		return
	var spd_k: float = 1.0 + (phase - 1) * 0.18 + (0.25 if _rage_t > 0.0 else 0.0)
	attack_cd = maxf(0.0, attack_cd - delta * spd_k)
	_shot_cd = maxf(0.0, _shot_cd - delta * spd_k)
	_shield_cd = maxf(0.0, _shield_cd - delta)
	var dx: float = player.global_position.x - global_position.x
	var dist: float = absf(dx)
	if attack_phase != 0:
		_process_attack(delta, dist)
		return
	# escudo abierto: avanza despacio, girándose hacia el murciélago
	if shielding > 0.0:
		shielding -= delta
		facing = 1 if dx > 0.0 else -1
		velocity.x = move_toward(velocity.x, facing * 70.0 if dist > 150.0 else 0.0, 900.0 * delta)
		walk_phase += delta * absf(velocity.x) / 22.0
		if shielding <= 0.0:
			_shield_cd = randf_range(3.0, 5.0) / spd_k
		return
	facing = 1 if dx > 0.0 else -1
	# mantener una distancia media: contoneándose, sin dar la espalda
	_move_t += delta
	var want: float = 0.0
	if dist < 200.0:
		want = -facing * 150.0
	elif dist > 460.0:
		want = facing * 170.0
	else:
		want = sin(_move_t * 1.7) * 60.0
	velocity.x = move_toward(velocity.x, want * spd_k, 1300.0 * delta)
	walk_phase += delta * absf(velocity.x) / 22.0
	# elección de ataque
	if dist < 170.0 and attack_cd <= 0.0:
		attack_phase = 1   # estocada (contraatacable)
		attack_timer = 0.0
		AudioManager.play("detect", global_position, -10.0)
	elif _shield_cd <= 0.0 and dist < 420.0 and _rng.randf() < 0.5:
		shielding = _rng.randf_range(1.8, 2.6)
		_say("shield")
		AudioManager.play("whoosh", global_position, -6.0)
	elif _shot_cd <= 0.0 and dist > 150.0 and dist < 900.0:
		attack_phase = 11  # apuntar con el paraguas (esquivar)
		attack_timer = 0.0
		_shots_left = 2 if phase >= 2 else 1
		_shot_aim = 0.0
		AudioManager.play("detect", global_position, -8.0)
		if _rng.randf() < 0.5:
			_say("shoot")


func _windup_time() -> float:
	return 0.52 if phase < 3 else 0.42


func _process_attack(delta: float, dist: float) -> void:
	attack_timer += delta
	match attack_phase:
		1:
			velocity.x = move_toward(velocity.x, 0.0, 2400.0 * delta)
			if attack_timer >= _windup_time():
				attack_phase = 2
				attack_timer = 0.0
				facing = 1 if player.global_position.x > global_position.x else -1
				velocity.x = facing * 520.0
				AudioManager.play("whoosh", global_position, -4.0)
		2:
			if attack_timer >= 0.08:
				var d: float = absf(player.global_position.x - global_position.x)
				if d < 170.0 and absf(player.global_position.y - global_position.y) < 100.0:
					player.receive_attack(16, self, "melee")
				attack_phase = 3
				attack_timer = 0.0
		3:
			velocity.x = move_toward(velocity.x, 0.0, 2600.0 * delta)
			if attack_timer >= 0.45:
				attack_phase = 0
				attack_cd = _rng.randf_range(1.0, 1.8)
		11:
			# apuntar: láser rojo que se estrecha; no se puede contraatacar
			velocity.x = move_toward(velocity.x, 0.0, 2000.0 * delta)
			facing = 1 if player.global_position.x > global_position.x else -1
			_shot_aim = attack_timer
			var aim_t: float = 0.85 if phase == 1 else 0.68
			if attack_timer >= aim_t:
				_fire_umbrella()
				_shots_left -= 1
				attack_phase = 12
				attack_timer = 0.0
		12:
			velocity.x = move_toward(velocity.x, 0.0, 2000.0 * delta)
			if attack_timer >= 0.35:
				if _shots_left > 0:
					attack_phase = 11
					attack_timer = 0.25
				else:
					attack_phase = 0
					_shot_cd = _rng.randf_range(2.4, 3.6)
					attack_cd = maxf(attack_cd, 0.6)


func _fire_umbrella() -> void:
	var hr := rig as HumanRig
	hr.umbrella_flash = 1.0
	var muzzle: Vector2 = rig.joint_global("r_hand") + Vector2(facing * 100.0, 0)
	AudioManager.play("gunshot", global_position)
	GameState.shake(5.0, 0.15)
	FX.burst(get_parent(), muzzle, Color(1.0, 0.8, 0.4), 14, 420.0, 0.16, 4.0, 0.0)
	GameState.make_noise(global_position, 1200.0, "disparo")
	velocity.x = -facing * 160.0
	if _line_clear(muzzle, player.chest_position()) and absf(player.global_position.y - global_position.y) < 220.0:
		player.receive_attack(15 if phase == 1 else 18, self, "bullet")


func is_telegraphing() -> bool:
	return engaged and st == St.COMBAT and attack_phase == 1


func countered() -> void:
	# estocada desviada: queda expuesto a los golpes
	attack_phase = 0
	shielding = 0.0
	_set_st(St.STUNNED)
	stun_time = 1.6
	attack_cd = 1.2


func take_hit(dmg: int, hit_kind: String, from_dir: int) -> String:
	if not engaged or _won:
		return "none"
	var hr := rig as HumanRig
	# el escudo para los golpes frontales; un Batarang lo cierra de golpe
	if shielding > 0.0 and st == St.COMBAT:
		var frontal: bool = from_dir == -facing
		if hit_kind == "stun":
			shielding = 0.0
			hr.umbrella_open = 0.0
			FX.sparks(get_parent(), global_position + Vector2(facing * 60.0, -110.0))
			AudioManager.play("block", global_position, -2.0)
			_say("broken")
			_set_st(St.STUNNED)
			stun_time = 2.0
			GameState.toast.emit("ESCUDO DEL PARAGUAS ROTO · ¡AHORA!")
			shield_broken.emit()
			return "hit"
		if frontal:
			rig.flash = 0.35
			velocity.x = from_dir * 120.0
			FX.sparks(get_parent(), global_position + Vector2(facing * 70.0, -110.0))
			AudioManager.play("block", global_position, -6.0)
			if bark_time <= 0.0:
				_say("shield")
			return "blocked"
		# golpe por la espalda: cierra el paraguas del susto
		shielding = 0.0
	var dealt: int = 1
	match hit_kind:
		"heavy":
			dealt = 2
		"counter":
			dealt = 3
		"stun":
			dealt = 1
	if st == St.STUNNED:
		dealt += 1
	boss_hp = maxi(0, boss_hp - dealt)
	health_changed.emit(float(boss_hp) / float(MAX_BOSS_HP))
	rig.flash = 1.0
	hit_react = 0.18
	attack_phase = 0
	velocity.x = from_dir * (220.0 if hit_kind == "light" else 380.0)
	if hit_kind in ["heavy", "counter"]:
		GameState.add_fear(2.0)
	if hit_kind == "stun" and st != St.STUNNED:
		_set_st(St.STUNNED)
		stun_time = 1.4
	if _rng.randf() < 0.45 and bark_time <= 0.2:
		_say("hurt")
	# fases de cólera
	var frac: float = float(boss_hp) / float(MAX_BOSS_HP)
	var want_phase: int = 1 if frac > 0.66 else (2 if frac > 0.33 else 3)
	if want_phase > phase:
		phase = want_phase
		_rage_t = 4.0
		_say("rage")
		bark_time = 2.6
		GameState.shake(6.0, 0.3)
		if st == St.STUNNED:
			stun_time = minf(stun_time, 0.5)
		phase_changed.emit(phase)
	if boss_hp <= 0:
		_win()
		return "ko"
	return "hit"


func stun(t: float) -> void:
	# el humo lo ciega, pero no tanto como a sus matones
	if not engaged or _won:
		return
	shielding = 0.0
	attack_phase = 0
	_set_st(St.STUNNED)
	stun_time = t * 0.6


func can_be_silent_takedown(_p: Node2D) -> bool:
	return false


func can_be_drop_takedown() -> bool:
	return false


func hear_noise(_pos: Vector2, _radius: float, _source: String = "") -> void:
	pass


func knockout(_silent: bool) -> void:
	pass   # el combate termina al vaciar su barra de vida


func _win() -> void:
	if _won:
		return
	_won = true
	engaged = false
	shielding = 0.0
	attack_phase = 0
	(rig as HumanRig).umbrella_open = 0.0
	_set_st(St.KO)
	set_collision_layer_value(3, false)
	velocity = Vector2(-facing * 200.0, -160.0)
	defeated.emit()


func _update_pose(delta: float) -> void:
	if st == St.COMBAT and engaged and hit_react <= 0.0:
		rig.facing = facing
		var t: float = Time.get_ticks_msec() / 1000.0
		rig.jitter = 1.4 if _rage_t > 0.0 else 0.0
		rig.outline = Color(0.86, 0.15, 0.15, 0.85) if GameState.detective_mode else Color(0, 0, 0, 0)
		if shielding > 0.0:
			# paraguas abierto por delante, cuerpo encogido detrás
			rig.set_pose({"lean": 0.12, "head": 0.1, "r_sh": 1.45, "r_el": 0.25, "l_sh": 0.6, "l_el": 1.4, "l_hip": 0.35, "l_knee": 0.45, "r_hip": -0.25, "r_knee": 0.3}, 14.0)
			return
		match attack_phase:
			11, 12:
				# apuntando con el paraguas como un fusil
				rig.set_pose({"lean": -0.04, "head": -0.05, "r_sh": 1.55, "r_el": 0.0, "l_sh": 1.2, "l_el": 0.45, "l_hip": 0.3, "l_knee": 0.3, "r_hip": -0.2, "r_knee": 0.2}, 18.0)
				return
			1:
				var k: float = attack_timer / _windup_time()
				rig.set_pose({"lean": -0.2 - k * 0.1, "head": 0.0, "r_sh": 0.6 - k * 0.5, "r_el": 1.6, "l_sh": 0.9, "l_el": 1.2, "l_hip": 0.35, "l_knee": 0.4, "r_hip": -0.4, "r_knee": 0.3}, 14.0)
				return
			2:
				rig.set_pose({"lean": 0.4, "head": -0.1, "r_sh": 1.6, "r_el": 0.0, "l_sh": -0.3, "l_el": 0.6, "l_hip": 0.6, "l_knee": 0.6, "r_hip": -0.45, "r_knee": 0.2}, 40.0)
				return
		if absf(velocity.x) > 30.0:
			# contoneo de pingüino: pasos cortos con balanceo lateral
			var s: float = sin(walk_phase)
			rig.set_pose({"lean": 0.05 + s * 0.08, "head": -s * 0.06, "l_sh": -0.15 * s, "l_el": 0.5, "r_sh": 0.5, "r_el": 0.9,
				"l_hip": 0.05 + s * 0.3, "l_knee": 0.1 + maxf(0.0, -cos(walk_phase)) * 0.45, "r_hip": 0.05 - s * 0.3, "r_knee": 0.1 + maxf(0.0, cos(walk_phase)) * 0.45}, 16.0)
		else:
			var b: float = sin(t * 3.0) * 0.04
			rig.set_pose({"lean": 0.08 + b, "head": -0.05, "l_sh": -0.2, "l_el": 0.8, "r_sh": 0.7, "r_el": 1.0, "l_hip": 0.25, "l_knee": 0.3, "r_hip": -0.2, "r_knee": 0.25}, 10.0)
		return
	if st == St.KO:
		# derrotado: sentado en el muelle, sujetándose el costado
		rig.facing = facing
		rig.outline = Color(0, 0, 0, 0)
		rig.jitter = 0.0
		rig.set_pose(HumanRig.named_pose("sit_pain"), 6.0)
		rig.root_rot = lerpf(rig.root_rot, 0.0, 0.2)
		rig.root_offset = rig.root_offset.lerp(Vector2(0, 28), 0.12)
		return
	super(delta)


func _draw() -> void:
	super()
	if not engaged or player == null or not is_instance_valid(player):
		return
	if st == St.COMBAT and attack_phase in [11, 12]:
		# láser del cañón del paraguas
		var aim_t: float = 0.85 if phase == 1 else 0.68
		var k: float = clampf(_shot_aim / aim_t, 0.0, 1.0)
		var from: Vector2 = to_local(rig.joint_global("r_hand")) + Vector2(facing * 95.0, 0)
		var to: Vector2 = to_local(player.chest_position())
		draw_line(from, from.lerp(to, 0.98), Color(0.86, 0.15, 0.15, 0.25 + k * 0.65), 1.5 + k * 2.5, true)
		var top := Vector2(0, -215)
		# aviso de esquiva: rombo rojo (no es un contraataque)
		var col := Color("#DC2626")
		col.a = 0.6 + 0.4 * sin(k * 28.0)
		var r: float = 16.0 - k * 4.0
		draw_colored_polygon(PackedVector2Array([top + Vector2(0, -r), top + Vector2(r, 0), top + Vector2(0, r), top + Vector2(-r, 0)]), Color(col.r, col.g, col.b, col.a * 0.35))
		draw_polyline(PackedVector2Array([top + Vector2(0, -r), top + Vector2(r, 0), top + Vector2(0, r), top + Vector2(-r, 0), top + Vector2(0, -r)]), col, 2.5, true)
		draw_string(UIKit.mono_font(), top + Vector2(-60, -24), "ESQUIVA", HORIZONTAL_ALIGNMENT_CENTER, 120, 15, col)
	elif st == St.COMBAT and shielding > 0.0:
		draw_string(UIKit.mono_font(), Vector2(-90, -250), "ESCUDO · BATARANG O ESPALDA", HORIZONTAL_ALIGNMENT_CENTER, 180, 13, Color(0.56, 0.7, 0.77, 0.8))


func _say(cat: String) -> void:
	var arr: Array = BOSS_BARKS.get(cat, [])
	if arr.is_empty():
		return
	bark_text = arr[_rng.randi() % arr.size()]
	bark_time = 1.8
