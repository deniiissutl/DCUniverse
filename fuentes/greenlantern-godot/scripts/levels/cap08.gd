extends ChapterBase
## CAPÍTULO 8 · LA CAÍDA DEL ORDEN (2012, Oa, Korugar y órbita).
## Ver docs/CAPITULOS_03_08.md.
##
## La crisis de Korugar fractura el Cuerpo. Sinestro actúa abiertamente
## contra Oa; los Guardianes endurecen su control. Sin duelo con Sinestro:
## el peso es moral y personal.
##
## 1 orden (convocatoria) → 2 division (hub, informes y entrenamiento opcional)
## 3 vigilancia («La ciudad bajo vigilancia», con Katma) → 4 plataforma
## 5 «Entre dos fuegos»: transportes → defensas → heridos → zonas → ruta
## 6 prisioneros (Kilowog) → 7 golpe → 8 caida (Consejo y holograma)

const C6 := preload("res://scripts/levels/cap06.gd")
const D := preload("res://scripts/levels/cap06_decorado.gd")
const KOR := Vigilancia.FRIO
const KOR_SKIN := Color("#c4566e")

var katma: Node2D = null
var habitat: Node2D = null
var building: Node2D = null
var _fire_t: float = 0.0
var _kw_in: bool = false
var _collateral: int = 0


func phases() -> Array:
	return ["orden", "division", "vigilancia", "plataforma", "transportes", "defensas", "heridos", "zonas", "ruta", "prisioneros", "golpe", "caida"]


func chapter_num() -> int:
	return 8


func chapter_title() -> String:
	return "LA CAÍDA DEL ORDEN"


func chapter_year() -> String:
	return "2012"


func files_seen() -> Array:
	return ["katma_tui", "sinestro"]


func end_text() -> String:
	return "Fin del capítulo 8"


## La capital de noche, la misma de los capítulos 6 y 7, con el toque de queda puesto.
## `suelo`: "calle" (fachadas cerradas) o "azotea" (la ciudad, más abajo).
var _suelo: String = "calle"


func _capital(x1: float, hx: float, suelo: String = "calle") -> void:
	stage("korugar", x1, hx, 150.0)
	set_bg_visible(BG_SPACE, false)      # el cielo lo pinta la ciudad
	_suelo = suelo
	var c := D.Ciudad.new()
	c.hora = 2
	c.patrullas = 5
	c.alto = 0.62 if suelo == "azotea" else 1.0
	decor(c, 0.0, -70)
	var frente: Node2D = D.Azoteas.new() if suelo == "azotea" else D.Calle.new()
	if suelo == "azotea":
		frente.set("length", x1)
	else:
		frente.set("hora", 2)
		frente.set("cierre", true)
	decor(frente, 0.0, -58)


func perfil_ambiente() -> String:
	return "kor_" + _suelo if sky_mode == "korugar" else super.perfil_ambiente()


func _bounds_color() -> Color:
	return Color(0.78, 0.86, 1.0) if sky_mode == "korugar" else super._bounds_color()


func _draw_under(x0: float, x1: float, front: float) -> void:
	if sky_mode == "korugar":
		_floor.draw_rect(Rect2(x0, front, x1 - x0, 700), D.ACERO_0)
	else:
		super._draw_under(x0, x1, front)


func _draw_ground(a: float, b: float, back: float, front: float) -> void:
	if sky_mode == "korugar":
		D.Pinta.suelo(_floor, _suelo, a, b, back, front, cam.get_screen_center_position().x)
	else:
		super._draw_ground(a, b, back, front)


## El ejército de Korugar lleva el mismo uniforme que en los capítulos 6 y 7.
func _on_enemy_spawned(en: Enemy) -> void:
	var dron: Drone = en as Drone
	if dron != null:   # las defensas de la órbita también son de Korugar
		dron.uniforme_korugar()
		burst("ring", en.wx, en.wz, 0.0, Color(1.0, 0.42, 0.34), 0.6)
		return
	super._on_enemy_spawned(en)
	if sky_mode == "korugar" and en.rig is SoldierRig:
		en.rig.uniforme_korugar()


