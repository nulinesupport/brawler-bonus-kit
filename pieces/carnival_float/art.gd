extends RefCounted
## All the drawing of the float. Shapes are made once from constants (see _make), then only moved. Nothing here changes the state.
const Ink := preload("res://pieces/carnival_float/ink.gd")
const LINE := Color("1b1020")
const GOLD := Color("ffc531")
const GOLD_DARK := Color("c9791c")
const CREAM := Color("fff0cf")
const MAGENTA := Color("e0269a")
const PINK := Color("ff7cc4")
const INDIGO := Color("332a8f")
const WAVE := Color("5a78e0")
const RED := Color("e2302f")
const RED_DARK := Color("a81a3a")
const YELLOW := Color("ffcb2e")
const BLUE := Color("2166d8")
const BLUE_DARK := Color("183f9e")
const WOOD := Color("b9743c")
const WOOD_DARK := Color("6e3d2c")
const PAPER := Color("e9dfc8")
const WIRE := Color("8d8797")
const PARTY := [Color("ffd23e"), Color("ff4fa8"), Color("29c4e8"), Color("63d84a"), Color("ff6a2b"), Color("fff6df"), Color("a45cf0")]
const FX := 545.0
const FY := 424.0
const MY := 436.0
const DECK := 86.0
const DRUM := 56.0
const PAN := 30.0

var jolt := Vector2.ZERO
var g := {}          # shapes by name
var dice := PackedFloat32Array()

# ---------------------------------------------------------------- shapes, made once

func _dice(n: int) -> float:
	var v := (n * 374761393 + 668265263) & 0x7fffffff
	v = ((v ^ (v >> 13)) * 1274126177) & 0x7fffffff
	return float((v ^ (v >> 16)) % 10007) / 10006.0

func _put(name: String, p: PackedVector2Array, lit := 0.84, per := 4) -> void:
	var o := Ink.smooth(p, per) if per > 1 else p
	var low := o[0]
	var high := o[0]
	var mid := Vector2.ZERO
	for q in o:
		low = low.min(q)
		high = high.max(q)
		mid += q
	mid /= o.size()
	var to := mid - (high - low) * (1.0 - lit) * 0.4
	var inner := PackedVector2Array()
	for q in o:
		inner.append(to + (q - mid) * lit)
	var line := o.duplicate()
	line.append(o[0])
	line.append(o[1])
	g[name] = [o, inner, line]

func _flip(p: PackedVector2Array) -> PackedVector2Array:
	var out := PackedVector2Array()
	for q in p:
		out.append(Vector2(-q.x, q.y))
	return out

## A feather along +x from the origin: quill, soft edge with a few cuts, round tip.
func _feather(long: float, wide: float, cuts: int, droop := 0.0) -> PackedVector2Array:
	var top := PackedVector2Array()
	var low := PackedVector2Array()
	var n := 7 if cuts == 0 else cuts * 2
	for i in n + 1:
		var u := float(i) / n
		var w := wide * 0.5 * pow(sin(PI * clampf(0.08 + u * 0.8, 0.0, 1.0)), 0.7) * (0.35 + 0.65 * minf(u * 2.4, 1.0))
		if cuts > 0 and i % 2 == 1:
			w *= 0.8
		var x := long * u
		var y := droop * u * u
		top.append(Vector2(x + (5.0 if cuts > 0 and i % 2 == 0 else 0.0), y - w))
		low.append(Vector2(x + (5.0 if cuts > 0 and i % 2 == 0 else 0.0), y + w))
	top.append(Vector2(long * 1.05, droop * 1.08))
	low.reverse()
	top.append_array(low)
	return top

func _make() -> void:
	for i in 1200:
		dice.append(_dice(i))
	var p := PackedVector2Array()
	for i in 40:
		var a := TAU * i / 40.0
		p.append(Vector2(cos(a), sin(a)) * (33.0 if i % 4 < 2 else 30.0))
	_put("tire", p, 0.9, 1)
	p = PackedVector2Array()
	for i in 40:
		var a := TAU * i / 40.0
		p.append(Vector2(cos(a), sin(a)) * (17.0 + 5.0 * cos(a * 8.0)))
	_put("petals", p, 0.8, 1)
	# the skirt: a painted panel with a scalloped edge
	p = PackedVector2Array([Vector2(-50, -27), Vector2(50, -27), Vector2(51, 12)])
	for k in 4:
		for i in 5:
			var a := PI * (i + 0.5) / 5.0
			p.append(Vector2(38.0 - k * 25.4 + 12.7 * cos(a), 13.0 + 11.0 * sin(a)))
	p.append(Vector2(-51, 12))
	_put("panel", p, 0.9, 1)
	var edge := PackedVector2Array()
	for i in range(2, p.size()):
		edge.append(p[i] + Vector2(0, -4))
	g["panel_edge"] = edge
	var fringe := PackedVector2Array()
	for i in range(3, p.size() - 1):
		fringe.append(p[i])
		fringe.append(p[i] + Vector2(0, 8))
	g["fringe"] = fringe
	for row in 2:
		var w := PackedVector2Array()
		for i in 21:
			w.append(Vector2(-47.0 + i * 4.7, -13.0 + row * 17.0 + 6.0 * sin(i * TAU / 10.0)))
		g["wave%d" % row] = w
	_put("mask", PackedVector2Array([Vector2(-30, -13), Vector2(-14, -11), Vector2(0, -5), Vector2(14, -11), Vector2(30, -13), Vector2(26, 5), Vector2(12, 11), Vector2(0, 3), Vector2(-12, 11), Vector2(-26, 5)]), 0.82, 3)
	_put("star", _star(5, 16.0, 7.5), 0.7, 1)
	_put("gleam", _star(4, 30.0, 6.0), 0.6, 1)
	_put("lantern", PackedVector2Array([Vector2(-9, -17), Vector2(9, -17), Vector2(18, -6), Vector2(18, 6), Vector2(9, 16), Vector2(-9, 16), Vector2(-18, 6), Vector2(-18, -6)]), 0.8, 3)
	_put("plume", _feather(122.0, 38.0, 6, 16.0), 0.72, 1)
	_put("plume_tip", _feather(54.0, 30.0, 4, 10.0), 0.6, 1)
	_put("shell", PackedVector2Array([Vector2(-7, 18), Vector2(7, 18), Vector2(22, 0), Vector2(18, -14), Vector2(9, -13), Vector2(0, -20), Vector2(-9, -13), Vector2(-18, -14), Vector2(-22, 0)]), 0.8, 2)
	_put("drum", PackedVector2Array([Vector2(-20, -56), Vector2(20, -56), Vector2(23, -40), Vector2(19, -18), Vector2(14, 0), Vector2(-14, 0), Vector2(-19, -18), Vector2(-23, -40)]), 0.8, 2)
	# tambourine: side seen a little from above
	p = PackedVector2Array()
	for i in 11:
		var a := PI * i / 10.0
		p.append(Vector2(132.0 * cos(a), 2.0 + 11.0 * sin(a)))
	for i in 11:
		var a := PI * i / 10.0
		p.append(Vector2(-132.0 * cos(a), -PAN + 5.0 + 11.0 * sin(a)))
	_put("pan", _pan_side(), 0.94, 1)
	p = PackedVector2Array()
	for i in 24:
		var a := TAU * i / 24.0
		p.append(Vector2(132.0 * cos(a), -PAN + 11.0 * sin(a)))
	_put("skin", p, 0.92, 1)
	# deck
	_put("arch", PackedVector2Array([Vector2(-54, -27), Vector2(54, -27), Vector2(54, 18), Vector2(43, 18), Vector2(40, 2), Vector2(30, -10), Vector2(16, -17), Vector2(0, -19), Vector2(-16, -17), Vector2(-30, -10), Vector2(-40, 2), Vector2(-43, 18), Vector2(-54, 18)]), 1.0, 1)
	var scroll := PackedVector2Array()
	for i in 17:
		var u := i / 16.0
		var a := 1.75 - u * 6.6
		var r := 27.0 * (1.0 - 0.72 * u)
		scroll.append(Vector2(30.0 + cos(a) * r, -28.0 + sin(a) * r))
	scroll.insert(0, Vector2(-6, 0))
	g["scroll"] = scroll
	g["scroll_flip"] = _flip(scroll)
	# the bird
	_put("body", PackedVector2Array([Vector2(-26, -150), Vector2(-46, -118), Vector2(-59, -72), Vector2(-48, -24), Vector2(-20, -5), Vector2(20, -5), Vector2(48, -24), Vector2(59, -72), Vector2(46, -118), Vector2(26, -150)]), 0.84, 3)
	_put("belly", PackedVector2Array([Vector2(-20, -122), Vector2(-36, -74), Vector2(-28, -32), Vector2(0, -16), Vector2(28, -32), Vector2(36, -74), Vector2(20, -122)]), 0.9, 3)
	var marks := PackedVector2Array()
	for row in 4:
		for k in 4 - row % 2:
			var at := Vector2((k - 1.5 + 0.5 * (row % 2)) * 16.0, -102.0 + row * 20.0)
			for q in [Vector2(-6, -4), Vector2(-1, 2), Vector2(-1, 2), Vector2(6, -4)]:
				marks.append(at + q)
	g["marks"] = marks
	_put("ruff", PackedVector2Array([Vector2(-40, 2), Vector2(-34, -10), Vector2(-24, -5), Vector2(-14, -13), Vector2(-4, -7), Vector2(6, -13), Vector2(16, -6), Vector2(27, -12), Vector2(33, -4), Vector2(41, 1), Vector2(34, 11), Vector2(25, 7), Vector2(17, 15), Vector2(7, 10), Vector2(-3, 17), Vector2(-13, 10), Vector2(-23, 14), Vector2(-31, 7)]), 0.8, 2)
	_put("skull", PackedVector2Array([Vector2(-22, 8), Vector2(-34, -12), Vector2(-29, -38), Vector2(-6, -52), Vector2(20, -46), Vector2(33, -26), Vector2(28, -4), Vector2(18, 9)]), 0.84, 3)
	_put("cheek", PackedVector2Array([Vector2(2, -36), Vector2(16, -43), Vector2(29, -34), Vector2(32, -16), Vector2(24, 3), Vector2(11, 2), Vector2(2, -12)]), 0.86, 3)
	_put("upper", PackedVector2Array([Vector2(22, -40), Vector2(42, -42), Vector2(62, -30), Vector2(72, -8), Vector2(69, 16), Vector2(63, 22), Vector2(57, 6), Vector2(44, -5), Vector2(25, -8)]), 0.82, 3)
	_put("lower", PackedVector2Array([Vector2(0, -4), Vector2(18, 0), Vector2(27, 9), Vector2(20, 18), Vector2(6, 15), Vector2(-3, 8)]), 0.7, 2)
	_put("crown", PackedVector2Array([Vector2(-27, 0), Vector2(-34, -28), Vector2(-18, -14), Vector2(-14, -36), Vector2(0, -16), Vector2(14, -36), Vector2(18, -14), Vector2(34, -28), Vector2(27, 0), Vector2(0, 5)]), 0.84, 1)
	_put("quill", _feather(106.0, 26.0, 0, 6.0), 0.74, 2)
	_put("covert", _feather(66.0, 24.0, 0, 4.0), 0.74, 2)
	_put("shoulder", PackedVector2Array([Vector2(-16, -18), Vector2(8, -22), Vector2(34, -14), Vector2(44, 2), Vector2(32, 15), Vector2(8, 19), Vector2(-14, 14)]), 0.8, 3)
	_put("tail", _feather(118.0, 25.0, 0, 14.0), 0.74, 2)
	_put("scrap", PackedVector2Array([Vector2(-15, -9), Vector2(-4, -14), Vector2(6, -9), Vector2(16, -12), Vector2(13, 3), Vector2(17, 10), Vector2(3, 9), Vector2(-7, 14), Vector2(-14, 6)]), 0.8, 1)
	_put("piece", PackedVector2Array([Vector2(-22, -10), Vector2(-6, -19), Vector2(14, -15), Vector2(25, 0), Vector2(12, 4), Vector2(5, 14), Vector2(-6, 7), Vector2(-18, 10)]), 0.74, 1)
	# the living ones
	_put("bird", PackedVector2Array([Vector2(34, -4), Vector2(28, -13), Vector2(12, -13), Vector2(-14, -8), Vector2(-46, 2), Vector2(-88, 12), Vector2(-46, 10), Vector2(-10, 11), Vector2(16, 8), Vector2(29, 4)]), 0.8, 2)
	_put("bird_wing", PackedVector2Array([Vector2(16, 0), Vector2(12, -30), Vector2(-4, -66), Vector2(-24, -84), Vector2(-24, -62), Vector2(-34, -56), Vector2(-26, -40), Vector2(-32, -28), Vector2(-20, -16), Vector2(-16, 0)]), 0.8, 2)

