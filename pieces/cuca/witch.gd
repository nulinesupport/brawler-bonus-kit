extends RefCounted
## The drawing of Cuca: shapes worked out once, moved every frame by the pose that piece.gd gives.
## Local space: x forward, y down, the floor between the feet at 0. A pose is a dictionary, see REST in piece.gd.
const Ink := preload("res://pieces/cuca/ink.gd")
const SKIN := Color("6fa353")
const SKIN_D := Color("3a6a55")
const SKIN_L := Color("b2d36c")
const MAW := Color("7d2440")
const THROAT := Color("eebb4e")
const THROAT_D := Color("b8763a")
const HAT := Color("7a48b4")
const HAT_D := Color("48287a")
const HAT_L := Color("b78ae6")
const GOLD := Color("ffc94a")
const GOLD_D := Color("c07a2a")
const MOSS := Color("c3cdb6")
const MOSS_D := Color("7f8f8c")
const WOOD := Color("c98647")
const WOOD_D := Color("7e4a30")
const BONE := Color("fff3d2")
const BREW := Color("b9f53a")
const SOOT := Color("33293b")
const PATCH := [Color("b5345a"), Color("f2dcae"), Color("e8792f"), Color("2f8f98"), Color("f0b43f"), Color("7a4fae"), Color("c9463c"), Color("8fc0a8")]

var a := {}
var white := 0.0      # the flash of a blow
var soot := 0.0       # black face after the cauldron blows up
var body := Transform2D()
var shoulder := Vector2.ZERO

func _init() -> void:
	a.torso = Ink.bake(PackedVector2Array([Vector2(40, -112), Vector2(56, -84), Vector2(68, -44), Vector2(58, 2), Vector2(24, 24), Vector2(-28, 24), Vector2(-62, 4),
		Vector2(-72, -40), Vector2(-68, -86), Vector2(-46, -128), Vector2(-6, -144), Vector2(24, -136)]), 4, 0.84, Vector2(-0.07, -0.06))
	a.belly = Ink.bake(PackedVector2Array([Vector2(42, -112), Vector2(56, -84), Vector2(66, -44), Vector2(56, 0), Vector2(26, 21), Vector2(12, 0), Vector2(20, -46), Vector2(20, -90)]), 4, 0.8, Vector2(0.02, -0.07))
	a.scutes = []
	for i in 6:
		var y := -92.0 + i * 20.0
		var x: float = [55.0, 62.0, 64.0, 63.0, 57.0, 44.0][i]
		a.scutes.append(PackedVector2Array([Vector2(20 - i * 1.4, y - 5), Vector2(x * 0.62, y + 4), Vector2(x, y - 3)]))
	a.skull = Ink.bake(PackedVector2Array([Vector2(-34, 8), Vector2(-40, -16), Vector2(-24, -38), Vector2(2, -45), Vector2(20, -38), Vector2(34, -22), Vector2(60, -18), Vector2(80, -25),
		Vector2(97, -24), Vector2(108, -10), Vector2(104, 5), Vector2(88, 9), Vector2(72, 2), Vector2(56, 8), Vector2(38, 2), Vector2(20, 9), Vector2(0, 14)]), 4, 0.82, Vector2(-0.02, -0.12))
	a.jaw = Ink.bake(PackedVector2Array([Vector2(-24, -4), Vector2(8, 2), Vector2(44, 0), Vector2(84, 0), Vector2(98, -3), Vector2(101, 7), Vector2(86, 17), Vector2(50, 20), Vector2(16, 24), Vector2(-16, 18)]), 4, 0.8, Vector2(0.0, -0.1))
	a.maw = Ink.smooth(PackedVector2Array([Vector2(-6, 2), Vector2(40, 0), Vector2(88, 2), Vector2(80, 12), Vector2(30, 12)]), 3)
	a.pouch = Ink.bake(PackedVector2Array([Vector2(-26, -8), Vector2(6, -12), Vector2(38, -8), Vector2(44, 6), Vector2(24, 22), Vector2(-8, 24), Vector2(-30, 10)]), 4, 0.78, Vector2(-0.03, -0.1))
	a.brim = Ink.bake(PackedVector2Array([Vector2(-66, 6), Vector2(-40, -9), Vector2(0, -13), Vector2(42, -11), Vector2(74, -1), Vector2(60, 8), Vector2(20, 9), Vector2(-24, 13), Vector2(-52, 15)]), 4, 0.86, Vector2(-0.02, -0.12))
	a.moon = Ink.smooth(PackedVector2Array([Vector2(4, -13), Vector2(-8, -10), Vector2(-13, 0), Vector2(-7, 11), Vector2(5, 13), Vector2(-1, 7), Vector2(-4, 0), Vector2(-1, -8)]), 3)
	a.open = Ink.bake(PackedVector2Array([Vector2(-5, -10), Vector2(9, -16), Vector2(22, -23), Vector2(35, -25), Vector2(39, -18), Vector2(26, -11), Vector2(42, -11), Vector2(46, -3), Vector2(29, -1),
		Vector2(42, 5), Vector2(41, 13), Vector2(25, 9), Vector2(28, 19), Vector2(22, 24), Vector2(10, 15), Vector2(-3, 11)]), 3, 0.76, Vector2(-0.04, -0.06))
	a.nails = [PackedVector2Array([Vector2(35, -26), Vector2(39, -16), Vector2(55, -19)]), PackedVector2Array([Vector2(44, -12), Vector2(45, -2), Vector2(62, -4)]),
		PackedVector2Array([Vector2(42, 4), Vector2(40, 14), Vector2(56, 14)]), PackedVector2Array([Vector2(29, 17), Vector2(21, 24), Vector2(32, 35)])]
	a.fist = Ink.bake(PackedVector2Array([Vector2(-8, -10), Vector2(6, -16), Vector2(18, -12), Vector2(22, 0), Vector2(18, 12), Vector2(6, 16), Vector2(-8, 10)]), 4, 0.76)
	a.foot = Ink.bake(PackedVector2Array([Vector2(-22, -5), Vector2(-20, -22), Vector2(0, -32), Vector2(20, -22), Vector2(38, -13), Vector2(47, -5), Vector2(38, 1), Vector2(-14, 1)]), 4, 0.8, Vector2(-0.05, -0.14))
	a.bowl = Ink.bake(PackedVector2Array([Vector2(-5, -20), Vector2(5, -20), Vector2(17, -4), Vector2(19, 12), Vector2(9, 24), Vector2(-7, 24), Vector2(-18, 13), Vector2(-16, -4)]), 4, 0.72, Vector2(-0.04, -0.05))
	a.flask = Ink.bake(PackedVector2Array([Vector2(-5, -24), Vector2(5, -24), Vector2(6, -10), Vector2(17, 2), Vector2(15, 16), Vector2(0, 22), Vector2(-15, 16), Vector2(-17, 2), Vector2(-6, -10)]), 4, 0.7)
	a.glass = []
	for i in 13:
		a.glass.append(Vector2(cos(TAU * i / 12.0), sin(TAU * i / 12.0)))
	a.lizard = Ink.bake(PackedVector2Array([Vector2(-8, 0), Vector2(-9, -16), Vector2(-2, -30), Vector2(8, -34), Vector2(24, -31), Vector2(33, -26), Vector2(24, -20), Vector2(10, -18), Vector2(9, -4), Vector2(2, 3)]), 4, 0.74, Vector2(-0.04, -0.08))

