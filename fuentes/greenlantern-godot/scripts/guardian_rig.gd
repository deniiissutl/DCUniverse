class_name GuardianRig
extends RigBase
## Guardián del Universo (Cámara de los Guardianes, Oa): figura pequeña de piel
## azul, pelo blanco a los lados del cráneo y túnica roja larga con el emblema
## del Cuerpo. Flota sobre su podio; las manos asoman de las mangas.

const SKIN := Color("#5f86b8")
const SKIN_DK := Color("#35517a")
const ROBE := Color("#a3242c")
const ROBE_DK := Color("#6d151c")
const WHITE_HAIR := Color("#e9ecef")

var _t: float = 0.0


func _init() -> void:
	super()
	torso_len = 44.0
	neck_len = 6.0
	head_r = 16.0
	upper_arm = 24.0
	fore_arm = 22.0
	thigh = 30.0
	shin = 30.0
	size_mul = 0.95
	outline = Color(0.5, 0.8, 1.0, 0.12)
	cull_offscreen = false


func _update_extra(delta: float) -> void:
	_t += delta
	root_offset = Vector2(0.0, sin(_t * 1.4) * 3.0)


func _draw_back_layer() -> void:
	var g: Texture2D = RigBase.sprite("res://assets/art/glow.png")
	if g == null:
		return
	var c: Vector2 = body_xf * (J.get("chest", Vector2(0, -80)) as Vector2)
	draw_texture_rect(g, Rect2(c - Vector2(90, 100), Vector2(180, 200)), false, Color(0.45, 0.75, 1.0, 0.12))


func _draw_body() -> void:
	var P: Vector2 = J["pelvis"]
	var C: Vector2 = J["chest"]
	var up: Vector2 = J["up"]
	var fw: Vector2 = J["fwd"]
	# túnica: de los hombros al suelo, con vuelo hacia atrás
	var hem: float = 0.0
	var robe := PackedVector2Array([C - fw * 13.0 + up * 4.0, C + fw * 13.0 + up * 2.0, P + fw * 18.0,
		Vector2(fw.x * 24.0, hem), Vector2(-fw.x * 30.0, hem), P - fw * 20.0])
	poly(robe, ROBE)
	if not outline_pass:
		line(C + fw * 12.0, Vector2(fw.x * 22.0, hem - 2.0), ROBE_DK, 3.0)
		draw_circle(C + fw * 8.0 - up * 14.0, 6.0, shade(Color(0.95, 0.95, 0.9)))
		draw_circle(C + fw * 8.0 - up * 14.0, 3.2, shade(Color("#1d8a45")))
	_sleeve(J["shoulder"], J["l_elbow"], J["l_hand"], true)
	_head()
	_sleeve(J["shoulder"], J["r_elbow"], J["r_hand"], false)


func _sleeve(S: Vector2, E: Vector2, Hd: Vector2, back: bool) -> void:
	var col: Color = ROBE.darkened(0.3) if back else ROBE
	cap(S, E, 7.5, 8.5, col)
	cap(E, E.lerp(Hd, 0.7), 8.5, 10.0, col)
	draw_hand(Hd, (Hd - E).normalized(), 5.5, SKIN.darkened(0.25) if back else SKIN)


func _head() -> void:
	var C: Vector2 = J["chest"]
	var H: Vector2 = J["head"]
	var hu: Vector2 = J["head_up"]
	var hf := Vector2(-hu.y, hu.x)
	var r: float = head_r
	cap(C + J["up"] * 2.0, H - hu * r * 0.6, 5.0, 4.5, SKIN)
	draw_profile_head(H, hu, hf, r, SKIN, WHITE_HAIR, 0.92)
	if outline_pass:
		return
	var Pf := func(x: float, y: float) -> Vector2: return H + hf * x * r + hu * y * r
	# mechones blancos sobre la oreja y la nuca; cráneo despejado
	draw_colored_polygon(PackedVector2Array([Pf.call(-0.98, 0.1), Pf.call(-0.9, 0.62), Pf.call(-0.5, 0.74), Pf.call(-0.2, 0.42),
		Pf.call(-0.36, 0.06), Pf.call(-0.7, -0.18)]), shade(WHITE_HAIR))
	draw_polyline(PackedVector2Array([Pf.call(-0.5, 0.9), Pf.call(0.0, 1.03), Pf.call(0.4, 0.96)]), Color(shade(SKIN_DK), 0.8), 1.6, true)
