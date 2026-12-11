extends Node
## GameState — estado global de la partida, progresión y SaveSystem.
## Indicadores principales: Salud, Miedo (intimidación) e Inteligencia (detective).

signal stats_changed(health: int, max_health: int, fear_level: float, combo: int)
signal stealth_state_changed(is_hidden: bool)
signal visibility_changed(value: float)
signal detective_changed(on: bool)
signal gadget_changed(gadget_name: String)
signal dossier_changed
signal toast(text: String)

const GAME_TITLE := "BATMAN: BEGINS"


## Versión del juego (fuente única: application/config/version de project.godot;
## se sube con herramientas/version.py).
static func version() -> String:
	return str(ProjectSettings.get_setting("application/config/version", "0.0.0"))
const GAME_SUBTITLE := "EAST END · PRIMERA MISIÓN"

# Paleta cromática oficial del proyecto
const COLOR_ABYSS := Color("#020305")
const COLOR_NIGHT_BLUE := Color("#070B12")
const COLOR_STEEL_GRAY := Color("#8FB3C4")
const COLOR_AGED_GOLD := Color("#C9A24B")
const COLOR_SIGNAL_GREEN := Color("#00FF66")
const COLOR_DANGER_RED := Color("#DC2626")

const SAVE_PATH := "user://partida.json"
const SETTINGS_PATH := "user://ajustes.json"
const LEVEL_SCENE := "res://scenes/levels/EastEnd_Demo.tscn"
const TITLE_SCENE := "res://scenes/ui/Title.tscn"

const GADGETS := {
	"disco": {
		"name": "Batarang",
		"desc": "Batarang de fibra de carbono con filo romo, fabricado por WayneTech. Aturde enemigos (incluso a los acorazados), revienta farolas y, al chocar contra una pared, crea una distracción sonora.",
	},
	"humo": {
		"name": "Lanzador de humo",
		"desc": "Nube densa de 6 s. Los enemigos dentro pierden tu rastro; tú te vuelves invisible mientras estés en ella. Cargas limitadas.",
	},
	"gancho": {
		"name": "Batgarra",
		"desc": "Te impulsa hasta salientes, gárgolas y vigas. Siempre equipado (tecla de gancho).",
	},
	"carga": {
		"name": "Gel explosivo",
		"desc": "Explosivo de expansión controlada para muros debilitados. Se coloca en puntos estructurales detectados con el modo detective.",
	},
	"vision": {
		"name": "Visión detective",
		"desc": "Modo detective: revela enemigos tras las paredes, su estado y armamento, rutas de luz y pruebas físicas.",
	},
}

const DOCUMENTS := {
	"doc_prensa": {
		"title": "Gotham Gazette: «El East End, a oscuras»",
		"body": "Tercer apagón del mes en el East End. La compañía eléctrica culpa al robo de cobre; los vecinos, a la falta de patrullas. «Aquí la policía solo viene a cobrar», declara un comerciante que prefiere no dar su nombre.",
	},
	"doc_parte": {
		"title": "Parte del GCPD n.º 4471 (archivado)",
		"body": "Denuncia por disparos en el almacén Hollis & Grant. Unidad asignada: ninguna. Nota manuscrita al margen: «Orden de arriba. No tocar.» La firma está tachada.",
	},
	"doc_muelle14": {
		"title": "Hoja de turnos del Muelle 14",
		"body": "«Jueves, 03:00. Patrulla del puerto: NINGUNA (orden verbal de la comisaría central). Si aparece un coche patrulla, es de los nuestros. El señor Cobblepot quiere el envío en el barco antes del amanecer.»",
	},
	"doc_gordon": {
		"title": "Informe de Jim Gordon (copia sin registrar)",
		"body": "«Tercera vez este mes que una detención en el Muelle 14 se anula antes de llegar al calabozo. Pido una investigación interna. Sé que este informe no saldrá de la mesa del sargento.» — J. G. · Copia entregada en mano a Batman en la azotea de la comisaría central.",
	},
	"doc_enygma": {
		"title": "Acertijo de Enygma (descifrado en la Batcueva)",
		"body": "«Tengo alas que no vuelan y huesos sin carne. Guardo el pasado tras el cristal y de noche nadie me visita… salvo tú.» — Respuesta: el Museo de Gotham. Nota de Batman: la Sala Central era atrezo. Alfred trianguló la señal maestra del hackeo de WayneTech hasta un nodo escondido justo debajo de la comisaría central del GCPD, en los niveles sellados del viejo metro. No figura en ningún plano.",
	},
	"doc_guarida": {
		"title": "Registro de consumo · Subsuelo de la comisaría central",
		"body": "Factura eléctrica del sótano del GCPD: +412 % en doce meses. Partida sin asignar. Nota manuscrita de Jim Gordon: «Mantenimiento dice que son las calderas. Las calderas llevan apagadas desde marzo.» Bajo la nota, una línea de fibra óptica con el sello de WayneTech, robada de un almacén de Torre Wayne.",
	},
	"doc_contabilidad": {
		"title": "Archivo de Enygma: «Ciencias Aplicadas, resuelto»",
		"body": "Cruce de fechas en la terminal de Edward Nygma: cada partida opaca de Ciencias Aplicadas de Empresas Wayne (fibras de Kevlar, placas de carbono, un vehículo de grado militar «dado de baja») precede en días a un avistamiento del murciélago en Gotham. Al pie, en verde: «¿Quién paga el traje? El hombre que nunca está en sus fiestas.»",
	},
	"doc_ace_turnos": {
		"title": "Parte de turnos · Ace Chemicals",
		"body": "Turno de noche: catorce operarios fichados a las 22:00. Ninguno ha fichado la salida. Al pie, con rotulador verde: «Público cautivo. Sin público, un acertijo es solo una pregunta.»",
	},
	"doc_ace_emision": {
		"title": "Guion de la emisión de medianoche (incautado)",
		"body": "Archivo de la cabina de control de Edward Nygma: «00:00 — rostro en todas las pantallas. 00:01 — la pregunta. 00:02 — la respuesta.» El último punto está escrito, borrado y vuelto a escribir once veces. Nunca llegó a emitirse.",
	},
	"doc_cobblepot": {
		"title": "Nota interna de los hombres de Cobblepot",
		"body": "«Nadie habla con nadie hasta que el envío salga. Si alguien pregunta por el señor Cobblepot, no lo conocéis. Si alguien pregunta por el murciélago de los tejados, no existe. El señor Cobblepot no tolera los retrasos ni los chivatos.»",
	},
}