func _pan_side() -> PackedVector2Array:
	var p := PackedVector2Array()
	for i in 13:
		var a := PI * i / 12.0
		p.append(Vector2(132.0 * cos(a), 11.0 * sin(a) - 2.0))
	for i in 7:
		var a := PI * i / 6.0
		p.append(Vector2(-132.0 * cos(a), -PAN - 11.0 * sin(a)))
	return p

func _star(points: int, far: float, near: float) -> PackedVector2Array:
	var p := PackedVector2Array()
	for i in points * 2:
		var a := -PI * 0.5 + PI * i / points
		p.append(Vector2(cos(a), sin(a)) * (far if i % 2 == 0 else near))
	return p

# ---------------------------------------------------------------- brushes

## A shape in two tones with an ink outline. flash 0..1 turns it white.
func ink(c: CanvasItem, name: String, col: Color, line := 3.0, flash := 0.0, dark := 0.26) -> void:
	var one: Array = g[name]
	if flash > 0.0:
		col = col.lerp(Color.WHITE, flash)
	c.draw_colored_polygon(one[0], col.darkened(dark * (1.0 - flash)))
	c.draw_colored_polygon(one[1], col)
	if line > 0.0:
		c.draw_polyline(one[2], LINE, line, true)

func at(c: CanvasItem, t: Transform2D) -> void:
	c.draw_set_transform_matrix(t)

func rope(c: CanvasItem, p: PackedVector2Array, col: Color, wide: float) -> void:
	c.draw_polyline(p, LINE, wide + 4.0, true)
	c.draw_polyline(p, col, wide, true)

func bulb(c: CanvasItem, q: Vector2, r: float, lit: float, col: Color) -> void:
	if lit > 0.25:
		c.draw_circle(q, r * 2.1, Color(col, 0.32 * lit))
	c.draw_circle(q, r + 1.6, LINE)
	c.draw_circle(q, r, col.darkened(0.35).lerp(Color("fffbe2"), lit))

## Paper streamers in the air: closed formula of the age. Returns [ends of the pieces, colours]. every > 1 keeps only some.
func confetti(b: Dictionary, age: float, every := 1) -> Array:
	if g.is_empty():
		_make()
	var pts := PackedVector2Array()
	var cols := PackedColorArray()
	var slow := (1.0 - exp(-0.075 * age)) / 0.075
	var power: float = b.power
	var many: int = b.many
	for i in range(0, many, every):
		var n: int = (int(b.n) + i * 3) % 1190
		var r1 := dice[n]
		var r2 := dice[n + 1]
		var r3 := dice[n + 2]
		var fall := 1.1 + 0.9 * r3
		var z: float = b.z + (power * (0.35 + 1.05 * r2) + fall) * slow - fall * age
		var land := clampf(z / 30.0, 0.0, 1.0)
		z = maxf(z, 0.0)
		var x: float = b.x + ((r1 - 0.5) * power * 1.7 + float(b.dir) * power * 0.28) * slow + sin(age * 0.11 + r2 * 40.0) * 9.0 * land
		var turn := age * (0.12 + 0.2 * r1) * land + r3 * 9.0
		var half := Vector2(cos(turn), sin(turn * 0.8) * (0.3 + 0.7 * land)) * (3.4 + 2.4 * r2)
		var q := Vector2(x, float(b.y) + (r3 - 0.5) * 46.0 - z)
		pts.append(q - half)
		pts.append(q + half)
		cols.append(PARTY[(i + n) % 7].darkened(0.22 * (0.5 + 0.5 * sin(turn))))
	return [pts, cols]

# ---------------------------------------------------------------- the whole picture

func scene(c: CanvasItem, w) -> void:
	if g.is_empty():
		_make()
	var s: Dictionary = w.s
	var shine: float = w.shine()
	_street(c, w, shine)
	if s.act < 3:
		_float(c, w, shine)
	else:
		_wreck(c, w)
	for p in s.loose:
		if p.y < 430.0:
			_loose(c, w, p)
	if s.act >= 3:
		_big_bird(c, w, shine)
	for p in s.loose:
		if p.y >= 430.0 and p.kind != "crown":
			_loose(c, w, p)
	at(c, Transform2D.IDENTITY)
	for f in s.fx:
		if f.kind == "dust":
			Ink.dust(c, Vector2(f.x, f.y), f.t, f.size, Color("c79ab0"), f.n, 6)
		elif f.kind == "ring":
			Ink.ring(c, Vector2(f.x, f.y), f.t, 30.0, 40.0, f.size, Color("ffe9b0"))
	var order: Array = s.heroes.duplicate()
	order.sort_custom(func(a, b): return a.y < b.y)
	for h in order:
		w.paint_hero(c, h)
	for p in s.loose:
		if p.kind == "crown":
			_loose(c, w, p)
	if s.act == 5:
		_flock(c, w)
	at(c, Transform2D.IDENTITY)
	_air(c, w)
	_clock(c, w, shine)

