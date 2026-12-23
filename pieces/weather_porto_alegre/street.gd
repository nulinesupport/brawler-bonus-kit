extends RefCounted
## The things that stand and hang in the street: the cast iron lamp, its light, the nest of the ovenbird on it, the boughs in flower.
## Formulas of constants and arguments only. What is built once is kept by the piece as a picture book, never as state.
const INK := Color("1b1020")
const IRON := Color("3d4a5c")
const IRON_DARK := Color("28304a")
const IRON_WARM := Color("d98a6c")     # the last sun on the left edge
const AMBER := Color("ffc266")
const HOOK := Vector2(58, -286)        # where the lantern hangs, from the foot of the post
const HANG := 36.0                     # from the hook to the flame

# ---------------------------------------------------------------- the post

## Half width and height of the turned iron, from the floor up.
const PROFILE := [[17, 0], [17, -7], [13.5, -10], [13.5, -20], [10, -25], [11, -31], [8, -44], [6, -58], [8.5, -61], [8.5, -66], [5, -70],
	[4.4, -150], [7, -154], [7, -160], [4.2, -164], [3.8, -250], [6.4, -254], [6.4, -260], [3.6, -264], [3.2, -286], [5, -289], [4.6, -294], [2.4, -298], [1.2, -312]]

static func _turned(grow: float, from: float, to: float) -> PackedVector2Array:
	var left := PackedVector2Array()
	var right := PackedVector2Array()
	for q in PROFILE:
		var w: float = q[0] + grow
		left.append(Vector2(-w if from < 0.0 else from * w, q[1]))
		right.append(Vector2(w * to, q[1]))
	if grow > 0.0:
		left[left.size() - 1].y -= grow
		right[right.size() - 1].y -= grow
	right.reverse()
	left.append_array(right)
	return left

static func thread(p: PackedVector2Array, per := 5) -> PackedVector2Array:
	var out := PackedVector2Array()
	var n := p.size()
	for i in n - 1:
		var a := p[maxi(i - 1, 0)]
		var b := p[i]
		var d := p[i + 1]
		var e := p[mini(i + 2, n - 1)]
		for k in per:
			out.append(b.cubic_interpolate(d, a, e, float(k) / per))
	out.append(p[n - 1])
	return out

static func tapered(line: PackedVector2Array, a: float, b: float) -> PackedVector2Array:
	var left := PackedVector2Array()
	var right := PackedVector2Array()
	var n := line.size()
	for i in n:
		var side := (line[mini(i + 1, n - 1)] - line[maxi(i - 1, 0)]).normalized().orthogonal() * lerpf(a, b, float(i) / (n - 1))
		left.append(line[i] + side)
		right.append(line[i] - side)
	right.reverse()
	left.append_array(right)
	return left

static func post_book() -> Dictionary:
	var arm := thread(PackedVector2Array([Vector2(0, -262), Vector2(5, -292), Vector2(24, -310), Vector2(46, -306), Vector2(58, -290)]))
	var curl := thread(PackedVector2Array([Vector2(2, -222), Vector2(24, -236), Vector2(37, -262), Vector2(29, -280), Vector2(16, -272), Vector2(20, -260), Vector2(27, -264)]), 4)
	return {"ink": _turned(2.4, -1.0, 1.0), "body": _turned(0.0, -1.0, 1.0), "shade": _turned(0.0, 0.25, 1.0), "rim": _rim(),
		"arm": arm, "arm_ink": tapered(arm, 6.4, 4.8), "arm_body": tapered(arm, 4.0, 2.4), "curl": curl}

static func _rim() -> PackedVector2Array:
	var out := PackedVector2Array()
	for i in PROFILE.size() - 2:
		out.append(Vector2(-PROFILE[i][0] * 0.62, PROFILE[i][1]))
	return out

