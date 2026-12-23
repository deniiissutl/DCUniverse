class_name GeneralBoss
extends Actor
## General Orvak, jefe del Capítulo 7. No obedece a Sinestro por miedo: cree en el régimen y lo
## defiende. Se le vence sin matarlo. Bucle completo y valores en docs/JEFE_GENERAL.md.
##
## No pelea como Dren. Dren es un duelo de guardia; Orvak es el dueño del suelo:
##   1  Control del terreno       manda desde la tribuna, fuera de alcance. Tres balizas niegan
##                                el patio por sectores; baliza rota, sector libre para siempre
##   2  Intervención directa      baja con armadura pesada: mazazo, cañón y embestida. Después
##                                de cada ataque la armadura purga calor (`expuesto`)
##   3  Desestabilización         tres sistemas lo sostienen: blindaje, mando (drones) y cerco
##                                (sectores). Cada uno que cae le quita eso y lo deja aturdido
## Ataques en el orden de `CICLO`, sin azar.

signal fase_nueva(n: int)
signal ventana
signal pide_tropa(que: String)       # "infanteria" · "drones"
signal sistema_caido(kind: String)
signal rendido_ya

const FASE_2 := 0.70
const FASE_3 := 0.36
## Suelo de resistencia por sistema en pie (fase 3): sin tirarlos todos no se le vence.
const SOSTEN := 0.1
const CICLO := {
	2: ["mazazo", "canon", "embestida", "canon"],
	3: ["mazazo", "embestida", "canon"],
}
const AVISO := {"mazazo": 0.6, "canon": 0.8, "embestida": 0.55}
const VENTANA := {2: 1.6, 3: 1.4}
const EXTRA := 1.5                   # daño mientras purga o está aturdido
const COSTRA := 0.35                 # daño que deja pasar la armadura el resto del tiempo
const ATURDE := 3.2
## Sector negado: aviso, tiempo encendido, pausa. Por encima de TECHO se pasa volando.
const SECTOR_AVISO := 1.25
const SECTOR_DURA := 1.7
const SECTOR_PAUSA := 1.5
const TECHO := 430.0
const TROPA_CADA := 11.0
const OLEADAS := 3                   # llamadas de tropa en la fase 1
const ROJO := Color(1.0, 0.42, 0.36)
const POSES := Enemy.POSES

var rig: GuardiaSinestro.Rig
var hp: float = 420.0
var max_hp: float = 420.0
var dead: bool = false               # solo para el HUD y la cámara: rendido
var surrendered: bool = false
var token: bool = false
var state: String = "intro"          # intro · tribuna · baja · acecho · aviso · ataque · expuesto · aturdido · rendido
var fase: int = 1
var facing: int = -1
var stun: float = 0.0
var patio := Vector2(150.0, 2250.0)  # terreno que se reparte en sectores
var sistemas: Array[Sistema] = []
var cerco: Cerco = null
var atk: String = ""
var _st_t: float = 0.0
var _aviso: float = 0.6
var _cd: float = 1.2
var _vx: float = 0.0
var _hecho: bool = false
var _paso_ciclo: int = 0
var _oleadas: int = 0
var _tropa_t: float = 4.0
var _altura: float = 100.0           # a la que ha apuntado el cañón
var _flash: float = 0.0
var _paso: float = 0.0
var _t: float = 0.0


func _ready() -> void:
	shadow_r = 56.0
	max_hp = 420.0 * Game.ai("hp")
	hp = max_hp
	rig = GuardiaSinestro.Rig.new()
	rig.mando = true
	rig.general = true
	rig.heavy = true
	rig.size_mul = 1.5
	add_child(rig)
	rig.set_pose(POSES["idle"], 100.0)
	rig.snap_pose()
	sync_pos()


## Pone el cerco y las tres balizas. Lo llama el nivel con el jefe ya en el mundo.
func despliega() -> void:
	cerco = Cerco.new()
	cerco.level = level
	cerco.jefe = self
	level.world.add_child(cerco)
	level._decor.append(cerco)
	for i in 3:
		_sistema("cerco", sector_x(i), 60.0, i)


