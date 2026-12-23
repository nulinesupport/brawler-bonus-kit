extends RefCounted
## Paper, thread and wind: the kites, their tails, their lines, the scissors. Formulas only: no state, no chance.
const Ink := preload("res://pieces/kite_duel/ink.gd")
const INK := Color("1b1020")
## paper, second paper, dark side, ink of the painted mouth
const PAPER := [[Color("1fc4b2"), Color("ffe36b"), Color("128a86"), Color("0d4f5c")], [Color("ff8232"), Color("fff1d6"), Color("cf4a2c"), Color("7c1f35")]]

## A kite: p = middle, a = where the nose points (0 = up), flip = turned around its spine, belly = paper full of wind (0..1),
## limp = no wind (0..1), eye = where the loose pupils rolled, mood: "smile", "bite", "oh", "sick", "worry"
static func kite(c: CanvasItem, p: Vector2, a: float, flip: float, belly: float, limp: float, who: int, eye: Vector2, mood: String, t: float, size := 1.0, flash := false, hole := false) -> void:
	var turn := cos(flip)
	var back := turn < 0.0
	if absf(turn) < 0.2:
		turn = -0.2 if back else 0.2
	var xf := Transform2D(a, Vector2(turn * size, size), 0.0, p)
	var tone: Array = PAPER[who]
	var main: Color = tone[0]
	var trim: Color = tone[1]
	var dark: Color = tone[2]
	if back:
		main = main.darkened(0.22)
		trim = trim.darkened(0.2)
		dark = dark.darkened(0.22)
	if flash:
		main = Color.WHITE
		trim = Color.WHITE
		dark = Color("ffe9d0")
	# the paper bends: the wind pushes the middle, the loose hem flutters, a limp kite folds
	var pinch := 4.0 * belly
	var beat := sin(t * 0.9) * (1.0 + 2.2 * limp + 1.4 * belly)
	var beat2 := cos(t * 0.75 + 1.0) * (1.0 + 2.2 * limp + 1.4 * belly)
	var fold := limp * 9.0
	var top := Vector2(0, -52 + fold * 0.6)
	var ur := Vector2(39 - pinch - fold * 0.7, -27 + fold + beat)
	var ul := Vector2(-39 + pinch + fold * 0.7, -27 + fold + beat2)
	var lr := Vector2(31 - pinch * 0.6 - fold * 0.5, 20 + beat2 * 1.5 + fold * 0.5)
	var ll := Vector2(-31 + pinch * 0.6 + fold * 0.5, 20 + beat * 1.5 + fold * 0.5)
	var low := Vector2(beat * 1.2, 52 - fold * 0.5)
	var mr := Vector2(32 - pinch * 1.6 - fold * 0.4, -3)
	var ml := Vector2(-32 + pinch * 1.6 + fold * 0.4, -3)
	var br := Vector2(13 + beat2, 40 + beat)
	var bl := Vector2(-13 + beat, 40 + beat2)
	var bow := 5.0 + 6.0 * belly     # the cross sticks bend
	var mid_up := Vector2(0, -27 - bow)
	var mid_low := Vector2(0, 20 - bow * 0.5)
	c.draw_colored_polygon(xf * PackedVector2Array([top, ur, mid_up]), trim.darkened(0.14))
	c.draw_colored_polygon(xf * PackedVector2Array([top, mid_up, ul]), trim)
	c.draw_colored_polygon(xf * PackedVector2Array([mid_up, ur, mr, lr, mid_low]), main.darkened(0.13))
	c.draw_colored_polygon(xf * PackedVector2Array([mid_up, mid_low, ll, ml, ul]), main)
	c.draw_colored_polygon(xf * PackedVector2Array([mid_low, lr, br, low]), dark.darkened(0.1))
	c.draw_colored_polygon(xf * PackedVector2Array([mid_low, low, bl, ll]), dark)
	# a band of the second paper glued across the lower part, and the light of the sky through the left cheek
	c.draw_colored_polygon(xf * PackedVector2Array([mid_low + Vector2(0, 9), lr.lerp(br, 0.42), lr.lerp(br, 0.85), low.lerp(mid_low, 0.3), ll.lerp(bl, 0.85), ll.lerp(bl, 0.42)]), trim)
	if not flash:
		c.draw_colored_polygon(xf * PackedVector2Array([ul + Vector2(4, 3), Vector2(-20, -29 - bow * 0.5), Vector2(-26 + pinch, 2), ml + Vector2(3, 0)]), main.lightened(0.3))
	# sticks under the paper
	var stick := Color(INK, 0.55)
	c.draw_polyline(xf * PackedVector2Array([ul, Vector2(-20, -27 - bow * 0.8), mid_up, Vector2(20, -27 - bow * 0.8), ur]), stick, 2.0)
	c.draw_polyline(xf * PackedVector2Array([ll, mid_low, lr]), stick, 2.0)
	c.draw_line(xf * top, xf * low, stick, 2.0)
	var edge := xf * PackedVector2Array([top, ur, mr, lr, br, low, bl, ll, ml, ul, top, ur])
	c.draw_polyline(edge, INK, 3.6, true)
	if limp > 0.3:   # wrinkles
		c.draw_polyline(xf * PackedVector2Array([Vector2(-22, -10), Vector2(-12, 2), Vector2(-18, 12)]), Color(INK, 0.5 * limp), 2.0)
		c.draw_polyline(xf * PackedVector2Array([Vector2(24, -12), Vector2(16, 4), Vector2(21, 12)]), Color(INK, 0.5 * limp), 2.0)
	if hole:   # torn: a head goes through here
		c.draw_colored_polygon(xf * PackedVector2Array([Vector2(-20, -8), Vector2(-9, -15), Vector2(0, -9), Vector2(11, -16), Vector2(20, -6), Vector2(15, 5), Vector2(21, 13), Vector2(7, 11), Vector2(-3, 18), Vector2(-9, 10), Vector2(-21, 12), Vector2(-15, 2)]), Color("4a2348"))
		return
	if back:
		return
	c.draw_set_transform_matrix(xf)
	for side in [-1.0, 1.0]:
		var at := Vector2(13.0 * side, -13.0)
		var r := 11.0 if mood != "worry" and mood != "oh" else 12.5
		c.draw_circle(at, r + 2.4, INK)
		c.draw_circle(at, r, Color("fffdf5"))
		c.draw_circle(at + eye, 5.6, INK)
		c.draw_circle(at + eye + Vector2(-1.8, -2.0), 1.7, Color.WHITE)
		if mood == "bite":    # the brows of an attack
			c.draw_colored_polygon(PackedVector2Array([at + Vector2(-13 * side, -4), at + Vector2(14 * side, -15), at + Vector2(8 * side, -18), at + Vector2(-14 * side, -9)]), INK)
		elif mood == "worry":
			c.draw_line(at + Vector2(-7 * side, -19), at + Vector2(10 * side, -14), INK, 3.0)
		elif mood == "sick":
			c.draw_colored_polygon(PackedVector2Array([at + Vector2(-13, -2), at + Vector2(-9, -11), at + Vector2(0, -14), at + Vector2(9, -11), at + Vector2(13, -2)]), main.darkened(0.2))
			c.draw_line(at + Vector2(-13, -2), at + Vector2(13, -2), INK, 2.4)
	var lip: Color = tone[3]
	match mood:
		"bite":
			c.draw_colored_polygon(PackedVector2Array([Vector2(-15, 2), Vector2(15, 2), Vector2(10, 11), Vector2(0, 14), Vector2(-10, 11)]), INK)
			c.draw_colored_polygon(PackedVector2Array([Vector2(-12, 3.5), Vector2(12, 3.5), Vector2(10, 7.5), Vector2(-10, 7.5)]), Color("fffdf5"))
		"oh":
			c.draw_circle(Vector2(0, 8), 6.5, INK)
			c.draw_circle(Vector2(0, 9.5), 3.6, Color("d2415c"))
		"sick":
			c.draw_polyline(PackedVector2Array([Vector2(-11, 8), Vector2(-6, 5), Vector2(0, 9), Vector2(6, 5), Vector2(11, 8)]), INK, 3.0)
		"worry":
			c.draw_polyline(PackedVector2Array([Vector2(-8, 10), Vector2(-3, 6), Vector2(3, 6), Vector2(8, 10)]), INK, 3.0)
		_:
			c.draw_polyline(PackedVector2Array([Vector2(-12, 3), Vector2(-6, 8), Vector2(0, 10), Vector2(6, 8), Vector2(12, 3)]), lip, 3.4)
	c.draw_set_transform(Vector2.ZERO)

