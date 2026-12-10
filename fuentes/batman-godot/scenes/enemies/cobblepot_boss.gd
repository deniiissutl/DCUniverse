class_name CobblepotBoss
extends Thug
## Oswald Cobblepot / El Pingüino — enfrentamiento táctico en el Muelle 14
## (Capítulo 4). Reutiliza EnemyAI (física, golpes, poses, frases flotantes) con
## un combate propio en tres fases basado en su paraguas trucado:
##
## FASE 1 (100 % – 65 %) · PARAGUAS ESCUDO Y DISPARO DISPERSO
##   · Escudo: abre el paraguas blindado hacia Batman y bloquea puñetazos y
##     Batarangs frontales con chispas metálicas.
##   · Disparo disperso: láser de aviso que se estrecha; un destello en la
##     contera fija la dirección y sale una ráfaga de perdigones en abanico
##     (esquivar, salir del abanico o cubrirse tras un contenedor o en el humo).
##   · Estocada corta con la contera (aviso de contraataque de acero).
##   · Vulnerable a: tirón de la Batgarra (le arranca la guardia: ventana de
##     combo) y ataque en picado desde las vigas de la grúa.
## FASE 2 (65 % – 30 %) · RETIRADA A LA PASARELA
##   · Granada de humo y subida a la pasarela elevada; desde allí solo dispara a
##     Batman cuando el foco lo ilumina. Desde abajo no se le puede golpear.
##   · Se le baja al muelle con el entorno (generador sobre el charco metálico,
##     carga de la grúa) o flanqueándolo desde las vigas (picado o golpe por la
##     espalda en la pasarela). Abajo queda aturdido unos segundos y vuelve a
##     subir si aún no ha perdido la compostura.
## FASE 3 (30 % – 0 %) · PÁNICO
##   · Cuchilla oculta: aviso ROJO (no se contraataca: esquivar o saltar por
##     encima), dos o tres estocadas seguidas y después queda sin aliento.
##   · Lanzallamas: aviso AZUL (contraataque: le ahoga la llama y lo aturde);
##     si no, una ráfaga corta de fuego delante de él.

signal phase_changed(phase: int)
signal health_changed(frac: float)
signal defeated
signal shield_broken
## El tirón de la Batgarra le ha arrancado la guardia.
signal guard_opened
## Ha caído de la pasarela al muelle (causa: «generador», «carga», «picado», «espalda»).
signal knocked_down(cause: String)
## Vuelve a subir a la pasarela (fase 2).
signal retreated

const MAX_BOSS_HP := 40
## Umbrales de vida de los cambios de fase (marcadores de la barra del HUD).
const PHASE_2_AT := 0.65
const PHASE_3_AT := 0.30
const BOSS_BARKS := {
	# fase 1 · arrogante
	"taunt": ["¡Ese envío vale más que tu vida!", "Un disfraz de murciélago. Qué vulgaridad.", "¡Nadie toca la mercancía de Oswald Cobblepot!", "¡Te haré un abrigo con esa capa!"],
	"shield": ["¡Ja! Seda blindada.", "Sigue intentándolo, encanto.", "¡Golpea, golpea!"],
	"shoot": ["¡Baila!", "¡Quieto ahí!", "¡A ver si vuelas!"],
	"perched": ["¡Baja de ahí, rata voladora!", "¿Crees que no te veo ahí arriba?"],
	"hurt1": ["¡Mi esmoquin!", "¡Animal!", "¡¿Sabes cuánto cuesta esta seda?!"],
	# fase 2 · nervioso
	"retreat": ["¡Encended ese foco, inútiles!", "Tranquilo, Oswald… tranquilo…"],
	"search": ["¡¿Dónde se ha metido?!", "¡Moved esa luz! ¡Más a la izquierda!", "Sé que estás ahí abajo…", "¡No subas aquí! ¡Te lo advierto!"],
	"spotted": ["¡AHÍ ESTÁ!", "¡Te tengo!", "¡Quieto en la luz!"],
	"hurt2": ["¡Mi rodilla!", "¡No, no, no!", "¡Ayudadme, idiotas!"],
	# fase 3 · desesperado
	"panic": ["¡Espera, espera! ¡Podemos llegar a un acuerdo!", "¡Te pagaré lo que quieras!", "¡Aléjate de mí!", "¡No me toques!"],
	"blade": ["¡Muere!", "¡Toma esto!"],
	"flame": ["¡ARDE!", "¡Fuego, murciélago!"],
	"hurt3": ["¡Basta! ¡Basta!", "¡Aaagh!", "¡Mi pierna!"],
	"broken": ["¡Mi paraguas!", "¡Nooo! ¡Es de Milán!"],
	"guard": ["¡Suelta eso!", "¡Mi paraguas, bestia!"],
	"down": ["¡Uf…! ¡¿Qué ha sido eso?!", "¡Me las pagarás!"],
}