func spawn_projectile(team: int, from: Vector3, vel: Vector3, dmg: float, opts: Dictionary = {}) -> Projectile:
	var p: Projectile = super.spawn_projectile(team, from, vel, dmg, opts)
	if sky_mode == "korugar":
		p.tono = Color(1.0, 0.42, 0.34)
	return p


func _chamber(extra: bool = false) -> void:
	stage("night", 2000, 420.0, 190.0)
	var ch: Node2D = C2.Chamber.new()
	decor(ch, 0.0, -60)
	ch.position = Vector2.ZERO
	guardians_row(660.0, 5, 300.0)
	if extra:
		npc("kilowog", 200.0, 120.0, 1)
		npc("salaak", 1550.0, 120.0, -1)
		npc("tomar_re", 1700.0, 200.0, -1)


# ---------------------------------------------------------------- 1. una orden de emergencia

func _ph_orden() -> void:
	_chamber(true)
	cine.play([
		["cam", 1000.0, 400.0, 0.8, 1.0],
		["call", chapter_card],
		["wait", 2.4],
		["walk", 860.0],
		["line", "INVESTIGADOR", "Korugar ha cerrado sus fronteras, intercepta las comunicaciones del Cuerpo y detiene a quien nos ayudó."],
		["line", "ANCIANO", "La autoridad del Cuerpo debe restaurarse. Se autoriza una operación sobre Korugar."],
		["line", "HAL", "¿Para proteger a su gente... o para proteger nuestra reputación?"],
		["line", "TRADICIONALISTA", "Sinestro ya no responde a nuestras comunicaciones, Jordan. La decisión está tomada."],
		["fade", 0.9],
	], next_phase)


# ---------------------------------------------------------------- 2. el Cuerpo se divide

func _ph_division() -> void:
	stage("oa", 4800, 400.0, 150.0)
	oa_decor(2400.0)
	npc("kilowog", 900.0, 60.0, -1)
	npc("tomar_re", 1600.0, 160.0, -1)
	npc("arisia", 2300.0, 80.0, -1)
	npc("chp", 2900.0, 200.0, -1)
	npc("salaak", 3600.0, 120.0, -1)
	talk_poi("kilowog", 860.0, 90.0, "Hablar con Kilowog", [
		["line", "KILOWOG", "No me gusta adónde va esto, Jordan. Entrené Linternas, no ejecutores de órdenes."],
	])
	talk_poi("tomar_re", 1560.0, 190.0, "Hablar con Tomar-Re", [
		["line", "TOMAR-RE", "Más avisos ignorados. Años de ellos. Esto no se arregla con una flota, Hal."],
	])
	talk_poi("arisia", 2260.0, 110.0, "Hablar con Arisia", [
		["line", "ARISIA", "Quiero ir. No a derribar defensas: a sacar a la gente de las calles."],
	])
	talk_poi("chp", 2860.0, 230.0, "Hablar con Ch'p", [
		["line", "CH'P", "Ánimo, equipo. Pero que nadie lo olvide: cuando los grandes se pelean, los pequeños pagan la cuenta."],
	])
	talk_poi("salaak", 3560.0, 150.0, "Hablar con Salaak", [
		["line", "SALAAK", "La cadena de mando existe por algo, Jordan."],
		["line", "SALAAK", "...Aunque empiezo a pensar que el procedimiento no justifica cualquier decisión."],
	])
	look_poi("informes", 4000.0, 160.0, "Revisar los informes de Korugar", [["line", "ANILLO", "Represalias contra colaboradores de Katma Tui. Propaganda: «Hal Jordan, agente desestabilizador»."]])
	battery_poi(2400.0, 120.0)
	add_poi("desplegar", 4500.0, 150.0, "Desplegarse en Korugar").set_meta("look", "glow")
	cine.play([["cam", 700.0, 470.0, 0.95, 1.2], ["line", "HAL", "Mismo Cuerpo. Distintas respuestas."], ["cam_free"]], func() -> void: hud.hint("walk"))
	hud.objective = "Prepárate · habla con el Cuerpo · despliégate"


