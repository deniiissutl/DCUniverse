class_name Aliado
extends Node
## Un Linterna que pelea al lado de Hal (nació con Katma Tui en el Capítulo 6). Mueve a un `Npc`
## y decide, en este orden, qué hace falta:
##   cobertura   fuego cruzado o muchos disparos sobre Hal: vuela a su lado y levanta una cúpula
##               que los cubre a los dos
##   flanco      un escudo cerrado frente a Hal: lo rodea y le abre la guardia por la espalda
##   atadura     un soldado a punto de atacar: lo encierra en una burbuja un momento
##   tiro        lo demás, empezando por los drones
## Entre una cosa y otra se coloca al otro lado del enemigo: nunca se queda parado junto a Hal.
##
## Abre huecos, pero no gana el combate: su daño nunca remata. No tiene vida ni se le puede perder;
## la escuadra enemiga sí puede clavarlo en su cúpula (`clava`) hasta que Hal lo libere.

const VERDE := Color(0.45, 1.0, 0.6)
const VEL := 760.0
const RESERVA := 0.12                # vida que siempre le deja al enemigo
const DESCANSO := {"cobertura": 11.0, "flanco": 6.5, "atadura": 5.5, "tiro": 2.1}
const DURA := {"cobertura": 2.4, "flanco": 1.3, "atadura": 1.8}

var level: ChapterBase
var npc: Actor
var escuadra: Escuadra = null
var nombre: String = "KATMA TUI"
var hace: String = ""                # "" · cobertura · flanco · atadura · clavada · fuera
var veces := {"cobertura": 0, "flanco": 0, "atadura": 0, "tiro": 0}
var _cd := {"cobertura": 2.0, "flanco": 1.5, "atadura": 3.0, "tiro": 0.8}
var _t: float = 0.0
var _gesto: float = 0.0
var _pulso: float = 0.0
var _vel := Vector3.ZERO             # (x, z, altura) px/s
var _obj: Enemy = null
var _lado: float = 1.0
var _cupula: ConstructFx = null
var _burbuja: Node2D = null


static func crea(level: ChapterBase, npc: Actor, nombre: String) -> Aliado:
	var a := Aliado.new()
	a.level = level
	a.npc = npc
	a.nombre = nombre
	npc.set("hover", true)
	level.world.add_child(a)
	level._decor.append(a)
	return a


func activo() -> bool:
	return hace not in ["clavada", "fuera"] and is_instance_valid(npc)


func _process(delta: float) -> void:
	if hace == "fuera" or not is_instance_valid(npc):
		return
	var h: Hal = level.hal
	if level.cine.active or h.state == "dead":
		if hace != "":
			_deja()
		_frena(delta)
		return
	_t += delta
	_gesto = maxf(0.0, _gesto - delta)
	for k: String in _cd:
		_cd[k] = maxf(0.0, float(_cd[k]) - delta)
	if _cupula != null and is_instance_valid(_cupula):
		_para_disparos()
	match hace:
		"":
			_pulso -= delta
			if _pulso <= 0.0:
				_pulso = 0.15
				_decide(h)
			_va(delta, _puesto(h))
		"cobertura":
			# la esfera de vuelo es más pequeña que la cúpula: se arrima para que quepan los dos
			var junto: float = 48.0 if Hal.escudo_esfera(npc.alt) else 70.0
			_va(delta, Vector3(h.wx - _lado * junto, clampf(h.wz - 24.0, 0.0, Actor.DEPTH), h.alt + 4.0), 2.2)
			npc.set("facing", 1 if _lado > 0.0 else -1)
			if _t > DURA["cobertura"]:
				_deja()
		"flanco":
			_flanquea(delta, h)
		"atadura":
			_ata(delta)
		"clavada":
			_frena(delta)


# ---------------------------------------------------------------- decisión

func _decide(h: Hal) -> void:
	if _cd["cobertura"] <= 0.0 and _hal_en_apuros(h):
		_empieza("cobertura")
		_lado = 1.0 if h.facing > 0 else -1.0
		_levanta_cupula()
		level.say_once("aliado_cobertura", nombre, "¡A mi lado!", 1.4)
		return
	if _cd["flanco"] <= 0.0:
		# al muro de escudos le deja un rato: que se vea y que Hal pueda romperlo antes
		var pronto: bool = escuadra != null and is_instance_valid(escuadra) and escuadra.maniobra == "paves" and escuadra._t < 2.6
		_obj = _elige(func(e: Enemy) -> bool:
			return not pronto and e.role == "heavy" and e.guard_up and e.guard_broken_t <= 0.0 and e.state in ["approach", "guard", "idle"] and absf(e.wx - h.wx) < 620.0)
		if _obj != null:
			_empieza("flanco")
			_lado = 1.0 if _obj.wx > h.wx else -1.0
			level.say_once("aliado_flanco", nombre, "Yo le abro la guardia. Tú, pégale.", 2.2)
			return
	if _cd["atadura"] <= 0.0:
		_obj = _elige(func(e: Enemy) -> bool: return e.role == "infantry" and not e.flying and e.state == "windup")
		if _obj != null:
			_empieza("atadura")
			_encierra()
			return
	if _cd["tiro"] <= 0.0 and _gesto <= 0.0:
		_obj = _elige(func(e: Enemy) -> bool: return e.flying)
		if _obj == null:
			# sin cortar maniobras a tiros: eso es cosa de Hal
			_obj = _elige(func(e: Enemy) -> bool: return not (e is SoldadoKorugar and e.orden != ""))
		if _obj != null:
			_dispara()