var engaged: bool = false
var boss_hp: int = MAX_BOSS_HP
var phase: int = 1
var shielding: float = 0.0
## «ground» en el muelle · «perch» en la pasarela elevada.
var mode: String = "ground"
## El nivel avisa cuando el foco ilumina a Batman (solo entonces dispara desde arriba).
var lit_target: bool = false
## Pasarela de la fase 2: punto de subida y límites del paseo.
var perch_spot: Vector2 = Vector2(2560, -430)
var perch_min_x: float = 2300.0
var perch_max_x: float = 2820.0

var _shot_aim: float = 0.0
var _aim_dir: Vector2 = Vector2.RIGHT
var _aim_locked: bool = false
var _shots_left: int = 0
var _shield_cd: float = 2.0
var _shot_cd: float = 2.0
var _pull_cd: float = 0.0
var _move_t: float = 0.0
var _won: bool = false
var _rage_t: float = 0.0
var _scripted: float = 0.0
var _after_script: String = ""
var _diving: bool = false
var _stabs_left: int = 0
var _flame_tick: float = 0.0
var _pellets: Array = []      # [desde, hasta, vida]
var _search_bark: float = 3.0
var _was_lit: bool = false
var _down_t: float = 0.0      # aturdido en el suelo tras caer de la pasarela


func _ready() -> void:
	look = "cobblepot"
	kind = Kind.THUG
	enemy_id = "cobblepot"
	display_name = "Oswald Cobblepot"
	barks = {}
	settle_ko = false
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


## Recoloca al jefe en el punto de control de una fase (reintento tras morir).
func reset_boss(pos: Vector2, hp_: int = MAX_BOSS_HP, phase_: int = 1) -> void:
	global_position = pos
	velocity = Vector2.ZERO
	engaged = false
	_won = false
	boss_hp = clampi(hp_, 1, MAX_BOSS_HP)
	phase = clampi(phase_, 1, 3)
	shielding = 0.0
	_shots_left = 0
	attack_phase = 0
	_scripted = 0.0
	_after_script = ""
	_diving = false
	_pellets.clear()
	_down_t = 0.0
	var hr := rig as HumanRig
	hr.umbrella_open = 0.0
	hr.umbrella_broken = false
	set_collision_layer_value(3, true)
	_set_perch_collision(false)
	mode = "ground"
	rig.root_rot = 0.0
	rig.root_offset = Vector2.ZERO
	_set_st(St.WAIT)
	health_changed.emit(float(boss_hp) / float(MAX_BOSS_HP))


## Coloca al jefe directamente en la pasarela (reintento desde la fase 2).
func place_on_perch() -> void:
	global_position = perch_spot
	velocity = Vector2.ZERO
	mode = "perch"
	_set_perch_collision(true)


func _set_perch_collision(on: bool) -> void:
	set_collision_mask_value(5, on)   # plataformas atravesables (pasarela)


func _physics_process(delta: float) -> void:
	var hr := rig as HumanRig
	hr.umbrella_flash = maxf(0.0, hr.umbrella_flash - delta * 6.0)
	_rage_t = maxf(0.0, _rage_t - delta)
	_pull_cd = maxf(0.0, _pull_cd - delta)
	for p in _pellets:
		p[2] = float(p[2]) - delta
	_pellets = _pellets.filter(func(p): return float(p[2]) > 0.0)
	if _scripted > 0.0:
		# movimiento guionizado (subida a la pasarela, caída al muelle, picado)
		_scripted -= delta
		st_time += delta
		bark_time = maxf(0.0, bark_time - delta)
		hr.umbrella_open = move_toward(hr.umbrella_open, 0.0, delta * 6.0)
		_update_pose(delta)
		queue_redraw()
		if _scripted <= 0.0:
			_end_script()
		return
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
	var was_stunned: bool = st == St.STUNNED
	super(delta)
	if mode == "perch":
		global_position.x = clampf(global_position.x, perch_min_x, perch_max_x)
	hr.umbrella_open = move_toward(hr.umbrella_open, 1.0 if shielding > 0.0 and st == St.COMBAT else 0.0, delta * 7.0)
	# fase 2: al recuperarse del golpe en el muelle, vuelve a la pasarela
	if was_stunned and st == St.COMBAT and phase == 2 and mode == "ground" and not _won:
		begin_retreat()


# =================================================================== combate

func _player_ok() -> bool:
	return player != null and is_instance_valid(player) and player.state != PlayerController.S.DEAD


func _same_level() -> bool:
	return absf(player.global_position.y - global_position.y) < 120.0


