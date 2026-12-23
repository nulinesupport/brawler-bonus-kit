extends RefCounted
## Bodies: the stand-in fighter of the kit with the poses this game needs, the caramel dog, the children behind the wall.
const Ink := preload("res://pieces/kite_duel/ink.gd")
const INK := Color("1b1020")
const CLOTH := [Color("21b8a6"), Color("ff8a3c")]
const TRIM := [Color("ffe36b"), Color("fff1d6")]
const SKIN := Color("d9a074")
const FUR := Color("d98f48")
const FUR_DARK := Color("a85f34")
const FUR_LIGHT := Color("f6cf94")

# ---------------------------------------------------------------- the fighter: x forward, y up, feet at 0

static func stand() -> Dictionary:
	return {"hip": Vector2(-2, 86), "chest": Vector2(3, 134), "head": Vector2(9, 163), "hand_a": Vector2(34, 128), "hand_b": Vector2(24, 116),
		"foot_a": Vector2(20, 7), "foot_b": Vector2(-22, 7)}

## The pose a man goes to now. st: hold, wind, pull, run, jump, jolt, hat, joy, hang, fall, sit, cheer, call
static func pose(st: String, t: float, clock: float, swing: float) -> Dictionary:
	var p := stand()
	var breath := sin(clock * 0.09) * 1.5
	match st:
		"hold":   # leaning back a little on the line, one hand up, the can of thread in the other
			var tug := maxf(sin(clock * 0.11), 0.0) * 6.0
			p = {"hip": Vector2(-4, 85), "chest": Vector2(-4, 133 + breath), "head": Vector2(-2, 163 + breath), "hand_a": Vector2(34 - tug, 176 - tug * 1.6 + breath), "hand_b": Vector2(28, 122 + breath),
				"foot_a": Vector2(22, 7), "foot_b": Vector2(-24, 7)}
		"wind":   # stretches up before the pull
			p = {"hip": Vector2(4, 90), "chest": Vector2(10, 140), "head": Vector2(12, 170), "hand_a": Vector2(44, 206), "hand_b": Vector2(36, 158), "foot_a": Vector2(18, 7), "foot_b": Vector2(-20, 14)}
		"pull":   # the whole weight on the line
			p = {"hip": Vector2(-20, 68), "chest": Vector2(-32, 112), "head": Vector2(-38, 141), "hand_a": Vector2(2, 124), "hand_b": Vector2(6, 104), "foot_a": Vector2(34, 7), "foot_b": Vector2(-20, 7)}
		"run":
			var a := t * 0.27
			p.foot_a = Vector2(cos(a) * 32, 7 + maxf(-sin(a), 0.0) * 22)
			p.foot_b = Vector2(-cos(a) * 32, 7 + maxf(sin(a), 0.0) * 22)
			p.hip = Vector2(0, 84 + absf(sin(a)) * 6)
			p.chest = Vector2(10, 132 + absf(sin(a - 0.3)) * 6)
			p.head = Vector2(15, 161 + absf(sin(a - 0.6)) * 6)
			p.hand_a = Vector2(34 + 5 * sin(a), 190 + 6 * cos(a))
			p.hand_b = Vector2(6 - 5 * sin(a), 194 - 6 * cos(a))
		"jump":
			p = {"hip": Vector2(0, 92), "chest": Vector2(5, 142), "head": Vector2(8, 171), "hand_a": Vector2(28, 212), "hand_b": Vector2(-4, 210), "foot_a": Vector2(16, 34), "foot_b": Vector2(-18, 20)}
		"jolt":   # the thread went slack in his hands
			p = {"hip": Vector2(-14, 80), "chest": Vector2(-26, 124), "head": Vector2(-34, 152), "hand_a": Vector2(-2, 190), "hand_b": Vector2(-58, 160), "foot_a": Vector2(26, 20), "foot_b": Vector2(-20, 7)}
		"hat":    # a kite on the head: he cannot see
			var g := sin(t * 0.3)
			p = {"hip": Vector2(-2 + g * 3, 82), "chest": Vector2(2 - g * 4, 128), "head": Vector2(4 - g * 6, 156), "hand_a": Vector2(48 + 8 * g, 146 + 16 * cos(t * 0.3)), "hand_b": Vector2(-44 + 8 * g, 146 - 16 * cos(t * 0.3)),
				"foot_a": Vector2(20, 7 + maxf(g, 0.0) * 10), "foot_b": Vector2(-20, 7 + maxf(-g, 0.0) * 10)}
		"joy":
			var hop := absf(sin(t * 0.16)) * 14.0
			p = {"hip": Vector2(0, 86 + hop), "chest": Vector2(3, 136 + hop), "head": Vector2(5, 165 + hop), "hand_a": Vector2(28, 208 + hop), "hand_b": Vector2(-20, 204 + hop), "foot_a": Vector2(18, 7 + hop), "foot_b": Vector2(-18, 7 + hop)}
		"hang":   # the wind has him: both hands on the line, legs kick
			var k := sin(clock * 0.34)
			var w := -swing * 26.0
			p = {"hip": Vector2(-8 + w * 0.55, 96), "chest": Vector2(2 + w * 0.2, 144), "head": Vector2(8 + w * 0.1, 172), "hand_a": Vector2(20, 210), "hand_b": Vector2(8, 204),
				"foot_a": Vector2(10 + w + 24 * k, 20 + 14 * maxf(k, 0.0)), "foot_b": Vector2(-14 + w - 24 * k, 18 + 14 * maxf(-k, 0.0))}
		"fall":
			var k := sin(clock * 0.6)
			p = {"hip": Vector2(-6, 60), "chest": Vector2(-18, 104), "head": Vector2(-24, 133), "hand_a": Vector2(34, 150 + 16 * k), "hand_b": Vector2(-62, 146 - 16 * k), "foot_a": Vector2(44, 58 + 8 * k), "foot_b": Vector2(34, 40 - 8 * k)}
		"sit":
			p = {"hip": Vector2(-6, 17), "chest": Vector2(-16, 62 + breath), "head": Vector2(-12, 92 + breath), "hand_a": Vector2(20, 26), "hand_b": Vector2(-46, 9), "foot_a": Vector2(68, 9), "foot_b": Vector2(56, 14)}
		"cheer":
			var hop := absf(sin(t * 0.13)) * 16.0
			var w := sin(t * 0.26) * 7.0
			p = {"hip": Vector2(-1, 86 + hop), "chest": Vector2(2, 136 + hop), "head": Vector2(4, 165 + hop), "hand_a": Vector2(34 + w, 204 + hop), "hand_b": Vector2(-30 + w, 200 + hop), "foot_a": Vector2(20, 7 + hop), "foot_b": Vector2(-20, 7 + hop)}
		"call":   # shouts after the dog
			var k := sin(t * 0.4)
			p = {"hip": Vector2(2, 84), "chest": Vector2(12, 130), "head": Vector2(20, 158), "hand_a": Vector2(56, 176 + 14 * k), "hand_b": Vector2(-28, 104), "foot_a": Vector2(28, 7), "foot_b": Vector2(-24, 7)}
	return p