const CLUES := {
	"sangre": {
		"title": "Rastro de sangre",
		"text": "Sangre fresca, menos de dos horas. El goteo se aleja hacia la puerta trasera: el herido salió por su propio pie.",
	},
	"casquillos": {
		"title": "Casquillos 7,62 mm",
		"text": "Cuatro casquillos de fusil sobre la pasarela. El tirador disparaba desde arriba, a cubierto de la luz.",
	},
	"impacto": {
		"title": "Impacto de bala",
		"text": "Ángulo descendente de unos 34°. La trayectoria parte de la pasarela, no de la planta baja.",
	},
	"manifiesto_gcpd": {
		"title": "Manifiesto con sello del GCPD",
		"text": "Albarán del envío del Muelle 14: «Material incautado · Depósito de pruebas del GCPD · Destrucción autorizada». Las cajas nunca llegaron al horno.",
	},
	"fusiles_gcpd": {
		"title": "Fusiles del depósito de pruebas",
		"text": "Fusiles de asalto con etiquetas amarillas de pruebas policiales. Números de caso de 2009 a 2011: alguien dentro del GCPD los está vendiendo.",
	},
	"radio_gcpd": {
		"title": "Radio policial del puerto",
		"text": "Una radio del GCPD sintonizada en la frecuencia del puerto. Última transmisión de la central: «Ignoren el aviso del teniente Gordon sobre el Muelle 14. Ninguna unidad al puerto». La policía no vigila a Cobblepot: le avisa.",
	},
	"ace_cisterna": {
		"title": "Albarán de la cisterna",
		"text": "Compuestos clorados desviados de su destino a la Torre de Mezclas esta misma tarde. Firma del jefe de turno falsificada: la rúbrica termina en un signo de interrogación.",
	},
	"ace_valvula": {
		"title": "Válvula de seguridad precintada",
		"text": "La válvula de alivio del patio está forzada y precintada con un sello verde con «?». Sin alivio, toda la presión de la torre irá a parar a la chimenea principal.",
	},
	"ace_cable": {
		"title": "Fibra de emisión",
		"text": "Fibra óptica con el sello de WayneTech, la misma robada para la guarida bajo la comisaría. Sube por el mástil hasta la antena de la sala de control: desde ahí saldrá la emisión.",
	},
	"ace_credencial": {
		"title": "Credencial de un operario",
		"text": "Credencial del turno de noche junto a una brida cortada. Han maniatado a los operarios y los han llevado hacia el ala norte: rehenes para que el GCPD no entre.",
	},
	"telefono": {
		"title": "Teléfono desechable",
		"text": "Último mensaje recibido: «Muelle 14. 03:00. Traed el resto. El señor Cobblepot supervisará la entrega en persona». Remitente: número oculto.",
	},
}