## Centro del sector `i` (0..2).
func sector_x(i: int) -> float:
	return lerpf(patio.x, patio.y, (i + 0.5) / 3.0)


func sector_de(x: float) -> int:
	return clampi(int((x - patio.x) / (patio.y - patio.x) * 3.0), 0, 2)


func _sistema(kind: String, x: float, z: float, i: int) -> void:
	var s := Sistema.new()
	s.level = level
	s.jefe = self
	s.kind = kind
	s.idx = i
	s.wx = x
	s.wz = z
	level.world.add_child(s)
	level._decor.append(s)
	level.targets.append(s)
	sistemas.append(s)


func empieza() -> void:
	_pon("tribuna")


func box() -> Array:
	return [wx - 42.0, wx + 42.0, wz, 40.0, alt, alt + 250.0]


## En la tribuna no se le puede tocar: se le vence quitándole el patio.
func is_target() -> bool:
	return state in ["acecho", "aviso", "ataque", "expuesto", "aturdido"]


func en_ventana() -> bool:
	return state in ["expuesto", "aturdido"]


func vivo(kind: String) -> bool:
	for s: Sistema in sistemas:
		if s.kind == kind and not s.roto:
			return true
	return false


func en_pie() -> int:
	var n: int = 0
	for s: Sistema in sistemas:
		if not s.roto:
			n += 1
	return n


## ¿Puede negar el sector `i`? En la fase 3 el cerco es un solo sistema para todo el patio.
func niega(i: int) -> bool:
	if fase == 2 or state in ["intro", "baja", "aturdido", "rendido"]:
		return false
	if fase == 3:
		return vivo("cerco")
	for s: Sistema in sistemas:
		if s.idx == i and not s.roto:
			return true
	return false


func _pon(s: String) -> void:
	state = s
	_st_t = 0.0


func en_pausa() -> bool:
	return level.cine.active or level.hal.state == "dead" or level._blacking


func _process(delta: float) -> void:
	_t += delta
	_flash = maxf(0.0, _flash - delta * 5.0)
	rig.flash = _flash
	rig.facing = facing
	if state == "rendido":
		# de rodillas, pero con la cabeza alta: no suplica
		rig.set_pose({"lean": 0.1, "head": -0.05, "l_sh": 0.15, "l_el": 0.3, "r_sh": 0.3, "r_el": 0.5, "l_hip": 1.35, "l_knee": 1.5, "r_hip": -0.2, "r_knee": 1.7, "drop": 0.0}, 6.0)
	elif state == "intro" or (en_pausa() and state != "baja"):
		rig.set_pose(POSES["idle"], 6.0)
		_vx = 0.0
	elif state != "baja":
		_st_t += delta
		stun = maxf(0.0, stun - delta)
		_piensa(delta, level.hal)
		if state != "tribuna":
			wx = clampf(wx + _vx * delta, level.bounds.x + 80.0, level.bounds.y - 80.0)
	rig.guard = 0.0
	rig.calor = move_toward(rig.calor, 1.0 if en_ventana() else 0.0, delta * 4.0)
	sync_pos()


func _piensa(delta: float, hal: Hal) -> void:
	match state:
		"tribuna":
			facing = 1 if hal.wx > wx else -1
			# señala el sector que cierra
			rig.set_pose(POSES["aim"] if cerco.estado != "" else POSES["idle"], 8.0)
			_tropa_t -= delta
			if _tropa_t <= 0.0 and _oleadas < OLEADAS and level.enemies_alive() == 0:
				_tropa_t = TROPA_CADA
				_oleadas += 1
				pide_tropa.emit("infanteria")
		"acecho":
			_acecha(delta, hal)
		"aviso":
			_vx = move_toward(_vx, 0.0, 3000.0 * delta)
			if atk != "canon" or not _fijo():
				facing = 1 if hal.wx > wx else -1
				_altura = hal.alt + 100.0
			rig.set_pose(POSES[{"mazazo": "raise", "canon": "aim", "embestida": "charge"}[atk]], 14.0)
			if _st_t >= _aviso:
				_pon("ataque")
				_hecho = false
		"ataque":
			_ataca(hal)
		"expuesto":
			_vx = move_toward(_vx, 0.0, 2600.0 * delta)
			rig.set_pose(POSES["hurt"] if _st_t < 0.2 else POSES["guard"], 10.0)
			if _st_t > float(VENTANA[fase]):
				_pon("acecho")
		"aturdido":
			_vx = move_toward(_vx, 0.0, 2600.0 * delta)
			rig.set_pose(POSES["collapse"], 6.0)
			if stun <= 0.0:
				_pon("acecho")
	if fase == 3 and state != "aturdido" and vivo("mando"):
		_tropa_t -= delta
		if _tropa_t <= 0.0 and level.enemies_alive() == 0:
			_tropa_t = TROPA_CADA
			pide_tropa.emit("drones")


