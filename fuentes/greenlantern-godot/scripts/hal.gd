class_name Hal
extends Actor
## Hal Jordan jugable. Movimiento 2.5D (x + profundidad), vuelo libre con
## altitud, vuelo guiado (circuito), combate de 4 pilares (rápido, pesado,
## construcciones y movilidad) y cambio de construcción en tiempo real sin
## pausar. La energía de Voluntad alimenta las construcciones.

const CONSTRUCTS := ["PUÑO", "ESPADA", "ESCUDO", "CAÑÓN", "PLATAFORMA", "PROPULSOR"]
## Coste de Voluntad: [rápido, pesado]
const COST := [[0.0, 18.0], [0.0, 14.0], [0.0, 10.0], [3.0, 22.0], [12.0, 10.0], [10.0, 24.0]]

const POSES := {
	# reposo: brazos relajados a los lados, codos apenas flexionados
	"idle": {"lean": 0.03, "head": -0.02, "l_sh": 0.12, "l_el": 0.32, "r_sh": 0.2, "r_el": 0.38, "l_hip": -0.12, "l_knee": 0.12, "r_hip": 0.2, "r_knee": 0.1, "drop": 0.0},
	# guardia de combate (enemigos cerca): puños a media altura, sin encoger los brazos
	"ready": {"lean": 0.1, "head": -0.05, "l_sh": 0.5, "l_el": 1.15, "r_sh": 0.7, "r_el": 1.0, "l_hip": -0.22, "l_knee": 0.25, "r_hip": 0.34, "r_knee": 0.2, "drop": 2.0},
	"hover": {"lean": 0.1, "head": -0.06, "l_sh": 0.22, "l_el": 0.5, "r_sh": 0.36, "r_el": 0.55, "l_hip": -0.22, "l_knee": 0.6, "r_hip": 0.1, "r_knee": 0.42, "drop": 0.0},
	"fly": {"lean": 0.0, "head": -0.85, "l_sh": -0.25, "l_el": 0.2, "r_sh": 3.05, "r_el": 0.0, "l_hip": -0.05, "l_knee": 0.12, "r_hip": 0.06, "r_knee": 0.2, "drop": 0.0},
	"jab_r": {"lean": 0.2, "head": -0.1, "l_sh": 0.5, "l_el": 1.9, "r_sh": 1.6, "r_el": 0.05, "l_hip": -0.3, "l_knee": 0.2, "r_hip": 0.45, "r_knee": 0.3, "drop": 4.0},
	"jab_l": {"lean": 0.22, "head": -0.1, "l_sh": 1.6, "l_el": 0.05, "r_sh": 0.5, "r_el": 1.9, "l_hip": -0.3, "l_knee": 0.2, "r_hip": 0.45, "r_knee": 0.3, "drop": 4.0},
	"big": {"lean": 0.32, "head": -0.15, "l_sh": -0.4, "l_el": 0.6, "r_sh": 1.5, "r_el": 0.0, "l_hip": -0.45, "l_knee": 0.15, "r_hip": 0.6, "r_knee": 0.45, "drop": 10.0},
	"raise": {"lean": -0.2, "head": 0.1, "l_sh": 0.3, "l_el": 1.2, "r_sh": 2.4, "r_el": 0.62, "l_hip": -0.2, "l_knee": 0.3, "r_hip": 0.3, "r_knee": 0.2, "drop": 0.0},
	"slam": {"lean": 0.45, "head": -0.25, "l_sh": 0.6, "l_el": 0.8, "r_sh": 1.1, "r_el": 0.1, "l_hip": -0.5, "l_knee": 0.4, "r_hip": 0.7, "r_knee": 0.9, "drop": 18.0},
	"slash_a": {"lean": 0.1, "head": 0.0, "l_sh": 0.4, "l_el": 1.6, "r_sh": 2.7, "r_el": 0.4, "l_hip": -0.25, "l_knee": 0.2, "r_hip": 0.35, "r_knee": 0.2, "drop": 2.0},
	"slash_b": {"lean": 0.35, "head": -0.1, "l_sh": 0.2, "l_el": 1.4, "r_sh": 0.9, "r_el": 0.05, "l_hip": -0.4, "l_knee": 0.2, "r_hip": 0.55, "r_knee": 0.4, "drop": 8.0},
	# proyectar con el anillo: brazo derecho alto y estirado, cuerpo atrás, puño izquierdo
	# recogido al pecho (no es un golpe: el peso no va hacia delante como en jab_r)
	"cast": {"lean": -0.06, "head": -0.14, "l_sh": 0.85, "l_el": 1.55, "r_sh": 2.05, "r_el": 0.0, "l_hip": -0.32, "l_knee": 0.22, "r_hip": 0.42, "r_knee": 0.14, "drop": 3.0},
	# apuntar el cañón: brazo derecho horizontal y la mano izquierda sujeta la muñeca
	"aim": {"lean": 0.04, "head": -0.04, "l_sh": 1.2, "l_el": 0.5, "r_sh": 1.57, "r_el": 0.0, "l_hip": -0.35, "l_knee": 0.3, "r_hip": 0.45, "r_knee": 0.25, "drop": 6.0},
	# estocada con la lanza: zancada larga y brazo izquierdo atrás como contrapeso
	"thrust": {"lean": 0.38, "head": -0.12, "l_sh": -0.35, "l_el": 0.4, "r_sh": 1.5, "r_el": 0.0, "l_hip": -0.55, "l_knee": 0.25, "r_hip": 0.75, "r_knee": 0.55, "drop": 12.0},
	# crear una plataforma: el anillo apunta al suelo, la mirada abajo
	"summon": {"lean": 0.18, "head": 0.15, "l_sh": 0.35, "l_el": 0.6, "r_sh": 0.95, "r_el": 0.05, "l_hip": -0.2, "l_knee": 0.35, "r_hip": 0.3, "r_knee": 0.3, "drop": 5.0},
	"block": {"lean": 0.05, "head": 0.0, "l_sh": 1.35, "l_el": 0.9, "r_sh": 1.5, "r_el": 0.5, "l_hip": -0.3, "l_knee": 0.3, "r_hip": 0.4, "r_knee": 0.3, "drop": 6.0},
	"hurt": {"lean": -0.35, "head": 0.35, "l_sh": -0.5, "l_el": 0.6, "r_sh": -0.3, "r_el": 0.8, "l_hip": -0.1, "l_knee": 0.5, "r_hip": 0.3, "r_knee": 0.6, "drop": 6.0},
	"dodge": {"lean": 0.5, "head": -0.3, "l_sh": -0.6, "l_el": 0.5, "r_sh": -0.4, "r_el": 0.6, "l_hip": -0.6, "l_knee": 1.0, "r_hip": 0.2, "r_knee": 1.2, "drop": 0.0},
	# de rodillas junto a Abin Sur (cinemática), una mano tendida hacia él: rodilla derecha y
	# pie izquierdo en el suelo (drop negativo: con 58 la rodilla se hundía bajo el suelo)
	"kneel": {"lean": 0.3, "head": 0.3, "l_sh": 0.35, "l_el": 0.5, "r_sh": 1.05, "r_el": 0.35, "l_hip": 1.45, "l_knee": 2.1, "r_hip": -0.15, "r_knee": 1.9, "drop": -8.0},
	# derrotado: tumbado boca arriba, con cadera, talones y manos en la línea de suelo
	"down": {"lean": -1.3, "head": -0.1, "l_sh": 2.75, "l_el": 0.1, "r_sh": 2.5, "r_el": 0.1, "l_hip": 1.5, "l_knee": 0.1, "r_hip": 1.55, "r_knee": 0.25, "drop": -4.0},
}

