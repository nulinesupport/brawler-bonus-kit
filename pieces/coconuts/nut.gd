extends RefCounted
## The coconuts: whole, hanging on a stem, split in two bowls, their water, and the big green one of the end.
## Light from above left: the shading does not turn when the nut turns. `_p` remembers constant shapes only.
const INK := Color("1b1020")
const HUSK := [Color("a5643a"), Color("ffc52e"), Color("8fae3a")]
const DARK := [Color("64362c"), Color("c9731c"), Color("4c6a2e")]
const LIT := [Color("d99552"), Color("fff0a0"), Color("d3d95e")]
const FIBRE := [Color("e6b878"), Color("fff6c8"), Color("e6ec8a")]
const WATER := Color("d8f6ff")

var _p := {}

func _init() -> void:
	var circle := PackedVector2Array()
	for i in 18:
		circle.append(Vector2.from_angle(TAU * i / 18.0))
	_p.circle = circle
	# husk 24 px: an egg with a hairy edge
	var hairy := PackedVector2Array()
	var egg := PackedVector2Array()
	for i in 34:
		var a := TAU * i / 34.0
		hairy.append(_egg(a) * (26.2 + (3.4 * _dice(i * 3) if i % 2 == 0 else -0.4)))
	for i in 22:
		egg.append(_egg(TAU * i / 22.0) * 24.0)
	_p.hairy = hairy
	_p.egg = egg
	var shade := PackedVector2Array()
	for i in 13:
		shade.append(Vector2.from_angle(-0.75 + 2.95 * i / 12.0) * 23.2)
	for i in 11:
		shade.append(Vector2(-6.5, -7.5) + Vector2.from_angle(2.1 - 2.75 * i / 10.0) * 25.0)
	_p.shade = shade
	# fibres run from pole to pole
	var dark := PackedVector2Array()
	var light := PackedVector2Array()
	for i in 9:
		var x := (i - 4) / 4.6
		for k in 5:
			var u := -0.8 + 0.34 * k + 0.12 * _dice(i * 9 + k)
			var v := u + 0.2 + 0.1 * _dice(i * 5 + k)
			var list := dark if (i + k) % 3 != 0 else light
			list.append(Vector2(x * cos(u * 1.35) * 23.0, u * 22.0))
			list.append(Vector2(x * cos(v * 1.35) * 23.0, minf(v, 0.93) * 22.0))
	_p.dark = dark
	_p.light = light
	_p.cap = PackedVector2Array([Vector2(-11, -19), Vector2(-7, -25), Vector2(-2.6, -26), Vector2(-3, -32), Vector2(3, -32), Vector2(2.6, -26), Vector2(8, -25), Vector2(11, -18), Vector2(5, -20.5), Vector2(0, -16.5), Vector2(-5, -20.5)])
	# a bowl: the lower half of the husk, open side up
	var bowl := PackedVector2Array()
	var fringe := PackedVector2Array()
	for i in 15:
		var a := PI * i / 14.0
		bowl.append(Vector2(cos(a) * 24.0, sin(a) * 21.0))
		fringe.append(Vector2(cos(a), sin(a) * 0.88) * (27.0 + (3.0 * _dice(i * 7) if i % 2 == 1 else 0.0)))
	_p.bowl = bowl
	_p.fringe = fringe
	var strands := PackedVector2Array()
	for i in 8:
		var x := (i - 3.5) * 5.6
		strands.append(Vector2(x, 9.0))
		strands.append(Vector2(x * 0.72, 9.0 + 9.0 * (1.0 - absf(x) / 26.0)))
	_p.strands = strands
	# the big green one, 60 px
	var big := PackedVector2Array()
	var open := PackedVector2Array()
	for i in 34:
		var a := TAU * i / 34.0 - PI * 0.5
		big.append(_drupe(a))
	for i in 27:
		open.append(_drupe(lerpf(-0.62, PI + 0.62, i / 26.0)))
	_p.big = big
	_p.open = open
	var side := PackedVector2Array()
	for i in 14:
		side.append(_drupe(lerpf(-0.5, 2.5, i / 13.0)) * 0.985)
	for i in 12:
		side.append(Vector2(-15, -17) + _drupe(lerpf(2.35, -0.35, i / 11.0)) * 0.98)
	_p.side = side

static func _egg(a: float) -> Vector2:
	return Vector2(cos(a) * 0.97, sin(a) * (1.02 if sin(a) < 0.0 else 0.95))

static func _drupe(a: float) -> Vector2:
	return Vector2(cos(a) * (57.0 + 2.5 * cos(3.0 * a + 0.6)), sin(a) * (62.0 if sin(a) < 0.0 else 58.0))