func _street(c: CanvasItem, w, _shine: float) -> void:
	var s: Dictionary = w.s
	# the hole that caught the wheel
	var hole := PackedVector2Array()
	for i in 14:
		var a := TAU * i / 14.0
		hole.append(Vector2(360.0 + cos(a) * (46.0 + 9.0 * dice[i]), 427.0 + sin(a) * (10.0 + 3.0 * dice[i + 20])))
	c.draw_colored_polygon(hole, Color("3a2036"))
	hole.append(hole[0])
	c.draw_polyline(hole, LINE, 2.5, true)
	c.draw_multiline(PackedVector2Array([Vector2(405, 430), Vector2(428, 436), Vector2(428, 436), Vector2(441, 433), Vector2(318, 432), Vector2(300, 438), Vector2(372, 438), Vector2(384, 447)]), Color(LINE, 0.7), 2.0)
	if s.floor.size() > 1:
		c.draw_multiline_colors(s.floor, s.floor_col, 4.0)
	# the drummers of the street: a ring leaves the skins on every beat
	if s.act in [1, 2, 3, 4] and s.beat_n >= 0:
		var u: float = s.beat_t / 22.0
		if u < 1.0 and not (s.act == 4 and s.since < 66):
			var one: int = s.beat_n % 2
			var q := Vector2(181, 317) if one == 0 else Vector2(293, 317)
			c.draw_set_transform(q, 0.0, Vector2(1.0, 0.34))
			c.draw_arc(Vector2.ZERO, 15.0 + 44.0 * (1.0 - pow(1.0 - u, 3.0)), 0.0, TAU, 28, Color(1.0, 0.93, 0.6, 0.9 * (1.0 - u)), 5.0 * (1.0 - u) + 1.0)
			at(c, Transform2D.IDENTITY)
			_note(c, q + Vector2(-14.0 + 30.0 * u, -26.0 - 34.0 * u), 1.0 - u, s.beat_n)

func _note(c: CanvasItem, q: Vector2, k: float, n: int) -> void:
	var col := Color(PARTY[n % 4], k)
	c.draw_line(q + Vector2(5, 0), q + Vector2(5, -20), Color(LINE, k), 5.0)
	c.draw_circle(q, 7.0, Color(LINE, k))
	c.draw_line(q + Vector2(5, 0), q + Vector2(5, -19), col, 2.0)
	c.draw_line(q + Vector2(5, -19), q + Vector2(14, -14), Color(LINE, k), 5.0)
	c.draw_line(q + Vector2(5, -19), q + Vector2(13, -14.5), col, 2.0)
	c.draw_circle(q, 4.6, col)

## What is left of the samba: little tambourines that go dark one by one; the one that is playing beats.
func _clock(c: CanvasItem, w, shine: float) -> void:
	var s: Dictionary = w.s
	if s.act == 0 or s.act >= 5:
		return
	var left := (1620.0 - s.t) / 1540.0 * 12.0
	for i in 12:
		var on := i < left
		var now := on and i + 1 >= left
		var q := Vector2(326.0 + i * 28.0, 519.0)
		var r := 9.0 + (4.0 * shine if now else 0.0)
		if now and left < 2.0:
			q += Vector2(sin(s.t * 1.7) * 1.5, 0)
		c.draw_circle(q, r + 2.0, LINE)
		c.draw_circle(q, r, Color("e8862e") if on else Color("5b3a52"))
		if on:
			c.draw_circle(q, r - 3.0, CREAM.lerp(Color.WHITE, shine))
			for a in [0.5, 2.1, 3.7, 5.3]:
				c.draw_circle(q + Vector2(cos(a), sin(a)) * (r - 0.5), 1.8, GOLD)

func _air(c: CanvasItem, w) -> void:
	var s: Dictionary = w.s
	for b in s.bits:
		var made := confetti(b, b.t)
		if made[0].size() > 1:
			c.draw_multiline(made[0], Color(LINE, 0.8), 7.0)
			c.draw_multiline_colors(made[0], made[1], 4.6)
	for f in s.fx:
		var q := Vector2(f.x, f.y)
		var t: float = f.t
		match f.kind:
			"burst":
				w.burst(c, q, t, f.size, Color("fff3c0"), f.n)
			"star":
				w.burst(c, q, t, f.size, GOLD, f.n)
				if t < 14.0:
					var k := Ink.ease_by(t / 5.0 if t < 5.0 else 1.0, "over") * (1.0 - Ink.ease_by(clampf((t - 5.0) / 9.0, 0.0, 1.0), "in"))
					if k > 0.05:
						at(c, Transform2D(0.3 + t * 0.03, Vector2.ONE * k * (f.size / 34.0), 0.0, q))
						ink(c, "gleam", Color("fff7c8"), 3.0)
						at(c, Transform2D.IDENTITY)
			"scraps":
				_scraps(c, f)
	for f in s.fx:
		if f.kind == "points":
			var t: float = f.t
			var up := Ink.ease_by(minf(t / 14.0, 1.0), "out")
			var fade := 1.0 - clampf((t - 34.0) / 11.0, 0.0, 1.0)
			var big := 30 if f.n == 1 else 22
			var q := Vector2(clampf(f.x, 50.0, 910.0), maxf(f.y - 24.0 - 38.0 * up, 70.0))
			w.text(c, str(int(f.size)), q, big, Color(GOLD if f.n == 1 else Color.WHITE, fade))
			if f.n == 1:
				w.text(c, "x2", q + Vector2(0, 24), 19, Color(PINK, fade))

## Bits of paint, glass and paper that every blow knocks off.
func _scraps(c: CanvasItem, f: Dictionary) -> void:
	var t: float = f.t
	if t > 26.0:
		return
	var tone: Color = {"wheel": Color("5d5470"), "lantern": YELLOW, "drum": WOOD, "panel": INDIGO.lightened(0.2), "fan": PINK, "crown": GOLD, "beak": CREAM}.get(f.tone, RED)
	var pts := PackedVector2Array()
	for i in 6:
		var n: int = int(f.n) + i * 3
		var v := Vector2(f.size * (-1.5 + 5.5 * dice[n]) , -1.5 - 5.0 * dice[n + 1])
		var q := Vector2(f.x, f.y) + v * t + Vector2(0, 0.26 * t * t)
		var a := t * 0.5 + i
		var half := Vector2(cos(a), sin(a)) * (5.0 - t * 0.14)
		pts.append(q - half)
		pts.append(q + half)
	c.draw_multiline(pts, LINE, 7.5)
	c.draw_multiline(pts, tone, 4.0)

# ---------------------------------------------------------------- the float

func _shake(k: Dictionary) -> Vector2:
	return Vector2(k.push, 0) + (jolt if k.hit > 2 else Vector2.ZERO)

func _flash(k: Dictionary) -> float:
	return 0.85 if k.hit > 3 else 0.0

func _find(s: Dictionary, kind: String, slot: int) -> Dictionary:
	for k in s.parts:
		if k.kind == kind and k.slot == slot:
			return k
	return {}

