extends RefCounted
## The Saci as a set of joints. x forward, y down, the ball of the foot stands at 0. Drawn from the far side to the near side.
const Ink := preload("res://pieces/saci/ink.gd")
const LINE := Color("1b1020")
const SKIN := Color("935539")
const DEEP := Color("5f3227")
const LIT := Color("c27f55")
const RED := Color("e3263a")
const WINE := Color("a3142f")
const CREAM := Color("fbe6c8")
const NAVY := Color("2b3a78")
const LINEN := Color("3f8f7a")
const GOLD := Color("f3b631")
const AMBER := Color("ffb52a")
const HAIR := Color("2c1a2b")

## Standing, relaxed. Every pose names only what differs from this one.
const REST := {"foot": Vector2(0, 0), "toe": 0.0, "hip": Vector2(-4, -80), "chest": Vector2(-1, -119), "head": Vector2(5, -159), "tilt": 0.0,
	"hand_a": Vector2(-42, -88), "hand_b": Vector2(42, -92), "bend_a": 1.0, "bend_b": -1.0, "wrist_a": 0.0, "wrist_b": 0.0,
	"rot": 0.0, "scale": Vector2.ONE, "turn": 1.0, "up": 0.0}

const SKULL := [Vector2(-20, -14), Vector2(-7, -27), Vector2(12, -26), Vector2(22, -15), Vector2(22, -4), Vector2(23, 4), Vector2(20, 13), Vector2(13, 23),
	Vector2(6, 25), Vector2(-6, 19), Vector2(-14, 9), Vector2(-20, 0)]
const FACE_LIT := [Vector2(-3, -14), Vector2(12, -20), Vector2(20, -12), Vector2(20, -2), Vector2(20, 6), Vector2(14, 15), Vector2(5, 14), Vector2(-4, 6)]
const FACE_BACK := [Vector2(-18, -13), Vector2(-7, -24), Vector2(10, -23), Vector2(14, -10), Vector2(10, 4), Vector2(3, 12), Vector2(-6, 12), Vector2(-15, 2)]
const EAR := [Vector2(-9, -7), Vector2(-20, -13), Vector2(-37, -25), Vector2(-30, -7), Vector2(-20, 5), Vector2(-10, 8)]
const EAR_IN := [Vector2(-13, -4), Vector2(-21, -9), Vector2(-31, -18), Vector2(-26, -7), Vector2(-18, 2)]
const BAND := [Vector2(-25, -12), Vector2(-12, -9), Vector2(4, -9), Vector2(18, -12), Vector2(27, -17), Vector2(26, -26), Vector2(12, -22), Vector2(-4, -20), Vector2(-16, -21), Vector2(-24, -24)]
const CURLS := [Vector2(-21, 0), Vector2(-26, -9), Vector2(-24, -20), Vector2(-26, -29), Vector2(-15, -35), Vector2(-8, -42), Vector2(3, -39), Vector2(13, -42), Vector2(20, -33),
	Vector2(27, -26), Vector2(24, -15), Vector2(16, -17), Vector2(8, -20), Vector2(-2, -16), Vector2(-9, -9), Vector2(-14, -1)]
const FOOT := [Vector2(-22, -9), Vector2(-23, -2), Vector2(-13, 1), Vector2(-3, -1), Vector2(8, 1), Vector2(17, 0), Vector2(18, -5), Vector2(9, -10), Vector2(-2, -15), Vector2(-7, -22), Vector2(-17, -21)]
const BOWL := [Vector2(32, 3), Vector2(46, 2), Vector2(46, 13), Vector2(41, 21), Vector2(34, 20), Vector2(31, 12)]

var _cut := {}

func _smooth(name: String, points: Array, per := 4) -> PackedVector2Array:
	if not _cut.has(name):
		_cut[name] = Ink.smooth(PackedVector2Array(points), per)
	return _cut[name]