static func _dice(n: int) -> float:
	var v := (n * 374761393 + 668265263) & 0x7fffffff
	v = ((v ^ (v >> 13)) * 1274126177) & 0x7fffffff
	return float((v ^ (v >> 16)) % 10007) / 10006.0

func _oval(c: CanvasItem, at: Vector2, rx: float, ry: float, col: Color) -> void:
	c.draw_colored_polygon(Transform2D(Vector2(rx, 0), Vector2(0, maxf(ry, 0.3)), at) * _p.circle, col)

# ---------------------------------------------------------------- whole

## kind 0 brown, 1 golden. squash = scale of the whole, after turning. crack 0 to 1. flash 0 to 1.
func whole(c: CanvasItem, at: Vector2, r: float, angle: float, squash: Vector2, kind: int, flash := 0.0, crack := 0.0, cap := true) -> void:
	var k := r / 24.0
	var still := Transform2D(Vector2(squash.x * k, 0), Vector2(0, squash.y * k), at)
	var turned := still * Transform2D(angle, Vector2.ZERO)
	c.draw_set_transform_matrix(turned)
	if cap:
		c.draw_polyline(_p.cap, INK, 5.0)
	c.draw_colored_polygon(_p.hairy, INK)
	c.draw_colored_polygon(_p.egg, HUSK[kind])
	c.draw_set_transform_matrix(still)
	c.draw_colored_polygon(_p.shade, DARK[kind])
	_oval(c, Vector2(-8, -9), 10.5, 8.5, LIT[kind])
	c.draw_set_transform_matrix(turned)
	c.draw_multiline(_p.dark, DARK[kind].darkened(0.25), 1.5)
	c.draw_multiline(_p.light, FIBRE[kind], 1.5)
	if cap:
		c.draw_colored_polygon(_p.cap, Color("7d8a34") if kind == 0 else Color("b0862a"))
	for e: Vector2 in [Vector2(-7.5, -5), Vector2(7.5, -5), Vector2(0, 6.5)]:
		c.draw_circle(e, 4.5, DARK[kind].darkened(0.1))
		c.draw_circle(e + Vector2(0.4, 0.5), 3.4, INK)
	if crack > 0.0:
		var line := PackedVector2Array([Vector2(-23, 1), Vector2(-14, -4), Vector2(-9, 5), Vector2(0, -2), Vector2(6, 5), Vector2(14, -3), Vector2(23, 2)])
		c.draw_polyline(line, INK, 5.0 * crack)
		c.draw_polyline(line, WATER, 2.2 * crack)
	if flash > 0.0:
		c.draw_colored_polygon(_p.egg, Color(1, 1, 0.94, flash))
	c.draw_set_transform_matrix(Transform2D.IDENTITY)

## Four-pointed glints that tell the golden one from far away.
func glints(c: CanvasItem, at: Vector2, r: float, clock: float) -> void:
	for i in 3:
		var beat := maxf(sin(clock * 0.16 + i * 2.1), 0.0)
		if beat < 0.1:
			continue
		var q := at + Vector2.from_angle(clock * 0.035 + i * 2.1) * r * 1.15
		var s := (5.0 + 9.0 * beat) * r / 24.0
		c.draw_colored_polygon(PackedVector2Array([q + Vector2(0, -s), q + Vector2(s * 0.2, -s * 0.2), q + Vector2(s, 0), q + Vector2(s * 0.2, s * 0.2), q + Vector2(0, s), q + Vector2(-s * 0.2, s * 0.2), q + Vector2(-s, 0), q + Vector2(-s * 0.2, -s * 0.2)]), Color("fffbe0"))

## The stem from the crown to the nut: two strands that stretch and fray. fray 0 to 1.
func stem(c: CanvasItem, from: Vector2, to: Vector2, fray: float) -> void:
	var mid := from.lerp(to, 0.5) + Vector2(3.0 - 3.0 * fray, 0)
	var line := PackedVector2Array([from, from.lerp(mid, 0.6), mid, to])
	c.draw_polyline(line, INK, 6.5 - 1.5 * fray)
	c.draw_polyline(line, Color("e0a83c"), 3.6 - 1.7 * fray)
	if fray > 0.35:
		var bits := PackedVector2Array()
		for i in 5:
			var way := Vector2.from_angle(-0.5 + i * 1.6 + _dice(i))
			bits.append(mid)
			bits.append(mid + way * (4.0 + 7.0 * fray * _dice(i + 5)))
		c.draw_multiline(bits, INK, 3.0)
		c.draw_multiline(bits, Color("ffd97a"), 1.4)

