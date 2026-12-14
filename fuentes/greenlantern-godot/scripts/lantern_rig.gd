class_name LanternRig
extends HalRig
## Miembro del Cuerpo de Green Lantern en el mundo (Capítulo 2 en adelante):
## mismo uniforme y anillo que Hal, con la cabeza y la complexión de cada uno.
##   look = "sinestro": korugariano, piel magenta rojiza, pelo negro peinado
##          hacia atrás con entradas y bigote fino; sin antifaz.
##   look = "kilowog":  bolovaxiano enorme, piel rosácea grisácea, cráneo
##          ancho y calvo, mandíbula de bulldog y antifaz.
##   look = "alien":    Linterna de fondo (piel, cresta y antifaz configurables).

var look: String = "alien"
var skin := Color("#8fb0c8")
var skin_dk := Color("#4d6a80")
var hair := Color("#121215")
var masked: bool = true
var crest: bool = false


func _init() -> void:
	super()
	suited = true
	suit_k = 1.0
	wears_ring = true


## Configura un personaje del reparto.
func setup(kind: String) -> LanternRig:
	look = kind
	match kind:
		"sinestro":
			skin = Color("#b5455d")
			skin_dk = Color("#6e1f33")
			hair = Color("#101014")
			masked = false
			head_r = 14.8
			torso_len = 61.0
			thigh = 47.0
			shin = 46.0
		"kilowog":
			skin = Color("#c49a94")
			skin_dk = Color("#8a5e5a")
			masked = true
			head_r = 19.0
			neck_len = 5.0
			torso_len = 66.0
			upper_arm = 36.0
			fore_arm = 34.0
			size_mul = 1.42
	return self


func _head() -> void:
	var C: Vector2 = J["chest"]
	var H: Vector2 = J["head"]
	var hu: Vector2 = J["head_up"]
	var hf := Vector2(-hu.y, hu.x)
	var r: float = head_r
	var big: bool = look == "kilowog"
	var jaw: float = {"sinestro": 1.0, "kilowog": 1.4}.get(look, 1.08)
	cap(C + J["up"] * 2.0, H - hu * r * 0.6, 10.0 if big else 6.5, 9.0 if big else 6.0, skin)
	draw_profile_head(H, hu, hf, r, skin, hair if look == "sinestro" else skin_dk.darkened(0.3), jaw)
	if look == "sinestro":
		draw_hair(H, hu, hf, r, "slick", hair)
	if outline_pass:
		return
	var Pf := func(x: float, y: float) -> Vector2: return H + hf * x * r + hu * y * r
	match look:
		"sinestro":
			# entradas marcadas (pico de viuda), ceja recta y bigote fino
			draw_colored_polygon(PackedVector2Array([Pf.call(0.42, 1.02), Pf.call(0.76, 0.74), Pf.call(0.5, 0.66), Pf.call(0.3, 0.8)]), shade(skin))
			draw_line(Pf.call(0.82, -0.36), Pf.call(1.04, -0.33), shade(hair), maxf(1.2, r * 0.07), true)
			draw_line(Pf.call(0.46, 0.4), Pf.call(0.9, 0.3), shade(hair), maxf(1.6, r * 0.13), true)
		"kilowog":
			# pliegues del cráneo y belfos de bulldog
			draw_polyline(PackedVector2Array([Pf.call(-0.4, 0.86), Pf.call(0.1, 1.0), Pf.call(0.5, 0.88)]), shade(skin_dk), 2.0, true)
			draw_colored_polygon(PackedVector2Array([Pf.call(0.7, -0.3), Pf.call(1.08, -0.34), Pf.call(1.02, -0.66), Pf.call(0.7, -0.62)]), Color(shade(skin_dk), 0.45))
		_:
			if crest:
				draw_colored_polygon(PackedVector2Array([Pf.call(-0.7, 0.7), Pf.call(-0.2, 1.3), Pf.call(0.3, 1.02), Pf.call(-0.1, 0.9)]), shade(skin_dk))
	if masked:
		var mask := PackedVector2Array([Pf.call(0.12, 0.3), Pf.call(0.5, 0.46), Pf.call(0.98, 0.38), Pf.call(1.08, 0.16),
			Pf.call(0.98, 0.02), Pf.call(0.7, -0.02), Pf.call(0.42, 0.04), Pf.call(0.16, 0.12)])
		draw_colored_polygon(mask, shade(Color("#18a046")))
		var eye := PackedVector2Array([Pf.call(0.55, 0.2), Pf.call(0.72, 0.3), Pf.call(0.9, 0.22), Pf.call(0.74, 0.12)])
		draw_colored_polygon(eye, shade(Color(1, 1, 1)))