func _c(col: Color) -> Color:
	return col.lerp(Color(1, 1, 0.95), white) if white > 0.0 else col

func _f(col: Color) -> Color:
	var v := col.lerp(SOOT, soot * 0.86) if soot > 0.0 else col
	return v.lerp(Color(1, 1, 0.95), white) if white > 0.0 else v

# ---------------------------------------------------------------- the tail: points come from piece.gd, in screen space around the feet

func tail(c: CanvasItem, base: Transform2D, line: PackedVector2Array, clock: int) -> void:
	c.draw_set_transform_matrix(base)
	var n := line.size()
	var radii := PackedFloat32Array()
	for i in n:
		radii.append(lerpf(34.0, 5.0, pow(float(i) / (n - 1), 0.8)))
	# the crest: saw teeth on the upper side, drawn first so the tube covers their roots
	for i in range(1, n - 1):
		var d := (line[i + 1] - line[i - 1])
		if d.length_squared() < 4.0:
			continue
		d = d.normalized()
		var up := d.orthogonal()
		if up.y > 0.0 or (absf(up.y) < 0.12 and up.x > 0.0):
			up = -up
		var r := radii[i]
		var high := r + 9.0 + 5.0 * (1.0 - float(i) / n)
		var tri := PackedVector2Array([line[i] - d * (r * 0.55 + 4.0) + up * r * 0.6, line[i] + d * 5.0 + up * high, line[i] + d * (r * 0.4 + 5.0) + up * r * 0.6])
		c.draw_primitive(tri, PackedColorArray([_c(SKIN_D)]), PackedVector2Array())
		c.draw_polyline(tri, Ink.LINE, 3.5, true)
	Ink.tube(c, line, radii, _c(SKIN), _c(SKIN_D), 3.5)
	for i in range(2, n - 1, 2):       # the bands of an old caiman
		var d := (line[i + 1] - line[i - 1])
		if d.length_squared() < 4.0:
			continue
		var side := d.normalized().orthogonal() * radii[i]
		c.draw_polyline(PackedVector2Array([line[i] - side * 0.86, line[i] + d.normalized() * radii[i] * 0.3, line[i] + side * 0.86]), Color(_c(SKIN_D), 0.75), radii[i] * 0.34)
	c.draw_set_transform(Vector2.ZERO)

