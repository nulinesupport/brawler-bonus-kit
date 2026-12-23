extends RefCounted
## Light: the shade of the cloud and its edge, the gold that runs behind the edge, the beams, the heat over the stones.
const CURB := 384.0          # where the wall ends and the floor begins
const ROWS := [0.0, 70.0, 150.0, 240.0, 320.0, 384.0, 420.0, 475.0, 540.0]
const FEW := [0.0, 150.0, 384.0, 540.0]

static func dice(n: int) -> float:
	var v := (n * 374761393 + 668265263) & 0x7fffffff
	v = ((v ^ (v >> 13)) * 1274126177) & 0x7fffffff
	return float((v ^ (v >> 16)) % 10007) / 10006.0

## The edge is not straight: light reaches the roofs first, runs down the walls and then over the floor toward us.
static func slant(y: float) -> float:
	return (CURB - y) * 0.42 if y < CURB else (CURB - y) * 1.5

## Paints the whole screen in columns between the stops, from left to right: [px from the edge, colour, how strong].
static func veil(c: CanvasItem, edge: float, stops: Array, seed_n: int, gain: float, light: bool) -> void:
	var none := PackedVector2Array()
	var rows: Array = FEW if light else ROWS
	for r in rows.size() - 1:
		var y0: float = rows[r]
		var y1: float = rows[r + 1]
		var x0 := edge + slant(y0) + (dice(seed_n + int(y0)) - 0.5) * 70.0
		var x1 := edge + slant(y1) + (dice(seed_n + int(y1)) - 0.5) * 70.0
		var k0 := gain * lerpf(0.42, 1.0, clampf(y0 / 200.0, 0.0, 1.0))
		var k1 := gain * lerpf(0.42, 1.0, clampf(y1 / 200.0, 0.0, 1.0))
		for i in stops.size() - 1:
			var a: Array = stops[i]
			var b: Array = stops[i + 1]
			if a[2] == 0.0 and b[2] == 0.0:
				continue
			if maxf(x0, x1) + b[0] < 0.0 or minf(x0, x1) + a[0] > 960.0:
				continue
			var ca: Color = a[1]
			var cb: Color = b[1]
			c.draw_primitive(PackedVector2Array([Vector2(x0 + a[0], y0), Vector2(x0 + b[0], y0), Vector2(x1 + b[0], y1), Vector2(x1 + a[0], y1)]),
				PackedColorArray([Color(ca, a[2] * k0), Color(cb, b[2] * k0), Color(cb, b[2] * k1), Color(ca, a[2] * k1)]), none)

## Beams that fan out from the sun, above the screen on the left.
static func beams(c: CanvasItem, t: float, power: float, many: int) -> void:
	var from := Vector2(110, -170)
	var none := PackedVector2Array()
	for i in many:
		var a := 0.30 + 1.05 * float(i) / many + 0.05 * sin(t * (0.009 + 0.003 * i) + i * 2.0)
		var half := 0.028 + 0.035 * dice(i + 60)
		var far := 640.0 + 160.0 * dice(i + 70)
		var alpha := power * (0.7 + 0.3 * sin(t * 0.017 + i * 1.9))
		var l := Vector2(sin(a - half), cos(a - half))
		var r := Vector2(sin(a + half), cos(a + half))
		c.draw_primitive(PackedVector2Array([from + r * 170.0, from + l * 170.0, from + l * far, from + r * far]),
			PackedColorArray([Color(1.0, 0.86, 0.45, alpha), Color(1.0, 0.86, 0.45, alpha), Color(1.0, 0.7, 0.25, 0.0), Color(1.0, 0.7, 0.25, 0.0)]), none)

## The glare of the sun in the corner of the sky.
static func glare(c: CanvasItem, at: Vector2, r: float, power: float) -> void:
	var none := PackedVector2Array()
	for i in 12:
		var a := TAU * i / 12.0
		var b := TAU * (i + 1) / 12.0
		c.draw_primitive(PackedVector2Array([at, at + Vector2(cos(a), sin(a)) * r, at + Vector2(cos(b), sin(b)) * r]),
			PackedColorArray([Color(1.0, 0.95, 0.7, power), Color(1.0, 0.8, 0.35, 0.0), Color(1.0, 0.8, 0.35, 0.0)]), none)

## A pool of light on the hot stones that trembles as if it were water.
static func pool(c: CanvasItem, at: Vector2, half: float, t: float, heat: float, seed_n: int, rows: int) -> void:
	var pts := PackedVector2Array()
	var cols := PackedColorArray()
	for r in rows:
		var v := (float(r) + 0.5) / rows * 2.0 - 1.0
		var long := half * sqrt(1.0 - v * v) * (0.86 + 0.14 * sin(t * 0.13 + r * 1.9 + seed_n))
		var x := at.x + 5.0 * sin(t * 0.21 + r * 1.15 + seed_n) + 2.5 * sin(t * 0.34 - r * 2.3)
		var y := at.y + v * rows * 1.45
		var cut := 0.25 + 0.3 * dice(seed_n + r) + 0.12 * sin(t * 0.09 + r)
		var col := Color(1.0, 0.95, 0.72).lerp(Color(0.72, 0.93, 1.0), 0.5 - 0.5 * v)
		pts.append_array(PackedVector2Array([Vector2(x - long, y), Vector2(x - long * cut, y), Vector2(x - long * cut + 9.0, y), Vector2(x + long, y)]))
		cols.append(Color(col, 0.50 * heat))
		cols.append(Color(col, 0.62 * heat))
	c.draw_multiline_colors(pts, cols, 2.0)

## Air that trembles over the stones: a light line and a dark one side by side, rising.
static func ripple(c: CanvasItem, at: Vector2, t: float, heat: float, seed_n: int) -> void:
	var life := 95.0 + 40.0 * dice(seed_n)
	var u := fposmod(t + dice(seed_n + 1) * 200.0, life) / life
	var alpha := sin(u * PI) * heat
	if alpha < 0.03:
		return
	var a := PackedVector2Array()
	var b := PackedVector2Array()
	var ca := PackedColorArray()
	var cb := PackedColorArray()
	var tall := 52.0 + 26.0 * dice(seed_n + 2)
	for i in 8:
		var v := i / 7.0
		var p := at + Vector2(5.0 * sin(v * 7.5 - t * 0.15 + seed_n) * (0.4 + v * 0.8), -u * 46.0 - v * tall)
		a.append(p)
		b.append(p + Vector2(3.0, 1.0))
		ca.append(Color(1.0, 0.96, 0.8, 0.34 * alpha * sin(v * PI)))
		cb.append(Color(0.45, 0.15, 0.2, 0.20 * alpha * sin(v * PI)))
	c.draw_polyline_colors(b, cb, 3.0)
	c.draw_polyline_colors(a, ca, 3.0)
