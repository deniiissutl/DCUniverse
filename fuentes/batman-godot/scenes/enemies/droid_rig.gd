class_name DroidRig
extends ThugRig
## Maniquí táctico de WayneTech para el campo de pruebas de Ciencias Aplicadas
## (Capítulo 3B). Polímero blanco, juntas oscuras y sensores azules; piezas PNG
## generadas con herramientas/generar_sprites.py. Los armados llevan un emisor
## de pulsos aturdidores en lugar de pistola.

const LED := Color("#5fd0ff")


func setup(kind_: int, seed_: int) -> void:
	super(kind_, seed_)
	jacket = Color("#9aa3ad")
	pants = Color("#3a4048")
	skin = Color("#c9d0d8")
	hat = 0
	bandana = false


func _draw_body() -> void:
	if outline_pass or RigBase.sprite("res://assets/sprites/droid/torso.png") == null:
		super()
		return
	var P: Vector2 = J["pelvis"]
	var H: Vector2 = J["head"]
	var u: Vector2 = J["up"]
	var hu: Vector2 = J["head_up"]
	var S: Vector2 = J["shoulder"]
	var w: float = 1.3 if kind == 1 else 1.0
	const D := "droid"
	tex_limb(D, "upper_arm", S, J["l_elbow"], 0.45, w)
	tex_limb(D, "forearm", J["l_elbow"], J["l_hand"], 0.45, w)
	tex_limb(D, "thigh", P, J["l_knee"], 0.45, w)
	tex_limb(D, "shin", J["l_knee"], J["l_foot"], 0.45, w)
	tex_part(D, "boot", J["l_foot"], Vector2.DOWN, Rect2(-14, -24, 40, 28), 0.45)
	var sy: float = torso_len / 62.0
	tex_part(D, "torso", P, -u, Rect2(-30 * w, -84 * sy, 64 * w, 96 * sy))
	tex_limb(D, "thigh", P, J["r_knee"], 0.0, w)
	tex_limb(D, "shin", J["r_knee"], J["r_foot"], 0.0, w)
	tex_part(D, "boot", J["r_foot"], Vector2.DOWN, Rect2(-14, -24, 40, 28))
	var k: float = head_r / 16.0
	tex_part(D, "head", H, -hu, Rect2(-24 * k, -42 * k, 52 * k, 70 * k))
	tex_limb(D, "upper_arm", S, J["r_elbow"], 0.0, w)
	tex_limb(D, "forearm", J["r_elbow"], J["r_hand"], 0.0, w)
	if has_gun:
		var e: Vector2 = J["r_elbow"]
		var h: Vector2 = J["r_hand"]
		var d: Vector2 = (h - e).normalized()
		var n: Vector2 = d.orthogonal()
		poly(PackedVector2Array([h - n * 4.0, h + d * 26.0 - n * 3.0, h + d * 26.0 + n * 3.0, h + n * 4.0]), Color("#2b3036"))
		draw_circle(h + d * 26.0, 3.5, Color(LED.r, LED.g, LED.b, 0.9))
	if lying:
		return
	# sensor del pecho parpadeando
	var pulse: float = 0.5 + 0.5 * sin(Time.get_ticks_msec() * 0.006)
	draw_circle(J["chest"] - u * 12.0 + J["fwd"] * 16.0, 3.0, Color(LED.r, LED.g, LED.b, 0.5 + 0.5 * pulse))