var rig: HalRig
var hp: float = 100.0
var max_hp: float = 100.0
var will: float = 100.0
var max_will: float = 100.0
## Gestión de energía (Capítulo 3 en adelante): multiplicadores del gasto de
## cada construcción y de la recuperación de voluntad.
var cost_mul: float = 1.0
var regen_mul: float = 1.0
var construct: int = 0
var facing: int = 1
var vx: float = 0.0
var vz: float = 0.0
var valt: float = 0.0
var state: String = "free"    # free, attack, hurt, dodge, fall, dead, locked
var st_t: float = 0.0
var atk: Dictionary = {}
var combo: int = 0
var combo_t: float = 0.0
var buffer: String = ""
var buffer_t: float = 0.0
var invuln: float = 0.0
var dodge_cd: float = 0.0
var will_delay: float = 0.0
var shielding: bool = false
var shield_fx: ConstructFx = null
var block_t: float = -10.0
var _shield_prev: int = -1          # construcción a la que vuelven el escudo rápido y el gancho solo
var flight_disabled: bool = false
var max_alt: float = 640.0
## Vuelo de crucero del Linterna veterano (Capítulo 5): sosteniendo el rumbo en el aire, la
## velocidad sube sola hasta CRUCERO_VEL. No usa teclas nuevas. Los demás capítulos no lo activan.
const CRUCERO_VEL := 1180.0
var veterano: bool = false
var crucero: float = 0.0            # 0..1 cuánto se ha acelerado
var guided: bool = false
var guided_cam_x: float = 0.0
## Giro del cuerpo mientras una escena lo mueve (estado «cutscene»); 0 = erguido.
var rot_escena: float = 0.0
var fizzle_t: float = 0.0
var _time: float = 0.0
var _hit_once: Dictionary = {}
var _walk_ph: float = 0.0
## Ataques con ratón (clic izq. = golpe, clic der. = fuerte). No están en el
## InputMap: llegan por _unhandled_input, así que un clic que recoge la
## interfaz (pausa, resultados, botones táctiles, diálogos) nunca golpea.
const MOUSE_ATTACKS := {MOUSE_BUTTON_LEFT: "attack_light", MOUSE_BUTTON_RIGHT: "attack_heavy"}
var _click: Dictionary = {}         # acción -> clic de juego en este fotograma
var _click_held: Dictionary = {}    # acción -> botón mantenido desde un clic de juego
## Capacidades desbloqueadas (los capítulos las conceden poco a poco).
var has_ring: bool = true
var can_fly: bool = true
var unlocked: Array = [0, 1, 2, 3, 4, 5]
var suited: bool = true
## Movimiento automático (cinemáticas): x de destino, INF = desactivado.
var auto_x: float = INF
## Pilotando el caza de pruebas (prólogo): sin anillo ni disparos.
var in_jet: bool = false

## Estadísticas para la evaluación del capítulo.
var stats := {"hits": 0, "light": 0, "heavy": 0, "constructs": {}, "dmg_taken": 0.0, "air_time": 0.0, "combo_max": 0, "blocks": 0, "dodges": 0, "falls": 0, "counters": 0}


func _ready() -> void:
	shadow_r = 40.0
	rig = HalRig.new()
	# escala humana de referencia (~184 px de pie): la misma que el personal de
	# Ferris y los Linternas de fondo; Sinestro algo más alto y Kilowog enorme
	rig.size_mul = 1.0
	rig.suited = suited
	rig.wears_ring = has_ring
	add_child(rig)
	rig.set_pose(POSES["idle"], 100.0)
	rig.snap_pose()
	sync_pos()
	# arte de los constructos y sus efectos cargado ya, no en el primer golpe
	ConstructFx.precargar()


func unlock_all() -> void:
	has_ring = true
	can_fly = true
	unlocked = [0, 1, 2, 3, 4, 5]
	set_suited(true)


func unlock(i: int) -> void:
	if not unlocked.has(i):
		unlocked.append(i)
		unlocked.sort()


## Aspecto: true = traje de Green Lantern; false = mono de piloto.
func set_suited(on: bool) -> void:
	suited = on
	if rig != null:
		rig.suited = on
		rig.wears_ring = has_ring


func box() -> Array:
	return [wx - 26.0, wx + 26.0, wz, 26.0, alt + 10.0, alt + 180.0]


## Cúpula del escudo: semiancho y alto (envuelve a Hal entero). La dibuja ConstructFx con
## estas medidas y los disparos se bloquean al tocar su borde, no al llegar al cuerpo.
const SHIELD_RX := 260.0
const SHIELD_RY := 330.0


## En vuelo el escudo es una esfera completa, más ceñida al cuerpo que la cúpula.
const ESFERA_R := 155.0
const ESFERA_VUELO := 20.0     # altura a la que la cúpula se cierra


static func escudo_esfera(altura: float) -> bool:
	return altura > ESFERA_VUELO


## Altura del centro de la esfera sobre los pies: el pecho o, volando bajo, lo que haga falta
## para que la esfera se pose en el suelo en vez de atravesarlo.
static func esfera_centro(altura: float) -> float:
	return maxf(95.0, ESFERA_R - altura)