## The foot of the kite, where the tail is tied.
static func foot(p: Vector2, a: float) -> Vector2:
	return p + Vector2(-sin(a), cos(a)) * 50.0

## The tail: strips of plastic bag tied along a thread, each one flutters.
static func tail(c: CanvasItem, chain: Array, who: int, t: float, wild: float) -> void:
	var tone: Array = PAPER[who]
	var line := PackedVector2Array(chain)
	var strips := PackedVector2Array()
	var inks := PackedVector2Array()
	var cols := PackedColorArray()
	var n := chain.size()
	for i in range(1, n):
		var q: Vector2 = chain[i]
		var before: Vector2 = chain[i - 1]
		var way := q - before
		if way.length_squared() < 0.01:
			continue
		way = way.normalized()
		var side := way.orthogonal()
		for half in 2:
			var at := q if half == 0 else (q + before) * 0.5
			var k := i * 2 + half
			var open := 0.75 + 0.35 * sin(t * (0.5 + 0.5 * wild) + k * 1.9)
			var long := 14.0 - 4.5 * i / n
			for s in [-1.0, 1.0]:
				var tip: Vector2 = at + (way * (0.75 + 0.3 * wild) + side * s * open).normalized() * long
				strips.append(at)
				strips.append(tip)
				inks.append(at - way)
				inks.append(tip + (tip - at) * 0.16)
				cols.append(tone[1] if k % 3 == 0 else tone[0] if k % 3 == 1 else tone[1].lerp(Color.WHITE, 0.5))
	if inks.is_empty():
		return
	c.draw_multiline(inks, INK, 7.0)
	c.draw_polyline(line, INK, 3.0)
	c.draw_multiline_colors(strips, cols, 3.8)