static func _v(p: Vector2) -> Vector2:
	return Vector2(p.x, -p.y)

static func _cone(a: Vector2, b: Vector2, ra: float, rb: float) -> PackedVector2Array:
	var n := (b - a).orthogonal().normalized()
	return PackedVector2Array([a + n * ra, b + n * rb, b - n * rb, a - n * ra])

static func limb(c: CanvasItem, a: Vector2, b: Vector2, ra: float, rb: float, col: Color, outline := 3.0) -> void:
	if a.distance_squared_to(b) < 0.25:
		disc(c, a, ra, col)
		return
	c.draw_circle(a, ra + outline, INK)
	c.draw_circle(b, rb + outline, INK)
	c.draw_colored_polygon(_cone(a, b, ra + outline, rb + outline), INK)
	c.draw_circle(a, ra, col)
	c.draw_circle(b, rb, col)
	c.draw_colored_polygon(_cone(a, b, ra, rb), col)
	c.draw_line(a + Vector2(-0.3, -0.4) * ra, b + Vector2(-0.3, -0.4) * rb, col.lightened(0.28), minf(ra, rb) * 0.5)

static func disc(c: CanvasItem, at: Vector2, r: float, col: Color) -> void:
	c.draw_circle(at, r + 3.0, INK)
	c.draw_circle(at, r, col)
	c.draw_circle(at + Vector2(-0.28, -0.32) * r, r * 0.42, col.lightened(0.25))