func _st_combat(delta: float) -> void:
	if not _player_ok():
		velocity.x = move_toward(velocity.x, 0.0, 2000.0 * delta)
		shielding = 0.0
		return
	var spd_k: float = 1.0 + (phase - 1) * 0.16 + (0.25 if _rage_t > 0.0 else 0.0)
	attack_cd = maxf(0.0, attack_cd - delta * spd_k)
	_shot_cd = maxf(0.0, _shot_cd - delta * spd_k)
	_shield_cd = maxf(0.0, _shield_cd - delta)
	var dx: float = player.global_position.x - global_position.x
	var dist: float = absf(dx)
	if attack_phase != 0:
		_process_attack(delta, dist)
		return
	if mode == "perch":
		_st_perch(delta, dx)
		return
	if phase >= 3:
		_st_panic(delta, dx)
		return
	# ---- fase 1 (y fase 2 si combate en el suelo un instante)
	if shielding > 0.0:
		shielding -= delta
		facing = 1 if dx > 0.0 else -1
		velocity.x = move_toward(velocity.x, facing * 70.0 if dist > 150.0 else 0.0, 900.0 * delta)
		walk_phase += delta * absf(velocity.x) / 22.0
		if shielding <= 0.0:
			_shield_cd = _rng.randf_range(1.6, 2.6) / spd_k
		return
	facing = 1 if dx > 0.0 else -1
	_move_t += delta
	var want: float = 0.0
	var perched: bool = player.is_on_perch() or player.global_position.y < global_position.y - 260.0
	if perched:
		# Batman en las vigas: se acerca para dispararle hacia arriba (y se expone al picado)
		want = facing * 150.0 if dist > 130.0 else 0.0
		if bark_time <= 0.0 and _rng.randf() < 0.01:
			_say("perched")
	elif dist < 200.0:
		want = -facing * 150.0
	elif dist > 480.0:
		want = facing * 170.0
	else:
		want = sin(_move_t * 1.7) * 60.0
	velocity.x = move_toward(velocity.x, want * spd_k, 1300.0 * delta)
	walk_phase += delta * absf(velocity.x) / 22.0
	if dist < 170.0 and attack_cd <= 0.0 and _same_level():
		attack_phase = 1   # estocada con la contera (contraatacable)
		attack_timer = 0.0
		AudioManager.play("detect", global_position, -10.0)
	elif _shield_cd <= 0.0 and dist < 460.0 and _same_level():
		shielding = _rng.randf_range(2.4, 3.4)
		_say("shield")
		AudioManager.play("whoosh", global_position, -6.0)
	elif _shot_cd <= 0.0 and dist < 950.0 and (dist > 170.0 or perched):
		_start_aim(1 if phase == 1 else 2)
		if _rng.randf() < 0.5:
			_say("shoot")
	elif bark_time <= 0.0 and _rng.randf() < 0.004:
		_say("taunt")


## Fase 2 en la pasarela: pasea, se escuda si Batman sube y dispara solo si el
## foco lo ilumina en la zona baja.
func _st_perch(delta: float, dx: float) -> void:
	_move_t += delta
	var on_walk: bool = _same_level()
	facing = 1 if dx > 0.0 else -1
	if on_walk:
		# Batman ha subido: paraguas abierto hacia él y estocadas
		shielding = maxf(shielding, 0.3)
		velocity.x = move_toward(velocity.x, 0.0, 900.0 * delta)
		if absf(dx) < 170.0 and attack_cd <= 0.0:
			shielding = 0.0
			attack_phase = 1
			attack_timer = 0.0
		return
	shielding = 0.0
	var cx: float = (perch_min_x + perch_max_x) * 0.5
	var half: float = (perch_max_x - perch_min_x) * 0.5 - 30.0
	var tx: float = cx + sin(_move_t * 0.55) * half
	velocity.x = move_toward(velocity.x, clampf((tx - global_position.x) * 2.0, -110.0, 110.0), 600.0 * delta)
	walk_phase += delta * absf(velocity.x) / 22.0
	if absf(velocity.x) > 20.0:
		facing = 1 if velocity.x > 0.0 else -1
	if lit_target and not _was_lit:
		_say("spotted")
		_shot_cd = minf(_shot_cd, 0.35)
	_was_lit = lit_target
	if lit_target:
		facing = 1 if dx > 0.0 else -1
		if _shot_cd <= 0.0:
			_start_aim(1)
	else:
		_search_bark -= delta
		if _search_bark <= 0.0:
			_search_bark = _rng.randf_range(4.0, 7.0)
			_say("search")


## Fase 3: pánico. Se lanza a por Batman y alterna cuchilla y lanzallamas.
func _st_panic(delta: float, dx: float) -> void:
	shielding = 0.0
	facing = 1 if dx > 0.0 else -1
	var dist: float = absf(dx)
	var want: float = 0.0
	if dist > 230.0:
		want = facing * 230.0
	elif dist < 120.0:
		want = -facing * 120.0
	velocity.x = move_toward(velocity.x, want, 1500.0 * delta)
	walk_phase += delta * absf(velocity.x) / 20.0
	if attack_cd <= 0.0 and dist < 330.0 and _same_level():
		if _rng.randf() < 0.55 and dist < 300.0:
			attack_phase = 21
			_stabs_left = 2 + (1 if _rng.randf() < 0.5 else 0)
			_say("blade")
		else:
			attack_phase = 31
			_say("flame")
		attack_timer = 0.0
		AudioManager.play("detect", global_position, -8.0)
	elif bark_time <= 0.0 and _rng.randf() < 0.006:
		_say("panic")