## Zona que para el escudo de cualquier Linterna: cúpula en el suelo, esfera en vuelo.
static func zona_escudo(a: Actor, grosor: float = 60.0) -> Array:
	var z: Array = [a.wx - SHIELD_RX * 0.92, a.wx + SHIELD_RX * 0.92, a.wz, grosor, a.alt - 10.0, a.alt + SHIELD_RY * 0.95]
	if escudo_esfera(a.alt):
		var c: float = a.alt + esfera_centro(a.alt)
		z[0] = a.wx - ESFERA_R * 0.95
		z[1] = a.wx + ESFERA_R * 0.95
		z[4] = c - ESFERA_R * 0.95
		z[5] = c + ESFERA_R * 0.95
	return z


func shield_box() -> Array:
	return zona_escudo(self)


func is_air() -> bool:
	return alt > 2.0


# ---------------------------------------------------------------- bucle

func _process(delta: float) -> void:
	_time += delta
	st_t += delta
	invuln = maxf(0.0, invuln - delta)
	dodge_cd = maxf(0.0, dodge_cd - delta)
	combo_t = maxf(0.0, combo_t - delta)
	buffer_t = maxf(0.0, buffer_t - delta)
	fizzle_t = maxf(0.0, fizzle_t - delta)
	if combo_t <= 0.0 and state != "attack":
		combo = 0
	_regen(delta)
	for a in _click_held.keys():
		if not Input.is_mouse_button_pressed(int(_click_held[a]) as MouseButton):
			_click_held.erase(a)
	if is_air():
		stats["air_time"] += delta
	if guided:
		_guided(delta)
	else:
		match state:
			"free":
				_free(delta)
			"attack":
				_attack_step(delta)
			"hurt":
				_physics(delta, 0.0, 0.0, false, false)
				if st_t > 0.36:
					_set_state("free")
			"dodge":
				_dodge_step(delta)
			"fall":
				_fall_step(delta)
			"dead", "locked":
				vx = move_toward(vx, 0.0, 2000.0 * delta)
				vz = move_toward(vz, 0.0, 2000.0 * delta)
				_physics(delta, 0.0, 0.0, false, false)
	_update_shield(delta)
	_animate(delta)
	rig.facing = facing
	rig.aura = 0.4 + 0.6 * float(int(_time * 20.0) % 2) if invuln > 0.0 and state == "hurt" else 1.0
	sync_pos()
	# un clic vale solo para el fotograma en que llega: no se guarda para
	# cuando acabe una escena, un bloqueo o una pausa
	_click.clear()


## Acción pulsada en este fotograma: teclado / mando / táctil o clic de juego.
func pressed_now(a: String) -> bool:
	return Input.is_action_just_pressed(a) or _click.has(a)


## Acción mantenida (escudo con clic derecho).
func held(a: String) -> bool:
	return Input.is_action_pressed(a) or _click_held.has(a)


func _regen(delta: float) -> void:
	if not has_ring:
		return
	will_delay = maxf(0.0, will_delay - delta)
	if will_delay <= 0.0 and not shielding:
		will = minf(max_will, will + 11.0 * regen_mul * delta)


func _set_state(s: String) -> void:
	state = s
	st_t = 0.0
	# el escudo rápido acaba al cambiar de estado (golpe, esquiva...)
	if s != "attack" and _shield_prev >= 0:
		shielding = false
		construct = _shield_prev
		_shield_prev = -1


func _input_vec() -> Vector2:
	return Vector2(Input.get_axis("move_left", "move_right"), Input.get_axis("move_up", "move_down"))


func _free(delta: float) -> void:
	var iv: Vector2 = _input_vec()
	var up: bool = Input.is_action_pressed("ascend")
	var dn: bool = Input.is_action_pressed("descend")
	if level != null and not level.input_enabled():
		iv = Vector2.ZERO
		up = false
		dn = false
	if auto_x != INF:
		var dx: float = auto_x - wx
		if absf(dx) < 10.0:
			auto_x = INF
		else:
			iv.x = clampf(dx / 80.0, -1.0, 1.0) * 0.62
	if absf(iv.x) > 0.15:
		facing = 1 if iv.x > 0.0 else -1
	_physics(delta, iv.x, iv.y, up, dn)
	_read_actions()


func _read_actions() -> void:
	if level == null or not level.input_enabled():
		return
	for i in 6:
		if Input.is_action_just_pressed("c%d" % (i + 1)):
			set_construct(i)
	if Input.is_action_just_pressed("construct_next"):
		cycle_construct(1)
	if Input.is_action_just_pressed("construct_prev"):
		cycle_construct(-1)
	if Input.is_action_just_pressed("dodge") and dodge_cd <= 0.0:
		_start_dodge()
		return
	# investigar (E / LB, como interactuar en Batman); en táctil no hay botón
	# propio y vale el de golpe, con menos prioridad que investigar
	var touch_hit: bool = Game.touch_visible() and Input.is_action_just_pressed("attack_light")
	if (Input.is_action_just_pressed("interact") or touch_hit) and level.has_method("try_interact") and level.try_interact():
		return
	if not has_ring:
		return
	# escudo rápido (L / Y, como el contraataque de Batman): bloquea sin
	# cambiar de construcción y vuelve a la anterior al soltar
	if Input.is_action_just_pressed("shield") and unlocked.has(2) and state == "free":
		_shield_prev = construct
		construct = 2
		_start_attack(true)
		return
	if state != "free":
		return
	# un solo ataque por fotograma: si llegan los dos clics, manda el golpe
	if pressed_now("attack_light") or (buffer == "L" and buffer_t > 0.0):
		buffer = ""
		_start_attack(false)
	elif pressed_now("attack_heavy") or (buffer == "H" and buffer_t > 0.0):
		buffer = ""
		if not _gancho_solo():
			_start_attack(true)


## Golpe fuerte junto a algo que solo se mueve con el GANCHO (la baliza del Capítulo 5): sale
## el gancho sin elegir PLATAFORMA, mire Hal hacia donde mire, y al terminar vuelve la
## construcción de antes. Sin voluntad para pagarlo, sigue el golpe fuerte normal.
func _gancho_solo() -> bool:
	if not unlocked.has(4) or will < float(COST[4][1]) * cost_mul:
		return false
	var t: Object = level.nearest_target(self, 0, 650.0, 140.0)
	if t == null or not t.has_method("pide_gancho"):
		return false
	var caja: Array = t.box()
	facing = 1 if (float(caja[0]) + float(caja[1])) * 0.5 >= wx else -1
	if construct != 4:
		_shield_prev = construct
		construct = 4
	_start_attack(true)
	return true


