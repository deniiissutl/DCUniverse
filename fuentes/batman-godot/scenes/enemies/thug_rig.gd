class_name ThugRig
extends RigBase
## Matones de Oswald Cobblepot en el East End: chaquetas gastadas, capuchas, gorros,
## pañuelos rojo oscuro. Variantes: callejero, acorazado (chaleco) y armado.

var kind: int = 0          # 0 matón, 1 acorazado, 2 armado
var jacket: Color = Color("#3a2f2a")
var pants: Color = Color("#1c1f25")
var skin: Color = Color("#8a6a55")
var hat: int = 0           # 0 nada, 1 gorro, 2 gorra, 3 capucha
var bandana: bool = false
var has_gun: bool = false
var lying: bool = false
## Arma cuerpo a cuerpo: "", "knife" (navaja), "pipe" (tubería) o "bat" (bate).
var weapon: String = ""


func setup(kind_: int, seed_: int) -> void:
	kind = kind_
	var r := RandomNumberGenerator.new()
	r.seed = seed_
	var jackets := [Color("#3b302a"), Color("#2b3340"), Color("#3d3a2c"), Color("#2e2b30"), Color("#3a2424")]
	var skins := [Color("#8a6a55"), Color("#6e5444"), Color("#a07e66"), Color("#5a4236"), Color("#93735d")]
	jacket = jackets[r.randi() % jackets.size()]
	skin = skins[r.randi() % skins.size()]
	pants = Color("#1b1e24").lerp(Color("#25262b"), r.randf())
	hat = r.randi() % 4
	bandana = r.randf() < 0.45
	torso_len = 54.0
	neck_len = 8.0
	head_r = 13.0
	upper_arm = 31.0
	fore_arm = 29.0
	thigh = 42.0
	shin = 42.0
	if kind == 1:
		size_mul = 1.2
		torso_len = 58.0
		jacket = Color("#2a2d33")
		hat = 0
	if kind == 2:
		has_gun = true


func _draw_body() -> void:
	var P: Vector2 = J["pelvis"]
	var C: Vector2 = J["chest"]
	var H: Vector2 = J["head"]
	var u: Vector2 = J["up"]
	var f: Vector2 = J["fwd"]
	var hu: Vector2 = J["head_up"]
	var hf: Vector2 = Vector2(-hu.y, hu.x)
	var S: Vector2 = J["shoulder"]
	var wide: float = 1.35 if kind == 1 else 1.0

	_arm(S, J["l_elbow"], J["l_hand"], true, false)
	_leg(P, J["l_knee"], J["l_foot"], true)

	var tl: float = (C - P).length()
	var torso := PackedVector2Array([
		P - f * 14.0 * wide, P + f * 13.0 * wide,
		P + u * tl * 0.36 + f * 15.0 * wide, C - u * tl * 0.2 + f * 19.0 * wide,
		C - u * 1.0 + f * 17.0 * wide, C + u * 6.0 + f * 9.0,
		C + u * 8.5 - f * 3.0, C + u * 5.0 - f * 15.0 * wide,
		C - u * 8.0 - f * 19.0 * wide, P + u * tl * 0.42 - f * 16.0 * wide,
	])
	poly(torso, jacket)
	if not outline_pass:
		line(C + u * 4.0, P + u * 4.0 + f * 2.0, jacket.darkened(0.35), 2.0)
		if kind == 1:
			var vest := PackedVector2Array([
				P + u * 10.0 - f * 15.0, P + u * 10.0 + f * 16.0,
				C - u * 3.0 + f * 19.0, C + u * 2.0 - f * 19.0,
			])
			poly(vest, Color("#3a3f2e"))
			line(C - u * 2.0 + f * 12.0, P + u * 12.0 + f * 12.0, Color("#55583f"), 3.0)
			line(C - u * 2.0 - f * 12.0, P + u * 12.0 - f * 12.0, Color("#55583f"), 3.0)
		else:
			# capucha caída en la espalda
			circ(C + u * 2.0 - f * 12.0, 9.0, jacket.darkened(0.15))
	cap(P + u * 2.0 - f * 13.0 * wide, P + u * 2.0 + f * 13.0 * wide, 4.0, 4.0, Color("#15171b"))

	_leg(P, J["r_knee"], J["r_foot"], false)

	# cuello y cabeza de perfil (mandíbula ancha de matón)
	cap(C + u * 2.0, H - hu * head_r * 0.55 - hf * head_r * 0.1, head_r * 0.42, head_r * 0.36, skin.darkened(0.12))
	draw_profile_head(H, hu, hf, head_r, skin, Color("#17120f"), 1.18 if kind == 1 else 1.08)
	if not outline_pass:
		# barba de tres días
		var st := PackedVector2Array([H + hf * 0.2 * head_r - hu * 0.3 * head_r, H + hf * 0.98 * head_r - hu * 0.42 * head_r,
			H + hf * 1.05 * head_r - hu * 0.78 * head_r, H + hf * 0.55 * head_r - hu * 0.95 * head_r, H - hf * 0.1 * head_r - hu * 0.55 * head_r])
		draw_colored_polygon(st, shade(Color(0.1, 0.08, 0.07, 0.32)))
		if hat == 0 or hat == 2:
			draw_hair(H, hu, hf, head_r, "buzz", Color("#15110e"))
		if bandana:
			var b := PackedVector2Array([
				H + hf * 14.0 - hu * 1.0, H + hf * 12.0 - hu * 12.0,
				H - hf * 6.0 - hu * 12.0, H - hf * 8.0 - hu * 2.0,
			])
			poly(b, Color("#5a1414"))
		match hat:
			1:
				var beanie := PackedVector2Array([
					H - hf * 14.0 + hu * 2.0, H + hf * 13.0 + hu * 4.0,
					H + hf * 7.0 + hu * 15.0, H - hf * 9.0 + hu * 14.0,
				])
				poly(beanie, Color("#1d2128"))
			2:
				poly(PackedVector2Array([H - hf * 13.0 + hu * 3.0, H + hf * 11.0 + hu * 5.0, H + hf * 6.0 + hu * 14.0, H - hf * 11.0 + hu * 12.0]), Color("#22262e"))
				poly(PackedVector2Array([H + hf * 9.0 + hu * 5.0, H + hf * 24.0 + hu * 2.0, H + hf * 22.0 + hu * 5.5, H + hf * 9.0 + hu * 8.0]), Color("#1a1d23"))
			3:
				var hood := PackedVector2Array([
					H - hf * 15.0 - hu * 8.0, H - hf * 14.0 + hu * 8.0,
					H + hf * 3.0 + hu * 16.0, H + hf * 12.0 + hu * 8.0,
				])
				poly(hood, jacket.darkened(0.1))
	_arm(S, J["r_elbow"], J["r_hand"], false, has_gun)