func _start_aim(shots: int) -> void:
	attack_phase = 11
	attack_timer = 0.0
	_shots_left = shots
	_shot_aim = 0.0
	_aim_locked = false
	AudioManager.play("detect", global_position, -8.0)


func _aim_time() -> float:
	return 0.95 if phase == 1 else 0.8


func _windup_time() -> float:
	return 0.52


func _blade_warn() -> float:
	return 0.5 if _stabs_left >= 2 else 0.38


func _muzzle() -> Vector2:
	return rig.joint_global("r_hand") + Vector2(facing * 96.0, 0)


func _process_attack(delta: float, dist: float) -> void:
	attack_timer += delta
	match attack_phase:
		# ---- estocada con la contera (contraatacable)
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
				if absf(player.global_position.x - global_position.x) < 170.0 and _same_level():
					player.receive_attack(14, self, "melee")
				attack_phase = 3
				attack_timer = 0.0
		3:
			velocity.x = move_toward(velocity.x, 0.0, 2600.0 * delta)
			if attack_timer >= 0.45:
				attack_phase = 0
				attack_cd = _rng.randf_range(1.0, 1.8)
		# ---- disparo disperso: láser, destello que fija el abanico y ráfaga
		11:
			velocity.x = move_toward(velocity.x, 0.0, 2000.0 * delta)
			_shot_aim = attack_timer
			if not _aim_locked:
				facing = 1 if player.global_position.x > global_position.x else -1
				_aim_dir = (player.chest_position() - _muzzle()).normalized()
				if attack_timer >= _aim_time() - 0.22:
					_aim_locked = true   # destello: la dirección queda fijada
					(rig as HumanRig).umbrella_flash = 0.6
					AudioManager.play("ui_move", global_position, -4.0, 0.0)
			if mode == "perch" and not lit_target and not _aim_locked:
				attack_phase = 0     # lo ha perdido de vista
				_shot_cd = 0.8
				return
			if attack_timer >= _aim_time():
				_fire_spread()
				_shots_left -= 1
				attack_phase = 12
				attack_timer = 0.0
		12:
			velocity.x = move_toward(velocity.x, 0.0, 2000.0 * delta)
			if attack_timer >= 0.4:
				if _shots_left > 0:
					attack_phase = 11
					attack_timer = 0.3
					_aim_locked = false
				else:
					attack_phase = 0
					_shot_cd = _rng.randf_range(2.2, 3.2) if mode == "ground" else _rng.randf_range(1.6, 2.4)
					attack_cd = maxf(attack_cd, 0.6)
		# ---- cuchilla oculta (aviso ROJO: esquivar o saltar)
		21:
			velocity.x = move_toward(velocity.x, 0.0, 2400.0 * delta)
			facing = 1 if player.global_position.x > global_position.x else -1
			if attack_timer >= _blade_warn():
				attack_phase = 22
				attack_timer = 0.0
				velocity.x = facing * 780.0
				AudioManager.play("whoosh", global_position, -2.0)
		22:
			if attack_timer >= 0.1:
				var airborne: bool = player.global_position.y < global_position.y - 70.0
				if absf(player.global_position.x - global_position.x) < 185.0 and not airborne and _same_level():
					player.receive_attack(18, self, "melee")
				attack_phase = 23
				attack_timer = 0.0
		23:
			velocity.x = move_toward(velocity.x, 0.0, 3000.0 * delta)
			if attack_timer >= 0.22:
				_stabs_left -= 1
				if _stabs_left > 0:
					attack_phase = 21
					attack_timer = 0.0
				else:
					attack_phase = 24
					attack_timer = 0.0
		24:
			# sin aliento tras la serie: ventana para golpearle
			velocity.x = move_toward(velocity.x, 0.0, 2000.0 * delta)
			if attack_timer >= 1.15:
				attack_phase = 0
				attack_cd = _rng.randf_range(0.7, 1.2)
		# ---- lanzallamas (aviso AZUL: contraatacar)
		31:
			velocity.x = move_toward(velocity.x, 0.0, 2400.0 * delta)
			facing = 1 if player.global_position.x > global_position.x else -1
			if attack_timer >= 0.72:
				attack_phase = 32
				attack_timer = 0.0
				_flame_tick = 0.0
				AudioManager.play("flame", global_position, 0.0)
		32:
			velocity.x = move_toward(velocity.x, 0.0, 2400.0 * delta)
			_flame_tick -= delta
			if _flame_tick <= 0.0:
				_flame_tick = 0.12
				FX.burst(get_parent(), _muzzle() + Vector2(facing * 120.0, 0), Color(1.0, 0.55, 0.15, 0.9), 6, 260.0, 0.35, 7.0, -120.0)
			var ahead: float = (player.global_position.x - global_position.x) * facing
			if ahead > 0.0 and ahead < 340.0 and _same_level():
				player.receive_attack(9, self, "fire")
			if attack_timer >= 0.95:
				attack_phase = 33
				attack_timer = 0.0
		33:
			if attack_timer >= 0.6:
				attack_phase = 0
				attack_cd = _rng.randf_range(0.8, 1.4)


