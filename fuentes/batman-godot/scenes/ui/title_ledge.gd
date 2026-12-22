class_name TitleLedge
extends Node2D
## Cornisa gótica del borde derecho de la portada, con el Batman del juego
## (HeroRig) vigilando la ciudad. La luz de contorno la pone title_rim.gdshader
## sobre todo el grupo, así que aquí solo hay volúmenes oscuros.

const STONE := Color("#10151d")
const STONE_HI := Color("#1a222d")
const STONE_LOW := Color("#070a0f")
const LEFT := -92.0

var _hero: HeroRig
var _extent: Vector2 = Vector2(300.0, 400.0)


func _ready() -> void:
	_hero = HeroRig.new()
	_hero.facing = -1
	_hero.scale = Vector2(0.92, 0.92)
	_hero.cape_wind = 330.0
	_hero.cull_offscreen = false
	add_child(_hero)
	_hero.set_pose({"lean": 0.10, "head": 0.10, "l_sh": -0.10, "l_el": 0.25, "r_sh": 0.08, "r_el": 0.30,
			"l_hip": 0.20, "l_knee": 0.22, "r_hip": -0.14, "r_knee": 0.10, "drop": 0.0}, 30.0)
	_hero.snap_pose()


## «at» = punto donde pisa Batman; la piedra llega hasta el borde de «view».
func place(at: Vector2, view: Vector2) -> void:
	position = at
	_extent = view - at + Vector2(24.0, 24.0)
	if _hero != null:
		_hero.reset_cape()
	queue_redraw()


func _draw() -> void:
	var r: float = _extent.x
	var b: float = _extent.y
	# muro y hueco en sombra bajo el vuelo
	_slab(LEFT + 34.0, r, 44.0, b, STONE, STONE_LOW)
	_slab(LEFT + 34.0, r, 44.0, 74.0, STONE_LOW, STONE)
	# molduras: cada una vuela menos que la de encima
	_slab(LEFT, r, 2.0, 15.0, STONE_HI, STONE)
	_slab(LEFT + 8.0, r, 15.0, 24.0, STONE_LOW, STONE)
	_slab(LEFT + 14.0, r, 24.0, 36.0, STONE_HI, STONE)
	_slab(LEFT + 24.0, r, 36.0, 44.0, STONE, STONE_LOW)
	# ménsulas
	var x: float = LEFT + 40.0
	while x < r:
		draw_colored_polygon(PackedVector2Array([Vector2(x, 44.0), Vector2(x + 14.0, 44.0), Vector2(x + 14.0, 60.0), Vector2(x + 9.0, 72.0), Vector2(x, 74.0)]), STONE_HI)
		x += 34.0
	# pilastra de la esquina
	_slab(LEFT + 34.0, LEFT + 52.0, 78.0, b, STONE_HI, STONE_LOW)


func _slab(x0: float, x1: float, y0: float, y1: float, top: Color, bottom: Color) -> void:
	draw_primitive(PackedVector2Array([Vector2(x0, y0), Vector2(x1, y0), Vector2(x1, y1), Vector2(x0, y1)]),
			PackedColorArray([top, top, bottom, bottom]), PackedVector2Array())
