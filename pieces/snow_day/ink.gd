extends RefCounted
## Brushes. Everything here is a formula of its arguments: no state, no chance, no clock.
## Light comes from above left. `side` is 1 when the thing looks right and -1 when it is drawn mirrored: then the light is mirrored back.
const LINE := Color("1b1020")

# ---------------------------------------------------------------- numbers

static func dice(n: int) -> float:
	var v := (n * 374761393 + 668265263) & 0x7fffffff
	v = ((v ^ (v >> 13)) * 1274126177) & 0x7fffffff
	return float((v ^ (v >> 16)) % 10007) / 10006.0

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

static func soft(t: float, from: float, to: float) -> float:
	var u := clampf((t - from) / maxf(to - from, 0.0001), 0.0, 1.0)
	return u * u * (3.0 - 2.0 * u)

## Poses. keys = [[tick, {"hand": Vector2, "lean": 3.0}, "ease"], ...]: a key names only what changes; the ease says how it ARRIVES there.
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
		return from + (to - from) * ease_by(clampf((t - from_t) / maxf(k[0] - from_t, 0.001), 0.0, 1.0), k[2] if k.size() > 2 else "io")
	return from

## The middle joint of a two-part limb.
static func joint(a: Vector2, b: Vector2, len1: float, len2: float, bend: float) -> Vector2:
	var d := b - a
	var dist := clampf(d.length(), absf(len1 - len2) + 0.01, len1 + len2 - 0.01)
	var along := (len1 * len1 - len2 * len2 + dist * dist) / (2.0 * dist)
	var u := d.normalized()
	return a + u * along + u.orthogonal() * sqrt(maxf(len1 * len1 - along * along, 0.0)) * bend

# ---------------------------------------------------------------- lines

static func _curve(a: Vector2, b: Vector2, c: Vector2, d: Vector2, u: float) -> Vector2:
	return 0.5 * (2.0 * b + (c - a) * u + (2.0 * a - 5.0 * b + 4.0 * c - d) * u * u + (3.0 * b - a - 3.0 * c + d) * u * u * u)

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

# ---------------------------------------------------------------- moulds: shapes made once and stamped many times

## A closed shape ready to stamp: the whole of it, its lit part for each side, its outline.
static func mould(points: PackedVector2Array, per := 4, lit := 0.8, shift := 0.09) -> Dictionary:
	var p := smooth(points, per) if per > 1 else points
	var mid := Vector2.ZERO
	var low := p[0]
	var high := p[0]
	for q in p:
		mid += q
		low = low.min(q)
		high = high.max(q)
	mid /= p.size()
	var size := high - low
	var out := {"all": p}
	for side in [1, -1]:
		var part := PackedVector2Array()
		for q in p:
			part.append(mid + Vector2(-size.x * shift * side, -size.y * shift) + (q - mid) * lit)
		out[side] = part
	var line := p.duplicate()
	line.append(p[0])
	line.append(p[1])
	out["line"] = line
	return out

static func stamp(c: CanvasItem, m: Dictionary, col: Color, side := 1, outline := 3.0, dark := 0.24) -> void:
	c.draw_colored_polygon(m.all, col.darkened(dark))
	c.draw_colored_polygon(m[side], col)
	if outline > 0.0:
		c.draw_polyline(m.line, LINE, outline, true)

## A lump of snow: never a circle. Unit size.
static func lump(seed_n: int, corners := 9, rough := 0.2) -> PackedVector2Array:
	var p := PackedVector2Array()
	for i in corners:
		var a := TAU * (i + 0.5 * dice(seed_n * 31 + i)) / corners
		p.append(Vector2(cos(a), sin(a) * 0.94) * (1.0 - rough * dice(seed_n * 17 + i * 3)))
	return smooth(p, 2)

# ---------------------------------------------------------------- limbs