func on_poi(id: String, _p: Prop) -> void:
	if id == "desplegar" and phase == "division":
		cine.play([
			["line", "KILOWOG", "Pequeño destacamento. Tú vas por delante, Jordan. Y vuelve."],
			["fade", 0.8],
		], next_phase)


# ---------------------------------------------------------------- 3. regreso a Korugar

## «La ciudad bajo vigilancia»: con Katma, localizar a perseguidos, apagar la
## vigilancia y escoltarlos sin pelear donde vive gente (los golpes de Hal
## en la zona habitada cuentan como daño colateral).
func _ph_vigilancia() -> void:
	_capital(4600.0, 500.0)
	katma = npc("katma", 700.0, 140.0, 1)
	title_card("LA CIUDAD BAJO VIGILANCIA", "Misión principal", "KORUGAR")
	for x in [1600.0, 2600.0, 3600.0]:
		var g := add_prop("generator", x, 40.0, 0.0)
		g.hp = 40.0
		g.modulate = Color(1.0, 0.85, 0.4)
	for x in [2000.0, 3000.0, 4100.0]:
		add_civ(x, randf_range(120.0, 230.0), true, false, KOR_SKIN)
	safe_x = 500.0
	safe_left = true
	cine.play([
		["cam", 900.0, 460.0, 0.9, 1.2],
		["line", "KATMA TUI", "Hal. La ciudad está peor que nunca. Han ido a por todos los que nos ayudaron."],
		["line", "KATMA TUI", "Apaga la vigilancia, encuéntralos y sácalos. Y nada de peleas entre las casas: aquí vive gente."],
		["cam_free"],
	], func() -> void:
		spawn_real([["infantry", 2400, 60], ["infantry", 3400, 200]], KOR)
		goal_n("Evacua a los perseguidos", func() -> int: return 3 - civs_left(), 3, _vig_end))


func _vig_end() -> void:
	var line: String = "Limpio. Sin destrozos en las calles." if _collateral == 0 else "Están a salvo. Aunque la calle ha pagado parte del precio."
	cine.play([
		["line", "KATMA TUI", line],
		["line", "KATMA TUI", "Hay alguien que quiere verte. Sabes quién."],
		["fade", 0.9],
	], next_phase)


func on_generator_down(_g: Prop) -> void:
	add_score("explore", 200)
	Sfx.play("explode", -4.0)
	if phase == "vigilancia" and _gens_left() == 0:
		say("ANILLO", "Vigilancia del distrito desactivada.", 2.0)
	elif phase == "defensas" and _gens_left() == 0:
		say("ANILLO", "Defensas orbitales fuera de combate.", 2.0)


func _gens_left() -> int:
	var n: int = 0
	for p in world.get_children():
		if p is Prop and (p as Prop).kind == "generator" and not (p as Prop).dead:
			n += 1
	return n


## Mientras queden cámaras, cada cierto tiempo llega otra patrulla.
func _tk_vigilancia(_d: float) -> void:
	if cine.active or _gens_left() == 0:
		return
	if fmod(phase_t, 14.0) < _d and enemies_alive() < 3:
		spawn_real([["infantry", hal.wx + 1100.0, 120]], KOR)
		say_once("vig_alarm", "KATMA TUI", "Mientras quede vigilancia, seguirán llegando.", 2.4)


## Cada pelea que termina a golpes en el distrito habitado cuenta como daño
## colateral (las rendiciones no).
func on_enemy_down(e: Node, surrendered: bool) -> void:
	super.on_enemy_down(e, surrendered)
	if phase == "vigilancia" and not surrendered:
		_collateral += 1
		if _collateral == 2:
			say("KATMA TUI", "¡Hal! Cuidado con las casas.", 1.8)


# ---------------------------------------------------------------- 4. la última conversación