static func post(c: CanvasItem, book: Dictionary, at: Vector2, power: float) -> void:
	c.draw_set_transform(at)
	c.draw_polyline(book.curl, INK, 6.6)
	c.draw_colored_polygon(book.arm_ink, INK)
	c.draw_colored_polygon(book.ink, INK)
	c.draw_polyline(book.curl, IRON, 2.8)
	c.draw_colored_polygon(book.arm_body, IRON)
	c.draw_colored_polygon(book.body, IRON)
	c.draw_colored_polygon(book.shade, IRON_DARK)
	c.draw_polyline(book.rim, IRON_WARM, 1.8)
	for y in [-8.5, -28.0, -63.5, -157.0, -257.0]:
		c.draw_line(Vector2(-6, y), Vector2(7, y), INK, 1.4)
	for x in [-3.0, 1.0]:                         # flutes of the foot
		c.draw_line(Vector2(x * 1.4, -34), Vector2(x, -56), INK, 1.2)
	if power > 0.05:                              # its own light runs along the iron that faces it
		var lit := Color(AMBER, 0.85 * minf(power, 1.0))
		c.draw_line(Vector2(3.0, -166), Vector2(2.6, -248), lit, 1.6)
		c.draw_line(Vector2(3.6, -72), Vector2(3.4, -148), Color(lit, lit.a * 0.6), 1.6)
		c.draw_polyline(book.curl, Color(lit, lit.a * 0.75), 1.4)
	c.draw_set_transform(Vector2.ZERO)

# ---------------------------------------------------------------- the lantern, hanging from its hook

const ROOF := [Vector2(-4, 7), Vector2(4, 7), Vector2(6, 12), Vector2(17, 19), Vector2(19, 24), Vector2(-19, 24), Vector2(-17, 19), Vector2(-6, 12)]
const GLASS := [Vector2(-14.5, 24), Vector2(14.5, 24), Vector2(8.5, 55), Vector2(-8.5, 55)]
const FOOT := [Vector2(-10.5, 54), Vector2(10.5, 54), Vector2(8, 60), Vector2(3, 62), Vector2(0, 68), Vector2(-3, 62), Vector2(-8, 60)]

static func lantern(c: CanvasItem, at: Vector2, lean: float, power: float, ember: float) -> void:
	c.draw_set_transform(at + HOOK, lean)
	c.draw_line(Vector2(0, -3), Vector2(0, 9), INK, 5.0)
	c.draw_line(Vector2(0, -3), Vector2(0, 9), IRON, 2.0)
	var p := clampf(power, 0.0, 1.0)
	var glass := PackedVector2Array(GLASS)
	var off_top := Color("8d86b4")
	var off_low := Color("4d4778")
	var top := off_top.lerp(Color("ffbe57"), p)
	var low := off_low.lerp(Color("fff0b4"), p)
	c.draw_polygon(glass, PackedColorArray([top, top.darkened(0.15 * (1.0 - p)), low, low]))
	if p < 0.6:                                   # the sky of the evening in the cold glass
		c.draw_colored_polygon(PackedVector2Array([Vector2(-11, 27), Vector2(-5, 27), Vector2(-7, 46), Vector2(-8.6, 46)]), Color(1.0, 0.78, 0.74, 0.55 * (1.0 - p / 0.6)))
	var core := Color("7a3c50").lerp(Color("ff7a3c"), ember).lerp(Color("fffbe8"), p)
	c.draw_ellipse(Vector2(0, 39), 4.4 + 2.6 * p, 7.0 + 3.0 * p, core)
	c.draw_line(Vector2(0, 26), Vector2(0, 34), INK, 2.4)
	var frame := glass.duplicate()
	frame.append(glass[0])
	c.draw_polyline(frame, INK, 2.8)
	c.draw_line(Vector2(-5, 24), Vector2(-3, 55), INK, 1.5)
	c.draw_line(Vector2(5, 24), Vector2(3, 55), INK, 1.5)
	for piece in [ROOF, FOOT]:
		var q := PackedVector2Array(piece)
		c.draw_colored_polygon(q, IRON)
		q.append(q[0])
		q.append(q[1])
		c.draw_polyline(q, INK, 2.6)
	c.draw_line(Vector2(-14, 19.5), Vector2(-5, 13), IRON_WARM, 1.8)
	c.draw_line(Vector2(-15, 22.4), Vector2(15, 22.4), IRON_DARK.lerp(AMBER, 0.9 * p), 1.6)
	c.draw_set_transform(Vector2.ZERO)

