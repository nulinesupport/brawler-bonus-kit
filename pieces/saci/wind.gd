extends RefCounted
## Wind, smoke, petals, the cap in flight and the bottle. The dust devil is made of flat ribbons, each with its own height, width, length and
## speed: the halves behind the axis are painted before the body, the halves in front after it.
const Ink := preload("res://pieces/saci/ink.gd")
const LINE := Color("1b1020")
const EDGE := Color("4b2350")
const DUST := [Color("fcdfc3"), Color("d79aa8"), Color("f6af81"), Color("b9789f"), Color("fad0aa")]
const PETAL := [Color("e23a9a"), Color("c02571"), Color("5da33c"), Color("f3b631"), Color("ff7fc0")]
## The colours of his clothes from the floor to the top: when he becomes wind, they stay in it.
const HIS := [Color("c27f55"), Color("3f8f7a"), Color("3f8f7a"), Color("fbe6c8"), Color("2b3a78"), Color("fbe6c8"), Color("e3263a"), Color("e3263a")]

static func axis(h: float, clock: float, wide: float) -> float:
	return wide * (0.26 * sin(clock * 0.10 - h * 3.4) * h + 0.10 * sin(clock * 0.23 + h * 6.0) * h)

static func girth(h: float, clock: float) -> float:
	return 0.30 + 0.62 * h + 0.24 * sin(h * 8.0 - clock * 0.09) * (1.0 - 0.5 * h)

## Computes the ribbons once: {"back": [...], "front": [...]}. grow 0..1 rises from the floor, open > 0 throws them outward (the burst).
static func ribbons(clock: float, tall: float, wide: float, grow: float, seed_n: int, his: float, many := 8, open := 0.0) -> Dictionary:
	var out := {"back": [], "front": []}
	for i in many:
		var h := (i + 0.35) / many
		if h > grow:
			continue
		var arrive := clampf((grow - h) * 5.0, 0.0, 1.0)
		var d1 := Ink.dice(seed_n + i * 7)
		var d2 := Ink.dice(seed_n + i * 7 + 3)
		var head := clock * lerpf(0.34, 0.2, h) + i * 2.39 + seed_n
		var sweep := lerpf(3.0, 5.4, d1) * arrive * (1.0 - 0.45 * open)
		var climb := tall * lerpf(0.07, 0.17, d2)
		var band := lerpf(8.0, 19.0, h) * lerpf(0.75, 1.25, d2) * (tall / 210.0) * (1.0 - open)
		if band < 1.5 or sweep < 0.3:
			continue
		var reach := wide * girth(h, clock) * lerpf(0.85, 1.22, d1) * (1.0 + open * 1.5)
		var col: Color = DUST[(i + seed_n) % 5]
		if his > 0.0:
			col = col.lerp(HIS[mini(i * 8 / many, 7)], his)
		# cut the ribbon where it passes behind or in front of the axis
		var from := head - sweep
		var half := floorf(from / PI)
		while half * PI < head:
			var a := maxf(half * PI, from)
			var b := minf((half + 1.0) * PI, head)
			half += 1.0
			if b - a < 0.12:
				continue
			var steps := maxi(3, int((b - a) * 2.6))
			var top := PackedVector2Array()
			var low := PackedVector2Array()
			for k in steps + 1:
				var g := lerpf(a, b, float(k) / steps)
				var u := (g - from) / sweep                     # 0 = the tail, 1 = the head of the ribbon
				var way := h + (climb / tall) * (u - 0.5)
				var r := reach * (1.0 + 0.22 * (1.0 - u) + 0.06 * sin(clock * 0.2 + i))
				var w := maxf(band * minf(u * 1.7, 1.0) * minf((1.0 - u) * 5.0, 1.0), 0.7) * 0.5
				var q := Vector2(axis(way, clock, wide) + cos(g) * r, -way * tall + sin(g) * r * 0.24)
				top.append(q - Vector2(0, w))
				low.append(q + Vector2(0, w))
			var front := sin((a + b) * 0.5) > 0.0
			var tone := col if front else col.darkened(0.42)
			out["front" if front else "back"].append([top, low, tone, h])
	return out