func _fire_spread() -> void:
	var hr := rig as HumanRig
	hr.umbrella_flash = 1.0
	var muzzle: Vector2 = _muzzle()
	AudioManager.play("shotgun", global_position, 0.0, 0.04)
	GameState.shake(6.0, 0.18)
	FX.burst(get_parent(), muzzle, Color(1.0, 0.8, 0.4), 16, 460.0, 0.16, 4.0, 0.0)
	GameState.make_noise(global_position, 1200.0, "disparo")
	if mode == "ground":
		velocity.x = -facing * 160.0
	# abanico de perdigones (±13°): solo acierta si Batman sigue dentro
	for k in 7:
		var a: float = deg_to_rad(lerpf(-13.0, 13.0, k / 6.0))
		_pellets.append([muzzle, muzzle + _aim_dir.rotated(a) * 1000.0, 0.14])
	var to_p: Vector2 = player.chest_position() - muzzle
	var inside: bool = absf(to_p.angle_to(_aim_dir)) < deg_to_rad(14.0) and to_p.length() < 1050.0
	if inside and _line_clear(muzzle, player.chest_position()):
		player.receive_attack(14 if phase == 1 else 16, self, "bullet")


func is_telegraphing() -> bool:
	# estocada (barras de acero) y lanzallamas (aviso azul) se contraatacan
	return engaged and st == St.COMBAT and attack_phase in [1, 31]


func countered() -> void:
	if attack_phase == 31:
		# la llama se ahoga en el paraguas: humo negro y aturdido
		FX.burst(get_parent(), _muzzle(), Color(0.2, 0.2, 0.22, 0.8), 14, 200.0, 0.8, 12.0, -60.0)
		AudioManager.play("spark", global_position, -2.0)
		_say("broken")
		stun_time = 2.2
	else:
		stun_time = 1.6
	attack_phase = 0
	shielding = 0.0
	_set_st(St.STUNNED)
	attack_cd = 1.2


# =================================================================== vulnerabilidades

## Tirón de la Batgarra: con el escudo abierto o apuntando, en el mismo nivel y
## delante de Batman.
func can_be_grapple_pulled(p: Node2D) -> bool:
	if not engaged or _won or _scripted > 0.0 or mode != "ground" or st != St.COMBAT or _pull_cd > 0.0:
		return false
	if not (shielding > 0.0 or attack_phase in [11, 12]):
		return false
	var d: Vector2 = global_position - p.global_position
	var pf: int = int(p.get("facing"))
	return absf(d.y) < 120.0 and d.x * pf > 60.0 and absf(d.x) < 700.0


func grapple_pull(p: Node2D) -> void:
	var hr := rig as HumanRig
	shielding = 0.0
	attack_phase = 0
	hr.umbrella_open = 0.0
	_pull_cd = 3.0
	facing = 1 if p.global_position.x > global_position.x else -1
	velocity.x = facing * 360.0   # el tirón lo arrastra hacia Batman
	AudioManager.play("umbrella_block", global_position, -2.0)
	FX.sparks(get_parent(), global_position + Vector2(facing * 60.0, -110.0))
	_say("guard")
	_set_st(St.STUNNED)
	stun_time = 2.4
	guard_opened.emit()


func drop_label() -> String:
	return "Ataque en picado"


func can_be_drop_takedown() -> bool:
	return engaged and not _won and _scripted <= 0.0 and st in [St.COMBAT, St.STUNNED]


func begin_takedown(_p: Node2D) -> void:
	# picado: queda clavado mientras Batman cae sobre él
	_diving = true
	shielding = 0.0
	attack_phase = 0
	velocity = Vector2.ZERO
	_scripted = 0.85
	_after_script = "dive_wait"


func knockout(_silent: bool) -> void:
	if not _diving:
		return     # el combate termina al vaciar su barra de vida
	_diving = false
	_scripted = 0.0
	_after_script = ""
	GameState.add_fear(6.0)
	AudioManager.play("hit_heavy", global_position, 0.0)
	FX.hit(get_parent(), global_position + Vector2(0, -120), true)
	if mode == "perch":
		knock_down(4, "picado")
	else:
		_damage(4, "dive")
		if not _won:
			_set_st(St.STUNNED)
			stun_time = 2.4


## Lo tira de la pasarela al muelle: daño, caída y aturdido en el suelo.
func knock_down(dmg: int, cause: String) -> void:
	if _won:
		return
	var from_dir: int = 1 if player != null and player.global_position.x < global_position.x else -1
	shielding = 0.0
	attack_phase = 0
	mode = "ground"
	_set_perch_collision(false)
	var land := Vector2(global_position.x + from_dir * 90.0, 0.0)
	var t := create_tween()
	t.tween_property(self, "global_position", Vector2(lerpf(global_position.x, land.x, 0.4), global_position.y - 40.0), 0.16).set_ease(Tween.EASE_OUT)
	t.tween_property(self, "global_position", land, 0.42).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
	t.tween_callback(func() -> void:
		AudioManager.play("land", global_position, 0.0)
		FX.dust(get_parent(), global_position)
		GameState.shake(9.0, 0.25))
	_scripted = 0.6
	_after_script = "downed"
	_say("down")
	knocked_down.emit(cause)
	_damage(dmg, "env")