func _unhandled_input(event: InputEvent) -> void:
	if not event is InputEventMouseButton:
		return
	var mb := event as InputEventMouseButton
	if MOUSE_ATTACKS.has(mb.button_index):
		var a: String = MOUSE_ATTACKS[mb.button_index]
		if not mb.pressed:
			_click_held.erase(a)
			return
		# los toques emulan clics: en táctil atacan los botones en pantalla
		if mb.device == InputEvent.DEVICE_ID_EMULATION or Controls.touch_recent():
			return
		if state == "dead" or level == null or not level.input_enabled():
			return
		_click[a] = true
		_click_held[a] = mb.button_index
		return
	if guided or state == "dead" or level == null or not level.input_enabled():
		return
	if mb.pressed:
		if mb.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			cycle_construct(1)
		elif mb.button_index == MOUSE_BUTTON_WHEEL_UP:
			cycle_construct(-1)


## ¿Hay un enemigo cerca? Con el anillo, Hal adopta la guardia de combate.
func _threat_near() -> bool:
	if not has_ring or level == null or level.cine.active:
		return false
	for e in level.enemies:
		if is_instance_valid(e) and not e.dead and absf(e.wx - wx) < 750.0 and absf(e.wz - wz) < 220.0:
			return true
	return false


## Pasa a la siguiente (o anterior) construcción desbloqueada.
func cycle_construct(step: int) -> void:
	if unlocked.is_empty():
		return
	var k: int = unlocked.find(construct)
	if k < 0:
		k = 0
	set_construct(int(unlocked[(k + step + unlocked.size()) % unlocked.size()]))


func set_construct(i: int) -> void:
	if i == construct or not unlocked.has(i) or not has_ring:
		return
	construct = i
	rig.ring_glow = 1.0
	Sfx.play("construct", -10.0, 0.05, 1.3)
	if level != null:
		level.on_construct_changed(i)


## Movimiento con inercia. ix/iz = entrada; up/dn = subir/bajar (vuelo).
func _physics(delta: float, ix: float, iz: float, up: bool, dn: bool) -> void:
	var air: bool = is_air()
	var sx: float = 610.0 if air else 440.0
	var sz: float = 320.0 if air else 270.0
	var acc: float = 2600.0 if air else 3600.0
	if veterano:
		var sostiene: bool = air and absf(ix) > 0.6 and state == "free" and not shielding and signf(vx) == signf(ix)
		crucero = clampf(crucero + (delta / 1.3 if sostiene else -delta * 2.6), 0.0, 1.0)
		if air:
			sx = lerpf(sx, CRUCERO_VEL, crucero * crucero)
	vx = move_toward(vx, ix * sx, acc * delta)
	vz = move_toward(vz, iz * sz, acc * delta)
	var fly_ok: bool = not flight_disabled and can_fly
	if fly_ok:
		var target_v: float = 0.0
		if up:
			# techo suave: frena al acercarse a la altura máxima
			target_v = 580.0 * clampf((max_alt - alt) / 110.0, 0.0, 1.0)
		elif dn:
			target_v = -640.0
		valt = move_toward(valt, target_v, 2400.0 * delta)
	else:
		valt -= 2200.0 * delta
	var antes: float = wx
	wx += vx * delta
	wz = clampf(wz + vz * delta, float(level.fondo_min) if level != null else 0.0, DEPTH)
	alt = alt + valt * delta
	if alt > max_alt:
		alt = max_alt
		valt = minf(valt, 0.0)
	if level != null:
		var b: Vector2 = level.bounds
		wx = level.clamp_walls(clampf(wx, b.x, b.y), antes)
		# foso: sin apoyo (suelo o plataforma) y sin vuelo, Hal cae
		var pit: bool = level.is_pit(wx, wz)
		if pit and not level.supported(wx, wz):
			if alt <= 0.0 and not fly_ok:
				_set_state("fall")
				valt = -300.0
				Sfx.play("whoosh", -6.0)
				return
			if alt < 0.0 and fly_ok:
				alt = 0.0
				valt = maxf(valt, 0.0)
		elif alt < 0.0:
			alt = 0.0
			valt = maxf(valt, 0.0)
	elif alt < 0.0:
		alt = 0.0


func _fall_step(delta: float) -> void:
	valt -= 2400.0 * delta
	alt += valt * delta
	wx += vx * 0.3 * delta
	if alt < -520.0 and level != null:
		stats["falls"] += 1
		var p: Vector3 = level.pit_respawn()
		wx = p.x
		wz = p.y
		alt = p.z
		vx = 0.0
		vz = 0.0
		valt = 0.0
		hurt({"dmg": 10.0, "dir": 0, "unblockable": true}, true)
		_set_state("free")


# ---------------------------------------------------------------- ataques

