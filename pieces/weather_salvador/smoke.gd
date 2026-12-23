extends RefCounted
## The smoke of a frying pan, and the pan itself.
## The smoke is one thin line of smoke that leaves the pan: each part of it knows only when it left. While it rises, whirls to the
## left and to the right in turn roll the line up, as in real smoke: a slow turn at first, a closed curl at the top.
const LINE := Color("1b1020")
const WHIRL := 36.0          # ticks between two whirls
const LIFE := 172.0          # ticks until it is gone
const RISE := 300.0

static func dice(n: int) -> float:
	var v := (n * 374761393 + 668265263) & 0x7fffffff
	v = ((v ^ (v >> 13)) * 1274126177) & 0x7fffffff
	return float((v ^ (v >> 16)) % 10007) / 10006.0

static func _climb(age: float) -> float:
	return RISE * (1.0 - exp(-age / 120.0))

## `way` says how far the wind has blown since each tick ago.
static func plume(c: CanvasItem, from: Vector2, t: float, way: PackedFloat32Array, seed_n: int, per: int, thick: float, col: Color) -> void:
	var line := PackedVector2Array()
	var body := PackedColorArray()
	var skin := PackedColorArray()
	var core := PackedColorArray()
	var last := int(floor(t / WHIRL))
	for w in range(last, last - 6, -1):
		var e0 := (w + 0.5) * WHIRL
		var age0 := t - e0
		var side := 1.0 if posmod(w, 2) == 0 else -1.0
		var luck := dice(seed_n + w * 7)
		var spread0 := 2.0 + 15.0 * clampf(age0 / LIFE, 0.0, 1.0)
		var drift0 := _drift(way, age0)
		var mid := Vector2(from.x + drift0 + side * spread0 * (0.6 + 0.8 * luck), from.y - _climb(maxf(age0, 0.0)))
		var roll := side * maxf(age0 - 12.0, 0.0) * (0.030 + 0.022 * luck)
		var grow := 0.2 + 1.1 * clampf(age0 / LIFE, 0.0, 1.0)
		for k in per:
			var g := 1.0 - 2.0 * float(k) / per
			var e := e0 + g * WHIRL * 0.5
			var age := t - e
			if age < 0.0:
				continue
			if age > LIFE:
				break
			var u := age / LIFE
			var spread := 2.0 + 15.0 * u
			var q := Vector2(from.x + _drift(way, age) + sin(PI * e / WHIRL) * spread * (0.6 + 0.8 * luck), from.y - _climb(age)) - mid
			var hold := 1.0 - g * g
			var p := mid + q.rotated(roll * hold * hold) * (1.0 + grow * hold)
			line.append(p)
			var fade := minf(age / 10.0, 1.0) * (1.0 - u) * thick
			body.append(Color(col, 0.30 * fade * minf(u * 3.0, 1.0)))
			skin.append(Color(col, 0.42 * fade * minf(u * 5.0 + 0.2, 1.0)))
			core.append(Color(1, 1, 1, 0.75 * fade))
	if line.size() < 3:
		return
	c.draw_polyline_colors(line, body, 26.0, true)
	c.draw_polyline_colors(line, skin, 12.0, true)
	c.draw_polyline_colors(line, core, 3.5, true)

static func _drift(way: PackedFloat32Array, age: float) -> float:
	var i := clampi(int(age), 0, way.size() - 2)
	return lerpf(way[i], way[i + 1], clampf(age - i, 0.0, 1.0))

## The clay stove with the wide iron pan: bean cakes in palm oil. wind makes the embers glow.
static func stove(c: CanvasItem, at: Vector2, t: int, wind: float, light: bool) -> void:
	c.draw_set_transform(at)
	c.draw_colored_polygon(PackedVector2Array([Vector2(-30, 0), Vector2(-18, -4), Vector2(24, -4), Vector2(40, 0), Vector2(26, 5), Vector2(-20, 5)]), Color(0.12, 0.03, 0.14, 0.4))
	var clay := PackedVector2Array([Vector2(-18, -25), Vector2(18, -25), Vector2(13, -12), Vector2(17, 1), Vector2(-17, 1), Vector2(-13, -12)])
	c.draw_colored_polygon(clay, Color("8f3f34"))
	c.draw_colored_polygon(PackedVector2Array([Vector2(-18, -25), Vector2(9, -25), Vector2(5, -12), Vector2(8, 1), Vector2(-17, 1), Vector2(-13, -12)]), Color("c4623c"))
	c.draw_line(Vector2(-14, -22), Vector2(-10, -12), Color("f0a05c"), 2.5)
	clay.append(clay[0])
	c.draw_polyline(clay, LINE, 2.5, true)
	var hot := 0.75 + 0.15 * sin(t * 0.31) + 0.1 * sin(t * 0.53) + clampf(wind, 0.0, 1.2) * 0.5
	c.draw_colored_polygon(PackedVector2Array([Vector2(-8, 0), Vector2(-7, -9), Vector2(0, -13), Vector2(7, -9), Vector2(8, 0)]), LINE)
	c.draw_colored_polygon(PackedVector2Array([Vector2(-6, 0), Vector2(-5, -5 * hot), Vector2(-1, -4), Vector2(1, -8 * hot), Vector2(4, -3), Vector2(6, 0)]), Color("ff7a1f"))
	c.draw_colored_polygon(PackedVector2Array([Vector2(-3, 0), Vector2(0, -5 * hot), Vector2(3, 0)]), Color("ffe27a"))
	# the pan
	var bowl := PackedVector2Array([Vector2(-31, -37), Vector2(31, -37), Vector2(24, -28), Vector2(12, -23), Vector2(-12, -23), Vector2(-24, -28)])
	c.draw_colored_polygon(bowl, Color("3a3046"))
	c.draw_line(Vector2(-25, -33), Vector2(-14, -26), Color("7d708f"), 2.5)
	bowl.append(bowl[0])
	c.draw_polyline(bowl, LINE, 2.5, true)
	for x: float in [-33.0, 33.0]:
		c.draw_arc(Vector2(x, -37), 4.0, 0, TAU, 10, LINE, 3.0)
	c.draw_set_transform(at + Vector2(0, -38), 0.0, Vector2(1.0, 0.24))
	c.draw_circle(Vector2.ZERO, 32.5, LINE)
	c.draw_circle(Vector2.ZERO, 30.0, Color("6c5f80"))
	c.draw_circle(Vector2(0, 2), 26.0, Color("c8521c"))
	c.draw_circle(Vector2(-3, 0), 21.0, Color("f58a22"))
	c.draw_set_transform(at)
	for i in (3 if light else 5):
		var q := Vector2(-17.0 + i * 8.6, -40.0 + 2.2 * dice(i + 5) + 0.9 * sin(t * 0.13 + i * 2.1))
		c.draw_circle(q, 5.6, LINE)
		c.draw_circle(q, 4.3, Color("b5561f"))
		c.draw_circle(q + Vector2(-1, -1.2), 2.7, Color("e8923a"))
	c.draw_set_transform(Vector2.ZERO)