static func joint(a: Vector2, b: Vector2, len1: float, len2: float, bend: float) -> Vector2:
	var d := b - a
	var dist := clampf(d.length(), absf(len1 - len2) + 0.01, len1 + len2 - 0.01)
	var along := (len1 * len1 - len2 * len2 + dist * dist) / (2.0 * dist)
	var side := sqrt(maxf(len1 * len1 - along * along, 0.0))
	var u := d.normalized()
	return a + u * along + u.orthogonal() * side * bend

## The hand that holds the line, on the screen.
static func hand(at: Vector2, dir: int, p: Dictionary) -> Vector2:
	var q: Vector2 = p.hand_a
	return at + Vector2(q.x * dir, -q.y)

## face: "calm", "wow", "grin", "ouch"; can = the tin with the thread in the second hand
static func man(c: CanvasItem, at: Vector2, dir: int, slot: int, p: Dictionary, face: String, clock: float, wind: float, can: bool, spin: float) -> void:
	var cloth: Color = CLOTH[slot]
	var trim: Color = TRIM[slot]
	var dark := cloth.darkened(0.35)
	c.draw_set_transform(at, 0.0, Vector2(dir, 1))
	var hip := _v(p.hip)
	var chest := _v(p.chest)
	var head := _v(p.head)
	var hand_a := _v(p.hand_a)
	var hand_b := _v(p.hand_b)
	var foot_a := _v(p.foot_a)
	var foot_b := _v(p.foot_b)
	var elbow_b := joint(chest + Vector2(-9, 3), hand_b, 38, 38, -1 if hand_b.x > chest.x - 14.0 else 1)
	limb(c, chest + Vector2(-9, 3), elbow_b, 9, 8, SKIN.darkened(0.18))
	limb(c, elbow_b, hand_b, 8, 7, SKIN.darkened(0.18))
	if can:
		_can(c, hand_b + Vector2(3, -2), spin, trim)
	disc(c, hand_b, 9.5, SKIN.darkened(0.12))
	var knee_b := joint(hip + Vector2(-7, 0), foot_b, 43, 43, 1)
	limb(c, hip + Vector2(-7, 0), knee_b, 14, 11, dark.darkened(0.2))
	limb(c, knee_b, foot_b, 11, 8, dark.darkened(0.2))
	limb(c, foot_b, foot_b + Vector2(13, 1), 8, 6, trim.darkened(0.25))
	var knee_a := joint(hip + Vector2(6, 0), foot_a, 43, 43, 1)
	limb(c, hip + Vector2(6, 0), knee_a, 15, 12, dark)
	limb(c, knee_a, foot_a, 12, 8, dark)
	limb(c, foot_a, foot_a + Vector2(14, 1), 8, 6, trim)
	limb(c, hip, chest, 16, 21, cloth)
	c.draw_line(hip + Vector2(-15, -5), hip + Vector2(15, -5), trim, 6)
	var blow := wind * dir * 26.0
	var wave := sin(clock * 0.25) * (5.0 + 4.0 * absf(wind))
	for i in 2:
		var knot := head + Vector2(-15, -5)
		var ends := PackedVector2Array([knot, knot + Vector2(-13 + blow * 0.5, 5 + i * 6 - wave * 0.4 - absf(blow) * 0.1), knot + Vector2(-26 + blow, 10 + i * 9 - wave - absf(blow) * 0.3)])
		c.draw_polyline(ends, INK, 8)
		c.draw_polyline(ends, trim, 4)
	limb(c, chest + Vector2(2, -12), head, 7, 7, SKIN)
	disc(c, head, 17, SKIN)
	c.draw_line(head + Vector2(-17, -5), head + Vector2(17, -7), trim, 7)
	match face:
		"ouch":
			for e in [4.0, 12.0]:
				c.draw_line(head + Vector2(e - 2.5, 0), head + Vector2(e + 2.5, 4), INK, 2.2)
				c.draw_line(head + Vector2(e - 2.5, 4), head + Vector2(e + 2.5, 0), INK, 2.2)
			c.draw_polyline(PackedVector2Array([head + Vector2(3, 11), head + Vector2(6, 9), head + Vector2(9, 11), head + Vector2(12, 9)]), INK, 2.0)
		"wow":
			for e in [4.0, 12.0]:
				c.draw_circle(head + Vector2(e, 1), 3.6, Color.WHITE)
				c.draw_circle(head + Vector2(e + 0.8, 0.2), 1.9, INK)
			c.draw_circle(head + Vector2(8, 10), 3.6, INK)
		"grin":
			for e in [4.0, 12.0]:
				c.draw_polyline(PackedVector2Array([head + Vector2(e - 2.5, 2), head + Vector2(e, -0.5), head + Vector2(e + 2.5, 2)]), INK, 2.2)
			c.draw_colored_polygon(PackedVector2Array([head + Vector2(2, 6), head + Vector2(14, 5), head + Vector2(10, 12), head + Vector2(5, 12)]), INK)
			c.draw_line(head + Vector2(4, 7), head + Vector2(12, 6.4), Color.WHITE, 2.0)
		_:
			for e in [5.0, 12.0]:
				c.draw_circle(head + Vector2(e, 0.6), 2.3, INK)
			c.draw_line(head + Vector2(5, 9), head + Vector2(12, 8), INK, 2.2)
	var elbow_a := joint(chest + Vector2(7, 3), hand_a, 40, 40, 1 if hand_a.y < chest.y - 30.0 else -1)
	limb(c, chest + Vector2(7, 3), elbow_a, 10, 9, SKIN)
	limb(c, elbow_a, hand_a, 9, 8, SKIN)
	disc(c, hand_a, 10, SKIN)
	for i in 3:
		c.draw_line(hand_a + Vector2(-5 + i * 4.5, -7), hand_a + Vector2(-4 + i * 4.5, -1), INK, 1.6)
	c.draw_set_transform(Vector2.ZERO)