func _start_attack(heavy: bool) -> void:
	var cost: float = COST[construct][1 if heavy else 0]
	if construct == 2 and heavy:
		cost = 4.0
	cost *= cost_mul
	if will < cost:
		_fizzle()
		return
	if cost > 0.0:
		will -= cost
		will_delay = 0.9
	var c: Dictionary = stats["constructs"]
	c[construct] = int(c.get(construct, 0)) + 1
	var sk: String = "heavy" if heavy else "light"
	stats[sk] = int(stats[sk]) + 1
	_assist()
	atk = {"heavy": heavy, "c": construct, "hit_done": false, "step": combo}
	_hit_once.clear()
	_set_state("attack")
	rig.ring_glow = 1.0
	if level != null:
		level.on_construct_used(construct, heavy)
	match construct:
		0:
			if heavy:
				atk.merge({"dur": 0.62, "hit": 0.36, "pose": ["raise", "slam"], "split": 0.3})
				_spawn_fx("hammer", 0.62, Vector2(0, 0), 1.0, true)
				Sfx.play("construct", -6.0, 0.05, 0.8)
			else:
				var big: bool = combo >= 2
				atk.merge({"dur": 0.38 if big else 0.24, "hit": 0.08, "pose": ["big" if big else ("jab_r" if combo % 2 == 0 else "jab_l")]})
				combo = (combo + 1) % 3
				combo_t = 0.55
		1:
			if heavy:
				atk.merge({"dur": 0.44, "hit": 0.13, "pose": ["slash_a", "thrust"], "split": 0.1})
				Sfx.play("construct", -6.0, 0.05, 1.1)
			else:
				atk.merge({"dur": 0.22, "hit": 0.06, "pose": ["slash_a", "slash_b"], "split": 0.05})
				combo = (combo + 1) % 3
				combo_t = 0.5
		2:
			if heavy:
				shielding = true
				atk.merge({"dur": 99.0, "hit": 99.0, "pose": ["block"], "hold": true})
				Sfx.play("shield", -4.0)
			else:
				atk.merge({"dur": 0.32, "hit": 0.09, "pose": ["block", "aim"], "split": 0.06})
		3:
			var fxc: ConstructFx
			if heavy:
				atk.merge({"dur": 0.56, "hit": 0.32, "pose": ["aim"]})
				fxc = _spawn_fx("cannon", 0.56, Vector2(0, 0), 1.3, true)
				Sfx.play("construct", -6.0, 0.05, 0.7)
			else:
				atk.merge({"dur": 0.2, "hit": 0.05, "pose": ["aim"]})
				fxc = _spawn_fx("cannon", 0.2, Vector2(0, 0), 1.0, true)
			# el cañón ya apunta al objetivo mientras carga; el disparo sale de su boca
			fxc.apunte = _apunte_de(_tiro_canon(mano_mundo()))
			atk["fx"] = fxc
		4:
			if heavy:
				atk.merge({"dur": 0.42, "hit": 0.1, "pose": ["cast"]})
			else:
				atk.merge({"dur": 0.28, "hit": 0.08, "pose": ["summon"]})
		5:
			if heavy:
				atk.merge({"dur": 0.62, "hit": 0.0, "pose": ["fly"], "dash": 1450.0})
				_spawn_fx("jet", 0.62, Vector2(0, 0), 1.0, true)
				Sfx.play("whoosh", 0.0, 0.05, 0.7)
			else:
				atk.merge({"dur": 0.32, "hit": 0.0, "pose": ["fly"], "dash": 1150.0})
				_spawn_fx("jet", 0.32, Vector2(0, 0), 0.8, true)
				Sfx.play("whoosh", -3.0)
			invuln = maxf(invuln, 0.15)


func _attack_step(delta: float) -> void:
	var dur: float = atk["dur"]
	var poses: Array = atk["pose"]
	var pi: int = 0
	if poses.size() > 1 and st_t >= float(atk.get("split", dur * 0.5)):
		pi = 1
	rig.set_pose(POSES[poses[pi]], 22.0)
	# deslizamiento según el ataque
	var dash: float = float(atk.get("dash", 0.0))
	if dash > 0.0:
		vx = dash * facing
		vz = move_toward(vz, 0.0, 3000.0 * delta)
		valt = 0.0
		_physics(delta, 0.0, 0.0, false, false)
		vx = dash * facing
		_dash_hits()
	else:
		var iv: Vector2 = _input_vec()
		vx = move_toward(vx, 0.0, 3200.0 * delta)
		vz = move_toward(vz, iv.y * 120.0, 2000.0 * delta)
		_physics(delta, 0.0, iv.y * 0.4, false, false)
	# escudo mantenido
	if atk.get("hold", false):
		if not (held("attack_heavy") or held("shield")) or will <= 0.0:
			_release_shield()
		return
	if not atk["hit_done"] and st_t >= float(atk["hit"]):
		atk["hit_done"] = true
		_apply_hit()
	# entrada en cola para encadenar (no durante escenas ni bloqueos)
	var can_act: bool = level != null and level.input_enabled()
	if not can_act:
		buffer = ""
	elif st_t > dur * 0.35:
		if pressed_now("attack_light"):
			buffer = "L"
			buffer_t = 0.3
		elif pressed_now("attack_heavy"):
			buffer = "H"
			buffer_t = 0.3
	if can_act and Input.is_action_just_pressed("dodge") and dodge_cd <= 0.0 and st_t > dur * 0.5:
		_start_dodge()
		return
	if st_t >= dur:
		_set_state("free")
		_read_actions()