# ---------------------------------------------------------------- split

## Half a coconut: husk, fibre, shell, white meat and the hollow. open 0.1 (from the side) to 1 (we look into it).
func half(c: CanvasItem, at: Vector2, r: float, angle: float, open: float, squash: Vector2, kind: int, fade := 1.0) -> void:
	var k := r / 24.0
	var t := Transform2D(Vector2(squash.x * k, 0), Vector2(0, squash.y * k), at) * Transform2D(angle, Vector2.ZERO)
	c.draw_set_transform_matrix(t)
	var up := 23.0 * open
	c.draw_colored_polygon(_p.fringe, Color(INK, fade))
	_oval(c, Vector2.ZERO, 27.0, up + 3.0, Color(INK, fade))
	c.draw_colored_polygon(_p.bowl, Color(HUSK[kind], fade))
	c.draw_multiline(_p.strands, Color(DARK[kind], fade), 2.2)
	_oval(c, Vector2.ZERO, 24.0, up, Color(FIBRE[kind], fade))
	_oval(c, Vector2.ZERO, 21.0, up * 0.87, Color(Color("4f2a24"), fade))
	_oval(c, Vector2.ZERO, 19.0, up * 0.79, Color(Color("fffdf2"), fade))
	_oval(c, Vector2(0.8, up * 0.09), 12.6, up * 0.5, Color(Color("b9d3dc"), fade))
	_oval(c, Vector2(1.6, up * 0.18), 9.5, up * 0.34, Color(Color("e9fbff"), fade))
	c.draw_set_transform_matrix(Transform2D.IDENTITY)

# ---------------------------------------------------------------- water

static func _throw(v: Vector2, age: float) -> Vector2:
	return v * age * (1.0 - 0.006 * age) + Vector2(0, 0.17 * age * age)

## The water of one nut, age in ticks: first a crown with lobes, then tongues that stretch and break into drops.
## `lean` = the way of the blow, floor_y stops the drops.
func burst(c: CanvasItem, at: Vector2, age: float, size: float, lean: float, floor_y: float, seed_n: int, many := 6) -> void:
	if age > 46.0:
		return
	if age < 9.0:
		var u := age / 9.0
		var go := 1.0 - (1.0 - u) * (1.0 - u)
		var blob := PackedVector2Array()
		var core := PackedVector2Array()
		for i in 28:
			var a := TAU * i / 28.0
			var lobe := 0.62 + 0.38 * absf(sin(a * 3.5 + seed_n)) * (0.4 + 0.6 * go) + 0.12 * _dice(seed_n + i)
			var d := Vector2(cos(a) * (1.0 + 0.45 * lean * cos(a)), sin(a) * 0.85)
			blob.append(at + d * lobe * size * (0.42 + 0.72 * go))
			core.append(at + d * lobe * size * (0.42 + 0.72 * go) * 0.62 + Vector2(-0.05, -0.08) * size)
		var fade := 1.0 - maxf(u - 0.55, 0.0) * 2.0
		blob.append(blob[0])
		c.draw_polyline(blob, Color(INK, fade), 5.0)
		blob.remove_at(28)
		c.draw_colored_polygon(blob, Color(Color("9adcf0"), fade))
		c.draw_colored_polygon(core, Color(Color("ffffff"), fade))
	for i in many:
		var a := -PI * (0.12 + 0.76 * (i + 0.7 * _dice(seed_n + i)) / many)
		var power := size * (0.10 + 0.085 * _dice(seed_n + i + 31))
		var v := Vector2(cos(a) + 0.55 * lean, sin(a) * 1.15) * power
		var line := PackedVector2Array()
		var thin := maxf(1.0 - age / 46.0, 0.05)
		for k in 6:
			var back := age - k * (1.5 + age * 0.045)
			if back < 1.0:
				break
			var q := at + _throw(v, back)
			if q.y > floor_y:
				continue
			line.append(q)
		if line.is_empty():
			continue
		var head := size * (0.085 + 0.05 * _dice(seed_n + i + 9)) * (0.55 + 0.45 * thin)
		var n := line.size()
		if n > 1 and age < 34.0:
			var front := line.slice(0, mini(3, n))
			c.draw_polyline(line, INK, head * 0.7 * thin + 3.6)
			c.draw_polyline(front, INK, head * 1.35 * thin + 3.6)
			c.draw_circle(line[0], head + 1.9, INK)
			c.draw_polyline(line, WATER, maxf(head * 0.7 * thin, 1.2))
			c.draw_polyline(front, WATER, maxf(head * 1.35 * thin, 1.2))
		else:
			c.draw_circle(line[0], head + 1.9, INK)
		c.draw_circle(line[0], head, WATER)
		c.draw_circle(line[0] + Vector2(-0.3, -0.35) * head, head * 0.45, Color.WHITE)