static func paint(c: CanvasItem, at: Vector2, list: Array, alpha := 1.0) -> void:
	c.draw_set_transform(at)
	for one in list:
		var skin: PackedVector2Array = one[0].duplicate()
		var low: PackedVector2Array = one[1].duplicate()
		low.reverse()
		skin.append_array(low)
		c.draw_colored_polygon(skin, Color(one[2], alpha * 0.94))
		skin.append(skin[0])
		c.draw_polyline(skin, Color(EDGE, alpha), 2.4)
		var shine := PackedVector2Array()
		var top: PackedVector2Array = one[0]
		for i in top.size():
			shine.append(top[i].lerp(one[1][i], 0.3))
		c.draw_polyline(shine, Color(one[2].lightened(0.45), alpha), 2.0)
	c.draw_set_transform(Vector2.ZERO)

## Petals of the bougainvillea and leaves that the wind steals from the arches. front: the half nearer to us.
static func petals(c: CanvasItem, at: Vector2, clock: float, tall: float, wide: float, seed_n: int, front: bool, many := 9, power := 1.0) -> void:
	for i in many:
		var a := clock * lerpf(0.10, 0.19, Ink.dice(seed_n + i)) + i * 2.1
		if (sin(a) > 0.0) != front:
			continue
		var h := fposmod(Ink.dice(seed_n + i + 50) + clock * 0.006, 1.0)
		if h > power:
			continue
		var r := wide * (girth(h, clock) + 0.35)
		petal(c, at + Vector2(axis(h, clock, wide) + cos(a) * r, -h * tall * 1.1 + sin(a) * r * 0.26), clock * 0.2 + i * 1.3, 6.5 + 2.5 * Ink.dice(i), PETAL[i % 5])

static func petal(c: CanvasItem, at: Vector2, angle: float, size: float, col: Color, alpha := 1.0) -> void:
	var u := Vector2(cos(angle), sin(angle)) * size
	var v := u.orthogonal() * (0.35 + 0.25 * sin(angle * 1.7))
	if absf(v.length()) < 0.8:
		v = u.orthogonal() * 0.2
	var p := PackedVector2Array([at - u, at + v, at + u * 1.1, at - v])
	c.draw_primitive(PackedVector2Array([at - u * 1.35, at + v * 1.6, at + u * 1.45, at - v * 1.6]), _four(Color(LINE, alpha)), PackedVector2Array())
	c.draw_primitive(p, _four(Color(col, alpha)), PackedVector2Array())
	c.draw_line(at - u * 0.7, at + u * 0.8, Color(col.lightened(0.45), alpha), 1.4)

static func _four(col: Color) -> PackedColorArray:
	return PackedColorArray([col, col, col, col])

## What the foot of the wind does to the street.
static func skirt(c: CanvasItem, at: Vector2, clock: float, wide: float, power: float) -> void:
	if power <= 0.05:
		return
	c.draw_set_transform(at, 0.0, Vector2(1.0, 0.27))
	for i in 3:
		var r := wide * (0.5 + 0.28 * i) * power
		var a := clock * (0.26 - 0.05 * i) + i * 2.0
		c.draw_arc(Vector2.ZERO, r, a, a + 2.6, 12, Color(EDGE, 0.5), 8.0)
		c.draw_arc(Vector2.ZERO, r, a + 0.1, a + 2.5, 12, Color(DUST[i], 0.85), 4.0)
	c.draw_set_transform(Vector2.ZERO)
	for i in 4:
		var u := fposmod(clock * 0.035 + i * 0.25, 1.0)
		var way := 1.0 if i % 2 == 0 else -1.0
		var q := at + Vector2(way * wide * (0.35 + 0.75 * u) * power, -5.0 - 12.0 * u)
		var r := (4.0 + 7.0 * u) * power
		c.draw_circle(q, r + 1.8, Color(EDGE, 0.4 * (1.0 - u)))
		c.draw_circle(q, r, Color(DUST[i], 0.9 * (1.0 - u)))

## One whole arc of wind around a body: the trace of the spinning leg.
static func sweep(c: CanvasItem, at: Vector2, reach: float, head: float, long: float, thick: float, front: bool, col: Color) -> void:
	var from := head - long
	var half := floorf(from / PI)
	c.draw_set_transform(at)
	while half * PI < head:
		var a := maxf(half * PI, from)
		var b := minf((half + 1.0) * PI, head)
		half += 1.0
		if b - a < 0.15 or (sin((a + b) * 0.5) > 0.0) != front:
			continue
		var top := PackedVector2Array()
		var low := PackedVector2Array()
		for k in 10:
			var g := lerpf(a, b, k / 9.0)
			var w := maxf(thick * (g - from) / long, 0.7) * 0.5
			var q := Vector2(cos(g) * reach, sin(g) * reach * 0.25)
			top.append(q - Vector2(0, w))
			low.append(q + Vector2(0, w))
		low.reverse()
		top.append_array(low)
		c.draw_colored_polygon(top, col if front else col.darkened(0.3))
		top.append(top[0])
		c.draw_polyline(top, EDGE, 2.4)
	c.draw_set_transform(Vector2.ZERO)

