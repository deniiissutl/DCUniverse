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
## Cañón de luz empuñado con las dos manos (Kilowog en la prueba de esquiva):
## 0 = sin cañón, 1 = formado. `cannon_flash` es el fogonazo de cada disparo.
var cannon_k: float = 0.0
var cannon_flash: float = 0.0

const CANNON_FILL := Color(0.25, 1.0, 0.45, 0.34)
const CANNON_EDGE := Color(0.62, 1.0, 0.74, 0.95)
const CANNON_LEN := 78.0
## Piezas propias de Sinestro en `assets/art/sinestro/` (`herramientas/sinestro_piezas.py`,
## que imprime las anclas). Lo que no está aquí sale de las piezas de Hal.
const PIEZAS_SINESTRO := {
	"head": [Vector2(37, 82), Vector2(37, 156)],  # cabeza → un radio abajo
}


func _init() -> void:
	super()
	piezas = false
	ropa_png = false
	suited = true
	suit_k = 1.0
	wears_ring = true


## Configura un personaje del reparto.
## Rig de un personaje: los civiles y los Linternas anónimos tienen el suyo, por piezas.
static func de(kind: String) -> LanternRig:
	match kind:
		"civil":
			return VecinoRig.new()
		"alien":
			return LinternaRig.new()
	return LanternRig.new().setup(kind)


func setup(kind: String) -> LanternRig:
	look = kind
	match kind:
		"sinestro":
			skin = Color("#b5455d")
			skin_dk = Color("#6e1f33")
			hair = Color("#101014")
			masked = false
			# piezas PNG: cabeza propia y el cuerpo con el traje de Hal (mismo uniforme)
			piezas = true
			carpeta = "sinestro"
			anclas_propias = PIEZAS_SINESTRO
			head_r = 14.8
			torso_len = 61.0
			thigh = 47.0
			shin = 46.0
		"kilowog":
			# bolovaxiano: torso de barril, sin cuello (la cabeza, pequeña, se
			# hunde entre trapecios enormes), brazos largos y gruesos que llegan
			# a las rodillas y piernas cortas y macizas
			skin = Color("#c08868")
			skin_dk = Color("#7e4f3a")
			masked = true
			head_r = 17.0
			neck_len = -7.0
			torso_len = 74.0
			upper_arm = 42.0
			fore_arm = 40.0
			thigh = 34.0
			shin = 31.0
			size_mul = 1.45
			arm_max = ARTICULA["kilowog"]["brazo"]   # el puño, en horizontal, pasa bajo la cara
			head_max = 0.0
		"tomar_re":
			# xudariano: cabeza de ave con pico corto y cresta de plumas
			skin = Color("#e0a23a")
			skin_dk = Color("#9a5f1c")
			masked = true
			head_r = 14.0
		"chp":
			# H'lvenita: diminuto, pelaje castaño y orejas redondas
			skin = Color("#9a6a3c")
			skin_dk = Color("#5e3c1e")
			masked = true
			head_r = 23.0
			size_mul = 0.56
			flota = true
			back_dark = 0.16  # el guante blanco de atrás no debe verse gris
			arm_max = 1.3   # cabeza enorme: el brazo (con la inclinación) no sube del hocico
			head_max = 0.0  # ni la cabeza se inclina sobre el puño al agacharse
		"arisia":
			skin = Color("#f0d2b8")
			skin_dk = Color("#b08a6c")
			hair = Color("#f2d36b")
			masked = true
			head_r = 13.6
			torso_len = 54.0
			arm_max = 1.45  # montada a mano: el brazo no sube por delante de la cara
		"katma":
			# korugariana como Sinestro (piel magenta), pelo negro recogido
			skin = Color("#c04a64")
			skin_dk = Color("#72203a")
			hair = Color("#101014")
			masked = false
			head_r = 13.8
			torso_len = 55.0
		"salaak":
			# slyggiano: cráneo alargado y calvo, piel rosada
			skin = Color("#e39a8a")
			skin_dk = Color("#94574a")
			masked = false
			head_r = 15.5
			torso_len = 62.0
		"gnort":
			# G'nort: cabeza de perro con hocico y oreja caída
			skin = Color("#b98a52")
			skin_dk = Color("#6e4a24")
			masked = true
			head_r = 21.0
			size_mul = 1.2   # casi a la par de Hal (sus huesos de base son cortos)
			arm_max = 1.45  # montado a mano: el brazo no sube por delante de la cara
		"civil":
			# civil o superviviente: sin uniforme ni anillo; ropa de trabajo
			# con colores variados (ver `dress`)
			masked = false
			suited = false
			suit_k = 0.0
			wears_ring = false
			patch_on = false
			dress(randi() % CIVIL_CLOTHES.size())
	if PiezasLanterns.ANCLAS.has(kind):
		# piezas PNG de Gemini (`herramientas/lanterns_piezas.py`): cabeza propia sobre el
		# cuerpo de Hal o cuerpo entero propio; lo que falte sale de las piezas de Hal
		piezas = true
		carpeta = kind
		anclas_propias = PiezasLanterns.ANCLAS[kind]
		var huesos: Dictionary = PiezasLanterns.HUESOS.get(kind, {})
		for k: String in huesos:
			set(k, huesos[k])
		var montaje: Dictionary = PiezasLanterns.MONTAJE.get(kind, {})
		for k: String in montaje:
			set(k, montaje[k])
	return self


