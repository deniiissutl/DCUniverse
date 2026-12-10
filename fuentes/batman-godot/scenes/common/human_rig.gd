class_name HumanRig
extends ThugRig
## Esqueleto vectorial para personajes con nombre propio (sin traje de Batman):
## Bruce Wayne niño (1990) y joven (entrenamiento), Thomas y Martha Wayne,
## Joe Chill, Henri Ducard / Ra's al Ghul y los discípulos de la Liga.
## Hereda de ThugRig para que EnemyAI (Thug) pueda usarlo sin cambios de tipo.
## Incluye la biblioteca de poses compartida por cinemáticas y actores.

const LOOKS := {
	"bruce_child": {"size": 0.74, "skin": "#dcb59a", "hair": "#2a1d15", "hair_style": "boy", "top": "#1f2a44", "top_style": "blazer",
		"shirt": "#e8e6e0", "pants": "#2b2d33", "head": 18.0, "torso": 42.0, "thigh": 33.0, "shin": 33.0, "uarm": 24.0, "farm": 22.0},
	"bruce_training": {"size": 1.06, "skin": "#c09478", "hair": "#1e1612", "hair_style": "short", "top": "#1b1d22", "top_style": "wrap",
		"pants": "#22242a", "wraps": "#6b6358", "stubble": true},
	"thomas": {"size": 1.04, "skin": "#d2a98a", "hair": "#2c2219", "hair_style": "parted", "top": "#24262d", "top_style": "overcoat",
		"shirt": "#e8e6e0", "tie": "#5a1a1a", "pants": "#1c1d22", "mustache": true},
	"martha": {"size": 0.95, "skin": "#e2bea4", "hair": "#5a3020", "hair_style": "updo", "top": "#3b2531", "top_style": "coat_long",
		"pants": "#2a1c24", "pearls": true, "legs": "skirt"},
	"chill": {"size": 1.0, "skin": "#b08a70", "hair": "#2a2420", "hair_style": "cap", "top": "#3b3428", "top_style": "trench",
		"pants": "#23221f", "stubble": true, "gun": true},
	"ducard": {"size": 1.04, "skin": "#a8846a", "hair": "#1a1716", "hair_style": "slick", "top": "#16181c", "top_style": "robe",
		"sash": "#2f4a3a", "pants": "#141518", "beard": true, "sword": true, "gaunt": true},
	# Capítulo 2 — Gotham, 2012. Bruce Wayne: 30 años, 1,96 m.
	"bruce_suit": {"size": 1.12, "skin": "#c09478", "hair": "#1e1612", "hair_style": "slick", "top": "#15181f", "top_style": "overcoat",
		"shirt": "#d8dbe0", "tie": "#1d2333", "pants": "#15171c"},
	"bruce_civil": {"size": 1.12, "skin": "#c09478", "hair": "#1e1612", "hair_style": "short", "top": "#0d0f13", "top_style": "coat_long",
		"shirt": "#14161a", "pants": "#121418", "gloves": "#0a0b0d", "stubble": true, "beanie": true, "scar": true},
	# Capítulo 3: Lucius Fox (54 años) y personal de la Torre Wayne
	"lucius": {"size": 1.0, "skin": "#5b3f2f", "hair": "#9c9a96", "hair_style": "buzz", "top": "#2c2f36", "top_style": "blazer",
		"shirt": "#dcdfe3", "tie": "#4a1c24", "pants": "#25272d", "mustache": true, "goatee": true, "glasses": true},
	"executive": {"size": 1.0, "skin": "#c69c80", "hair": "#4a4038", "hair_style": "parted", "top": "#30343c", "top_style": "blazer",
		"shirt": "#e6e8ec", "tie": "#1d2a44", "pants": "#22252b"},
	"executive_f": {"size": 0.94, "skin": "#d9b49a", "hair": "#2c1d16", "hair_style": "updo", "top": "#2a2d35", "top_style": "blazer",
		"shirt": "#e6e8ec", "pants": "#22252b", "legs": "skirt"},
	"scientist": {"size": 0.98, "skin": "#b98d70", "hair": "#2a2420", "hair_style": "short", "top": "#d6dadf", "top_style": "coat_long",
		"shirt": "#8fa0b4", "pants": "#2b2f36", "glasses": true},
	"alfred": {"size": 0.98, "skin": "#d8b49a", "hair": "#8d8d8d", "hair_style": "parted", "top": "#111317", "top_style": "overcoat",
		"shirt": "#ecebe6", "tie": "#111317", "pants": "#121318", "gaunt": true, "mustache": false},
	"civilian_m": {"size": 1.0, "skin": "#b88a6c", "hair": "#2a201a", "hair_style": "short", "top": "#3a3f4a", "top_style": "trench",
		"pants": "#22252c"},
	"civilian_f": {"size": 0.93, "skin": "#d8b098", "hair": "#3a2418", "hair_style": "updo", "top": "#4a2f3a", "top_style": "coat_long",
		"pants": "#2a1c24", "legs": "skirt"},
	"informant": {"size": 0.96, "skin": "#a07e66", "hair": "#1e1a17", "hair_style": "hood", "top": "#2b3340", "top_style": "trench",
		"pants": "#1d2027", "stubble": true},
	"atracador": {"size": 1.0, "skin": "#9a785f", "hair": "#191614", "hair_style": "cap", "top": "#24272d", "top_style": "trench",
		"pants": "#18191d", "stubble": true, "gun": true},
	"gcpd": {"size": 1.02, "skin": "#b48b70", "hair": "#1d2a44", "hair_style": "cap", "top": "#1b2a4a", "top_style": "blazer",
		"shirt": "#c8ccd4", "tie": "#0f1626", "pants": "#151d30"},
	# Oswald Cobblepot / El Pingüino (59 años), estética Arkham: bajo y corpulento,
	# calvo con mechones negros engominados en la nuca, nariz ganchuda, monóculo
	# grueso, abrigo pesado hasta los tobillos con cuello y ribete de piel sobre el
	# esmoquin (chaleco de brocado desabrochado, pajarita), guantes sin dedos,
	# boquilla de marfil y paraguas trucado con virolas de acero
	"cobblepot": {"size": 0.9, "skin": "#d8bfa9", "hair": "#16151a", "hair_style": "bald_sides", "top": "#121318", "top_style": "overcoat",
		"shirt": "#e8e3d6", "bowtie": true, "pants": "#121318", "girth": 1.36, "fur": "#4a4540", "fur_trim": true, "umbrella": true,
		"monocle": true, "holder": true, "beak": true, "vest": "#3b2630", "coat_drop": 34.0, "gloves": "#26221f",
		"torso": 54.0, "thigh": 39.0, "shin": 38.0, "jaw": 1.12},
	# Jim Gordon (36 años), estética Arkham: robusto, gabardina clásica de cuello
	# alzado con charreteras y cinturón, placa dorada del GCPD, gafas de pasta,
	# bigote espeso y pelo castaño rojizo con canas prematuras en las sienes
	"gordon": {"size": 1.04, "skin": "#d2a68a", "hair": "#5a3824", "hair_style": "slick", "top": "#7a6a4c", "top_style": "trench",
		"shirt": "#aab6be", "tie": "#3b1e1e", "pants": "#2e2a24", "mustache": true, "thick_mustache": true, "browline": true,
		"gray_temple": "#a39c92", "badge": true, "epaulettes": true, "collar_up": true, "coat_drop": 26.0, "girth": 1.14, "jaw": 1.12},
	# Edward Nygma / Enygma (41 años): mezcla del diseño Arkham y del actor de
	# referencia. Delgado y alto, bombín verde, traje verde apagado con «?»
	# dorados, corbata violeta, gafas rectangulares y pelo castaño despeinado.
	"nygma": {"size": 1.02, "skin": "#dcbea8", "hair": "#3a281c", "hair_style": "bowler", "top": "#344d38", "top_style": "blazer",
		"shirt": "#7f9482", "tie": "#2b2338", "pants": "#22302a", "glasses": true, "gaunt": true, "qmarks": true, "stubble": true},
	"league": {"size": 1.0, "skin": "#9c7a62", "hair": "#0e0f12", "hair_style": "hood", "top": "#121316", "top_style": "robe",
		"sash": "#3a1a1a", "pants": "#111214", "mask": true},
}