func _float(c: CanvasItem, w, shine: float) -> void:
	var s: Dictionary = w.s
	var shove := jolt * 0.5
	var bob: float = -3.0 * shine if s.act > 0 else 0.0
	w.shadow(c, Vector2(s.x, FY + 5.0), 590.0)
	if s.act == 0 or s.t < 260:
		for i in 7:   # the tired engine
			var age: float = fposmod(s.t * 0.8 + i * 9.0, 63.0)
			var born: float = s.t - age / 0.8
			if born > 30.0 and born < 190.0:
				var q := Vector2(s.x + 292.0 + age * 0.7 + 7.0 * sin(age * 0.2 + i), FY - 38.0 - age * 1.7)
				c.draw_circle(q, 5.0 + age * 0.3, Color(0.3, 0.24, 0.36, 0.55 * (1.0 - age / 63.0)))
	var pan: Transform2D = w.pan_at()
	pan.origin += shove + Vector2(0, bob)
	# masts with plumes, garland, lantern
	for i in 2:
		var side := -1.0 if i == 0 else 1.0
		var foot := Vector2(s.x + side * 236.0, FY - DECK - w.deck_z(side * 236.0)) + shove
		var lean: float = w.deck_angle(side * 236.0) + s.sway * 0.12
		var top := foot + Vector2(sin(lean), -cos(lean)) * 104.0 + Vector2(0, bob)
		var k := _find(s, "fan", i)
		var edge: Vector2 = pan * Vector2(side * 122.0, -18.0)
		if not k.is_empty():
			var q := top + _shake(k)
			_garland(c, q, edge, side, _find(s, "lantern", i), s, shine)
			rope(c, PackedVector2Array([foot, q]), GOLD_DARK, 7.0)
			_fan(c, q, lean + side * 0.16, s, shine, _flash(k), k, side)
		else:
			var stub := foot + (top - foot) * 0.3
			rope(c, PackedVector2Array([foot, stub, stub + Vector2(side * 7.0, -9.0)]), WOOD, 5.0)
			var hang := PackedVector2Array()
			for j in 6:
				hang.append(edge + Vector2(side * 10.0 * sin(j * 0.6) + s.sway * j * 9.0, j * 13.0))
			_fringe(c, hang)
	# the tambourine and what stands on it
	for i in 3:
		var k := _find(s, "drum", i)
		var x := (i - 1) * 84.0
		var foot := Vector2(s.x + x, FY - DECK - w.deck_z(x)) + shove
		if not k.is_empty():
			var a: float = w.deck_angle(x)
			at(c, Transform2D(a + k.push * 0.012, Vector2(1.0, 1.0 + 0.02 * shine), 0.0, foot + _shake(k) * 0.5))
			_drum(c, i, 1.0 - float(k.hp) / k.max, shine, _flash(k))
		else:
			at(c, Transform2D(0.0, foot))
			_stump(c, i)
	at(c, pan)
	_pan(c, s.sway, shine)
	var bird: Transform2D = w.bird_at()
	bird.origin += shove + Vector2(0, bob * 1.4)
	_macaw(c, w, bird, shine)
	# the deck, five planks long, each with its panel
	for i in 5:
		var x := (i - 2) * 104.0
		var here := Transform2D(w.deck_angle(x), Vector2(s.x + x, FY - 57.0 - w.deck_z(x)) + shove)
		at(c, here)
		if i == 0 or i == 4:
			_end(c, i == 0)
		else:
			_frame(c, i)
			var k := _find(s, "panel", i - 1)
			if not k.is_empty():
				at(c, here * Transform2D(k.push * 0.02, _shake(k)))
				_panel(c, i - 1, 1.0 - float(k.hp) / k.max, shine, _flash(k), s.sway)
	for i in 5:
		var x := (i - 2) * 104.0
		at(c, Transform2D(w.deck_angle(x), Vector2(s.x + x, FY - DECK - w.deck_z(x)) + shove))
		c.draw_rect(Rect2(-54, -4, 108, 14), LINE)
		c.draw_rect(Rect2(-54, -1.5, 108, 9), GOLD)
		c.draw_rect(Rect2(-54, 4.0, 108, 3.5), GOLD_DARK)
		for j in 4:
			var lit := shine if (i * 4 + j) % 2 == 0 else 0.55 * (1.0 - shine)
			bulb(c, Vector2(-39.0 + j * 26.0, 3.0), 4.6, lit, Color("ff9f4a") if j % 2 == 0 else Color("ff5fb0"))
	for i in 2:
		var side := -1.0 if i == 0 else 1.0
		var foot := Vector2(s.x + side * 257.0, FY - DECK - w.deck_z(side * 257.0)) + shove
		at(c, Transform2D(w.deck_angle(side * 250.0), foot))
		var line: PackedVector2Array = g["scroll_flip" if i == 0 else "scroll"]
		c.draw_polyline(line, LINE, 16.0, true)
		c.draw_polyline(line, GOLD, 10.0, true)
		c.draw_polyline(line, Color("ffe58a"), 3.0, true)
		bulb(c, Vector2(side * 30.0, -28.0), 7.0, shine, Color("ff5fb0"))
		var k := _find(s, "wheel", i)
		var hub := Vector2(s.x + side * 185.0, FY - 33.0 + (8.0 if i == 0 and s.act > 0 else 0.0)) + shove
		if not k.is_empty():
			var slip := 0.0
			if s.act == 1 and i == 0:     # it turns in the hole and does not get out
				slip = -0.5 * shine
				hub += Vector2(sin(s.t * 1.9), 0)
			at(c, Transform2D(s.spin + slip, Vector2.ONE, 0.0, hub + _shake(k)))
			_wheel(c, shine, _flash(k), 1.0 - float(k.hp) / k.max)
		elif s.ends[i].z > -28.0:
			at(c, Transform2D(0.0, hub))
			rope(c, PackedVector2Array([Vector2(-9, 0), Vector2(9, 0)]), Color("5d5470"), 9.0)
	at(c, Transform2D.IDENTITY)

func _fringe(c: CanvasItem, p: PackedVector2Array) -> void:
	var hair := PackedVector2Array()
	for j in p.size() - 1:
		for u in [0.0, 0.33, 0.67]:
			var q := p[j].lerp(p[j + 1], u)
			hair.append(q)
			hair.append(q + Vector2(0, 11))
	c.draw_multiline(hair, LINE, 5.0)
	c.draw_multiline(hair, MAGENTA, 2.6)
	rope(c, p, PINK, 2.4)

func _garland(c: CanvasItem, a: Vector2, b: Vector2, side: float, k: Dictionary, s: Dictionary, shine: float) -> void:
	var p := PackedVector2Array()
	var deep := 20.0 if not k.is_empty() else 7.0
	for j in 9:
		var u := j / 8.0
		p.append(a.lerp(b, u) + Vector2(s.sway * 16.0 * sin(u * PI), deep * 4.0 * u * (1.0 - u)))
	_fringe(c, p)
	if k.is_empty():
		return
	var hook := p[4]
	var swing: float = s.sway * 1.3 + k.push * 0.05
	at(c, Transform2D(-swing, hook) * Transform2D(0.0, Vector2(side * 0.0, 25.0)))
	_lantern(c, shine, _flash(k), 1.0 - float(k.hp) / k.max, s.sway)
	at(c, Transform2D.IDENTITY)

func _lantern(c: CanvasItem, shine: float, flash: float, worn: float, sway := 0.0) -> void:
	if shine > 0.1:
		c.draw_circle(Vector2.ZERO, 34.0, Color(1.0, 0.85, 0.35, 0.26 * shine))
	c.draw_multiline(PackedVector2Array([Vector2(0, 18), Vector2(-3.0 - sway * 9.0, 32), Vector2(0, 18), Vector2(3.0 - sway * 9.0, 32), Vector2(0, -26), Vector2(0, -18)]), LINE, 6.0)
	c.draw_multiline(PackedVector2Array([Vector2(0, 18), Vector2(-3.0 - sway * 9.0, 31), Vector2(0, 18), Vector2(3.0 - sway * 9.0, 31)]), MAGENTA, 3.0)
	ink(c, "lantern", Color("ff9a26").lerp(Color("fff3b0"), shine), 3.0, flash)
	c.draw_polyline(PackedVector2Array([Vector2(-5, -16), Vector2(-9, -5), Vector2(-9, 5), Vector2(-5, 15)]), Color("c9501c"), 2.0)
	c.draw_polyline(PackedVector2Array([Vector2(5, -16), Vector2(9, -5), Vector2(9, 5), Vector2(5, 15)]), Color("c9501c"), 2.0)
	for y in [-18.0, 17.0]:
		c.draw_rect(Rect2(-10, y - 4.0, 20, 8), LINE)
		c.draw_rect(Rect2(-8, y - 2.0, 16, 4), GOLD)
	if worn > 0.0:
		c.draw_polyline(PackedVector2Array([Vector2(-12, -6), Vector2(-3, -1), Vector2(-6, 6), Vector2(4, 11)]), LINE, 3.0)
	if worn > 0.5:
		c.draw_polyline(PackedVector2Array([Vector2(13, -9), Vector2(5, -3), Vector2(9, 5)]), LINE, 3.0)

func _plume(c: CanvasItem, base: Transform2D, i: int, shine: float, flash: float) -> void:
	at(c, base)
	ink(c, "plume", (MAGENTA if i % 2 == 0 else Color("ff5a3c")).lightened(0.16 * shine), 3.0, flash)
	at(c, base * Transform2D(0.12, Vector2(72, 5)))
	ink(c, "plume_tip", (PINK if i % 2 == 0 else YELLOW).lightened(0.3 * shine), 0.0, flash, 0.1)
	at(c, base)
	c.draw_polyline(PackedVector2Array([Vector2(0, 0), Vector2(60, 4), Vector2(112, 14)]), CREAM, 2.4, true)