## Retoques propios de una pose común de `Hal.POSES` (solo los ángulos que cambian).
## Kilowog de pie: brazos caídos y codos casi estirados, no adelantados como los de Hal.
## Arisia: con el antebrazo mucho más largo que el brazo, la flexión común le levanta las manos.
## G'nort: con las patas cortas, abre las piernas hacia delante con la lejana para que no se crucen, y
## de pie lleva las espinillas verticales, porque el pie sigue a la espinilla y las patas grandes se
## clavaban de punta en el suelo.
## Se suman al montaje a mano, que se hizo con la pose de reposo común.
const POSE_PROPIA := {
	"kilowog": {"idle": {"l_sh": -0.04, "l_el": 0.14, "r_sh": 0.04, "r_el": 0.18},
		"big": {"l_hip": -0.36, "r_hip": 0.52, "drop": 5.0}, "slam": {"l_hip": -0.42, "l_knee": 0.3, "r_hip": 0.6, "r_knee": 0.7, "drop": 9.0},
		"kneel": {"l_hip": 1.25, "l_knee": 1.3, "r_hip": -0.1, "r_knee": 1.52, "drop": 5.0},
		"fly": {"r_sh": 3.4, "l_sh": 0.05}},
	"arisia": {"idle": {"l_sh": -0.02, "l_el": 0.1, "r_sh": 0.06, "r_el": 0.12}},
	"gnort": {"idle": {"l_hip": 0.0, "l_knee": 0.0, "r_hip": 0.0, "r_knee": 0.0},
		"ready": {"l_sh": 0.3, "l_el": 0.75, "l_hip": 0.28, "l_knee": 0.22, "r_hip": -0.28, "r_knee": 0.15, "drop": 1.5},
		"jab_r": {"l_sh": 0.35, "l_el": 0.9, "l_hip": 0.4, "l_knee": 0.36, "r_hip": -0.38, "r_knee": 0.18, "drop": 3.0},
		"jab_l": {"l_hip": 0.4, "l_knee": 0.36, "r_hip": -0.38, "r_knee": 0.18, "drop": 3.0},
		"cast": {"l_sh": 0.35, "l_el": 0.9, "l_hip": 0.36, "l_knee": 0.3, "r_hip": -0.34, "r_knee": 0.16, "drop": 2.5},
		"block": {"l_hip": 0.4, "l_knee": 0.4, "r_hip": -0.34, "r_knee": 0.2, "drop": 3.0},
		"big": {"l_hip": 0.52, "l_knee": 0.5, "r_hip": -0.46, "r_knee": 0.2, "drop": 4.0},
		"slam": {"l_sh": 0.4, "l_el": 0.35, "l_hip": 0.75, "l_knee": 0.8, "r_hip": -0.52, "r_knee": 0.3, "drop": 6.0},
		"kneel": {"l_hip": 1.25, "l_knee": 1.25, "r_hip": -0.05, "r_knee": 1.85, "drop": 1.0},
		"fly": {"r_sh": 2.1, "r_el": 0.6, "l_sh": 0.05}},
}

## Personaje que nunca se apoya (Ch'p): todo el cuerpo va subido hasta `FLOTA_ALTO` (su cuerpo
## queda a la altura del pecho de Hal) con un vaivén y, salvo en vuelo, las piernas son las de
## flotar. La sombra se queda en el suelo.
var flota: bool = false
## Altura a la que ya lo tiene su actor (`alt`): en vuelo no se le suma la flotación.
var altura_actor: float = 0.0
const FLOTA_ALTO := 92.0
const FLOTA_VAIVEN := 4.0
const FLOTA_PIERNAS: Array[String] = ["l_hip", "l_knee", "r_hip", "r_knee", "drop"]


## Articulaciones de verdad de un personaje montado a mano, medidas en su postura de pie (espacio
## cuerpo). Las anclas del montaje encajan de pie, pero no son su codo ni su rodilla: al doblar, las
## piezas se separaban. Con esto, cada pieza gira sobre su articulación y de pie queda exactamente
## igual. `brazo`: hasta dónde sube el brazo (rad); `punta` y `talon`: largo del pie a cada lado de su
## ancla; `mira`: cuánto apunta más arriba el antebrazo dibujado que el de la pose (rad).
const ARTICULA := {
	"kilowog": {"brazo": 1.38, "punta": 15.0, "talon": 13.0, "espinilla_encima": true, "codo_r": Vector2(-23.5, -111.0), "codo_l": Vector2(11.0, -112.0), "mira_r": 0.47, "mira_l": 0.18,
		"rodilla_r": Vector2(-4.5, -43.5), "rodilla_l": Vector2(-9.5, -42.5), "tobillo_r": Vector2(-6.0, -11.0), "tobillo_l": Vector2(-20.0, -12.0)},
	# sus codos ya son los del montaje; solo se corrigen las piernas
	"gnort": {"brazo": 1.45, "punta": 17.0, "talon": 7.0, "espinilla_encima": false,
		"rodilla_r": Vector2(-6.7, -24.0), "rodilla_l": Vector2(12.5, -23.4), "tobillo_r": Vector2(-6.7, -10.0), "tobillo_l": Vector2(12.5, -9.4)},
}
var _base: Dictionary = {}        # `J` en la postura de pie del montaje
var _base_pose: Dictionary = {}
var _en_vuelo: bool = false
var _vuela: bool = false
var _aire: float = 0.0            # 0..1: volando o flotando, las botas siguen a la espinilla
var _rodilla: Dictionary = {"l": 0.0, "r": 0.0}


## ¿Se mueve por sus articulaciones de verdad?
func _montado() -> bool:
	return piezas and ARTICULA.has(look) and PiezasLanterns.MONTAJE.has(look)


