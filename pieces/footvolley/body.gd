extends RefCounted
## The footvolley players: barefoot, in shorts. pose() says where each joint wants to be, follow() moves the joints there with
## springs (so nothing changes in one frame and the hands and the hair arrive late), draw() paints them.
## Local space: x forward, y up, feet at 0. The joints live in the state, in h.j (place) and h.v (speed).
const INK := Color("1b1020")
const SAND := Color("f3bd78")
const PARTS := ["hip", "chest", "head", "ha", "hb", "fa", "fb"]
const STIFF := {"hip": 0.42, "chest": 0.36, "head": 0.30, "ha": 0.24, "hb": 0.22, "fa": 0.50, "fb": 0.46}

const LOOKS := [
	{"skin": Color("c98a5c"), "cloth": Color("21b8a6"), "trim": Color("ffe36b"), "short": Color("14786f"), "hair": Color("2c1a22")},
	{"skin": Color("9c5f40"), "cloth": Color("ff8a3c"), "trim": Color("fff1d6"), "short": Color("a83c3a"), "hair": Color("3a1a24")},
	{"skin": Color("b87850"), "cloth": Color("ff8a3c"), "trim": Color("fff1d6"), "short": Color("7a4a6a"), "hair": Color("efe6dc")}]

static func start(h: Dictionary) -> void:
	var p := pose(h, 0, Vector2.ZERO)
	h.j = {}
	h.v = {}
	for k in PARTS:
		h.j[k] = p[k]
		h.v[k] = Vector2.ZERO
	h.tilt = 0.0
	h.tail = Vector2(-24, 6)
	h.tail_v = Vector2.ZERO

static func _u(t: float, from: float, to: float) -> float:
	return clampf((t - from) / maxf(to - from, 0.001), 0.0, 1.0)

static func _io(u: float) -> float:
	return u * u * (3.0 - 2.0 * u)