const CHARACTERS := {
	"Bruce Wayne / Batman": "Treinta años. Heredero de Empresas Wayne. A los ocho años vio morir a Thomas y Martha Wayne a manos de Joe Chill, un atracador con un revólver del .38. Henri Ducard lo entrenó en el Himalaya. En 2012 abandona la fachada de playboy: frío, calculador, brutalidad controlada. Tiene una sola regla: nadie muere.",
	"Alfred Pennyworth": "Cincuenta y cinco años. Mayordomo de la familia Wayne, estratega logístico y médico de la Batcueva. Postura rígida, elegancia británica y un sarcasmo quirúrgico que rara vez falla el blanco.",
	"Thomas Wayne": "Cirujano jefe del Gotham General y filántropo. Impulsó la Fundación Wayne para abrir hospitales y clínicas gratuitas en los barrios que la ciudad había olvidado. Asesinado en el Callejón del Crimen en 1990, a las 22:47 HRS, a la salida del cine con su mujer y su hijo Bruce.",
	"Martha Wayne": "Filántropa y alma de la Fundación Wayne. Defendió los orfanatos y los hospitales de Gotham, y pagaba de su bolsillo los comedores del East End. Su collar de perlas fue lo último que Joe Chill intentó llevarse. Asesinada junto a Thomas en el Callejón del Crimen en 1990.",
	"Joe Chill": "Atracador callejero común. Un revólver del calibre .38, un collar de perlas y una noche que Gotham no olvidará.",
	"Henri Ducard / Ra's al Ghul": "Cuarenta y siete años. Demacrado, facciones angulares y mirada gélida; los Pozos de Lázaro le dejan una agresividad feral y espasmódica. Maestro y adversario de Bruce en el Himalaya.",
	"Lucius Fox": "Cincuenta y cuatro años. CEO calculador de Empresas Wayne en la Torre Wayne y maestro de la contabilidad fantasma. Creador del traje de Kevlar y fibra de carbono y del Batmóvil de grado militar.",
	"Jim Gordon": "Treinta y seis años. Robusto, gabardina, gafas y bigote. Un policía íntegro, agotado por la corrupción del GCPD.",
	"Oswald Cobblepot": "El Pingüino, cincuenta y nueve años. Aristócrata mafioso: esmoquin, boquilla de marfil, paraguas trucado y un temperamento explosivo. Controla el contrabando de armas del East End.",
	"Edward Nygma / Enygma": "Cuarenta y un años. Genio maníaco, teatral y narcisista. Pasa de la burla altiva a estallidos de ira erráticos cuando alguien resuelve sus acertijos. Su mayor enigma es también su mayor debilidad: necesita que el mundo sepa lo listo que es.",
}
## Retrato (CinePortrait) de cada ficha de CHARACTERS.
const CHARACTER_PORTRAITS := {
	"Bruce Wayne / Batman": "batman", "Alfred Pennyworth": "alfred", "Thomas Wayne": "thomas", "Martha Wayne": "martha",
	"Joe Chill": "chill", "Henri Ducard / Ra's al Ghul": "ducard", "Lucius Fox": "lucius",
	"Jim Gordon": "gordon", "Oswald Cobblepot": "cobblepot", "Edward Nygma / Enygma": "nygma",
}

var max_health: int = 100
var health: int = 100
var fear_level: float = 0.0
var intelligence: int = 10
var combo_count: int = 0
var best_combo: int = 0
var combo_timer: float = 0.0
var is_in_shadow: bool = false
var visibility: float = 1.0
var detective_mode: bool = false
var suit_level: int = 1

var usable_gadgets: Array[String] = ["disco", "humo"]
var gadget_index: int = 0
var smoke_charges: int = 3

var documents: Array = []
var clues: Array = []
var flags: Dictionary = {}
var ko_enemies: Array = []
var checkpoint_id: String = "inicio"
var stats: Dictionary = {}
var in_level: bool = false
var continue_requested: bool = false

var settings: Dictionary = {
	"music": 0.8,
	"sfx": 1.0,
	"ambience": 0.8,
	"shake": 1.0,
	"subtitles": true,
	"fullscreen": false,
	"render_full": false,
	## Perfil gráfico: 0 = Alto (PC con GPU), 1 = Medio (portátil / gráfica
	## integrada), 2 = Aula / Sin GPU (renderizado por CPU: llvmpipe…).
	"gfx_profile": 0,
	## true cuando el jugador eligió el perfil a mano: desde entonces la
	## autodetección del arranque ya no lo cambia.
	"gfx_manual": false,
	## Controlador táctil: 0 = Auto (móvil/tablet o al tocar la pantalla),
	## 1 = siempre activado, 2 = desactivado. Opacidad y tamaño ajustables.
	"touch_mode": 0,
	"touch_opacity": 0.6,
	"touch_size": 1.0,
	## true cuando se ha visto (o saltado) el mini tutorial del mando táctil.
	"touch_tutorial_done": false,
}