## El cañón deja de seguir a Hal un momento antes de disparar.
func _fijo() -> bool:
	return _st_t >= _aviso * 0.55


func _acecha(delta: float, hal: Hal) -> void:
	facing = 1 if hal.wx > wx else -1
	_vx = move_toward(_vx, clampf((hal.wx - facing * 380.0 - wx) * 3.0, -210.0, 210.0), 1300.0 * delta)
	wz = move_toward(wz, hal.wz, 110.0 * delta)
	if absf(_vx) > 40.0:
		_paso += delta * 6.5 * signf(_vx) * facing
		var s: float = sin(_paso)
		var p: Dictionary = (POSES["guard"] as Dictionary).duplicate()
		p["l_hip"] = -s * 0.42
		p["r_hip"] = s * 0.42
		p["l_knee"] = 0.22 + maxf(0.0, s) * 0.65
		p["r_knee"] = 0.22 + maxf(0.0, -s) * 0.65
		rig.set_pose(p, 14.0)
	else:
		rig.set_pose(POSES["guard"], 10.0)
	_cd -= delta
	if _cd > 0.0:
		return
	var que: String = CICLO[fase][_paso_ciclo % CICLO[fase].size()]
	_paso_ciclo += 1
	# con Hal en alto, ni el mazo ni la embestida llegan: le apunta
	atk = "canon" if hal.alt > 260.0 else que
	_aviso = float(AVISO[atk]) * (0.6 + Game.ai("reaction"))
	_altura = hal.alt + 100.0
	_pon("aviso")
	level.telegraph(self, _aviso)


func _ataca(hal: Hal) -> void:
	match atk:
		"mazazo":
			# golpe al suelo: la onda corre por el patio en las dos direcciones. Se salta
			rig.set_pose(POSES["smash"], 20.0)
			if not _hecho:
				_hecho = true
				level.enemy_attack_box([wx - 200.0, wx + 200.0, wz, 90.0, 0.0, 230.0], self, {"dmg": 16.0, "dir": facing, "x": wx})
				for d: int in [-1, 1]:
					_onda(d)
				level.shake(9.0)
				Sfx.play("hammer", -4.0, 0.0, 0.6)
			if _st_t > 0.55:
				_purga()
		"canon":
			# la línea avisó de la altura: basta con no estar en ella
			rig.set_pose(POSES["aim"], 14.0)
			if not _hecho:
				_hecho = true
				var x1: float = wx + facing * 1700.0
				level.enemy_attack_box([minf(wx, x1), maxf(wx, x1), wz, 70.0, _altura - 42.0, _altura + 42.0], self, {"dmg": 17.0, "dir": facing, "x": wx})
				level.beam(Vector3(wx + facing * 90.0, wz, _altura), Vector3(x1, wz, _altura), ROJO)
				level.shake(6.0)
				Sfx.play("blast", -3.0, 0.0, 0.8)
			if _st_t > 0.5:
				_purga()
		"embestida":
			rig.set_pose(POSES["charge"], 18.0)
			_vx = facing * 860.0
			if not _hecho and Actor.overlap([wx - 70.0, wx + 70.0, wz, 56.0, 0.0, 220.0], hal.box()):
				_hecho = true
				level.enemy_hits_hal(self, {"dmg": 16.0, "dir": facing, "x": wx})
			if _st_t > 0.62:
				_purga()