var look_id: String = "thomas"
var L: Dictionary = {}
var pearls_broken: bool = false
## Herida de bala en el hombro izquierdo (Capítulo 2): mancha de sangre que crece.
var wound: float = 0.0
var sword_out: bool = true
## Paraguas trucado de Cobblepot: 0 cerrado (bastón / cañón), 1 abierto (escudo).
var umbrella_open: float = 0.0
## Fogonazo del cañón oculto en la punta del paraguas.
var umbrella_flash: float = 0.0
## El paraguas trucado partido en el remate final: ya no se dibuja.
var umbrella_broken: bool = false


func setup(kind_: int, seed_: int) -> void:
	kind = kind_
	apply_look(look_id)


func apply_look(id: String) -> void:
	look_id = id
	L = LOOKS.get(id, LOOKS["thomas"])
	size_mul = float(L.get("size", 1.0))
	head_r = float(L.get("head", 14.5))
	torso_len = float(L.get("torso", 58.0))
	thigh = float(L.get("thigh", 46.0))
	shin = float(L.get("shin", 46.0))
	upper_arm = float(L.get("uarm", 33.0))
	fore_arm = float(L.get("farm", 31.0))
	neck_len = 8.0
	jacket = Color(L.get("top", "#24262d"))
	pants = Color(L.get("pants", "#1c1d22"))
	skin = Color(L.get("skin", "#c8a080"))
	has_gun = bool(L.get("gun", false))
	hat = 0
	bandana = false


func _c(key: String, def: String = "#000000") -> Color:
	return Color(L.get(key, def))


