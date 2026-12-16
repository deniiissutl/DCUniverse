class_name AbinRig
extends HalRig
## Abin Sur, Green Lantern del Sector 2814 (Capítulo 1): uniforme del Cuerpo,
## piel magenta, cráneo calvo con crestas y sin antifaz. Herido de muerte:
## respira con dificultad y el brillo del anillo se va apagando.

const ABIN_SKIN := Color("#b8466a")
const ABIN_DK := Color("#7c2445")

## 0..1 fuerza vital: con 0 el anillo ya no brilla.
var life: float = 1.0


func _init() -> void:
	super()
	piezas = false
	head_r = 15.5
	cull_offscreen = false


func _update_extra(delta: float) -> void:
	super(delta)
	outline.a = (0.12 + 0.05 * sin(_t * 2.0)) * life


func _draw_back_layer() -> void:
	var g: Texture2D = RigBase.sprite("res://assets/art/glow.png")
	if g == null or life <= 0.01:
		return
	var c: Vector2 = body_xf * (J.get("chest", Vector2(0, -110)) as Vector2)
	draw_texture_rect(g, Rect2(c - Vector2(110, 120), Vector2(220, 240)), false, Color(0.3, 1.0, 0.5, 0.14 * life))


func _head() -> void:
	var C: Vector2 = J["chest"]
	var H: Vector2 = J["head"]
	var hu: Vector2 = J["head_up"]
	var hf := Vector2(-hu.y, hu.x)
	var r: float = head_r
	cap(C + J["up"] * 2.0, H - hu * r * 0.6, 6.5, 6.0, ABIN_SKIN)
	draw_profile_head(H, hu, hf, r, ABIN_SKIN, ABIN_DK, 1.05, true, 0.55)
	if outline_pass:
		return
	var Pf := func(x: float, y: float) -> Vector2: return H + hf * x * r + hu * y * r
	# crestas del cráneo y herida en la sien
	draw_polyline(PackedVector2Array([Pf.call(-0.5, 0.95), Pf.call(0.1, 1.08), Pf.call(0.55, 0.92)]), shade(ABIN_DK), 2.0, true)
	draw_polyline(PackedVector2Array([Pf.call(-0.7, 0.7), Pf.call(-0.2, 0.86), Pf.call(0.3, 0.8)]), Color(shade(ABIN_DK), 0.7), 1.6, true)
	draw_circle(Pf.call(0.3, 0.45), r * 0.22, Color(0.3, 0.02, 0.1, 0.55))