func joint(a: Vector2, b: Vector2, len1: float, len2: float, bend: float) -> Vector2:
	var d := b - a
	var dist := clampf(d.length(), absf(len1 - len2) + 0.5, len1 + len2 - 0.01)
	var along := (len1 * len1 - len2 * len2 + dist * dist) / (2.0 * dist)
	var side := sqrt(maxf(len1 * len1 - along * along, 0.0))
	var u := d.normalized() if d.length_squared() > 0.01 else Vector2.DOWN
	return a + u * along + u.orthogonal() * side * bend

## Where the drawing stands: at = the floor under him, dir = 1 looks right.
func place(at: Vector2, dir: float, p: Dictionary) -> Transform2D:
	var size: Vector2 = p.scale
	var turn: float = p.turn
	if absf(turn) < 0.2:
		turn = 0.2 if turn >= 0.0 else -0.2
	var pivot := Vector2(0, -92)
	var spin := Transform2D(p.rot, Vector2.ZERO)
	var x := Transform2D(0.0, Vector2(dir * turn * size.x, size.y), 0.0, at - Vector2(0, p.up))
	return x * Transform2D(0.0, pivot) * spin * Transform2D(0.0, -pivot)

func head_place(x: Transform2D, p: Dictionary) -> Transform2D:
	return x * Transform2D(p.tilt, Vector2(1.16, 1.16), 0.0, p.head)

## Root and direction of the loose tail of the cap, on the screen.
func crown(x: Transform2D, p: Dictionary) -> Array:
	var h := head_place(x, p)
	return [h * Vector2(0, -28), h * Vector2(-4, -46)]

func pipe_mouth(x: Transform2D, p: Dictionary) -> Vector2:
	return head_place(x, p) * Vector2(39, 1)

## look: mood, cap, pipe (bool), grip_a, grip_b, white, tail (points on the screen), clock, ember 0..1, light -1 or 1, blink
func paint(c: CanvasItem, x: Transform2D, p: Dictionary, look: Dictionary) -> void:
	var light: float = look.light
	var white: bool = look.white
	var skin: Color = Color.WHITE if white else SKIN
	var hip: Vector2 = p.hip
	var chest: Vector2 = p.chest
	c.draw_set_transform_matrix(x)
	_arm(c, chest + Vector2(12, -9), p.hand_b, p.bend_b, p.wrist_b, look.grip_b, look, light, true)
	# the leg
	var ball: Vector2 = p.foot
	var toe: float = p.toe
	var ankle := ball + Vector2(-13, -14).rotated(toe)
	var knee := joint(hip, ankle, 38, 35, 1.0)
	var hem := knee.lerp(ankle, 0.2)
	Ink.tube(c, PackedVector2Array([knee, knee.lerp(ankle, 0.5) + (ankle - knee).orthogonal().normalized() * 2.5, ankle]), PackedFloat32Array([9.0, 8.5, 6.5]), skin, light)
	_foot(c, x, ball, toe, skin, white, light)
	c.draw_set_transform_matrix(x)
	var cloth: Color = Color.WHITE if white else LINEN
	var bent := (hip - knee).normalized().dot((ankle - knee).normalized())
	Ink.tube(c, Ink.thread(PackedVector2Array([hip + (hip - chest).normalized() * -4.0, hip + Vector2(0, 5), knee, hem]), 3), PackedFloat32Array([15.0, 18.0, 13.0, 12.5]), cloth, light)
	var across := (hem - knee).orthogonal().normalized()
	var down := (hem - knee).normalized()
	Ink.tube(c, PackedVector2Array([hem - across * 11.5, hem + across * 11.5]), PackedFloat32Array([4.0, 4.0]), cloth.lightened(0.22), light, 2.5)
	if not white:
		var back := (knee - (hip + ankle) * 0.5).normalized()
		var fold := 5.0 + 7.0 * clampf(bent + 1.0, 0.0, 1.0)
		c.draw_line(knee - back * 11.0 - down * 2.0, knee - back * (11.0 - fold) - down * 5.0, LINE, 2.0)
		c.draw_line(knee - back * 11.0 + down * 4.0, knee - back * (12.0 - fold) + down * 3.0, LINE, 2.0)
		# a mended patch on the thigh
		var m := hip.lerp(knee, 0.62)
		var a := (knee - hip).normalized() * 6.0
		var b := a.orthogonal()
		c.draw_colored_polygon(PackedVector2Array([m - a - b, m + a - b * 0.8, m + a * 1.1 + b, m - a * 0.9 + b]), GOLD.darkened(0.12))
		for q in [-a - b, a - b * 0.8, a * 1.1 + b, -a * 0.9 + b]:
			c.draw_line(m + q * 0.75, m + q * 1.35, LINE, 1.5)
	_shirt(c, hip, chest, p.head, white, light)
	_head(c, x, p, look, skin)
	c.draw_set_transform_matrix(x)
	_arm(c, chest + Vector2(-14, -8), p.hand_a, p.bend_a, p.wrist_a, look.grip_a, look, light, false)
	c.draw_set_transform_matrix(Transform2D())