## Where the flame is.
static func flame_at(at: Vector2, lean: float) -> Vector2:
	return at + HOOK + Vector2(0, HANG).rotated(lean)

# ---------------------------------------------------------------- light, made of triangles whose corners fade

static func halo(c: CanvasItem, at: Vector2, r: float, squash: float, col: Color, centre: float, middle: float, parts := 9) -> void:
	var a := Color(col, centre)
	var b := Color(col, middle)
	var z := Color(col, 0.0)
	var inner := PackedColorArray([a, b, b, b])
	var outer := PackedColorArray([b, z, z, b])
	var size := Vector2(r, r * squash)
	var none := PackedVector2Array()
	for i in parts:
		var p0 := Vector2.from_angle(TAU * i / parts) * size
		var p1 := Vector2.from_angle(TAU * (i + 0.5) / parts) * size
		var p2 := Vector2.from_angle(TAU * (i + 1) / parts) * size
		c.draw_primitive(PackedVector2Array([at, at + p0 * 0.5, at + p1 * 0.5, at + p2 * 0.5]), inner, none)
		c.draw_primitive(PackedVector2Array([at + p0 * 0.5, at + p0, at + p1, at + p1 * 0.5]), outer, none)
		c.draw_primitive(PackedVector2Array([at + p1 * 0.5, at + p1, at + p2, at + p2 * 0.5]), outer, none)

## The beam from the lantern to the floor: full in the middle, nothing at its edges.
static func beam(c: CanvasItem, from: Vector2, to: Vector2, half: float, power: float) -> void:
	var none := PackedVector2Array()
	for k in 2:
		var wide: float = [1.0, 0.55][k]
		var a := Color(1.0, 0.82, 0.5, [0.24, 0.16][k] * power)
		var b := Color(1.0, 0.8, 0.5, [0.07, 0.03][k] * power)
		var z := Color(1.0, 0.8, 0.5, 0.0)
		for side in [-1.0, 1.0]:
			c.draw_primitive(PackedVector2Array([from, from + Vector2(9.0 * side, 0), to + Vector2(half * wide * side, 0), to]), PackedColorArray([a, z, z, b]), none)

# ---------------------------------------------------------------- the nest of the ovenbird: a clay oven on the arm, with somebody at home

const CLAY := Color("b0704e")