## Golpe del entorno en el muelle (la carga de la grúa le cae al lado).
func env_hit(dmg: int) -> void:
	if _won or not engaged:
		return
	if mode == "perch":
		knock_down(dmg, "carga")
		return
	shielding = 0.0
	attack_phase = 0
	_say("down")
	_damage(dmg, "env")
	if not _won:
		_set_st(St.STUNNED)
		stun_time = 2.6


## Descarga del generador sobre el charco de la pasarela.
func shock() -> void:
	if _won or mode != "perch":
		return
	rig.flash = 1.0
	FX.sparks(get_parent(), global_position + Vector2(0, -60))
	FX.sparks(get_parent(), global_position + Vector2(0, -140))
	knock_down(3, "generador")


## Granada de humo y subida a la pasarela elevada (fase 2).
func begin_retreat() -> void:
	if _won or mode == "perch" or _scripted > 0.0:
		return
	shielding = 0.0
	attack_phase = 0
	velocity = Vector2.ZERO
	_scripted = 1.35
	_after_script = "perched"
	var sm := SmokeCloud.new()
	sm.global_position = global_position + Vector2(0, -10)
	get_parent().add_child(sm)
	_say("retreat")
	var t := create_tween()
	var mid := Vector2((global_position.x + perch_spot.x) * 0.5, perch_spot.y - 140.0)
	t.tween_interval(0.35)
	t.tween_property(self, "global_position", mid, 0.55).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
	t.tween_property(self, "global_position", perch_spot, 0.4).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)


func _end_script() -> void:
	var what: String = _after_script
	_after_script = ""
	match what:
		"perched":
			mode = "perch"
			_set_perch_collision(true)
			velocity = Vector2.ZERO
			_set_st(St.COMBAT)
			_shot_cd = 1.4
			retreated.emit()
		"downed":
			_set_st(St.STUNNED)
			stun_time = 3.2
		"dive_wait":
			# Batman no llegó a caerle encima
			_diving = false


func stun(t: float) -> void:
	# el humo lo ciega, pero menos que a sus matones
	if not engaged or _won or _scripted > 0.0:
		return
	shielding = 0.0
	attack_phase = 0
	_set_st(St.STUNNED)
	stun_time = t * 0.6


func is_hittable() -> bool:
	if not engaged or _won or _scripted > 0.0:
		return false
	if mode == "perch":
		# en la pasarela solo se le alcanza desde la propia pasarela
		return player != null and is_instance_valid(player) and _same_level()
	return true


func take_hit(_dmg: int, hit_kind: String, from_dir: int) -> String:
	if not engaged or _won or _scripted > 0.0:
		return "none"
	var hr := rig as HumanRig
	var frontal: bool = from_dir == -facing
	# picado en vuelo (patada planeando): ignora el escudo
	if hit_kind == "glide":
		AudioManager.play("hit_heavy", global_position, 0.0)
		if mode == "perch":
			knock_down(3, "picado")
			return "hit"
		shielding = 0.0
		_damage(3, "dive")
		if not _won:
			_set_st(St.STUNNED)
			stun_time = 1.8
		return "hit"
	# en la pasarela: un golpe por la espalda lo tira abajo
	if mode == "perch":
		if not frontal and st != St.STUNNED:
			knock_down(2, "espalda")
			return "hit"
		_block_fx(from_dir)
		return "blocked"
	# escudo del paraguas: bloquea golpes y Batarangs frontales
	if shielding > 0.0 and st == St.COMBAT:
		if frontal:
			_block_fx(from_dir)
			return "blocked"
		shielding = 0.0       # golpe por la espalda: cierra el paraguas del susto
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
	hit_react = 0.18
	attack_phase = 0
	velocity.x = from_dir * (220.0 if hit_kind == "light" else 380.0)
	if hit_kind in ["heavy", "counter"]:
		GameState.add_fear(2.0)
	if hit_kind == "stun" and st != St.STUNNED:
		_set_st(St.STUNNED)
		stun_time = 1.2
	if _rng.randf() < 0.45 and bark_time <= 0.2:
		_say("hurt%d" % phase)
	_damage(dealt, hit_kind)
	if _won:
		return "ko"
	hr.umbrella_open = minf(hr.umbrella_open, 1.0)
	return "hit"


func _block_fx(from_dir: int) -> void:
	rig.flash = 0.35
	velocity.x = from_dir * 120.0
	FX.sparks(get_parent(), global_position + Vector2(facing * 70.0, -110.0))
	AudioManager.play("umbrella_block", global_position, -3.0)
	if bark_time <= 0.0:
		_say("shield")


