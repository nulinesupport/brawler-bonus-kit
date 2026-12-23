extends RefCounted
## Brushes of the storm. Everything is a formula of its arguments: no state, no chance.

## Fixed numbers from 0 to 1: the same table in every copy of the piece.
static func table(many: int) -> PackedFloat32Array:
	var out := PackedFloat32Array()
	out.resize(many)
	for n in many:
		var v := (n * 374761393 + 668265263) & 0x7fffffff
		v = ((v ^ (v >> 13)) * 1274126177) & 0x7fffffff
		out[n] = float((v ^ (v >> 16)) % 10007) / 10006.0
	return out

## A soft oval of light: full in the middle, nothing at the edge.
static func glow(c: CanvasItem, at: Vector2, rx: float, ry: float, col: Color) -> void:
	var none := Color(col, 0.0)
	var cols := PackedColorArray([col, none, none, none])
	var before := at + Vector2(rx, 0.0)
	for i in 10:
		var a := TAU * (i + 0.5) / 10.0
		var b := TAU * (i + 1.0) / 10.0
		var mid := at + Vector2(cos(a) * rx, sin(a) * ry)
		var next := at + Vector2(cos(b) * rx, sin(b) * ry)
		c.draw_primitive(PackedVector2Array([at, before, mid, next]), cols, PackedVector2Array())
		before = next
