class_name Projectile
extends Actor
## Proyectil 2.5D. team 0 = Hal (verde), 1 = enemigo (amarillo / antimateria).
## Se mueve en (x, z, alt); los del jugador impactan en «hittable», los
## enemigos en Hal (o rebotan en su escudo y cambian de bando).

var team: int = 1
var vel := Vector3.ZERO        # (x, z, alt) px/s
var dmg: float = 8.0
var radius: float = 14.0
var life: float = 2.5
var kind: String = "bolt"      # bolt, blast, missile, anti, fear
var homing: float = 0.0
var hp: float = 0.0            # >0: se puede derribar (misiles)
var construct_id: int = 3
var explode_r: float = 0.0
var tono := Color(1.0, 0.85, 0.25)   # disparo corriente del enemigo
var t: float = 0.0
var _trail: Array[Vector2] = []


func _ready() -> void:
	shadow_r = 14.0
	shadow_alpha = 0.25


func _process(delta: float) -> void:
	t += delta
	if t > life or level == null:
		queue_free()
		return
	if homing > 0.0 and level.hal != null:
		var h: Actor = level.hal
		var want := Vector3(h.wx - wx, h.wz - wz, h.alt + 100.0 - alt).normalized() * vel.length()
		vel = vel.lerp(want, clampf(homing * delta, 0.0, 1.0))
	wx += vel.x * delta
	wz += vel.y * delta
	alt = maxf(0.0, alt + vel.z * delta)
	_trail.push_front(Vector2(wx, screen_y(wz, alt)))
	if _trail.size() > 8:
		_trail.pop_back()
	sync_pos()
	level.projectile_step(self)


func my_box() -> Array:
	return [wx - radius, wx + radius, wz, radius * 0.8, alt - radius, alt + radius]


func color() -> Color:
	if team == 0:
		return Color(0.45, 1.0, 0.6)
	if kind == "anti":
		return Color(0.75, 0.45, 1.0)
	if kind == "missile":
		return Color(1.0, 0.55, 0.2)
	if kind == "fear":
		return Color(1.0, 0.6, 0.15)
	if kind == "lantern":
		# disparos del anillo verde de otro Linterna (duelo con Sinestro)
		return Color(0.7, 1.0, 0.35)
	return tono


func _draw() -> void:
	super()
	var c: Color = color()
	var s: float = maxf(depth_scale(), 0.01)
	# estela (en coordenadas locales)
	for i in range(1, _trail.size()):
		var p0: Vector2 = (_trail[i - 1] - position) / s
		var p1: Vector2 = (_trail[i] - position) / s
		draw_line(p0, p1, Color(c, 0.5 * (1.0 - float(i) / _trail.size())), radius * 1.1 * (1.0 - float(i) / _trail.size()), true)
	var g: Texture2D = RigBase.sprite("res://assets/art/glow.png")
	if g != null and Game.perf() < 2:
		draw_texture_rect(g, Rect2(Vector2(-radius * 3.5, -radius * 3.5), Vector2(radius * 7, radius * 7)), false, Color(c, 0.6))
	if team == 0 and (kind == "bolt" or kind == "blast"):
		_draw_anillo(c)
	elif kind == "missile":
		var d := Vector2(vel.x, -vel.z).normalized()
		draw_line(-d * radius * 1.4, d * radius * 1.2, Color("#3a3d44"), radius * 0.9, true)
		draw_circle(d * radius * 1.2, radius * 0.45, Color("#ff9a3a"))
	else:
		draw_circle(Vector2.ZERO, radius, Color(c, 0.9))
		draw_circle(Vector2.ZERO, radius * 0.55, Color(1, 1, 1, 0.95))


## Disparos del cañón de Hal: rayo de luz alargado en la dirección del vuelo (ligero) o
## esfera cargada con anillos que giran (fuerte), en lugar de un orbe plano.
func _draw_anillo(c: Color) -> void:
	# dirección en pantalla: la profundidad baja y la altura sube
	var sv := Vector2(vel.x, vel.y - vel.z)
	var d: Vector2 = sv.normalized() if sv.length() > 1.0 else Vector2.RIGHT
	var n: Vector2 = d.orthogonal()
	# ilustración (ConstructFx.ARTE): el rayo con la cabeza en la posición del proyectil y
	# la esfera centrada, girados hacia donde vuela; sin PNG (o si es un disparo enemigo que
	# devolvió el escudo, construct_id 2) las formas de abajo
	var canon: bool = construct_id == 3
	if canon and kind == "bolt" and ConstructFx.pintar(self, "disparo_ligero", Transform2D.IDENTITY, Vector2.ZERO, d.angle(), Vector2(radius * 9.0, radius * 9.0), 1.0):
		return
	if canon and kind == "blast" and ConstructFx.pintar(self, "disparo_fuerte", Transform2D.IDENTITY, Vector2.ZERO, d.angle(), Vector2.ONE * radius * 4.6 * (1.0 + 0.06 * sin(t * 40.0)), 1.0):
		return
	if kind == "bolt":
		var L: float = radius * 4.2
		draw_line(-d * L, d * radius * 0.9, Color(c, 0.55), radius * 1.6, true)
		draw_line(-d * L * 0.7, d * radius * 0.9, Color(0.8, 1.0, 0.85, 0.9), radius * 0.7, true)
		draw_circle(d * radius * 0.6, radius * 0.75, Color(1, 1, 1, 0.95))
		return
	var pulso: float = 1.0 + 0.08 * sin(t * 40.0)
	var r: float = radius * pulso
	draw_circle(Vector2.ZERO, r, Color(c, 0.5))
	for i in 2:
		var giro: float = t * (9.0 if i == 0 else -7.0)
		draw_set_transform(Vector2.ZERO, d.angle(), Vector2(0.45, 1.0))
		draw_arc(Vector2.ZERO, r * (1.15 + 0.2 * i), giro, giro + PI * 1.3, 18, Color(0.75, 1.0, 0.8, 0.85), 3.0, true)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	draw_circle(d * r * 0.15, r * 0.6, Color(0.85, 1.0, 0.9, 0.95))
	draw_circle(d * r * 0.25, r * 0.3, Color(1, 1, 1, 1.0))
	draw_line(-n * r * 0.2 - d * r * 1.6, -d * r * 0.6, Color(c, 0.35), r * 0.5, true)