## An arm or a leg: three joints, three radii. Ink, a dark side below, a lit side above.
static func limb(c: CanvasItem, a: Vector2, m: Vector2, b: Vector2, ra: float, rm: float, rb: float, col: Color, side := 1, outline := 3.0) -> void:
	var n1 := (m - a).orthogonal().normalized()
	var n2 := (b - m).orthogonal().normalized()
	var one := PackedColorArray([col])
	var nil := PackedVector2Array()
	for turn in 3:
		var g := outline if turn == 0 else 0.0
		var k := 0.72 if turn == 2 else 1.0
		var tone: Color = LINE if turn == 0 else (col.darkened(0.26) if turn == 1 else col)
		var go := Vector2(-0.2 * side, -0.24) if turn == 2 else Vector2.ZERO
		var qa := a + go * ra
		var qm := m + go * rm
		var qb := b + go * rb
		var wa := ra * k + g
		var wm := rm * k + g
		var wb := rb * k + g
		c.draw_circle(qa, wa, tone)
		c.draw_circle(qm, wm, tone)
		c.draw_circle(qb, wb, tone)
		one[0] = tone
		c.draw_primitive(PackedVector2Array([qa + n1 * wa, qm + n1 * wm, qm - n1 * wm, qa - n1 * wa]), one, nil)
		c.draw_primitive(PackedVector2Array([qm + n2 * wm, qb + n2 * wb, qb - n2 * wb, qm - n2 * wm]), one, nil)

## A soft band along a line, thick a at the start and b at the end: scarf, branch, trail.
static func band(c: CanvasItem, line: PackedVector2Array, a: float, b: float, col: Color, outline := 3.0, dark := 0.24) -> void:
	var n := line.size()
	var one := PackedColorArray([col])
	var nil := PackedVector2Array()
	for turn in (3 if outline > 0.0 else 1):
		var g := outline if turn == 0 and outline > 0.0 else 0.0
		var tone := col
		var k := 1.0
		var go := 0.0
		if outline > 0.0:
			tone = LINE if turn == 0 else (col.darkened(dark) if turn == 1 else col)
			if turn == 2:
				k = 0.66
				go = -0.26
		one[0] = tone
		var last := Vector2.ZERO
		var last_r := 0.0
		for i in n:
			var r := lerpf(a, b, float(i) / (n - 1))
			var q := line[i] + Vector2(0.4 * go * r, go * r)
			r = r * k + g
			c.draw_circle(q, r, tone)
			if i > 0:
				var w := (q - last).orthogonal().normalized()
				c.draw_primitive(PackedVector2Array([last + w * last_r, q + w * r, q - w * r, last - w * last_r]), one, nil)
			last = q
			last_r = r

## An oval, for a transform already chosen: the caller gives the base so that ovals can turn inside a figure.
static func oval(c: CanvasItem, base: Transform2D, at: Vector2, angle: float, rx: float, ry: float, col: Color) -> void:
	c.draw_set_transform_matrix(base * Transform2D(angle, Vector2(rx, ry), 0.0, at))
	c.draw_circle(Vector2.ZERO, 1.0, col)

# ---------------------------------------------------------------- things that flow

## The joints of a loose chain (kept in the state, moved in tick): each one follows the one before it.
static func follow(chain: Array, head: Vector2, gap: float, pull: Vector2, slack := 0.35) -> void:
	chain[0] = head
	for i in range(1, chain.size()):
		var want: Vector2 = chain[i] + pull * (0.4 + 0.6 * i / chain.size())
		var before: Vector2 = chain[i - 1]
		var d := want - before
		if d.length_squared() < 0.0001:
			d = Vector2(0, 1)
		var place := before + d.normalized() * gap
		chain[i] = want.lerp(place, 1.0 - slack) if d.length() < gap * 1.6 else place

static func shadow(c: CanvasItem, at: Vector2, wide: float, high := 0.0, dark := 0.34) -> void:
	var k := clampf(1.0 - high / 380.0, 0.22, 1.0)
	c.draw_set_transform(at, 0.0, Vector2(1.0, 0.24))
	c.draw_circle(Vector2.ZERO, wide * 0.5 * (0.7 + 0.3 * k), Color(0.22, 0.12, 0.42, dark * k))
	c.draw_set_transform(Vector2.ZERO)