## The old milk tin with the thread wound around it.
static func _can(c: CanvasItem, at: Vector2, spin: float, col: Color) -> void:
	c.draw_colored_polygon(PackedVector2Array([at + Vector2(-13, -14), at + Vector2(13, -14), at + Vector2(12, 14), at + Vector2(-12, 14)]), INK)
	c.draw_colored_polygon(PackedVector2Array([at + Vector2(-10, -11), at + Vector2(10, -11), at + Vector2(9, 11), at + Vector2(-9, 11)]), Color("b9c0d6"))
	c.draw_line(at + Vector2(-6, -11), at + Vector2(-5, 11), Color.WHITE, 3.0)
	for i in 4:
		var y := -7.0 + i * 4.6
		c.draw_line(at + Vector2(-11, y + sin(spin + i) * 1.5), at + Vector2(11, y - sin(spin + i) * 1.5), col, 3.0)
		c.draw_line(at + Vector2(-11, y + 2.0 + sin(spin + i) * 1.5), at + Vector2(11, y + 2.0 - sin(spin + i) * 1.5), col.darkened(0.35), 1.2)

# ---------------------------------------------------------------- the caramel dog: x forward, y down, feet at 0

static func _leg(c: CanvasItem, hip: Vector2, paw: Vector2, bend: float, col: Color) -> void:
	var knee := joint(hip, paw, 17, 17, bend)
	Ink.ribbon(c, PackedVector2Array([hip, knee, paw]), 7.0, 3.8, col, 2.6, 0.0, 0.0)
	c.draw_line(paw + Vector2(-2, 1), paw + Vector2(6, 1), INK, 8.5)
	c.draw_line(paw + Vector2(-1, 0.6), paw + Vector2(5, 0.6), FUR_LIGHT, 4.5)

