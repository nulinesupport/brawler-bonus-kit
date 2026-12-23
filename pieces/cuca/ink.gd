extends RefCounted
## Brushes: smooth shapes, ribbons, fire, water, dust, and poses that blend. Everything is a formula of its arguments: no state, no chance.
## Copy into pieces/<id>/ and change it freely:  const Ink := preload("res://pieces/<id>/ink.gd")
const LINE := Color("1b1020")

# ---------------------------------------------------------------- shapes

## Closed smooth line through the points. per = steps between two points.
static func smooth(p: PackedVector2Array, per := 5) -> PackedVector2Array:
	var out := PackedVector2Array()
	var n := p.size()
	for i in n:
		for k in per:
			out.append(_curve(p[(i + n - 1) % n], p[i], p[(i + 1) % n], p[(i + 2) % n], float(k) / per))
	return out

## Open smooth line through the points.
static func thread(p: PackedVector2Array, per := 5) -> PackedVector2Array:
	var out := PackedVector2Array()
	var n := p.size()
	for i in n - 1:
		for k in per:
			out.append(_curve(p[maxi(i - 1, 0)], p[i], p[i + 1], p[mini(i + 2, n - 1)], float(k) / per))
	out.append(p[n - 1])
	return out

static func _curve(a: Vector2, b: Vector2, c: Vector2, d: Vector2, u: float) -> Vector2:
	return 0.5 * (2.0 * b + (c - a) * u + (2.0 * a - 5.0 * b + 4.0 * c - d) * u * u + (3.0 * b - a - 3.0 * c + d) * u * u * u)

## A soft body: few points in order, smooth outline, a dark side below and right, a lit side above and left. The points must not cross.
static func blob(c: CanvasItem, points: PackedVector2Array, col: Color, outline := 3.5, per := 5, lit := 0.86) -> void:
	var p := smooth(points, per)
	var mid := Vector2.ZERO
	var low := p[0]
	var high := p[0]
	for q in p:
		mid += q
		low = low.min(q)
		high = high.max(q)
	mid /= p.size()
	c.draw_colored_polygon(p, col.darkened(0.24))
	if lit > 0.0:
		var size := high - low
		var inner := PackedVector2Array()
		var to := mid + Vector2(-size.x * (1.0 - lit) * 0.42, -size.y * (1.0 - lit) * 0.42)
		for q in p:
			inner.append(to + (q - mid) * lit)
		c.draw_colored_polygon(inner, col)
	if outline > 0.0:
		p.append(p[0])
		p.append(p[1])
		c.draw_polyline(p, LINE, outline, true)

## A tapered tube along a line: hair, tail, arm, rope, jet of water. radius a at the start, b at the end, `belly` added in the middle.
static func ribbon(c: CanvasItem, line: PackedVector2Array, a: float, b: float, col: Color, outline := 3.0, belly := 0.0, shine := 0.28) -> void:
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
	if shine > 0.0 and maxf(a, b) > 3.0:
		var lit := PackedVector2Array()
		for i in n - 1:
			lit.append(line[i] + Vector2(-0.25, -0.38) * (lerpf(a, b, float(i) / (n - 1)) + belly * sin(PI * i / (n - 1))))
		if lit.size() > 1:
			c.draw_polyline(lit, col.lightened(shine), maxf(minf(a, b) * 0.5, 1.5))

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

## A tongue of fire (three tones) from `at` toward `angle`. clock moves it, seed_n makes each one different.
static func flame(c: CanvasItem, at: Vector2, angle: float, long: float, wide: float, clock: float, outer := Color("e8432d"), middle := Color("ff9a2e"), core := Color("fff0a0"), seed_n := 0) -> void:
	var dir := Vector2(cos(angle), sin(angle))
	var side := dir.orthogonal()
	var beat := 0.86 + 0.14 * sin(clock * 0.43 + seed_n * 1.7)
	for ring in 3:
		var k: float = [1.0, 0.68, 0.36][ring]
		var far := long * beat * (0.55 + 0.45 * k)
		var left := PackedVector2Array()
		var right := PackedVector2Array()
		for i in 7:
			var u := i / 6.0
			var sway := sin(clock * 0.31 + seed_n * 2.3 - u * 4.2) * wide * 0.55 * u
			var half := wide * k * (0.42 + 0.9 * u) * (1.0 - u) * 1.55 * (1.0 + 0.12 * sin(clock * 0.6 + i + seed_n))
			var q := at + dir * far * u + side * sway
			left.append(q + side * half)
			if i < 6 and i > 0:
				right.append(q - side * half)
		right.reverse()
		left.append_array(right)
		left.append(at - side * wide * k * 0.42 * 1.55)
		c.draw_colored_polygon(left, [outer, middle, core][ring])