# ---------------------------------------------------------------- smoke

## A slow cloud with curls, u = how much of it has formed, fade 1 = there, 0 = gone. low: only the part that passes in front of the feet.
static func cloud(c: CanvasItem, at: Vector2, clock: float, size: Vector2, u: float, fade: float, seed_n: int, low: bool) -> void:
	var puffs := []
	var many := 5 if low else 9
	for i in many:
		var a := i * 2.4 + seed_n
		var way := (i + 0.5) / many * 2.0 - 1.0
		var q := Vector2(way * size.x * 0.5 + 6.0 * sin(clock * 0.05 + a), -14.0 - 4.0 * sin(clock * 0.07 + a) if low else -size.y * (0.30 + 0.46 * Ink.dice(seed_n + i)) + 6.0 * sin(clock * 0.06 + a * 1.7))
		var r := (0.13 + 0.10 * Ink.dice(seed_n + i + 20)) * size.x * u * (1.0 - 0.22 * absf(way))
		puffs.append([at + q * u, r * (0.62 if low else 1.0) * (0.6 + 0.4 * fade)])
	var veil := fade * (0.55 if low else 0.8)
	for p in puffs:
		c.draw_circle(p[0], p[1] + 3.0, Color(EDGE, veil))
	for i in puffs.size():
		c.draw_circle(puffs[i][0], puffs[i][1], Color(Color("a893bd"), veil))
	for i in puffs.size():
		c.draw_circle(puffs[i][0] + Vector2(-0.18, -0.22) * puffs[i][1], puffs[i][1] * 0.72, Color(Color("d9cbe4"), veil))
	if low or fade < 0.3:
		return
	for i in range(0, puffs.size(), 2):     # the curls: a spiral drawn with one line
		var line := PackedVector2Array()
		var r0: float = puffs[i][1]
		for k in 10:
			var g := k * 0.62 + clock * 0.045 * (1.0 if i % 4 == 0 else -1.0) + i
			line.append(puffs[i][0] + Vector2(cos(g), sin(g)) * r0 * (0.72 - 0.062 * k))
		c.draw_polyline(line, Color(EDGE, 0.6 * fade), 2.4)

## The thread of smoke of the pipe: points from the state, the newest first.
static func thread(c: CanvasItem, points: Array, alpha: float) -> void:
	var n := points.size()
	for pass_n in 2:
		for i in range(1, n):
			var u := float(i) / n
			var col := Color(EDGE, 0.35 * alpha * (1.0 - u)) if pass_n == 0 else Color(Color("f1e6f4"), 0.75 * alpha * (1.0 - u))
			c.draw_line(points[i - 1], points[i], col, (3.0 + 7.0 * u) + (3.0 if pass_n == 0 else 0.0))

# ---------------------------------------------------------------- the cap alone, and the bottle

## spin turns it like a plate; tilt rolls it; lie 1 = it lies on the floor.
static func cap(c: CanvasItem, at: Vector2, spin: float, tilt: float, lie: float) -> void:
	var red := Color("e3263a")
	c.draw_set_transform(at, tilt)
	var side := cos(spin)
	var tail := PackedVector2Array([Vector2(side * -4.0, -16)])
	for i in 4:
		var a := spin - i * 0.5
		tail.append(Vector2(-cos(a) * (13.0 + i * 13.0), -24.0 + i * (3.0 + 5.0 * lie) - sin(a) * (3.0 + i * 3.0)))
	Ink.tube(c, Ink.thread(PackedVector2Array([Vector2(0, -1), Vector2(side * -2.0, -13)] + Array(tail)), 3), PackedFloat32Array([22.0, 18.0, 13.0, 9.0, 7.0, 5.0, 3.0]), red, -1.0, 3.0, false, true)
	var brim := Ink.smooth(PackedVector2Array([Vector2(-26, -2), Vector2(-14, 5), Vector2(0, 7), Vector2(14, 5), Vector2(26, -2), Vector2(24, -10), Vector2(0, -4), Vector2(-24, -10)]), 3)
	Ink.patch(c, brim, Color("a3142f"), 3.0)
	c.draw_line(Vector2(-18, 0), Vector2(6, 3), red.lightened(0.3), 3.0)
	c.draw_set_transform(Vector2.ZERO)