## rel = where the ball is, seen from the feet: the striking part really goes there.
static func pose(h: Dictionary, clock: int, rel: Vector2) -> Dictionary:
	var t: float = h.t
	var breath := sin(clock * 0.11 + h.slot * 2.0)
	var p := {"hip": Vector2(-6, 74 + breath * 1.5), "chest": Vector2(8, 124 + breath * 2.5), "head": Vector2(20, 151 + breath * 2.5),
		"ha": Vector2(40, 98 + breath * 4), "hb": Vector2(-22, 96 - breath * 4), "fa": Vector2(26, 8), "fb": Vector2(-27, 8), "tilt": 0.0, "quick": 1.0}
	match h.st:
		"run":
			var a: float = h.stride
			var go: float = clampf(h.pace / 4.5, -1.0, 1.0)     # minus: he runs backward
			var w := maxf(absf(go), 0.55)
			p.fa = Vector2(cos(a) * 34 * w, 8 + maxf(-sin(a), 0.0) * 30 * w)
			p.fb = Vector2(-cos(a) * 34 * w, 8 + maxf(sin(a), 0.0) * 30 * w)
			p.hip = Vector2(-2, 79 + absf(sin(a)) * 6)
			p.chest = Vector2(6 + 12 * go, 131 + absf(sin(a - 0.4)) * 5)
			p.head = Vector2(12 + 17 * go, 158 + absf(sin(a - 0.8)) * 5)
			p.ha = Vector2(20 - cos(a) * 36, 106 + absf(cos(a)) * 16)
			p.hb = Vector2(2 + cos(a) * 36, 106 + absf(cos(a)) * 16)
			p.tilt = 0.1 * go
			p.quick = 1.35
		"kick":
			var n: float = h.n
			if t < n - 3.0:       # wind up: the leg goes back, the body leans over the standing foot
				var k := _io(_u(t, 0, maxf(n - 5.0, 2.0)))
				p.hip = Vector2(-4, 78)
				p.chest = Vector2(4 - 8 * k, 131)
				p.head = Vector2(12 - 5 * k, 160)
				p.fa = Vector2(20, 10).lerp(Vector2(-52, 48), k)
				p.fb = Vector2(-6, 8)
				p.ha = Vector2(-34, 124)
				p.hb = Vector2(46, 132)
			elif t <= n:
				p.hip = Vector2(2, 82)
				p.chest = Vector2(-10, 130)
				p.head = Vector2(-7, 158)
				p.fb = Vector2(-6, 8)
				p.fa = rel + Vector2(-17, -9)
				p.ha = Vector2(-48, 118)
				p.hb = Vector2(38, 142)
				p.snap = "fa"
			else:
				var k := _io(_u(t, n + 9, n + 19))
				p.hip = Vector2(6, 85).lerp(p.hip, k)
				p.chest = Vector2(-16, 131).lerp(p.chest, k)
				p.head = Vector2(-16, 159).lerp(p.head, k)
				p.fa = Vector2(74, 122).lerp(p.fa, k)
				p.fb = Vector2(-6, 8 + 7 * (1.0 - k)).lerp(p.fb, k)
				p.ha = Vector2(-54, 132).lerp(p.ha, k)
				p.hb = Vector2(26, 152).lerp(p.hb, k)
				p.tilt = -0.18 * (1.0 - k)
			p.quick = 1.5
		"chest", "guard":
			var hit: bool = h.st == "chest" and t >= h.n
			p.hip = Vector2(6, 72)
			p.chest = Vector2(-8, 120)
			p.head = Vector2(-10, 148)
			p.ha = Vector2(-50, 104)
			p.hb = Vector2(-44, 128)
			p.fa = Vector2(30, 8)
			p.fb = Vector2(-30, 8)
			p.tilt = -0.34
			if h.st == "chest" and not hit and t > h.n - 5:
				p.chest = Vector2(-14, 114)
				p.hip = Vector2(8, 66)
			elif hit:             # up on the toes, the whole chest goes to the ball
				var k := _io(_u(t, h.n + 8, h.n + 18))
				p.hip = Vector2(8, 84).lerp(p.hip, k)
				p.chest = Vector2(8, 140).lerp(p.chest, k)
				p.head = Vector2(-6, 167).lerp(p.head, k)
				p.ha = Vector2(-52, 150).lerp(p.ha, k)
				p.hb = Vector2(-58, 126).lerp(p.hb, k)
				p.tilt = -0.5 * (1.0 - k)
				p.quick = 1.5
		"head":
			var n: float = h.n
			if h.z <= 0.0:
				p.hip = Vector2(-8, 52)
				p.chest = Vector2(10, 98)
				p.head = Vector2(20, 124)
				p.ha = Vector2(-30, 62)
				p.hb = Vector2(-40, 70)
			elif t < n - 2.0:     # the bow: arms and legs behind
				p.hip = Vector2(10, 84)
				p.chest = Vector2(-10, 134)
				p.head = Vector2(-20, 159)
				p.ha = Vector2(-24, 172)
				p.hb = Vector2(-52, 150)
				p.fa = Vector2(-34, 26)
				p.fb = Vector2(-46, 40)
				p.tilt = -0.45
			else:                 # the snap
				var k := _io(_u(t, n + 5, n + 15))
				p.hip = Vector2(-8, 86).lerp(p.hip, k)
				p.chest = Vector2(10, 134).lerp(p.chest, k)
				p.head = Vector2(28, 157).lerp(p.head, k)
				p.ha = Vector2(-34, 112).lerp(p.ha, k)
				p.hb = Vector2(-44, 122).lerp(p.hb, k)
				p.fa = Vector2(36, 34).lerp(p.fa, k)
				p.fb = Vector2(20, 18).lerp(p.fb, k)
				p.tilt = 0.4 * (1.0 - k)
			p.quick = 1.6
		"bike":                   # the bicycle kick of a glowing ball
			var n: float = h.n
			if h.z <= 0.0 and t < n:
				p.hip = Vector2(-8, 50)
				p.chest = Vector2(-4, 98)
				p.head = Vector2(-4, 126)
				p.ha = Vector2(30, 60)
				p.hb = Vector2(-40, 66)
			elif t < n - 3.0:
				p.hip = Vector2(0, 96)
				p.chest = Vector2(-42, 116)
				p.head = Vector2(-64, 134)
				p.fa = Vector2(44, 70)
				p.fb = Vector2(26, 140)
				p.ha = Vector2(-20, 74)
				p.hb = Vector2(-84, 92)
				p.tilt = -0.9
			elif t <= n + 6.0:
				p.hip = Vector2(-4, 104)
				p.chest = Vector2(-48, 86)
				p.head = Vector2(-74, 92)
				p.fa = rel + Vector2(-8, -20) if t <= n else Vector2(44, 172)
				p.fb = Vector2(46, 78)
				p.ha = Vector2(-16, 44)
				p.hb = Vector2(-88, 44)
				p.tilt = -1.35
				if t >= n - 2.0 and t <= n:
					p.snap = "fa"
			else:
				p.hip = Vector2(4, 34)
				p.chest = Vector2(-38, 44)
				p.head = Vector2(-58, 62)
				p.fa = Vector2(66, 62)
				p.fb = Vector2(58, 34)
				p.ha = Vector2(-10, 12)
				p.hb = Vector2(-64, 12)
				p.tilt = -0.9
			p.quick = 1.6
		"dive":
			if t < 5.0:           # crouch, all the weight forward
				p.hip = Vector2(-10, 56)
				p.chest = Vector2(26, 88)
				p.head = Vector2(46, 104)
				p.ha = Vector2(-20, 84)
				p.hb = Vector2(-28, 70)
				p.fa = Vector2(14, 8)
				p.fb = Vector2(-40, 10)
				p.tilt = 0.5
			else:                 # the little fish: flat in the air, arms along the body, no hands
				var k := _io(_u(t, h.n - 3, h.n + 4))
				p.hip = Vector2(-4, 38).lerp(Vector2(-4, 15), k)
				p.chest = Vector2(44, 42).lerp(Vector2(42, 15), k)
				p.head = Vector2(72, 47).lerp(Vector2(70, 24), k)
				p.ha = Vector2(4, 62).lerp(Vector2(-6, 26), k)
				p.hb = Vector2(16, 18).lerp(Vector2(20, 6), k)
				p.fa = Vector2(-84, 54).lerp(Vector2(-72, 38), k)
				p.fb = Vector2(-82, 32).lerp(Vector2(-84, 10), k)
				p.tilt = -0.25
			p.quick = 1.7
		"buried":                 # head under the sand, legs in the air
			var kick := sin(t * 0.62) * (1.0 - 0.5 * _u(t, 30, 44))
			var pull := _io(_u(t, 34, 40)) * absf(sin(t * 0.9)) * 7.0
			p.hip = Vector2(50 + 3 * kick, 60 + pull)
			p.chest = Vector2(62, 14 + pull)
			p.head = Vector2(66, -12)
			p.ha = Vector2(92, 6)
			p.hb = Vector2(34, 6)
			p.fa = Vector2(66 + 24 * kick, 134 + 8 * kick)
			p.fb = Vector2(34 - 24 * kick, 130 - 8 * kick)
			p.quick = 1.2
		"splat":                  # sitting in the sand with a face full of it
			p.hip = Vector2(-14, 17)
			p.chest = Vector2(-26, 66)
			p.head = Vector2(-20, 95 + breath)
			p.ha = Vector2(-52, 10)
			p.hb = Vector2(-2, 10)
			p.fa = Vector2(58, 14)
			p.fb = Vector2(48, 9)
			if t > 34.0:
				p.ha = Vector2(4 + 7 * sin(t * 0.7), 96)
				p.tilt = 0.18 * sin(t * 0.7)
		"rise":                   # on one knee, then up, shaking the sand off
			var k := _io(_u(t, 6, h.n))
			p.hip = Vector2(-10, 34).lerp(p.hip, k)
			p.chest = Vector2(16, 74).lerp(p.chest, k)
			p.head = Vector2(28, 98).lerp(p.head, k)
			p.ha = Vector2(40, 10).lerp(p.ha, k)
			p.fa = Vector2(24, 8)
			p.fb = Vector2(-48, 9).lerp(p.fb, k)
			p.tilt = 0.3 * sin(t * 1.1) * (1.0 - _u(t, 8, h.n + 4))
			p.quick = 1.3
		"laugh":
			var ha := absf(sin(t * 0.34))
			p.hip = Vector2(-14, 72)
			p.chest = Vector2(8 - 12 * ha, 116 + 8 * ha)
			p.head = Vector2(18 - 20 * ha, 142 + 9 * ha)
			p.ha = Vector2(64, 124 + 7 * ha)
			p.hb = Vector2(14, 90)
			p.fa = Vector2(20, 8)
			p.tilt = -0.42 * ha
		"cheer":
			var hop := absf(sin(t * 0.17))
			p.hip = Vector2(-2, 78 + 22 * hop)
			p.chest = Vector2(0, 130 + 22 * hop)
			p.head = Vector2(2, 159 + 24 * hop)
			p.ha = Vector2(36, 186 + 26 * hop)
			p.hb = Vector2(-34, 186 + 26 * hop)
			p.fa = Vector2(20, 8 + 26 * hop)
			p.fb = Vector2(-22, 8 + 32 * hop)
			p.tilt = -0.2
			p.quick = 1.3
		"sad":
			p.hip = Vector2(-6, 76)
			p.chest = Vector2(8, 122)
			p.head = Vector2(20, 144 + 2 * breath)
			p.ha = Vector2(28, 168)
			p.hb = Vector2(-2, 166)
			p.fa = Vector2(15, 8)
			p.fb = Vector2(-16, 8)
			p.tilt = 0.4 + 0.12 * sin(t * 0.2)
		"ride":                   # carried by the crabs, like on a surf board
			var roll := sin(t * 0.13)
			p.hip = Vector2(6 * roll, 62 + 4 * absf(roll))
			p.chest = Vector2(-6 * roll, 112 + 5 * absf(roll))
			p.head = Vector2(-10 * roll, 142 + 6 * absf(roll))
			p.ha = Vector2(46, 158 + 16 * sin(t * 0.26))
			p.hb = Vector2(-46, 158 - 16 * sin(t * 0.26))
			p.fa = Vector2(34, 8)
			p.fb = Vector2(-34, 8)
			p.tilt = -0.16 * roll
	return p

