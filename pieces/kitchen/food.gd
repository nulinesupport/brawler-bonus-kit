extends RefCounted
## The things that fly. FULL = warm colours, food above the rim, steam, rocks but never spins. EMPTY = cold steel, spins, glints.
const Ink := preload("res://pieces/kitchen/ink.gd")
const LINE := Color("1b1020")
const STEEL := Color("93a9c4")
const STEEL_DARK := Color("55668a")
const STEEL_LIT := Color("e4f1fa")
const IRON := Color("4a5674")
const IRON_LIT := Color("8ea2c4")
const BRASS := Color("ffc23c")
const CLAY := Color("c4562c")
const STEW := Color("ff8a1c")
const LEAF := Color("5fae3a")
const SHRIMP := Color("ff7d62")
const CREAM := Color("fff3d8")

## An ellipse as points: from and to in turns, so that half ones are possible.
static func oval(mid: Vector2, rx: float, ry: float, many := 16, from := 0.0, to := 1.0) -> PackedVector2Array:
	var out := PackedVector2Array()
	var n := many if to - from >= 0.999 else many + 1
	for i in n:
		var a := TAU * lerpf(from, to, float(i) / many)
		out.append(mid + Vector2(cos(a) * rx, sin(a) * ry))
	return out

static func ink(c: CanvasItem, p: PackedVector2Array, col: Color, thick := 3.0) -> void:
	c.draw_colored_polygon(p, col)
	var l := p.duplicate()
	l.append(p[0])
	l.append(p[1])
	c.draw_polyline(l, LINE, thick)

# ---------------------------------------------------------------- full ones

## at = middle of the underside. turn = the angle of the tray. lift = how far the food is above it. squash 0.3 = strong. hop = clock for the food's own dance.
static func full(c: CanvasItem, kind: String, at: Vector2, turn: float, lift: float, squash: float, clock: float, seed_n: int, white: bool, size := 1.0) -> void:
	var flat := Vector2(1.0 + squash, 1.0 - squash) * size
	c.draw_set_transform(at, turn, flat)
	var under := cos(turn) < 0.0     # the tray shows its back in the middle of the flip
	match kind:
		"acaraje":
			_tray(c, BRASS, under)
		"moqueca":
			_bowl(c, under)
		_:
			_platter(c, under)
	# the food stays upright while the tray turns under it, and leans a little less than the tray when it lies on it
	var lean := turn if lift < 1.0 else 0.0
	var up := Vector2(0, -lift).rotated(0.0)
	c.draw_set_transform(at + up * size, lean, flat)
	match kind:
		"acaraje":
			for i in 4:
				var one: Array = [[Vector2(-26, -17), 0.0], [Vector2(26, -17), 0.7], [Vector2(-1, -15), 0.35], [Vector2(3, -31), 0.9]][[3, 0, 1, 2][i]]
				var own := lift * (0.55 * float(one[1]) - 0.12)
				_fritter(c, one[0] + Vector2(0, -own), 0.35 * sin(clock * 0.14 + float(one[1]) * 6.0) * minf(lift / 30.0, 1.0), seed_n + i)
		"moqueca":
			_stew(c, lift, clock)
		_:
			_fish(c, lift, clock)
	if white:
		c.draw_colored_polygon(oval(Vector2(0, -16), 46, 24), Color(1, 1, 1, 0.85))
	c.draw_set_transform(Vector2.ZERO)

static func _tray(c: CanvasItem, col: Color, under: bool) -> void:
	c.draw_polyline(PackedVector2Array([Vector2(-41, -7), Vector2(-54, -12), Vector2(-52, -3), Vector2(-40, -3)]), LINE, 7.0)
	c.draw_polyline(PackedVector2Array([Vector2(41, -7), Vector2(54, -12), Vector2(52, -3), Vector2(40, -3)]), LINE, 7.0)
	c.draw_polyline(PackedVector2Array([Vector2(-41, -7), Vector2(-53, -11), Vector2(-51, -4), Vector2(-40, -3)]), col, 3.0)
	c.draw_polyline(PackedVector2Array([Vector2(41, -7), Vector2(53, -11), Vector2(51, -4), Vector2(40, -3)]), col.darkened(0.2), 3.0)
	var side := oval(Vector2(0, -7), 45, 9, 14, 0.0, 0.5)
	side.append(Vector2(-47, -11))
	side.append(Vector2(47, -11))
	ink(c, side, col.darkened(0.28))
	ink(c, oval(Vector2(0, -11), 47, 8, 18), col, 2.5)
	if under:
		c.draw_polyline(oval(Vector2(0, -10), 30, 4, 12), col.darkened(0.35), 2.0)
		return
	# banana leaf hanging over the edge
	ink(c, PackedVector2Array([Vector2(-40, -12), Vector2(-22, -17), Vector2(6, -16), Vector2(30, -17), Vector2(43, -11), Vector2(33, -4), Vector2(22, -8), Vector2(9, 0), Vector2(-6, -7), Vector2(-20, -1), Vector2(-29, -8)]), LEAF, 2.0)
	c.draw_line(Vector2(-32, -11), Vector2(35, -11), LEAF.lightened(0.35), 1.5)