func _fan(c: CanvasItem, q: Vector2, lean: float, s: Dictionary, shine: float, flash: float, k: Dictionary, side: float) -> void:
	for n in [0, 4, 1, 3, 2]:
		var out := (n - 2) * 0.42
		var late: float = -s.sway * (0.5 + 0.12 * absf(n - 2.0)) - k.push * 0.02
		var a := -PI * 0.5 + lean + out + late + 0.02 * sin(s.t * 0.06 + n)
		var flip := 1.0 if n > 2 or n == 2 and side > 0.0 else -1.0
		_plume(c, Transform2D(a, Vector2(1.0 - 0.05 * absf(n - 2.0), flip), 0.0, q), n, shine, flash)
	at(c, Transform2D(lean, Vector2.ONE * (1.0 + 0.12 * shine), 0.0, q))
	ink(c, "shell", GOLD.lightened(0.3 * shine), 3.0, flash)
	for x in [-9.0, 0.0, 9.0]:
		c.draw_line(Vector2(x * 0.4, 13), Vector2(x * 1.5, -9), GOLD_DARK, 2.0)
	bulb(c, Vector2(0, 6), 6.0, shine, Color("29c4e8"))
	if k.hp < k.max:
		c.draw_polyline(PackedVector2Array([Vector2(-14, -4), Vector2(-5, 1), Vector2(-8, 8), Vector2(2, 15)]), LINE, 3.0)
	at(c, Transform2D.IDENTITY)

const SKINS := [Color("21a88f"), Color("e8662c"), Color("2f7fd6")]

func _drum(c: CanvasItem, i: int, worn: float, shine: float, flash: float) -> void:
	var col: Color = SKINS[i]
	ink(c, "drum", col.lightened(0.14 * shine), 3.0, flash)
	c.draw_polyline(PackedVector2Array([Vector2(-19, -47), Vector2(-14, -20), Vector2(-7, -47), Vector2(0, -20), Vector2(7, -47), Vector2(14, -20), Vector2(19, -47)]), LINE, 5.0)
	c.draw_polyline(PackedVector2Array([Vector2(-19, -47), Vector2(-14, -20), Vector2(-7, -47), Vector2(0, -20), Vector2(7, -47), Vector2(14, -20), Vector2(19, -47)]), CREAM, 2.4)
	for one in [[-50.0, 21.0], [-17.0, 19.0], [-3.0, 15.0]]:
		c.draw_line(Vector2(-one[1], one[0]), Vector2(one[1], one[0]), LINE, 9.0)
		c.draw_line(Vector2(-one[1], one[0]), Vector2(one[1], one[0]), GOLD.lightened(0.4 * shine), 4.6)
	if worn > 0.0:
		c.draw_polyline(PackedVector2Array([Vector2(-6, -44), Vector2(2, -36), Vector2(-4, -28), Vector2(5, -19)]), LINE, 3.6)
	if worn > 0.45:
		c.draw_polyline(PackedVector2Array([Vector2(16, -42), Vector2(9, -33), Vector2(14, -24), Vector2(8, -12)]), LINE, 3.6)
		c.draw_polyline(PackedVector2Array([Vector2(-18, -36), Vector2(-11, -27), Vector2(-15, -12)]), LINE, 3.0)

func _stump(c: CanvasItem, i: int) -> void:
	var p := PackedVector2Array([Vector2(-15, 0), Vector2(-17, -11), Vector2(-11, -6), Vector2(-6, -14), Vector2(0, -5), Vector2(6, -12), Vector2(11, -5), Vector2(16, -10), Vector2(15, 0)])
	c.draw_colored_polygon(p, SKINS[i].darkened(0.2))
	c.draw_polyline(p, LINE, 3.0)

func _pan(c: CanvasItem, sway: float, shine: float) -> void:
	ink(c, "pan", Color("e07a2c"), 3.0)
	c.draw_polyline(g["pan"][0].slice(0, 13), GOLD_DARK, 3.0)
	for i in 5:   # brass jingles in their windows
		var x := (i - 2) * 49.0
		var y := -13.0 + 9.0 * sqrt(1.0 - pow(x / 134.0, 2.0))
		c.draw_rect(Rect2(x - 15.0, y - 6.0, 30, 12), LINE)
		var ring := sin(sway * 30.0 + i) * minf(absf(sway) * 26.0, 3.0) + 1.5 * shine
		for j in 2:
			var q := Vector2(x - 6.0 + 12.0 * j, y + (ring if j == 0 else -ring))
			c.draw_circle(q, 7.5, LINE)
			c.draw_circle(q, 5.5, GOLD.lightened(0.5 * shine))
			c.draw_circle(q, 2.0, GOLD_DARK)
	ink(c, "skin", Color("f4e2c0"), 3.0, 0.0, 0.14)

func _wheel(c: CanvasItem, shine: float, flash: float, worn: float) -> void:
	ink(c, "tire", Color("4a4460").lerp(Color("8b80b8"), shine * 0.6), 3.0, flash)
	c.draw_circle(Vector2.ZERO, 24.5, LINE)
	c.draw_circle(Vector2.ZERO, 22.5, Color("29b7a4").lightened(0.2 * shine))
	ink(c, "petals", Color("ff5fae").lerp(Color("ffd6ee"), shine * 0.7), 2.0, flash)
	c.draw_circle(Vector2.ZERO, 9.0, LINE)
	c.draw_circle(Vector2.ZERO, 7.0, GOLD.lightened(0.4 * shine))
	c.draw_circle(Vector2(-2, -2), 2.6, Color("fff0b0"))
	if worn > 0.0:
		c.draw_polyline(PackedVector2Array([Vector2(-28, -8), Vector2(-17, -10), Vector2(-14, -2), Vector2(-5, -8)]), LINE, 3.4)
	if worn > 0.5:
		c.draw_polyline(PackedVector2Array([Vector2(26, 12), Vector2(17, 8), Vector2(13, 15), Vector2(4, 9)]), LINE, 3.4)
		c.draw_polyline(PackedVector2Array([Vector2(8, -28), Vector2(9, -17), Vector2(2, -12)]), LINE, 3.0)

func _panel(c: CanvasItem, i: int, worn: float, shine: float, flash: float, sway: float) -> void:
	var hair: PackedVector2Array = g["fringe"]
	c.draw_multiline(hair, LINE, 6.0)
	c.draw_multiline(hair, MAGENTA if i != 1 else Color("29b7d8"), 3.2)
	ink(c, "panel", INDIGO.lightened(0.12 * shine), 3.0, flash)
	if flash <= 0.0:
		c.draw_polyline(g["wave0"], WAVE.lightened(0.2 * shine), 7.0)
		c.draw_polyline(g["wave1"], WAVE.lightened(0.2 * shine), 7.0)
	c.draw_polyline(g["panel_edge"], GOLD, 3.0)
	if i == 1:
		ink(c, "mask", GOLD.lightened(0.35 * shine), 3.0, flash)
		for x in [-14.0, 14.0]:
			c.draw_colored_polygon(PackedVector2Array([Vector2(x - 7, -1), Vector2(x, -5), Vector2(x + 7, -2), Vector2(x, 3)]), LINE)
	else:
		ink(c, "star", GOLD.lightened(0.35 * shine), 3.0, flash)
		c.draw_circle(Vector2.ZERO, 4.0, RED)
	if worn > 0.0:
		c.draw_polyline(PackedVector2Array([Vector2(-44, -14), Vector2(-30, -6), Vector2(-34, 4), Vector2(-20, 14)]), LINE, 3.6)
		c.draw_line(Vector2(30, -20), Vector2(40 + sway * 6.0, 2), LINE, 3.0)

## The frame under the paint: the old wooden cart.
func _frame(c: CanvasItem, i: int) -> void:
	c.draw_rect(Rect2(-53, -26, 106, 42), Color("35203a"))
	var x := PackedVector2Array([Vector2(-46, -22), Vector2(46, 12), Vector2(46, -22), Vector2(-46, 12)])
	c.draw_multiline(x, LINE, 13.0)
	c.draw_multiline(x, WOOD_DARK, 7.5)
	for y in [-22.0, 13.0]:
		c.draw_rect(Rect2(-54, y - 6.0, 108, 12), LINE)
		c.draw_rect(Rect2(-54, y - 3.5, 108, 7), WOOD)
	c.draw_line(Vector2(-40.0 + i * 6.0, -23), Vector2(-6.0 + i * 9.0, -22), WOOD_DARK, 1.6)
	c.draw_rect(Rect2(-6, -26, 12, 44), LINE)
	c.draw_rect(Rect2(-3.5, -24, 7, 40), WOOD.lightened(0.12))
	for q in [Vector2(0, -21), Vector2(0, 12)]:
		c.draw_circle(q, 2.4, LINE)

func _end(c: CanvasItem, left: bool) -> void:
	ink(c, "arch", Color("6a2a9a"), 3.0)
	var way := -1.0 if left else 1.0
	c.draw_polyline(PackedVector2Array([Vector2(-37, 14), Vector2(-34, 0), Vector2(-24, -11), Vector2(0, -16), Vector2(24, -11), Vector2(34, 0), Vector2(37, 14)]), GOLD, 3.0)
	c.draw_line(Vector2(way * 48.0, -22), Vector2(way * 48.0, 14), Color("9a55d0"), 3.0)