func _onda(dir: int) -> void:
	var o := Onda.new()
	o.level = level
	o.jefe = self
	o.dir = dir
	o.wx = wx + dir * 120.0
	o.wz = wz
	level.world.add_child(o)
	level._decor.append(o)


## La armadura se abre para soltar calor: es el hueco.
func _purga() -> void:
	_cd = Game.ai("cooldown") * 0.55
	_pon("expuesto")
	ventana.emit()


func take_hit(info: Dictionary) -> bool:
	# un disparo en vuelo no gana el duelo después de que Hal haya caído
	if not is_target() or level.hal.state == "dead":
		return false
	var dir: int = int(info.get("dir", 1))
	if bool(info.get("radial", false)):
		dir = 1 if wx > float(info.get("x", wx)) else -1
	if fase == 3 and state != "aturdido" and vivo("blindaje"):
		_rebota(dir, 1.3)
		level.say_once("orvak_blindado", "ANILLO", "Tres sistemas lo sostienen. Destruye uno y abrirá la armadura.", 3.0)
		return true
	var dmg: float = float(info.get("dmg", 8.0))
	if en_ventana():
		dmg *= EXTRA
		_flash = 1.0
		level.burst("spark", wx, wz, alt + 140.0, Color(0.55, 1.0, 0.65), 1.0)
		_vx = dir * (120.0 if bool(info.get("heavy", false)) else 30.0)
	else:
		dmg *= COSTRA
		_rebota(dir, 0.8)
	var sosten: float = max_hp * SOSTEN * en_pie() if fase == 3 else 0.0
	hp = maxf(hp - dmg, sosten)
	if fase == 2 and hp <= max_hp * FASE_3:
		_fase(3)
	elif hp <= 0.0:
		rinde()
	return true


func _rebota(dir: int, s: float) -> void:
	Sfx.play("block", -4.0, 0.08)
	level.burst("guard", wx - dir * 50.0, wz, alt + 140.0, ROJO, s)


func pulled(_by: Actor) -> void:
	pass   # pesa más que Hal


func _fase(n: int) -> void:
	fase = n
	_cd = 1.4
	_paso_ciclo = 0
	level.shake(7.0)
	# el daño de más no se salta la fase
	hp = max_hp * (FASE_2 if n == 2 else FASE_3)
	sistemas.clear()
	if n == 2:
		_baja()
	else:
		_tropa_t = 3.0
		_pon("acecho")
		level.burst("ring", wx, wz, 30.0, ROJO, 2.2)
		_sistema("blindaje", sector_x(0) - 150.0, 80.0, 0)
		_sistema("mando", sector_x(1) + 150.0, 40.0, 1)
		_sistema("cerco", sector_x(2) + 150.0, 80.0, 2)
	fase_nueva.emit(n)


## Salta de la tribuna al patio.
func _baja() -> void:
	_pon("baja")
	rig.set_pose(POSES["raise"], 10.0)
	var tw := create_tween()
	tw.tween_property(self, "alt", alt + 90.0, 0.28).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
	tw.parallel().tween_property(self, "wx", patio.y - 320.0, 0.7)
	tw.parallel().tween_property(self, "wz", 150.0, 0.7)
	tw.tween_property(self, "alt", 0.0, 0.3).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
	tw.tween_callback(_en_el_patio)


func _en_el_patio() -> void:
	if state != "baja":
		return
	level.shake(12.0)
	level.burst("boom", wx, wz, 20.0, ROJO, 1.3)
	Sfx.play("hammer", -2.0, 0.0, 0.5)
	_pon("acecho")


func sistema_roto(s: Sistema) -> void:
	if state == "rendido":
		return
	sistema_caido.emit(s.kind)
	if fase == 1:
		hp = max_hp * lerpf(FASE_2, 1.0, en_pie() / 3.0)
		_flash = 1.0
		if en_pie() == 0:
			_fase(2)
		return
	stun = ATURDE if en_pie() > 0 else ATURDE + 1.6
	_pon("aturdido")
	level.burst("boom", wx, wz, 130.0, ROJO, 1.1)
	ventana.emit()