func _articula() -> void:
	var art: Dictionary = ARTICULA[look]
	if _base.is_empty():
		var p: Dictionary = pose
		_base_pose = p.duplicate()
		for d: Dictionary in [Hal.POSES["idle"], POSE_PROPIA[look]["idle"]]:
			for k: String in d:
				_base_pose[k] = d[k]
		pose = _base_pose
		super._compute_joints()
		_base = J.duplicate()
		pose = p
		super._compute_joints()
	for s: String in ["r", "l"]:
		if art.has("codo_" + s):
			_articula_brazo(s, art)
		_articula_pierna(s, art)
	var abre: float = 0.0
	for k: String in ["l_hip", "r_hip", "lean"]:
		abre = maxf(abre, absf(float(pose[k]) - float(_base_pose[k])))
	_flex["torso"] = smoothstep(0.05, 0.25, abre)


func _articula_brazo(s: String, art: Dictionary) -> void:
	var hombro: String = "shoulder" if s == "r" else "hombro_l"
	var S0: Vector2 = _base[hombro]
	var E0: Vector2 = _base[s + "_elbow"]
	var H0: Vector2 = _base[s + "_hand"]
	var C0: Vector2 = art["codo_" + s]
	var S: Vector2 = J[hombro]
	var E: Vector2 = J[s + "_elbow"]
	var giro: float = (E0 - S0).angle_to(E - S)
	var gira: float = (H0 - E0).angle_to((J[s + "_hand"] as Vector2) - E)
	var dobla: float = absf(angle_difference(giro, gira))
	gira += float(art["mira_" + s]) * smoothstep(0.1, 0.7, maxf(dobla, absf(giro)))
	if s == "r" and cannon_k > 0.0:   # con el cañón, el puño apunta justo donde dice la pose
		gira = lerp_angle(gira, (H0 - C0).angle_to((J["r_hand"] as Vector2) - E), minf(cannon_k, 1.0))
	var C: Vector2 = S + (C0 - S0).rotated(giro)
	var a: Vector2 = C + (E0 - C0).rotated(gira)
	var b: Vector2 = C + (H0 - C0).rotated(gira)
	_tramos["upper_arm_" + s] = [S, E]
	_tramos["forearm_" + s] = [a, b]
	J[s + "_elbow"] = C
	J[s + "_hand"] = b
	_flex["forearm" if s == "r" else "forearm_l"] = smoothstep(0.12, 0.45, absf(angle_difference(giro, gira)))


## Pierna: rodilla y tobillo de verdad. En el suelo, la bota pisa plana y a ras y la rodilla se
## dobla lo que haga falta; en el aire o arrodillado, la bota sigue a la espinilla.
func _articula_pierna(s: String, art: Dictionary) -> void:
	var H0: Vector2 = _base["cadera_" + s]
	var K0: Vector2 = _base[s + "_knee"]
	var F0: Vector2 = _base[s + "_foot"]
	var KV: Vector2 = art["rodilla_" + s]
	var AV: Vector2 = art["tobillo_" + s]
	var H: Vector2 = J["cadera_" + s]
	var dm: float = (K0 - H0).angle_to((J[s + "_knee"] as Vector2) - H)
	var de: float = (F0 - K0).angle_to((J[s + "_foot"] as Vector2) - (J[s + "_knee"] as Vector2))
	var K: Vector2 = H + (KV - H0).rotated(dm)
	var A: Vector2 = K + (AV - KV).rotated(de)
	var bota: float = de
	var suelo: float = (1.0 - _aire) * (1.0 - smoothstep(8.0, 20.0, -(A + (F0 - AV).rotated(de)).y)) \
		* (1.0 - smoothstep(0.95, 1.3, absf((A - K).angle_to(Vector2.DOWN))))
	var cambia: float = smoothstep(0.03, 0.2, maxf(absf(dm), absf(de)))
	if suelo > 0.001 and cambia > 0.0:   # de pie, tal cual el montaje
		var plana: float = lerpf(0.0, (F0 - K0).angle_to(Vector2.DOWN), cambia)
		# con la espinilla muy tumbada el talón se levanta y apoya la punta
		var tumba: float = maxf(0.0, absf((A - K).angle_to(Vector2.DOWN)) - 0.5) * signf(de)
		bota = lerp_angle(de, plana + tumba * cambia, suelo)
		var suela: Vector2 = Vector2.RIGHT.rotated(bota - (F0 - K0).angle_to(Vector2.DOWN))
		var baja: float = maxf(suela.y * float(art["punta"]), suela_atras(suela, art))
		var pie: Vector2 = (F0 - AV).rotated(bota)
		A.y = lerpf(A.y, lerpf(F0.y, -baja, cambia) - pie.y, suelo)
		var l1: float = KV.distance_to(H0)
		var l2: float = AV.distance_to(KV)
		var d: Vector2 = A - H
		var r: float = clampf(d.length(), absf(l1 - l2) + 0.5, l1 + l2 - 0.001)
		K = H + (d.normalized() * l1).rotated(-acos(clampf((l1 * l1 + r * r - l2 * l2) / (2.0 * l1 * r), -1.0, 1.0)))
		dm = (KV - H0).angle_to(K - H)
		A = K + (A - K).normalized() * l2
		de = (AV - KV).angle_to(A - K)
	if _aire < 0.5:   # la punta del pie se dobla antes que clavarse en el suelo
		for i in 8:
			var su: Vector2 = Vector2.RIGHT.rotated(bota - (F0 - K0).angle_to(Vector2.DOWN))
			if (A + (F0 - AV).rotated(bota)).y + maxf(su.y * float(art["punta"]), suela_atras(su, art)) < 0.6:
				break
			bota *= 0.85
	var F: Vector2 = A + (F0 - AV).rotated(bota)
	var B0: Vector2 = F0 - (F0 - K0).normalized() * 10.0
	_tramos["thigh_" + s] = [H, H + (K0 - H0).rotated(dm)]
	_tramos["shin_" + s] = [K + (K0 - KV).rotated(de), K + (F0 - KV).rotated(de)]
	_tramos["boot_" + s] = [A + (B0 - AV).rotated(bota), F]
	J[s + "_knee"] = K
	J[s + "_foot"] = F
	_rodilla[s] = absf(angle_difference(dm, de))
	var dobla: float = smoothstep(0.08, 0.3, _rodilla[s])
	_flex["thigh_" + s] = dobla
	_flex["shin_" + s] = dobla
	_flex["boot_" + s] = smoothstep(0.08, 0.3, absf(angle_difference(bota, de)))