func _wreck(c: CanvasItem, w) -> void:
	var s: Dictionary = w.s
	var t: float = s.wreck
	var u := Ink.ease_by(clampf(t / 34.0, 0.0, 1.0), "out")
	for i in 2:
		var side := -1.0 if i == 0 else 1.0
		var hop := absf(sin(clampf(t / 34.0, 0.0, 1.0) * PI * 1.5)) * 26.0 * (1.0 - u)
		var mid := Vector2(s.x + side * (130.0 + 100.0 * u), FY - 26.0 - hop) + jolt * 0.3
		w.shadow(c, Vector2(mid.x, FY - 6.0), 250.0, hop)
		at(c, Transform2D(side * (0.3 - 0.24 * u), mid))
		for j in 3:
			at(c, Transform2D(side * (0.3 - 0.24 * u), mid) * Transform2D(0.0, Vector2((j - 1) * 78.0, 0)))
			if j * side < 3.0 and not (j == (2 if i == 0 else 0)):
				_frame(c, j)
			else:    # the broken end
				var p := PackedVector2Array([Vector2(-side * -40.0, -24), Vector2(-side * 14.0, -27), Vector2(-side * 30.0, -14), Vector2(-side * 10.0, -9), Vector2(-side * 24.0, 4), Vector2(-side * 5.0, 14), Vector2(-side * -40.0, 16)])
				c.draw_colored_polygon(p, WOOD_DARK)
				c.draw_polyline(p, LINE, 3.0)
		at(c, Transform2D(side * (0.3 - 0.24 * u), mid))
		c.draw_rect(Rect2(-96, -32, 190, 11), LINE)
		c.draw_rect(Rect2(-94, -30, 186, 6), GOLD_DARK)
	at(c, Transform2D.IDENTITY)

# ---------------------------------------------------------------- the paper king

func _gone(s: Dictionary, kind: String, slot := 0) -> bool:
	return [kind, slot] in s.lost

func _big_bird(c: CanvasItem, w, shine: float) -> void:
	var s: Dictionary = w.s
	var b: Dictionary = s.bird
	if b.gone:
		_cage(c, w)
		return
	w.shadow(c, Vector2(s.x, MY + 2.0), 150.0, b.z)
	var t: Transform2D = w.bird_at()
	if b.hit > 2:
		t.origin += jolt
	if s.act == 4:
		var k := clampf(s.since / 66.0, 0.0, 1.0)
		t.origin.x += sin(s.t * 2.2) * 2.6 * k
		t = t.scaled_local(Vector2(1.0 + 0.1 * k + 0.05 * shine, 1.0 + 0.05 * k - 0.03 * shine))
	if s.act == 5:
		t.origin += Vector2(sin(s.t * 2.9), cos(s.t * 2.3)) * 3.0
		t = t.scaled_local(Vector2(1.18, 1.1))
	_macaw(c, w, t, shine)

## Angle of a wing, 0 = straight out, positive = down. The wing of a slap goes up for a beat, then comes down fast.
func _lift(s: Dictionary, side: int) -> float:
	var b: Dictionary = s.bird
	var a: float = 0.10 * sin(s.t * 0.09 + side) - b.va * side * 3.0
	a -= b.flap * (0.45 + 0.65 * sin(s.t * 0.55 + side * 0.4))
	if b.slap == side:
		var keys := [[0, {"a": 0.0}], [9, {"a": 0.25}, "io"], [24, {"a": -0.95}, "over"], [31, {"a": -1.1}, "io"], [35, {"a": 0.75}, "in"], [39, {"a": 0.62}, "out"], [48, {"a": 0.0}, "io"]]
		a += Ink.pose(keys, b.slap_t).a
	if s.act == 4:
		a -= 0.5
	return a

func _wing(c: CanvasItem, body: Transform2D, s: Dictionary, side: int, shine: float) -> void:
	var b: Dictionary = s.bird
	var k := _find(s, "wing", 0 if side < 0 else 1)
	var flash := _flash(k) if not k.is_empty() else 0.0
	var root := body * Transform2D(0.0, Vector2(side, 1.0), 0.0, Vector2(side * 42.0, -112.0))
	if not k.is_empty():
		root.origin += Vector2(k.push * 0.6, 0)
	var wide: float = b.wide
	wide = maxf(wide, b.flap * 0.8)
	var lift := _lift(s, side)
	for i in 5:
		var a := lerpf(1.36 + 0.09 * i, -0.35 + 0.33 * i, wide) + lift * (1.0 + 0.1 * i) * (0.35 + 0.65 * wide)
		at(c, root * Transform2D(a, Vector2.ONE * (1.0 - 0.05 * i), 0.0, Vector2(6, 4)))
		ink(c, "quill", (BLUE if i % 2 == 0 else BLUE_DARK).lightened(0.2 * shine), 3.0, flash)
	for i in 4:
		var a := lerpf(1.3 + 0.1 * i, -0.28 + 0.36 * i, wide) + lift * (0.35 + 0.65 * wide)
		at(c, root * Transform2D(a, Vector2(4, 2)))
		ink(c, "covert", (YELLOW if i % 2 == 0 else Color("4fb04a")).lightened(0.2 * shine), 3.0, flash)
	at(c, root * Transform2D(lerpf(1.2, 0.2, wide) + lift * 0.7 * (0.35 + 0.65 * wide), Vector2.ZERO))
	ink(c, "shoulder", RED.lightened(0.12 * shine), 3.0, flash)
	if not k.is_empty() and k.hp < k.max:
		at(c, root * Transform2D(lerpf(1.2, 0.3, wide) + lift, Vector2(38, 4)))
		_news(c, 0.9)

func _stub(c: CanvasItem, body: Transform2D, s: Dictionary, side: int) -> void:
	var wag := 0.35 * sin(s.t * 0.5 + side)
	at(c, body * Transform2D(0.0, Vector2(side, 1.0), 0.0, Vector2(side * 44.0, -108.0)) * Transform2D(wag, Vector2.ZERO))
	for p in [PackedVector2Array([Vector2(0, 0), Vector2(22, -10), Vector2(40, -4), Vector2(46, -13)]), PackedVector2Array([Vector2(0, 5), Vector2(18, 3), Vector2(34, 13), Vector2(31, 21)])]:
		c.draw_polyline(p, LINE, 6.0)
		c.draw_polyline(p, WIRE.lightened(0.25), 2.6)
	_news(c, 0.7)

func _news(c: CanvasItem, size: float) -> void:
	var one: Array = g["scrap"]
	var pts: PackedVector2Array = one[0]
	if size != 1.0:
		var p := PackedVector2Array()
		for q in pts:
			p.append(q * size)
		pts = p
	c.draw_colored_polygon(pts, PAPER)
	var closed := pts.duplicate()
	closed.append(pts[0])
	c.draw_polyline(closed, LINE, 2.4, true)
	c.draw_multiline(PackedVector2Array([Vector2(-9, -5) * size, Vector2(9, -6) * size, Vector2(-10, 0) * size, Vector2(8, -1) * size, Vector2(-9, 5) * size, Vector2(3, 4) * size]), Color("8f8674"), 1.8)

func _macaw(c: CanvasItem, w, body: Transform2D, shine: float) -> void:
	var s: Dictionary = w.s
	var b: Dictionary = s.bird
	var act: int = s.act
	var glow := shine * (0.6 if act >= 3 else 0.0)
	var torn := 0
	for one in s.lost:
		if one[0] in ["tail", "wing", "crown", "beak"]:
			torn += 1
	# tail
	for i in 2:
		var side := -1.0 if i == 0 else 1.0
		if _gone(s, "tail", i):
			at(c, body * Transform2D(0.0, Vector2(side, 1.0), 0.0, Vector2(side * 38.0, -20.0)))
			rope(c, PackedVector2Array([Vector2(0, 0), Vector2(20, -2), Vector2(28, 6)]), WIRE, 3.0)
			continue
		var k := _find(s, "tail", i)
		var flash := _flash(k) if not k.is_empty() else 0.0
		for j in 3:
			var a := lerpf(-0.42, -0.2, b.wide) + j * 0.15 + 0.04 * sin(s.t * 0.09 + j) - b.va * side * 2.0
			at(c, body * Transform2D(0.0, Vector2(side, 1.0), 0.0, Vector2(side * 30.0 + (k.push * 0.5 if not k.is_empty() else 0.0), -22.0)) * Transform2D(a, Vector2.ZERO))
			ink(c, "tail", [BLUE, YELLOW, RED][j].lightened(0.25 * glow), 3.0, flash)
	# feet
	for x in [-24.0, 24.0]:
		at(c, body * Transform2D(0.0, Vector2(x, -3.0)))
		for toe in [-11.0, 0.0, 11.0]:
			rope(c, PackedVector2Array([Vector2(0, -7), Vector2(toe, -3), Vector2(toe * 1.35, 3)]), Color("6d6480"), 5.0)
	at(c, body)
	var flash := 0.85 if b.hit > 5 and act == 4 or act == 5 else 0.0
	ink(c, "body", RED.lightened(0.1 * glow), 3.4, flash)
	ink(c, "belly", Color("f4583a"), 0.0, flash, 0.06)
	if flash <= 0.0:
		c.draw_multiline(g["marks"], RED_DARK, 2.4)
	for i in mini(torn, 5):   # the paint is gone, you can read the newspaper
		at(c, body * Transform2D([0.3, -0.5, 0.9, -0.2, 0.5][i], [Vector2(-30, -58), Vector2(28, -92), Vector2(14, -38), Vector2(-24, -104), Vector2(38, -58)][i]))
		_news(c, [1.1, 1.0, 1.25, 0.8, 0.9][i])
	if act >= 4:
		at(c, body)
		_cracks(c, 1.0 if act == 5 else clampf(s.since / 60.0, 0.0, 1.0), s)
	for side in [-1, 1]:
		if _gone(s, "wing", 0 if side < 0 else 1):
			_stub(c, body, s, side)
		else:
			_wing(c, body, s, side, glow)
	_head(c, w, body, glow, flash)

