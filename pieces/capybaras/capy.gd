extends RefCounted
## The capybara. One rig, five animals. Local space: x forward, y down, feet at 0, an adult is about 180 px long.
## A pose is a dictionary of numbers; the same numbers always give the same picture. Nothing is remembered between two pictures
## (the few smooth shapes kept below are built once from constants).
const INK := Color("1b1020")

## size = scale on the road; stride = px walked in one cycle of the legs (at that size); lid = how sleepy; sag = how low the belly hangs
const FAMILY := [
	{"size": 0.86, "stride": 48.0, "lid": 0.6, "sag": 5.0, "fur": [Color("dcb083"), Color("a97755"), Color("774c47"), Color("4b2d38")]},
	{"size": 0.98, "stride": 54.0, "lid": 0.5, "sag": 4.0, "fur": [Color("d98d4a"), Color("a25a33"), Color("6f3a37"), Color("44222f")]},
	{"size": 0.84, "stride": 48.0, "lid": 0.46, "sag": 2.0, "fur": [Color("efab60"), Color("c07742"), Color("84493b"), Color("512a34")]},
	{"size": 0.68, "stride": 40.0, "lid": 0.42, "sag": -1.0, "fur": [Color("f3b468"), Color("c67d41"), Color("884c3a"), Color("532b34")]},
	{"size": 0.47, "stride": 24.0, "lid": 0.12, "sag": -2.0, "fur": [Color("ffd08c"), Color("dc9853"), Color("9d5d43"), Color("5f3238")]},
]

const BODY := [Vector2(-80, -40), Vector2(-88, -60), Vector2(-76, -82), Vector2(-46, -92), Vector2(-12, -89), Vector2(18, -87), Vector2(40, -93),
	Vector2(62, -80), Vector2(65, -54), Vector2(54, -33), Vector2(30, -23), Vector2(0, -17), Vector2(-32, -18), Vector2(-60, -24)]
const HEAD_SIDE := [Vector2(-18, -8), Vector2(-11, -25), Vector2(5, -33), Vector2(24, -33), Vector2(42, -29), Vector2(58, -27), Vector2(70, -19),
	Vector2(73, -4), Vector2(68, 9), Vector2(56, 15), Vector2(36, 20), Vector2(12, 22), Vector2(-9, 14)]
const HEAD_FRONT := [Vector2(-4, -4), Vector2(0, -22), Vector2(11, -33), Vector2(31, -33), Vector2(42, -22), Vector2(46, -4), Vector2(50, 12),
	Vector2(45, 25), Vector2(33, 31), Vector2(21, 32), Vector2(9, 31), Vector2(-3, 25), Vector2(-8, 12)]
## legs: rest position and how much each point follows the foot (0 = the body, 1 = the foot)
const HIND := [Vector2(-76, -42), Vector2(-71, -27), Vector2(-62, -15), Vector2(-63, -5), Vector2(-60, 0), Vector2(-37, 0), Vector2(-34, -4), Vector2(-42, -9), Vector2(-48, -15), Vector2(-40, -25), Vector2(-32, -38)]
const FORE := [Vector2(20, -44), Vector2(25, -25), Vector2(30, -13), Vector2(29, -4), Vector2(31, 0), Vector2(51, 0), Vector2(54, -4), Vector2(47, -8), Vector2(43, -14), Vector2(45, -25), Vector2(53, -44)]
const FOLLOW := [0.0, 0.25, 0.8, 1.0, 1.0, 1.0, 1.0, 1.0, 0.92, 0.35, 0.0]
const STANCE := 0.68   # part of the cycle in which a foot stands still on the ground