## The thread: a real curve. glow > 0 when somebody is about to cut it.
static func thread(c: CanvasItem, pts: PackedVector2Array, col: Color, tight: float, glow := 0.0) -> void:
	if pts.size() < 2:
		return
	if glow > 0.0:
		c.draw_polyline(pts, Color(1.0, 0.98, 0.8, 0.5 * glow), 10.0, true)
	c.draw_polyline(pts, INK, 4.2, true)
	c.draw_polyline(pts, col.lerp(Color.WHITE, 0.45 + 0.35 * tight), 1.9, true)

## Scissors that open and close, in a paper disc of the colour of the attacker. bite 0..1 = closing
static func scissors(c: CanvasItem, at: Vector2, who: int, open: float, size: float) -> void:
	if size < 0.05:
		return
	var tone: Array = PAPER[who]
	c.draw_set_transform(at, 0.0, Vector2(size, size))
	c.draw_circle(Vector2.ZERO, 22.0, INK)
	c.draw_circle(Vector2.ZERO, 19.0, tone[0])
	c.draw_arc(Vector2.ZERO, 16.0, PI * 1.05, PI * 1.6, 8, tone[1], 3.0)
	for side in [-1.0, 1.0]:
		c.draw_set_transform(at, side * (0.12 + 0.5 * open), Vector2(size, size))
		c.draw_colored_polygon(PackedVector2Array([Vector2(-3.4, 2), Vector2(0, -16), Vector2(3.4, 2)]), INK)
		c.draw_colored_polygon(PackedVector2Array([Vector2(-1.7, 1), Vector2(0, -12.5), Vector2(1.7, 1)]), Color("f4f7ff"))
		c.draw_arc(Vector2(0, 8.5), 4.6, 0.0, TAU, 12, INK, 5.4)
		c.draw_arc(Vector2(0, 8.5), 4.6, 0.0, TAU, 12, Color("ffd9e4") if side < 0.0 else Color("fff6d8"), 2.6)
	c.draw_set_transform(Vector2.ZERO)

## A captured kite pinned on the wall: x = middle, y = top.
static func trophy(c: CanvasItem, x: float, y: float, who: int, age: float, wind: float, t: float) -> void:
	if age < 0.0:
		return
	var k := Ink.ease_by(clampf(age / 14.0, 0.0, 1.0), "over")
	if k < 0.05:
		return
	var tone: Array = PAPER[who]
	var swing := -wind * 0.4 + sin(t * 0.13 + x) * (0.05 + 0.12 * absf(wind))
	var xf := Transform2D(swing, Vector2(k, k), 0.0, Vector2(x, y))
	c.draw_colored_polygon(xf * PackedVector2Array([Vector2(0, 0), Vector2(11, 7), Vector2(9, 21), Vector2(0, 31), Vector2(-9, 21), Vector2(-11, 7)]), tone[0])
	c.draw_colored_polygon(xf * PackedVector2Array([Vector2(0, 0), Vector2(11, 7), Vector2(-11, 7)]), tone[1])
	c.draw_colored_polygon(xf * PackedVector2Array([Vector2(9, 21), Vector2(0, 31), Vector2(-9, 21)]), tone[2])
	c.draw_polyline(xf * PackedVector2Array([Vector2(0, 0), Vector2(11, 7), Vector2(9, 21), Vector2(0, 31), Vector2(-9, 21), Vector2(-11, 7), Vector2(0, 0), Vector2(11, 7)]), INK, 2.4)
	c.draw_polyline(xf * PackedVector2Array([Vector2(0, 31), Vector2(3 - wind * 4, 36), Vector2(-2 - wind * 9, 41)]), INK, 2.4)
	c.draw_circle(xf * Vector2(0, 1), 2.6, INK)