func _cracks(c: CanvasItem, k: float, s: Dictionary) -> void:
	var lines := [PackedVector2Array([Vector2(-6, -128), Vector2(6, -108), Vector2(-8, -88), Vector2(8, -66), Vector2(-4, -42), Vector2(6, -18)]),
		PackedVector2Array([Vector2(8, -66), Vector2(28, -74), Vector2(38, -60), Vector2(54, -66)]), PackedVector2Array([Vector2(-8, -88), Vector2(-26, -80), Vector2(-34, -94), Vector2(-50, -86)]),
		PackedVector2Array([Vector2(-4, -42), Vector2(-22, -34), Vector2(-30, -44), Vector2(-46, -34)])]
	var beat := 0.75 + 0.25 * sin(s.t * 0.7)
	for i in 4:
		var far := clampf(k * 4.0 - i, 0.0, 1.0)
		if far <= 0.0:
			continue
		var p: PackedVector2Array = lines[i].slice(0, maxi(2, ceili(lines[i].size() * far)))
		c.draw_polyline(p, Color(1.0, 0.8, 0.2, 0.4 * beat), 19.0)
		c.draw_polyline(p, LINE, 9.0)
		c.draw_polyline(p, Color("fff6b8"), 4.6 * beat)

func _head(c: CanvasItem, w, body: Transform2D, glow: float, flash: float) -> void:
	var s: Dictionary = w.s
	var b: Dictionary = s.bird
	var turn: float = b.face
	var wide := signf(turn) * maxf(absf(turn), 0.18) if turn != 0.0 else 0.18
	var beat: float = s.beat_t if s.beat_n >= 0 and s.act < 5 else 20.0
	var nod := 7.0 * exp(-beat * 0.16) + (1.0 - absf(turn)) * 6.0
	var neck := Vector2(-b.va * 160.0, -128.0 - 22.0 * b.wide + nod)
	var head := body * Transform2D(-b.a * 0.45 + b.va * 1.6, neck)
	at(c, body * Transform2D(0.0, neck + Vector2(0, 8)))
	ink(c, "ruff", PINK.lightened(0.2 * glow), 3.0, flash)
	bulb(c, Vector2(0, 15), 7.0, glow, Color("29c4e8"))
	head = head * Transform2D(0.0, Vector2(wide, 1.0), 0.0, Vector2.ZERO)
	at(c, head)
	var beak := not _gone(s, "beak")
	var k := _find(s, "beak", 0)
	var hot := maxf(flash, _flash(k) if not k.is_empty() else 0.0)
	if beak:
		at(c, head * Transform2D(0.12 + b.jaw * 0.62, Vector2(25, 0)))
		if b.jaw > 0.25:
			c.draw_circle(Vector2(10, -6), 8.0, Color("c23458"))
		ink(c, "lower", Color("4a3f58"), 3.0, hot)
		at(c, head)
	ink(c, "skull", RED.lightened(0.1 * glow), 3.4, flash)
	ink(c, "cheek", CREAM, 2.4, flash, 0.12)
	c.draw_multiline(PackedVector2Array([Vector2(9, -9), Vector2(23, -13), Vector2(9, -4), Vector2(22, -7), Vector2(11, 1), Vector2(20, -2)]), RED, 2.0)
	if beak:
		at(c, head * Transform2D(-0.10 * b.jaw, Vector2(k.push * 0.4 if not k.is_empty() else 0.0, 0)))
		ink(c, "upper", Color("ffe3a8").lightened(0.3 * glow), 3.4, hot)
		c.draw_circle(Vector2(33, -31), 2.6, LINE)
		c.draw_polyline(PackedVector2Array([Vector2(26, -9), Vector2(44, -7), Vector2(58, 4)]), GOLD_DARK, 2.4)
		if not k.is_empty() and k.hp < k.max:
			c.draw_polyline(PackedVector2Array([Vector2(44, -40), Vector2(48, -30), Vector2(43, -24), Vector2(50, -14)]), LINE, 3.4)
		at(c, head)
	else:         # a hole of cardboard and a tongue on a spring
		c.draw_circle(Vector2(27, -15), 11.0, LINE)
		c.draw_circle(Vector2(27, -15), 8.0, Color("6e3d2c"))
		var coil := PackedVector2Array()
		var out := 9.0 + 6.0 * b.jaw + 2.0 * sin(s.t * 0.4)
		for i in 9:
			coil.append(Vector2(27.0 + out * i / 4.0, -15.0 + (4.0 if i % 2 == 0 else -4.0)))
		c.draw_polyline(coil, LINE, 5.0)
		c.draw_polyline(coil, WIRE.lightened(0.4), 2.0)
		c.draw_circle(coil[8], 6.5, LINE)
		c.draw_circle(coil[8], 4.5, Color("ff5f86"))
	# the eye
	var eye := Vector2(14, -27)
	c.draw_circle(eye, 11.0 if s.act == 4 else 9.8, LINE)
	c.draw_circle(eye, 9.0 if s.act == 4 else 7.8, Color("fff6a6"))
	var look := Vector2(2.4, 1.6)
	if s.act == 4:
		look = Vector2(sin(s.t * 0.8), cos(s.t * 0.8)) * 3.0
	c.draw_circle(eye + look, 2.6 if s.act == 4 else 4.2, LINE)
	c.draw_circle(eye + look + Vector2(-1.5, -1.7), 1.5, Color.WHITE)
	var blink: bool = s.t % 170 < 6
	if s.act != 4:
		var low := 9.0 if blink else 4.5 if b.angry > 0 else 0.0
		if low > 0.0:
			c.draw_colored_polygon(PackedVector2Array([eye + Vector2(-9, -9), eye + Vector2(9, -9), eye + Vector2(9, -7.0 + low), eye + Vector2(-9, -9.0 + low * 0.7)]), RED)
			c.draw_line(eye + Vector2(-10, -9.0 + low * 0.7), eye + Vector2(10, -7.0 + low), LINE, 3.4)
	if not _gone(s, "crown"):
		var q := _find(s, "crown", 0)
		var hop: float = 5.0 * exp(-beat * 0.2) + maxf(-b.squash, 0.0) * 60.0
		at(c, head * Transform2D(-0.10 + b.va * 3.0 + (q.push * 0.02 if not q.is_empty() else 0.0), Vector2(-3, -45.0 - hop)))
		_crown(c, glow, _flash(q) if not q.is_empty() else 0.0)
	else:         # two hairs of wire
		for x in [-8.0, 2.0]:
			c.draw_polyline(PackedVector2Array([Vector2(x, -49), Vector2(x - 3.0, -62), Vector2(x + 5.0 + 4.0 * sin(s.t * 0.3 + x), -70)]), LINE, 3.4)

func _crown(c: CanvasItem, glow: float, flash: float) -> void:
	c.draw_colored_polygon(PackedVector2Array([Vector2(-22, -4), Vector2(-18, -22), Vector2(0, -28), Vector2(18, -22), Vector2(22, -4)]), Color("a5146e"))
	ink(c, "crown", GOLD.lightened(0.4 * glow), 3.0, flash)
	for q in [Vector2(-34, -29), Vector2(-14, -37), Vector2(14, -37), Vector2(34, -29)]:
		c.draw_circle(q, 5.6, LINE)
		c.draw_circle(q, 3.8, CREAM)
	c.draw_circle(Vector2(0, -7), 5.6, LINE)
	c.draw_circle(Vector2(0, -7), 4.0, Color("29c4e8"))
	for x in [-15.0, 15.0]:
		c.draw_circle(Vector2(x, -6), 3.0, RED)

