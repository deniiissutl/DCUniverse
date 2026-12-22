class_name AbinRig
extends HalRig
## Abin Sur, Green Lantern del Sector 2814 (Capítulo 1): uniforme del Cuerpo,
## piel magenta, cráneo calvo con crestas y sin antifaz. Herido de muerte:
## respira con dificultad y el brillo del anillo se va apagando.
## Piezas PNG propias en `assets/art/abin_sur/` (`herramientas/lanterns_piezas.py`) sobre los
## huesos de Hal; sin ellas, vuelve al dibujo vectorial.

const ABIN_SKIN := Color("#b8466a")
const ABIN_DK := Color("#7c2445")

## Poses de su escena (Capítulo 1), sentado en el suelo contra el casco de la nave: la cadera
## y los talones apoyan a la vez (pierna de atrás estirada, rodilla de delante levantada).
const POSES := {
	"sentado": {"lean": -0.38, "head": 0.25, "l_sh": 0.25, "l_el": 0.95, "r_sh": 0.6, "r_el": 1.6, "l_hip": 1.5, "l_knee": 0.1, "r_hip": 2.2, "r_knee": 1.75, "drop": 0.0},
	"ofrece": {"lean": -0.3, "head": 0.15, "l_sh": 0.25, "l_el": 0.8, "r_sh": 1.55, "r_el": 0.25, "l_hip": 1.5, "l_knee": 0.1, "r_hip": 2.2, "r_knee": 1.75, "drop": 0.0},
	"muere": {"lean": -0.55, "head": 0.7, "l_sh": -0.08, "l_el": 0.0, "r_sh": 1.2, "r_el": 0.1, "l_hip": 1.5, "l_knee": 0.1, "r_hip": 1.5, "r_knee": 0.12, "drop": 0.0},
}

## 0..1 fuerza vital: con 0 el anillo ya no brilla.
var life: float = 1.0


func _init() -> void:
	super()
	piezas = PiezasLanterns.ANCLAS.has("abin_sur") and RigBase.sprite("res://assets/art/abin_sur/torso.png") != null
	head_r = 15.5
	if piezas:
		carpeta = "abin_sur"
		anclas_propias = PiezasLanterns.ANCLAS["abin_sur"]
		head_r = 15.0
	cull_offscreen = false


func _update_extra(delta: float) -> void:
	aura = life  # el halo de las piezas se apaga con él
	super(delta)
	if _halo != null and _halo.visible:
		return
	outline.a = (0.12 + 0.05 * sin(_t * 2.0)) * life


func _draw_back_layer() -> void:
	var g: Texture2D = RigBase.sprite("res://assets/art/glow.png")
	if g == null or life <= 0.01:
		return
	var c: Vector2 = body_xf * (J.get("chest", Vector2(0, -110)) as Vector2)
	draw_texture_rect(g, Rect2(c - Vector2(110, 120), Vector2(220, 240)), false, Color(0.3, 1.0, 0.5, 0.14 * life))


func _head() -> void:
	if piezas and not outline_pass:
		super()
		return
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