# ---------------------------------------------------------------- the body

func _leg(c: CanvasItem, base: Transform2D, hip: Vector2, foot: Vector2, roll: float, far: bool) -> void:
	c.draw_set_transform_matrix(base)
	var ankle := foot + Vector2(-4, -22)
	var knee := Ink.elbow(hip, ankle, 32, 30, 1.0)
	var skin := SKIN.darkened(0.2) if far else SKIN
	var dark := SKIN_D.darkened(0.2) if far else SKIN_D
	Ink.tube(c, PackedVector2Array([hip, hip.lerp(knee, 0.55) + Vector2(3, 0), knee, ankle]), PackedFloat32Array([28, 26, 21, 16]), _c(skin), _c(dark))
	c.draw_set_transform_matrix(base * Ink.at(roll, Vector2.ONE, foot))
	for i in 3:
		var x := 26.0 + i * 9.0
		c.draw_primitive(PackedVector2Array([Vector2(x - 4, -8 + i), Vector2(x + 5, -6 + i), Vector2(x + 13, 2)]), PackedColorArray([Ink.LINE]), PackedVector2Array())
	Ink.part(c, a.foot, _c(dark), _c(skin))
	for i in 3:
		var x := 17.0 + i * 11.0
		var claw := PackedVector2Array([Vector2(x, -9), Vector2(x + 9, -7), Vector2(x + 14, 3)])
		c.draw_primitive(claw, PackedColorArray([_c(BONE)]), PackedVector2Array())
		claw.append(claw[0])
		c.draw_polyline(claw, Ink.LINE, 2.0, true)

func _arm(c: CanvasItem, base: Transform2D, from: Vector2, hand: Vector2, kind: String, twist: float, far: bool, bend := 1.0) -> void:
	c.draw_set_transform_matrix(base)
	var joint := Ink.elbow(from, hand, 58, 60, bend)
	var reach := joint + (hand - joint).limit_length(66)
	var skin := SKIN.darkened(0.2) if far else SKIN
	var dark := SKIN_D.darkened(0.2) if far else SKIN_D
	Ink.tube(c, PackedVector2Array([from, from.lerp(joint, 0.6), joint, joint.lerp(reach, 0.45), reach]), PackedFloat32Array([19, 17, 14, 16, 10]), _c(skin), _c(dark))
	c.draw_polyline(PackedVector2Array([joint + (reach - joint) * 0.62 + (reach - joint).normalized().orthogonal() * 11, joint + (reach - joint) * 0.7, joint + (reach - joint) * 0.62 - (reach - joint).normalized().orthogonal() * 11]), Color(_c(SKIN_D), 0.8), 3)
	c.draw_set_transform_matrix(base * Ink.at((reach - joint).angle() + twist, Vector2.ONE, reach))
	if kind == "open":
		for nail: PackedVector2Array in a.nails:
			c.draw_primitive(nail, PackedColorArray([_c(BONE)]), PackedVector2Array())
			var line := nail.duplicate()
			line.append(nail[0])
			c.draw_polyline(line, Ink.LINE, 2.5, true)
		Ink.part(c, a.open, _c(dark), _c(skin), 3.0)
	else:
		Ink.part(c, a.fist, _c(dark), _c(skin), 3.0)
		for i in 3:
			c.draw_line(Vector2(7, -8 + i * 8), Vector2(20, -7 + i * 7), Ink.LINE, 2.0)

## The big wooden spoon, bowl at the far end. from = the top of the handle.
func ladle(c: CanvasItem, base: Transform2D, from: Vector2, to: Vector2, wet: float) -> void:
	c.draw_set_transform_matrix(base)
	var d := (to - from).normalized()
	Ink.tube(c, PackedVector2Array([from, from.lerp(to, 0.5) + d.orthogonal() * 3.0, to - d * 14.0]), PackedFloat32Array([6.5, 5, 6]), _c(WOOD), _c(WOOD_D), 3.0)
	c.draw_line(from + d * 10 + d.orthogonal() * 7, from + d * 14 - d.orthogonal() * 7, _c(PATCH[0]), 4)
	c.draw_set_transform_matrix(base * Ink.at(d.angle() - PI * 0.5, Vector2.ONE, to))
	Ink.part(c, a.bowl, _c(WOOD_D), _c(WOOD), 3.0)
	if wet > 0.0:
		c.draw_set_transform_matrix(base * Ink.at(d.angle() - PI * 0.5, Vector2(0.62, 0.62), to + d * 4))
		c.draw_colored_polygon(a.bowl[0], _c(BREW))
		c.draw_circle(Vector2(-6, -2), 4, _c(Color("f3ffb0")))