var camera: Camera2D = null
var level: Node = null


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	get_tree().root.size_changed.connect(apply_render_scale)
	get_tree().node_added.connect(_on_node_added)
	load_settings()
	reset_run()
	_detect_after_start.call_deferred()


func reset_run() -> void:
	health = max_health
	fear_level = 0.0
	intelligence = 10
	combo_count = 0
	best_combo = 0
	detective_mode = false
	gadget_index = 0
	smoke_charges = 3
	documents = []
	clues = []
	flags = {}
	ko_enemies = []
	checkpoint_id = "inicio"
	stats = {"silent": 0, "takedowns": 0, "counters": 0, "alerts": 0, "time": 0.0, "hits_taken": 0, "deaths": 0}


func _process(delta: float) -> void:
	_update_time_scale()
	if not in_level or get_tree().paused:
		return
	stats["time"] = float(stats["time"]) + delta
	if combo_count > 0:
		combo_timer -= delta
		if combo_timer <= 0.0:
			break_combo()


# ------------------------------------------------------------------ indicadores

func _emit_stats() -> void:
	stats_changed.emit(health, max_health, fear_level, combo_count)


func apply_damage(amount: int) -> void:
	health = clampi(health - amount, 0, max_health)
	stats["hits_taken"] = int(stats["hits_taken"]) + 1
	combo_count = 0
	_emit_stats()


func heal_full() -> void:
	health = max_health
	_emit_stats()


func register_hit(fear_gain: float = 5.0) -> void:
	combo_count += 1
	combo_timer = 2.4
	best_combo = maxi(best_combo, combo_count)
	add_fear(fear_gain)


func break_combo() -> void:
	combo_count = 0
	_emit_stats()


func add_fear(amount: float) -> void:
	fear_level = clampf(fear_level + amount, 0.0, 100.0)
	_emit_stats()


func add_intelligence(amount: int) -> void:
	intelligence += amount
	_emit_stats()


func set_shadow_state(hidden: bool) -> void:
	if is_in_shadow != hidden:
		is_in_shadow = hidden
		stealth_state_changed.emit(is_in_shadow)


func set_visibility(v: float) -> void:
	if absf(v - visibility) > 0.01:
		visibility = v
		visibility_changed.emit(v)


# ------------------------------------------------------------------ gadgets / visor

func toggle_detective() -> void:
	detective_mode = not detective_mode
	detective_changed.emit(detective_mode)
	AudioManager.play("hack" if detective_mode else "ui_move", Vector2.INF, -6.0, 0.0)


func set_detective(on: bool) -> void:
	if detective_mode != on:
		toggle_detective()


func current_gadget() -> String:
	if usable_gadgets.is_empty():
		return ""
	return usable_gadgets[clampi(gadget_index, 0, usable_gadgets.size() - 1)]


func cycle_gadget() -> void:
	if usable_gadgets.is_empty():
		return
	gadget_index = (gadget_index + 1) % usable_gadgets.size()
	gadget_changed.emit(current_gadget())
	AudioManager.play("ui_move", Vector2.INF, -8.0, 0.0)


# ------------------------------------------------------------------ expedientes

func add_document(id: String) -> void:
	if id in documents:
		return
	documents.append(id)
	dossier_changed.emit()
	toast.emit("EXPEDIENTE OBTENIDO · " + String(DOCUMENTS[id]["title"]))


func add_clue(id: String) -> void:
	if id in clues:
		return
	clues.append(id)
	add_intelligence(1)
	dossier_changed.emit()


func mark_ko(enemy_id: String) -> void:
	if not enemy_id in ko_enemies:
		ko_enemies.append(enemy_id)


# ------------------------------------------------------------------ efectos globales

## Escala de tiempo «de fondo» (cámara lenta de los QTE). El hitstop siempre
## vuelve a ella, aunque varios impactos se solapen.
var time_base: float = 1.0
## Fin del hitstop en curso (reloj real, ms); 0 = ninguno.
var _hitstop_end: int = 0


func set_time_base(s: float) -> void:
	time_base = s
	if _hitstop_end == 0 or Time.get_ticks_msec() >= _hitstop_end:
		_hitstop_end = 0
		Engine.time_scale = s


func reset_time() -> void:
	_hitstop_end = 0
	time_base = 1.0
	Engine.time_scale = 1.0


## Congela un instante el juego al golpear. El final lo vigila _process con el
## reloj real: un temporizador puede adelantarse al reloj con un tirón de
## fotogramas (sobre todo en la web) y dejar el juego atascado a cámara lenta.
func hitstop(duration: float, scale: float = 0.08) -> void:
	_hitstop_end = maxi(_hitstop_end, Time.get_ticks_msec() + int(duration * 1000.0))
	Engine.time_scale = minf(scale, time_base)