## Acaraje: a golden bean fritter, split open and filled with shrimp, green and yellow.
static func _fritter(c: CanvasItem, at: Vector2, tilt: float, n: int) -> void:
	var p := PackedVector2Array()
	for i in 12:
		var a := TAU * i / 12.0 + tilt
		var r := 1.0 + 0.09 * sin(a * 5.0 + n)
		p.append(at + Vector2(cos(a) * 15.0 * r, sin(a) * 12.5 * r))
	ink(c, p, Color("d9812a"), 3.0)
	c.draw_circle(at + Vector2(-5, 3.5), 6.0, Color("b45f1d"))
	c.draw_circle(at + Vector2(-6, -4), 3.0, Color("ffb95a"))
	var u := Vector2(cos(tilt), sin(tilt))
	c.draw_line(at - u * 11 + Vector2(0, -2), at + u * 12 + Vector2(0, -3), LINE, 8.0)
	c.draw_line(at - u * 10 + Vector2(0, -2), at + u * 11 + Vector2(0, -3), Color("ffe08a"), 5.0)
	c.draw_line(at - u * 3 + Vector2(0, -1), at + u * 2 + Vector2(0, -2), LEAF, 4.0)
	c.draw_arc(at + u * 5 + Vector2(0, -4), 4.2, PI * 0.9, TAU * 1.02, 6, SHRIMP, 4.0)

static func _bowl(c: CanvasItem, under: bool) -> void:
	for d: float in [-1.0, 1.0]:
		c.draw_arc(Vector2(43 * d, -15), 7.0, 0, TAU, 10, LINE, 8.0)
		c.draw_arc(Vector2(43 * d, -15), 7.0, 0, TAU, 10, CLAY.lightened(0.1) if d < 0 else CLAY.darkened(0.2), 3.5)
	var p := PackedVector2Array([Vector2(-44, -21), Vector2(44, -21), Vector2(41, -9), Vector2(28, 0), Vector2(-28, 0), Vector2(-41, -9)])
	ink(c, p, CLAY.darkened(0.25))
	c.draw_colored_polygon(PackedVector2Array([Vector2(-42, -20), Vector2(14, -20), Vector2(6, -5), Vector2(-26, -2), Vector2(-38, -9)]), CLAY)
	c.draw_line(Vector2(-37, -14), Vector2(-29, -5), CLAY.lightened(0.35), 3.0)
	for i in 6:   # a band pressed with the fingers
		c.draw_circle(Vector2(-31 + 12.5 * i, -13), 2.2, CLAY.darkened(0.45))
	ink(c, oval(Vector2(0, -21), 44, 7, 18), CLAY.lightened(0.15) if under else Color("7c2a14"), 2.5)

static func _stew(c: CanvasItem, lift: float, clock: float) -> void:
	var k := minf(lift / 26.0, 1.0)
	var p := PackedVector2Array()
	for i in 16:
		var a := TAU * i / 16.0
		var wave := 1.0 + 0.07 * k * sin(a * 3.0 + clock * 0.3)
		var low := 7.0 + 7.0 * k
		p.append(Vector2(cos(a) * lerpf(40.0, 34.0, k) * wave, -24 + (sin(a) * low if sin(a) > 0 else sin(a) * 13.0) * wave))
	ink(c, p, STEW, 3.0)
	c.draw_line(Vector2(-27, -30), Vector2(-8, -34), Color("ffd27a"), 4.0)
	c.draw_arc(Vector2(17, -29 - lift * 0.18), 7.0, 0, TAU, 10, LINE, 6.0)
	c.draw_arc(Vector2(17, -29 - lift * 0.18), 7.0, 0, TAU, 10, Color("e02f2f"), 3.5)
	c.draw_arc(Vector2(-19, -26 - lift * 0.3), 6.0, 0, TAU, 10, Color("4f9f35"), 3.5)
	var q := Vector2(-1, -34 - lift * 0.42)
	c.draw_arc(q, 8.0, PI * 0.8, TAU * 1.06, 9, LINE, 11.0)
	c.draw_arc(q, 8.0, PI * 0.8, TAU * 1.06, 9, SHRIMP, 6.0)
	c.draw_line(q + Vector2(8, 2), q + Vector2(14, 6), LINE, 5.0)
	c.draw_line(q + Vector2(8, 2), q + Vector2(13, 5), SHRIMP.darkened(0.15), 3.0)

