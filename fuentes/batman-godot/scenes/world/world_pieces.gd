class_name WorldPieces
extends RefCounted
## Fábrica de piezas de escenario (usada por los niveles).


static func building(parent: Node, x: float, width: float, roof_y: float, style: String, walkable_roof: bool, seed_: int) -> Building:
	var b := Building.new()
	b.position = Vector2(x, 0)
	b.width = width
	b.roof_y = roof_y
	b.style = style
	b.walkable_roof = walkable_roof
	b.seed_ = seed_
	parent.add_child(b)
	return b


static func platform(parent: Node, x: float, y: float, width: float, style: String = "metal") -> OneWayPlatform:
	var p := OneWayPlatform.new()
	p.position = Vector2(x, y)
	p.width = width
	p.style = style
	parent.add_child(p)
	return p


static func block(parent: Node, x: float, y: float, size: Vector2, style: String = "crate", occlude: bool = true) -> SolidBlock:
	var b := SolidBlock.new()
	b.position = Vector2(x, y)
	b.size = size
	b.style = style
	b.occlude = occlude
	parent.add_child(b)
	return b


static func lamp(parent: Node, x: float, y: float, radius: float = 430.0, hanging: bool = false, pole: float = 360.0) -> StreetLamp:
	var l := StreetLamp.new()
	l.position = Vector2(x, y)
	l.radius = radius
	l.hanging = hanging
	l.pole_height = pole
	parent.add_child(l)
	return l


static func gargoyle(parent: Node, x: float, y: float, face: int = 1, style: String = "gargoyle") -> Gargoyle:
	var g := Gargoyle.new()
	g.position = Vector2(x, y)
	g.face = face
	g.style = style
	parent.add_child(g)
	return g


static func hook(parent: Node, x: float, y: float) -> GrapplePoint:
	var g := GrapplePoint.new()
	g.position = Vector2(x, y)
	parent.add_child(g)
	return g