# ---------------------------------------------------------------- the big green one

func giant(c: CanvasItem, at: Vector2, r: float, angle: float, squash: Vector2, hits: int, flash: float, opened: bool) -> void:
	var k := r / 60.0
	var still := Transform2D(Vector2(squash.x * k, 0), Vector2(0, squash.y * k), at)
	var turned := still * Transform2D(angle, Vector2.ZERO)
	c.draw_set_transform_matrix(turned)
	var skin: PackedVector2Array = _p.open if opened else _p.big
	var rim := skin.duplicate()
	rim.append(skin[0])
	rim.append(skin[1])
	var thick := clampf(3.6 / k, 3.6, 9.0)
	c.draw_polyline(rim, INK, thick * 1.7)
	c.draw_colored_polygon(skin, Color("8db23a"))
	c.draw_set_transform_matrix(still)
	c.draw_colored_polygon(_p.side, Color("567a30"))
	if not opened:
		_oval(c, Vector2(-22, -27), 20.0, 17.0, Color("c3d84e"))
	else:
		_oval(c, Vector2(-32, 2), 11.0, 21.0, Color("c3d84e"))
	_oval(c, Vector2(-27, -30) if not opened else Vector2(-37, -4), 6.0 if opened else 8.0, 9.0 if opened else 6.0, Color("f6f7a6"))
	c.draw_set_transform_matrix(turned)
	# three soft ribs, dry patches and scratches of the husk
	for x: float in [-24.0, 6.0, 33.0]:
		c.draw_polyline(PackedVector2Array([Vector2(x * 0.55, -34), Vector2(x * 0.95, -14), Vector2(x * 1.05, 10), Vector2(x * 0.85, 34), Vector2(x * 0.4, 52)]), Color("466628"), 2.6)
	var bits := PackedVector2Array()
	for i in 22:
		var q := Vector2(_dice(i * 3) * 84.0 - 42.0, _dice(i * 7) * 70.0 - 26.0)
		bits.append(q)
		bits.append(q + Vector2(1.0, 4.0 + 5.0 * _dice(i)))
	c.draw_multiline(bits, Color("b9862f"), 2.0)
	if opened:
		# cut by the blow: facets of white husk around the mouth
		var cut := PackedVector2Array([Vector2(-49, -34), Vector2(-52, -20), Vector2(-38, -12), Vector2(-25, -17), Vector2(-9, -8), Vector2(8, -13), Vector2(24, -8), Vector2(38, -16), Vector2(52, -22), Vector2(49, -34)])
		c.draw_polyline(cut, INK, 4.0)
		c.draw_colored_polygon(cut, Color("fff3d6"))
		c.draw_colored_polygon(PackedVector2Array([Vector2(8, -13), Vector2(24, -8), Vector2(38, -16), Vector2(52, -22), Vector2(49, -34), Vector2(10, -34)]), Color("e8c9a8"))
		c.draw_multiline(PackedVector2Array([Vector2(-25, -17), Vector2(-20, -30), Vector2(-9, -8), Vector2(-7, -28), Vector2(24, -8), Vector2(20, -30), Vector2(38, -16), Vector2(33, -30)]), Color("c99a7a"), 2.0)
		_oval(c, Vector2(0, -36), 51.0, 14.5, INK)
		_oval(c, Vector2(0, -36), 48.0, 12.0, Color("fffaf0"))
		_oval(c, Vector2(0, -36), 27.0, 7.4, Color("7a4632"))
		_oval(c, Vector2(0, -35), 24.0, 6.0, Color("8fd6ea"))
		_oval(c, Vector2(-5, -36), 9.0, 2.0, Color.WHITE)
	else:
		var star := PackedVector2Array([Vector2(-24, -52), Vector2(-15, -61), Vector2(-5, -63), Vector2(-6, -74), Vector2(6, -74), Vector2(5, -63), Vector2(16, -60), Vector2(25, -50), Vector2(12, -52), Vector2(0, -44), Vector2(-12, -52)])
		c.draw_polyline(star, INK, thick * 1.5)
		c.draw_colored_polygon(star, Color("a9742c"))
		c.draw_multiline(PackedVector2Array([Vector2(-14, -57), Vector2(-3, -52), Vector2(14, -57), Vector2(3, -52)]), Color("e8b75a"), 3.0)
		for h in hits:
			var a := h * 2.2 - 0.4
			var o := Vector2(-6 + 20 * h, -6 + 14 * h)
			var line := PackedVector2Array([o + Vector2.from_angle(a) * -40.0, o + Vector2.from_angle(a + 0.5) * -20.0, o, o + Vector2.from_angle(a - 0.55) * 18.0, o + Vector2.from_angle(a) * 36.0])
			c.draw_polyline(line, INK, 7.0)
			c.draw_polyline(line, WATER, 3.0)
	if flash > 0.0:
		c.draw_colored_polygon(skin, Color(1, 1, 0.94, flash))
	c.draw_set_transform_matrix(Transform2D.IDENTITY)

