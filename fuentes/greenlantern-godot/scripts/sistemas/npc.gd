class_name Supervision
extends RefCounted
## Sistema de INTERACCIÓN CON NPC: supervisión en vuelo (Prioridad 1).
## Un Linterna (mentor, compañero) despega y acompaña a Hal desde el aire: le
## sigue a un lado y por encima, siempre mirándole, se inclina hacia donde va
## y comenta lo que hace (`remark`, una vez por clave, señalándole).
## Sirve para entrenamientos, escoltas y misiones conjuntas.

## Brazos cruzados ante el pecho, piernas recogidas: pose de vigilancia.
const POSE := {"lean": -0.04, "head": 0.08, "l_sh": 0.35, "l_el": 2.0, "r_sh": 0.45, "r_el": 1.9,
	"l_hip": -0.18, "l_knee": 0.55, "r_hip": 0.08, "r_knee": 0.38, "drop": 0.0}


static func vigilar(level: Node, n: Node2D, dist: float = 320.0, height: float = 300.0) -> Vigia:
	var v := Vigia.new()
	v.level = level
	v.npc = n
	v.dist = dist
	v.height = height
	level.add_child(v)
	n.set("hover", true)
	(n.get("rig") as RigBase).set_pose(POSE, 6.0)
	var tw := n.create_tween()
	tw.tween_property(n, "alt", height, 1.0).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	Sfx.play("whoosh", -8.0, 0.05, 0.8)
	return v


class Vigia extends Node:
	var level: Node
	var npc: Node2D
	var dist: float = 320.0
	var height: float = 300.0
	var _t: float = 0.0

	func active() -> bool:
		return is_instance_valid(npc)

	func _process(delta: float) -> void:
		_t += delta
		if not is_instance_valid(npc):
			queue_free()
			return
		if level.cine.active or npc.has_meta("holding"):
			return
		var hal: Actor = level.hal
		var n: Node2D = npc
		# a un lado de Hal (el que tenga más cerca); si se queda muy atrás,
		# se coloca por detrás de su mirada
		var side: float = -1.0 if float(n.get("wx")) < hal.wx else 1.0
		if absf(float(n.get("wx")) - hal.wx) > dist * 2.4:
			side = -float(hal.get("facing"))
		var b: Vector2 = level.bounds
		var tx: float = clampf(hal.wx + side * dist, b.x + 120.0, b.y - 120.0)
		var ta: float = maxf(height, hal.alt + 160.0) + sin(_t * 1.3) * 26.0
		n.set("wx", lerpf(float(n.get("wx")), tx, clampf(delta * 1.1, 0.0, 1.0)))
		n.set("alt", lerpf(float(n.get("alt")), minf(ta, 760.0), clampf(delta * 1.4, 0.0, 1.0)))
		n.set("wz", move_toward(float(n.get("wz")), clampf(hal.wz - 70.0, 0.0, 260.0), 80.0 * delta))
		n.set("facing", 1 if hal.wx > float(n.get("wx")) else -1)
		var r: RigBase = n.get("rig")
		r.root_rot = lerpf(r.root_rot, clampf((tx - float(n.get("wx"))) * 0.0006, -0.18, 0.18), clampf(delta * 4.0, 0.0, 1.0))

	## Comentario (una vez por `key`): señala a Hal mientras habla.
	func remark(key: String, who: String, text: String) -> void:
		if not is_instance_valid(npc) or level._lines_said.has(key):
			return
		level.say_once(key, who, text, 2.8)
		npc.set("facing", 1 if level.hal.wx > float(npc.get("wx")) else -1)
		level.npc_act(npc, "point", 1.6)
		# el tween vive en el propio personaje: si se libera, no queda nada colgando
		var nd: Node2D = npc
		nd.create_tween().tween_interval(1.7).finished.connect(func() -> void:
			if bool(nd.get("hover")) and not nd.has_meta("holding"):
				(nd.get("rig") as RigBase).set_pose(POSE, 5.0))

	## Deja de vigilar y aterriza donde esté.
	func land() -> void:
		if is_instance_valid(npc):
			npc.set("hover", false)
			var r: RigBase = npc.get("rig")
			r.root_rot = 0.0
			r.set_pose(Hal.POSES["idle"], 6.0)
			npc.create_tween().tween_property(npc, "alt", 0.0, 0.8).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
		queue_free()