func _foot(c: CanvasItem, x: Transform2D, ball: Vector2, toe: float, skin: Color, white: bool, light: float) -> void:
	c.draw_set_transform_matrix(x * Transform2D(toe, ball))
	var sole := _smooth("foot", FOOT)
	Ink.patch(c, sole, skin.darkened(0.3) if not white else skin, 3.0)
	c.draw_colored_polygon(_smooth("instep", [Vector2(-19, -9), Vector2(-8, -5), Vector2(10, -4), Vector2(15, -5), Vector2(8, -9), Vector2(-3, -13), Vector2(-8, -19), Vector2(-16, -18)], 3), skin)
	# toes: they lie flat when the foot is flat and grip when it stands on the ball
	c.draw_set_transform_matrix(x * Transform2D(minf(toe * 0.25, 0.4), ball + Vector2(9, -3).rotated(toe)))
	for i in 4:
		var at := Vector2(6.0 + i * 1.2 - i * 0.2 * i, -4.5 + i * 2.1)
		c.draw_circle(at + Vector2(4, 0), 5.4 - i * 0.35, LINE)
	for i in 4:
		var at := Vector2(6.0 + i * 1.2 - i * 0.2 * i, -4.5 + i * 2.1)
		c.draw_circle(at + Vector2(3.6, 0), 3.4 - i * 0.3, skin.lightened(0.08 * (3 - i)))
	c.draw_circle(Vector2(3, -1), 4.0, skin)

func _shirt(c: CanvasItem, hip: Vector2, chest: Vector2, head: Vector2, white: bool, light: float) -> void:
	var spine := (hip - chest).normalized()
	var neck := chest - spine * 17.0
	var mid := chest.lerp(hip, 0.55)
	var line := [neck, chest - spine * 12.0, chest, mid, hip + spine * 3.0, hip + spine * 11.0]
	var half := [9.0, 20.0, 22.0, 18.0, 19.5, 21.5]
	var left := PackedVector2Array()
	var right := PackedVector2Array()
	for i in 6:
		var d: Vector2 = line[mini(i + 1, 5)] - line[maxi(i - 1, 0)]
		var n := d.normalized().orthogonal()
		left.append(line[i] + n * half[i])
		right.append(line[i] - n * half[i])
	left = Ink.thread(left, 4)
	right = Ink.thread(right, 4)
	# n points left of the walk down the spine, which is forward on the screen; swap so that left is his back
	var n := left.size()
	var skin := PackedVector2Array(left)
	for i in n:
		skin.append(right[n - 1 - i])
	var base: Color = Color.WHITE if white else CREAM
	c.draw_colored_polygon(skin, base)
	var sag := spine * 4.5
	if not white:
		for k in 6:
			var i := 4 + k * 3
			if i + 1 >= n:
				break
			var m1 := left[i].lerp(right[i], 0.5) + sag
			var m2 := left[i + 1].lerp(right[i + 1], 0.5) + sag
			for half_n in 2:
				var a := left if half_n == 0 else right
				c.draw_primitive(PackedVector2Array([a[i], m1, m2, a[i + 1]]), PackedColorArray([NAVY, NAVY, NAVY, NAVY]), PackedVector2Array())
		# the side away from the light
		var dark := PackedVector2Array()
		var far := left if light < 0.0 else right
		var near := right if light < 0.0 else left
		for i in n:
			dark.append(far[i])
		for i in n:
			dark.append(far[n - 1 - i].lerp(near[n - 1 - i], 0.3))
		c.draw_colored_polygon(dark, Color(0.2, 0.05, 0.3, 0.3))
	Ink.edge(c, skin, 3.0)
	# the neck and a seed necklace
	var tone: Color = Color.WHITE if white else SKIN.darkened(0.2)
	Ink.tube(c, PackedVector2Array([neck + spine * 5.0, head + Vector2(-1, 12)]), PackedFloat32Array([8.5, 8.0]), tone, light, 2.5)
	if not white:
		for i in 5:
			var u := i / 4.0
			var q := neck + spine * (4.0 + 9.0 * sin(u * PI)) + spine.orthogonal() * (11.0 - 22.0 * u)
			c.draw_circle(q, 3.8, LINE)
			c.draw_circle(q, 2.4, GOLD if i % 2 == 0 else RED)