## Cuánto baja el talón con la suela inclinada.
static func suela_atras(suela: Vector2, art: Dictionary) -> float:
	return suela.y * -float(art["talon"])


## Con la rodilla muy doblada, la espinilla pasa por delante del muslo: se ve de dónde sale.
func _orden_pierna(back: bool) -> Array:
	if not _tramos.is_empty() and ARTICULA[look]["espinilla_encima"] and float(_rodilla["l" if back else "r"]) > 0.95:
		return ["thigh", "shin", "boot"]
	return orden_pierna


func set_pose(p: Dictionary, speed: float = 16.0) -> void:
	super.set_pose(p, speed)
	_vuela = p == Hal.POSES["fly"]
	_en_vuelo = _vuela or p == Hal.POSES["hover"]
	if _montado() and speed >= 100.0:   # postura puesta de golpe: sin transición
		arm_max = 3.6 if _vuela else float(ARTICULA[look]["brazo"])
		_aire = 1.0 if _en_vuelo else 0.0
	var propias: Dictionary = POSE_PROPIA.get(look, {})
	for n: String in propias:
		if p == Hal.POSES[n]:
			super.set_pose(propias[n], speed)
	if flota and p != Hal.POSES["fly"]:
		for k: String in FLOTA_PIERNAS:
			target_pose[k] = Hal.POSES["hover"][k]


## Ropa de civil: [tela, cinturón/calzado]. Monos de técnico, chaquetas y
## túnicas en tonos apagados que se distinguen del verde del Cuerpo.
const CIVIL_CLOTHES := [
	[Color("#5d7a96"), Color("#2e3a46")], [Color("#9a7a4e"), Color("#4a3a26")],
	[Color("#7c5a7e"), Color("#3a2a3c")], [Color("#c2c6cc"), Color("#4a4e56")],
	[Color("#a8563e"), Color("#4a2a20")], [Color("#4e8a86"), Color("#26403e")],
]


## Viste a un civil con la paleta `i` y las manos del color de su piel.
func dress(i: int) -> LanternRig:
	var c: Array = CIVIL_CLOTHES[i % CIVIL_CLOTHES.size()]
	cloth = c[0]
	cloth_dk = (c[0] as Color).darkened(0.25)
	cloth_hi = (c[0] as Color).lightened(0.18)
	belt = c[1]
	hand_col = skin
	return self


## Kilowog con piezas: desplazamiento de la cabeza (unidades, hacia delante y hacia arriba)
## para que su cuello salga del hueco del cuello del torso.
const KW_CABEZA := Vector2(3.0, 0.0)

## Kilowog: la cabeza sale hacia delante y algo baja, por encima del pecho
## (no centrada sobre la espalda), y el hombro se adelanta con el pecho.
func _compute_joints() -> void:
	super._compute_joints()
	if flota:
		var alto: float = maxf(0.0, FLOTA_ALTO - altura_actor) + sin(_t * 2.4) * FLOTA_VAIVEN
		body_xf = Transform2D(0.0, Vector2(0.0, -alto)) * body_xf
	if _montado():
		# montado a mano (`herramientas/montaje_piezas.py`): cabeza y hombros ya van donde se
		# pusieron; las articulaciones son las suyas y falta la boca del cañón
		_articula()
		if cannon_k > 0.01:
			var dm: Vector2 = ((J["r_hand"] as Vector2) - (J["r_elbow"] as Vector2)).normalized()
			J["muzzle"] = (J["r_hand"] as Vector2) + dm * CANNON_LEN * cannon_k
		return
	if look != "kilowog":
		return
	var up: Vector2 = J["up"]
	var fw: Vector2 = J["fwd"]
	if piezas:
		# la cabeza ilustrada trae su propio cuello, que entra bajo el cuello del uniforme
		J["head"] = (J["head"] as Vector2) + fw * KW_CABEZA.x + up * KW_CABEZA.y
	else:
		J["head"] = (J["head"] as Vector2) + fw * 18.0 + up * 6.0
		var dsh: Vector2 = fw * 8.0
		for k in ["shoulder", "l_elbow", "l_hand", "r_elbow", "r_hand"]:
			J[k] = (J[k] as Vector2) + dsh
	# brazo trasero: hombro un poco más atrás y el brazo algo más adelantado
	# que el delantero, para que su guante asome por delante y no se funda con
	# él dentro del halo (con el cañón, sujeta el cañón bajo la culata)
	var S: Vector2 = J["shoulder"]
	var Sb: Vector2 = S - fw * 5.0 + up * 3.0
	var swing: float = -0.34 * (1.0 - clampf(cannon_k, 0.0, 1.0))
	J["l_shoulder"] = Sb
	J["l_elbow"] = Sb + ((J["l_elbow"] as Vector2) - S).rotated(swing)
	J["l_hand"] = Sb + ((J["l_hand"] as Vector2) - S).rotated(swing)
	if cannon_k > 0.01:
		var Hd: Vector2 = J["r_hand"]
		var d: Vector2 = (Hd - (J["r_elbow"] as Vector2)).normalized()
		J["muzzle"] = Hd + d * CANNON_LEN * cannon_k


