extends RefCounted
## Brushes: smooth shapes, tapered tubes, clipping at the water line, drops, and easing.
## Everything is a formula of its arguments: no state, no chance.
const LINE := Color("1b1020")

# ---------------------------------------------------------------- motion

static func span(t: float, from: float, to: float) -> float:
	return clampf((t - from) / maxf(to - from, 0.0001), 0.0, 1.0)

static func soft(t: float, from: float, to: float) -> float:
	var u := clampf((t - from) / maxf(to - from, 0.0001), 0.0, 1.0)
	return u * u * (3.0 - 2.0 * u)

static func fast(t: float, from: float, to: float) -> float:
	var u := 1.0 - clampf((t - from) / maxf(to - from, 0.0001), 0.0, 1.0)
	return 1.0 - u * u * u

static func rush(t: float, from: float, to: float) -> float:
	var u := clampf((t - from) / maxf(to - from, 0.0001), 0.0, 1.0)
	return u * u * u

## Goes past the end and comes back.
static func over(t: float, from: float, to: float) -> float:
	var v := clampf((t - from) / maxf(to - from, 0.0001), 0.0, 1.0) - 1.0
	return 1.0 + 2.7 * v * v * v + 1.7 * v * v

## 0, up to 1, back to 0
static func hump(t: float, from: float, to: float) -> float:
	return sin(clampf((t - from) / maxf(to - from, 0.0001), 0.0, 1.0) * PI)

## A blow that rings: 1 at age 0, swings around 0 and dies.
static func ringing(age: float, speed := 0.42, calm := 0.13) -> float:
	return exp(-calm * age) * cos(speed * age) if age >= 0.0 else 0.0

static func dice(n: int) -> float:
	var v := (n * 374761393 + 668265263) & 0x7fffffff
	v = ((v ^ (v >> 13)) * 1274126177) & 0x7fffffff
	return float((v ^ (v >> 16)) % 10007) / 10006.0

# ---------------------------------------------------------------- lines and shapes

static func _curve(a: Vector2, b: Vector2, c: Vector2, d: Vector2, u: float) -> Vector2:
	return b.cubic_interpolate(c, a, d, u)

## Closed smooth line through the points. per = steps between two points.
static func smooth(p: PackedVector2Array, per := 4) -> PackedVector2Array:
	var out := PackedVector2Array()
	var n := p.size()
	for i in n:
		for k in per:
			out.append(p[i].cubic_interpolate(p[(i + 1) % n], p[(i + n - 1) % n], p[(i + 2) % n], float(k) / per))
	return out

## Open smooth line through the points.
static func thread(p: PackedVector2Array, per := 4) -> PackedVector2Array:
	var out := PackedVector2Array()
	var n := p.size()
	for i in n - 1:
		for k in per:
			out.append(p[i].cubic_interpolate(p[i + 1], p[maxi(i - 1, 0)], p[mini(i + 2, n - 1)], float(k) / per))
	out.append(p[n - 1])
	return out

## The part of a closed shape that stays above the line y = cut (smaller y is higher).
static func above(p: PackedVector2Array, cut: float) -> PackedVector2Array:
	var out := PackedVector2Array()
	var n := p.size()
	var a := p[n - 1]
	for b in p:
		if (a.y < cut) != (b.y < cut):
			out.append(a.lerp(b, (cut - a.y) / (b.y - a.y)))
		if b.y < cut:
			out.append(b)
		a = b
	return out

static func area(p: PackedVector2Array) -> float:
	var sum := 0.0
	var a := p[p.size() - 1]
	for b in p:
		sum += a.x * b.y - b.x * a.y
		a = b
	return absf(sum) * 0.5

## A filled closed shape, cut at the water line, with an ink outline on top when width > 0.
static func shape(c: CanvasItem, p: PackedVector2Array, col: Color, width := 0.0, cut := 9999.0, line := LINE) -> void:
	var q := p
	if cut < 9000.0:
		var dips := false
		for v in p:
			if v.y >= cut:
				dips = true
				break
		if dips:
			q = above(p, cut)
	if q.size() < 3 or area(q) < 3.0:
		return
	c.draw_colored_polygon(q, col)
	if width > 0.0:
		var ring := q.duplicate()
		ring.append(q[0])
		ring.append(q[1])
		c.draw_polyline(ring, line, width, true)