func _draw_body() -> void:
	if L.is_empty():
		apply_look(look_id)
	var P: Vector2 = J["pelvis"]
	var C: Vector2 = J["chest"]
	var H: Vector2 = J["head"]
	var u: Vector2 = J["up"]
	var f: Vector2 = J["fwd"]
	var hu: Vector2 = J["head_up"]
	var hf: Vector2 = Vector2(-hu.y, hu.x)
	var S: Vector2 = J["shoulder"]
	var style: String = L.get("top_style", "blazer")
	var slim: float = (0.86 if L.get("gaunt", false) or look_id == "martha" else 1.0) * float(L.get("girth", 1.0))

	_harm(S, J["l_elbow"], J["l_hand"], true)
	_hleg(P, J["l_knee"], J["l_foot"], true)
	_hleg(P, J["r_knee"], J["r_foot"], false)

	# faldones de abrigo / túnica (cubren los muslos)
	if style in ["overcoat", "trench", "robe", "coat_long"] or L.get("legs", "") == "skirt":
		var lk: Vector2 = J["l_knee"]
		var rk: Vector2 = J["r_knee"]
		var drop: float = float(L.get("coat_drop", 34.0 if style == "robe" else 18.0))
		var back_k: Vector2 = (lk if lk.x < rk.x else rk) + Vector2(-10, drop)
		var front_k: Vector2 = (rk if rk.x >= lk.x else lk) + Vector2(10, drop)
		var tails := PackedVector2Array([P - f * 16.0 * slim + u * 6.0, P + f * 16.0 * slim + u * 6.0, front_k, back_k])
		poly(tails, jacket.darkened(0.08))
		if not outline_pass:
			line(P + u * 4.0, (back_k + front_k) * 0.5, jacket.darkened(0.3), 1.5)
			if L.get("fur_trim", false):
				# ribete de piel en el borde delantero del abrigo
				var fur_c: Color = _c("fur")
				cap(P + f * 15.0 * slim + u * 6.0, front_k + Vector2(-2, -2), 3.6, 2.6, fur_c.darkened(0.1))

	# torso: cintura, pecho, hombros redondeados y espalda
	var tl: float = (C - P).length()
	var torso := PackedVector2Array([
		P - f * 14.0 * slim, P + f * 13.0 * slim,
		P + u * tl * 0.38 + f * 13.5 * slim, C - u * tl * 0.22 + f * 17.5 * slim,
		C - u * 1.0 + f * 16.0 * slim, C + u * 6.0 + f * 9.0,
		C + u * 8.5 - f * 3.0, C + u * 5.0 - f * 14.0,
		C - u * 8.0 - f * 18.0 * slim, P + u * tl * 0.42 - f * 15.5 * slim,
	])
	poly(torso, jacket)
	if not outline_pass:
		match style:
			"blazer", "overcoat", "trench", "coat_long":
				# camisa y solapas
				if L.has("shirt"):
					poly(PackedVector2Array([C + u * 5.0 + f * 6.0, C + u * 5.0 - f * 2.0, C - u * 14.0 + f * 9.0]), _c("shirt"))
				if L.has("tie"):
					line(C + u * 3.0 + f * 5.0, C - u * 18.0 + f * 8.0, shade(_c("tie")), 3.0)
				line(C + u * 5.0 + f * 9.0, P + u * 14.0 + f * 13.0, jacket.darkened(0.35), 2.0)
				if style == "trench":
					cap(P + u * 6.0 - f * 13.0, P + u * 6.0 + f * 14.0, 3.5, 3.5, jacket.darkened(0.25))
			"wrap":
				# túnica cruzada de entrenamiento con vendas
				line(C + u * 5.0 - f * 10.0, P + u * 8.0 + f * 12.0, jacket.lightened(0.12), 2.5)
				cap(P + u * 4.0 - f * 13.0, P + u * 4.0 + f * 14.0, 4.0, 4.0, _c("wraps"))
			"robe":
				line(C + u * 5.0 - f * 12.0, P + u * 6.0 + f * 13.0, jacket.lightened(0.1), 2.0)
				cap(P + u * 5.0 - f * 14.0, P + u * 5.0 + f * 15.0, 4.5, 4.5, _c("sash", "#333333"))
	if not outline_pass and L.has("vest"):
		# chaleco de brocado desabrochado con leontina dorada
		var vest := PackedVector2Array([C + u * 2.0 + f * 9.0, C - u * 8.0 + f * 14.5 * slim, P + u * 12.0 + f * 13.5 * slim, P + u * 6.0 + f * 8.0])
		poly(vest, _c("vest"))
		for i in 3:
			draw_circle(C - u * (8.0 + i * 7.0) + f * (12.0 * slim), 1.0, shade(Color(0.79, 0.64, 0.3, 0.55)))
		draw_line(C - u * 16.0 + f * 12.0 * slim, P + u * 16.0 + f * 9.0, shade(Color("#C9A24B")), 1.2, true)
	if not outline_pass and L.get("collar_up", false):
		# cuello de la gabardina alzado detrás de la nuca
		var back_n: Vector2 = C + u * 6.0 - f * 6.0
		poly(PackedVector2Array([back_n - f * 6.0, back_n + u * 14.0 - f * 4.0, back_n + u * 16.0 + f * 3.0, back_n + f * 6.0]), jacket.darkened(0.18))
		line(back_n + u * 14.0 - f * 4.0, back_n + u * 16.0 + f * 3.0, Color(0.56, 0.7, 0.77, 0.6), 1.2)
	if not outline_pass and L.get("epaulettes", false):
		cap(C + u * 6.0 - f * 12.0, C + u * 5.0 + f * 6.0, 2.6, 2.4, jacket.darkened(0.12))
		draw_circle(C + u * 5.5 + f * 4.0, 1.4, shade(Color("#2a241c")))
	if not outline_pass and style == "trench":
		# hebilla del cinturón y placa dorada del GCPD
		var bk: Vector2 = P + u * 6.0 + f * 12.0
		draw_rect(Rect2(bk - Vector2(3, 3), Vector2(6, 6)), shade(Color("#3a3226")), false, 1.4)
		if L.get("badge", false):
			var bd: Vector2 = P + u * 6.0 + f * 4.0
			draw_colored_polygon(PackedVector2Array([bd + u * 4.0 - f * 3.0, bd + u * 5.0, bd + u * 4.0 + f * 3.0, bd - u * 1.0 + f * 3.0,
				bd - u * 4.0, bd - u * 1.0 - f * 3.0]), shade(Color("#C9A24B")))
			draw_circle(bd + u * 1.0, 1.1, shade(Color("#7a5a20")))
		for i in 2:
			draw_circle(C - u * (6.0 + i * 12.0) + f * 14.0 * slim, 1.3, shade(Color("#2a241c")))
	if not outline_pass and L.has("fur"):
		# cuello de piel del abrigo de Cobblepot: vuelta sobre los hombros y ribete delantero
		var fur: Color = _c("fur")
		for i in 9:
			var k: float = float(i) / 8.0
			circ(C + u * (7.0 - k * 5.0) - f * (20.0 * slim) + f * (38.0 * slim) * k, 7.6 + 2.0 * sin(k * 11.0), fur.darkened(0.12 * (i % 2)))
		# mechones sueltos del cuello de piel
		for i in 10:
			var k3: float = float(i) / 9.0
			var c0: Vector2 = C + u * (12.0 - k3 * 3.0) - f * (20.0 * slim) + f * (38.0 * slim) * k3
			draw_line(c0, c0 + u * 3.5 + f * (sin(i * 2.1) * 3.0), shade(fur.lightened(0.15)), 1.4, true)
		cap(C + f * 15.0 * slim, P + u * 10.0 + f * 15.0 * slim, 5.0, 3.5, fur.darkened(0.1))
	if not outline_pass and L.get("qmarks", false):
		# «?» dorados estampados en la chaqueta de Enygma
		for i in 3:
			var q0: Vector2 = C - u * (10.0 + i * 13.0) + f * (8.0 - i * 6.0) * slim
			var qa := PackedVector2Array([q0 + u * 2.0 - f * 2.0, q0 + u * 4.0, q0 + u * 2.5 + f * 2.2, q0 + f * 0.6, q0 - u * 2.0 + f * 0.4])
			draw_polyline(qa, shade(Color(0.79, 0.63, 0.29, 0.8)), 1.0, true)
			draw_circle(q0 - u * 3.6 + f * 0.4, 0.8, shade(Color(0.79, 0.63, 0.29, 0.8)))
	if not outline_pass and L.get("bowtie", false):
		var bt: Vector2 = C + u * 3.0 + f * 9.0
		poly(PackedVector2Array([bt, bt + u * 4.0 + f * 5.0, bt - u * 4.0 + f * 5.0]), Color("#0b0b0e"))
		poly(PackedVector2Array([bt, bt + u * 4.0 - f * 5.0, bt - u * 4.0 - f * 5.0]), Color("#0b0b0e"))
	# collar de perlas de Martha
	if L.get("pearls", false) and not pearls_broken and not outline_pass:
		for i in 9:
			var a: float = -0.9 + i * 0.225
			var p: Vector2 = C + u * 2.0 + f * (sin(a) * 9.0 + 3.0) - u * (cos(a) * 6.0)
			draw_circle(p, 2.1, shade(Color("#f1ece0")))

	# cuello y cabeza
	cap(C + u * 2.0, H - hu * head_r * 0.55 - hf * head_r * 0.12, head_r * 0.34, head_r * 0.3, skin.darkened(0.12))
	if style in ["overcoat", "trench", "coat_long", "blazer"] and not outline_pass:
		# cuello de la camisa / solapa alrededor del cuello
		poly(PackedVector2Array([C + u * 9.0 - f * 7.0, C + u * 10.0 + f * 5.0, C + u * 1.0 + f * 9.0, C - u * 1.0 - f * 9.0]), _c("shirt", "#000000") if L.has("shirt") else jacket.darkened(0.1))
	_hhead(H, hu, hf)
	_harm(S, J["r_elbow"], J["r_hand"], false)