func _arm(c: CanvasItem, from: Vector2, hand: Vector2, bend: float, wrist: float, grip: String, look: Dictionary, light: float, far: bool) -> void:
	var white: bool = look.white
	var skin: Color = Color.WHITE if white else SKIN.darkened(0.16) if far else SKIN
	var to := from + (hand - from).limit_length(66.0)
	var elbow := joint(from, to, 34, 33, bend)
	Ink.tube(c, Ink.thread(PackedVector2Array([from, elbow, to]), 3), PackedFloat32Array([8.5, 7.5, 7.0, 5.5]), skin, light)
	var cloth: Color = Color.WHITE if white else CREAM.darkened(0.12) if far else CREAM
	var end := from.lerp(elbow, 0.62)
	Ink.tube(c, PackedVector2Array([from, from.lerp(end, 0.5), end]), PackedFloat32Array([10.5, 11.5, 11.0]), cloth, light)
	if not white:
		var side := (elbow - from).orthogonal().normalized()
		var stripe := NAVY.darkened(0.15) if far else NAVY
		for u: float in [0.38, 0.92]:
			var q := from.lerp(end, u)
			c.draw_line(q - side * 10.5, q + side * 10.5, stripe, 4.5)
	hand_at(c, to, (to - elbow).angle() + wrist, grip, skin, light * (1.0 if bend > 0.0 else -1.0), look.clock)

## Palm and fingers. angle = where the fingers go. flip = on which side the thumb is.
func hand_at(c: CanvasItem, at: Vector2, angle: float, grip: String, skin: Color, flip: float, clock: float) -> void:
	var u := Vector2(cos(angle), sin(angle))
	var v := u.orthogonal() * (1.0 if flip >= 0.0 else -1.0)
	var palm := at + u * 6.0
	var tips := PackedVector2Array()
	var roots := PackedVector2Array()
	match grip:
		"open", "wiggle":
			for i in 4:
				var a := (i - 1.5) * 0.34
				if grip == "wiggle":
					a += 0.16 * sin(clock * 0.55 + i * 1.6)
				var way := u * cos(a) + v * sin(a)
				roots.append(palm + way * 6.0)
				tips.append(palm + way * (18.0 - absf(i - 1.3) * 1.8))
			roots.append(palm - v * 4.0)
			tips.append(palm - v * 11.0 + u * 6.0)
		"point":
			roots.append(palm + u * 3.0 - v * 3.0)
			tips.append(palm + u * 20.0 - v * 3.0)
			roots.append(palm - v * 3.0)
			tips.append(palm - v * 11.0 + u * 2.0)
		"up":
			roots.append(palm - v * 3.0)
			tips.append(palm - v * 16.0 + u * 2.0)
	for i in tips.size():
		c.draw_line(roots[i], tips[i], LINE, 9.0)
		c.draw_circle(tips[i], 4.5, LINE)
	c.draw_circle(palm, 10.5, LINE)
	c.draw_circle(palm, 7.8, skin)
	for i in tips.size():
		c.draw_line(roots[i], tips[i], skin, 4.6)
		c.draw_circle(tips[i], 2.4, skin.lightened(0.14))
	if grip in ["fist", "point", "up", "hold"]:
		var from := 0 if grip != "point" else 1
		for i in range(from, 4):
			var q := palm + u * 5.5 + v * (i * 3.9 - 5.8)
			c.draw_circle(q, 4.4, LINE)
		for i in range(from, 4):
			var q := palm + u * 5.0 + v * (i * 3.9 - 5.8)
			c.draw_circle(q, 2.9, skin.lightened(0.1))
	c.draw_circle(palm + Vector2(-1.5, -2.5), 3.5, skin.lightened(0.16))