static func _platter(c: CanvasItem, under: bool) -> void:
	var red := Color("e2453a")
	var side := oval(Vector2(0, -7), 48, 8, 14, 0.0, 0.5)
	side.append(Vector2(-54, -11))
	side.append(Vector2(54, -11))
	ink(c, side, red.darkened(0.3))
	ink(c, oval(Vector2(0, -11), 55, 8, 20), red, 2.5)
	c.draw_colored_polygon(oval(Vector2(0, -11), 45, 5, 16), red.darkened(0.25) if under else CREAM)
	if not under:
		c.draw_circle(Vector2(-31, -13), 5.5, LINE)
		c.draw_circle(Vector2(-31, -13), 4.0, Color("b6d94c"))

## A whole fried fish: it swims in the air.
static func _fish(c: CanvasItem, lift: float, clock: float) -> void:
	var k := minf(lift / 26.0, 1.0)
	var top := PackedVector2Array()
	var low := PackedVector2Array()
	for i in 9:
		var u := i / 8.0
		var sway := sin(clock * 0.45 - u * 3.4) * 9.0 * k * u + 7.0 * k * (0.5 - u)
		var fat := 13.0 * sin(PI * pow(u, 0.72)) + 2.6
		var x := -44.0 + 80.0 * u
		top.append(Vector2(x, -23 + sway - fat))
		low.append(Vector2(x, -23 + sway + fat * 0.8))
	var e := (top[8] + low[8]) * 0.5
	var flick := sin(clock * 0.45 - 4.2) * 7.0 * k
	var col := Color("f2932f")
	ink(c, PackedVector2Array([e + Vector2(-5, 0), e + Vector2(17, -14 + flick), e + Vector2(12, 0 + flick * 0.6), e + Vector2(17, 11 + flick)]), col.darkened(0.2), 3.0)
	ink(c, PackedVector2Array([top[3] + Vector2(0, 2), top[4] + Vector2(3, -9), top[6] + Vector2(0, -3), top[6] + Vector2(0, 3)]), col.darkened(0.25), 2.5)
	var all := top.duplicate()
	var back := low.duplicate()
	back.reverse()
	all.append_array(back)
	ink(c, all, col, 3.0)
	var belly := PackedVector2Array()
	for i in range(1, 8):
		belly.append(top[i].lerp(low[i], 0.62))
	for i in range(7, 0, -1):
		belly.append(top[i].lerp(low[i], 0.95))
	c.draw_colored_polygon(belly, col.darkened(0.22))
	for i in range(3, 7):   # cuts of the knife
		c.draw_line(top[i].lerp(low[i], 0.2) + Vector2(3, 0), top[i].lerp(low[i], 0.75) + Vector2(-2, 0), Color("8f3f12"), 2.5)
	var eye := top[1].lerp(low[1], 0.36) + Vector2(3, 0)
	c.draw_circle(eye, 5.0, LINE)
	c.draw_circle(eye, 3.6, Color.WHITE)
	c.draw_circle(eye + Vector2(-0.8, 0), 1.7, LINE)

## Steam seen from afar: three curls that rise and lag behind the way the thing goes.
static func steam(c: CanvasItem, at: Vector2, way: Vector2, clock: float, seed_n: int, size := 1.0) -> void:
	for i in 3:
		var left := PackedVector2Array()
		var right := PackedVector2Array()
		var rise := (30.0 + 12.0 * ((i * 7 + seed_n) % 3)) * size
		var x0 := (i - 1) * 21.0 * size
		for k in 7:
			var u := k / 6.0
			var q := at + Vector2(x0 + sin(clock * 0.13 + i * 2.1 + seed_n - u * 5.0) * 7.0 * size * (0.3 + u), -rise * u) - way * u * u * 4.2
			var half := (1.2 + 5.2 * sin(PI * minf(u * 1.05, 1.0))) * size
			left.append(q + Vector2(-half, 0))
			right.append(q + Vector2(half, 0))
		right.reverse()
		left.append_array(right)
		var line := left.duplicate()
		line.append(left[0])
		c.draw_polyline(line, Color(LINE, 0.45), 2.5)
		c.draw_colored_polygon(left, Color(1.0, 0.97, 0.9, 0.86))

