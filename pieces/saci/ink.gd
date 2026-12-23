extends RefCounted
## Brushes of this piece: smooth shapes, tubes for limbs and cloth, dust, bursts, and poses that blend.
## Everything is a formula of its arguments: no state, no chance.
const LINE := Color("1b1020")

## Closed smooth line through the points. per = steps between two points.
static func smooth(p: PackedVector2Array, per := 4) -> PackedVector2Array:
	var out := PackedVector2Array()
	var n := p.size()
	for i in n:
		for k in per:
			out.append(_curve(p[(i + n - 1) % n], p[i], p[(i + 1) % n], p[(i + 2) % n], float(k) / per))
	return out

## Open smooth line through the points.
static func thread(p: PackedVector2Array, per := 4) -> PackedVector2Array:
	var out := PackedVector2Array()
	var n := p.size()
	for i in n - 1:
		for k in per:
			out.append(_curve(p[maxi(i - 1, 0)], p[i], p[i + 1], p[mini(i + 2, n - 1)], float(k) / per))
	out.append(p[n - 1])
	return out

static func _curve(a: Vector2, b: Vector2, c: Vector2, d: Vector2, u: float) -> Vector2:
	return 0.5 * (2.0 * b + (c - a) * u + (2.0 * a - 5.0 * b + 4.0 * c - d) * u * u + (3.0 * b - a - 3.0 * c + d) * u * u * u)

## A filled outline, already smooth.
static func patch(c: CanvasItem, p: PackedVector2Array, col: Color, outline := 3.0) -> void:
	c.draw_colored_polygon(p, col)
	if outline > 0.0:
		edge(c, p, outline)

static func edge(c: CanvasItem, p: PackedVector2Array, outline := 3.0, col := LINE) -> void:
	var line := p.duplicate()
	line.append(p[0])
	line.append(p[1])
	c.draw_polyline(line, col, outline)

## A tapered tube through the points (limb, sleeve, cap): ink, shade, a lit band toward the light, a shine.
## light = -1 when the light comes from the left of the drawing's own axes, 1 when the drawing is mirrored.
static func tube(c: CanvasItem, line: PackedVector2Array, radii: PackedFloat32Array, col: Color, light := -1.0, outline := 3.0, flat := false, cut := false) -> void:
	var n := line.size()
	if n < 2:
		return
	var side := PackedVector2Array()
	for i in n:
		var d := line[mini(i + 1, n - 1)] - line[maxi(i - 1, 0)]
		side.append(d.orthogonal().normalized() if d.length_squared() > 0.0001 else Vector2.RIGHT)
	var from := Vector2(light * 0.8, -0.6)
	var last := radii.size() - 1
	var shade := col.darkened(0.34)
	for pass_n in (1 if flat else 3):
		if pass_n == 0 and outline <= 0.0:
			continue
		var ink: Color = [LINE, shade, col][pass_n]
		var one := PackedColorArray([ink, ink, ink, ink])
		var before := Vector2.ZERO
		var before_r := Vector2.ZERO
		for i in n:
			var u := float(i) / (n - 1) * last
			var k := mini(int(u), last - 1)
			var r := lerpf(radii[k], radii[k + 1], u - k)
			var q := line[i]
			if pass_n == 0:
				r += outline
			elif pass_n == 2:
				q += from * r * 0.26
				r *= 0.72
			var s := side[i] * r
			if i == 0 and not cut or i == n - 1:
				c.draw_circle(q, r, ink)
			if i > 0:
				c.draw_primitive(PackedVector2Array([before + before_r, q + s, q - s, before - before_r]), one, PackedVector2Array())
			before = q
			before_r = s
	if not flat and radii[0] > 4.0:
		var lit := PackedVector2Array()
		for i in range(1, n - 1):
			var u := float(i) / (n - 1) * last
			var k := mini(int(u), last - 1)
			lit.append(line[i] + from * lerpf(radii[k], radii[k + 1], u - k) * 0.62)
		if lit.size() > 1:
			c.draw_polyline(lit, col.lightened(0.3), maxf(radii[last] * 0.34, 1.6))