static func follow(h: Dictionary, clock: int, rel: Vector2) -> void:
	var p := pose(h, clock, rel)
	var before: Vector2 = h.j.head
	for k in PARTS:
		var at: Vector2 = h.j[k]
		var v: Vector2 = h.v[k]
		var to: Vector2 = p[k]
		if p.get("snap", "") == k:
			v = (to - at) * 0.7
			at = at.lerp(to, 0.62 if h.t < h.n else 1.0)
		else:
			v = (v + (to - at) * minf(STIFF[k] * p.quick, 0.75)) * 0.54
			at += v
		h.j[k] = at
		h.v[k] = v
	h.tilt = lerpf(h.tilt, p.tilt, 0.3)
	# the hair hangs from the head, and is late
	var moved: Vector2 = (h.j.head - before) + Vector2(h.pace, h.vz)
	var tail: Vector2 = h.tail - moved * 0.9
	var tail_v: Vector2 = (h.tail_v + (Vector2(-25, -7 + 2.0 * sin(clock * 0.13)) - tail) * 0.13) * 0.8
	h.tail = (tail + tail_v).limit_length(44.0)
	h.tail_v = tail_v

# ---------------------------------------------------------------- drawing

static func joint(a: Vector2, b: Vector2, l1: float, l2: float, bend: float) -> Vector2:
	var d := b - a
	var far := clampf(d.length(), absf(l1 - l2) + 0.01, l1 + l2 - 0.01)
	var along := (l1 * l1 - l2 * l2 + far * far) / (2.0 * far)
	var u := d.normalized() if d.length_squared() > 0.001 else Vector2(0, 1)
	return a + u * along + u.orthogonal() * sqrt(maxf(l1 * l1 - along * along, 0.0)) * bend