func flask(c: CanvasItem, place: Transform2D, glow: float) -> void:
	c.draw_set_transform_matrix(place)
	Ink.part(c, a.flask, _c(Color("5fae2e")), _c(BREW.lerp(Color("f7ffc4"), glow)), 3.0)
	c.draw_line(Vector2(-10, 0), Vector2(-7, 9), Color(1, 1, 1, 0.85), 3.5)
	c.draw_rect(Rect2(-6, -31, 12, 9), Ink.LINE)
	c.draw_rect(Rect2(-4, -29, 8, 6), _c(WOOD))
	c.draw_set_transform(Vector2.ZERO)

## Everything but the near arm: far arm, legs, trunk, head and hat.
func trunk(c: CanvasItem, base: Transform2D, p: Dictionary, hat_bend: Array, braid: Array, clock: int) -> void:
	var hip: Vector2 = p.hip
	var squash: float = p.sq
	var lean: float = p.lean
	body = Ink.at(lean, Vector2(1.0 + (1.0 - squash) * 0.6, squash), hip)
	shoulder = body * Vector2(12, -98)
	var grip: Vector2 = p.hb
	_arm(c, base, body * Vector2(30, -100), grip, "fist" if p.hbk < 0.5 else "open", 0.0, true, p.bend_b)
	_leg(c, base, body * Vector2(26, 4), p.fb, p.rb, true)
	c.draw_set_transform_matrix(base * body)
	# the bumps of the lower back
	for i in 4:
		var q: Vector2 = [Vector2(-74, -62), Vector2(-76, -40), Vector2(-72, -18), Vector2(-62, 2)][i]
		var bump := PackedVector2Array([q + Vector2(6, -11), q + Vector2(-13, -2), q + Vector2(6, 10)])
		c.draw_primitive(bump, PackedColorArray([_c(SKIN_D)]), PackedVector2Array())
		c.draw_polyline(bump, Ink.LINE, 3.5, true)
	Ink.part(c, a.torso, _c(SKIN_D), _c(SKIN))
	c.draw_colored_polygon(a.belly[0], _c(THROAT_D))
	c.draw_colored_polygon(a.belly[1], _c(THROAT))
	for line in a.scutes:
		c.draw_polyline(line, _c(Color("8f5630")), 2.5, true)
	for i in 5:
		c.draw_circle(Vector2(-54 + 13 * i, -14 + 9 * sin(i * 2.4)), 4.5 - 0.4 * i, Color(_c(SKIN_D), 0.65))
	_leg(c, base, body * Vector2(-18, 6), p.fa, p.ra, false)
	_head(c, base, p, hat_bend, braid, clock)