func _apply_hit() -> void:
	if level == null:
		return
	var heavy: bool = atk["heavy"]
	var f: float = float(facing)
	var a0: float = alt - 60.0
	var a1: float = alt + 210.0
	match int(atk["c"]):
		0:
			if heavy:
				var hb := [_xr(40.0, 320.0)[0], _xr(40.0, 320.0)[1], wz, 95.0, alt - 220.0, alt + 220.0]
				var n: int = level.player_attack(hb, {"dmg": 26.0, "c": 0, "heavy": true, "knock": 430.0, "lift": 260.0, "breaks_guard": true, "down": true, "dir": facing, "stun": 0.9})
				level.shake(14.0)
				Sfx.play("hammer", 0.0)
				level.burst("ring", wx + f * 210.0, wz, maxf(0.0, alt - 100.0), Color(0.5, 1.0, 0.6), 1.2)
				if n > 0:
					level.hitstop(0.08)
			else:
				var big: bool = atk["pose"][0] == "big"
				# el anillo va en la derecha: el jab izquierdo es un directo con el guante (más
				# corto y sin puño de luz); el derecho y el remate proyectan el puño construido
				var izq: bool = atk["pose"][0] == "jab_l"
				if not izq:
					# el puño de luz nace en la mano del anillo y sale disparado hacia delante
					var m: Vector3 = mano_mundo()
					_spawn_fx("fist", 0.2 if not big else 0.3, Vector2((m.x - wx) * f + (50.0 if big else 30.0), m.z - alt), 1.0 if not big else 1.7, false)
				var alc: float = 240.0 if big else (130.0 if izq else 190.0)
				var r: Array = _xr(10.0, alc)
				var n2: int = level.player_attack([r[0], r[1], wz, 52.0, a0, a1], {"dmg": 14.0 if big else (6.0 if izq else 8.0), "c": 0, "heavy": false, "knock": 340.0 if big else 70.0, "lift": 150.0 if big else 0.0, "down": big, "dir": facing, "stun": 0.45})
				Sfx.play("punch" if n2 > 0 else "whoosh", -2.0 if n2 > 0 else -12.0, 0.1)
				if n2 > 0:
					level.hitstop(0.05 if big else 0.03)
					_impacto("imp_golpe", alc * 0.75, 125.0, 1.4 if big else (0.6 if izq else 0.9))
		1:
			if heavy:
				_spawn_fx("lance", 0.32, Vector2(0, 0), 1.0, true)
				var r2: Array = _xr(10.0, 360.0)
				level.player_attack([r2[0], r2[1], wz, 38.0, a0, a1], {"dmg": 20.0, "c": 1, "heavy": true, "knock": 260.0, "dir": facing, "stun": 0.6, "pierce": true, "agile": 1.5})
				Sfx.play("slash", 0.0, 0.05, 0.8)
			else:
				_spawn_fx("blade", 0.18, Vector2(0, 0), 1.0, true)
				var r3: Array = _xr(0.0, 190.0)
				var n3: int = level.player_attack([r3[0], r3[1], wz, 55.0, a0, a1], {"dmg": 12.0 if combo == 0 else 7.0, "c": 1, "heavy": false, "knock": 90.0, "dir": facing, "stun": 0.35, "agile": 1.6})
				Sfx.play("slash", -2.0)
				if n3 > 0:
					level.hitstop(0.03)
					_impacto("imp_corte", 140.0, 120.0, 1.0)
		2:
			_spawn_fx("bash", 0.25, Vector2(0, 0), 1.0, true)
			var r4: Array = _xr(0.0, 150.0)
			var n4: int = level.player_attack([r4[0], r4[1], wz, 65.0, a0, a1], {"dmg": 6.0, "c": 2, "heavy": false, "knock": 300.0, "dir": facing, "stun": 0.9})
			Sfx.play("block" if n4 > 0 else "whoosh", -3.0)
			if n4 > 0:
				_impacto("imp_escudo", 110.0, 110.0, 1.0)
		3:
			# el disparo sale de la boca del cañón empuñado, apuntado al objetivo
			var boca := Vector3(wx + f * 110.0, wz, alt + 120.0)
			var fxv: Variant = atk.get("fx")
			var dir: Vector3
			if is_instance_valid(fxv) and fxv is ConstructFx:
				var fxc: ConstructFx = fxv
				dir = _tiro_canon(fxc.boca_mundo())
				fxc.apunte = _apunte_de(dir)
				fxc.disparo_t = fxc.t
				boca = fxc.boca_mundo()
			else:
				dir = _tiro_canon(boca)
			if heavy:
				level.spawn_projectile(0, boca, dir * 1100.0, 28.0, {"radius": 30.0, "kind": "blast", "explode_r": 170.0, "construct": 3})
				Sfx.play("blast", -2.0)
				level.shake(6.0)
			else:
				level.spawn_projectile(0, boca, dir * 1600.0, 7.0, {"radius": 13.0, "construct": 3})
				Sfx.play("shot", -4.0)
		4:
			if heavy:
				var tgt2: Object = level.nearest_target(self, facing, 650.0, 140.0)
				var end := Vector2(f * 420.0, -130.0)
				if tgt2 != null:
					var tb2: Array = tgt2.box()
					end = Vector2((float(tb2[0]) + float(tb2[1])) * 0.5 - wx, -((float(tb2[4]) + float(tb2[5])) * 0.5 - alt)) / maxf(depth_scale(), 0.01)
					if tgt2.has_method("pulled"):
						tgt2.pulled(self)
					level.player_attack(tgt2.box(), {"dmg": 5.0, "c": 4, "heavy": true, "knock": 0.0, "dir": facing, "stun": 0.7, "only": tgt2})
				var fx: ConstructFx = _spawn_fx("hook", 0.6, Vector2(0, 0), 1.0, true)
				fx.target_pos = Vector2(end.x * f, end.y)
				if tgt2 is Actor and is_instance_valid(tgt2):
					var ta3: Actor = tgt2 as Actor
					var tb3: Array = ta3.box()
					fx.target = ta3
					fx.target_off = -((float(tb3[4]) + float(tb3[5])) * 0.5 - ta3.alt)
					if ta3.has_method("altura_gancho"):
						fx.target_off = -float(ta3.call("altura_gancho"))
				Sfx.play("construct", -4.0, 0.05, 1.6)
			else:
				level.spawn_platform(wx + f * 60.0, wz)
				Sfx.play("construct", -3.0, 0.05, 0.9)


## Intervalo x delante de Hal: [desde, hasta] según hacia dónde mira.
func _xr(a: float, b: float) -> Array:
	if facing > 0:
		return [wx + a, wx + b]
	return [wx - b, wx - a]


func _dash_hits() -> void:
	var heavy: bool = atk["heavy"]
	var r: Array = _xr(-30.0, 150.0)
	level.player_attack([r[0], r[1], wz, 70.0, alt - 80.0, alt + 220.0], {"dmg": 22.0 if heavy else 10.0, "c": 5, "heavy": heavy, "knock": 420.0, "lift": 200.0 if heavy else 60.0, "down": heavy, "dir": facing, "stun": 0.6, "once": _hit_once})


## Ayuda de apuntado: encara al objetivo más cercano y ajusta un poco la
## profundidad y la altura hacia él (combate 2.5D más legible).
func _assist() -> void:
	if level == null:
		return
	var tgt: Object = level.nearest_target(self, 0, 340.0, 150.0)
	if tgt == null:
		return
	var tb: Array = tgt.box()
	var tx: float = (float(tb[0]) + float(tb[1])) * 0.5
	if absf(tx - wx) > 20.0:
		facing = 1 if tx > wx else -1
	wz = move_toward(wz, float(tb[2]), 36.0)
	var ta: float = float(tb[4])
	if absf(ta - alt) < 260.0 and is_air():
		alt = maxf(0.0, move_toward(alt, ta, 60.0))


func _fizzle() -> void:
	if fizzle_t > 0.0:
		return
	fizzle_t = 0.6
	Sfx.play("block", -8.0, 0.05, 0.6)
	if level != null:
		level.burst("text", wx, wz, alt + 220.0, Color(0.6, 1.0, 0.7), 0.8, "VOLUNTAD")
		level.on_will_empty()


## Mano del anillo (derecha) en coordenadas de juego (x, profundidad, altura): origen de
## los constructos que se lanzan (puño) y referencia de los empuñados.
func mano_mundo() -> Vector3:
	var g: Vector2 = get_parent().to_local(rig.joint_global("r_hand"))
	return Vector3(g.x, wz, screen_y(wz, 0.0) - g.y)