static func _cone(c: CanvasItem, a: Vector2, b: Vector2, ra: float, rb: float, col: Color) -> void:
	c.draw_circle(b, rb, col)
	if a.distance_squared_to(b) > 1.0:
		var n := (b - a).orthogonal().normalized()
		c.draw_colored_polygon(PackedVector2Array([a + n * ra, b + n * rb, b - n * rb, a - n * ra]), col)

## Two parts and a joint: ink, a dark side, a lit side.
static func limb(c: CanvasItem, a: Vector2, m: Vector2, b: Vector2, ra: float, rm: float, rb: float, col: Color) -> void:
	c.draw_circle(a, ra + 3.0, INK)
	_cone(c, a, m, ra + 3.0, rm + 3.0, INK)
	_cone(c, m, b, rm + 3.0, rb + 3.0, INK)
	var dark := col.darkened(0.24)
	c.draw_circle(a, ra, dark)
	_cone(c, a, m, ra, rm, dark)
	_cone(c, m, b, rm, rb, dark)
	var up := Vector2(-0.24, -0.28)
	_cone(c, a + up * ra, m + up * rm, ra * 0.68, rm * 0.68, col)
	_cone(c, m + up * rm, b + up * rb, rm * 0.68, rb * 0.62, col)

static func smooth(p: PackedVector2Array, per := 4) -> PackedVector2Array:
	var out := PackedVector2Array()
	var n := p.size()
	for i in n:
		var a := p[(i + n - 1) % n]
		var b := p[i]
		var d := p[(i + 1) % n]
		var e := p[(i + 2) % n]
		for k in per:
			var u := float(k) / per
			out.append(0.5 * (2.0 * b + (d - a) * u + (2.0 * a - 5.0 * b + 4.0 * d - e) * u * u + (3.0 * b - a - 3.0 * d + e) * u * u * u))
	return out

