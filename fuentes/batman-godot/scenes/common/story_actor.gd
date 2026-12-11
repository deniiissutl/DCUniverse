class_name StoryActor
extends Node2D
## Actor de guion sin IA (Thomas y Martha Wayne, Joe Chill, Henri Ducard,
## Alfred Pennyworth…): camina, adopta poses con nombre, cae y sigue al jugador.
## Se dibuja con HumanRig y sus pasos se pueden esperar con await desde las
## cinemáticas.
##
## Locomoción: velocidad suavizada (acelera y frena, nunca salta de golpe),
## zona muerta con histéresis al seguir (no alterna andar/parar cada fotograma),
## orientación según la marcha (no se gira hacia el jugador al detenerse) y
## cadencia de piernas calculada con la zancada real del rig (sin patinar).

signal arrived

const ACCEL := 520.0
## Al seguir: arranca si se aleja más de FOLLOW_START y se detiene por debajo de FOLLOW_STOP.
const FOLLOW_START := 34.0
const FOLLOW_STOP := 6.0
## Apertura de cadera del ciclo de paso (HumanRig.walk_pose).
const HIP_SWING := 0.45

var look: String = "thomas"
var rig: HumanRig
var facing: int = 1
var pose_name: String = "idle"
var follow_target: Node2D = null
var follow_offset: float = -70.0
var follow_speed: float = 150.0
## true: la posición relativa se refleja cuando el objetivo se da la vuelta.
## false: posición fija en el mundo (por delante / por detrás en la marcha).
var follow_mirror: bool = true

var _goal_x: float = 0.0
var _walking: bool = false
var _speed: float = 120.0
var _vel: float = 0.0
var _following_move: bool = false
var _phase: float = 0.0
var _amp: float = 0.0
var _t: float = 0.0
var _stride: float = 80.0
## Velocidad horizontal real (incluye tweens externos de posición).
var _last_x: float = NAN
var _measured_v: float = 0.0


func _ready() -> void:
	rig = HumanRig.new()
	rig.look_id = look
	rig.setup(0, 0)
	add_child(rig)
	_goal_x = global_position.x
	z_index = 2
	_stride = 2.0 * (rig.thigh + rig.shin) * sin(HIP_SWING) * rig.size_mul


func set_pose(p: String) -> void:
	pose_name = p


func face(dir: int) -> void:
	facing = 1 if dir >= 0 else -1


func look_at_x(x: float) -> void:
	face(1 if x > global_position.x else -1)


## Cambia el vestuario/aspecto del actor en caliente.
func set_look(id: String) -> void:
	look = id
	rig.apply_look(id)
	_stride = 2.0 * (rig.thigh + rig.shin) * sin(HIP_SWING) * rig.size_mul


func walk_to(x: float, speed: float = 120.0) -> void:
	follow_target = null
	_goal_x = x
	_speed = speed
	_walking = absf(x - global_position.x) > 2.0
	if _walking:
		pose_name = "walk"
		await arrived


## Coloca al actor al instante (p. ej. al saltar una cinemática) y cancela su marcha.
func teleport(x: float) -> void:
	global_position.x = x
	_goal_x = x
	_vel = 0.0
	_amp = 0.0
	if _walking:
		_walking = false
		if pose_name == "walk":
			pose_name = "idle"
		arrived.emit()


func fall(away_from_x: float) -> void:
	_walking = false
	_vel = 0.0
	follow_target = null
	face(1 if away_from_x > global_position.x else -1)
	pose_name = "fallen"


func _process(delta: float) -> void:
	_t += delta
	if follow_target != null and is_instance_valid(follow_target):
		_process_follow(delta)
	elif _walking:
		_process_walk(delta)
	else:
		_vel = move_toward(_vel, 0.0, ACCEL * 1.6 * delta)
		global_position.x += _vel * delta
	_animate(delta)