# ---------------------------------------------------------------- empty ones: at = their middle

static func empty(c: CanvasItem, kind: String, at: Vector2, turn: float, squash: float, white: bool, ring: float, fade := 1.0, size := 1.0) -> void:
	var to := Vector2(1.0 + squash, 1.0 - squash) * size
	if ring > 0.05:   # it still rings: two ghosts of the outline tremble around it
		for d: float in [-1.0, 1.0]:
			c.draw_set_transform(at + Vector2(d * ring * 7.0, d * ring * 3.0), turn, to * (1.0 + 0.12 * ring))
			c.draw_arc(Vector2.ZERO, 33, 0, TAU, 20, Color(0.9, 0.97, 1.0, 0.7 * ring), 2.5)
	c.draw_set_transform(at, turn, to)
	var a := fade
	match kind:
		"pan":
			c.draw_line(Vector2(26, 0), Vector2(74, 0), Color(LINE, a), 15.0)
			c.draw_line(Vector2(28, 0), Vector2(72, 0), Color(Color("8a3b2c"), a), 9.0)
			c.draw_line(Vector2(30, -2), Vector2(69, -2), Color(Color("c9694a"), a), 2.5)
			c.draw_circle(Vector2(66, 0), 2.6, Color(LINE, a))
			c.draw_circle(Vector2.ZERO, 34, Color(LINE, a))
			c.draw_circle(Vector2.ZERO, 31, Color(IRON_LIT, a))
			c.draw_circle(Vector2.ZERO, 26, Color(IRON.darkened(0.25), a))
			c.draw_circle(Vector2(1.5, 1.5), 23.5, Color(IRON, a))
		"pot":
			for d: float in [-1.0, 1.0]:
				c.draw_arc(Vector2(33 * d, -8), 8, 0, TAU, 9, Color(LINE, a), 8.0)
				c.draw_arc(Vector2(33 * d, -8), 8, 0, TAU, 9, Color(STEEL_DARK, a), 3.5)
			var p := PackedVector2Array([Vector2(-32, -20), Vector2(32, -20), Vector2(30, 16), Vector2(22, 24), Vector2(-22, 24), Vector2(-30, 16)])
			ink(c, p, Color(STEEL_DARK, a))
			c.draw_colored_polygon(PackedVector2Array([Vector2(-30, -19), Vector2(14, -19), Vector2(12, 21), Vector2(-20, 22), Vector2(-28, 15)]), Color(STEEL, a))
			c.draw_line(Vector2(-20, -8), Vector2(-18, 14), Color(STEEL_LIT, a), 5.0)
			ink(c, oval(Vector2(0, -20), 33, 9, 16), Color(STEEL_LIT, a), 3.0)
			c.draw_colored_polygon(oval(Vector2(0, -19), 27, 6, 14), Color(Color("26304a"), a))
		_:
			c.draw_circle(Vector2.ZERO, 33, Color(LINE, a))
			c.draw_circle(Vector2.ZERO, 30, Color(STEEL_DARK, a))
			c.draw_circle(Vector2(-1, -1), 26, Color(STEEL, a))
			c.draw_arc(Vector2.ZERO, 19, 0, TAU, 18, Color(STEEL_DARK, a), 2.0)
			c.draw_circle(Vector2.ZERO, 11, Color(LINE, a))
			c.draw_circle(Vector2.ZERO, 8, Color(Color("8a3b2c"), a))
			c.draw_circle(Vector2(-2, -2), 3, Color(Color("e08a62"), a))
	c.draw_set_transform(at, 0.0, to)   # the light stays above left while the thing turns
	if kind != "pot":
		c.draw_arc(Vector2.ZERO, 21, PI * 1.02, PI * 1.45, 8, Color(STEEL_LIT, a), 5.0)
		c.draw_arc(Vector2.ZERO, 21, PI * 0.12, PI * 0.3, 5, Color(STEEL_LIT, 0.6 * a), 3.0)
	if white:
		c.draw_circle(Vector2.ZERO, 35, Color(1, 1, 1, 0.9))
	c.draw_set_transform(Vector2.ZERO)