func _ph_plataforma() -> void:
	_capital(2600.0, 900.0, "azotea")
	hal.alt = 300.0
	var sn: Node2D = npc_fly("sinestro", 1500.0, 100.0, 300.0, -1)
	cine.play([
		["cam", 1200.0, 380.0, 0.95, 1.0],
		["line", "SINESTRO", "Has vuelto a mi mundo para desestabilizarlo. Otra vez."],
		["line", "HAL", "He vuelto a por la gente que tus soldados persiguen."],
		["line", "SINESTRO", "La libertad sin seguridad es una palabra vacía, Hal."],
		["line", "SINESTRO", "Te enseñé a tener voluntad, Hal. No a confundirla con debilidad."],
		["line", "HAL", "¿De verdad crees que tu pueblo no es capaz de gobernarse?"],
		["wait", 1.6],
		["line", "SINESTRO", "...Todavía no están preparados."],
		["line", "HAL", "Entonces no me voy a retirar."],
		["line", "SINESTRO", "Lo sé. Siempre fuiste testarudo. Esperaba que eso cambiara."],
		["call", func() -> void: sn.set("facing", 1)],
		["wait", 1.4],
		["fade", 1.0],
	], next_phase)


# ---------------------------------------------------------------- 5. «entre dos fuegos»

func _orbit(x1: float = 3600.0) -> void:
	stage("korugar_space", x1, 900.0, 150.0)
	hal.alt = 320.0


## 1/5 Transportes civiles atrapados en el fuego cruzado.
func _ph_transportes() -> void:
	_orbit()
	add_ward(1300.0, 80.0, 300.0, "ship", 100.0)
	add_ward(1700.0, 220.0, 220.0, "ship", 100.0)
	npc_fly("kilowog", 600.0, 60.0, 260.0, 1)
	npc_fly("arisia", 500.0, 200.0, 340.0, 1)
	for n in _npcs:
		if is_instance_valid(n):
			ally_fight(n, 2.8, 10.0)
	cine.play([
		["call", func() -> void: title_card("ENTRE DOS FUEGOS", "Misión principal", "ÓRBITA DE KORUGAR")],
		["wait", 2.0],
		["line", "KILOWOG", "¡Las defensas de Sinestro nos esperaban! ¡Esto es una trampa!"],
		["line", "HAL", "Hay transportes civiles en medio. Primero ellos."],
	], func() -> void:
		spawn_real([["drone", 2600, 60, 320], ["drone", 2800, 200, 420], ["drone", 2400, 140, 260], ["drone", 3000, 100, 360]], KOR)
		goal("Defiende los transportes civiles", func() -> bool: return enemies_alive() == 0, next_phase))


## 2/5 Desactivar las defensas orbitales (disparan zonas marcadas).
func _ph_defensas() -> void:
	_orbit(4000.0)
	for p in [[1600.0, 60.0], [2500.0, 200.0], [3400.0, 120.0]]:
		var g := add_prop("generator", float(p[0]), float(p[1]), 0.0)
		g.hp = 60.0
		g.modulate = Color(1.0, 0.7, 0.5)
	_fire_t = 2.0
	goal_n("Desactiva las defensas orbitales", func() -> int: return 3 - _gens_left(), 3, next_phase)


func _tk_defensas(delta: float) -> void:
	if cine.active or _gens_left() == 0:
		return
	_fire_t -= delta
	if _fire_t <= 0.0:
		_fire_t = 2.6 - 0.25 * Game.diff()
		strike_at(hal.wx + randf_range(-200.0, 200.0), clampf(hal.wz + randf_range(-60.0, 60.0), 0.0, 260.0), 1.2, 120.0, 12.0, Color(1.0, 0.7, 0.3))


## 3/5 Proteger a los Linternas heridos.
func _ph_heridos() -> void:
	_orbit()
	var w := add_ward(900.0, 160.0, 220.0, "group", 110.0)
	w.set("radius", 750.0)
	npc_fly("tomar_re", 820.0, 140.0, 240.0, 1)
	npc_fly("chp", 980.0, 200.0, 200.0, 1)
	cine.play([["line", "TOMAR-RE", "Tenemos heridos. Ch'p y yo los sostenemos... pero no podemos defenderlos a la vez."]], func() -> void:
		spawn_real([["drone", 2400, 80, 300], ["drone", 2600, 200, 380], ["drone", 200, 140, 320], ["drone", 2800, 120, 260], ["drone", 300, 220, 420]], KOR)
		goal("Protege a los Linternas heridos", func() -> bool: return enemies_alive() == 0, next_phase))