func _head(c: CanvasItem, x: Transform2D, p: Dictionary, look: Dictionary, skin: Color) -> void:
	var h := head_place(x, p)
	var light: float = look.light
	var white: bool = look.white
	var mood: String = look.mood
	c.draw_set_transform_matrix(h)
	Ink.patch(c, _smooth("ear", EAR), skin.darkened(0.12) if not white else skin, 3.0)
	c.draw_colored_polygon(_smooth("ear_in", EAR_IN, 3), DEEP if not white else skin)
	Ink.patch(c, _smooth("skull", SKULL), skin.darkened(0.22) if not white else skin, 3.0)
	if not white:
		c.draw_colored_polygon(_smooth("face_back", FACE_BACK) if light < 0.0 else _smooth("face_lit", FACE_LIT), skin)
	if mood in ["puff", "sulk"]:
		c.draw_circle(Vector2(17, 13), 9.0, LINE)
		c.draw_circle(Vector2(16, 13), 8.5, skin)
		c.draw_circle(Vector2(14, 10), 3.5, LIT if not white else skin)
	if not white:
		c.draw_polyline(_smooth("cheek", [Vector2(-3, 7), Vector2(1, 9), Vector2(5, 8), Vector2(1, 8)], 2), LIT, 2.0)
	if not look.cap:
		Ink.patch(c, _smooth("curls", CURLS, 3), HAIR if not white else skin, 3.0)
		if not white:
			for q: Vector2 in [Vector2(-17, -22), Vector2(-7, -31), Vector2(5, -30), Vector2(16, -29), Vector2(-15, -12), Vector2(-2, -24), Vector2(10, -23)]:
				c.draw_arc(q, 4.5, PI * 0.9, PI * 1.9, 6, Color("6a4666"), 2.2)
	else:
		c.draw_colored_polygon(_smooth("temple", [Vector2(-19, -10), Vector2(-10, -11), Vector2(-7, -5), Vector2(-11, -1), Vector2(-14, 5), Vector2(-20, 0)], 3), HAIR if not white else skin)
	_features(c, mood, look, white, skin)
	if look.pipe:
		_pipe(c, look.ember, white)
	if look.cap:
		cap_tube(c, look.tail, h, white)
		c.draw_set_transform_matrix(h)
		Ink.patch(c, _smooth("band", BAND), WINE if not white else skin, 3.0)
		if not white:
			c.draw_polyline(_smooth("band_line", [Vector2(-20, -18), Vector2(-6, -15), Vector2(8, -16), Vector2(21, -20)], 4).slice(0, 13), RED.lightened(0.25), 3.0)

## The body of the cap: from the head into the loose tail, whose points come from the state (screen).
func cap_tube(c: CanvasItem, tail: Array, h: Transform2D, white: bool) -> void:
	var root := h * Vector2(1, -17)
	var size := h.get_scale()
	var wide := clampf(absf(size.x), 0.35, 1.3)
	var line := PackedVector2Array([root])
	line.append(h * Vector2(0, -28))
	for i in range(1, tail.size()):
		line.append(tail[i])
	c.draw_set_transform_matrix(Transform2D())
	var full := 22.0 * wide
	Ink.tube(c, Ink.thread(line, 4), PackedFloat32Array([full, full * 0.97, 16.0 * lerpf(wide, 1.0, 0.4), 11.0, 7.5, 5.0, 2.5]), RED if not white else Color.WHITE, -1.0, 3.0, false, true)
	# a knot near the end
	var end := line[-1].lerp(line[-2], 0.28)
	c.draw_circle(end, 7.2, LINE)
	c.draw_circle(end, 4.8, WINE if not white else Color.WHITE)
	c.draw_circle(end + Vector2(-1.2, -1.4), 2.4, RED.lightened(0.2) if not white else Color.WHITE)

