class_name Batarang
extends RefCounted
## Silueta del batarang (alas de murciélago), compartida por el proyectil y el HUD.


static func shape(s: float) -> PackedVector2Array:
	var half := [
		Vector2(0, -3), Vector2(3, -7), Vector2(4, -3), Vector2(10, -5), Vector2(17, -9),
		Vector2(15, -3), Vector2(13, 2), Vector2(9, 1), Vector2(6, 5), Vector2(3, 3), Vector2(0, 7),
	]
	var pts := PackedVector2Array()
	for p in half:
		pts.append((p as Vector2) * s)
	for i in range(half.size() - 2, 0, -1):
		var p2: Vector2 = half[i]
		pts.append(Vector2(-p2.x, p2.y) * s)
	return pts