## 4/5 Que el combate no alcance las zonas habitadas (el anillo orbital).
func _ph_zonas() -> void:
	_orbit()
	habitat = add_ward(500.0, 140.0, 120.0, "building", 120.0)
	habitat.set("radius", 900.0)
	hal.wx = 1400.0
	cine.play([["line", "ANILLO", "Anillo habitado a la izquierda. Si el combate llega allí, habrá víctimas."]], func() -> void:
		spawn_real([["drone", 2600, 80, 320], ["drone", 2900, 200, 400], ["drone", 3100, 120, 280], ["drone", 2700, 160, 460]], KOR)
		goal("Mantén el combate lejos de las zonas habitadas", func() -> bool: return enemies_alive() == 0, next_phase))


## 5/5 Abrir una ruta de evacuación y ver la operación fracasar.
func _ph_ruta() -> void:
	stage("korugar_space", 3000, 300.0, 150.0)
	var events: Array = []
	var ev := func(t: float, f: Callable) -> void: events.append([t, f])
	ev.call(0.4, func() -> void: say("HAL", "Abro un pasillo. ¡Transportes, detrás de mí!", 2.4))
	for i in 6:
		ev.call(1.4 + i * 2.0, spawn_ring.bind(300.0 + float((i * 71) % 240)))
	for i in 4:
		ev.call(2.4 + i * 2.8, spawn_mine.bind(280.0 + float((i * 89) % 220)))
	ev.call(6.0, spawn_formation.bind("v", 3))
	ev.call(14.0, _ruta_end)
	begin_guided(26000.0, events, 400.0)
	hud.objective = "Abre una ruta de evacuación"
	hud.hint("guided")


func _ruta_end() -> void:
	if phase != "ruta":
		return
	end_guided()
	clear_guided_props()
	clear_enemies()
	cine.play([
		["line", "SALAAK", "A todas las unidades: retirada. Repito, retirada. Las posiciones de Korugar resisten."],
		["line", "KILOWOG", "Ha sabido cada paso que íbamos a dar..."],
		["line", "ANILLO", "Alerta: una unidad del Cuerpo se dirige a una instalación con prisioneros. Clasificada como objetivo militar."],
		["line", "HAL", "¿Prisioneros? ¡Mando, respondan! ...Nada."],
		["line", "HAL", "Voy para allá."],
		["fade", 0.8],
	], next_phase)


# ---------------------------------------------------------------- 6. el precio de la obediencia

## Proteger la instalación del fuego de una unidad del Cuerpo: estando cerca
## del edificio, Hal desvía los disparos; si no, el edificio los recibe.
## Después, contener a la unidad y liberar a los prisioneros.
func _ph_prisioneros() -> void:
	_capital(3400.0, 1500.0)
	building = add_ward(1800.0, 40.0, 0.0, "building", 120.0)
	building.set("drain", 0.0)
	_kw_in = false
	_fire_t = 2.0
	for x in [1700.0, 1850.0, 2000.0]:
		add_civ(x, 120.0, true, false, KOR_SKIN)
	safe_x = 700.0
	safe_left = true
	add_rival(2900.0, 80.0, 320.0)
	add_rival(3100.0, 200.0, 400.0)
	goal("Desvía los disparos · contén a la unidad", func() -> bool: return rivals_left() == 0, _prisioneros_free)