## The lid that the last blow cuts off.
func lid(c: CanvasItem, at: Vector2, r: float, angle: float, open: float) -> void:
	var k := r / 60.0
	c.draw_set_transform_matrix(Transform2D(angle, Vector2(k, k), 0.0, at))
	var dome := PackedVector2Array()
	for i in 11:
		dome.append(Vector2(-cos(PI * i / 10.0) * 46.0, -sin(PI * i / 10.0) * 26.0))
	var rim := dome.duplicate()
	rim.append(dome[0])
	c.draw_polyline(rim, INK, 7.0)
	c.draw_colored_polygon(dome, Color("8db23a"))
	c.draw_polyline(PackedVector2Array([Vector2(-30, -10), Vector2(-20, -18), Vector2(-6, -21)]), Color("d8e868"), 5.0)
	c.draw_line(Vector2(0, -24), Vector2(3, -36), INK, 11.0)
	c.draw_line(Vector2(0, -24), Vector2(3, -35), Color("a9742c"), 6.0)
	_oval(c, Vector2.ZERO, 48.5, 15.0 * open + 2.5, INK)
	_oval(c, Vector2.ZERO, 46.0, 15.0 * open, Color("fff3d6"))
	_oval(c, Vector2(1, 1), 22.0, 7.0 * open, Color("d9b48c"))
	c.draw_set_transform_matrix(Transform2D.IDENTITY)

## A striped straw. foot = in the water, sway in radians.
func straw(c: CanvasItem, foot: Vector2, sway: float) -> void:
	c.draw_set_transform(foot, 0.32 + sway, Vector2.ONE)
	var line := PackedVector2Array([Vector2(0, 0), Vector2(0, -74), Vector2(5, -84), Vector2(30, -96)])
	c.draw_polyline(line, INK, 15.0)
	c.draw_polyline(line, Color("fff6ea"), 9.0)
	for i in 6:
		c.draw_line(Vector2(-4.5, -8 - i * 12), Vector2(4.5, -13 - i * 12), Color("f0425a"), 5.0)
	c.draw_line(Vector2(12, -92), Vector2(17, -85), Color("f0425a"), 5.0)
	c.draw_line(Vector2(22, -97), Vector2(27, -90), Color("f0425a"), 5.0)
	c.draw_line(Vector2(-3, -4), Vector2(-3, -72), Color(1, 1, 1, 0.7), 1.6)
	c.draw_set_transform(Vector2.ZERO)

## The little paper parasol. open 0 to 1.
func parasol(c: CanvasItem, foot: Vector2, sway: float, open: float) -> void:
	c.draw_set_transform(foot, -0.42 + sway, Vector2.ONE)
	c.draw_line(Vector2(0, 2), Vector2(0, -82), INK, 7.0)
	c.draw_line(Vector2(0, 2), Vector2(0, -82), Color("d99552"), 3.4)
	var w := lerpf(9.0, 44.0, open)
	var high := lerpf(44.0, 25.0, open)
	var top := Vector2(0, -80.0 - 4.0 * open)
	var edge := PackedVector2Array()
	for i in 6:
		var u := i / 5.0 * 2.0 - 1.0
		edge.append(top + Vector2(u * w, high - 7.0 * open * (1.0 - u * u) + 6.0 * open * (1.0 - absf(u))))
	var whole_shape := PackedVector2Array([top])
	whole_shape.append_array(edge)
	whole_shape.append(top)
	c.draw_polyline(whole_shape, INK, 7.0)
	for i in 5:
		c.draw_colored_polygon(PackedVector2Array([top, edge[i], edge[i + 1]]), [Color("ff5a8a"), Color("ffe36b"), Color("ff5a8a"), Color("ffc52e"), Color("d63a72")][i])
	c.draw_circle(top, 4.5, INK)
	c.draw_circle(top, 2.5, Color("ffe36b"))
	c.draw_set_transform(Vector2.ZERO)