# ---------------------------------------------------------------- things that happen: age in ticks since it began

## A ring that runs over the floor (seen from the side: flat).
static func ring(c: CanvasItem, at: Vector2, age: float, life: float, from: float, to: float, col: Color, thick := 9.0) -> void:
	if age < 0.0 or age >= life:
		return
	var u := age / life
	var r := lerpf(from, to, 1.0 - pow(1.0 - u, 3.0))
	c.draw_set_transform(at, 0.0, Vector2(1.0, 0.27))
	c.draw_arc(Vector2.ZERO, r, 0.0, TAU, 40, Color(LINE, 0.5 * (1.0 - u)), thick * (1.0 - u) + 5.0)
	c.draw_arc(Vector2.ZERO, r, 0.0, TAU, 40, Color(col, 1.0 - u), thick * (1.0 - u) + 1.0)
	c.draw_set_transform(Vector2.ZERO)

## Dust that a foot, a wheel or a fall raises: round puffs that leave the floor, grow and fade.
static func dust(c: CanvasItem, at: Vector2, age: float, size: float, col: Color, seed_n := 0, many := 6) -> void:
	if age < 0.0 or age >= 30.0:
		return
	var u := age / 30.0
	var go := 1.0 - pow(1.0 - u, 3.0)
	for i in many:
		var way := (i + 0.5) / many * 2.0 - 1.0 + 0.3 * (_dice(seed_n + i) - 0.5)
		var q := at + Vector2(way * size * (0.5 + go), -size * (0.12 + 0.5 * _dice(seed_n + i + 9)) * go)
		var r := size * (0.16 + 0.16 * _dice(seed_n + i + 20)) * (0.6 + 0.8 * go) * (1.0 - u * u)
		if r > 0.5:
			c.draw_circle(q, r + 2.0, Color(LINE, 0.35 * (1.0 - u)))
			c.draw_circle(q, r, Color(col, 0.95 - 0.7 * u))
			c.draw_circle(q + Vector2(-0.25, -0.3) * r, r * 0.55, Color(col.lightened(0.25), 0.9 - 0.8 * u))

## Drops thrown up from `at` on the floor; they fall back. power = px per tick at the start.
static func splash(c: CanvasItem, at: Vector2, age: float, power: float, col: Color, seed_n := 0, many := 10) -> void:
	if age < 0.0 or age > 40.0:
		return
	for i in many:
		var a := -PI * (0.18 + 0.64 * (i + _dice(seed_n + i)) / many)
		var v := Vector2(cos(a), sin(a)) * power * (0.55 + 0.6 * _dice(seed_n + i + 31))
		var q := v * age + Vector2(0, 0.24 * age * age)
		if q.y > 6.0:
			continue
		var way := (v + Vector2(0, 0.48 * age)) * 1.3
		var r := (2.2 + 3.6 * _dice(seed_n + i + 77)) * (1.0 - age / 60.0)
		c.draw_line(at + q - way, at + q, LINE, r * 2.0 + 3.0)
		c.draw_circle(at + q, r + 1.5, LINE)
		c.draw_line(at + q - way, at + q, col, r * 1.5)
		c.draw_circle(at + q, r, col.lightened(0.2))

## Soft light: use sparingly, few and big.
static func glow(c: CanvasItem, at: Vector2, r: float, col: Color, layers := 4) -> void:
	for i in layers:
		c.draw_circle(at, r * (1.0 - float(i) / layers), Color(col, col.a / layers))

## Size and strength of a word that jumps in, stays and leaves: x = scale for draw_set_transform, y = opacity. Write it with Kit.text.
static func pop(age: float, life: float) -> Vector2:
	if age < 0.0 or age >= life:
		return Vector2.ZERO
	return Vector2(maxf(ease_by(clampf(age / 10.0, 0.0, 1.0), "over"), 0.01), 1.0 - clampf((age - life + 10.0) / 10.0, 0.0, 1.0))