## A star of light that runs over cold steel.
static func glint(c: CanvasItem, at: Vector2, r: float) -> void:
	if r < 1.0:
		return
	var p := PackedVector2Array()
	for i in 8:
		var a := TAU * i / 8.0
		p.append(at + Vector2(cos(a), sin(a)) * (r if i % 2 == 0 else r * 0.2))
	c.draw_colored_polygon(p, Color(1, 1, 1, 0.95))

## The giant pot. at = its middle, 224 wide and 140 high. It rings with its whole body: the sides go in and out.
static func giant(c: CanvasItem, at: Vector2, turn: float, scale: Vector2, ring: float, clock: float, white: bool, hits: int) -> void:
	c.draw_set_transform(at, turn, scale)
	var b := sin(clock * 1.9) * 9.0 * ring
	var up := cos(turn) >= -0.05
	for d: float in [-1.0, 1.0]:
		var ear := PackedVector2Array([Vector2(103 * d, -40), Vector2(130 * d, -44), Vector2(134 * d, -14), Vector2(105 * d, -10)])
		c.draw_polyline(ear, LINE, 19.0)
		c.draw_polyline(ear, STEEL_DARK if d * cos(turn) > 0 else STEEL, 11.0)
		c.draw_circle(Vector2(103 * d, -40), 6, LINE)
		c.draw_circle(Vector2(103 * d, -11), 6, LINE)
	var p := PackedVector2Array([Vector2(-108 - b, -62), Vector2(108 + b, -62), Vector2(109 - b, 0), Vector2(104 - b, 42), Vector2(84, 66), Vector2(40, 73), Vector2(-40, 73), Vector2(-84, 66), Vector2(-104 + b, 42), Vector2(-109 + b, 0)])
	ink(c, p, STEEL_DARK.lightened(0.05), 5.0)
	var m := 1.0 if cos(turn) >= 0.0 else -1.0    # the lit side is always on the left of the screen
	c.draw_colored_polygon(PackedVector2Array([Vector2(-104 * m, -58), Vector2(48 * m, -58), Vector2(40 * m, 30), Vector2(20 * m, 68), Vector2(-40 * m, 69), Vector2(-80 * m, 62), Vector2(-99 * m, 40), Vector2(-104 * m, 0)]), STEEL)
	c.draw_colored_polygon(PackedVector2Array([Vector2(-84 * m, -48), Vector2(-58 * m, -48), Vector2(-54 * m, 40), Vector2(-70 * m, 44), Vector2(-82 * m, 24)]), STEEL_LIT)
	c.draw_line(Vector2(-44 * m, -44), Vector2(-41 * m, 36), Color(STEEL_LIT, 0.8), 5.0)
	c.draw_polyline(PackedVector2Array([Vector2(-105, 34), Vector2(-60, 46), Vector2(0, 50), Vector2(60, 46), Vector2(105, 34)]), STEEL_DARK.darkened(0.25), 3.0)
	for i in 5:   # rivets
		c.draw_circle(Vector2(-80 + 40 * i, -38 + (4 if i % 4 else 0)), 4.0, STEEL_DARK.darkened(0.3))
	for i in hits:   # each blow leaves its dent
		var q := Vector2([66.0, -58.0, 6.0][i % 3], [2.0, 6.0, 14.0][i % 3])
		c.draw_colored_polygon(oval(q, 19, 14, 10), STEEL_DARK)
		c.draw_arc(q, 17, PI * 0.1, PI * 0.8, 8, STEEL_LIT, 3.0)
		c.draw_line(q + Vector2(-6, -5), q + Vector2(7, 4), LINE, 2.0)
	ink(c, oval(Vector2(0, -62), 113 + b, 21, 24), STEEL_LIT, 5.0)
	if up:
		c.draw_colored_polygon(oval(Vector2(0, -60), 100 + b, 15, 20), Color("26304a"))
		c.draw_colored_polygon(oval(Vector2(14, -55), 72, 8, 14), Color("3d4a6c"))
	if white:
		p[0] = Vector2(-112, -76)
		p[1] = Vector2(112, -76)
		c.draw_colored_polygon(p, Color(1, 1, 1, 0.88))
	c.draw_set_transform(Vector2.ZERO)
