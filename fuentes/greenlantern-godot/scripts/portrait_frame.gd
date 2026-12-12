class_name PortraitFrame
extends LanternPortrait
## Ficha de retrato del Archivo del Cuerpo: el mismo componente que los
## diálogos (LanternPortrait), quieto y sin habla. PNG de 512 px en
## res://assets/art/retratos/<key>.png; si falta, hueco «RETRATO PENDIENTE».


static func make(key_: String, name_: String, side: float, locked: bool = false) -> PortraitFrame:
	var p := PortraitFrame.new()
	p.portrait_key = key_
	p.dim = locked
	p.hero = key_ in ["hal", "abin_sur", "sinestro"]
	p.initials = Reparto.initials(name_)
	p.custom_minimum_size = Vector2(side, side)
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return p