func _pipe(c: CanvasItem, ember: float, white: bool) -> void:
	var wood := Color("a8532f") if not white else Color.WHITE
	c.draw_polyline(PackedVector2Array([Vector2(17, 15), Vector2(26, 19), Vector2(36, 18)]), LINE, 8.0)
	c.draw_polyline(PackedVector2Array([Vector2(17, 15), Vector2(26, 19), Vector2(36, 18)]), wood.lightened(0.2), 3.6)
	Ink.patch(c, _smooth("bowl", BOWL, 3), wood, 2.6)
	if white:
		return
	c.draw_line(Vector2(35, 6), Vector2(35, 14), wood.lightened(0.35), 3.0)
	c.draw_line(Vector2(33, 3.5), Vector2(45, 2.5), LINE, 5.0)
	c.draw_line(Vector2(35, 2.5), Vector2(43, 2.0), Color("ff6a2b").lerp(Color("fff0a0"), ember), 3.0)
	if ember > 0.1:
		c.draw_circle(Vector2(39, 0), 7.0 + 9.0 * ember, Color(1.0, 0.6, 0.2, 0.28 * ember))
		c.draw_circle(Vector2(39, 0), 4.0 + 5.0 * ember, Color(1.0, 0.85, 0.4, 0.4 * ember))