## Dirección de tiro del cañón desde `from` hacia el objetivo más cercano (o al frente).
func _tiro_canon(from: Vector3) -> Vector3:
	var f := float(facing)
	var dir := Vector3(f, 0.0, 0.0)
	var tgt: Object = level.nearest_target(self, facing, 1400.0, 260.0) if level != null else null
	if tgt != null:
		var tb: Array = tgt.box()
		var tx: float = (float(tb[0]) + float(tb[1])) * 0.5
		var ta: float = (float(tb[4]) + float(tb[5])) * 0.5
		dir = Vector3(tx - from.x, float(tb[2]) - from.y, ta - from.z).normalized()
		if dir.x * f < 0.2:
			dir = Vector3(f, 0.0, 0.0)
	return dir


## Giro del cañón en su dibujo (0 = al frente) para una dirección de tiro: en pantalla la
## profundidad baja y la altura sube. Se limita para que no se descoloque del brazo.
func _apunte_de(dir: Vector3) -> float:
	return clampf(Vector2(dir.x * facing, dir.y - dir.z).angle(), -0.6, 0.6)


## Vuelo guiado: cañón al frente con su fogonazo; devuelve la boca (origen del disparo).
func _disparo_en_vuelo(tam: float) -> Vector3:
	var fx: ConstructFx = _spawn_fx("cannon", 0.18, Vector2.ZERO, tam, true)
	fx.disparo_t = 0.0
	return fx.boca_mundo()


## Destello de impacto delante de Hal (`dx` hacia donde mira, `da` de altura).
func _impacto(kind: String, dx: float, da: float, size: float) -> void:
	_spawn_fx(kind, 0.22, Vector2(dx, da), size, false)


func _spawn_fx(kind: String, life: float, off: Vector2, size: float, follow: bool) -> ConstructFx:
	var fx := ConstructFx.new()
	fx.kind = kind
	fx.life = life
	fx.facing = facing
	fx.size = size
	fx.emisor = self
	fx.wx = wx + off.x * facing
	fx.wz = wz + 1.0
	fx.alt = alt
	if follow:
		fx.follow = self
		fx.off = Vector2.ZERO
	else:
		# off.y = altura extra (el puño aparece a la altura del brazo)
		fx.alt = alt + off.y
		if kind == "fist":
			fx.vel = 260.0
	if level != null:
		level.add_world(fx)
	return fx


# ---------------------------------------------------------------- escudo

func _update_shield(delta: float) -> void:
	if shielding:
		will = maxf(0.0, will - 9.0 * delta)
		will_delay = 0.6
		if shield_fx == null or not is_instance_valid(shield_fx):
			shield_fx = _spawn_fx("shield", 9999.0, Vector2.ZERO, 1.0, true)
	elif shield_fx != null and is_instance_valid(shield_fx):
		shield_fx.life = shield_fx.t + 0.12
		shield_fx = null


func _release_shield() -> void:
	shielding = false
	if _shield_prev >= 0:
		construct = _shield_prev
		_shield_prev = -1
	# contraataque si acaba de bloquear
	if _time - block_t < 0.7 and level != null:
		level.player_attack([wx - 220.0, wx + 220.0, wz, 120.0, alt - 120.0, alt + 260.0], {"dmg": 18.0, "c": 2, "heavy": true, "knock": 420.0, "lift": 120.0, "dir": facing, "stun": 0.8, "radial": true, "x": wx})
		level.burst("ring", wx, wz, alt, Color(0.6, 1.0, 0.7), 1.0)
		level.burst("text", wx, wz, alt + 240.0, Color(0.8, 1.0, 0.85), 0.9, "¡CONTRA!")
		stats["counters"] = int(stats.get("counters", 0)) + 1
		Sfx.play("hammer", -4.0, 0.05, 1.3)
	_set_state("free")


# ---------------------------------------------------------------- esquiva

func _start_dodge() -> void:
	var iv: Vector2 = _input_vec()
	if iv.length() < 0.2:
		iv = Vector2(facing, 0)
	iv = iv.normalized()
	atk = {"dv": iv}
	shielding = false
	_set_state("dodge")
	invuln = 0.24
	dodge_cd = 0.42
	stats["dodges"] += 1
	Sfx.play("whoosh", -3.0, 0.08, 1.2)


func _dodge_step(delta: float) -> void:
	var dv: Vector2 = atk["dv"]
	vx = dv.x * 1050.0
	vz = dv.y * 720.0
	_physics(delta, 0.0, 0.0, false, false)
	vx = dv.x * 1050.0
	vz = dv.y * 720.0
	if st_t > 0.22:
		vx *= 0.35
		vz *= 0.35
		_set_state("free")


# ---------------------------------------------------------------- daño

## Golpe recibido. Devuelve true si hizo daño.
func hurt(info: Dictionary, force: bool = false) -> bool:
	if state == "dead":
		return false
	if not force:
		if invuln > 0.0 or state == "dodge":
			return false
		if shielding and not info.get("unblockable", false):
			block_t = _time
			stats["blocks"] += 1
			will = maxf(0.0, will - float(info.get("dmg", 5.0)) * 0.6)
			Sfx.play("block", -2.0)
			if level != null:
				level.burst("guard", wx + facing * 60.0, wz, alt + 110.0, Color(0.6, 1.0, 0.7), 1.0)
			return false
	var dmg: float = float(info.get("dmg", 5.0)) * Game.ai("damage")
	hp = maxf(0.0, hp - dmg)
	stats["dmg_taken"] += dmg
	invuln = 0.7
	shielding = false
	Sfx.play("hurt", -2.0)
	if level != null:
		level.shake(8.0)
		level.burst("spark", wx, wz, alt + 110.0, Color(1.0, 0.85, 0.4), 1.0)
		level.on_hal_hurt()
	var dir: int = int(info.get("dir", 0))
	if level != null and not guided:
		# no empujar a Hal contra el borde de la arena: rebota hacia dentro
		if (dir < 0 and wx - level.bounds.x < 120.0) or (dir > 0 and level.bounds.y - wx < 120.0):
			dir = -dir
	vx = dir * 380.0
	if hp <= 0.0:
		_set_state("dead")
		rig.set_pose(POSES["down"], 8.0)
		if level != null:
			level.on_hal_dead()
		return true
	if state != "fall":
		_set_state("hurt")
	return true