const GLASS := [Vector2(-9, -88), Vector2(9, -88), Vector2(9, -66), Vector2(21, -54), Vector2(24, -40), Vector2(24, -10), Vector2(20, 0), Vector2(-20, 0), Vector2(-24, -10), Vector2(-24, -40), Vector2(-21, -54), Vector2(-9, -66)]

## full 0..1: how much of him is inside. stopper: "cork", "none" or "cap".
static func bottle(c: CanvasItem, at: Vector2, tilt: float, size: Vector2, full: float, stopper: String, clock: float, eyes: String, look: float) -> void:
	c.draw_set_transform(at, tilt, size)
	var skin := Ink.smooth(PackedVector2Array(GLASS), 2)
	c.draw_colored_polygon(skin, Color(0.10, 0.36, 0.36, 0.62))
	if full > 0.02:
		for i in 5:
			var h := -8.0 - i * 10.0
			if i / 5.0 > full:
				break
			var a := clock * 0.24 + i * 1.7
			var x0 := cos(a) * 15.0
			var col: Color = HIS[i + 2]
			c.draw_line(Vector2(-x0, h - 3.0), Vector2(x0, h + 3.0), EDGE, 9.0)
			c.draw_line(Vector2(-x0, h - 3.0), Vector2(x0, h + 3.0), col, 5.6)
		if full > 0.9:
			for i in 2:
				var e := Vector2(-7.0 + i * 14.0 + look * 3.0, -36.0)
				if eyes == "shut":
					c.draw_line(e + Vector2(-5, 0), e + Vector2(5, 0), LINE, 3.6)
				else:
					c.draw_circle(e, 6.6, LINE)
					c.draw_circle(e, 5.0, Color("fff6e2"))
					c.draw_circle(e + Vector2(look * 1.5, 0.5), 2.9, Color("ffb52a"))
					c.draw_circle(e + Vector2(look * 1.5, 0.5), 1.5, LINE)
					c.draw_line(e + Vector2(-7, -8 + i * 5), e + Vector2(7, -3 - i * 5), LINE, 3.4)
	c.draw_line(Vector2(-17, -44), Vector2(-17, -12), Color(1, 1, 1, 0.65), 4.0)
	c.draw_line(Vector2(-5, -82), Vector2(-5, -68), Color(1, 1, 1, 0.6), 2.6)
	c.draw_line(Vector2(17, -18), Vector2(15, -8), Color(1, 1, 1, 0.35), 3.0)
	Ink.edge(c, skin, 3.0)
	c.draw_line(Vector2(-11, -80), Vector2(11, -80), LINE, 7.0)
	c.draw_line(Vector2(-10, -80), Vector2(10, -80), Color("5fb0a4"), 3.0)
	if stopper == "cork":
		c.draw_colored_polygon(PackedVector2Array([Vector2(-6, -88), Vector2(-8, -101), Vector2(8, -101), Vector2(6, -88)]), Color("c98a52"))
		Ink.edge(c, PackedVector2Array([Vector2(-6, -88), Vector2(-8, -101), Vector2(8, -101), Vector2(6, -88)]), 2.6)
	c.draw_set_transform(Vector2.ZERO)

# ---------------------------------------------------------------- the danger on the floor

static func warning(c: CanvasItem, at: Vector2, wide: float, deep: float, u: float, live: bool, clock: float) -> void:
	c.draw_set_transform(at, 0.0, Vector2(1.0, deep / wide))
	var r := wide * 0.5
	var col := Color(1.0, 0.22, 0.2)
	c.draw_circle(Vector2.ZERO, r, Color(col, 0.3 if live else 0.15))
	if not live:
		c.draw_circle(Vector2.ZERO, r * u, Color(col, 0.26))
	for i in 3:
		var a := clock * 0.12 + i * TAU / 3.0
		c.draw_arc(Vector2.ZERO, r, a, a + 1.5, 10, Color(LINE, 0.4), 7.0)
		c.draw_arc(Vector2.ZERO, r, a, a + 1.5, 10, Color(1.0, 0.55, 0.35, 0.95), 4.0)
	c.draw_set_transform(Vector2.ZERO)