func _head(c: CanvasItem, base: Transform2D, p: Dictionary, hat_bend: Array, braid: Array, clock: int) -> void:
	var neck: Vector2 = body * Vector2(26, -132) + Vector2(p.head)
	var h: Transform2D = base * Ink.at(p.nod, Vector2(1, 1), neck)
	var mouth: float = p.mouth
	# far braid
	c.draw_set_transform_matrix(base)
	_braid(c, neck + Vector2(14, -8).rotated(p.nod), braid, 0.8, true)
	c.draw_set_transform_matrix(base)
	Ink.tube(c, PackedVector2Array([body * Vector2(4, -112), neck + Vector2(-8, 4)]), PackedFloat32Array([34, 27]), _c(SKIN), _c(SKIN_D))
	# the yellow throat, full of air when she sings
	var puff: float = p.puff
	c.draw_set_transform_matrix(h * Ink.at(mouth * 0.35, Vector2(1.0 + 0.32 * puff, 1.0 + 0.75 * puff), Vector2(4, 22)))
	Ink.part(c, a.pouch, _f(THROAT_D), _f(THROAT))
	for i in 2:
		c.draw_line(Vector2(-12 + i * 20, 8), Vector2(-4 + i * 20, 17), Color(_f(THROAT_D), 0.9), 2.5)
	var low: Transform2D = h * Ink.at(mouth * 0.62, Vector2.ONE, Vector2(-4, 8))
	if mouth > 0.12:
		c.draw_set_transform_matrix(h * Ink.at(mouth * 0.31, Vector2(1.0, 1.0 + mouth * 3.2), Vector2(-2, 6 + mouth * 4.0)))
		c.draw_colored_polygon(a.maw, _c(MAW))
		c.draw_set_transform_matrix(low)
		c.draw_circle(Vector2(38, -4), 12, _c(Color("d9596b")))
		c.draw_circle(Vector2(56, -2), 8, _c(Color("d9596b")))
	c.draw_set_transform_matrix(low)
	for x in [30.0, 47.0, 80.0]:
		_tooth(c, Vector2(x, 2), -12.0, BONE)
	Ink.part(c, a.jaw, _f(SKIN_D.lerp(THROAT_D, 0.6)), _f(THROAT))
	c.draw_set_transform_matrix(h)
	_tooth(c, Vector2(24, 4), 10.0, BONE)
	_tooth(c, Vector2(41, 1), 13.0, BONE)
	_tooth(c, Vector2(57, 4), 14.0, GOLD)
	_tooth(c, Vector2(74, 1), 12.0, BONE)
	_tooth(c, Vector2(90, 5), 13.0, BONE)
	Ink.part(c, a.skull, _f(SKIN_D), _f(SKIN))
	c.draw_polyline(PackedVector2Array([Vector2(36, -17), Vector2(60, -13), Vector2(80, -19), Vector2(94, -18)]), _f(SKIN_L), 4, true)
	c.draw_circle(Vector2(96, -15), 4, Ink.LINE)
	for q in [Vector2(-22, -6), Vector2(-14, 4), Vector2(66, -6), Vector2(78, -9), Vector2(48, -7)]:
		c.draw_circle(q, 3.0, Color(_f(SKIN_D), 0.9))
	c.draw_circle(Vector2(83, -29), 5.5, Ink.LINE)          # the wart, with its three hairs
	c.draw_circle(Vector2(83, -29), 3.2, _f(THROAT))
	for i in 3:
		c.draw_line(Vector2(83, -32), Vector2(78 + i * 6, -42), Ink.LINE, 1.6)
	_eye(c, p, h)
	_hat(c, h, p, hat_bend)
	c.draw_set_transform_matrix(base)
	_braid(c, neck + Vector2(-20, -2).rotated(p.nod), braid, 1.0, false)

func _tooth(c: CanvasItem, q: Vector2, long: float, col: Color) -> void:
	var tri := PackedVector2Array([q + Vector2(-5.5, 0), q + Vector2(5.5, 0), q + Vector2(1.0, long)])
	c.draw_primitive(tri, PackedColorArray([_c(col)]), PackedVector2Array())
	c.draw_polyline(PackedVector2Array([tri[0], tri[2], tri[1]]), Ink.LINE, 2.2, true)

func _eye(c: CanvasItem, p: Dictionary, h: Transform2D) -> void:
	var at := Vector2(11, -25)
	var lid: float = clampf(p.lid, 0.0, 1.2)
	c.draw_circle(at, 17.5, Ink.LINE)
	c.draw_circle(at, 14.5, _f(SKIN_D))
	c.draw_circle(at + Vector2(1, 1), 12.5, Ink.LINE)
	if lid > 0.08:
		c.draw_circle(at + Vector2(1, 1), 11.0, _c(Color("ffe14a")) if soot < 0.4 else Color.WHITE)
		c.draw_circle(at + Vector2(1, 4), 7.0, _c(Color("ff9d2e")) if soot < 0.4 else Color.WHITE)
		var look: Vector2 = Vector2(p.look) * 3.5
		var thin := 2.6 + 2.2 * maxf(lid - 0.8, 0.0) * 5.0
		c.draw_set_transform_matrix(h * Ink.at(0.12, Vector2(thin / 8.0, 1.0), at + Vector2(3, 1) + look))
		c.draw_circle(Vector2.ZERO, 8.0, Ink.LINE)
		c.draw_set_transform_matrix(h)
		c.draw_circle(at + Vector2(-2, -3) + look * 0.5, 2.4, Color.WHITE)
	# the heavy lid comes down like a shutter
	var shut := 1.0 - minf(lid, 1.0)
	if shut > 0.04:
		var half := PackedVector2Array()
		var edge := -12.5 + 25.0 * shut
		for i in 9:
			var x := cos(PI + PI * i / 8.0) * 12.5
			half.append(at + Vector2(1 + x, 1 - sqrt(maxf(156.0 - x * x, 0.0))))
		for i in range(7, 0, -1):
			var x := cos(PI + PI * i / 8.0) * 12.5
			var arc := sqrt(maxf(156.0 - x * x, 0.0))
			half.append(at + Vector2(1 + x, 1 + clampf(edge + 2.0 * (1.0 - absf(x) / 12.5), -arc + 0.6, arc)))
		c.draw_colored_polygon(half, _f(SKIN))
		var brink := half.slice(8, 16)
		c.draw_polyline(brink, Ink.LINE, 3.0, true)
	c.draw_polyline(PackedVector2Array([at + Vector2(-12, 13), at + Vector2(0, 18), at + Vector2(13, 13)]), Color(_f(SKIN_D).darkened(0.25), 0.9), 2.5, true)
	# the brow: a tuft of the same grey moss
	var angry: float = p.brow
	var b0 := at + Vector2(-13, -11 - angry * 5.0)
	var b1 := at + Vector2(17, -11 + angry * 7.0)
	c.draw_line(b0, b1, Ink.LINE, 10)
	c.draw_line(b0, b1, _f(MOSS), 5.5)
	c.draw_circle(b1, 4.4, Ink.LINE)
	c.draw_circle(b1, 2.5, _f(MOSS))
	# spectacles of an old lady, low on the snout
	var g := Vector2(47, -20)
	var ring := PackedVector2Array()
	for q: Vector2 in a.glass:
		ring.append(g + q * 11.0)
	c.draw_circle(g, 11, Color(0.8, 0.95, 1.0, 0.35))
	c.draw_polyline(ring, Ink.LINE, 5.5, true)
	c.draw_polyline(ring, _c(GOLD), 2.5, true)
	c.draw_line(g + Vector2(-11, -1), at + Vector2(16, 4), Ink.LINE, 4.5)
	c.draw_line(g + Vector2(-11, -1), at + Vector2(16, 4), _c(GOLD), 2)
	c.draw_line(g + Vector2(-5, 4), g + Vector2(3, -6), Color(1, 1, 1, 0.8), 2.5)