const HAUNCH := [Vector2(-70, -72), Vector2(-54, -74), Vector2(-38, -66), Vector2(-28, -50), Vector2(-29, -34), Vector2(-42, -26), Vector2(-60, -28), Vector2(-74, -40), Vector2(-79, -56)]
const HAUNCH_LIT := [Vector2(-71, -72), Vector2(-55, -75), Vector2(-42, -69), Vector2(-45, -62), Vector2(-57, -64), Vector2(-67, -57), Vector2(-73, -47), Vector2(-78, -57)]
const HAUNCH_LINE := [Vector2(-43, -69), Vector2(-33, -60), Vector2(-27, -47), Vector2(-28, -34)]
const SHOULDER_LINE := [Vector2(12, -66), Vector2(19, -56), Vector2(20, -44), Vector2(17, -33)]
const HAIR_DARK := [Vector2(-18, -62), Vector2(-27, -57), Vector2(-4, -58), Vector2(-13, -53), Vector2(-14, -46), Vector2(-23, -42), Vector2(4, -44), Vector2(-5, -39),
	Vector2(30, -58), Vector2(23, -51), Vector2(40, -48), Vector2(34, -42), Vector2(-60, -48), Vector2(-67, -42), Vector2(-48, -44), Vector2(-55, -37),
	Vector2(-6, -34), Vector2(-15, -31), Vector2(-20, -34), Vector2(-26, -32), Vector2(8, -56), Vector2(1, -52), Vector2(34, -36), Vector2(29, -31)]
const HAIR_LIT := [Vector2(-52, -84), Vector2(-62, -79), Vector2(-34, -85), Vector2(-44, -81), Vector2(-14, -83), Vector2(-24, -78), Vector2(6, -82), Vector2(-4, -77),
	Vector2(24, -78), Vector2(15, -72), Vector2(-24, -73), Vector2(-33, -68), Vector2(0, -72), Vector2(-9, -67), Vector2(-40, -75), Vector2(-48, -71)]
const EAR := [Vector2(-6, 5), Vector2(-9, -3), Vector2(-6, -11), Vector2(1, -13), Vector2(7, -7), Vector2(6, 4)]
const OVAL := [Vector2(1, 0), Vector2(0.81, 0.59), Vector2(0.31, 0.95), Vector2(-0.31, 0.95), Vector2(-0.81, 0.59), Vector2(-1, 0), Vector2(-0.81, -0.59), Vector2(-0.31, -0.95), Vector2(0.31, -0.95), Vector2(0.81, -0.59)]

var haunch := soft(PackedVector2Array(HAUNCH))
var haunch_lit := soft(PackedVector2Array(HAUNCH_LIT))
var ear_shape := soft(PackedVector2Array(EAR))
var oval := PackedVector2Array(OVAL)
var hair_dark := PackedVector2Array(HAIR_DARK)
var hair_lit := PackedVector2Array(HAIR_LIT)

## Closed smooth line through the points, 4 steps between two of them.
static func soft(p: PackedVector2Array) -> PackedVector2Array:
	var n := p.size()
	var out := PackedVector2Array()
	out.resize(n * 4)
	var a := p[n - 1]
	var b := p[0]
	var c := p[1]
	for i in n:
		var d := p[(i + 2) % n]
		var k := i * 4
		out[k] = b
		out[k + 1] = a * -0.0703125 + b * 0.8671875 + c * 0.2265625 + d * -0.0234375
		out[k + 2] = (b + c) * 0.5625 - (a + d) * 0.0625
		out[k + 3] = a * -0.0234375 + b * 0.2265625 + c * 0.8671875 + d * -0.0703125
		a = b
		b = c
		c = d
	return out

## Where a foot is in its cycle: x forward and back, y lift. phase 0 to 1.
static func foot(phase: float, reach: float, lift: float) -> Vector2:
	var f := fposmod(phase, 1.0)
	if f < STANCE:
		return Vector2(reach * (1.0 - 2.0 * f / STANCE), 0.0)
	var g := (f - STANCE) / (1.0 - STANCE)
	return Vector2(reach * (2.0 * g * g * (3.0 - 2.0 * g) - 1.0), -lift * sin(g * PI))