func rinde() -> void:
	if state == "rendido":
		return
	hp = 0.0
	dead = true
	surrendered = true
	_vx = 0.0
	alt = 0.0
	rig.rifle = false
	_pon("rendido")
	level.hitstop(0.1)
	level.burst("ring", wx, wz, 90.0, Color(0.5, 1.0, 0.7), 2.2)
	level.add_score("combat", 2000)
	rendido_ya.emit()


func _draw() -> void:
	super()
	if state == "aviso" and atk == "canon":
		# la línea de tiro se ve antes de disparar; se marca cuando deja de seguir a Hal
		var y: float = -(_altura - alt) / scale.y
		var fija: bool = _fijo()
		draw_line(Vector2(facing * 70.0, y), Vector2(facing * 1700.0, y), Color(ROJO, 0.85 if fija else 0.35), 5.0 if fija else 2.0, true)
	if fase == 3 and state not in ["aturdido", "rendido"] and vivo("blindaje"):
		var c := Vector2(0, -120)
		RigBase.mancha(self, c, 160.0, Color(ROJO, 0.13 + 0.04 * sin(_t * 3.0)))
		draw_set_transform(c, 0.0, Vector2(0.74, 1.0))
		draw_arc(Vector2.ZERO, 160.0, 0.0, TAU, 6, Color(ROJO, 0.8), 4.0, true)
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	elif en_ventana():
		# hueco: el mismo triángulo verde que con Dren
		var k: float = 0.5 + 0.5 * sin(_t * 12.0)
		var p := Vector2(0, -330 - 6.0 * k)
		draw_colored_polygon(PackedVector2Array([p + Vector2(-17, -16), p + Vector2(17, -16), p + Vector2(0, 12)]), Color(0.55, 1.0, 0.72, 0.65 + 0.35 * k))
		for s: float in [-1.0, 1.0]:
			var u: float = fposmod(_t * 1.6 + s * 0.25, 1.0)
			RigBase.mancha(self, Vector2(s * (30.0 + 50.0 * u), -190.0 - 90.0 * u), 24.0 + 40.0 * u, Color(0.8, 0.86, 1.0, 0.3 * (1.0 - u)))