func _update_extra(delta: float) -> void:
	super._update_extra(delta)
	cannon_flash = maxf(0.0, cannon_flash - delta * 5.0)
	if _montado():   # volando, el brazo del anillo va por delante, junto a la cabeza
		arm_max = move_toward(arm_max, 3.6 if _vuela else float(ARTICULA[look]["brazo"]), delta * 6.0)
	_aire = move_toward(_aire, 1.0 if _en_vuelo or altura_actor > 4.0 else 0.0, delta * 4.0)


## Boca del cañón en coordenadas globales (o la mano si no hay cañón).
func muzzle_global() -> Vector2:
	return joint_global("muzzle" if J.has("muzzle") and cannon_k > 0.01 else "r_hand")


func _draw_body() -> void:
	if look != "kilowog" or piezas:
		super._draw_body()
		if look == "kilowog" and cannon_k > 0.01 and not outline_pass:
			_kw_cannon()
		return
	var P: Vector2 = J["pelvis"]
	_kw_leg(P, J["l_knee"], J["l_foot"], true)
	_kw_arm(J["l_shoulder"], J["l_elbow"], J["l_hand"], true)
	_kw_torso()
	_kw_leg(P, J["r_knee"], J["r_foot"], false)
	_kw_arm(J["shoulder"], J["r_elbow"], J["r_hand"], false)
	_head()
	if cannon_k > 0.01 and not outline_pass:
		_kw_cannon()


## Bota apoyada: la caña termina por encima del tobillo y la suela es plana y
## acaba justo en la línea del suelo (y = 0), sin extremos redondos que la
## atraviesen. En el halo, la suela no se perfila por debajo.
func _kw_leg(P: Vector2, K: Vector2, F: Vector2, back: bool) -> void:
	var ankle: Vector2 = F + Vector2(0.0, -17.0)
	cap(P, K, 19.0, 16.0, _c(BLACK, back))
	cap(K, ankle, 16.0, 13.0, _c(BLACK, back))
	var b0: Vector2 = K.lerp(F, 0.35)
	cap(b0, ankle, 15.0, 13.5, _c(GREEN, back))
	var sole := PackedVector2Array([F + Vector2(-15, 0), F + Vector2(-16, -15), F + Vector2(-2, -21), F + Vector2(12, -17),
		F + Vector2(25, -9), F + Vector2(28, 0)])
	if outline_pass:
		draw_polyline(sole, outline, 7.0, true)
	else:
		poly(sole, _c(GREEN_DK, back))
		# pisada: canto oscuro de la suela pegado al suelo
		line(F + Vector2(-15, -1.5), F + Vector2(28, -1.5), _c(Color("#0b3d1c"), back), 3.0)
		var n: Vector2 = (F - K).normalized().orthogonal()
		line(b0 + n * 15.0, b0 - n * 15.0, _c(GREEN_HI, back), 2.5)


func _kw_arm(S: Vector2, E: Vector2, Hd: Vector2, back: bool) -> void:
	# hombro como una bola de músculo y brazo de gorila; el trasero en un negro
	# algo más azulado y con un filo de luz verde para separarlo del delantero
	var skin_c: Color = Color("#262c35") if back else BLACK
	circ(S, 21.0, skin_c if back else BLACK)
	cap(S, E, 19.0, 16.0, skin_c)
	cap(E, Hd, 16.5, 13.0, skin_c)
	var g0: Vector2 = E.lerp(Hd, 0.42)
	var d: Vector2 = (Hd - E).normalized()
	var n: Vector2 = d.orthogonal()
	cap(g0, Hd, 17.0, 13.5, _c(WHITE, back))
	if not outline_pass:
		poly(PackedVector2Array([g0 + n * 19.0, g0 - n * 19.0, g0 + d * 10.0 - n * 15.0, g0 + d * 10.0 + n * 15.0]), _c(WHITE, back))
	draw_hand(Hd, d, 14.0, _c(WHITE, back))
	if back and not outline_pass:
		# filo de luz por el lado de la espalda (el contrario al delantero)
		var fw: Vector2 = J["fwd"]
		var su: Vector2 = (E - S).normalized().orthogonal()
		var s1: float = -1.0 if su.dot(fw) > 0.0 else 1.0
		var s2: float = -1.0 if n.dot(fw) > 0.0 else 1.0
		var rim := Color(GREEN_HI, 0.55)
		line(S + su * s1 * 19.5, E + su * s1 * 16.5, rim, 2.0)
		line(E + n * s2 * 16.5, g0 + n * s2 * 16.0, rim, 2.0)
	if not back and not outline_pass:
		var rp: Vector2 = Hd + d * 10.0 + n * 5.0
		draw_circle(rp, 5.5 + ring_glow * 2.0, Color(RING, 0.35 + ring_glow * 0.5))
		draw_circle(rp, 3.4, shade(Color("#1d7a3c")))
		draw_circle(rp, 2.0, shade(RING))