## Devuelve la escala de fondo al acabar el último hitstop y corrige cualquier
## escala que se haya quedado distinta de la de fondo.
func _update_time_scale() -> void:
	if _hitstop_end > 0:
		if Time.get_ticks_msec() < _hitstop_end:
			return
		_hitstop_end = 0
	if not is_equal_approx(Engine.time_scale, time_base):
		Engine.time_scale = time_base


func shake(amount: float, duration: float = 0.25) -> void:
	if camera != null and camera.has_method("shake"):
		camera.call("shake", amount * float(settings["shake"]), duration)


func make_noise(pos: Vector2, radius: float, source: String = "") -> void:
	get_tree().call_group("enemies", "hear_noise", pos, radius, source)


# ------------------------------------------------------------------ SaveSystem

func has_save() -> bool:
	return FileAccess.file_exists(SAVE_PATH)


func save_game() -> void:
	var data := {
		"version": 1,
		"checkpoint": checkpoint_id,
		"fear": fear_level,
		"intelligence": intelligence,
		"best_combo": best_combo,
		"smoke": smoke_charges,
		"documents": documents,
		"clues": clues,
		"flags": flags,
		"ko": ko_enemies,
		"stats": stats,
	}
	var f := FileAccess.open(SAVE_PATH, FileAccess.WRITE)
	if f != null:
		f.store_string(JSON.stringify(data, "\t"))
		f.close()


func load_game() -> bool:
	if not has_save():
		return false
	var f := FileAccess.open(SAVE_PATH, FileAccess.READ)
	if f == null:
		return false
	var parsed: Variant = JSON.parse_string(f.get_as_text())
	f.close()
	if typeof(parsed) != TYPE_DICTIONARY:
		return false
	var d: Dictionary = parsed
	reset_run()
	checkpoint_id = String(d.get("checkpoint", "inicio"))
	fear_level = float(d.get("fear", 0.0))
	intelligence = int(d.get("intelligence", 10))
	best_combo = int(d.get("best_combo", 0))
	smoke_charges = int(d.get("smoke", 3))
	documents = d.get("documents", [])
	clues = d.get("clues", [])
	flags = d.get("flags", {})
	ko_enemies = d.get("ko", [])
	var st: Dictionary = d.get("stats", {})
	for k in st.keys():
		stats[k] = st[k]
	health = max_health
	return true


func delete_save() -> void:
	if has_save():
		DirAccess.remove_absolute(ProjectSettings.globalize_path(SAVE_PATH))


func new_game() -> void:
	reset_run()
	continue_requested = false


func save_settings() -> void:
	apply_settings()
	# Los deslizadores llaman aquí en cada paso del arrastre: la escritura en
	# disco (IndexedDB en la web) se agrupa y se hace una sola vez al soltar.
	if _save_pending:
		return
	_save_pending = true
	if is_inside_tree():
		get_tree().create_timer(0.35, true, false, true).timeout.connect(flush_settings)
	else:
		flush_settings()


var _save_pending: bool = false


## Escribe los ajustes ya (también al salir del juego).
func flush_settings() -> void:
	_save_pending = false
	var f := FileAccess.open(SETTINGS_PATH, FileAccess.WRITE)
	if f != null:
		f.store_string(JSON.stringify(settings))
		f.close()


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST or what == NOTIFICATION_EXIT_TREE:
		if _save_pending:
			flush_settings()


func load_settings() -> void:
	if FileAccess.file_exists(SETTINGS_PATH):
		var f := FileAccess.open(SETTINGS_PATH, FileAccess.READ)
		if f != null:
			var parsed: Variant = JSON.parse_string(f.get_as_text())
			f.close()
			if typeof(parsed) == TYPE_DICTIONARY:
				for k in (parsed as Dictionary).keys():
					settings[k] = parsed[k]
	apply_settings()


func apply_settings() -> void:
	AudioManager.set_bus_volume("Music", float(settings["music"]))
	AudioManager.set_bus_volume("SFX", float(settings["sfx"]))
	AudioManager.set_bus_volume("Ambience", float(settings["ambience"]))
	apply_window_mode()
	apply_render_scale()
	_apply_graphics()
	var tc: Node = get_node_or_null("/root/TouchControls") if is_inside_tree() else null
	if tc != null:
		tc.call("settings_changed")


## En pantallas mayores que 1080p (monitores 4K, móviles con mucha densidad)
## el juego se dibuja a 1920×1080 y se escala: dibujar 8 millones de píxeles
## con niebla, luces y lluvia hundía los FPS. «render_full» lo desactiva.
func apply_render_scale() -> void:
	var win: Vector2i = get_tree().root.size
	var big: bool = float(win.x) * float(win.y) > 1920.0 * 1080.0 * 1.3
	var mode: int = Window.CONTENT_SCALE_MODE_VIEWPORT if big and not bool(settings.get("render_full", false)) else Window.CONTENT_SCALE_MODE_CANVAS_ITEMS
	if get_tree().root.content_scale_mode != mode:
		get_tree().root.content_scale_mode = mode