static func shape(c: CanvasItem, p: PackedVector2Array, col: Color, line := 3.0) -> void:
	c.draw_colored_polygon(p, col)
	if line > 0.0:
		var q := p.duplicate()
		q.append(p[0])
		q.append(p[1])
		c.draw_polyline(q, INK, line)

static func _y(v: Vector2) -> Vector2:
	return Vector2(v.x, -v.y)

static func _foot(c: CanvasItem, base: Transform2D, knee: Vector2, at: Vector2, col: Color) -> void:
	var up := clampf((-at.y - 11.0) / 20.0, 0.0, 1.0)
	var ang := wrapf((at - knee).angle() - PI * 0.5, -PI, PI) * up + 0.35 * up
	c.draw_set_transform_matrix(base * Transform2D(ang, at))
	var foot := PackedVector2Array([Vector2(-9, -4), Vector2(-4, -8), Vector2(5, -6), Vector2(14, -1), Vector2(22, 1), Vector2(24, 5), Vector2(20, 8), Vector2(4, 6), Vector2(-6, 8), Vector2(-10, 4)])
	shape(c, foot, col, 3.0)
	c.draw_line(Vector2(-3, -4), Vector2(17, 1), col.lightened(0.2), 3.0)
	c.draw_line(Vector2(17, 2), Vector2(18, 7), INK, 1.5)
	c.draw_line(Vector2(20.5, 2.5), Vector2(21, 7), INK, 1.2)
	c.draw_set_transform_matrix(base)

static func _hand(c: CanvasItem, elbow: Vector2, at: Vector2, col: Color) -> void:
	var d := (at - elbow).normalized()
	var n := d.orthogonal()
	for i in 3:
		var tip := at + d * (13.0 - absf(i - 1.0) * 2.0) + n * (i - 1) * 6.0
		c.draw_line(at, tip, INK, 8.0)
		c.draw_circle(tip, 4.0, INK)
	c.draw_line(at, at + n * 10.0 + d * 4.0, INK, 8.0)
	c.draw_circle(at, 9.5, INK)
	for i in 3:
		c.draw_line(at, at + d * (13.0 - absf(i - 1.0) * 2.0) + n * (i - 1) * 6.0, col, 4.0)
	c.draw_line(at, at + n * 9.5 + d * 4.0, col, 4.0)
	c.draw_circle(at, 6.8, col)
	c.draw_circle(at + Vector2(-1.5, -2), 3.6, col.lightened(0.16))

static func mood(h: Dictionary) -> String:
	match h.st:
		"laugh", "cheer", "ride":
			return "joy"
		"splat", "sad", "sunk", "rise":
			return "ouch"
		"kick", "head", "bike", "dive", "chest":
			return "bite" if h.t < h.n + 8 else "calm"
	return "calm"