## Cañón de luz de Kilowog: cañón grueso sobre el antebrazo delantero, con
## culata junto al codo, anillas de energía y boca brillante. Translúcido como
## las construcciones de Hal, para que se lean las manos que lo sujetan.
func _kw_cannon() -> void:
	var E: Vector2 = J["r_elbow"]
	var Hd: Vector2 = J["r_hand"]
	var d: Vector2 = (Hd - E).normalized()
	var n: Vector2 = d.orthogonal()
	var k: float = cannon_k
	var a0: Vector2 = Hd - d * 34.0 * k
	var a1: Vector2 = Hd + d * (CANNON_LEN - 6.0) * k
	var mz: Vector2 = Hd + d * CANNON_LEN * k
	var fill := Color(CANNON_FILL, CANNON_FILL.a * k)
	var edge := Color(CANNON_EDGE, CANNON_EDGE.a * k)
	# culata y cuerpo
	var body := PackedVector2Array([a0 + n * 15.0, a1 + n * 12.0, mz + n * 15.0, mz - n * 15.0, a1 - n * 12.0, a0 - n * 15.0,
		a0 - d * 12.0 - n * 9.0, a0 - d * 12.0 + n * 9.0])
	draw_colored_polygon(body, fill)
	var closed: PackedVector2Array = body.duplicate()
	closed.append(body[0])
	draw_polyline(closed, edge, 3.0, true)
	# anillas de energía a lo largo del cañón
	for i in 3:
		var p: Vector2 = a0.lerp(a1, 0.3 + 0.25 * float(i))
		draw_line(p + n * 13.0, p - n * 13.0, Color(CANNON_EDGE, 0.55 * k), 2.0, true)
	# boca: anillo brillante y fogonazo al disparar
	draw_circle(mz, 10.0, Color(0.85, 1.0, 0.9, (0.35 + 0.5 * cannon_flash) * k))
	draw_arc(mz, 15.0, 0.0, TAU, 20, edge, 2.5, true)
	if cannon_flash > 0.01:
		draw_circle(mz + d * 10.0, 18.0 + 26.0 * cannon_flash, Color(0.5, 1.0, 0.65, 0.45 * cannon_flash))
		draw_circle(mz + d * 8.0, 9.0 + 10.0 * cannon_flash, Color(0.95, 1.0, 0.95, 0.8 * cannon_flash))


## Torso de barril: pecho y vientre muy adelantados, espalda curvada y
## trapecios que suben hasta la mitad de la cabeza (sin cuello visible).
func _kw_torso() -> void:
	var P: Vector2 = J["pelvis"]
	var C: Vector2 = J["chest"]
	var up: Vector2 = J["up"]
	var fw: Vector2 = J["fwd"]
	# trapecios: suben por detrás de la cabeza (adelantada) hasta la altura de
	# las orejas; el pecho apenas asoma por delante de la barbilla
	var body := PackedVector2Array([
		P - fw * 24.0 + up * 2.0, P + fw * 24.0 + up * 2.0, P + fw * 33.0 + up * 26.0,
		C + fw * 36.0 - up * 16.0, C + fw * 30.0 + up * 2.0, C + fw * 10.0 + up * 14.0,
		C - fw * 6.0 + up * 24.0, C - fw * 26.0 + up * 10.0, C - fw * 34.0 - up * 22.0, P - fw * 28.0 + up * 30.0])
	# como en la referencia: torso entero verde; brazos y piernas negros
	poly(body, GREEN)
	if outline_pass:
		return
	# espalda en sombra
	poly(PackedVector2Array([P - fw * 24.0 + up * 2.0, P - fw * 6.0 + up * 2.0, C - fw * 14.0 - up * 10.0, C - fw * 8.0 + up * 20.0,
		C - fw * 26.0 + up * 10.0, C - fw * 34.0 - up * 22.0, P - fw * 28.0 + up * 30.0]), GREEN_DK)
	# separación de pectorales y abdominales sobre el panel verde
	line(C + fw * 37.0 - up * 18.0, C + fw * 18.0 - up * 24.0, GREEN_DK, 2.5)
	for k in 3:
		var y: float = 0.28 + 0.16 * float(k)
		line(P.lerp(C, y) + fw * 30.0, P.lerp(C, y) + fw * 16.0, Color(GREEN_DK, 0.7), 2.0)
	line(P + fw * 24.0 + up * 8.0, P - fw * 24.0 + up * 8.0, GREEN_DK, 7.0)
	# emblema grande del Cuerpo
	var ec: Vector2 = C + fw * 30.0 - up * 16.0
	draw_set_transform_matrix(body_xf * Transform2D(up.angle() + PI * 0.5, ec) * Transform2D(0.0, Vector2(0.62, 1.0), 0.0, Vector2.ZERO))
	draw_circle(Vector2.ZERO, 13.0, shade(WHITE))
	draw_arc(Vector2.ZERO, 6.5, 0, TAU, 18, shade(GREEN), 3.6, true)
	draw_line(Vector2(-9, -9.4), Vector2(9, -9.4), shade(GREEN), 2.6)
	draw_line(Vector2(-9, 9.4), Vector2(9, 9.4), shade(GREEN), 2.6)
	draw_set_transform_matrix(body_xf)
	line(C + fw * 31.0 + up * 0.0, C + fw * 36.0 - up * 14.0, GREEN_HI, 2.5)
	# masa del trapecio en la espalda (sombra de volumen)
	line(C - fw * 24.0 + up * 10.0, C - fw * 6.0 + up * 23.0, Color(GREEN_HI, 0.18), 2.0)