# ---------------------------------------------------------------- Perfiles gráficos

## «low» = perfil Medio o Aula (sin destellos aditivos ni post-proceso pesado).
signal graphics_changed(low: bool)

const GFX_ALTO := 0
const GFX_MEDIO := 1
const GFX_AULA := 2
const GFX_NAMES := ["Alto", "Medio", "Aula · Sin GPU"]
## Altura de la resolución interna 2D del mundo: Alto = 1920×1080 (nativa
## en pantallas de 1080p; en 4K solo con «render_full»), Medio = 1280×720,
## Aula = 960×540 (un 75 % menos de píxeles que rellenar que en Alto).
const GFX_WORLD_HEIGHT := [1080, 720, 540]
## Lluvia, chispas y partículas continuas.
const GFX_PARTICLES := [1.0, 0.45, 0.1]
## Fragmentos del nombre del adaptador que delatan renderizado por CPU.
const SOFTWARE_RENDERERS := ["llvmpipe", "swiftshader", "software", "softpipe", "lavapipe", "basic render"]
## Shaders que leen la pantalla (copia del búfer) y su versión ligera.
const SHADERS_LITE := {
	"res://scenes/shaders/wet_floor.gdshader": "res://scenes/shaders/wet_floor_lite.gdshader",
	"res://scenes/shaders/post.gdshader": "res://scenes/shaders/post_lite.gdshader",
}
## Shaders de ruido con un uniforme «lite» (menos octavas).
const SHADERS_LITE_FLAG := ["res://scenes/shaders/fog.gdshader", "res://scenes/shaders/sky.gdshader"]
## Capas transparentes a pantalla completa que en Aula se ocultan (overdraw).
const SHADERS_AULA_HIDE := ["res://scenes/shaders/fog.gdshader"]

## RenderHost activo: la interfaz del nivel se cuelga aquí, fuera del
## viewport reducido del mundo, para que los textos no pierdan nitidez.
var ui_host: Node = null
## Adaptador gráfico detectado al arrancar y si el perfil vino de la detección.
var gpu_name: String = ""
var software_renderer: bool = false
var gfx_auto: bool = false
var _gfx_applied: int = -1
var _msaa_default: int = -1


func gfx_profile() -> int:
	return clampi(int(settings.get("gfx_profile", GFX_ALTO)), GFX_ALTO, GFX_AULA)


func gfx_name(p: int = -1) -> String:
	return String(GFX_NAMES[gfx_profile() if p < 0 else clampi(p, 0, 2)])


## Medio o Aula: sin destellos aditivos ni post-proceso pesado.
func low_gfx() -> bool:
	return gfx_profile() >= GFX_MEDIO


## Aula / Sin GPU: sin luces 2D, niebla ni MSAA.
func aula_gfx() -> bool:
	return gfx_profile() == GFX_AULA


func particle_scale() -> float:
	return float(GFX_PARTICLES[gfx_profile()])


## Escala de resolución del mundo para una pantalla de «px_height» píxeles
## físicos (el HUD, los menús y los diálogos siempre a resolución nativa).
func world_render_scale(px_height: float = 1080.0) -> float:
	var h: int = int(GFX_WORLD_HEIGHT[gfx_profile()])
	if gfx_profile() == GFX_ALTO and bool(settings.get("render_full", false)):
		return 1.0
	return minf(1.0, float(h) / maxf(px_height, 1.0))


## Dónde colgar la interfaz de un nivel (HUD, menú de pausa, paneles).
func ui_parent(fallback: Node) -> Node:
	if ui_host != null and is_instance_valid(ui_host) and ui_host.is_inside_tree():
		return ui_host
	return fallback


## Elección del jugador (Configuración o Pausa): se guarda y desactiva la
## autodetección en los siguientes arranques.
func set_gfx_profile(p: int, manual: bool = true) -> void:
	settings["gfx_profile"] = clampi(p, GFX_ALTO, GFX_AULA)
	settings["gfx_manual"] = manual
	gfx_auto = gfx_auto and not manual
	save_settings()


## Compatibilidad (pruebas): «bajo» = Aula / Sin GPU. No cuenta como elección
## del jugador, así que no desactiva la autodetección.
func set_low_gfx(on: bool) -> void:
	set_gfx_profile(GFX_AULA if on else GFX_ALTO, false)


