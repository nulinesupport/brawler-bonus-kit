extends RefCounted
## Brushes: smooth shapes, tubes built from tables, water, dust, and poses that blend.
## Everything is a formula of its arguments: no state, no chance.
const LINE := Color("1b1020")

# ---------------------------------------------------------------- shapes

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

## The same shape, `by` px wider all around (less when negative). Points in order, no sharp inner corners.
static func grown(p: PackedVector2Array, by: float) -> PackedVector2Array:
	var out := PackedVector2Array()
	var n := p.size()
	var area := 0.0
	for i in n:
		area += p[i].cross(p[(i + 1) % n])
	var way := 1.0 if area > 0.0 else -1.0
	for i in n:
		var t := (p[(i + 1) % n] - p[(i + n - 1) % n]).normalized()
		out.append(p[i] + Vector2(t.y, -t.x) * by * way)
	return out

## Shrinks a shape toward a side: the lit part of a body with the light at `to`.
static func lit(p: PackedVector2Array, k: float, to: Vector2) -> PackedVector2Array:
	var low := p[0]
	var high := p[0]
	for q in p:
		low = low.min(q)
		high = high.max(q)
	var mid := (low + high) * 0.5
	var out := PackedVector2Array()
	for q in p:
		out.append(mid + to + (q - mid) * k)
	return out

## A bone dressed with flesh. rows = [[x along the bone, px on the -y side, px on the +y side], ...]
## Gives five outlines: ink, base, and the lit part when the light is on the -y side, in the middle, on the +y side.
static func tube(rows: Array, line := 3.0) -> Array:
	return [_tube(rows, 1.0, 1.0, line), _tube(rows, 1.0, 1.0, 0.0), _tube(rows, 0.9, -0.1, 0.0), _tube(rows, 0.55, 0.5, 0.0), _tube(rows, -0.1, 0.9, 0.0)]

static func _tube(rows: Array, a: float, b: float, by: float) -> PackedVector2Array:
	var p := PackedVector2Array()
	var n := rows.size()
	var thin := 1.0 if a + b > 1.9 else 0.72
	var first: Array = rows[0]
	var last: Array = rows[n - 1]
	p.append(Vector2(first[0] - (first[1] + first[2]) * 0.32 * thin - by, (first[2] * b - first[1] * a) * 0.5))
	for r in rows:
		p.append(Vector2(r[0], -r[1] * a - by))
	p.append(Vector2(last[0] + (last[1] + last[2]) * 0.32 * thin + by, (last[2] * b - last[1] * a) * 0.5))
	for i in n:
		var r: Array = rows[n - 1 - i]
		p.append(Vector2(r[0], r[2] * b + by))
	return smooth(p, 3)

## A tapered line: hair, tail, jet of water. radius a at the start, b at the end.
static func ribbon(c: CanvasItem, line: PackedVector2Array, a: float, b: float, col: Color, outline := 3.0, belly := 0.0) -> void:
	var n := line.size()
	if n < 2:
		return
	for pass_n in (2 if outline > 0.0 else 1):
		var grow := outline if pass_n == 0 and outline > 0.0 else 0.0
		var ink := LINE if grow > 0.0 else col
		var before := Vector2.ZERO
		var before_r := 0.0
		for i in n:
			var u := float(i) / (n - 1)
			var r := maxf(lerpf(a, b, u) + belly * sin(u * PI), 0.2) + grow
			var q := line[i]
			c.draw_circle(q, r, ink)
			if i > 0 and before.distance_squared_to(q) > 0.01:
				var side := (q - before).orthogonal().normalized()
				c.draw_colored_polygon(PackedVector2Array([before + side * before_r, q + side * r, q - side * r, before - side * before_r]), ink)
			before = q
			before_r = r

# ---------------------------------------------------------------- things that flow

## The joints of a loose chain (kept in s, moved in tick): each one follows the one before it. `pull` is added to each joint (wind, weight).
static func follow(chain: Array, head: Vector2, gap: float, pull := Vector2.ZERO, slack := 0.35) -> void:
	chain[0] = head
	for i in range(1, chain.size()):
		var want: Vector2 = chain[i] + pull * (0.4 + 0.6 * i / chain.size())
		var before: Vector2 = chain[i - 1]
		var d := want - before
		if d.length_squared() < 0.0001:
			d = Vector2(0, 1)
		var place := before + d.normalized() * gap
		chain[i] = want.lerp(place, 1.0 - slack) if d.length() < gap * 1.6 else place

# ---------------------------------------------------------------- motion

## The spring after a landing or a blow: a scale for draw_set_transform. force 0.3 = strong. Wide and low first, then tall, then still.
static func spring(age: float, force: float, speed := 0.42, calm := 0.13) -> Vector2:
	if age < 0.0:
		return Vector2.ONE
	var k := force * exp(-calm * age) * cos(speed * age)
	return Vector2(1.0 + k, 1.0 - k)

## Poses. keys = [[tick, {"hand": Vector2, "lean": 3.0}, "ease"], ...]: a key may name only what changes; the rest keeps the last value named.
## The ease says how it ARRIVES at that key: "io" soft, "in" speeds up (into a blow), "out" slows down, "over" goes past and comes back, "line", "hold" jumps.
static func pose(keys: Array, t: float) -> Dictionary:
	var out := {}
	for one in keys:
		for part in one[1]:
			if not out.has(part):
				out[part] = _part(keys, part, t)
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

static func span(t: float, from: float, to: float) -> float:
	return clampf((t - from) / maxf(to - from, 0.0001), 0.0, 1.0)

static func dice(n: int) -> float:
	var v := (n * 374761393 + 668265263) & 0x7fffffff
	v = ((v ^ (v >> 13)) * 1274126177) & 0x7fffffff
	return float((v ^ (v >> 16)) % 10007) / 10006.0