func _tk_prisioneros(delta: float) -> void:
	if cine.active or rivals_left() == 0 or building == null:
		return
	_fire_t -= delta
	if _fire_t > 0.0:
		return
	_fire_t = 3.0 - 0.3 * Game.diff()
	var bx: float = building.get("wx")
	var from := Vector3(3000.0, 120.0, 420.0)
	if absf(hal.wx - bx) < 320.0:
		beam(from, Vector3(hal.wx, hal.wz, hal.alt + 120.0), Color(0.45, 1.0, 0.6))
		burst("guard", hal.wx, hal.wz, hal.alt + 120.0, Color(0.5, 1.0, 0.7), 1.0)
		add_score("constructs", 60)
	else:
		beam(from, Vector3(bx, 40.0, 260.0), Color(0.45, 1.0, 0.6))
		burst("boom", bx, 40.0, 260.0, Color(0.5, 1.0, 0.7), 1.2)
		building.set("hp", float(building.get("hp")) - 14.0)
		say_once("pr_def", "ANILLO", "Quédate junto al edificio para desviar los disparos.", 2.4)
		if float(building.get("hp")) <= 0.0:
			building.set("lost", true)
			on_ward_lost(building)
	if not _kw_in and phase_t > 8.0:
		_kw_in = true
		var kw: Node2D = npc_fly("kilowog", bx - 150.0, 160.0, 220.0, 1)
		cine.play([
			["line", "KILOWOG", "¿Contra los nuestros, Jordan? ...Me pongo a tu lado."],
			["line", "KILOWOG", "A veces, chico, proteger a alguien significa ponerse delante de quien está disparando."],
			["call", func() -> void: kw.set("facing", 1)],
		])


func _prisioneros_free() -> void:
	say("HAL", "¡Fuera todos! Hacia el oeste.", 2.0)
	goal_n("Libera a los prisioneros", func() -> int: return 3 - civs_left(), 3, func() -> void:
		cine.play([["line", "KILOWOG", "Acabamos de desobedecer a Oa los dos. Y no me arrepiento."], ["fade", 0.9]], next_phase))


# ---------------------------------------------------------------- 7-8. golpe y caída

func _ph_golpe() -> void:
	_capital(2600.0, 900.0)
	katma = npc("katma", 1200.0, 120.0, -1)
	var holo: Node2D = npc_fly("sinestro", 1700.0, 40.0, 380.0, -1)
	holo.modulate = Color(1.0, 0.9, 0.5, 0.55)
	cine.play([
		["cam", 1300.0, 420.0, 0.9, 1.0],
		["line", "SINESTRO", "Pueblo de Korugar: desde hoy no respondemos ante Oa. Nos liberamos de quienes nos juzgan desde lejos.", "serio"],
		["line", "SINESTRO", "Fuerzas militares y administración me jurarán lealtad directa. Quien se niegue, será tratado como enemigo.", "serio"],
		["line", "KATMA TUI", "Ya no se esconde. Ya ni siquiera lo llama seguridad."],
		["line", "HAL", "Es una dictadura. A plena luz."],
		["fade", 0.9],
	], next_phase)


func _ph_caida() -> void:
	_chamber(true)
	cine.play([
		["cam", 1000.0, 400.0, 0.8, 1.0],
		["walk", 860.0],
		["line", "TRADICIONALISTA", "Guerra abierta contra Korugar."],
		["line", "REFORMISTA", "Eso fracturaría el Cuerpo para siempre."],
		["line", "ANCIANO", "Hal Jordan. Has desobedecido otra vez. ¿Tienes algo que decir?"],
		["line", "HAL", "No voy a disculparme. Lo que está mal no se vuelve correcto por venir de una autoridad superior."],
		["fade", 0.8],
		["call", _holo_scene],
		["wait", 0.6],
		["line", "SINESTRO", "Hal. Has visto lo que son. Deja de defender un sistema que ha fallado."],
		["line", "HAL", "No voy a defender lo que está mal. Pero tampoco voy a convertirme en ti."],
		["wait", 1.0],
		["call", func() -> void:
			for n in _npcs:
				if is_instance_valid(n) and n.modulate.a < 0.9:
					n.queue_free()
			Sfx.play("ui_back", -4.0)],
		["wait", 1.0],
		["cam", 1200.0, 200.0, 0.45, 0.3],
		["wait", 2.6],
		["fade", 1.2],
	], _end_chapter)


func _holo_scene() -> void:
	clear_stage()
	stage("dusk", 2400, 900.0, 150.0)
	oa_decor(1700.0, true)
	var holo: Node2D = npc("sinestro", 1300.0, 100.0, -1)
	holo.modulate = Color(1.0, 0.9, 0.5, 0.55)
	cine.cam_target = Vector2(1100.0, 460.0)
