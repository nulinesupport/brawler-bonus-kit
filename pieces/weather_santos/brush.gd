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

## A soft oval of light or of dark: full in the middle, nothing at the edge.
static func glow(c: CanvasItem, at: Vector2, rx: float, ry: float, col: Color, half_steps := 8) -> void:
	if col.a < 0.004:
		return
	var none := Color(col, 0.0)
	var cols := PackedColorArray([col, none, none, none])
	var before := at + Vector2(rx, 0.0)
	for i in half_steps:
		var a := TAU * (i + 0.5) / half_steps
		var b := TAU * (i + 1.0) / half_steps
		var next := at + Vector2(cos(b) * rx, sin(b) * ry)
		c.draw_primitive(PackedVector2Array([at, before, at + Vector2(cos(a) * rx, sin(a) * ry), next]), cols, PackedVector2Array())
		before = next

## One touch of a flat brush, lying on the floor: full in the middle, thin and faint at both ends.
static func dash(c: CanvasItem, at: Vector2, left: float, right: float, thick: float, col: Color) -> void:
	var none := Color(col, 0.0)
	c.draw_primitive(PackedVector2Array([at + Vector2(0, -thick), at + Vector2(right, 0), at + Vector2(0, thick), at - Vector2(left, 0)]),
		PackedColorArray([col, none, col, none]), PackedVector2Array())

# ---------------------------------------------------------------- puddles

const ROWS := 9

## The shapes of the puddles, in a square from -1 to 1. Each one: "left" and "right" = the two shores, row by row from far to near,
## "edge" = the whole shore as one closed line.
static func pools(many: int, dice: PackedFloat32Array) -> Array:
	var out := []
	for k in many:
		var left := PackedFloat32Array()
		var right := PackedFloat32Array()
		var h := k * 61 + 17
		for j in ROWS:
			var a := PI * j / (ROWS - 1.0)
			var lean := 0.22 * sin(a * 1.6 + dice[h] * TAU)
			left.append(lean - sin(a) * (0.78 + 0.34 * (dice[h + 3 + j] - 0.5) + 0.16 * sin(a * 3.0 + dice[h + 1] * TAU)))
			right.append(lean + sin(a) * (0.78 + 0.34 * (dice[h + 23 + j] - 0.5) + 0.16 * sin(a * 3.0 + dice[h + 2] * TAU)))
		var raw := PackedVector2Array()
		for j in ROWS:
			raw.append(Vector2(right[j], -cos(PI * j / (ROWS - 1.0))))
		for j in range(ROWS - 2, 0, -1):
			raw.append(Vector2(left[j], -cos(PI * j / (ROWS - 1.0))))
		out.append({"left": left, "right": right, "edge": smooth(raw, 3)})
	return out

## The shore at height v (-1 far, 1 near): x = left, y = right.
static func shore(pool: Dictionary, v: float) -> Vector2:
	var j := acos(clampf(-v, -1.0, 1.0)) / PI * (ROWS - 1.0)
	var i := mini(int(j), ROWS - 2)
	var u := j - i
	var left: PackedFloat32Array = pool.left
	var right: PackedFloat32Array = pool.right
	return Vector2(lerpf(left[i], left[i + 1], u), lerpf(right[i], right[i + 1], u))

## Closed smooth line through the points.
static func smooth(p: PackedVector2Array, per: int) -> PackedVector2Array:
	var out := PackedVector2Array()
	var n := p.size()
	for i in n:
		var a := p[(i + n - 1) % n]
		var b := p[i]
		var d := p[(i + 1) % n]
		var e := p[(i + 2) % n]
		for k in per:
			var u := float(k) / per
			out.append(0.5 * (2.0 * b + (d - a) * u + (2.0 * a - 5.0 * b + 4.0 * d - e) * u * u + (3.0 * b - a - 3.0 * d + e) * u * u * u))
	return out
