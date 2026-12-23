extends RefCounted
## Sand that runs over the floor: low ribbons that snake along the same invisible path, thin at both ends, never lines of rain, never dots.
const BODY := Color("f7c78a")
const LIT := Color("fff0c6")
const DARK := Color("43204c")

## line: the path from the tail to the head. wide: px in the middle. alpha: how strong it is now.
static func ribbon(c: CanvasItem, line: PackedVector2Array, wide: float, alpha: float, seed_n: int, clock: float, rich: bool) -> void:
	var n := line.size()
	var soft := PackedColorArray()
	var body := PackedColorArray()
	var lit := PackedColorArray()
	for i in n:
		var u := float(i) / (n - 1)
		var k := pow(sin(u * PI), 0.8) * alpha
		soft.append(Color(DARK, 0.20 * k))
		body.append(Color(BODY, 0.34 * k))
		lit.append(Color(LIT, 0.85 * k))
	c.draw_polyline_colors(Transform2D(0.0, Vector2(0, wide * 0.75)) * line, soft, wide)
	c.draw_polyline_colors(line, body, wide * 1.5)
	c.draw_polyline_colors(line.slice(2, n - 2), body.slice(2, n - 2), wide * 0.8)
	c.draw_polyline_colors(Transform2D(0.0, Vector2(0, -wide * 0.4)) * line, lit, maxf(1.2, wide * 0.26))