## st: sleep, look, run, fly, hop. Returns where his mouth is (on the screen).
static func dog(c: CanvasItem, at: Vector2, dir: int, st: String, t: float, look: Vector2) -> Vector2:
	var tilt := 0.0
	var up := 0.0
	if st == "run":
		up = absf(sin(t * 0.32)) * 7.0
		tilt = sin(t * 0.64 + 0.6) * 0.09
	elif st == "fly":
		tilt = -0.32 + 0.16 * sin(t * 0.12)
	elif st == "hop":
		up = absf(sin(t * 0.2)) * 26.0
		tilt = -0.12 * cos(t * 0.4)
	var xf := Transform2D(tilt * dir, Vector2(dir, 1), 0.0, at - Vector2(0, up))
	c.draw_set_transform_matrix(xf)
	if st == "sleep":
		_curled(c, t)
		c.draw_set_transform(Vector2.ZERO)
		return at
	var a := t * 0.64
	var f1 := Vector2(20, 0)
	var f2 := Vector2(28, 0)
	var b1 := Vector2(-24, 0)
	var b2 := Vector2(-16, 0)
	if st == "run":   # gallop: all four gather, all four reach
		f1 = Vector2(24 + 24 * cos(a), minf(-10.0 * sin(a), 0.0) - 2.0 + up)
		f2 = Vector2(28 + 24 * cos(a - 0.6), minf(-10.0 * sin(a - 0.6), 0.0) - 2.0 + up)
		b1 = Vector2(-22 - 22 * cos(a + 0.4), minf(-10.0 * sin(a + 0.4 + PI), 0.0) - 2.0 + up)
		b2 = Vector2(-18 - 22 * cos(a - 0.2), minf(-10.0 * sin(a - 0.2 + PI), 0.0) - 2.0 + up)
	elif st == "fly":   # swims in the air
		f1 = Vector2(26 + 14 * cos(t * 0.5), -14 + 8 * sin(t * 0.5))
		f2 = Vector2(30 + 14 * cos(t * 0.5 + PI), -14 + 8 * sin(t * 0.5 + PI))
		b1 = Vector2(-26 + 14 * cos(t * 0.5 + PI), -8 + 8 * sin(t * 0.5 + PI))
		b2 = Vector2(-20 + 14 * cos(t * 0.5), -8 + 8 * sin(t * 0.5))
	elif st == "hop":
		f1 = Vector2(26, -8 * absf(sin(t * 0.2)))
		f2 = Vector2(34, -14 * absf(sin(t * 0.2)))
	var wag := sin(t * (0.9 if st != "look" else 0.35)) * 7.0
	_leg(c, Vector2(20, -32), f2, 1.0, FUR_DARK)
	_leg(c, Vector2(-22, -32), b2, 1.0, FUR_DARK)
	Ink.ribbon(c, PackedVector2Array([Vector2(-30, -40), Vector2(-42, -46), Vector2(-48 + wag * 0.4, -58), Vector2(-42 + wag, -68), Vector2(-33 + wag, -68)]), 5.0, 3.0, FUR, 2.6, 0.5, 0.0)
	Ink.blob(c, PackedVector2Array([Vector2(-36, -38), Vector2(-28, -49), Vector2(-4, -47), Vector2(20, -52), Vector2(32, -44), Vector2(30, -28), Vector2(16, -21), Vector2(-6, -28), Vector2(-22, -24), Vector2(-34, -28)]), FUR, 3.0, 3, 0.84)
	c.draw_colored_polygon(PackedVector2Array([Vector2(30, -38), Vector2(26, -27), Vector2(15, -23), Vector2(4, -27), Vector2(18, -30)]), FUR_LIGHT)
	_leg(c, Vector2(23, -32), f1, 1.0, FUR)
	_leg(c, Vector2(-25, -33), b1, 1.0, FUR)
	# neck and head; he looks where the kite is
	var head := Vector2(40, -62) + look * 5.0
	Ink.ribbon(c, PackedVector2Array([Vector2(24, -42), head]), 10.0, 9.0, FUR, 2.6, 0.0, 0.0)
	c.draw_line(Vector2(24, -50), Vector2(37, -44), Color("e8354e"), 6.0)
	var turn := clampf(-look.y * 0.55 - 0.1, -0.35, 0.65)
	var hf := xf * Transform2D(-turn, head)
	c.draw_set_transform_matrix(hf)
	Ink.blob(c, PackedVector2Array([Vector2(-14, -3), Vector2(-9, -14), Vector2(4, -15), Vector2(13, -7), Vector2(26, -4), Vector2(29, 2), Vector2(24, 8), Vector2(6, 11), Vector2(-9, 10)]), FUR, 3.0, 3, 0.84)
	c.draw_colored_polygon(PackedVector2Array([Vector2(12, -3), Vector2(25, -2), Vector2(27, 3), Vector2(22, 7), Vector2(8, 8)]), FUR_LIGHT)
	c.draw_circle(Vector2(27, -2), 4.2, INK)
	c.draw_line(Vector2(24, 5), Vector2(10, 6), INK, 1.8)
	c.draw_circle(Vector2(6, -5), 3.4, INK)
	c.draw_circle(Vector2(7, -6.2), 1.2, Color.WHITE)
	if st == "look" or st == "hop":
		c.draw_colored_polygon(PackedVector2Array([Vector2(14, 7), Vector2(21, 6), Vector2(20, 15 + wag * 0.2), Vector2(15, 15 + wag * 0.2)]), Color("f0607c"))
	var flap := sin(t * 0.64 - 0.8) * 7.0 if st in ["run", "fly"] else 0.0
	c.draw_colored_polygon(PackedVector2Array([Vector2(-7, -15), Vector2(1, -12), Vector2(-6 - absf(flap) * 0.6, 4 - flap), Vector2(-15 - absf(flap) * 0.6, 3 - flap), Vector2(-16, -7)]), INK)
	c.draw_colored_polygon(PackedVector2Array([Vector2(-7, -12), Vector2(-3, -10), Vector2(-8 - absf(flap) * 0.6, 1 - flap), Vector2(-12 - absf(flap) * 0.6, 0 - flap), Vector2(-13, -6)]), FUR_DARK)
	c.draw_set_transform(Vector2.ZERO)
	return hf * Vector2(24, 4)