# ---------------------------------------------------------------- motion

## The spring after a landing or a blow: a scale for draw_set_transform. force 0.3 = strong. Wide and low first, then tall, then still.
static func spring(age: float, force: float, speed := 0.42, calm := 0.13) -> Vector2:
	if age < 0.0:
		return Vector2.ONE
	var k := force * exp(-calm * age) * cos(speed * age)
	return Vector2(1.0 + k, 1.0 - k)

## Poses. keys = [[tick, {"hand": Vector2, "lean": 3.0}, "ease"], ...]: a key may name only what changes; the rest keeps the last value named.
## The ease says how it ARRIVES at that key: "io" soft, "in" speeds up (into a blow), "out" slows down, "over" goes past and comes back, "line", "hold" jumps.
## late = {"hair": 3.0}: that part arrives so many ticks later. Same result for the same t: nothing is remembered.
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

static func _dice(n: int) -> float:
	var v := (n * 374761393 + 668265263) & 0x7fffffff
	v = ((v ^ (v >> 13)) * 1274126177) & 0x7fffffff
	return float((v ^ (v >> 16)) % 10007) / 10006.0

# ---------------------------------------------------------------- made for Cuca

## A shape worked out once: [filled outline, lit part, closed line]. Draw it many times with part().
static func bake(points: PackedVector2Array, per := 4, lit := 0.84, toward := Vector2(-0.09, -0.09)) -> Array:
	var p := smooth(points, per) if per > 1 else points.duplicate()
	var low := p[0]
	var high := p[0]
	for q in p:
		low = low.min(q)
		high = high.max(q)
	var mid := (low + high) * 0.5
	var to := mid + (high - low) * toward
	var inner := PackedVector2Array()
	for q in p:
		inner.append(to + (q - mid) * lit)
	var line := p.duplicate()
	line.append(p[0])
	line.append(p[1])
	return [p, inner, line]

static func part(c: CanvasItem, shape: Array, dark: Color, col: Color, outline := 3.5) -> void:
	c.draw_colored_polygon(shape[0], dark)
	c.draw_colored_polygon(shape[1], col)
	if outline > 0.0:
		c.draw_polyline(shape[2], LINE, outline, true)

## Outline only once around a whole tube, then dark, then the lit side. radii: one per point. Never crosses itself: circles and quads.
static func tube(c: CanvasItem, line: PackedVector2Array, radii: PackedFloat32Array, col: Color, dark: Color, outline := 3.5, light := Vector2(-0.16, -0.26)) -> void:
	for pass_n in 3:
		var tone: Color = [LINE, dark, col][pass_n]
		var grow: float = [outline, 0.0, 0.0][pass_n]
		var k: float = [1.0, 1.0, 0.7][pass_n]
		var tones := PackedColorArray([tone])
		var last := Vector2.ZERO
		var last_r := 0.0
		for i in line.size():
			var r := radii[i] * k + grow
			var q := line[i]
			if pass_n == 2:
				q += light * radii[i]
			c.draw_circle(q, r, tone)
			if i > 0 and last.distance_squared_to(q) > 0.01:
				var side := (q - last).orthogonal().normalized()
				c.draw_primitive(PackedVector2Array([last + side * last_r, q + side * r, q - side * r, last - side * last_r]), tones, PackedVector2Array())
			last = q
			last_r = r

## The joint in the middle of an arm or a leg.
static func elbow(a: Vector2, b: Vector2, len1: float, len2: float, bend: float) -> Vector2:
	var d := b - a
	var dist := clampf(d.length(), absf(len1 - len2) + 0.01, len1 + len2 - 0.01)
	var along := (len1 * len1 - len2 * len2 + dist * dist) / (2.0 * dist)
	var side := sqrt(maxf(len1 * len1 - along * along, 0.0))
	var u := d.normalized()
	return a + u * along + u.orthogonal() * side * bend

static func at(rotation: float, size: Vector2, pos: Vector2) -> Transform2D:
	return Transform2D(rotation, size, 0.0, pos)

static func swell(u: float) -> float:
	return sin(clampf(u, 0.0, 1.0) * PI)

static func span(t: float, from: float, to: float) -> float:
	return clampf((t - from) / maxf(to - from, 0.0001), 0.0, 1.0)

static func dice(n: int) -> float:
	return _dice(n)
