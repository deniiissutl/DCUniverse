class_name Escuadra
extends Node2D
## Dirige a los `SoldadoKorugar` de una oleada para que dos Linternas tengan que pensar, no para
## que aguanten más. Alterna tres tiempos, siempre iguales:
##   presion   cada soldado pelea por su cuenta (con las fichas de ataque de siempre)
##   maniobra  una sola a la vez, avisada; los demás dejan de atacar mientras dura
##   respiro   nadie empieza un ataque: es el hueco para contraatacar
##
## Maniobras, en este orden y saltando las que no se pueden hacer:
##   cruzado    dos fusileros, uno a cada lado, fijan una línea roja sobre donde está Hal y barren
##              esa línea. Se sale andando a otra profundidad o subiendo; o se tumba a uno de los dos
##   paves      el antidisturbios avanza y los fusileros disparan detrás: de frente no les llega
##              nada. Se rompe la guardia, se salta por encima o se les entra por la espalda
##   supresion  un fusilero clava a Katma en su cúpula. Mientras dura, Hal está sin ayuda: golpear
##              a ese fusilero la libera
##
## Se dibuja solo la amenaza: la línea fina avisa, la gruesa dispara.

signal maniobra_nueva(que: String)

const ROJO := Color(1.0, 0.36, 0.32)
const ORDEN := ["cruzado", "paves", "supresion"]
const PRESION := 3.6
const RESPIRO := 1.7

var level: ChapterBase
var aliado: Aliado = null
var tiempo: String = "presion"
var maniobra: String = ""
var _t: float = 0.0
var _i: int = 0
var _paso: String = ""               # coloca · avisa · dispara
var _pt: float = 0.0
var _tiros: int = 0
var _tir: Array = []                 # fusileros de la maniobra
var _paves: SoldadoKorugar = null
var _blanco := Vector3.ZERO
var _aviso: float = 1.0


static func crea(level: ChapterBase, aliado: Aliado = null) -> Escuadra:
	var e := Escuadra.new()
	e.level = level
	e.aliado = aliado
	e.z_index = 2900
	level.world.add_child(e)
	level._decor.append(e)
	return e


func _libres(rol: String) -> Array:
	return level.enemies.filter(func(e: Variant) -> bool:
		return is_instance_valid(e) and e is SoldadoKorugar and e.role == rol and e.disponible())


static func _vivo(s: Variant) -> bool:
	return is_instance_valid(s) and not s.dead and not s.surrendered


func _process(delta: float) -> void:
	queue_redraw()
	if level.cine.active or level.hal.state == "dead":
		if maniobra != "":
			_acaba()
		return
	_t += delta
	match tiempo:
		"presion":
			if _t >= PRESION * (0.6 + 0.4 * Game.ai("cooldown") / 1.6):
				_empieza()
		"maniobra":
			_calla()
			_sigue(delta)
		"respiro":
			_calla()
			if _t >= RESPIRO:
				_pon("presion")
	_guardia_por_turnos()


func _pon(t: String) -> void:
	tiempo = t
	_t = 0.0


## Nadie más empieza un ataque (los que ya estaban a medias lo terminan).
func _calla() -> void:
	for e: Variant in level.enemies:
		if is_instance_valid(e) and not e.token:
			e.cd = maxf(e.cd, 0.35)


## La Guardia de Sinestro no se amontona: mientras uno ataca, el otro cubre.
func _guardia_por_turnos() -> void:
	var g: Array = level.enemies.filter(func(e: Variant) -> bool: return is_instance_valid(e) and e is GuardiaSinestro and not e.dead)
	for a: Enemy in g:
		if a.state in ["windup", "charge"]:
			for b: Enemy in g:
				if b != a and b.state not in ["windup", "charge"]:
					b.cd = maxf(b.cd, 0.8)


# ---------------------------------------------------------------- maniobras

func _puede(que: String) -> bool:
	var f: int = _libres("infantry").size()
	match que:
		"cruzado":
			return f >= 2
		"paves":
			return f >= 1 and _libres("heavy").any(func(h: SoldadoKorugar) -> bool: return h.escudo_alto())
		"supresion":
			return f >= 1 and aliado != null and aliado.activo()
	return false