func _hat(c: CanvasItem, h: Transform2D, p: Dictionary, bend: Array) -> void:
	var away: Vector2 = p.hat
	hat(c, h * Ink.at(p.hat_r - 0.1, Vector2.ONE, Vector2(-8, -41) + away), bend)

## The hat alone, brim at 0. It is also what is left at the end.
func hat(c: CanvasItem, place: Transform2D, bend: Array) -> void:
	c.draw_set_transform_matrix(place)
	var line := PackedVector2Array([Vector2(0, -4)])
	var way := -PI * 0.5 - 0.10
	var lengths := [26.0, 26.0, 24.0, 22.0]
	var turns := [0.0, -0.22, -0.55, -0.85]
	for i in 4:
		way += turns[i] + float(bend[mini(i, 2)]) * (0.35 + 0.25 * i)
		line.append(line[i] + Vector2(cos(way), sin(way)) * lengths[i])
	Ink.tube(c, line, PackedFloat32Array([35, 27, 18.5, 11, 4.5]), _c(HAT), _c(HAT_D))
	c.draw_polyline(PackedVector2Array([line[1] + Vector2(-20, 3), line[1] + Vector2(-3, 8), line[1] + Vector2(14, 2)]), _c(HAT_D), 3, true)
	c.draw_polyline(PackedVector2Array([line[2] + Vector2(-12, 4), line[2] + Vector2(0, 7), line[2] + Vector2(12, 2)]), _c(HAT_D), 3, true)
	c.draw_polyline(PackedVector2Array([line[0] + Vector2(-27, -10), line[1] + Vector2(-21, -4), line[2] + Vector2(-14, -7)]), _c(HAT_L), 4, true)
	# the bell of the lullaby on the tip
	var tip := line[4] + Vector2(0, 7)
	c.draw_circle(tip, 10, Ink.LINE)
	c.draw_circle(tip, 7, _c(GOLD))
	c.draw_line(tip + Vector2(-5, 3), tip + Vector2(5, 3), Ink.LINE, 2)
	c.draw_circle(tip + Vector2(-2, -3), 2, Color.WHITE)
	c.draw_line(Vector2(-37, -8), Vector2(36, -11), Ink.LINE, 15)
	c.draw_line(Vector2(-36, -8), Vector2(35, -11), _c(PATCH[2]), 10)
	Ink.part(c, a.brim, _c(HAT_D), _c(HAT))
	c.draw_polyline(PackedVector2Array([Vector2(-50, 2), Vector2(-20, -7), Vector2(20, -8), Vector2(48, -5)]), _c(HAT_L), 3, true)
	c.draw_set_transform_matrix(place * Ink.at(0.25, Vector2(1.15, 1.15), Vector2(14, -14)))
	c.draw_colored_polygon(a.moon, _c(GOLD))
	var edge: PackedVector2Array = a.moon.duplicate()
	edge.append(a.moon[0])
	c.draw_polyline(edge, Ink.LINE, 2.5, true)