## Ajustes de versiones anteriores (selector Alto/Bajo).
func _migrate_gfx() -> void:
	if settings.has("low_gfx"):
		var low: bool = bool(settings["low_gfx"])
		settings.erase("low_gfx")
		if low and int(settings.get("gfx_profile", 0)) == GFX_ALTO:
			settings["gfx_profile"] = GFX_AULA
			settings["gfx_manual"] = true


## Si el juego corre sobre un rasterizador por CPU (llvmpipe, SwiftShader…) y
## el jugador no ha elegido perfil a mano, arranca en «Aula / Sin GPU».
func _autodetect_gfx(adapter_override: String = "") -> void:
	gpu_name = adapter_override if adapter_override != "" else _adapter_description()
	software_renderer = is_software_adapter(gpu_name)
	if bool(settings.get("gfx_manual", false)):
		gfx_auto = false
		return
	var tier: int = GFX_AULA if software_renderer else GFX_ALTO
	if not software_renderer and adapter_override == "":
		tier = _device_tier()
	settings["gfx_profile"] = tier
	gfx_auto = tier != GFX_ALTO


## Equipos modestos sin rasterizador por CPU: móviles y tablets arrancan en
## Medio; con 2 GB de memoria o 2 núcleos o menos, en Aula.
func _device_tier() -> int:
	if DisplayServer.get_name() == "headless":
		return GFX_ALTO
	var mobile: bool = OS.has_feature("android") or OS.has_feature("ios") or OS.has_feature("web_android") or OS.has_feature("web_ios")
	var cores: int = OS.get_processor_count()
	var mem_gb: float = 8.0
	if OS.has_feature("web"):
		var js: Variant = JavaScriptBridge.eval("(function(){try{var t=(navigator.maxTouchPoints||0)>0&&matchMedia('(pointer: coarse)').matches;return [t?1:0,navigator.hardwareConcurrency||4,navigator.deviceMemory||8].join(',');}catch(e){return '0,4,8';}})()", true)
		var parts: PackedStringArray = str(js).split(",")
		if parts.size() == 3:
			mobile = mobile or parts[0] == "1"
			cores = int(parts[1])
			mem_gb = float(parts[2])
	if (cores > 0 and cores <= 2) or mem_gb <= 2.0:
		return GFX_AULA
	return GFX_MEDIO if mobile else GFX_ALTO


static func is_software_adapter(adapter: String) -> bool:
	var low_name: String = adapter.to_lower()
	for k in SOFTWARE_RENDERERS:
		if low_name.contains(k):
			return true
	return false


## El nombre del adaptador no está disponible hasta que el renderizador
## dibuja su primer fotograma: se repite la detección y se aplica en caliente.
func _detect_after_start() -> void:
	await get_tree().process_frame
	var before: int = gfx_profile()
	_autodetect_gfx()
	if gfx_profile() != before:
		apply_settings()
	else:
		graphics_changed.emit(low_gfx())
	print("[Gráficos] adaptador «%s» · perfil %s%s" % [gpu_name, gfx_name(), " (auto)" if gfx_auto else ""])


func _adapter_description() -> String:
	if DisplayServer.get_name() == "headless":
		return ""
	var parts: PackedStringArray = [RenderingServer.get_video_adapter_name(), RenderingServer.get_video_adapter_vendor()]
	if OS.has_feature("web"):
		# el navegador puede enmascarar el nombre: se consulta el renderizador
		# real y si WebGL avisa de «rendimiento muy reducido» (sin GPU)
		var js: Variant = JavaScriptBridge.eval("""(function(){try{var c=document.createElement('canvas');var g=c.getContext('webgl2')||c.getContext('webgl');if(!g)return 'software';var e=g.getExtension('WEBGL_debug_renderer_info');var r=String(g.getParameter(e?e.UNMASKED_RENDERER_WEBGL:g.RENDERER));var h=document.createElement('canvas').getContext('webgl2',{failIfMajorPerformanceCaveat:true});return r+(h?'':' (software caveat)');}catch(x){return '';}})()""", true)
		if js != null:
			parts.append(str(js))
	return " · ".join(parts)


## Cada nodo nuevo con partículas continuas, luces 2D o shaders caros se
## registra para poder rebajarlo (o restaurarlo) en caliente.
func _on_node_added(n: Node) -> void:
	if n is CPUParticles2D or n is GPUParticles2D or n is Light2D:
		_gfx_register.call_deferred(n)
	elif n is CanvasItem and (n as CanvasItem).material is ShaderMaterial:
		_gfx_register.call_deferred(n)