func _arm(s: Vector2, e: Vector2, h: Vector2, back: bool, gun: bool) -> void:
	var col: Color = jacket.darkened(0.4) if back else jacket
	var w: float = 1.25 if kind == 1 else 1.0
	cap(s, e, 8.5 * w, 7.5 * w, col)
	cap(e, h, 7.5 * w, 6.5 * w, col)
	var hd: Vector2 = (h - e).normalized() if (h - e).length_squared() > 0.01 else Vector2.DOWN
	draw_hand(h, hd, 5.8 * w, skin.darkened(0.35) if back else skin)
	if gun and not outline_pass:
		var d: Vector2 = (h - e).normalized()
		var n: Vector2 = d.orthogonal()
		var g1: Vector2 = h + d * 2.0
		var gun_pts := PackedVector2Array([g1 - n * 3.0, g1 + d * 22.0 - n * 3.0, g1 + d * 22.0 + n * 3.0, g1 + n * 3.0])
		poly(gun_pts, Color("#0e0e10"))
		poly(PackedVector2Array([g1 + n * 2.0, g1 + n * 2.0 + d * 6.0, g1 + n * 11.0 + d * 4.0, g1 + n * 11.0 - d * 1.0]), Color("#151518"))
	elif weapon != "" and not back and not outline_pass and not lying:
		_draw_weapon(h, (h - e).normalized())


## Navaja, tubería o bate empuñados en la mano delantera.
func _draw_weapon(h: Vector2, d: Vector2) -> void:
	var n: Vector2 = d.orthogonal()
	match weapon:
		"knife":
			draw_line(h - d * 6.0, h + d * 2.0, shade(Color("#1a1512")), 5.0, true)
			poly(PackedVector2Array([h + d * 3.0 - n * 2.5, h + d * 24.0, h + d * 3.0 + n * 2.0]), Color("#b9c2ca"))
		"pipe":
			draw_line(h - d * 14.0, h + d * 58.0, shade(Color("#4a4f57")), 6.0, true)
			draw_line(h - d * 14.0, h + d * 58.0, shade(Color(0.75, 0.8, 0.85, 0.35)), 1.5, true)
			draw_circle(h + d * 58.0, 4.5, shade(Color("#3a3e45")))
		"bat":
			poly(PackedVector2Array([h - d * 10.0 - n * 2.5, h + d * 62.0 - n * 5.5, h + d * 66.0, h + d * 62.0 + n * 5.5, h - d * 10.0 + n * 2.5]), Color("#6b4a2e"))
			draw_line(h - d * 10.0, h + d * 4.0, shade(Color("#1a1512")), 6.0, true)


func _leg(p: Vector2, k: Vector2, ft: Vector2, back: bool) -> void:
	var col: Color = pants.darkened(0.4) if back else pants
	var w: float = 1.2 if kind == 1 else 1.0
	cap(p, k, 10.0 * w, 8.0 * w, col)
	cap(k, ft + (k - ft).normalized() * 5.0, 8.0 * w, 7.0 * w, col)
	# botas de trabajo
	draw_shoe(ft, Color("#17140f") if not back else Color("#0e0c0a"), 1.05)