func _empieza() -> void:
	for k in ORDEN.size():
		var que: String = ORDEN[(_i + k) % ORDEN.size()]
		if _puede(que):
			_i = (_i + k + 1) % ORDEN.size()
			lanza(que)
			return
	_pon("presion")


## Empieza una maniobra concreta (también desde las pruebas y las capturas).
func lanza(que: String) -> void:
	var h: Hal = level.hal
	maniobra = que
	_pon("maniobra")
	_paso = "coloca"
	_pt = 0.0
	_tiros = 0
	_paves = null
	_aviso = 0.75 + 0.6 * Game.ai("reaction")
	_tir = _libres("infantry")
	match que:
		"cruzado":
			_tir.sort_custom(func(a: Enemy, b: Enemy) -> bool: return a.wx < b.wx)
			_tir = [_tir[0], _tir[-1]]
			var lo: float = level.bounds.x + 80.0
			var hi: float = level.bounds.y - 80.0
			_tir[0].punto = Vector2(clampf(h.wx - 470.0, lo, hi), clampf(h.wz + 30.0, 20.0, Actor.DEPTH - 20.0))
			_tir[1].punto = Vector2(clampf(h.wx + 470.0, lo, hi), clampf(h.wz - 30.0, 20.0, Actor.DEPTH - 20.0))
			for s: SoldadoKorugar in _tir:
				s.manda("sitio")
		"paves":
			_paves = _libres("heavy").filter(func(x: SoldadoKorugar) -> bool: return x.escudo_alto())[0]
			_paves.manda("escuda")
			_tir.sort_custom(func(a: Enemy, b: Enemy) -> bool: return absf(a.wx - _paves.wx) < absf(b.wx - _paves.wx))
			_tir = _tir.slice(0, 2)
			for s: SoldadoKorugar in _tir:
				s.paves = _paves
				s.manda("tras")
			_forma_detras()
		"supresion":
			var n: Actor = aliado.npc
			_tir.sort_custom(func(a: Enemy, b: Enemy) -> bool: return absf(a.wx - n.wx) < absf(b.wx - n.wx))
			_tir = [_tir[0]]
			_tir[0].punto = Vector2(_tir[0].wx, _tir[0].wz)
			_tir[0].manda("sitio")
	maniobra_nueva.emit(que)


func _forma_detras() -> void:
	for i in _tir.size():
		if _vivo(_tir[i]):
			_tir[i].punto = Vector2(_paves.wx - _paves.facing * (120.0 + 80.0 * i), clampf(_paves.wz + (22.0 if i == 0 else -22.0), 0.0, Actor.DEPTH))


func _sigue(delta: float) -> void:
	_pt += delta
	# el que cae, se rinde o recibe un golpe deja la maniobra
	for s: Variant in _tir.duplicate():
		if not _vivo(s) or not s.disponible():
			if is_instance_valid(s):
				s.manda("")
			_tir.erase(s)
	if _tir.is_empty() or (maniobra == "paves" and not (_vivo(_paves) and _paves.escudo_alto())):
		_acaba()
		return
	match maniobra:
		"cruzado":
			_cruzado()
		"paves":
			_avanza_paves()
		"supresion":
			_suprime()


func _fija(a: Vector3) -> void:
	_blanco = a
	for s: SoldadoKorugar in _tir:
		s.blanco = a
		s.manda("apunta")
	_paso = "avisa"
	_pt = 0.0
	Sfx.play("ui_move", -4.0, 0.0, 0.6)


func _cruzado() -> void:
	match _paso:
		"coloca":
			if _pt > 1.7 or _tir.all(func(s: SoldadoKorugar) -> bool: return s.en_sitio()):
				var h: Hal = level.hal
				_fija(Vector3(h.wx, h.wz, h.alt + 95.0))
		"avisa":
			if _pt >= _aviso:
				_paso = "dispara"
				_pt = 0.0
		"dispara":
			while _tiros < 4 and _pt >= _tiros * 0.16:
				for s: SoldadoKorugar in _tir:
					s.dispara_a(_blanco, 1050.0, 6.0)
				_tiros += 1
			if _pt > 0.9:
				_acaba()