## Silueta de perfil de Kilowog (unidades del radio, mirando a +x): cráneo
## ancho, ceja saliente, hocico chato de bulldog y papada; sin labios ni boca.
const KW_PROFILE: Array[Vector2] = [
	Vector2(-0.95, 0.1), Vector2(-0.9, 0.55), Vector2(-0.55, 0.92), Vector2(-0.05, 1.02), Vector2(0.45, 0.92),
	Vector2(0.8, 0.66), Vector2(0.98, 0.36), Vector2(0.92, 0.18), Vector2(1.04, 0.02), Vector2(1.16, -0.1),
	Vector2(1.18, -0.3), Vector2(1.06, -0.4), Vector2(1.1, -0.56), Vector2(1.0, -0.78), Vector2(0.78, -0.92),
	Vector2(0.38, -0.96), Vector2(0.02, -0.86), Vector2(-0.32, -0.62), Vector2(-0.72, -0.42), Vector2(-0.92, -0.16),
]


func _kw_head(H: Vector2, hu: Vector2, hf: Vector2, r: float) -> void:
	var Pk := func(x: float, y: float) -> Vector2: return H + hf * x * r * 1.12 + hu * y * r
	var shape := PackedVector2Array()
	for v in KW_PROFILE:
		shape.append(Pk.call(v.x, v.y))
	poly(shape, skin)
	if outline_pass:
		return
	# plano inferior en sombra (mejilla y papada) y ceja pesada
	draw_colored_polygon(PackedVector2Array([Pk.call(0.1, -0.2), Pk.call(0.8, -0.36), Pk.call(1.02, -0.74), Pk.call(0.5, -0.92),
		Pk.call(0.05, -0.82), Pk.call(-0.18, -0.52)]), Color(lit(skin, -KEY_LIGHT), 0.38))
	draw_line(Pk.call(0.5, 0.42), Pk.call(0.98, 0.34), shade(skin_dk), maxf(1.6, r * 0.14), true)
	# hocico: fosa nasal frontal y arruga que lo separa de la mejilla
	draw_circle(Pk.call(1.1, -0.2), r * 0.06, shade(Color("#2a120a")))
	draw_polyline(PackedVector2Array([Pk.call(0.84, 0.02), Pk.call(0.9, -0.18), Pk.call(0.98, -0.36)]), shade(skin_dk), maxf(1.0, r * 0.07), true)
	# pliegue de la papada
	draw_polyline(PackedVector2Array([Pk.call(0.72, -0.42), Pk.call(0.86, -0.62), Pk.call(0.8, -0.82)]), Color(shade(skin_dk), 0.7), maxf(1.0, r * 0.06), true)
	# luz de contorno en el cráneo y la frente
	draw_polyline(PackedVector2Array([Pk.call(-0.05, 1.02), Pk.call(0.45, 0.92), Pk.call(0.8, 0.66), Pk.call(0.98, 0.36)]), Color(1.0, 0.92, 0.82, 0.18), maxf(1.0, r * 0.08), true)