func _hhead(H: Vector2, hu: Vector2, hf: Vector2) -> void:
	var hs: String = L.get("hair_style", "short")
	var hair: Color = _c("hair", "#222222")
	var r: float = head_r
	var jaw: float = float(L.get("jaw", 1.0))
	if look_id.begins_with("bruce_") and look_id != "bruce_child":
		jaw = 1.12    # mandíbula cuadrada de Bruce Wayne
	elif look_id == "bruce_child" or look_id == "martha" or look_id == "civilian_f":
		jaw = 0.88
	var gaunt: bool = bool(L.get("gaunt", false))
	soft_face = look_id in ["martha", "civilian_f", "bruce_child"]
	draw_profile_head(H, hu, hf, r, skin, hair.darkened(0.2), jaw, gaunt)
	if outline_pass:
		return
	var F := func(x: float, y: float) -> Vector2: return H + hf * x * r + hu * y * r
	if L.get("stubble", false):
		var st := PackedVector2Array([F.call(0.2, -0.3), F.call(0.98, -0.42), F.call(0.98 * jaw, -0.75), F.call(0.55, -0.92), F.call(0.1, -0.8), F.call(-0.1, -0.5)])
		draw_colored_polygon(st, shade(Color(0.12, 0.1, 0.09, 0.3)))
	if L.get("beak", false):
		# nariz larga y ganchuda del Pingüino
		poly(PackedVector2Array([F.call(0.86, 0.26), F.call(1.18, 0.08), F.call(1.42, -0.12), F.call(1.36, -0.24), F.call(1.16, -0.22),
			F.call(1.0, -0.16), F.call(0.9, -0.08)]), skin.darkened(0.04))
		draw_line(F.call(0.9, 0.22), F.call(1.36, -0.1), shade(Color(1.0, 0.92, 0.84, 0.35)), maxf(1.0, r * 0.07), true)
		draw_circle(F.call(1.08, -0.2), maxf(1.0, r * 0.06), shade(skin.darkened(0.45)))
	if L.get("mustache", false):
		if L.get("thick_mustache", false):
			poly(PackedVector2Array([F.call(0.74, -0.24), F.call(1.08, -0.2), F.call(1.12, -0.32), F.call(1.02, -0.44), F.call(0.8, -0.42)]), hair.lightened(0.04))
			draw_line(F.call(0.8, -0.3), F.call(1.04, -0.3), shade(Color(0.64, 0.6, 0.55, 0.5)), 1.0, true)
		else:
			draw_line(F.call(0.82, -0.33), F.call(1.1, -0.36), shade(hair), maxf(2.5, r * 0.18), true)
	if L.get("goatee", false):
		poly(PackedVector2Array([F.call(0.62, -0.62), F.call(1.0, -0.6), F.call(0.98, -0.92), F.call(0.7, -0.98)]), hair)
	if L.get("browline", false):
		# gafas de pasta: barra superior gruesa y oscura, cristal con reflejo
		draw_circle(F.call(0.78, 0.16), r * 0.22, Color(0.8, 0.88, 0.95, 0.14))
		draw_arc(F.call(0.78, 0.16), r * 0.22, 0.2, PI - 0.2, 12, shade(Color("#9aa2a8")), maxf(1.0, r * 0.05), true)
		draw_line(F.call(0.56, 0.3), F.call(1.0, 0.3), shade(Color("#1d140e")), maxf(2.0, r * 0.13), true)
		draw_line(F.call(0.56, 0.28), F.call(-0.14, 0.18), shade(Color("#1d140e")), maxf(1.2, r * 0.07), true)
		draw_line(F.call(0.7, 0.12), F.call(0.82, 0.22), Color(1, 1, 1, 0.45), 1.0, true)
	if L.get("glasses", false):
		# gafas de montura fina (las de Enygma, con cristal violeta y reflejo verde)
		if look_id == "nygma":
			draw_rect(Rect2(F.call(0.56, 0.32), F.call(0.98, 0.08) - F.call(0.56, 0.32)).abs(), Color(0.45, 0.3, 0.65, 0.35))
			draw_line(F.call(0.62, 0.26), F.call(0.76, 0.12), Color(0.25, 1.0, 0.55, 0.7), 1.0, true)
		draw_arc(F.call(0.74, 0.2), r * 0.2, 0.0, TAU, 14, shade(Color("#c8c2b4")), maxf(1.0, r * 0.06), true)
		draw_line(F.call(0.54, 0.24), F.call(-0.12, 0.12), shade(Color("#c8c2b4")), maxf(1.0, r * 0.05), true)
	if L.get("beard", false):
		poly(PackedVector2Array([F.call(0.3, -0.35), F.call(1.0, -0.5), F.call(0.98, -0.85), F.call(0.6, -1.3), F.call(0.25, -0.95)]), Color("#2a2522"))
	if L.get("scar", false):
		# cicatriz falsa de látex en la mejilla (disfraz de la primera noche)
		var s0: Vector2 = F.call(0.42, 0.02)
		var s1: Vector2 = F.call(0.78, -0.5)
		draw_line(s0, s1, shade(Color("#8e5a52")), maxf(1.6, r * 0.11), true)
		draw_line(s0 + hu * 0.8, s1 + hu * 0.8, shade(Color(0.95, 0.75, 0.68, 0.5)), maxf(0.8, r * 0.04), true)
		for i in 3:
			var m: Vector2 = s0.lerp(s1, 0.25 + i * 0.25)
			var n: Vector2 = (s1 - s0).orthogonal().normalized() * r * 0.1
			draw_line(m - n, m + n, shade(Color("#6e403a")), maxf(1.0, r * 0.05), true)
	if L.get("beanie", false):
		# gorro de lana oscuro calado hasta las cejas: tapa el pelo por completo
		var wool: Color = Color("#16181c")
		var dome := PackedVector2Array()
		var a0: float = 0.42
		var a1: float = PI + 0.1
		for i in 15:
			var a: float = lerpf(a0, a1, float(i) / 14.0)
			var rr: float = r * (1.12 + 0.05 * sin(a))
			dome.append(H + hf * cos(a) * rr + hu * sin(a) * rr)
		dome.append(F.call(-1.12, -0.12))
		dome.append(F.call(1.08, 0.32))
		poly(dome, wool)
		# vuelta del gorro y textura de punto
		var b0: Vector2 = F.call(1.1, 0.4)
		var b1: Vector2 = F.call(-1.14, 0.02)
		draw_line(b0, b1, shade(wool.lightened(0.07)), maxf(3.0, r * 0.3), true)
		for i in 6:
			var k: float = float(i + 1) / 7.0
			var p0: Vector2 = b0.lerp(b1, k) + hu * r * 0.18
			var top: float = lerpf(a0, a1, k)
			draw_line(p0, H + hf * cos(top) * r * 1.05 + hu * sin(top) * r * 1.05, shade(Color(0, 0, 0, 0.25)), 1.0, true)
		return
	if L.get("monocle", false):
		# monóculo grueso incrustado, con reflejo y cadena
		draw_circle(F.call(0.74, 0.2), r * 0.22, Color(0.8, 0.88, 0.95, 0.2))
		draw_arc(F.call(0.74, 0.2), r * 0.25, 0.0, TAU, 18, shade(Color("#b79a58")), maxf(1.6, r * 0.12), true)
		draw_line(F.call(0.66, 0.26), F.call(0.78, 0.34), Color(1, 1, 1, 0.6), 1.0, true)
		draw_line(F.call(0.62, 0.0), F.call(0.2, -1.3), shade(Color(0.79, 0.63, 0.29, 0.7)), 1.0, true)
	if L.get("holder", false):
		# boquilla de marfil con el cigarrillo encendido
		var m0: Vector2 = F.call(0.9, -0.5)
		var m1: Vector2 = F.call(2.1, -0.28)
		draw_line(m0, m1, shade(Color("#e8dcc0")), maxf(2.0, r * 0.14), true)
		draw_line(m1, F.call(2.45, -0.22), shade(Color("#f2efe8")), maxf(2.0, r * 0.13), true)
		draw_circle(F.call(2.48, -0.22), maxf(1.4, r * 0.08), Color(1.0, 0.45, 0.15, 0.9))
	if hs == "bald_sides":
		# calvo: brillo en la coronilla y mechones negros engominados en la nuca
		poly(hair_points(H, hu, hf, r, [Vector2(-0.99, -0.1), Vector2(-1.03, 0.42), Vector2(-0.86, 0.7), Vector2(-0.5, 0.74),
			Vector2(-0.28, 0.5), Vector2(-0.36, 0.12), Vector2(-0.62, -0.22)]), hair)
		for i in 4:
			draw_line(H + hf * (-0.9 + i * 0.12) * r + hu * 0.66 * r, H + hf * (-0.98 + i * 0.1) * r + hu * 0.0 * r, Color(0.56, 0.7, 0.77, 0.18), 1.0, true)
		draw_arc(H + hu * 0.1 * r, r * 0.9, -PI * 0.92 + 0.3, -PI * 0.42, 10, Color(1, 0.95, 0.88, 0.22), maxf(1.2, r * 0.1), true)
		return
	if hs == "bowler":
		# pelo castaño despeinado bajo un bombín verde con cinta negra, ladeado
		draw_hair(H, hu, hf, r, "short", hair)
		for i in 3:
			draw_line(F.call(0.55 - i * 0.22, 0.62), F.call(0.72 - i * 0.24, 0.3), shade(hair.lightened(0.08)), maxf(1.2, r * 0.09), true)
		var green: Color = Color("#2f4a33")
		poly(hair_points(H, hu, hf, r, [Vector2(-1.32, 0.62), Vector2(1.42, 0.72), Vector2(1.4, 0.86), Vector2(-1.3, 0.78)]), green.darkened(0.15))
		var crown := PackedVector2Array()
		for i in 13:
			var a: float = lerpf(0.0, PI, float(i) / 12.0)
			crown.append(H + hf * (0.06 + cos(a) * 0.92) * r + hu * (0.74 + sin(a) * 0.98) * r)
		poly(crown, green)
		poly(hair_points(H, hu, hf, r, [Vector2(-0.86, 0.78), Vector2(0.98, 0.78), Vector2(0.98, 0.98), Vector2(-0.86, 0.98)]), Color("#141519"))
		draw_arc(H + hu * 0.8 * r, r * 0.86, -PI * 0.85, -PI * 0.55, 8, Color(0.56, 0.7, 0.77, 0.25), maxf(1.0, r * 0.08), true)
		return
	if hs == "tophat":
		# pelo negro asomando por la nuca y chistera con cinta granate
		draw_hair(H, hu, hf, r, "buzz", hair)
		poly(hair_points(H, hu, hf, r, [Vector2(-1.45, 0.62), Vector2(1.5, 0.62), Vector2(1.46, 0.8), Vector2(-1.4, 0.8)]), Color("#0b0b0e"))
		poly(hair_points(H, hu, hf, r, [Vector2(-0.92, 0.72), Vector2(0.92, 0.72), Vector2(0.98, 2.05), Vector2(-0.98, 2.05)]), Color("#0d0d11"))
		poly(hair_points(H, hu, hf, r, [Vector2(-0.93, 0.8), Vector2(0.93, 0.8), Vector2(0.94, 1.02), Vector2(-0.94, 1.02)]), Color("#3a1414"))
		draw_line(H + hf * -0.7 * r + hu * 1.9 * r, H + hf * -0.75 * r + hu * 0.95 * r, Color(0.56, 0.7, 0.77, 0.25), maxf(1.0, r * 0.08), true)
		return
	if L.get("mask", false):
		poly(PackedVector2Array([H + hf * (head_r + 1.0) + hu * 0.0, H + hf * (head_r - 1.0) - hu * 10.0, H - hf * 6.0 - hu * 11.0, H - hf * 6.0 + hu * 0.0]), Color("#0b0c0e"))
	if hs in ["short", "slick", "parted", "boy", "updo", "buzz"]:
		draw_hair(H, hu, hf, r, hs, hair)
		if L.has("gray_temple"):
			poly(hair_points(H, hu, hf, r, [Vector2(-0.3, 0.32), Vector2(0.12, 0.58), Vector2(0.24, 0.46), Vector2(-0.1, 0.2)]), _c("gray_temple"))
		return
	match hs:
		"boy":
			poly(PackedVector2Array([H - hf * (head_r + 1.0) - hu * 2.0, H - hf * 6.0 + hu * (head_r + 2.0), H + hf * 12.0 + hu * (head_r - 1.0), H + hf * 14.0 + hu * 6.0, H + hf * 4.0 + hu * 9.0, H - hf * 8.0 + hu * 6.0]), hair)
		"short", "slick":
			poly(PackedVector2Array([H - hf * (head_r + 0.5) - hu * 1.0, H - hf * 4.0 + hu * (head_r + 1.5), H + hf * 10.0 + hu * (head_r - 1.0), H + hf * 12.0 + hu * 7.0, H - hf * 6.0 + hu * 7.0]), hair)
		"parted":
			poly(PackedVector2Array([H - hf * (head_r + 0.5) - hu * 2.0, H - hf * 5.0 + hu * (head_r + 2.0), H + hf * 11.0 + hu * (head_r - 1.0), H + hf * 13.0 + hu * 8.0, H + hf * 2.0 + hu * 9.0, H - hf * 6.0 + hu * 6.0]), hair)
			draw_line(H + hf * 2.0 + hu * (head_r + 1.0), H + hf * 2.0 + hu * 9.0, shade(skin.darkened(0.2)), 1.0, true)
		"updo":
			poly(PackedVector2Array([H - hf * (head_r + 1.0) - hu * 4.0, H - hf * 5.0 + hu * (head_r + 2.0), H + hf * 11.0 + hu * (head_r - 1.0), H + hf * 13.0 + hu * 7.0, H - hf * 6.0 + hu * 5.0]), hair)
			draw_circle(H - hf * (head_r - 2.0) + hu * (head_r - 1.0), 7.0, shade(hair))
		"cap":
			# gorra (de plato en el GCPD, de lana en la calle): copa que envuelve el cráneo y visera
			draw_hair(H, hu, hf, r, "buzz", Color("#15120f"))
			var crown := hair_points(H, hu, hf, r, [Vector2(-1.04, 0.28), Vector2(-0.96, 0.78), Vector2(-0.5, 1.14), Vector2(0.2, 1.22),
				Vector2(0.86, 0.96), Vector2(0.96, 0.62), Vector2(0.4, 0.56), Vector2(-0.4, 0.4)])
			poly(crown, hair)
			poly(hair_points(H, hu, hf, r, [Vector2(0.5, 0.66), Vector2(1.42, 0.5), Vector2(1.38, 0.38), Vector2(0.5, 0.48)]), hair.darkened(0.35))
			if look_id == "gcpd":
				draw_circle(H + hf * 0.62 * r + hu * 0.84 * r, r * 0.13, shade(Color("#C9A24B")))
		"hood":
			# capucha que enmarca la cara
			var hood := hair_points(H, hu, hf, r, [Vector2(-1.2, -0.6), Vector2(-1.22, 0.5), Vector2(-0.8, 1.16), Vector2(0.0, 1.32),
				Vector2(0.7, 1.08), Vector2(0.98, 0.62), Vector2(0.72, 0.56), Vector2(0.5, 0.86), Vector2(-0.1, 0.96),
				Vector2(-0.56, 0.6), Vector2(-0.7, -0.2), Vector2(-0.5, -0.9)])
			poly(hood, jacket.darkened(0.15))