func _hal_en_apuros(h: Hal) -> bool:
	if h.shielding or h.alt > 330.0:
		return false
	if escuadra != null and is_instance_valid(escuadra) and escuadra.amenaza():
		return true
	var n: int = 0
	for p: Variant in level.projectiles:
		if is_instance_valid(p) and p.team == 1 and absf(p.wx - h.wx) < 520.0 and signf(p.vel.x) == signf(h.wx - p.wx):
			n += 1
	return n >= (2 if h.hp < h.max_hp * 0.35 else 4)


## El más cercano a Hal que cumpla `vale`: Katma trabaja donde está la pelea.
func _elige(vale: Callable) -> Enemy:
	var mejor: Enemy = null
	var bd: float = 1300.0
	for e: Variant in level.enemies:
		if is_instance_valid(e) and not e.dead and not e.surrendered and vale.call(e):
			var d: float = absf(e.wx - level.hal.wx)
			if d < bd:
				bd = d
				mejor = e
	return mejor


## Sin nada urgente: al otro lado del enemigo, para que tenga que elegir a quién mira.
func _puesto(h: Hal) -> Vector3:
	var e: Enemy = _elige(func(_e: Enemy) -> bool: return true)
	if e == null:
		return Vector3(h.wx - h.facing * 210.0, clampf(h.wz - 50.0, 0.0, Actor.DEPTH), 70.0)
	var s: float = 1.0 if e.wx > h.wx else -1.0
	var x: float = e.wx + s * 300.0
	if x < level.bounds.x + 120.0 or x > level.bounds.y - 120.0:
		x = h.wx - s * 260.0
	return Vector3(x, clampf(e.wz - 40.0, 10.0, Actor.DEPTH - 10.0), 110.0 if not e.flying else 220.0)


func _empieza(que: String) -> void:
	hace = que
	_t = 0.0
	veces[que] += 1
	_cd[que] = DESCANSO[que]


func _deja() -> void:
	if _cupula != null and is_instance_valid(_cupula):
		_cupula.life = _cupula.t + 0.15
	_cupula = null
	if _burbuja != null:
		level.release_hold(npc)
		_burbuja = null
	_obj = null
	hace = ""
	_cd["tiro"] = maxf(_cd["tiro"], 0.6)


# ---------------------------------------------------------------- acciones

func _levanta_cupula() -> void:
	_cupula = ConstructFx.new()
	_cupula.kind = "shield"
	_cupula.life = 999.0
	_cupula.follow = npc
	_cupula.wx = npc.wx
	_cupula.wz = npc.wz
	_cupula.alt = npc.alt
	level.world.add_child(_cupula)
	level._decor.append(_cupula)
	Sfx.play("shield", -6.0, 0.0, 1.1)


func _zona() -> Array:
	return Hal.zona_escudo(npc, 90.0)


## ¿La cúpula cubre ahora a `a`?
func cubre_a(a: Actor) -> bool:
	return _cupula != null and is_instance_valid(_cupula) and Actor.overlap(_zona(), a.box())


func _para_disparos() -> void:
	var z: Array = _zona()
	for p: Variant in level.projectiles:
		if is_instance_valid(p) and p.team == 1 and not p.is_queued_for_deletion() and Actor.overlap(z, p.my_box()):
			level.burst("guard", p.wx, p.wz, p.alt, VERDE, 0.7)
			Sfx.play("block", -9.0, 0.1, 1.2)
			p.queue_free()


