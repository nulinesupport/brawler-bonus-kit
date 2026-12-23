extends RefCounted
## The sand that the sea wind has blown over the avenue, and what falls on it. `_p` remembers the constant shapes.
const INK := Color("1b1020")
const DUSK := Color("7a3f66")   # shadows on the sand are violet, like the painted ones

var _p := {}

func _init() -> void:
	var top := PackedVector2Array()
	var low := PackedVector2Array()
	for i in 49:
		var x := -10.0 + i * 980.0 / 48.0
		top.append(Vector2(x, 386.0 + 3.0 * sin(x * 0.021) - 9.0 * pow(maxf(sin(x * 0.0125 + 0.7), 0.0), 3.0) - 7.0 * pow(maxf(sin(x * 0.031 + 2.0), 0.0), 4.0) + 2.0 * _dice(i)))
		low.append(Vector2(x, 512.0 + 7.0 * sin(x * 0.011 + 1.0) + 5.0 * sin(x * 0.037) + 3.0 * _dice(i + 60)))
	_p.top = top
	_p.low = low
	_p.body = _between(top, low)
	_p.lit = _between(_down(top, 1.0), _down(top, 15.0, 6.0))
	_p.dark = _between(_down(low, -20.0, 8.0), low)
	var lines := PackedVector2Array()
	var glow := PackedVector2Array()
	for i in 34:   # ripples of the wind: short waves, closer together far away
		var u := float(i) / 34.0
		var y := 398.0 + 106.0 * pow(u, 1.15)
		var x := 960.0 * _dice(i * 5)
		var long := 60.0 + 130.0 * _dice(i * 5 + 1)
		for k in 9:
			var a := _wave(x + long * k / 9.0, y, i)
			var b := _wave(x + long * (k + 1) / 9.0, y, i)
			lines.append(a)
			lines.append(b)
			glow.append(a + Vector2(2, 2.4))
			glow.append(b + Vector2(2, 2.4))
	_p.lines = lines
	_p.glow = glow
	var grain := PackedVector2Array()
	var grain_c := PackedColorArray()
	for i in 330:
		var q := Vector2(960.0 * _dice(i * 3), 392.0 + 116.0 * _dice(i * 3 + 1))
		grain.append(q)
		grain.append(q + Vector2(2.0 + 2.0 * _dice(i * 3 + 2), 0))
		grain_c.append([Color("c9826a"), Color("ffe0ac"), Color("b86f66"), Color("ffd096")][i % 4])
	_p.grain = grain
	_p.grain_c = grain_c

static func _wave(x: float, y: float, i: int) -> Vector2:
	return Vector2(x, y + 2.6 * sin(x * 0.055 + i * 1.7) + 1.2 * sin(x * 0.13 + i))

static func _between(a: PackedVector2Array, b: PackedVector2Array) -> PackedVector2Array:
	var out := a.duplicate()
	for i in b.size():
		out.append(b[b.size() - 1 - i])
	return out

static func _down(a: PackedVector2Array, by: float, rough := 0.0) -> PackedVector2Array:
	var out := PackedVector2Array()
	for i in a.size():
		out.append(a[i] + Vector2(0, by + rough * sin(i * 1.3) * 0.7 + rough * _dice(i + 90) * 0.5))
	return out

static func _dice(n: int) -> float:
	var v := (n * 374761393 + 668265263) & 0x7fffffff
	v = ((v ^ (v >> 13)) * 1274126177) & 0x7fffffff
	return float((v ^ (v >> 16)) % 10007) / 10006.0

func floor_sand(c: CanvasItem) -> void:
	c.draw_polyline(_p.low, Color(0.23, 0.08, 0.22, 0.6), 8.0)
	c.draw_colored_polygon(_p.body, Color("efa46f"))
	c.draw_colored_polygon(_p.lit, Color("f9c48c"))
	c.draw_colored_polygon(_p.dark, Color("d4866a"))
	c.draw_polyline(_p.top, Color("8a4a5a"), 2.0)
	c.draw_multiline(_p.lines, Color("cf8268"), 2.0)
	c.draw_multiline(_p.glow, Color("ffcf98"), 1.6)
	c.draw_multiline_colors(_p.grain, _p.grain_c, 1.6)
	shell(c, Vector2(96, 474), 1.0, Color("ffd6d0"))
	shell(c, Vector2(866, 408), 0.8, Color("fff0d8"))
	star(c, Vector2(812, 492), Color("f0604a"))
	star(c, Vector2(420, 402), Color("e8784a"), 0.7)

func shell(c: CanvasItem, at: Vector2, s: float, col: Color) -> void:
	c.draw_set_transform(at, 0.3, Vector2(s, s * 0.8))
	var fan := PackedVector2Array([Vector2(0, 6)])
	for i in 7:
		fan.append(Vector2.from_angle(-PI + PI * i / 6.0) * 11.0)
	var rim := fan.duplicate()
	rim.append(fan[0])
	c.draw_polyline(rim, INK, 4.0)
	c.draw_colored_polygon(fan, col)
	for i in range(1, 6):
		c.draw_line(Vector2(0, 5), Vector2.from_angle(-PI + PI * i / 6.0) * 9.0, Color("d98a8a"), 1.4)
	c.draw_set_transform(Vector2.ZERO)