## out 0 = inside, 1 = looks out. look -1 or 1. blink 1 = eye shut.
static func nest(c: CanvasItem, at: Vector2, out: float, look: float, blink: bool, power: float) -> void:
	c.draw_set_transform(at)
	var dome := PackedVector2Array([Vector2(-20, 1), Vector2(-22, -9), Vector2(-17, -21), Vector2(-6, -28), Vector2(7, -27), Vector2(18, -19), Vector2(21, -8), Vector2(19, 2), Vector2(4, 4)])
	c.draw_colored_polygon(dome, CLAY.darkened(0.28))
	c.draw_colored_polygon(PackedVector2Array([Vector2(-18, -1), Vector2(-20, -9), Vector2(-15, -20), Vector2(-5, -26), Vector2(6, -25), Vector2(10, -20), Vector2(-2, -20), Vector2(-9, -12), Vector2(-9, -1)]), CLAY)
	c.draw_polyline(PackedVector2Array([Vector2(-16, -16), Vector2(-6, -24), Vector2(4, -24)]), Color("e8a678"), 2.0)
	c.draw_multiline(PackedVector2Array([Vector2(-15, -8), Vector2(-11, -9), Vector2(-13, -3), Vector2(-9, -4), Vector2(14, -14), Vector2(17, -11), Vector2(8, -22), Vector2(12, -20)]), CLAY.darkened(0.5), 1.4)
	if power > 0.05:
		c.draw_polyline(PackedVector2Array([Vector2(12, -21), Vector2(19, -13), Vector2(20, -3)]), Color(AMBER, 0.8 * minf(power, 1.0)), 2.0)
	dome.append(dome[0])
	dome.append(dome[1])
	c.draw_polyline(dome, INK, 2.6)
	c.draw_ellipse(Vector2(3, -9), 8.5, 9.5, INK)
	if out > 0.04:
		var h := Vector2(3.0 + (3.0 + 5.0 * out) * look * out, -8.0 - 2.5 * out)
		var r := 6.6 * (0.7 + 0.3 * out)
		c.draw_ellipse(h + Vector2(-1.5 * look, 6), 6.6, 5.4, INK)
		c.draw_ellipse(h + Vector2(-1.5 * look, 6), 4.8, 3.8, Color("f0d2a8"))   # pale throat
		c.draw_colored_polygon(PackedVector2Array([h + Vector2(4.5 * look, -2.5), h + Vector2(13.5 * look, 1.4), h + Vector2(4.5 * look, 3)]), INK)
		c.draw_circle(h, r + 1.7, INK)
		c.draw_circle(h, r, Color("a85f38"))
		c.draw_circle(h + Vector2(-1.5, -2), r * 0.55, Color("cf8350"))
		if blink:
			c.draw_line(h + Vector2(1.0 * look, -0.5), h + Vector2(4.4 * look, -0.5), INK, 1.4)
		else:
			c.draw_circle(h + Vector2(2.4 * look, -1), 2.1, Color("fff4dc"))
			c.draw_circle(h + Vector2(2.9 * look, -1), 1.3, INK)
	c.draw_set_transform(Vector2.ZERO)

# ---------------------------------------------------------------- boughs of jacaranda above us

static func dice(n: int) -> float:
	var v := (n * 374761393 + 668265263) & 0x7fffffff
	v = ((v ^ (v >> 13)) * 1274126177) & 0x7fffffff
	return float((v ^ (v >> 16)) % 10007) / 10006.0

const BOUGHS := [
	[[-30, -36], [40, -6], [118, 6], [196, 0], [262, 20]],
	[[60, -40], [20, -10], [-46, 6], [-120, 4], [-170, 24]],
	[[-10, -40], [26, -14], [84, -2], [150, 14]]]

static func bough_book() -> Array:
	var out := []
	for b in BOUGHS.size():
		var spine := PackedVector2Array()
		for p in BOUGHS[b]:
			spine.append(Vector2(p[0], p[1]))
		var line := thread(spine, 4)
		var one := {"ink": tapered(line, 9.5 if b < 2 else 7.5, 3.0), "wood": tapered(line, 7.0 if b < 2 else 5.2, 1.4), "lit": PackedVector2Array(), "bunches": [], "twigs": []}
		for i in line.size() - 1:
			one.lit.append(line[i] + Vector2(-1.0, -3.2 * (1.0 - float(i) / line.size())))
		var many := 6 if b < 2 else 4
		for i in many:
			var root := line[int(lerpf(3.0, line.size() - 1.0, (i + 0.4 * dice(b * 50 + i)) / (many - 0.6)))]
			one.bunches.append(_bunch(root, b * 100 + i * 17, 0.8 + 0.45 * dice(b * 70 + i)))
		out.append(one)
	return out