func _head() -> void:
	if piezas:
		# con piezas PNG la cabeza la pone HalRig (cabeza propia de `carpeta`)
		super._head()
		return
	var C: Vector2 = J["chest"]
	var H: Vector2 = J["head"]
	var hu: Vector2 = J["head_up"]
	var hf := Vector2(-hu.y, hu.x)
	var r: float = head_r
	var big: bool = look == "kilowog"
	var jaw: float = {"sinestro": 1.0, "kilowog": 1.4}.get(look, 1.08)
	if big:
		# Kilowog: cuello alto del uniforme en el mismo verde que los trapecios
		# y metido bajo la cabeza (hasta la mitad de la nuca), para que entre la
		# mandíbula y el traje no quede un hueco ni un escalón oscuro
		cap(C + J["up"] * 6.0 - hf * 4.0, H - hu * r * 0.2 - hf * r * 0.25, 17.0, r * 0.82, GREEN)
		if not outline_pass:
			# nuca en piel, cubriendo el borde trasero del cuello: la cabeza
			# asienta sobre el traje sin línea de corte
			draw_colored_polygon(PackedVector2Array([H - hf * r * 0.98 + hu * r * 0.05, H - hf * r * 0.86 - hu * r * 0.46,
				H - hf * r * 0.3 - hu * r * 0.78, H + hf * r * 0.1 - hu * r * 0.5, H - hf * r * 0.2]), shade(skin.darkened(0.12)))
			# pliegue del cuello del traje, verde claro (sin ribete negro)
			line(H - hu * r * 0.86 - hf * r * 0.62, H - hu * r * 0.96 + hf * r * 0.2, Color(GREEN_HI, 0.45), 2.0)
	else:
		cap(C + J["up"] * 2.0, H - hu * r * 0.6, 6.5, 6.0, skin)
	if big:
		_kw_head(H, hu, hf, r)
	else:
		draw_profile_head(H, hu, hf, r, skin, hair if look in ["sinestro", "katma", "arisia"] else skin_dk.darkened(0.3), jaw)
	match look:
		"sinestro":
			draw_hair(H, hu, hf, r, "slick", hair)
		"katma":
			draw_hair(H, hu, hf, r, "updo", hair)
		"arisia":
			draw_hair(H, hu, hf, r, "parted", hair)
			# melena larga que cae por la espalda
			if not outline_pass:
				draw_colored_polygon(hair_points(H, hu, hf, r, [Vector2(-1.0, 0.4), Vector2(-0.4, 0.2), Vector2(-0.5, -1.6), Vector2(-1.2, -1.3)]), shade(hair))
	if outline_pass:
		return
	var Pf := func(x: float, y: float) -> Vector2: return H + hf * x * r + hu * y * r
	match look:
		"sinestro":
			# oreja korugariana: forma humana a su altura, pegada al cráneo,
			# con la punta superior estirada hacia arriba y algo hacia atrás
			draw_colored_polygon(PackedVector2Array([Pf.call(0.06, -0.28), Pf.call(-0.16, -0.2), Pf.call(-0.24, 0.12),
				Pf.call(-0.3, 0.62), Pf.call(-0.08, 0.36), Pf.call(0.1, 0.16)]), shade(skin))
			draw_line(Pf.call(-0.06, -0.12), Pf.call(-0.16, 0.36), shade(skin_dk), maxf(1.0, r * 0.06), true)
			# entradas marcadas (pico de viuda), ceja recta y bigote fino
			draw_colored_polygon(PackedVector2Array([Pf.call(0.42, 1.02), Pf.call(0.76, 0.74), Pf.call(0.5, 0.66), Pf.call(0.3, 0.8)]), shade(skin))
			draw_line(Pf.call(0.82, -0.36), Pf.call(1.04, -0.33), shade(hair), maxf(1.2, r * 0.07), true)
			draw_line(Pf.call(0.46, 0.4), Pf.call(0.9, 0.3), shade(hair), maxf(1.6, r * 0.13), true)
		"kilowog":
			# orejas cortas en punta en lo alto del cráneo
			draw_colored_polygon(PackedVector2Array([Pf.call(-0.42, 0.86), Pf.call(-0.3, 1.32), Pf.call(-0.02, 0.98)]), shade(skin_dk))
			draw_colored_polygon(PackedVector2Array([Pf.call(-0.34, 0.9), Pf.call(-0.28, 1.18), Pf.call(-0.12, 0.96)]), shade(skin.darkened(0.35)))
			# pliegue del cráneo
			draw_polyline(PackedVector2Array([Pf.call(-0.4, 0.86), Pf.call(0.1, 1.0), Pf.call(0.5, 0.88)]), shade(skin_dk), 2.0, true)
		"tomar_re":
			# pico corto y curvo y cresta de plumas hacia atrás
			draw_colored_polygon(PackedVector2Array([Pf.call(0.86, 0.12), Pf.call(1.5, -0.12), Pf.call(1.2, -0.3), Pf.call(0.84, -0.26)]), shade(Color("#f2d27a")))
			draw_line(Pf.call(0.9, -0.1), Pf.call(1.4, -0.14), shade(skin_dk), maxf(1.0, r * 0.06), true)
			for k in 3:
				var y0: float = 0.9 - 0.25 * float(k)
				draw_colored_polygon(PackedVector2Array([Pf.call(-0.5, y0), Pf.call(-1.45, y0 + 0.25), Pf.call(-0.6, y0 - 0.2)]), shade(Color("#c0392b").lerp(skin, 0.3 * k)))
		"chp":
			# orejas redondas en lo alto y hocico con nariz negra
			draw_circle(Pf.call(-0.3, 1.05), r * 0.36, shade(skin_dk))
			draw_circle(Pf.call(-0.3, 1.05), r * 0.2, shade(Color("#d9a777")))
			draw_colored_polygon(PackedVector2Array([Pf.call(0.8, 0.0), Pf.call(1.24, -0.2), Pf.call(0.9, -0.5)]), shade(Color("#d9a777")))
			draw_circle(Pf.call(1.22, -0.22), r * 0.1, shade(Color("#151010")))
		"salaak":
			# cráneo alargado hacia atrás con cresta ósea
			draw_colored_polygon(PackedVector2Array([Pf.call(-0.6, 0.86), Pf.call(-1.5, 1.35), Pf.call(-1.05, 0.4)]), shade(skin))
			draw_polyline(PackedVector2Array([Pf.call(0.2, 1.0), Pf.call(-0.6, 1.0), Pf.call(-1.4, 1.3)]), shade(skin_dk), 2.0, true)
		"gnort":
			# hocico de perro y oreja caída
			draw_colored_polygon(PackedVector2Array([Pf.call(0.6, 0.1), Pf.call(1.45, -0.05), Pf.call(1.45, -0.45), Pf.call(0.6, -0.55)]), shade(skin))
			draw_circle(Pf.call(1.45, -0.08), r * 0.13, shade(Color("#1a1010")))
			draw_colored_polygon(PackedVector2Array([Pf.call(-0.2, 0.9), Pf.call(-0.75, 0.6), Pf.call(-0.9, -0.3), Pf.call(-0.45, 0.2)]), shade(skin_dk))
		"katma", "arisia":
			# oreja en punta (korugariana / graxiana)
			draw_colored_polygon(PackedVector2Array([Pf.call(0.0, -0.2), Pf.call(-0.2, 0.1), Pf.call(-0.36, 0.7), Pf.call(0.06, 0.2)]), shade(skin))
		_:
			if crest:
				draw_colored_polygon(PackedVector2Array([Pf.call(-0.7, 0.7), Pf.call(-0.2, 1.3), Pf.call(0.3, 1.02), Pf.call(-0.1, 0.9)]), shade(skin_dk))
	if masked:
		var mask := PackedVector2Array([Pf.call(0.12, 0.3), Pf.call(0.5, 0.46), Pf.call(0.98, 0.38), Pf.call(1.08, 0.16),
			Pf.call(0.98, 0.02), Pf.call(0.7, -0.02), Pf.call(0.42, 0.04), Pf.call(0.16, 0.12)])
		draw_colored_polygon(mask, shade(Color("#18a046")))
		var eye := PackedVector2Array([Pf.call(0.55, 0.2), Pf.call(0.72, 0.3), Pf.call(0.9, 0.22), Pf.call(0.74, 0.12)])
		draw_colored_polygon(eye, shade(Color(1, 1, 1)))