## Reinicio limpio de movimiento, orientación y animación (cambio de escena o
## fin de una prueba): sin vuelo guiado, ataque, escudo ni esquiva a medias, y
## con la pose fijada al momento (de pie en el suelo, flotando si está en el aire).
func reset_motion() -> void:
	guided = false
	_set_state("free")
	atk = {}
	combo = 0
	combo_t = 0.0
	buffer = ""
	buffer_t = 0.0
	shielding = false
	if shield_fx != null and is_instance_valid(shield_fx):
		shield_fx.queue_free()
	shield_fx = null
	vx = 0.0
	vz = 0.0
	valt = 0.0
	crucero = 0.0
	auto_x = INF
	rot_escena = 0.0
	_click.clear()
	_click_held.clear()
	rig.visible = true
	rig.root_rot = 0.0
	rig.set_pose(POSES["hover" if is_air() else "idle"], 10.0)
	rig.snap_pose()
	rig.facing = facing


func heal_full() -> void:
	hp = max_hp
	will = max_will
	invuln = 1.5
	_set_state("free")


# ---------------------------------------------------------------- guiado

## Vuelo guiado (circuito): avanza solo; el jugador controla altura y
## posición en pantalla, dispara y hace toneles para esquivar.
func _guided(delta: float) -> void:
	var iv: Vector2 = _input_vec()
	var up: float = 1.0 if Input.is_action_pressed("ascend") else 0.0
	var dn: float = 1.0 if Input.is_action_pressed("descend") else 0.0
	var vy: float = -iv.y + up - dn
	facing = 1
	var speed: float = float(level.guided_speed) if level != null else 900.0
	valt = move_toward(valt, clampf(vy, -1.0, 1.0) * 620.0, 3600.0 * delta)
	alt = clampf(alt + valt * delta, 60.0, 760.0)
	var rel: float = wx - guided_cam_x
	vx = move_toward(vx, iv.x * 520.0, 3000.0 * delta)
	rel = clampf(rel + vx * delta, -760.0, 520.0)
	guided_cam_x += speed * delta
	wx = guided_cam_x + rel
	wz = 130.0
	if state == "dodge":
		if st_t > 0.4:
			_set_state("free")
	elif state == "hurt":
		if st_t > 0.3:
			_set_state("free")
	elif state != "dead":
		if Input.is_action_just_pressed("dodge") and dodge_cd <= 0.0:
			_set_state("dodge")
			invuln = 0.42
			dodge_cd = 0.6
			stats["dodges"] += 1
			Sfx.play("whoosh", -2.0, 0.05, 1.3)
		elif in_jet:
			pass
		elif pressed_now("attack_light") and level.input_enabled():
			level.spawn_projectile(0, _disparo_en_vuelo(1.0), Vector3(2200.0 + speed, 0.0, 0.0), 8.0, {"radius": 13.0, "construct": 3})
			Sfx.play("shot", -5.0)
			stats["light"] += 1
		elif pressed_now("attack_heavy") and will >= 20.0 and level.input_enabled():
			will -= 20.0
			will_delay = 0.8
			level.spawn_projectile(0, _disparo_en_vuelo(1.3), Vector3(1700.0 + speed, 0.0, 0.0), 26.0, {"radius": 30.0, "kind": "blast", "explode_r": 220.0, "construct": 3})
			Sfx.play("blast", -3.0)
			stats["heavy"] += 1


# ---------------------------------------------------------------- animación

func _animate(delta: float) -> void:
	var rr: float = 0.0
	if guided:
		rr = 1.25 + clampf(-valt / 2400.0, -0.3, 0.3)
		if state == "dodge":
			rig.root_rot = 1.25 + st_t / 0.4 * TAU
			rig.set_pose(POSES["fly"], 14.0)
			return
		rig.set_pose(POSES["fly"], 10.0)
		rig.root_rot = lerpf(rig.root_rot, rr, clampf(delta * 8.0, 0, 1))
		return
	match state:
		"cutscene":
			rr = rot_escena
		"free":
			if is_air():
				var sp: float = absf(vx)
				if sp > 320.0:
					rig.set_pose(POSES["fly"], 10.0)
					rr = clampf(sp / 610.0, 0.0, 1.0) * 1.2
				else:
					var p: Dictionary = (POSES["hover"] as Dictionary).duplicate()
					p["l_knee"] = float(p["l_knee"]) + sin(_time * 3.0) * 0.12
					p["r_knee"] = float(p["r_knee"]) + sin(_time * 3.0 + 1.0) * 0.1
					rig.set_pose(p, 10.0)
					rr = clampf(vx * facing / 610.0, -0.3, 0.3) * 0.6
			else:
				var mv: float = Vector2(vx, vz).length()
				var fight: bool = _threat_near()
				if mv > 30.0:
					_walk_ph += delta * (6.0 + mv / 60.0)
					var s: float = sin(_walk_ph)
					var p2: Dictionary = (POSES["ready" if fight else "idle"] as Dictionary).duplicate()
					p2["l_hip"] = -s * 0.55
					p2["r_hip"] = s * 0.55
					p2["l_knee"] = 0.25 + maxf(0.0, s) * 0.9
					p2["r_knee"] = 0.25 + maxf(0.0, -s) * 0.9
					p2["lean"] = 0.12 if not fight else 0.16
					p2["drop"] = absf(cos(_walk_ph)) * -4.0
					if not fight:
						# los brazos acompañan el paso, en contra de la pierna de su lado
						p2["l_sh"] = 0.1 + s * 0.42
						p2["r_sh"] = 0.18 - s * 0.42
						p2["l_el"] = 0.35 + maxf(0.0, s) * 0.35
						p2["r_el"] = 0.4 + maxf(0.0, -s) * 0.35
					rig.set_pose(p2, 18.0)
				else:
					var p3: Dictionary = (POSES["ready" if fight else "idle"] as Dictionary).duplicate()
					p3["drop"] = float(p3["drop"]) + sin(_time * 2.4) * 1.5
					rig.set_pose(p3, 10.0)
		"hurt":
			rig.set_pose(POSES["hurt"], 20.0)
		"dodge":
			rig.set_pose(POSES["dodge"], 24.0)
			rr = 0.35
		"fall":
			rig.set_pose(POSES["hurt"], 10.0)
			rr = -0.4
		"attack":
			if is_air() and float(atk.get("dash", 0.0)) > 0.0:
				rr = 1.3
	rig.root_rot = lerpf(rig.root_rot, rr * facing, clampf(delta * 10.0, 0.0, 1.0))