func _braid(c: CanvasItem, from: Vector2, bend: Array, size: float, far: bool) -> void:
	var q := from
	var col := _f(MOSS.darkened(0.22) if far else MOSS)
	var dark := _f(MOSS_D.darkened(0.2) if far else MOSS_D)
	var points := [q]
	for i in 6:
		var way := PI * 0.5 + float(bend[mini(i, 3)]) * (1.0 if not far else 0.8) + (0.12 if far else -0.05)
		q += Vector2(cos(way), sin(way)) * 13.0 * size
		points.append(q)
	for i in 7:
		c.draw_circle(points[i], (10.5 - i * 0.7) * size + 3.0, Ink.LINE)
	for i in 7:
		var r := (10.5 - i * 0.7) * size
		c.draw_circle(points[i], r, dark)
		c.draw_circle(points[i] + Vector2(-0.25, -0.25) * r, r * 0.72, col)
		if i > 0:
			var side := -1.0 if i % 2 == 0 else 1.0
			c.draw_line(points[i] + Vector2(-r * 0.7 * side, -r * 0.6), points[i] + Vector2(r * 0.5 * side, r * 0.4), dark, 2)
	var d: Vector2 = (points[6] - points[5]).normalized()
	c.draw_line(points[6] - d * 2, points[6] + d * 3, Ink.LINE, 16 * size)
	c.draw_line(points[6] - d * 1, points[6] + d * 2, _c(PATCH[0]), 11 * size)
	for i in 3:
		var way := d.rotated((i - 1) * 0.42)
		c.draw_line(points[6] + d * 4, points[6] + way * 17 * size, Ink.LINE, 6.5 * size)
		c.draw_line(points[6] + d * 4, points[6] + way * 15 * size, col, 3 * size)

func near_arm(c: CanvasItem, base: Transform2D, p: Dictionary, bend: float) -> void:
	_arm(c, base, shoulder, p.ha, "open" if p.hak > 0.5 else "fist", p.twist, false, bend)

## The patchwork quilt taken from children who would not sleep: a cloth of 5 x 4 knots, the lower ones follow late.
func quilt(c: CanvasItem, base: Transform2D, p: Dictionary, sway: float, clock: int) -> void:
	c.draw_set_transform_matrix(base)
	var top := [Vector2(44, -120), Vector2(18, -143), Vector2(-14, -152), Vector2(-50, -136), Vector2(-78, -98)]
	var low := [Vector2(54, -72), Vector2(24, -62), Vector2(-14, -52), Vector2(-56, -44), Vector2(-94, -34)]
	var grid := []
	for r in 4:
		var row := PackedVector2Array()
		var v := r / 3.0
		for i in 5:
			var q: Vector2 = Vector2(top[i]).lerp(low[i], v)
			var bow := Vector2(-3, -4) * sin(v * PI) if i > 1 else Vector2(5, 0) * sin(v * PI)
			var loose := v * v * (sway * (20.0 + 6.0 * i) + sin(clock * 0.07 + i * 1.1) * 2.5)
			row.append(body * (q + bow) + Vector2(-loose, absf(loose) * -0.15))
		grid.append(row)
	var edge := PackedVector2Array(grid[0])
	for r in range(1, 3):
		edge.append(grid[r][4])
	for i in range(4, -1, -1):
		edge.append(grid[3][i])
	for r in range(2, 0, -1):
		edge.append(grid[r][0])
	# fringe
	for i in 13:
		var u := i / 12.0 * 4.0
		var k := mini(int(u), 3)
		var q: Vector2 = grid[3][k].lerp(grid[3][k + 1], u - k)
		var to := q + Vector2(-sway * 12.0 + sin(clock * 0.09 + i) * 1.5, 12)
		c.draw_line(q, to, Ink.LINE, 7)
		c.draw_line(q, to - Vector2(0, 2), _c(PATCH[1]), 3.5)
	edge.append(edge[0])
	edge.append(edge[1])
	c.draw_polyline(edge, Ink.LINE, 8.0, true)
	for r in 3:
		for i in 4:
			var col: Color = PATCH[(i * 3 + r * 5 + (i * r) % 2) % 8]
			if r == 2 or i == 0:
				col = col.darkened(0.12)
			elif r == 0:
				col = col.lightened(0.08)
			var cell := PackedVector2Array([grid[r][i], grid[r][i + 1], grid[r + 1][i + 1], grid[r + 1][i]])
			c.draw_primitive(cell, PackedColorArray([_c(col)]), PackedVector2Array())
			var mid := (cell[0] + cell[1] + cell[2] + cell[3]) * 0.25
			match (i + r * 2) % 4:
				0:
					for k in 4:
						c.draw_circle(mid + Vector2(5, 0).rotated(k * PI * 0.5 + 0.4), 3.4, _c(PATCH[1] if col != PATCH[1] else PATCH[0]))
					c.draw_circle(mid, 2.6, _c(GOLD))
				1:
					c.draw_line(cell[0].lerp(cell[1], 0.33), cell[3].lerp(cell[2], 0.33), Color(1, 1, 1, 0.35), 4)
					c.draw_line(cell[0].lerp(cell[1], 0.68), cell[3].lerp(cell[2], 0.68), Color(1, 1, 1, 0.35), 4)
				2:
					for k in 3:
						c.draw_circle(cell[0].lerp(cell[2], 0.25 + 0.25 * k), 2.4, Color(1, 1, 1, 0.5))
	for r in range(1, 3):
		c.draw_polyline(grid[r], Color(Ink.LINE, 0.75), 2.2, true)
	for i in range(1, 4):
		c.draw_polyline(PackedVector2Array([grid[0][i], grid[1][i], grid[2][i], grid[3][i]]), Color(Ink.LINE, 0.75), 2.2, true)
	# the knot under the chin
	var knot: Vector2 = body * Vector2(46, -108)
	c.draw_line(knot, knot + Vector2(12 - sway * 8, 22), Ink.LINE, 13)
	c.draw_line(knot, knot + Vector2(12 - sway * 8, 21), _c(PATCH[2]), 8)
	c.draw_line(knot, knot + Vector2(-4 - sway * 10, 24), Ink.LINE, 13)
	c.draw_line(knot, knot + Vector2(-4 - sway * 10, 23), _c(PATCH[4]), 8)
	c.draw_circle(knot, 10, Ink.LINE)
	c.draw_circle(knot, 7, _c(PATCH[2]))
	c.draw_set_transform(Vector2.ZERO)