static func _curled(c: CanvasItem, t: float) -> void:
	var b := sin(t * 0.05) * 1.6
	Ink.blob(c, PackedVector2Array([Vector2(-36, -8), Vector2(-30, -22 - b), Vector2(-10, -30 - b * 1.6), Vector2(14, -26 - b), Vector2(32, -14), Vector2(34, -3), Vector2(0, 0), Vector2(-30, 0)]), FUR, 3.0, 4, 0.82)
	Ink.ribbon(c, PackedVector2Array([Vector2(-32, -5), Vector2(-20, -1), Vector2(-2, 1), Vector2(10, -2)]), 5.0, 3.0, FUR_DARK, 2.6, 0.5, 0.0)
	Ink.blob(c, PackedVector2Array([Vector2(8, -14), Vector2(18, -22), Vector2(30, -18), Vector2(44, -8), Vector2(44, -1), Vector2(24, 0), Vector2(10, -3)]), FUR, 3.0, 4, 0.84)
	c.draw_circle(Vector2(44, -7), 3.8, INK)
	c.draw_line(Vector2(24, -11), Vector2(31, -9), INK, 2.2)
	c.draw_colored_polygon(PackedVector2Array([Vector2(12, -20), Vector2(21, -21), Vector2(20, -6), Vector2(12, -5)]), FUR_DARK)
	c.draw_polyline(PackedVector2Array([Vector2(12, -20), Vector2(21, -21), Vector2(20, -6), Vector2(12, -5), Vector2(12, -20)]), INK, 2.2)