func _process_follow(delta: float) -> void:
	var dir_mul: float = 1.0
	if follow_mirror:
		var f: Variant = follow_target.get("facing")
		dir_mul = float(f) if f != null else 1.0
	var fx: float = follow_target.global_position.x + follow_offset * dir_mul
	var dx: float = fx - global_position.x
	var target_v: float = 0.0
	# histéresis: no arranca por un desfase mínimo ni se detiene a medio paso
	if absf(dx) > FOLLOW_START or (_following_move and absf(dx) > FOLLOW_STOP):
		_following_move = true
		var tv: Variant = follow_target.get("velocity")
		var lead_v: float = (tv as Vector2).x if tv is Vector2 else 0.0
		# acompaña el ritmo del objetivo y corrige el desfase con suavidad
		target_v = clampf(lead_v + dx * 2.2, -maxf(follow_speed * 2.0, 260.0), maxf(follow_speed * 2.0, 260.0))
	else:
		_following_move = false
	_vel = move_toward(_vel, target_v, ACCEL * delta)
	global_position.x += _vel * delta
	if absf(_vel) > 12.0:
		face(1 if _vel > 0.0 else -1)


func _process_walk(delta: float) -> void:
	var d: float = _goal_x - global_position.x
	# frena con suavidad al llegar: v² = 2·a·d
	var brake_v: float = sqrt(2.0 * ACCEL * absf(d))
	var target_v: float = signf(d) * minf(_speed, brake_v)
	_vel = move_toward(_vel, target_v, ACCEL * delta)
	var step: float = _vel * delta
	if absf(d) <= maxf(absf(step), 1.0) or (signf(step) != 0.0 and signf(step) != signf(d) and absf(d) < 4.0):
		global_position.x = _goal_x
		_vel = 0.0
		_walking = false
		pose_name = "idle"
		arrived.emit()
		return
	global_position.x += step
	if absf(_vel) > 4.0:
		face(1 if _vel > 0.0 else -1)


func _animate(delta: float) -> void:
	# velocidad medida por desplazamiento real: si una cinemática mueve al actor
	# con un tween (sin walk_to), también camina en lugar de deslizarse
	if is_nan(_last_x) or delta <= 0.0:
		_last_x = global_position.x
	var mv: float = (global_position.x - _last_x) / maxf(delta, 0.0001)
	_last_x = global_position.x
	_measured_v = lerpf(_measured_v, mv, clampf(delta * 12.0, 0.0, 1.0))
	var speed: float = maxf(absf(_vel), absf(_measured_v))
	if speed < 5.0:
		speed = 0.0
	var lying: bool = HumanRig.is_lying(pose_name) or pose_name in ["fallen", "run", "kneel", "kneel_reach", "sit", "sit_pain", "meditate", "pinned", "cower", "bow"]
	# la amplitud del paso crece con la velocidad: arranques y frenadas sin tirones
	_amp = move_toward(_amp, clampf(speed / 90.0, 0.0, 1.0), delta * 4.0)
	# media zancada por cada medio ciclo: los pies no patinan sobre el asfalto
	_phase += delta * speed * PI / maxf(_stride, 1.0)
	rig.facing = facing
	if _amp > 0.02 and not lying:
		# cualquier pose de pie (idle, upright, brazos cruzados…) se mezcla con el
		# ciclo de paso mientras se desplaza: piernas, balanceo de brazos y rebote
		var base_name: String = pose_name if pose_name != "walk" else "idle"
		var idle: Dictionary = HumanRig.named_pose(base_name, _t)
		var walk: Dictionary = HumanRig.walk_pose(_phase, 1.0)
		var blended := {}
		for k in walk.keys():
			blended[k] = lerpf(float(idle.get(k, 0.0)), float(walk[k]), _amp)
		rig.set_pose(blended, 18.0)
		# ligero rebote vertical en cada paso
		rig.root_offset.y = -absf(sin(_phase)) * 3.0 * _amp * rig.size_mul
		if absf(_measured_v) > 12.0 and absf(_vel) < 4.0 and follow_target == null:
			face(1 if _measured_v > 0.0 else -1)
	elif pose_name == "run":
		rig.set_pose(HumanRig.named_pose("run_away", _t), 20.0)
	else:
		rig.set_pose(HumanRig.named_pose(pose_name, _t), 7.0 if pose_name == "fallen" else 10.0)
	if HumanRig.is_lying(pose_name):
		# cae de espaldas, alejándose de quien está mirando
		rig.root_rot = lerpf(rig.root_rot, -PI * 0.5 * facing, minf(1.0, delta * 4.0))
		rig.root_offset = rig.root_offset.lerp(Vector2(0, 58.0 * rig.size_mul), minf(1.0, delta * 4.0))
	else:
		rig.root_rot = lerpf(rig.root_rot, 0.0, minf(1.0, delta * 8.0))
		rig.root_offset = rig.root_offset.lerp(Vector2.ZERO, minf(1.0, delta * 8.0))