## Resta vida, actualiza la barra y dispara los cambios de fase.
func _damage(dealt: int, _src: String) -> void:
	boss_hp = maxi(0, boss_hp - dealt)
	rig.flash = 1.0
	health_changed.emit(float(boss_hp) / float(MAX_BOSS_HP))
	var frac: float = float(boss_hp) / float(MAX_BOSS_HP)
	var want_phase: int = 1 if frac > PHASE_2_AT else (2 if frac > PHASE_3_AT else 3)
	if boss_hp > 0 and want_phase > phase:
		phase = want_phase
		_rage_t = 4.0
		bark_time = 0.0
		_say("retreat" if phase == 2 else "panic")
		bark_time = 2.6
		GameState.shake(6.0, 0.3)
		phase_changed.emit(phase)
		if phase == 2 and mode == "ground":
			# deja el aturdimiento y huye a la pasarela
			if _scripted <= 0.0:
				_set_st(St.COMBAT)
				begin_retreat()
			else:
				_after_script = "downed"   # termina la caída y luego sube
		elif phase == 3 and st == St.STUNNED:
			stun_time = minf(stun_time, 0.8)
	if boss_hp <= 0:
		_win()


func can_be_silent_takedown(_p: Node2D) -> bool:
	return false


func hear_noise(_pos: Vector2, _radius: float, _source: String = "") -> void:
	pass


func _win() -> void:
	if _won:
		return
	_won = true
	engaged = false
	shielding = 0.0
	attack_phase = 0
	_scripted = 0.0
	(rig as HumanRig).umbrella_open = 0.0
	_set_st(St.KO)
	set_collision_layer_value(3, false)
	_set_perch_collision(false)
	velocity = Vector2(-facing * 160.0, -140.0)
	defeated.emit()


# =================================================================== aspecto