## Sistema de apoyo: lo rompen los golpes; aguanta lo suyo. El dibujo dice qué hace.
class Sistema extends Actor:
	const AGUANTE := 54.0
	var jefe: GeneralBoss
	var kind: String = "cerco"
	var idx: int = 0
	var hp: float = AGUANTE
	var roto: bool = false
	var _flash: float = 0.0
	var _t: float = 0.0

	func _ready() -> void:
		shadow_r = 46.0
		sync_pos()

	func is_target() -> bool:
		return not roto and is_instance_valid(jefe) and jefe.state not in ["intro", "rendido"]

	func box() -> Array:
		return [wx - 52.0, wx + 52.0, wz, 120.0, 0.0, 240.0]

	func take_hit(info: Dictionary) -> bool:
		if not is_target() or level.hal.state == "dead":
			return false
		hp -= float(info.get("dmg", 8.0))
		_flash = 1.0
		level.burst("spark", wx, wz, 130.0, ROJO, 0.8)
		if hp <= 0.0:
			rompe()
		return true

	func rompe() -> void:
		if roto:
			return
		roto = true
		level.targets.erase(self)
		level.burst("boom", wx, wz, 120.0, ROJO, 1.1)
		Sfx.play("explode", -5.0, 0.05, 1.0)
		level.add_score("constructs", 250)
		if is_instance_valid(jefe):
			jefe.sistema_roto(self)

	func _process(delta: float) -> void:
		_t += delta
		_flash = maxf(0.0, _flash - delta * 5.0)
		sync_pos()

	func _draw() -> void:
		super()
		var g: Color = Color("#4c586c").lerp(Color(1.7, 1.7, 1.7), _flash)
		var alto: float = 118.0 if roto else 200.0
		draw_polygon(PackedVector2Array([Vector2(-50, 0), Vector2(-34, -30), Vector2(34, -30), Vector2(50, 0)]), PackedColorArray([g.darkened(0.6), g.darkened(0.2), g.darkened(0.3), g.darkened(0.7)]))
		draw_polygon(PackedVector2Array([Vector2(-24, -30), Vector2(-17, -alto), Vector2(17, -alto), Vector2(24, -30)]), PackedColorArray([g.darkened(0.4), g.lightened(0.15), g, g.darkened(0.6)]))
		if roto:
			var u: float = fposmod(_t * 0.5, 1.0)
			RigBase.mancha(self, Vector2(12.0 * u, -alto - 90.0 * u), 20.0 + 46.0 * u, Color(0.5, 0.52, 0.6, 0.3 * (1.0 - u)))
			return
		var c := Vector2(0, -alto - 16.0)
		RigBase.mancha(self, c, 60.0, Color(ROJO, 0.4 + 0.1 * sin(_t * 4.0)))
		match kind:
			"cerco":      # barras: cierra el suelo
				for k in 3:
					draw_rect(Rect2(-26, c.y - 18.0 + k * 16.0, 52, 9), Color(ROJO, 0.95))
			"blindaje":   # el mismo hexágono que lleva puesto
				draw_arc(c, 28.0, 0.0, TAU, 6, Color(ROJO, 0.95), 7.0, true)
				if is_instance_valid(jefe):
					draw_line(c, (jefe.position + Vector2(0, -130) - position) / scale, Color(ROJO, 0.35), 5.0, true)
			"mando":      # antena: llama a los drones
				draw_line(c + Vector2(0, 22), c + Vector2(0, -14), Color(ROJO, 0.95), 6.0)
				for k2 in 2:
					var r: float = 16.0 + 15.0 * k2 + 4.0 * sin(_t * 5.0)
					draw_arc(c + Vector2(0, -14), r, -PI * 0.86, -PI * 0.14, 16, Color(ROJO, 0.9 - 0.3 * k2), 5.0, true)
		draw_rect(Rect2(-34, 10, 68, 7), Color(0, 0, 0, 0.55))
		draw_rect(Rect2(-33, 11, 66.0 * clampf(hp / AGUANTE, 0.0, 1.0), 5), Color(ROJO, 0.95))