func draw(c: CanvasItem, at: Vector2, size: float, who: int, p: Dictionary) -> void:
	var look: Dictionary = FAMILY[who]
	var fur: Array = look.fur
	var lit: Color = fur[0]
	var mid: Color = fur[1]
	var shade: Color = fur[2]
	var deep: Color = fur[3]
	var baby := who == 4
	var dir: float = p.get("dir", 1.0)
	var ph: float = p.get("ph", 0.0)
	var go: float = p.get("go", 0.0)
	var breath: float = p.get("breath", 0.0)
	var sit: float = p.get("sit", 0.0)
	var turn: float = p.get("turn", 0.0)
	var nod: float = p.get("nod", 0.0)
	var squash: Vector2 = p.get("squash", Vector2.ONE)
	var root := Transform2D(0.0, Vector2(dir * size * squash.x, size * squash.y), 0.0, at)
	var thick := 3.2 / size if size > 0.6 else 2.5 / size

	# ---- the gait: near hind, near fore, far hind, far fore, a quarter of the cycle apart
	var reach: float = float(look.stride) / size * STANCE * 0.5 * go
	var nh := foot(ph, reach, 8.0 * go)
	var nf := foot(ph + 0.75, reach, 7.0 * go)
	var fh := foot(ph + 0.5, reach, 8.0 * go)
	var ff := foot(ph + 0.25, reach, 7.0 * go)
	var hips := 2.4 * sin(TAU * (2.0 * ph + 0.1)) * go
	var withers := 2.2 * sin(TAU * (2.0 * ph + 0.62)) * go
	var sway := 2.2 * sin(TAU * (2.0 * ph - 0.12)) * go     # the belly comes later

	# ---- the body turns around the fore feet to sit down
	var lean := -0.32 * sit
	var body := Transform2D(lean, Vector2(34, -40)) * Transform2D(0.0, Vector2(-34, 40 - 3.0 * sit))
	var hip := body * Vector2(-50, -40) - Vector2(-50, -40)
	var narrow := 9.0 if baby else 0.0

	# ---- far legs
	c.draw_set_transform_matrix(root)
	_leg(c, HIND, Vector2(10 + narrow, -4) + hip, Vector2(10 + narrow, -5) + fh + Vector2(24, 0) * sit, shade, deep, thick)
	_leg(c, FORE, Vector2(9 - narrow * 0.5, -4), Vector2(9 - narrow * 0.5, -5) + ff, shade, deep, thick)

	# ---- body
	var neck := body * Vector2(34, -74) + Vector2(1.2 * sin(TAU * (2.0 * ph - 0.2)) * go, 2.2 * sin(TAU * (2.0 * ph + 0.45)) * go - breath * 0.6)
	var pull := body.affine_inverse() * neck - Vector2(34, -74)
	var sag: float = look.sag
	var b := PackedVector2Array(BODY)
	b[0].y += hips
	b[1].y += hips * 1.2
	b[2].y += hips * 1.3
	b[3].y += hips * 0.9
	b[4].y += (hips + withers) * 0.4 - breath * 0.5 + maxf(sag, 0.0) * 0.4
	b[5].y += withers * 1.2 - breath * 0.5
	b[6] += pull
	b[7] += pull
	b[8] += pull * 0.8
	b[9].y += withers * 0.5
	b[10].y += sway * 0.7 + sag * 0.5
	b[11].y += sway * 1.3 + breath + sag
	b[12].y += sway * 1.2 + breath + sag
	b[13].y += sway * 0.5 + sag * 0.3
	if baby:
		for i in 6:
			b[i].x *= 0.88
		b[12].x *= 0.88
		b[13].x *= 0.88
	var o := soft(b)
	c.draw_set_transform_matrix(root * body)
	c.draw_colored_polygon(o, mid)
	c.draw_colored_polygon(_band(o, 31, 57, Vector2(-8, -60), 0.42, 0.05), shade)
	c.draw_colored_polygon(_band(o, 37, 55, Vector2(-8, -60), 0.2, 0.03), deep)
	c.draw_colored_polygon(_band(o, 4, 26, Vector2(-8, -50), 0.42, 0.05), lit)
	c.draw_polyline(_closed(o), INK, thick, true)
	# haunch and shoulder: only a fold in the fur
	var push := Vector2(nh.x * 0.32 + narrow, hips * 0.8 + nh.y * 0.3) + Vector2(4, 2) * sit
	c.draw_colored_polygon(Transform2D(0.0, push) * haunch, mid)
	c.draw_colored_polygon(Transform2D(0.0, push) * haunch_lit, lit)
	c.draw_polyline(_move(HAUNCH_LINE, push), deep, thick * 0.7, true)
	var roll := Vector2(nf.x * 0.25, withers + nf.y * 0.3)
	c.draw_polyline(_move(SHOULDER_LINE, roll), shade, thick * 0.7, true)
	c.draw_multiline(hair_dark, shade, thick * 0.55)
	c.draw_multiline(hair_lit, lit.lightened(0.25), thick * 0.5)

	# ---- near legs
	c.draw_set_transform_matrix(root)
	_leg(c, HIND, hip + Vector2(push.x, 0), nh + Vector2(26, 0) * sit + Vector2(narrow, 0), mid, deep, thick)
	_leg(c, FORE, Vector2(roll.x - narrow * 0.5, 0), nf + Vector2(-narrow * 0.5, 0), mid, deep, thick)

	# ---- head
	var grow := 1.4 if baby else 1.0
	_head(c, root * Transform2D(nod, Vector2(grow, grow), 0.0, neck + (Vector2(-2, -4) if baby else Vector2(4, -4))), who, turn, p, thick / grow, lit, mid, shade, deep)
	c.draw_set_transform(Vector2.ZERO)