func _flanquea(delta: float, _h: Hal) -> void:
	if not is_instance_valid(_obj) or _obj.dead or _obj.surrendered or _t > DURA["flanco"] + 1.0:
		_deja()
		return
	var a := Vector3(_obj.wx + _lado * 130.0, _obj.wz, 60.0)
	_va(delta, a, 1.7)
	if absf(npc.wx - a.x) > 60.0 or _gesto > 0.0:
		return
	npc.set("facing", int(-_lado))
	_pose("slam", 0.45)
	_obj.guard_broken_t = 2.6
	_golpea(_obj, 6.0, int(-_lado), 0.7)
	level.burst("guard", _obj.wx + _lado * 30.0, _obj.wz, 130.0, VERDE, 1.4)
	level.burst("text", _obj.wx, _obj.wz, 270.0, Color(0.75, 1.0, 0.82), 0.9, "¡GUARDIA ROTA!")
	Sfx.play("hammer", -6.0, 0.05, 1.2)
	_deja()


func _encierra() -> void:
	npc.set("facing", 1 if _obj.wx > npc.wx else -1)
	_burbuja = level.hold_construct(npc as Node2D, "bubble", level.wpos(_obj.wx, _obj.wz, _obj.alt + 95.0), 125.0, _obj.wz)
	_golpea(_obj, 3.0, int(npc.get("facing")), DURA["atadura"])
	Sfx.play("construct", -6.0, 0.0, 1.2)


func _ata(delta: float) -> void:
	_frena(delta)
	if not is_instance_valid(_obj) or _obj.dead or _obj.surrendered or _t > DURA["atadura"] or not is_instance_valid(_burbuja):
		_deja()
		return
	_burbuja.set("target", level.wpos(_obj.wx, _obj.wz, _obj.alt + 95.0))


func _dispara() -> void:
	veces["tiro"] += 1
	_cd["tiro"] = DESCANSO["tiro"]
	npc.set("facing", 1 if _obj.wx > npc.wx else -1)
	_pose("cast", 0.5)
	var c: Array = _obj.box()
	level.beam(Vector3(npc.wx + float(npc.get("facing")) * 44.0, npc.wz, npc.alt + 140.0), Vector3(_obj.wx, _obj.wz, (float(c[4]) + float(c[5])) * 0.5), VERDE)
	_golpea(_obj, 8.0, int(npc.get("facing")), 0.3)


## Golpe que abre hueco sin rematar.
func _golpea(e: Enemy, dmg: float, dir: int, aturde: float) -> void:
	e.take_hit({"dmg": clampf(e.hp - e.max_hp * RESERVA, 0.0, dmg), "dir": dir, "knock": 20.0, "stun": aturde, "heavy": false, "aliado": true})


## La escuadra lo clava en el sitio (o deja de hacerlo).
func clava(si: bool) -> void:
	if hace == "fuera" or not is_instance_valid(npc) or si == (hace == "clavada"):
		return
	_deja()
	if si:
		hace = "clavada"
		_t = 0.0
		_levanta_cupula()
		_pose("block", 0.0)
		level.say_once("aliado_clavado", nombre, "¡No puedo moverme! ¡El de la línea roja!", 2.4)


## Deja el combate (el nivel se lo lleva).
func retira() -> void:
	_deja()
	hace = "fuera"


# ---------------------------------------------------------------- movimiento

func _va(delta: float, a: Vector3, prisa: float = 1.0) -> void:
	var falta := a - Vector3(npc.wx, npc.wz, npc.alt)
	var quiere: Vector3 = (falta * 4.0 * prisa).limit_length(VEL * prisa)
	_mueve(delta, quiere)
	if absf(falta.x) < 60.0 and hace == "" and _gesto <= 0.0:
		npc.set("facing", 1 if level.hal.wx > npc.wx else -1)


func _frena(delta: float) -> void:
	_mueve(delta, Vector3.ZERO)


func _mueve(delta: float, quiere: Vector3) -> void:
	_vel = _vel.move_toward(quiere, 3800.0 * delta)
	npc.wx = clampf(npc.wx + _vel.x * delta, level.bounds.x + 60.0, level.bounds.y - 60.0)
	npc.wz = clampf(npc.wz + _vel.y * delta, 0.0, Actor.DEPTH)
	npc.alt = maxf(0.0, npc.alt + _vel.z * delta)
	var rig: RigBase = npc.get("rig")
	var rapido: bool = absf(_vel.x) > 330.0
	if rapido and _gesto <= 0.0:
		npc.set("facing", 1 if _vel.x > 0.0 else -1)
	rig.root_rot = lerpf(rig.root_rot, 1.15 * float(npc.get("facing")) if rapido and _gesto <= 0.0 else 0.0, clampf(delta * 9.0, 0.0, 1.0))
	if _gesto <= 0.0 and not npc.has_meta("holding"):
		rig.set_pose(Hal.POSES["fly" if rapido else "block" if hace in ["cobertura", "clavada"] else "hover"], 11.0)


func _pose(p: String, dur: float) -> void:
	_gesto = dur
	(npc.get("rig") as RigBase).set_pose(Hal.POSES[p], 22.0)