func _harm(s: Vector2, e: Vector2, h: Vector2, back: bool) -> void:
	var col: Color = jacket.darkened(0.4) if back else jacket
	cap(s, e, 7.5, 6.8, col)
	cap(e, h, 6.8, 6.0, col)
	if L.get("top_style", "") == "wrap" and not outline_pass:
		cap(e + (h - e) * 0.55, h, 6.4, 6.0, _c("wraps").darkened(0.3 if back else 0.0))
	var hand_col: Color = _c("gloves") if L.has("gloves") else skin
	var hd: Vector2 = (h - e).normalized() if (h - e).length_squared() > 0.01 else Vector2.DOWN
	draw_hand(h, hd, 5.4, hand_col.darkened(0.35) if back else hand_col)
	if back and wound > 0.0 and not outline_pass:
		# hombro izquierdo (el del fondo): orificio de entrada y sangre empapando el abrigo
		draw_circle(s + (e - s) * 0.12, 4.0 + wound * 7.0, shade(Color(0.42, 0.03, 0.04, 0.55 + wound * 0.3)))
		draw_circle(s + (e - s) * 0.3, 2.0 + wound * 5.0, shade(Color(0.36, 0.02, 0.03, 0.5 * wound)))
	if back or outline_pass:
		return
	var d: Vector2 = (h - e).normalized()
	var n: Vector2 = d.orthogonal()
	if has_gun:
		# revólver del .38
		var g1: Vector2 = h + d * 2.0
		poly(PackedVector2Array([g1 - n * 2.5, g1 + d * 17.0 - n * 2.5, g1 + d * 17.0 + n * 2.5, g1 + n * 2.5]), Color("#141416"))
		draw_circle(g1 + d * 5.0, 4.0, shade(Color("#1c1c20")))
		poly(PackedVector2Array([g1 + n * 2.0, g1 + n * 2.0 + d * 5.0, g1 + n * 10.0 + d * 2.0, g1 + n * 10.0 - d * 2.0]), Color("#2a2018"))
	if L.get("umbrella", false) and not umbrella_broken:
		_umbrella(h, d, n)
	if L.get("sword", false) and sword_out:
		# espada recta de la Liga
		var tip: Vector2 = h + d * 84.0 + n * -6.0
		draw_line(h - d * 10.0, h, shade(Color("#2a1d14")), 5.0, true)
		draw_line(h - n * 7.0, h + n * 7.0, shade(Color("#C9A24B")), 3.0, true)
		draw_line(h, tip, shade(Color("#c9d2da")), 3.0, true)
		draw_line(h + d * 6.0, tip, Color(1, 1, 1, 0.35), 1.0, true)