func _avanza_paves() -> void:
	_forma_detras()
	if _pt > 5.2:
		_acaba()
		return
	# turnos: apunta el primero, dispara; apunta el segundo...
	var k: int = int(_pt / 1.25)
	var f: float = fmod(_pt, 1.25)
	if f < 0.45:
		var h: Hal = level.hal
		_blanco = Vector3(h.wx, h.wz, h.alt + 95.0)
	elif f > 1.0 and _tiros <= k:
		_tiros = k + 1
		var s: SoldadoKorugar = _tir[k % _tir.size()]
		s.dispara_a(_blanco, 900.0, 7.0)


func _suprime() -> void:
	var n: Actor = aliado.npc
	match _paso:
		"coloca":
			_fija(Vector3(n.wx, n.wz, n.alt + 100.0))
		"avisa":
			_sobre_aliado(n)
			if _pt >= _aviso * 0.7:
				_paso = "dispara"
				_pt = 0.0
				aliado.clava(true)
		"dispara":
			_sobre_aliado(n)
			if _pt >= _tiros * 0.3:
				_tiros += 1
				_tir[0].dispara_a(_blanco, 950.0, 6.0)
			if _pt > 3.4:
				_acaba()


func _sobre_aliado(n: Actor) -> void:
	_blanco = Vector3(n.wx, n.wz, n.alt + 100.0)
	_tir[0].blanco = _blanco


func _acaba() -> void:
	for s: Variant in _tir + [_paves]:
		if is_instance_valid(s):
			s.manda("")
	if aliado != null and is_instance_valid(aliado):
		aliado.clava(false)
	_tir.clear()
	_paves = null
	maniobra = ""
	_pon("respiro")


## ¿Hay fuego cruzado a punto de caer sobre `x`? Lo usa el aliado para cubrir.
func amenaza() -> bool:
	return maniobra == "cruzado" and _paso == "avisa" and _pt > _aviso * 0.45


# ---------------------------------------------------------------- aviso

func _draw() -> void:
	if maniobra == "" or _tir.is_empty():
		return
	match maniobra:
		"cruzado", "supresion":
			if _paso == "coloca":
				return
			for s: Variant in _tir:
				if _vivo(s):
					_linea(s, _paso == "dispara", clampf(_pt / _aviso, 0.0, 1.0))
		"paves":
			var k: int = int(_pt / 1.25)
			var s: Variant = _tir[k % _tir.size()]
			if _vivo(s) and _tiros <= k:
				_linea(s, fmod(_pt, 1.25) > 0.9, clampf(fmod(_pt, 1.25), 0.0, 1.0))


func _linea(s: SoldadoKorugar, fuego: bool, k: float) -> void:
	var d: Vector3 = s.boca()
	var a: Vector2 = level.wpos(d.x, d.y, d.z)
	var b: Vector2 = level.wpos(_blanco.x, _blanco.y, _blanco.z)
	# sigue más allá del blanco: se ve toda la calle que va a barrer
	var fin: Vector2 = b if maniobra == "supresion" else b + (b - a).normalized() * 260.0
	if fuego:
		draw_line(a, fin, Color(ROJO, 0.3), 22.0, true)
		draw_line(a, fin, Color(1.0, 0.75, 0.7, 0.75), 3.0, true)
		return
	var parpadeo: float = 1.0 if k < 0.6 else 0.55 + 0.45 * signf(sin(_pt * 42.0))
	draw_line(a, fin, Color(ROJO, (0.28 + 0.5 * k) * parpadeo), 2.0 + 3.0 * k, true)
	if maniobra == "cruzado":
		var r: float = lerpf(80.0, 34.0, k)
		draw_arc(b, r, 0.0, TAU, 32, Color(ROJO, 0.8 * parpadeo), 3.5, true)