# ---------------------------------------------------------------- things that happen: age in ticks since it began

static func dust(c: CanvasItem, at: Vector2, age: float, size: float, col: Color, seed_n := 0, many := 6) -> void:
	if age < 0.0 or age >= 30.0:
		return
	var u := age / 30.0
	var go := 1.0 - pow(1.0 - u, 3.0)
	for i in many:
		var way := (i + 0.5) / many * 2.0 - 1.0 + 0.3 * (dice(seed_n + i) - 0.5)
		var q := at + Vector2(way * size * (0.5 + go), -size * (0.1 + 0.42 * dice(seed_n + i + 9)) * go)
		var r := size * (0.16 + 0.16 * dice(seed_n + i + 20)) * (0.6 + 0.8 * go) * (1.0 - u * u)
		if r > 0.8:
			c.draw_circle(q, r + 2.0, Color(LINE, 0.3 * (1.0 - u)))
			c.draw_circle(q, r, Color(col, 0.95 - 0.75 * u))
			c.draw_circle(q + Vector2(-0.25, -0.3) * r, r * 0.55, Color(col.lightened(0.3), 0.9 - 0.85 * u))

## A ring that runs over the floor.
static func ring(c: CanvasItem, at: Vector2, age: float, life: float, from: float, to: float, col: Color, thick := 8.0) -> void:
	if age < 0.0 or age >= life:
		return
	var u := age / life
	var r := lerpf(from, to, 1.0 - pow(1.0 - u, 3.0))
	c.draw_set_transform(at, 0.0, Vector2(1.0, 0.27))
	c.draw_arc(Vector2.ZERO, r, 0.0, TAU, 36, Color(LINE, 0.45 * (1.0 - u)), thick * (1.0 - u) + 5.0)
	c.draw_arc(Vector2.ZERO, r, 0.0, TAU, 36, Color(col, 1.0 - u), thick * (1.0 - u) + 1.0)
	c.draw_set_transform(Vector2.ZERO)

# ---------------------------------------------------------------- motion

## The spring after a landing or a blow: a scale. Wide and low first, then tall, then still.
static func spring(age: float, force: float, speed := 0.42, calm := 0.13) -> Vector2:
	if age < 0.0:
		return Vector2.ONE
	var k := force * exp(-calm * age) * cos(speed * age)
	return Vector2(1.0 + k, 1.0 - k)

## Poses. keys = [[tick, {"hand": Vector2, "lean": 3.0}, "ease"], ...]: a key may name only what changes.
## The ease says how it ARRIVES at that key: "io" soft, "in" speeds up, "out" slows down, "over" goes past and comes back, "line", "hold" jumps.
## late = {"head": 3.0}: that part arrives so many ticks later.
static func pose(keys: Array, t: float, late := {}) -> Dictionary:
	var out := {}
	for one in keys:
		for part in one[1]:
			if not out.has(part):
				out[part] = _part(keys, part, t - late.get(part, 0.0))
	return out

static func _part(keys: Array, part: String, t: float) -> Variant:
	var from: Variant = null
	var from_t := 0.0
	for k in keys:
		if not k[1].has(part):
			continue
		var to: Variant = k[1][part]
		if from == null or t >= k[0]:
			from = to
			from_t = k[0]
			continue
		var u := clampf((t - from_t) / maxf(k[0] - from_t, 0.001), 0.0, 1.0)
		return from + (to - from) * ease_by(u, k[2] if k.size() > 2 else "io")
	return from

static func ease_by(u: float, how: String) -> float:
	match how:
		"in":
			return u * u * u
		"out":
			return 1.0 - pow(1.0 - u, 3.0)
		"over":
			var v := u - 1.0
			return 1.0 + 2.7 * v * v * v + 1.7 * v * v
		"line":
			return u
		"hold":
			return 0.0
	return u * u * (3.0 - 2.0 * u)

static func dice(n: int) -> float:
	var v := (n * 374761393 + 668265263) & 0x7fffffff
	v = ((v ^ (v >> 13)) * 1274126177) & 0x7fffffff
	return float((v ^ (v >> 16)) % 10007) / 10006.0
