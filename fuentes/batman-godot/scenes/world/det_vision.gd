class_name DetVision
extends RefCounted
## Paleta semántica de la Visión Detective (contraste estilo Arkham). El visor
## (post.gdshader) apaga el escenario a un azul noche de bajo contraste y solo
## conserva los colores saturados; cada pieza se dibuja en el color de su papel:
##   · ámbar  — pistas, paneles, válvulas y demás interactuables
##   · cian   — rastreo: cables y tuberías hacia lo que desbloquean
##   · rojo   — enemigos
##   · verde ácido — balsas, ríos y cubas de ácido

const BG := Color("#0B1622")
const AMBER := Color("#FFB703")
const CYAN := Color("#00F5D4")
const RED := Color("#E63946")
const ACID := Color("#38B000")


## El tinte del nivel (CanvasModulate) oscurece todo lo que hay en el mundo: se
## compensa para que el visor reciba el color con toda su saturación.
static func hi(c: Color, a: float = -1.0) -> Color:
	var k: float = 1.0
	var lv: Node = GameState.level
	if lv != null and is_instance_valid(lv) and "base_modulate" in lv:
		var m: Color = lv.get("base_modulate")
		k = clampf(1.0 / maxf(maxf(m.r, m.g), maxf(m.b, 0.05)), 1.0, 3.0)
	return Color(c.r * k, c.g * k, c.b * k, c.a if a < 0.0 else a)


## true si Batman está a menos de `reach` del punto (en coordenadas globales).
static func player_near(pos: Vector2, reach: float) -> bool:
	var lv: Node = GameState.level
	if lv == null or not is_instance_valid(lv) or not "player" in lv:
		return false
	var p: Node2D = lv.get("player")
	return p != null and is_instance_valid(p) and p.global_position.distance_to(pos) < reach


## Marcador de interactuable: contorno pulsante, rombo encima y, si se da,
## un rótulo que crece cuando Batman entra en rango.
static func marker(ci: CanvasItem, center: Vector2, radius: float, t: float, label: String = "", near: bool = false) -> void:
	var k: float = 0.5 + 0.5 * sin(t * 4.0)
	var col: Color = hi(AMBER, 0.6 + 0.35 * k)
	ci.draw_arc(center, radius + k * 4.0, 0.0, TAU, 32, col, 2.5, true)
	if near:
		ci.draw_arc(center, radius + 10.0 + k * 6.0, 0.0, TAU, 32, hi(AMBER, 0.3), 1.5, true)
	var d: Vector2 = center + Vector2(0, -radius - 28.0 - k * 4.0)
	var s: float = 9.0 + k * 2.5
	ci.draw_colored_polygon(PackedVector2Array([d + Vector2(0, -s), d + Vector2(s, 0), d + Vector2(0, s), d + Vector2(-s, 0)]), col)
	if label != "":
		var f: Font = UIKit.mono_font()
		var fs: int = 16 if near else 12
		var w: float = f.get_string_size(label, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
		ci.draw_string(f, d + Vector2(-w * 0.5, -s - 10.0), label, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, hi(AMBER, 0.95 if near else 0.7))


## Contorno ámbar de un interactuable rectangular (paneles, consolas).
static func outline_rect(ci: CanvasItem, r: Rect2, t: float) -> void:
	var k: float = 0.5 + 0.5 * sin(t * 4.0)
	ci.draw_rect(r.grow(4.0 + k * 3.0), hi(AMBER, 0.55 + 0.4 * k), false, 3.0)


## Cable o tubería de rastreo en cian: trazo tenue con pulsos que viajan desde
## el primer punto hacia el último (hacia lo que desbloquea). `live` = aún por
## resolver (pulsos vivos); si no, queda un trazo fijo y apagado.
static func trace(ci: CanvasItem, pts: PackedVector2Array, t: float, live: bool = true) -> void:
	if pts.size() < 2:
		return
	ci.draw_polyline(pts, hi(CYAN, 0.28 if live else 0.14), 3.0 if live else 2.0, true)
	if not live:
		return
	var total: float = 0.0
	for i in range(1, pts.size()):
		total += pts[i - 1].distance_to(pts[i])
	if total <= 1.0:
		return
	var n: int = clampi(int(total / 90.0), 2, 40)
	for j in n:
		var dist: float = fposmod(t * 160.0 + j * total / n, total)
		var acc: float = 0.0
		for i in range(1, pts.size()):
			var seg: float = pts[i - 1].distance_to(pts[i])
			if acc + seg >= dist:
				var p: Vector2 = pts[i - 1].lerp(pts[i], (dist - acc) / maxf(seg, 0.001))
				ci.draw_circle(p, 4.0, hi(CYAN, 0.95))
				break
			acc += seg