## What she becomes: a little lizard that runs upright under a hat much too big.
func lizard(c: CanvasItem, pos: Vector2, dir: float, run: float, look_back: float, clock: float) -> void:
	var hop := absf(sin(run)) * 5.0
	var base := Ink.at(0.0, Vector2(dir, 1), pos - Vector2(0, 14 + hop))
	c.draw_set_transform_matrix(base)
	var wag := sin(clock * 0.45) * 7.0
	Ink.tube(c, PackedVector2Array([Vector2(-6, -4), Vector2(-20, 1 + wag * 0.3), Vector2(-34, -4 - wag * 0.6), Vector2(-46, -16 - wag)]), PackedFloat32Array([8, 6, 4, 1.5]), SKIN, SKIN_D, 2.5)
	for i in 2:
		var u := run + i * PI
		var foot := Vector2(cos(u) * 15.0, 12.0 + hop - maxf(sin(u), 0.0) * 11.0)
		var knee := Ink.elbow(Vector2(0, -2), foot, 10, 10, 1.0)
		c.draw_polyline(PackedVector2Array([Vector2(0, -2), knee, foot, foot + Vector2(8, 0)]), Ink.LINE, 7)
		c.draw_polyline(PackedVector2Array([Vector2(0, -2), knee, foot, foot + Vector2(7, 0)]), SKIN_D if i == 0 else SKIN, 3.4)
	Ink.part(c, a.lizard, SKIN_D, SKIN, 2.6)
	c.draw_colored_polygon(PackedVector2Array([Vector2(8, -17), Vector2(9, -4), Vector2(3, 1), Vector2(2, -12)]), THROAT)
	c.draw_line(Vector2(5, -16), Vector2(15, -11 + sin(run * 2.0) * 5.0), Ink.LINE, 5.5)
	c.draw_line(Vector2(5, -16), Vector2(15, -11 + sin(run * 2.0) * 5.0), SKIN, 2.6)
	c.draw_circle(Vector2(13, -30), 6.2, Ink.LINE)
	c.draw_circle(Vector2(13, -30), 4.6, Color("ffe14a"))
	c.draw_circle(Vector2(14.5 - look_back * 3.0, -30), 1.9, Ink.LINE)
	c.draw_line(Vector2(17, -22), Vector2(30, -24), Ink.LINE, 1.8)
	hat(c, base * Ink.at(-0.12 + sin(run * 2.0 - 1.0) * 0.12, Vector2(0.5, 0.5), Vector2(5, -37 - hop * 0.6)), [sin(run * 2.0) * 0.2, sin(run * 2.0 - 0.8) * 0.3, sin(run * 2.0 - 1.6) * 0.35])
	c.draw_set_transform(Vector2.ZERO)