func star(c: CanvasItem, at: Vector2, col: Color, s := 1.0) -> void:
	c.draw_set_transform(at, 0.2, Vector2(s, s * 0.6))
	var p := PackedVector2Array()
	for i in 10:
		p.append(Vector2.from_angle(TAU * i / 10.0) * (15.0 if i % 2 == 0 else 6.5))
	var rim := p.duplicate()
	rim.append(p[0])
	rim.append(p[1])
	c.draw_polyline(rim, INK, 4.0)
	c.draw_colored_polygon(p, col)
	for i in 5:
		c.draw_line(Vector2.ZERO, Vector2.from_angle(TAU * i / 5.0) * 10.0, col.lightened(0.35), 2.0)
	c.draw_set_transform(Vector2.ZERO)

## The shadow of what falls: soft edge, darker and wider as it comes. near 0 to 1.
func shade(c: CanvasItem, at: Vector2, wide: float, near: float) -> void:
	c.draw_set_transform(at, 0.0, Vector2(1.0, 0.3))
	c.draw_circle(Vector2.ZERO, wide * 0.62, Color(DUSK, 0.20 + 0.18 * near))
	c.draw_circle(Vector2.ZERO, wide * 0.5, Color(0.22, 0.06, 0.22, 0.22 + 0.4 * near))
	c.draw_set_transform(Vector2.ZERO)

## Wet sand: dark, then it dries from the edge. age in ticks.
func wet(c: CanvasItem, at: Vector2, age: float, life: float, wide: float) -> void:
	var u := clampf(age / life, 0.0, 1.0)
	var go := 1.0 - pow(1.0 - minf(age / 12.0, 1.0), 3.0)
	c.draw_set_transform(at, 0.0, Vector2(1.0, 0.3))
	c.draw_circle(Vector2.ZERO, wide * go * (1.0 - 0.35 * u), Color(0.55, 0.26, 0.30, 0.42 * (1.0 - u)))
	c.draw_circle(Vector2(wide * 0.75, wide * 0.4), wide * 0.35 * go * (1.0 - u), Color(0.55, 0.26, 0.30, 0.42 * (1.0 - u)))
	c.draw_circle(Vector2(-wide * 0.85, wide * 0.1), wide * 0.25 * go * (1.0 - u), Color(0.55, 0.26, 0.30, 0.42 * (1.0 - u)))
	c.draw_set_transform(Vector2.ZERO)

## The hole that a missed coconut digs.
func crater(c: CanvasItem, at: Vector2, wide: float) -> void:
	c.draw_set_transform(at, 0.0, Vector2(1.0, 0.32))
	c.draw_circle(Vector2(0, 5), wide * 1.12, Color("ffd49c"))
	c.draw_circle(Vector2.ZERO, wide * 1.06, Color("b86a5e"))
	c.draw_circle(Vector2(0, 6), wide * 0.86, Color("7c4050"))
	c.draw_set_transform(Vector2.ZERO)

## Sand thrown up by a fall: a crown of grains and low clouds. age in ticks.
func puff(c: CanvasItem, at: Vector2, age: float, size: float, seed_n: int) -> void:
	if age < 0.0 or age >= 34.0:
		return
	var u := age / 34.0
	var go := 1.0 - pow(1.0 - u, 3.0)
	for i in 6:
		var way := (i + 0.5) / 3.0 - 1.0
		var q := at + Vector2(way * size * (0.35 + 0.8 * go), -size * (0.08 + 0.3 * _dice(seed_n + i)) * go)
		var r := size * (0.17 + 0.12 * _dice(seed_n + i + 20)) * (0.6 + 0.8 * go) * (1.0 - u * u)
		if r > 0.6:
			c.draw_circle(q, r + 2.0, Color(0.42, 0.19, 0.28, 0.4 * (1.0 - u)))
			c.draw_circle(q, r, Color(Color("f6bb84"), 0.95 - 0.75 * u))
			c.draw_circle(q + Vector2(-0.25, -0.3) * r, r * 0.55, Color(Color("ffe2b0"), 0.9 - 0.85 * u))
	var grains := PackedVector2Array()
	for i in 14:
		var a := -PI * (0.14 + 0.72 * (i + _dice(seed_n + i)) / 14.0)
		var v := Vector2(cos(a) * 0.8, sin(a)) * size * (0.09 + 0.09 * _dice(seed_n + i + 40))
		var q := v * age + Vector2(0, 0.2 * age * age)
		if q.y < 4.0:
			grains.append(at + q)
			grains.append(at + q - (v + Vector2(0, 0.4 * age)) * 1.5)
	if grains.size() > 1:
		c.draw_multiline(grains, Color(0.42, 0.19, 0.28, 0.8 * (1.0 - u)), 5.0)
		c.draw_multiline(grains, Color(Color("ffd9a0"), 1.0 - u * 0.6), 2.6)