## Sectores negados: el suelo avisa en ámbar y después quema en rojo. Elige el que pisa Hal; si
## su baliza ya no está, el vivo más cercano, para que el patio liberado se note.
class Cerco extends Node2D:
	var level: ChapterBase
	var jefe: GeneralBoss
	var estado: String = ""         # "" · aviso · activo
	var sector: int = -1
	var _reloj: float = SECTOR_PAUSA + 1.0
	var _pulso: float = 0.0
	var _t: float = 0.0

	func _ready() -> void:
		z_index = -30

	func limites() -> Vector2:
		var w: float = (jefe.patio.y - jefe.patio.x) / 3.0
		return Vector2(jefe.patio.x + w * sector, jefe.patio.x + w * (sector + 1))

	func _elige() -> int:
		var mio: int = jefe.sector_de(level.hal.wx)
		var mejor: int = -1
		for i in 3:
			if jefe.niega(i) and (mejor < 0 or absi(i - mio) < absi(mejor - mio)):
				mejor = i
		return mejor

	func _process(delta: float) -> void:
		_t += delta
		queue_redraw()
		if not is_instance_valid(jefe):
			return
		# antes que la pausa: en la escena de la rendición no puede quedar un sector encendido
		if estado != "" and not jefe.niega(sector):
			_suelta()
			return
		if jefe.en_pausa():
			return
		_reloj -= delta
		if estado == "activo":
			_quema(delta)
		if _reloj > 0.0:
			return
		match estado:
			"":
				sector = _elige()
				_reloj = 0.4
				if sector >= 0:
					estado = "aviso"
					_reloj = SECTOR_AVISO * (0.7 + 0.6 * Game.ai("reaction"))
					Sfx.play("alarm", -14.0, 0.0, 1.3)
			"aviso":
				estado = "activo"
				_reloj = SECTOR_DURA
				_pulso = 0.0
				Sfx.play("blast", -8.0, 0.0, 0.6)
			"activo":
				_suelta()

	func _suelta() -> void:
		estado = ""
		_reloj = SECTOR_PAUSA * (1.0 if jefe.fase == 1 else 1.8)

	func _quema(delta: float) -> void:
		_pulso -= delta
		if _pulso > 0.0:
			return
		_pulso = 0.55
		var l: Vector2 = limites()
		level.enemy_attack_box([l.x, l.y, 130.0, 160.0, 0.0, TECHO], null, {"dmg": 9.0, "dir": 1 if level.hal.wx > (l.x + l.y) * 0.5 else -1})

	func _draw() -> void:
		if estado == "" or sector < 0 or not is_instance_valid(jefe):
			return
		var l: Vector2 = limites()
		var y0: float = Actor.screen_y(0.0, 0.0)
		var y1: float = Actor.screen_y(Actor.DEPTH, 0.0)
		var on: bool = estado == "activo"
		var c: Color = ROJO if on else Vigilancia.AMBAR
		var k: float = 0.5 + 0.5 * sin(_t * (22.0 if on else 9.0))
		draw_rect(Rect2(l.x, y0, l.y - l.x, y1 - y0), Color(c, (0.3 if on else 0.12) + 0.1 * k))
		draw_rect(Rect2(l.x, y0, l.y - l.x, y1 - y0), Color(c, 0.9), false, 5.0)
		# hasta dónde llega: por encima se pasa
		var techo: float = y0 - TECHO
		if on:
			draw_polygon(PackedVector2Array([Vector2(l.x, y0), Vector2(l.y, y0), Vector2(l.y, techo), Vector2(l.x, techo)]), PackedColorArray([Color(c, 0.3), Color(c, 0.3), Color(c, 0.05), Color(c, 0.05)]))
			for i in 14:
				var x: float = lerpf(l.x, l.y, (i + 0.5) / 14.0)
				draw_line(Vector2(x, y1), Vector2(x, techo), Color(c, 0.16 + 0.14 * sin(_t * 18.0 + i * 2.1)), 4.0)
		draw_line(Vector2(l.x, techo), Vector2(l.y, techo), Color(c, 0.6 if on else 0.3), 3.0)


## Onda del mazazo: corre pegada al suelo. Quien no lo pisa, no la nota.
class Onda extends Actor:
	const VEL := 760.0
	const VIDA := 1.1
	const ALTO := 90.0
	var jefe: GeneralBoss
	var dir: int = 1
	var _vida: float = 0.0
	var _dado: bool = false

	func _ready() -> void:
		draw_shadow = false
		sync_pos()

	func _process(delta: float) -> void:
		_vida += delta
		wx += dir * VEL * delta
		if _vida > VIDA or not is_instance_valid(jefe) or jefe.state == "rendido":
			level._decor.erase(self)
			queue_free()
			return
		if not _dado and not jefe.en_pausa() and Actor.overlap(_caja(), level.hal.box()):
			_dado = true
			level.enemy_attack_box(_caja(), null, {"dmg": 11.0, "dir": dir})
		sync_pos()

	func _caja() -> Array:
		return [wx - 46.0, wx + 46.0, wz, 130.0, 0.0, ALTO]

	func _draw() -> void:
		var a: float = 1.0 - _vida / VIDA
		for k in 3:
			var x: float = -dir * k * 34.0
			var h: float = (ALTO - k * 22.0) * (0.6 + 0.4 * a)
			draw_colored_polygon(PackedVector2Array([Vector2(x - 24, 0), Vector2(x + dir * 14.0, -h), Vector2(x + 24, 0)]), Color(ROJO, (0.75 - 0.2 * k) * a))
		RigBase.mancha(self, Vector2(0, -20), 80.0, Color(ROJO, 0.35 * a))