static func draw(c: CanvasItem, h: Dictionary, at: Vector2, clock: int, look_at: Vector2) -> void:
	var look: Dictionary = LOOKS[h.look]
	var skin: Color = look.skin
	var far_skin := skin.darkened(0.2)
	var j: Dictionary = h.j
	var face: float = h.face
	if absf(face) < 0.2:
		face = 0.2 if face >= 0.0 else -0.2
	var base := Transform2D(Vector2(face, 0), Vector2(0, 1), at)
	c.draw_set_transform_matrix(base)
	var hip := _y(j.hip)
	var chest := _y(j.chest)
	var head := _y(j.head)
	var under: bool = h.st == "buried" and h.t > 3
	var spine := chest - hip
	if spine.length_squared() < 100.0:
		spine = Vector2(0, -50)
	var side := spine.normalized().orthogonal() * -1.0      # to the front of the body
	var top := hip + spine
	if h.look == 1 and not under:
		_mane(c, h, head, look)
	# far side
	var hb := _y(j.hb)
	var sb := top - side * 11.0 - spine.normalized() * 1.0
	var eb := joint(sb, hb, 34, 33, -1)
	hb = sb + (hb - sb).limit_length(66.0)
	limb(c, sb, eb, hb, 9.5, 7.5, 6.0, far_skin)
	_hand(c, eb, hb, far_skin)
	var fb := hip + (_y(j.fb) - hip).limit_length(85.0)
	_leg(c, base, hip - side * 6.0, fb, far_skin, look.short.darkened(0.25), look.trim.darkened(0.25))
	# body
	var axis := spine.normalized()
	var long := spine.length()
	var belly := 9.0 if h.look == 2 else 0.0
	var pts := PackedVector2Array()
	for q in [Vector2(-0.12, -13), Vector2(0.3, -12), Vector2(0.72, -18), Vector2(1.03, -17), Vector2(1.17, -5), Vector2(1.16, 7), Vector2(0.98, 17), Vector2(0.68, 18 + belly * 0.4), Vector2(0.3, 12 + belly), Vector2(-0.12, 13 + belly * 0.5)]:
		pts.append(hip + axis * long * q.x + side * q.y)
	var torso := smooth(pts, 3)
	var cloth: Color = look.cloth
	c.draw_colored_polygon(torso, cloth.darkened(0.26))
	var mid := hip + axis * long * 0.52
	var lit := PackedVector2Array()
	for q in torso:
		lit.append(mid + (q - mid) * 0.8 + Vector2(-3.0, -2.5))
	c.draw_colored_polygon(lit, cloth)
	torso.append(torso[0])
	torso.append(torso[1])
	c.draw_polyline(torso, INK, 3.5)
	c.draw_line(hip + axis * long * 0.60 - side * 12.0, hip + axis * long * 0.60 + side * (15.0 + belly * 0.5), look.trim, 5.0)
	# near leg
	var fa := hip + (_y(j.fa) - hip).limit_length(86.0)
	_leg(c, base, hip + side * 5.0, fa, skin, look.short, look.trim)
	c.draw_line(hip - side * 13.0 + axis * 7.0, hip + side * (14.0 + belly * 0.6) + axis * 7.0, INK, 8.0)
	c.draw_line(hip - side * 12.0 + axis * 7.0, hip + side * (13.0 + belly * 0.6) + axis * 7.0, look.trim, 4.0)
	# neck and head
	if not under:
		var neck := top + axis * 6.0
		c.draw_line(neck, head, INK, 17.0)
		c.draw_line(neck, head, skin.darkened(0.2), 11.0)
		_head(c, h, base, head, look, clock, look_at)
	var ha := _y(j.ha)
	var sa := top + side * 8.0 - axis * 2.0
	ha = sa + (ha - sa).limit_length(66.0)
	var ea := joint(sa, ha, 34, 33, -1)
	limb(c, sa, ea, ha, 10.0, 8.0, 6.5, skin)
	c.draw_line(sa - side * 7.0 + axis * 5.0, sa + side * 5.0 + axis * 6.0, cloth, 7.0)
	_hand(c, ea, ha, skin)
	c.draw_set_transform_matrix(Transform2D())

static func _leg(c: CanvasItem, base: Transform2D, hip: Vector2, foot: Vector2, skin: Color, short: Color, trim: Color) -> void:
	var knee := joint(hip, foot, 43, 43, -1)
	_foot(c, base, knee, foot, skin)
	limb(c, hip, knee, foot, 13.5, 10.5, 6.5, skin)
	var calf := knee.lerp(foot, 0.36) + (foot - knee).orthogonal().normalized() * 2.5
	c.draw_circle(calf, 9.0, skin.darkened(0.1))
	var hem := hip.lerp(knee, 0.72)
	limb(c, hip, hip.lerp(knee, 0.4), hem, 14.0, 14.5, 14.5, short)
	var n := (knee - hip).orthogonal().normalized()
	c.draw_line(hem - n * 13.0, hem + n * 13.0, trim, 4.0)