static func _move(p: Array, by: Vector2) -> PackedVector2Array:
	return Transform2D(0.0, by) * PackedVector2Array(p)

static func _closed(o: PackedVector2Array) -> PackedVector2Array:
	var out := o.duplicate()
	out.append(o[0])
	out.append(o[1])
	return out

## A band along the outline from point a to point b: its inner edge goes toward the core, with a ragged edge like fur.
static func _band(o: PackedVector2Array, a: int, b: int, core: Vector2, deep: float, rag: float) -> PackedVector2Array:
	var n := o.size()
	var out := PackedVector2Array()
	for i in range(a, b + 1):
		out.append(o[i % n])
	for i in range(b - 1, a, -1):
		var u := float(i - a) / (b - a)
		out.append(o[i % n].lerp(core, deep * sqrt(sin(u * PI)) * 0.8 + 0.04 + (rag if i % 2 == 0 else 0.0)))
	return out

static func _leg(c: CanvasItem, rest: Array, hip: Vector2, step: Vector2, col: Color, dark: Color, thick: float) -> void:
	var p := PackedVector2Array()
	for i in 11:
		var w: float = FOLLOW[i]
		var q: Vector2 = rest[i]
		p.append(q + hip * (1.0 - w) + step * w)
	var o := soft(p)
	c.draw_colored_polygon(o, col)
	var sole := o.slice(10, 32)
	c.draw_colored_polygon(sole, dark)
	c.draw_polyline(o.slice(1, 41), INK, thick, true)
	c.draw_multiline(PackedVector2Array([p[5] + Vector2(-3, -1), p[5] + Vector2(-6, -5), p[5] + Vector2(-9, -1), p[5] + Vector2(-11, -5)]), col, thick * 0.5)