func _update_pose(delta: float) -> void:
	if _scripted > 0.0:
		rig.facing = facing
		rig.jitter = 0.0
		if _after_script == "perched":
			# subiendo entre el humo, agarrado al paraguas
			rig.set_pose({"lean": 0.2, "head": -0.2, "r_sh": 2.6, "r_el": 0.3, "l_sh": 2.2, "l_el": 0.6, "l_hip": 0.9, "l_knee": 1.1, "r_hip": 0.2, "r_knee": 0.6}, 14.0)
		elif _after_script == "downed":
			rig.set_pose({"lean": -0.3, "head": 0.3, "r_sh": 2.2, "r_el": 0.8, "l_sh": 2.0, "l_el": 0.9, "l_hip": 0.6, "l_knee": 0.8, "r_hip": -0.2, "r_knee": 0.5}, 18.0)
		else:
			rig.set_pose({"lean": 0.25, "head": 0.25, "r_sh": 0.4, "r_el": 1.2, "l_sh": 0.6, "l_el": 1.2, "l_hip": 0.3, "l_knee": 0.4, "r_hip": -0.2, "r_knee": 0.3}, 12.0)
		return
	if st == St.COMBAT and engaged and hit_react <= 0.0:
		rig.facing = facing
		var t: float = Time.get_ticks_msec() / 1000.0
		rig.jitter = 1.4 if (_rage_t > 0.0 or phase >= 3) else 0.0
		rig.outline = DetVision.hi(DetVision.RED, 0.9) if GameState.detective_mode else Color(0, 0, 0, 0)
		if shielding > 0.0:
			# paraguas abierto por delante, cuerpo encogido detrás
			rig.set_pose({"lean": 0.12, "head": 0.1, "r_sh": 1.45, "r_el": 0.25, "l_sh": 0.6, "l_el": 1.4, "l_hip": 0.35, "l_knee": 0.45, "r_hip": -0.25, "r_knee": 0.3}, 14.0)
			return
		match attack_phase:
			11, 12:
				# apuntando con el paraguas como un fusil (hacia arriba si Batman está en lo alto)
				var up: float = clampf(-_aim_dir.y, -0.6, 0.9)
				rig.set_pose({"lean": -0.04, "head": -0.05 - up * 0.3, "r_sh": 1.55 + up, "r_el": 0.0, "l_sh": 1.2 + up * 0.8, "l_el": 0.45, "l_hip": 0.3, "l_knee": 0.3, "r_hip": -0.2, "r_knee": 0.2}, 18.0)
				return
			1, 21:
				var k: float = clampf(attack_timer / (_windup_time() if attack_phase == 1 else _blade_warn()), 0.0, 1.0)
				rig.set_pose({"lean": -0.2 - k * 0.1, "head": 0.0, "r_sh": 0.6 - k * 0.5, "r_el": 1.6, "l_sh": 0.9, "l_el": 1.2, "l_hip": 0.35, "l_knee": 0.4, "r_hip": -0.4, "r_knee": 0.3}, 14.0)
				return
			2, 22:
				rig.set_pose({"lean": 0.4, "head": -0.1, "r_sh": 1.6, "r_el": 0.0, "l_sh": -0.3, "l_el": 0.6, "l_hip": 0.6, "l_knee": 0.6, "r_hip": -0.45, "r_knee": 0.2}, 40.0)
				return
			24:
				# sin aliento, apoyado en las rodillas
				var br: float = sin(t * 7.0) * 0.05
				rig.set_pose({"lean": 0.45 + br, "head": 0.2, "r_sh": 0.5, "r_el": 0.8, "l_sh": 0.4, "l_el": 0.9, "l_hip": 0.5, "l_knee": 0.6, "r_hip": 0.3, "r_knee": 0.5}, 10.0)
				return
			31, 32, 33:
				rig.set_pose({"lean": -0.08, "head": -0.05, "r_sh": 1.5, "r_el": 0.05, "l_sh": 1.25, "l_el": 0.4, "l_hip": 0.4, "l_knee": 0.35, "r_hip": -0.25, "r_knee": 0.25}, 18.0)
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
		# derrotado: de rodillas en el muelle, sujetándose el costado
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
	for p in _pellets:
		var a: float = clampf(float(p[2]) / 0.14, 0.0, 1.0)
		draw_line(to_local(p[0]), to_local(p[1]), Color(1.0, 0.85, 0.55, 0.55 * a), 1.6, true)
	if not engaged or player == null or not is_instance_valid(player) or _scripted > 0.0:
		return
	var top := Vector2(0, -215)
	if st == St.COMBAT and attack_phase in [11, 12]:
		# láser del cañón del paraguas; en el destello se fija el abanico
		var k: float = clampf(_shot_aim / _aim_time(), 0.0, 1.0)
		var from: Vector2 = to_local(_muzzle())
		var dir: Vector2 = _aim_dir
		draw_line(from, from + dir * 1000.0, Color(0.86, 0.15, 0.15, 0.25 + k * 0.6), 1.5 + k * 2.0, true)
		if _aim_locked and attack_phase == 11:
			for s in [-1.0, 1.0]:
				draw_line(from, from + dir.rotated(deg_to_rad(13.0) * s) * 700.0, Color(0.86, 0.15, 0.15, 0.35), 1.0, true)
			draw_circle(from, 14.0, Color(1.0, 0.9, 0.6, 0.85))
		_draw_warn(top, Color("#DC2626"), k)
	elif st == St.COMBAT and attack_phase == 21:
		_draw_warn(top, Color("#DC2626"), clampf(attack_timer / _blade_warn(), 0.0, 1.0))
		# destello rojo de la cuchilla oculta
		var tip: Vector2 = to_local(_muzzle()) + Vector2(-facing * 20.0, 0)
		var f: float = 0.5 + 0.5 * sin(attack_timer * 40.0)
		draw_circle(tip, 9.0 + f * 6.0, Color(0.86, 0.15, 0.15, 0.55 + 0.35 * f))
	elif st == St.COMBAT and attack_phase == 31:
		# destello azul: contraataque
		var k2: float = clampf(attack_timer / 0.72, 0.0, 1.0)
		var blue := Color(0.3, 0.6, 1.0)
		var r: float = 26.0 - k2 * 8.0
		draw_arc(top, r, 0, TAU, 32, Color(blue.r, blue.g, blue.b, 0.55 + 0.45 * sin(k2 * 30.0)), 4.0, true)
		draw_circle(to_local(_muzzle()), 10.0 + k2 * 8.0, Color(0.35, 0.6, 1.0, 0.35 + k2 * 0.5))
	elif st == St.COMBAT and attack_phase == 32:
		# chorro de fuego
		var m: Vector2 = to_local(_muzzle())
		var tt: float = Time.get_ticks_msec() / 1000.0
		for i in 6:
			var len: float = 300.0 + sin(tt * 30.0 + i) * 30.0
			var w: float = 20.0 + i * 9.0
			var poly := PackedVector2Array([m, m + Vector2(facing * len, -w), m + Vector2(facing * (len + 30.0), 0), m + Vector2(facing * len, w * 0.6)])
			draw_colored_polygon(poly, Color(1.0, 0.35 + i * 0.08, 0.08, 0.16))
		draw_circle(m, 12.0, Color(1.0, 0.85, 0.5, 0.8))


func _draw_warn(top: Vector2, col: Color, k: float) -> void:
	col.a = 0.6 + 0.4 * sin(k * 28.0)
	var r: float = 16.0 - k * 4.0
	var pts := PackedVector2Array([top + Vector2(0, -r), top + Vector2(r, 0), top + Vector2(0, r), top + Vector2(-r, 0)])
	draw_colored_polygon(pts, Color(col.r, col.g, col.b, col.a * 0.35))
	pts.append(pts[0])
	draw_polyline(pts, col, 2.5, true)


func _say(cat: String) -> void:
	var arr: Array = BOSS_BARKS.get(cat, [])
	if arr.is_empty():
		return
	bark_text = arr[_rng.randi() % arr.size()]
	bark_time = 2.0