## After the burst: only the wire that carried the paper, still dancing.
func _cage(c: CanvasItem, w) -> void:
	var s: Dictionary = w.s
	var t: float = s.since
	var k := 0.4 * exp(-0.05 * t) * cos(0.33 * t)
	w.shadow(c, Vector2(s.x, MY + 2.0), 130.0)
	at(c, Transform2D(0.12 * exp(-0.03 * t) * sin(0.21 * t), Vector2(1.0 + 0.4 * k, 1.0 - k), 0.0, Vector2(s.x, MY)))
	var hoops := []
	for one in [58.0, 28.0]:
		var p := PackedVector2Array()
		for i in 21:
			var a := TAU * i / 20.0
			p.append(Vector2(one * cos(a), -74.0 + 68.0 * sin(a)))
		hoops.append(p)
	for y in [-34.0, -74.0, -112.0]:
		var half := 58.0 * sqrt(1.0 - pow((y + 74.0) / 69.0, 2.0))
		hoops.append(PackedVector2Array([Vector2(-half, y), Vector2(-half * 0.5, y + 8.0), Vector2(half * 0.5, y + 8.0), Vector2(half, y)]))
	for p in hoops:
		c.draw_polyline(p, LINE, 6.0, true)
	for p in hoops:
		c.draw_polyline(p, WIRE.lightened(0.3), 2.6, true)
	for x in [-24.0, 24.0]:
		for toe in [-11.0, 0.0, 11.0]:
			rope(c, PackedVector2Array([Vector2(x, -10), Vector2(x + toe, -4), Vector2(x + toe * 1.35, 2)]), Color("6d6480"), 5.0)
	at(c, Transform2D.IDENTITY)

# ---------------------------------------------------------------- parts in the air and on the street

func _loose(c: CanvasItem, w, p: Dictionary) -> void:
	var s: Dictionary = w.s
	var kind: String = p.kind
	var life := 190.0 if kind in ["plume", "quill"] else 130.0
	var at_floor := Vector2(p.x, p.y)
	if kind == "crown" and s.act == 5 and s.since > 1:
		_prize(c, w)
		return
	if kind != "crown" and p.t > life - 24.0 and int(p.t) % 4 < 2:
		return
	w.shadow(c, at_floor, 60.0 if kind != "wheel" else 50.0, p.z)
	var t := Transform2D(p.a, at_floor - Vector2(0, p.z))
	var hot := 0.8 if p.t < 3 else 0.0
	at(c, t)
	match kind:
		"wheel":
			_wheel(c, 0.0, hot, 1.0)
		"lantern":
			_lantern(c, 0.0, hot, 1.0)
		"panel":
			_panel(c, p.slot, 1.0, 0.0, hot, 0.0)
		"drum":
			at(c, t * Transform2D(0.0, Vector2(0, 28)))
			_drum(c, p.slot, 1.0, 0.0, hot)
		"pan":
			at(c, t * Transform2D(0.0, Vector2(0.8, 0.9), 0.0, Vector2(0, 15)))
			_pan(c, 0.4 * sin(p.t * 0.4), 0.0)
		"plume":
			_plume(c, t * Transform2D(0.0, Vector2(-55, 0)), p.slot, 0.0, hot)
		"quill":
			at(c, t * Transform2D(0.0, Vector2(-55, 0)))
			ink(c, "tail", [BLUE, YELLOW, RED][p.slot], 3.0, hot)
		"wing":
			var side := -1.0 if p.slot == 0 else 1.0
			for i in 4:
				at(c, t * Transform2D(0.0, Vector2(side, 1.0), 0.0, Vector2(-side * 40.0, 0)) * Transform2D(-0.35 + 0.24 * i, Vector2.ZERO))
				ink(c, "quill", BLUE if i % 2 == 0 else BLUE_DARK, 3.0, hot)
			for i in 3:
				at(c, t * Transform2D(0.0, Vector2(side, 1.0), 0.0, Vector2(-side * 40.0, 0)) * Transform2D(-0.3 + 0.3 * i, Vector2.ZERO))
				ink(c, "covert", YELLOW, 3.0, hot)
			at(c, t * Transform2D(0.0, Vector2(side, 1.0), 0.0, Vector2(-side * 40.0, 0)))
			ink(c, "shoulder", RED, 3.0, hot)
		"beak":
			at(c, t * Transform2D(0.0, Vector2(-46, 12)))
			ink(c, "upper", Color("ffe3a8"), 3.4, hot)
		"crown":
			at(c, t * Transform2D(0.0, Vector2(0, 18)))
			_crown(c, 0.0, hot)
		"shell":
			ink(c, "piece", RED if int(p.slot) % 3 != 0 else YELLOW, 3.0, hot)
			if int(p.slot) % 2 == 0:
				at(c, t * Transform2D(0.6, Vector2(3, 0)))
				_news(c, 0.7)
	at(c, Transform2D.IDENTITY)

## The crown finds its king: it comes down on the head of the best one.
func _prize(c: CanvasItem, w) -> void:
	var s: Dictionary = w.s
	var h: Dictionary = s.heroes[s.best]
	var t: float = s.since
	var hop := absf(sin(h.t * 0.13)) * 12.0 if h.st == "cheer" else 0.0
	var head := Vector2(h.x + 9.0 * h.dir, h.y - h.z - 178.0 - hop)
	if t < 34.0:
		return
	var u := clampf((t - 34.0) / 58.0, 0.0, 1.0)
	var from := Vector2(s.x, -50.0)
	var q := from.lerp(head, u) if u < 1.0 else head
	q.y = lerpf(-50.0, head.y, u * u)
	var spin := (1.0 - u) * 9.0 * (1.0 if h.x > s.x else -1.0)
	var k := 1.0
	if u >= 1.0:
		var v := 0.3 * exp(-0.14 * (t - 92.0)) * cos(0.45 * (t - 92.0))
		k = 1.0 + v
	at(c, Transform2D(spin + 0.08 * h.dir, Vector2(k, 2.0 - k), 0.0, q))
	_crown(c, 0.6, 0.0)
	at(c, Transform2D.IDENTITY)

# ---------------------------------------------------------------- the living ones

const COATS := [[Color("ef3b30"), Color("2a78e6"), Color("ffd23e")], [Color("2b8ff0"), Color("1f5fd0"), Color("ffd23e")], [Color("37b24a"), Color("2a78e6"), Color("ef3b30")]]

func _flock(c: CanvasItem, w) -> void:
	var s: Dictionary = w.s
	for i in 9:
		var age: float = s.since - 2.0 - i * 5.0
		if age <= 0.0 or age > 130.0:
			continue
		var u := age / 100.0
		var side := -1.0 if i % 2 == 0 else 1.0
		var out := 90.0 + 48.0 * i
		var turn := sin(minf(u, 1.3) * 2.4)
		var q := Vector2(s.x + side * (out * turn + 90.0 * u * u * side), MY - 110.0 - 330.0 * pow(u, 0.8) - 90.0 * u * u)
		var next := u + 0.02
		var q2 := Vector2(s.x + side * (out * sin(minf(next, 1.3) * 2.4) + 90.0 * next * next * side), MY - 110.0 - 330.0 * pow(next, 0.8) - 90.0 * next * next)
		var go := q2 - q
		var way := 1.0 if go.x >= 0.0 else -1.0
		_live(c, q, clampf(0.35 + u * 0.9, 0.0, 1.05), way, clampf(atan2(go.y, absf(go.x)), -0.9, 0.5), age * 0.42 + i * 1.3, COATS[i % 3])
	at(c, Transform2D.IDENTITY)

func _live(c: CanvasItem, q: Vector2, size: float, way: float, climb: float, phase: float, coat: Array) -> void:
	var base := Transform2D(0.0, Vector2(way, 1.0) * size, 0.0, q) * Transform2D(climb, Vector2(0, -5.0 * cos(phase)))
	var beat := sin(phase)
	var up := (beat if absf(beat) > 0.16 else 0.16 * (1.0 if beat >= 0.0 else -1.0))
	at(c, base * Transform2D(-0.25, Vector2(0.86, up * 0.9), 0.0, Vector2(10, -6)))
	ink(c, "bird_wing", coat[1].darkened(0.25), 3.0)
	at(c, base)
	ink(c, "bird", coat[0], 3.0)
	c.draw_circle(Vector2(25, -5), 6.0, CREAM)
	c.draw_circle(Vector2(24, -6), 2.4, LINE)
	c.draw_colored_polygon(PackedVector2Array([Vector2(29, -11), Vector2(38, -9), Vector2(40, 3), Vector2(35, 0), Vector2(30, 1)]), LINE)
	at(c, base * Transform2D(0.0, Vector2(1.0, up), 0.0, Vector2(2, -2)))
	ink(c, "bird_wing", coat[1], 3.0)
	at(c, base * Transform2D(0.0, Vector2(0.62, up * 0.55), 0.0, Vector2(4, -2)))
	ink(c, "bird_wing", coat[2], 0.0)