## Paraguas trucado: cerrado es un bastón con un cañón oculto en la punta;
## abierto, una cúpula de tela blindada que hace de escudo frontal.
func _umbrella(h: Vector2, d: Vector2, n: Vector2) -> void:
	var o: float = clampf(umbrella_open, 0.0, 1.0)
	var black := Color("#0c0c10")
	# empuñadura curva de marfil
	draw_arc(h - d * 10.0 + n * 6.0, 7.0, PI * 0.5, PI * 1.6, 10, shade(Color("#e2d6bc")), 3.5, true)
	if o < 0.5:
		# cerrado: varilla y tela plegada a lo largo del antebrazo
		var tip: Vector2 = h + d * 92.0
		draw_line(h - d * 6.0, tip, shade(black), 3.0, true)
		poly(PackedVector2Array([h + d * 18.0 - n * 4.5, h + d * 70.0 - n * 2.0, tip, h + d * 70.0 + n * 2.0, h + d * 18.0 + n * 4.5]), Color("#141418"))
		draw_line(h + d * 30.0, h + d * 66.0, Color(0.56, 0.7, 0.77, 0.22), 1.0, true)
		# virolas de acero, abrazadera de la tela y cañón oculto en la contera
		var steel := Color("#8a96a0")
		for k in [0.0, 18.0, 44.0, 70.0]:
			draw_line(h + d * (k - 1.5) - n * 3.2, h + d * (k - 1.5) + n * 3.2, shade(steel), 2.0, true)
		draw_line(h + d * 74.0, tip + d * 4.0, shade(steel), 3.6, true)
		draw_circle(tip + d * 4.0, 2.2, shade(Color("#1a1d22")))
		draw_line(h + d * 76.0 + n * 1.2, tip + d * 2.0 + n * 1.2, Color(1, 1, 1, 0.35), 1.0, true)
		if umbrella_flash > 0.01:
			draw_circle(tip + d * 6.0, 10.0 * umbrella_flash, Color(1.0, 0.8, 0.4, 0.9 * umbrella_flash))
			draw_circle(tip + d * 14.0, 6.0 * umbrella_flash, Color(1.0, 0.95, 0.8, umbrella_flash))
	else:
		# abierto: cúpula delante del cuerpo
		var c: Vector2 = h + d * 28.0
		var R: float = 46.0 + 22.0 * (o - 0.5) * 2.0
		var dome := PackedVector2Array()
		for i in 13:
			var a: float = lerpf(-PI * 0.5, PI * 0.5, float(i) / 12.0)
			dome.append(c + (d * cos(a) * 0.55 + n * sin(a)) * R)
		poly(dome, Color("#101015"))
		for i in 5:
			var a2: float = lerpf(-PI * 0.42, PI * 0.42, float(i) / 4.0)
			draw_line(c, c + (d * cos(a2) * 0.55 + n * sin(a2)) * R, Color(0.56, 0.7, 0.77, 0.22), 1.0, true)
		draw_line(h - d * 4.0, c + d * R * 0.55, shade(black), 3.0, true)
		# borde blindado y puntas de las varillas de acero
		var rim := PackedVector2Array()
		for i in 13:
			var a3: float = lerpf(-PI * 0.5, PI * 0.5, float(i) / 12.0)
			rim.append(c + (d * cos(a3) * 0.55 + n * sin(a3)) * R)
		draw_polyline(rim, Color(0.56, 0.7, 0.77, 0.45), 1.6, true)
		for i in 5:
			var a4: float = lerpf(-PI * 0.42, PI * 0.42, float(i) / 4.0)
			draw_circle(c + (d * cos(a4) * 0.55 + n * sin(a4)) * R, 1.6, shade(Color("#8a96a0")))