# ---------------------------------------------------------------- children behind the wall

const KIDS := [[Color("8a5236"), Color("2a1a22"), Color("ffd23f")], [Color("e0a878"), Color("6d3a24"), Color("35a7ff")], [Color("6b3d2a"), Color("1b1020"), Color("ff5d8f")],
	[Color("c98a5c"), Color("3a2028"), Color("6ddf7a")], [Color("f0c090"), Color("c9692e"), Color("b06bff")], [Color("7a4630"), Color("2a1a22"), Color("ff8f3f")]]

## up = 0 hidden .. 1 standing; y = the top of the wall. Draw before the wall.
static func kid(c: CanvasItem, x: float, y: float, n: int, up: float, t: float) -> void:
	if up <= 0.02:
		return
	var tone: Array = KIDS[n % 6]
	var hop := absf(sin(t * 0.17 + n * 1.3)) * 9.0
	var at := Vector2(x, y + 44.0 - 44.0 * up - hop)
	var w := sin(t * 0.3 + n) * 5.0
	for side in [-1.0, 1.0]:
		var arm := PackedVector2Array([at + Vector2(9 * side, 2), at + Vector2(17 * side, -14), at + Vector2(15 * side + w, -34)])
		Ink.ribbon(c, arm, 4.6, 3.8, tone[0], 2.4, 0.0, 0.0)
	c.draw_colored_polygon(PackedVector2Array([at + Vector2(-14, 26), at + Vector2(-13, 1), at + Vector2(-5, -5), at + Vector2(5, -5), at + Vector2(13, 1), at + Vector2(14, 26)]), INK)
	c.draw_colored_polygon(PackedVector2Array([at + Vector2(-11, 26), at + Vector2(-10, 2), at + Vector2(-4, -3), at + Vector2(4, -3), at + Vector2(10, 2), at + Vector2(11, 26)]), tone[2])
	var head := at + Vector2(w * 0.2, -14)
	if n % 3 == 0:     # round curls
		for i in 5:
			var a := PI + PI * i / 4.0
			c.draw_circle(head + Vector2(cos(a) * 11, sin(a) * 9 - 2), 7.5, INK)
	elif n % 3 == 1:   # two bunches
		c.draw_circle(head + Vector2(-13, -6), 6.5, INK)
		c.draw_circle(head + Vector2(13, -6), 6.5, INK)
	c.draw_circle(head, 13.0, INK)
	c.draw_circle(head + Vector2(0, 1), 10.4, tone[0])
	c.draw_colored_polygon(PackedVector2Array([head + Vector2(-10.5, 0), head + Vector2(-9, -8), head + Vector2(0, -11.5), head + Vector2(9, -8), head + Vector2(10.5, 0), head + Vector2(4, -5), head + Vector2(-4, -4)]), tone[1])
	for e in [-4.0, 4.0]:
		c.draw_circle(head + Vector2(e, 1), 1.7, INK)
	c.draw_colored_polygon(PackedVector2Array([head + Vector2(-5, 4), head + Vector2(5, 4), head + Vector2(0, 9)]), Color("7a1f35"))