func _gfx_register(n: Node) -> void:
	if not is_instance_valid(n) or not n.is_inside_tree():
		return
	if n is CPUParticles2D or n is GPUParticles2D:
		if bool(n.get("one_shot")) or n.has_meta("gfx_base"):
			return   # ráfagas de impacto: FX.burst ya las escala al crearlas
		n.set_meta("gfx_base", int(n.get("amount")))
		n.set_meta("gfx_tex", n.get("texture"))
		n.add_to_group("gfx_particles")
		_gfx_particles(n)
	elif n is Light2D:
		if n.has_meta("gfx_light"):
			return
		var l: Light2D = n as Light2D
		n.set_meta("gfx_light", l.enabled)
		n.set_meta("gfx_shadow", l.shadow_enabled)
		n.add_to_group("gfx_lights")
		_gfx_light(l)
	elif n is CanvasItem:
		var m: ShaderMaterial = (n as CanvasItem).material as ShaderMaterial
		if m == null or m.shader == null or n.has_meta("gfx_shader"):
			return
		var path: String = m.shader.resource_path
		if not (SHADERS_LITE.has(path) or path in SHADERS_LITE_FLAG):
			return
		n.set_meta("gfx_shader", path)
		n.add_to_group("gfx_shaders")
		_gfx_shader(n)


func _gfx_particles(n: Node) -> void:
	var base: int = int(n.get_meta("gfx_base", 1))
	var want: int = maxi(1, int(round(base * particle_scale())))
	if int(n.get("amount")) != want:
		n.set("amount", want)
	# Aula: la lluvia pasa a trazos opacos simples (sin degradado de alfa)
	var tex: Variant = n.get_meta("gfx_tex", null)
	if tex != null and tex == FX.streak_texture():
		var t: Texture2D = FX.streak_solid_texture() if aula_gfx() else tex
		if n.get("texture") != t:
			n.set("texture", t)


func _gfx_light(l: Light2D) -> void:
	l.enabled = bool(l.get_meta("gfx_light", true)) and not aula_gfx()
	l.shadow_enabled = bool(l.get_meta("gfx_shadow", false)) and gfx_profile() == GFX_ALTO


func _gfx_shader(n: Node) -> void:
	var m: ShaderMaterial = (n as CanvasItem).material as ShaderMaterial
	if m == null:
		return
	var path: String = String(n.get_meta("gfx_shader", ""))
	if SHADERS_LITE.has(path):
		var want: String = String(SHADERS_LITE[path]) if low_gfx() else path
		if m.shader == null or m.shader.resource_path != want:
			m.shader = load(want)
	else:
		m.set_shader_parameter("lite", low_gfx())
	if path in SHADERS_AULA_HIDE:
		var ci: CanvasItem = n as CanvasItem
		if aula_gfx():
			if not ci.has_meta("gfx_vis"):
				ci.set_meta("gfx_vis", ci.visible)
			ci.visible = false
		elif ci.has_meta("gfx_vis"):
			ci.visible = bool(ci.get_meta("gfx_vis"))
			ci.remove_meta("gfx_vis")


func _apply_graphics() -> void:
	var p: int = gfx_profile()
	if p == _gfx_applied:
		return
	_gfx_applied = p
	if not is_inside_tree():
		return
	var root: Window = get_tree().root
	if _msaa_default < 0:
		_msaa_default = root.msaa_2d
	root.msaa_2d = Viewport.MSAA_DISABLED if p == GFX_AULA else _msaa_default as Viewport.MSAA
	# Física a paso fijo (60 Hz): con FPS muy bajos se limita cuántos pasos se
	# encadenan por fotograma para no entrar en la espiral «más pasos → menos
	# FPS». Por debajo de ~12 FPS (Aula) el juego se ralentiza en vez de saltar.
	Engine.max_physics_steps_per_frame = [8, 6, 5][p]
	for n in get_tree().get_nodes_in_group("gfx_particles"):
		_gfx_particles(n)
	for n in get_tree().get_nodes_in_group("gfx_lights"):
		_gfx_light(n as Light2D)
	for n in get_tree().get_nodes_in_group("gfx_shaders"):
		_gfx_shader(n)
	graphics_changed.emit(low_gfx())


## Pantalla completa / ventana maximizada (en web, el navegador decide).
func apply_window_mode() -> void:
	if OS.has_feature("web") or DisplayServer.get_name() == "headless":
		return
	var want_full: bool = bool(settings.get("fullscreen", false))
	var mode: int = DisplayServer.window_get_mode()
	var is_full: bool = mode == DisplayServer.WINDOW_MODE_FULLSCREEN or mode == DisplayServer.WINDOW_MODE_EXCLUSIVE_FULLSCREEN
	if want_full and not is_full:
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN)
	elif not want_full and is_full:
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_MAXIMIZED)


func toggle_fullscreen() -> void:
	settings["fullscreen"] = not bool(settings.get("fullscreen", false))
	save_settings()


func format_time(secs: float) -> String:
	var s: int = int(secs)
	return "%02d:%02d" % [s / 60, s % 60]