func _hleg(p: Vector2, k: Vector2, ft: Vector2, back: bool) -> void:
	var col: Color = pants.darkened(0.4) if back else pants
	if L.get("legs", "") == "skirt":
		col = skin.darkened(0.45 if back else 0.15)
		cap(p, k, 5.5, 4.5, col)
		cap(k, ft + (k - ft).normalized() * 4.0, 4.5, 4.0, col)
	else:
		cap(p, k, 9.0, 7.5, col)
		cap(k, ft + (k - ft).normalized() * 5.0, 7.5, 6.5, col)
	draw_shoe(ft, Color("#121214").lightened(0.0 if back else 0.04), 0.95)


# ------------------------------------------------------------------ poses

## Biblioteca de poses con nombre para cinemáticas y actores.
static func named_pose(pose_name: String, t: float = 0.0) -> Dictionary:
	var b: float = sin(t * 2.0) * 0.02
	match pose_name:
		"hands_up":
			return {"lean": -0.2, "head": -0.15, "l_sh": 2.5, "l_el": 0.7, "r_sh": 2.3, "r_el": 0.8, "l_hip": 0.1, "l_knee": 0.15, "r_hip": -0.1, "r_knee": 0.1, "drop": 0.0}
		"protect":
			return {"lean": 0.1, "head": -0.05, "l_sh": 1.25, "l_el": 0.25, "r_sh": 1.45, "r_el": 0.3, "l_hip": 0.25, "l_knee": 0.3, "r_hip": -0.2, "r_knee": 0.2, "drop": 0.0}
		"aim":
			return {"lean": 0.05, "head": -0.05, "r_sh": 1.55, "r_el": 0.0, "l_sh": 1.3, "l_el": 0.3, "l_hip": 0.3, "l_knee": 0.3, "r_hip": -0.2, "r_knee": 0.2, "drop": 0.0}
		"clutch":
			return {"lean": -0.1, "head": 0.1, "l_sh": 1.0, "l_el": 2.2, "r_sh": 0.9, "r_el": 2.3, "l_hip": 0.08, "l_knee": 0.1, "r_hip": -0.06, "r_knee": 0.08, "drop": 0.0}
		"hold_hand":
			return {"lean": 0.04 + b, "head": 0.1, "l_sh": 0.2, "l_el": 0.3, "r_sh": 0.5, "r_el": 0.25, "l_hip": 0.08, "l_knee": 0.1, "r_hip": -0.06, "r_knee": 0.08, "drop": 0.0}
		"fallen":
			return {"lean": 0.0, "head": 0.3, "l_sh": -0.15, "l_el": 0.25, "r_sh": 0.1, "r_el": 0.3, "l_hip": 0.15, "l_knee": 0.5, "r_hip": -0.1, "r_knee": 0.3, "drop": 0.0}
		"kneel":
			return {"lean": 0.32 + b, "head": 0.55, "l_sh": 0.3, "l_el": 0.5, "r_sh": 0.2, "r_el": 0.6, "l_hip": 0.05, "l_knee": 1.6, "r_hip": 0.0, "r_knee": 1.55, "drop": 0.0}
		"kneel_reach":
			return {"lean": 0.55, "head": 0.6, "l_sh": 1.2, "l_el": 0.4, "r_sh": 1.0, "r_el": 0.5, "l_hip": 0.05, "l_knee": 1.6, "r_hip": 0.0, "r_knee": 1.55, "drop": 0.0}
		"meditate":
			return {"lean": 0.0 + b * 0.5, "head": 0.12, "l_sh": 0.55, "l_el": 0.9, "r_sh": 0.45, "r_el": 1.0, "l_hip": 1.45, "l_knee": 2.7, "r_hip": 1.35, "r_knee": 2.6, "drop": 0.0}
		"guard_sword":
			return {"lean": 0.15 + b, "head": -0.05, "r_sh": 1.0, "r_el": 1.2, "l_sh": 0.5, "l_el": 1.0, "l_hip": 0.45, "l_knee": 0.6, "r_hip": -0.35, "r_knee": 0.35, "drop": 0.0}
		"bow":
			return {"lean": 0.6, "head": 0.3, "l_sh": 0.2, "l_el": 0.2, "r_sh": 0.1, "r_el": 0.2, "l_hip": 0.05, "l_knee": 0.05, "r_hip": -0.05, "r_knee": 0.05, "drop": 0.0}
		"run_away":
			return {"lean": 0.35, "head": -0.1, "l_sh": -0.8, "l_el": 1.4, "r_sh": 0.9, "r_el": 1.2, "l_hip": 0.9, "l_knee": 0.5, "r_hip": -0.6, "r_knee": 1.2, "drop": 0.0}
		"sit":
			return {"lean": 0.08 + b, "head": 0.15, "l_sh": 0.15, "l_el": 0.4, "r_sh": 0.85, "r_el": 2.4, "l_hip": 1.5, "l_knee": 1.5, "r_hip": 1.38, "r_knee": 1.42, "drop": 0.0}
		"sit_pain":
			return {"lean": 0.3 + b * 2.0, "head": 0.4, "l_sh": 0.1, "l_el": 0.2, "r_sh": 0.9, "r_el": 2.5, "l_hip": 1.5, "l_knee": 1.5, "r_hip": 1.38, "r_knee": 1.42, "drop": 0.0}
		"hold_shoulder":
			return {"lean": 0.22 + b, "head": 0.15, "l_sh": 0.1, "l_el": 0.15, "r_sh": 0.85, "r_el": 2.45, "l_hip": 0.1, "l_knee": 0.2, "r_hip": -0.08, "r_knee": 0.12, "drop": 0.0}
		"shot":
			return {"lean": -0.45, "head": -0.4, "l_sh": -0.7, "l_el": 0.3, "r_sh": 0.9, "r_el": 1.8, "l_hip": -0.2, "l_knee": 0.35, "r_hip": 0.25, "r_knee": 0.3, "drop": 0.0}
		"punch":
			# directo con la derecha, brazo extendido y peso sobre la pierna adelantada
			return {"lean": 0.32, "head": -0.1, "r_sh": 1.62, "r_el": 0.05, "l_sh": 0.75, "l_el": 1.75, "l_hip": 0.55, "l_knee": 0.45, "r_hip": -0.4, "r_knee": 0.2, "drop": 0.0}
		"grab":
			return {"lean": 0.2, "head": -0.05, "l_sh": 1.5, "l_el": 0.25, "r_sh": 1.65, "r_el": 0.15, "l_hip": 0.4, "l_knee": 0.4, "r_hip": -0.3, "r_knee": 0.25, "drop": 0.0}
		"pinned":
			return {"lean": -0.25, "head": -0.3, "l_sh": 2.2, "l_el": 0.9, "r_sh": 2.0, "r_el": 1.1, "l_hip": -0.05, "l_knee": 0.1, "r_hip": 0.08, "r_knee": 0.15, "drop": 0.0}
		"cower":
			return {"lean": -0.1, "head": -0.3, "l_sh": 2.2, "l_el": 1.4, "r_sh": 2.0, "r_el": 1.5, "l_hip": 0.9, "l_knee": 1.7, "r_hip": 0.7, "r_knee": 1.5, "drop": 0.0}
		"tend":
			return {"lean": 0.38 + b, "head": 0.35, "l_sh": 1.05, "l_el": 0.95, "r_sh": 1.25, "r_el": 0.7, "l_hip": 0.15, "l_knee": 0.12, "r_hip": -0.1, "r_knee": 0.1, "drop": 0.0}
		"upright":
			return {"lean": -0.03, "head": -0.04, "l_sh": -0.45, "l_el": 0.95, "r_sh": -0.4, "r_el": 1.05, "l_hip": 0.03, "l_knee": 0.02, "r_hip": -0.03, "r_knee": 0.02, "drop": 0.0}
		"arms_crossed":
			return {"lean": 0.0 + b, "head": 0.05, "l_sh": 0.9, "l_el": 2.3, "r_sh": 0.8, "r_el": 2.4, "l_hip": 0.1, "l_knee": 0.08, "r_hip": -0.1, "r_knee": 0.08, "drop": 0.0}
		"hands_back":
			return {"lean": -0.02 + b, "head": 0.05, "l_sh": -0.5, "l_el": 0.9, "r_sh": -0.45, "r_el": 1.0, "l_hip": 0.08, "l_knee": 0.1, "r_hip": -0.06, "r_knee": 0.08, "drop": 0.0}
	return {"lean": 0.03 + b, "head": 0.0, "l_sh": -0.08, "l_el": 0.3, "r_sh": 0.12, "r_el": 0.35, "l_hip": 0.08, "l_knee": 0.1, "r_hip": -0.06, "r_knee": 0.08, "drop": 0.0}


static func walk_pose(phase: float, amp: float = 1.0) -> Dictionary:
	var s: float = sin(phase)
	var c: float = cos(phase)
	return {"lean": 0.06 * amp, "head": 0.0, "l_sh": -0.38 * s * amp, "l_el": 0.4, "r_sh": 0.38 * s * amp, "r_el": 0.45,
		"l_hip": 0.05 + s * 0.45 * amp, "l_knee": 0.1 + maxf(0.0, -c) * 0.7 * amp, "r_hip": 0.05 - s * 0.45 * amp, "r_knee": 0.1 + maxf(0.0, c) * 0.7 * amp, "drop": 0.0}


## Desplazamiento y rotación de raíz para poses tumbadas.
static func is_lying(pose_name: String) -> bool:
	return pose_name == "fallen"