## A stroke, cut at the water line.
static func stroke(c: CanvasItem, p: PackedVector2Array, col: Color, width: float, cut := 9999.0) -> void:
	if cut < 9000.0:
		var q := PackedVector2Array()
		for i in p.size():
			if p[i].y < cut:
				q.append(p[i])
			elif q.size() > 0:
				break
		if q.size() < 2:
			return
		c.draw_polyline(q, col, width, true)
	else:
		c.draw_polyline(p, col, width, true)

## Quads between two edges, coloured per step: it may bend as it likes and never fails.
static func strip(c: CanvasItem, left: PackedVector2Array, right: PackedVector2Array, lc: PackedColorArray, rc: PackedColorArray, cut := 9999.0) -> void:
	var none := PackedVector2Array()
	for i in left.size() - 1:
		var a := left[i]
		var b := left[i + 1]
		var d := right[i + 1]
		var e := right[i]
		if cut < 9000.0:
			var under := int(a.y >= cut) + int(b.y >= cut) + int(d.y >= cut) + int(e.y >= cut)
			if under == 4:
				continue
			if under > 0:
				var q := above(PackedVector2Array([a, b, d, e]), cut)
				if q.size() >= 3 and area(q) > 0.5:
					c.draw_colored_polygon(q, lc[i].lerp(rc[i], 0.5))
				continue
		c.draw_primitive(PackedVector2Array([a, b, d, e]), PackedColorArray([lc[i], lc[i + 1], rc[i + 1], rc[i]]), none)

## The two edges of a tube: [left, right]. r = half width at each point.
static func edges(p: PackedVector2Array, r: PackedFloat32Array) -> Array:
	var n := p.size()
	var left := PackedVector2Array()
	var right := PackedVector2Array()
	left.resize(n)
	right.resize(n)
	var side := Vector2.RIGHT
	for i in n:
		var d := p[mini(i + 1, n - 1)] - p[maxi(i - 1, 0)]
		if d.length_squared() > 0.0001:
			side = d.orthogonal().normalized()
		left[i] = p[i] + side * r[i]
		right[i] = p[i] - side * r[i]
	return [left, right]

## Middle joint of a two-part limb.
static func joint(a: Vector2, b: Vector2, len1: float, len2: float, bend: float) -> Vector2:
	var d := b - a
	var dist := clampf(d.length(), absf(len1 - len2) + 0.01, len1 + len2 - 0.01)
	var along := (len1 * len1 - len2 * len2 + dist * dist) / (2.0 * dist)
	var side := sqrt(maxf(len1 * len1 - along * along, 0.0))
	var u := d.normalized()
	return a + u * along + u.orthogonal() * side * bend

## An ellipse-like closed line with a slow wobble: puddles, foam, pads. turn = TAU gives the whole ring.
static func puddle(at: Vector2, rx: float, ry: float, wobble: float, clock: float, n := 26) -> PackedVector2Array:
	var out := PackedVector2Array()
	out.resize(n)
	for i in n:
		var a := TAU * i / n
		var k := 1.0 + wobble * (0.6 * sin(a * 3.0 + clock * 0.05) + 0.4 * sin(a * 5.0 - clock * 0.033 + 1.3))
		out[i] = at + Vector2(cos(a) * rx * k, sin(a) * ry * k)
	return out

## A stroke cut at the water line that may go under and come out again: every part above the line is drawn.
static func stroke_runs(c: CanvasItem, p: PackedVector2Array, col: Color, width: float, cut := 9999.0) -> void:
	if cut > 9000.0:
		c.draw_polyline(p, col, width, true)
		return
	var run := PackedVector2Array()
	for i in p.size():
		var v := p[i]
		if v.y < cut:
			if run.is_empty() and i > 0:
				var a := p[i - 1]
				run.append(a.lerp(v, clampf((cut - a.y) / minf(v.y - a.y, -0.001), 0.0, 1.0)))
			run.append(v)
		elif not run.is_empty():
			var a := p[i - 1]
			run.append(a.lerp(v, clampf((cut - a.y) / maxf(v.y - a.y, 0.001), 0.0, 1.0)))
			c.draw_polyline(run, col, width, true)
			run = PackedVector2Array()
	if run.size() > 1:
		c.draw_polyline(run, col, width, true)