## The big curly tail of the second player: beads that hang late behind the head.
static func _mane(c: CanvasItem, h: Dictionary, head: Vector2, look: Dictionary) -> void:
	var tail := Vector2(h.tail.x, -h.tail.y)
	var beads := []
	for i in 4:
		var u := i / 3.0
		beads.append([head + Vector2(-13, -6) + tail * (0.35 + 0.95 * u) + Vector2(0, 10.0 * u * u), [12.0, 15.0, 13.5, 8.5][i]])
	for b in beads:
		c.draw_circle(b[0], b[1] + 3.0, INK)
	for b in beads:
		c.draw_circle(b[0], b[1], look.hair)
	for b in beads:
		c.draw_arc(b[0] + Vector2(-1, -1), b[1] * 0.6, PI * 0.9, PI * 1.7, 6, look.hair.lightened(0.28), 3.0)

const FACE := [Vector2(-15, -9), Vector2(-7, -18), Vector2(7, -18), Vector2(16, -10), Vector2(17, 1), Vector2(15, 11), Vector2(8, 18), Vector2(-3, 16), Vector2(-13, 7)]

static func _head(c: CanvasItem, h: Dictionary, base: Transform2D, at: Vector2, look: Dictionary, clock: int, look_at: Vector2) -> void:
	var m := mood(h)
	var skin: Color = look.skin
	c.draw_set_transform_matrix(base * Transform2D(h.tilt, at))
	if h.look == 0:   # the ends of the band
		for i in 2:
			var tail := Vector2(h.tail.x, -h.tail.y) * (1.0 - 0.18 * i)
			var band := PackedVector2Array([Vector2(-14, -7), Vector2(-14, -7) + tail * 0.55 + Vector2(0, 5 * i - 5), Vector2(-14, -7) + tail * 1.15 + Vector2(0, 11 * i)])
			c.draw_polyline(band, INK, 9.0)
			c.draw_polyline(band, look.trim, 4.5)
	var face := smooth(PackedVector2Array(FACE), 3)
	shape(c, face, skin, 6.0)
	c.draw_colored_polygon(face, skin)
	c.draw_colored_polygon(PackedVector2Array([Vector2(-13, 6), Vector2(-3, 9), Vector2(10, 11), Vector2(15, 9), Vector2(8, 17), Vector2(-3, 15)]), skin.darkened(0.2))
	# ear
	c.draw_circle(Vector2(-9, 1), 5.5, INK)
	c.draw_circle(Vector2(-9, 1), 3.6, skin.darkened(0.12))
	var sandy: bool = h.sandy > 0
	if sandy:   # the mask of sand
		var cake := smooth(PackedVector2Array([Vector2(-6, -8), Vector2(4, -13), Vector2(15, -10), Vector2(19, 2), Vector2(16, 13), Vector2(8, 19), Vector2(-3, 15), Vector2(-8, 4)]), 3)
		shape(c, cake, SAND, 2.5)
		for i in 7:
			c.draw_circle(Vector2(-3 + (i * 7) % 18, -7 + (i * 5) % 20), 1.3, SAND.darkened(0.35))
	# eyes
	var blink := (clock + h.slot * 57) % 170 < 6
	var gaze := look_at.limit_length(2.4)
	for i in 2:
		var e := Vector2(4.0 + 8.8 * i, -2.5)
		var wide := 4.4 - 0.7 * i
		if m == "joy":
			c.draw_arc(e + Vector2(0, 1.5), wide, PI * 1.05, PI * 1.95, 6, INK, 2.6)
		elif m == "ouch" and sandy and (clock / 7) % 3 > 0:
			c.draw_line(e + Vector2(-3.5, -2.5 + 5.0 * i), e + Vector2(3.5, 0), INK, 2.4)
			c.draw_line(e + Vector2(-3.5, 2.5 - 5.0 * i), e + Vector2(3.5, 0), INK, 2.4)
		elif blink:
			c.draw_line(e + Vector2(-wide, 1), e + Vector2(wide, 1), INK, 2.4)
		else:
			c.draw_circle(e, wide + 1.6, INK)
			c.draw_circle(e, wide, Color("fff8ea"))
			c.draw_circle(e + gaze, 2.2, INK)
		var lift := -8.5 if m != "bite" else -6.5
		var slope := 1.8 if m == "bite" else -1.6 if m == "ouch" else 0.0
		var brow: Color = INK if h.look != 2 else Color("f4ece2")
		c.draw_line(e + Vector2(-4.5, lift - slope * (1 - 2 * i)), e + Vector2(4.5, lift + slope * (1 - 2 * i)), brow, 3.4)
	# nose
	c.draw_line(Vector2(9.5, 0), Vector2(13.5, 5), INK, 2.4)
	c.draw_line(Vector2(13.5, 5), Vector2(9, 6), INK, 2.4)
	# mouth
	if m == "joy":
		var wide := PackedVector2Array([Vector2(-1, 7), Vector2(13, 8), Vector2(10, 14.5), Vector2(4, 15), Vector2(0, 11)])
		shape(c, wide, Color("7a1f35"), 2.2)
		c.draw_line(Vector2(1, 8.6), Vector2(12, 9.2), Color("fff8ea"), 2.6)
	elif m == "bite":
		c.draw_line(Vector2(1.5, 11), Vector2(12, 10.5), INK, 6.5)
		c.draw_line(Vector2(3, 11), Vector2(11, 10.6), Color("fff8ea"), 3.0)
	elif m == "ouch":
		c.draw_circle(Vector2(7, 11.5), 4.2, INK)
		c.draw_circle(Vector2(7, 12), 2.4, Color("a8324a"))
	else:
		c.draw_line(Vector2(3, 11), Vector2(11, 10), INK, 2.4)
	if h.look == 0:
		shape(c, smooth(PackedVector2Array([Vector2(-17, 0), Vector2(-19, -10), Vector2(-14, -21), Vector2(-6, -21), Vector2(-3, -27), Vector2(4, -22), Vector2(12, -25), Vector2(13, -19), Vector2(18, -15), Vector2(13, -11), Vector2(-9, -10)]), 2), look.hair, 3.0)
		c.draw_line(Vector2(-10, -20), Vector2(4, -20), look.hair.lightened(0.3), 3.0)
		c.draw_line(Vector2(-17, -8), Vector2(17, -11), INK, 10.0)
		c.draw_line(Vector2(-16, -8), Vector2(16, -11), look.trim, 5.5)
	elif h.look == 1:
		shape(c, smooth(PackedVector2Array([Vector2(-14, 4), Vector2(-20, -6), Vector2(-15, -19), Vector2(-2, -25), Vector2(11, -22), Vector2(18, -13), Vector2(8, -13), Vector2(-6, -9)]), 2), look.hair, 3.0)
		c.draw_line(Vector2(-10, -18), Vector2(6, -21), look.hair.lightened(0.28), 3.5)
		c.draw_line(Vector2(-16, -13), Vector2(-11, 0), look.trim, 5.0)
		c.draw_circle(Vector2(-9, 8), 3.0, Color("ffd23f"))
	else:   # the old fisherman: straw hat and white moustache
		var hat := Color("f0c060")
		shape(c, smooth(PackedVector2Array([Vector2(-13, -11), Vector2(-12, -25), Vector2(-2, -31), Vector2(9, -28), Vector2(13, -12)]), 3), hat, 3.0)
		shape(c, smooth(PackedVector2Array([Vector2(-31, -7), Vector2(-14, -15), Vector2(14, -16), Vector2(31, -9), Vector2(14, -8), Vector2(-12, -6)]), 3), hat.darkened(0.08), 3.0)
		c.draw_line(Vector2(-12, -16), Vector2(13, -17), Color("a83c3a"), 4.5)
		c.draw_line(Vector2(-22, -9), Vector2(20, -11), hat.lightened(0.3), 2.0)
		shape(c, smooth(PackedVector2Array([Vector2(-1, 9), Vector2(8, 5), Vector2(18, 8), Vector2(19, 12), Vector2(9, 10), Vector2(0, 13)]), 2), look.hair, 2.4)
	c.draw_set_transform_matrix(base)

## Up to the neck in the sand: only the head is left (at = the floor).
static func draw_sunk(c: CanvasItem, h: Dictionary, at: Vector2, clock: int, look_at: Vector2) -> void:
	var look: Dictionary = LOOKS[h.look]
	var base := Transform2D(Vector2(h.face, 0), Vector2(0, 1), at)
	c.draw_set_transform_matrix(base)
	var head := Vector2(0, -26 + 1.5 * sin(clock * 0.15))
	if h.look == 1:
		_mane(c, h, head, look)
	c.draw_line(Vector2(-3, 0), head, INK, 18.0)
	c.draw_line(Vector2(-3, 0), head, look.skin.darkened(0.2), 12.0)
	_head(c, h, base, head, look, clock, look_at)
	c.draw_set_transform_matrix(Transform2D())