func _head(c: CanvasItem, t: Transform2D, who: int, turn: float, p: Dictionary, thick: float, lit: Color, mid: Color, shade: Color, deep: Color) -> void:
	var q := clampf(turn, 0.0, 1.0)
	if turn > 1.0:      # past the camera: the same head, mirrored
		q = 2.0 - turn
		t = t * Transform2D(0.0, Vector2(-1, 1), 0.0, Vector2(42, 0))
	c.draw_set_transform_matrix(t)
	var lid: float = p.get("lid", FAMILY[who].lid)
	var chew: float = p.get("chew", 0.0)
	var ear: float = p.get("ear", 0.0)
	var h := PackedVector2Array()
	for i in 13:
		var a: Vector2 = HEAD_SIDE[i]
		var b: Vector2 = HEAD_FRONT[i]
		h.append(a.lerp(b, q))
	h[9] += Vector2(chew * 2.0, absf(chew))
	h[8] += Vector2(chew, 0)
	h[10] += Vector2(chew, 0)
	var o := soft(h)
	var core := Vector2(26, -5).lerp(Vector2(21, 0), q)
	_ear(c, Vector2(17, -31).lerp(Vector2(38, -28), q), 0.25 + 0.4 * q - ear * 0.3, 0.85 + 0.1 * q, shade, deep, thick)
	c.draw_colored_polygon(o, mid)
	c.draw_colored_polygon(_band(o, 28, 49, core, 0.45, 0.05), shade)
	c.draw_colored_polygon(_band(o, 1, 24, core, 0.42, 0.05), lit)
	# the dark end of the muzzle
	var nose := soft(PackedVector2Array([Vector2(60, -25).lerp(Vector2(7, -4), q), Vector2(68, -21).lerp(Vector2(21, -7), q), Vector2(72, -11).lerp(Vector2(35, -4), q),
		Vector2(71, 1).lerp(Vector2(31, 8), q), Vector2(65, -1).lerp(Vector2(21, 12), q), Vector2(61, -10).lerp(Vector2(11, 8), q)]))
	c.draw_colored_polygon(nose, deep)
	c.draw_polyline(_closed(o) if q > 0.5 else o.slice(5, 48), INK, thick, true)
	# nostrils
	_drop(c, Vector2(66, -14).lerp(Vector2(13, 0), q), Vector2(3.6, 2.2), 0.7 - 0.2 * q, INK)
	if q > 0.45:
		_drop(c, Vector2(71, -13).lerp(Vector2(29, 0), q), Vector2(3.6, 2.2), -0.5 * q, INK)
	# mouth: a small calm smile
	if q < 0.5:
		c.draw_polyline(PackedVector2Array([Vector2(71, 3), Vector2(65 + chew, 7), Vector2(57 + chew, 9), Vector2(49 + chew, 8), Vector2(43, 4), Vector2(41, 0)]), INK, thick * 0.7, true)
	else:
		c.draw_line(Vector2(21, 11), Vector2(21 + chew, 18), INK, thick * 0.6)
		c.draw_polyline(PackedVector2Array([Vector2(6, 16), Vector2(9 + chew, 20), Vector2(14 + chew, 22), Vector2(19 + chew, 21), Vector2(21 + chew, 18), Vector2(23 + chew, 21), Vector2(28 + chew, 22), Vector2(33 + chew, 20), Vector2(36, 16)]), INK, thick * 0.65, true)
	# eyes
	_eye(c, Vector2(27, -18).lerp(Vector2(4, -12), q), 1.0 - 0.15 * q, lid, 1.0, thick, lit, mid, who == 4)
	if q > 0.4:
		_eye(c, Vector2(44, -20).lerp(Vector2(38, -12), q), clampf((q - 0.4) * 2.0, 0.1, 0.85), lid, -1.0, thick, lit, mid, who == 4)
	_ear(c, Vector2(2, -29).lerp(Vector2(4, -28), q), -0.45 - 0.2 * q + ear, 1.0, mid, deep, thick)

func _ear(c: CanvasItem, at: Vector2, a: float, size: float, col: Color, inner: Color, thick: float) -> void:
	var t := Transform2D(a, Vector2(size, size), 0.0, at)
	var o := t * ear_shape
	c.draw_colored_polygon(o, col)
	c.draw_polyline(o.slice(0, 22), INK, thick, true)
	c.draw_colored_polygon(Transform2D(a, Vector2(size, size) * 0.5, 0.0, at + Vector2(0, -2) * size) * ear_shape, inner)

func _drop(c: CanvasItem, at: Vector2, r: Vector2, a: float, col: Color) -> void:
	c.draw_colored_polygon(Transform2D(a, r, 0.0, at) * oval, col)

## lid 0 = wide open, 1 = shut. fore = the side of the nose: the lid falls toward the outside, that is what makes the look gentle
func _eye(c: CanvasItem, at: Vector2, wide: float, lid: float, fore: float, thick: float, lit: Color, mid: Color, big: bool) -> void:
	var r := Vector2(6.4 * wide, 6.0) * (1.3 if big else 1.0)
	_drop(c, at + Vector2(0, 1), r + Vector2(3.4 * wide, 3.0), 0.0, lit)
	_drop(c, at, r, 0.0, INK)
	if lid < 0.85:
		_drop(c, at + Vector2(0, r.y * 0.45), Vector2(r.x * 0.55, r.y * 0.36), 0.0, Color("7a4230"))
		c.draw_circle(at + Vector2(-r.x * 0.3, r.y * (-0.5 + 1.1 * lid)), 1.7 * (1.4 if big else 1.0), Color(1, 1, 1, 0.95))
	var edge := lerpf(-1.05, 0.75, lid) * r.y
	var tilt := 1.6 * fore * wide
	c.draw_colored_polygon(PackedVector2Array([at + Vector2(-r.x - 1.5, edge + tilt), at + Vector2(-r.x * 0.8, -r.y - 2.5), at + Vector2(r.x * 0.8, -r.y - 2.5), at + Vector2(r.x + 1.5, edge - tilt)]), mid)
	c.draw_line(at + Vector2(-r.x - 2.0, edge + tilt), at + Vector2(r.x + 2.0, edge - tilt), INK, thick * 0.95, true)