## One bunch: bells in rows, wide above and narrow below, each a small dark cup with a pale lip.
static func _bunch(root: Vector2, n: int, size: float) -> Dictionary:
	var bells := []
	var spots := []
	var rows := [4, 5, 4, 3, 2, 1]
	for r in rows.size():
		for k in rows[r]:
			var x: float = (k - (rows[r] - 1) * 0.5) * 10.5 + 5.0 * (dice(n + r * 9 + k) - 0.5)
			spots.append(Vector2(x, 5.0 + r * 9.0 + 4.0 * dice(n + r * 9 + k + 60)) * size)
	for i in spots.size():
		var a: float = spots[i].x * 0.022 + 0.5 * (dice(n + i + 200) - 0.5)
		var bell := PackedVector2Array()
		for q in [[-1.6, -7], [1.6, -7], [3.4, 0], [6.6, 4.4], [3.6, 5.2], [2.2, 7.4], [-0.4, 5.6], [-3, 7.2], [-3.8, 5], [-6.6, 4], [-3.4, 0]]:
			bell.append(spots[i] + Vector2(q[0], q[1]).rotated(-a) * size)
		var tone := 0.55 * dice(n + i + 300) + 0.55 * (1.0 - spots[i].y / 62.0) - spots[i].x * 0.007
		bells.append([bell, clampf(tone, 0.0, 1.0)])
	var middle := Vector2(0, 24) * size
	var outline := PackedVector2Array()
	for i in 34:
		var dir := Vector2.from_angle(TAU * i / 34)
		var far := 10.0
		for b in bells:
			for p: Vector2 in b[0]:
				var v: Vector2 = p - middle
				var along := v.dot(dir)
				if along > 0.0 and absf(v.cross(dir)) < 3.4:
					far = maxf(far, along)
		outline.append(middle + dir * (far + 2.2))
	var leaf := PackedVector2Array()
	if dice(n + 7) < 0.6:
		var way := -1.0 if dice(n + 8) < 0.5 else 1.0
		for i in 9:
			var q := Vector2(way * (6.0 + i * 5.2), -4.0 + 0.14 * i * i + 0.4 * i)
			for s in [-1.0, 1.0]:
				leaf.append(q)
				leaf.append(q + Vector2(way * 3.0, s * (8.0 - 0.7 * i)))
	return {"root": root, "outline": outline, "bells": bells, "leaf": leaf, "late": dice(n + 11)}

## lean: the bough. hang: the bunches, which come later than the wood.
static func bough(c: CanvasItem, one: Dictionary, at: Vector2, lean: float, hang: float, clock: float, plain: bool) -> void:
	c.draw_set_transform(at, lean)
	for b in one.bunches:
		if not b.leaf.is_empty() and not plain:
			c.draw_set_transform(at + b.root.rotated(lean), lean + hang * 0.6)
			c.draw_multiline(b.leaf, INK, 4.4)
			c.draw_multiline(b.leaf, Color("5f7d55"), 2.2)
	c.draw_set_transform(at, lean)
	c.draw_colored_polygon(one.ink, INK)
	c.draw_colored_polygon(one.wood, Color("5b4152"))
	c.draw_polyline(one.lit, Color("a77a74"), 2.0)
	for b in one.bunches:
		var swing: float = lean + hang * (0.8 + 0.5 * b.late) + 0.035 * sin(clock * 0.031 + b.late * 9.0)
		c.draw_set_transform(at + b.root.rotated(lean), swing)
		c.draw_colored_polygon(b.outline, Color("241340"))
		if plain:
			c.draw_set_transform(at + b.root.rotated(lean) + Vector2(0, 1.5), swing, Vector2(0.88, 0.92))
			c.draw_colored_polygon(b.outline, Color("6a4db4"))
			for i in range(0, b.bells.size(), 4):
				c.draw_colored_polygon(b.bells[i][0], Color("b49af0"))
			continue
		for q in b.bells:
			var k: float = q[1]
			c.draw_colored_polygon(q[0], Color("5a3fa6").lerp(Color("8f73dc"), k * 2.0) if k < 0.5 else Color("8f73dc").lerp(Color("d3b6f7"), k * 2.0 - 1.0))
	c.draw_set_transform(Vector2.ZERO)