func _features(c: CanvasItem, mood: String, look: Dictionary, white: bool, skin: Color) -> void:
	# nose
	var nose := _smooth("nose", [Vector2(16, -5), Vector2(20, 0), Vector2(26, 5), Vector2(23, 9), Vector2(15, 8)], 3)
	c.draw_colored_polygon(nose, LIT if not white else skin)
	c.draw_polyline(PackedVector2Array([Vector2(21, 0), Vector2(26, 5), Vector2(24, 9), Vector2(17, 9)]), LINE, 2.4)
	var open := 1.0            # of the eyes
	var brow := 0.0            # inner end down = angry
	var lift := 0.0
	var glance := Vector2(1.6, 0.6)
	var small := 1.0
	match mood:
		"laugh": open = 0.0; lift = 2.0
		"wink": open = 1.0; lift = 1.0
		"ouch": open = -1.0; brow = 3.0
		"panic": open = 1.45; brow = -4.0; lift = 5.0; small = 0.6; glance = Vector2(2.2, -0.5)
		"sulk": open = 0.55; brow = 4.0; lift = -1.0; glance = Vector2(-2.5, 1.0)
		"angry": open = 0.8; brow = 5.0; lift = -1.0
		"puff": open = 0.7; brow = 1.5; lift = 1.0
		"sly": open = 0.62; brow = 2.5; glance = Vector2(2.4, 0.4)
		"tired": open = 0.4; brow = -3.0; lift = 1.0; glance = Vector2(0.5, 1.5)
		_: brow = 1.6
	if look.get("blink", false) and open > 0.0:
		open = 0.12
	for i in 2:
		var at := Vector2(5, -2) if i == 0 else Vector2(18, -4)
		var half := Vector2(7.4, 6.6) if i == 0 else Vector2(4.6, 6.0)
		var o := open
		if mood == "wink" and i == 0:
			o = 0.0
		if o < 0.0:       # squeezed shut
			c.draw_polyline(PackedVector2Array([at + Vector2(-half.x, -4), at + Vector2(half.x * 0.6, 0), at + Vector2(-half.x, 4)]) if i == 0 else PackedVector2Array([at + Vector2(half.x, -4), at + Vector2(-half.x * 0.6, 0), at + Vector2(half.x, 4)]), LINE, 3.2)
		elif o < 0.2:     # a happy arc
			c.draw_arc(at + Vector2(0, 3), half.x, PI * 1.12, PI * 1.88, 8, LINE, 3.4)
		else:
			var up := half.y * o
			var low := half.y * minf(0.62, o)
			var eye := PackedVector2Array([at + Vector2(-half.x, 1.5), at + Vector2(-half.x * 0.5, -up * 0.75), at + Vector2(half.x * 0.25, -up), at + Vector2(half.x, -up * 0.35 - 0.5),
				at + Vector2(half.x * 0.7, low * 0.8), at + Vector2(-half.x * 0.2, low)])
			c.draw_colored_polygon(eye, Color("fff6e2") if not white else skin)
			var r := 4.0 * small if i == 0 else 3.4 * small
			var q := at + glance * Vector2(0.8, 0.7)
			q.y = clampf(q.y, at.y - up + r * 0.7, at.y + low - r * 0.5)
			c.draw_circle(q, r, AMBER)
			c.draw_circle(q, r * 0.56, LINE)
			c.draw_circle(q + Vector2(-1.2, -1.4), 1.0, Color.WHITE)
			c.draw_polyline(PackedVector2Array([eye[0] + Vector2(-1.5, -0.5), eye[1], eye[2], eye[3] + Vector2(1.0, 0)]), LINE, 3.2)
			c.draw_line(eye[4], eye[5], LINE, 1.4)
		var b := at + Vector2(0, -half.y * maxf(absf(open), 0.8) - 5.0 - lift)
		var inner := 1.0 if i == 0 else -1.0
		c.draw_polyline(PackedVector2Array([b + Vector2(-half.x * 1.1 * inner, 1.5 - brow * 0.6), b + Vector2(0, -1.5), b + Vector2(half.x * inner, brow)]), LINE, 3.8 if i == 0 else 3.2)
	# mouth
	var teeth := Color("fff6e2") if not white else skin
	var dark := Color("4a1424") if not white else skin
	match mood:
		"laugh":
			var m := _smooth("laugh", [Vector2(1, 9), Vector2(10, 12), Vector2(19, 10), Vector2(16, 19), Vector2(9, 21), Vector2(4, 17)], 3)
			Ink.patch(c, m, dark, 2.6)
			c.draw_colored_polygon(PackedVector2Array([Vector2(3, 10.5), Vector2(10, 13), Vector2(17.5, 11.5), Vector2(16, 14.5), Vector2(10, 16), Vector2(5, 14)]), teeth)
			c.draw_circle(Vector2(10.5, 18.6), 2.4, Color("d2566a") if not white else skin)
		"ouch", "panic":
			Ink.patch(c, _smooth("cry", [Vector2(5, 13), Vector2(10, 10), Vector2(16, 13), Vector2(15, 19), Vector2(10, 21), Vector2(6, 18)], 3), dark, 2.6)
			c.draw_line(Vector2(8, 13), Vector2(14, 13.4), teeth, 2.4)
		"angry":
			var m := PackedVector2Array([Vector2(4, 13), Vector2(11, 11), Vector2(19, 12), Vector2(18, 18), Vector2(10, 18.5), Vector2(5, 18)])
			Ink.patch(c, m, teeth, 2.6)
			for i in 3:
				c.draw_line(Vector2(8 + i * 3.6, 12), Vector2(8 + i * 3.4, 18), LINE, 1.4)
		"sulk":
			c.draw_polyline(PackedVector2Array([Vector2(7, 18), Vector2(11, 15), Vector2(16, 16.5)]), LINE, 3.2)
		"puff", "blow":
			c.draw_circle(Vector2(18, 15), 3.6, LINE)
		"tired":
			Ink.patch(c, _smooth("pant", [Vector2(6, 13), Vector2(11, 12), Vector2(16, 14), Vector2(13, 18), Vector2(8, 18)], 3), dark, 2.4)
		_:
			var m := _smooth("grin", [Vector2(-1, 8), Vector2(6, 13), Vector2(13, 13.5), Vector2(20, 10.5), Vector2(16, 17), Vector2(9, 18), Vector2(3, 14)], 3)
			Ink.patch(c, m, teeth, 2.4)
			c.draw_polyline(PackedVector2Array([Vector2(3, 12), Vector2(9, 15.4), Vector2(17, 13.6)]), Color(LINE, 0.55), 1.4)
			c.draw_line(Vector2(-3, 7), Vector2(0, 9.5), LINE, 2.4)
