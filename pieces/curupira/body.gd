extends RefCounted
## The body of the Curupira: a puppet of drawn parts on eleven joints. x forward, y down, the feet at 0.
## The parts are shapes made once from the numbers below; a drawing only moves them, so it stays cheap.
const Ink := preload("res://pieces/curupira/ink.gd")

const LINE := Color("1b1020")
const SKIN := Color("a8502e")
const SKIN_LIT := Color("d9813f")
const SKIN_DARK := Color("71303a")
const LEAF := Color("3f7d38")
const LEAF_LIT := Color("a9c43a")
const LEAF_DARK := Color("1f4a3c")
const VEIN := Color("d6f25e")          # the marks on his skin and the light of his footprints
const WOOD := Color("c98a4b")
const WOOD_LIT := Color("f0c079")
const WOOD_DARK := Color("7d4430")
const NUT := Color("9b3d24")
const NUT_TIP := Color("f3d9a0")
const FIRE := [Color("cf2027"), Color("ff6b1c"), Color("ffc233"), Color("fff6bd")]
const EYE := Color("fff2a8")
const IRIS := Color("37c27a")
const TOOTH := Color("eaf3c6")

# joints of a pose, in this order
enum { HIP, CHEST, HEAD, HAND_A, HAND_B, FOOT_A, FOOT_B, TURN, ANKLE, SPEAR, SIZE }

const THIGH := 54.0
const SHIN := 50.0
const ARM := 46.0
const FORE := 44.0

## The tongues of the hair: root on the skull, angle from straight up (minus = to the back), length, width.
const TONGUES := [
	[Vector2(-21, 2), -84.0, 50.0, 11.0], [Vector2(-22, -9), -60.0, 74.0, 14.0], [Vector2(-15, -19), -38.0, 96.0, 17.0],
	[Vector2(-5, -25), -17.0, 112.0, 18.0], [Vector2(7, -27), 2.0, 90.0, 16.0], [Vector2(17, -24), 21.0, 62.0, 13.0], [Vector2(24, -17), 46.0, 32.0, 9.0]]

## Fingers of each hand: base, first angle, first length, second angle, second length, thickness. The thumb is the last.
const HANDS := {
	"open": [[Vector2(12, -7), -28, 12, -14, 10, 7], [Vector2(15, -2), -8, 13, 6, 11, 7.5], [Vector2(14, 4), 12, 12, 28, 10, 7], [Vector2(11, 8), 34, 10, 52, 8, 6], [Vector2(4, -7), -74, 10, -46, 9, 7.5]],
	"loose": [[Vector2(12, -6), 4, 10, 46, 9, 7], [Vector2(14, -1), 14, 11, 62, 10, 7.5], [Vector2(13, 4), 26, 10, 74, 9, 7], [Vector2(10, 8), 40, 8, 88, 7, 6], [Vector2(4, -6), -24, 10, 18, 8, 7.5]],
	"claw": [[Vector2(12, -7), -44, 12, 20, 12, 7], [Vector2(15, -2), -16, 13, 42, 12, 7.5], [Vector2(14, 4), 10, 12, 66, 11, 7], [Vector2(11, 8), 36, 10, 92, 9, 6], [Vector2(4, -7), -92, 11, -30, 10, 7.5]],
	"flat": [[Vector2(12, -7), -20, 11, -20, 10, 7], [Vector2(15, -2), -6, 12, -6, 11, 7.5], [Vector2(14, 4), 8, 12, 8, 10, 7], [Vector2(11, 8), 24, 9, 24, 8, 6], [Vector2(4, -7), -70, 10, -60, 8, 7.5]],
	"whistle": [[Vector2(12, -5), -10, 13, -2, 12, 7], [Vector2(14, 1), 0, 13, 6, 12, 7.5], [Vector2(12, 6), 50, 8, 150, 7, 7], [Vector2(9, 9), 62, 7, 160, 6, 6], [Vector2(4, -7), -50, 9, 30, 8, 7.5]],
	"fist": [[Vector2(12, -6), 34, 7, 150, 6, 7.5], [Vector2(14, -1), 40, 7, 156, 7, 7.5], [Vector2(12, 4), 48, 7, 162, 6, 7.5], [Vector2(9, 8), 58, 6, 170, 5, 6.5], [Vector2(5, -6), 10, 9, 60, 7, 7.5]]}

var thigh: Dictionary
var shin: Dictionary
var arm: Dictionary
var fore: Dictionary
var foot: PackedVector2Array
var foot_shade: PackedVector2Array
var foot_lit: PackedVector2Array
var toes: Array = []
var toe_lit: Array = []
var nails: Array = []
var sole: PackedVector2Array
var sole_in: PackedVector2Array
var leaf: PackedVector2Array
var leaf_lit: PackedVector2Array
var tuft: PackedVector2Array
var tuft_lit: PackedVector2Array
var face: PackedVector2Array
var face_shade_front: PackedVector2Array
var face_shade_back: PackedVector2Array
var ear: PackedVector2Array
var ear_in: PackedVector2Array
var nose: PackedVector2Array
var eye_near: PackedVector2Array
var eye_far: PackedVector2Array
var brow: PackedVector2Array
var shaft: PackedVector2Array
var tip: PackedVector2Array
var tip_lit: PackedVector2Array
var nut: PackedVector2Array

func _init() -> void:
	thigh = _segment(THIGH, [15, 18, 18.5, 16, 13], [16, 19, 18, 15, 12.5])
	shin = _segment(SHIN, [12.5, 11.5, 10, 8, 7], [12.5, 15, 14, 9.5, 7])
	arm = _segment(ARM, [12, 13.5, 13, 10.5, 9], [12, 12, 11, 10, 9])
	fore = _segment(FORE, [9.5, 11, 10, 8, 6.5], [9.5, 11, 9.5, 7.5, 6.5])
	# the foot, seen from the side, the toes to the BACK. Origin: the ankle. The sole is 15 below
	foot = Ink.smooth(PackedVector2Array([Vector2(8, -8), Vector2(15, 0), Vector2(19, 8), Vector2(14, 15), Vector2(2, 15), Vector2(-14, 12.5), Vector2(-30, 15), Vector2(-42, 14), Vector2(-46, 7), Vector2(-40, 0), Vector2(-24, -4), Vector2(-9, -9)]), 3)
	foot_shade = Ink.smooth(PackedVector2Array([Vector2(17, 7), Vector2(13, 14), Vector2(2, 14), Vector2(-14, 11.5), Vector2(-30, 14), Vector2(-42, 13), Vector2(-30, 9), Vector2(-12, 6), Vector2(4, 8)]), 3)
	foot_lit = Ink.smooth(PackedVector2Array([Vector2(-36, 1), Vector2(-24, -2), Vector2(-11, -6), Vector2(-10, -1), Vector2(-24, 3), Vector2(-34, 4)]), 3)
	for q in [[Vector2(-41, -3), 9.0, 4.6, 14.0], [Vector2(-46, 0), 10.0, 5.2, 9.0], [Vector2(-50, 4), 11.0, 5.8, 4.0], [Vector2(-50, 9.5), 14.0, 7.6, -3.0]]:
		toes.append(_egg(q[0], q[1], q[2], q[3]))
		toe_lit.append(_egg(q[0] + Vector2(1.0, -1.4), q[1] * 0.62, q[2] * 0.52, q[3]))
		nails.append(_egg(q[0] + Vector2(-q[1] * 0.66, -q[2] * 0.12).rotated(deg_to_rad(q[3])), q[1] * 0.28, q[2] * 0.52, q[3]))
	# the same foot from below: the shape of the footprint. Heel at 0, the toes to +x
	sole = Ink.smooth(PackedVector2Array([Vector2(-3, 0), Vector2(1, -9), Vector2(13, -10), Vector2(27, -8), Vector2(41, -13), Vector2(50, -9), Vector2(52, 1), Vector2(47, 11), Vector2(36, 13), Vector2(23, 7), Vector2(11, 9), Vector2(1, 8)]), 3)
	sole_in = Transform2D(0.0, Vector2(0.8, 0.68), 0.0, Vector2(5, 0)) * sole
	leaf = Ink.smooth(PackedVector2Array([Vector2(0, -2), Vector2(18, -9), Vector2(44, -12), Vector2(70, -8), Vector2(100, 0), Vector2(70, 9), Vector2(44, 12), Vector2(18, 8), Vector2(0, 2)]), 3)
	leaf_lit = Ink.smooth(PackedVector2Array([Vector2(8, -2), Vector2(20, -6.5), Vector2(44, -9), Vector2(70, -5.5), Vector2(92, -0.5), Vector2(60, -1), Vector2(30, -1)]), 3)
	tuft = _spikes(13, 1.0, 0.64, 0.0)
	tuft_lit = _spikes(11, 0.72, 0.42, 3.0)
	face = Ink.smooth(PackedVector2Array([Vector2(-25, -4), Vector2(-21, -22), Vector2(-5, -32), Vector2(14, -30), Vector2(26, -19), Vector2(29, -8), Vector2(28, 1), Vector2(32, 10), Vector2(27, 21), Vector2(17, 31), Vector2(7, 33), Vector2(-8, 26), Vector2(-19, 13)]), 3)
	face_shade_front = Ink.smooth(PackedVector2Array([Vector2(28, -6), Vector2(27, 1), Vector2(31, 10), Vector2(26, 21), Vector2(16, 30), Vector2(6, 32), Vector2(-7, 25), Vector2(-14, 18), Vector2(0, 23), Vector2(13, 22), Vector2(22, 12), Vector2(22, 0)]), 3)
	face_shade_back = Ink.smooth(PackedVector2Array([Vector2(-24, -4), Vector2(-20, -18), Vector2(-12, -8), Vector2(-11, 8), Vector2(0, 21), Vector2(9, 32), Vector2(-7, 25), Vector2(-18, 13)]), 3)
	ear = Ink.smooth(PackedVector2Array([Vector2(3, 8), Vector2(-9, 9), Vector2(-26, 0), Vector2(-42, -15), Vector2(-22, -14), Vector2(-7, -11), Vector2(3, -6)]), 3)
	ear_in = Ink.smooth(PackedVector2Array([Vector2(-3, 4), Vector2(-14, 2), Vector2(-31, -9), Vector2(-16, -8), Vector2(-4, -5)]), 3)
	nose = Ink.smooth(PackedVector2Array([Vector2(13, 5), Vector2(18, -4), Vector2(24, -5), Vector2(29, 5), Vector2(25, 11), Vector2(17, 12)]), 3)
	eye_near = Ink.smooth(PackedVector2Array([Vector2(-11, 1), Vector2(-5, -8), Vector2(5, -8), Vector2(11, 0), Vector2(5, 7), Vector2(-5, 7)]), 3)
	eye_far = Ink.smooth(PackedVector2Array([Vector2(-7, 0), Vector2(-3, -8), Vector2(3, -8), Vector2(7, 0), Vector2(3, 7), Vector2(-3, 7)]), 3)
	brow = Ink.smooth(PackedVector2Array([Vector2(12, 3), Vector2(6, -2), Vector2(-4, -3), Vector2(-12, -9), Vector2(-20, -10), Vector2(-14, -2), Vector2(-6, 4), Vector2(4, 6)]), 3)
	shaft = Ink.smooth(PackedVector2Array([Vector2(0, -4), Vector2(30, -5.5), Vector2(62, -2.5), Vector2(96, -5.5), Vector2(130, -3.5), Vector2(168, -5), Vector2(204, -4), Vector2(204, 4), Vector2(168, 3.5), Vector2(130, 5), Vector2(96, 3), Vector2(62, 5.5), Vector2(30, 3), Vector2(0, 4)]), 2)
	tip = Ink.smooth(PackedVector2Array([Vector2(-4, -5), Vector2(10, -10), Vector2(26, -8), Vector2(52, 0), Vector2(26, 9), Vector2(10, 10), Vector2(-4, 5)]), 3)
	tip_lit = Ink.smooth(PackedVector2Array([Vector2(2, -4), Vector2(12, -7), Vector2(26, -5.5), Vector2(44, -1), Vector2(22, -1)]), 3)
	nut = Ink.smooth(PackedVector2Array([Vector2(-2, 0), Vector2(1, -4.5), Vector2(9, -5.5), Vector2(17, -3), Vector2(21, 0), Vector2(17, 3), Vector2(9, 5.5), Vector2(1, 4.5)]), 2)

static func _egg(at: Vector2, rx: float, ry: float, degrees: float) -> PackedVector2Array:
	var p := PackedVector2Array()
	for i in 14:
		var a := TAU * i / 14.0
		p.append(at + Vector2(cos(a) * rx, sin(a) * ry * (1.0 - 0.16 * cos(a))).rotated(deg_to_rad(degrees)))
	return p

## The head of needles of an araucaria: a half dome of spikes, 1 high, from the left to the right.
static func _spikes(n: int, far: float, near: float, turn: float) -> PackedVector2Array:
	var p := PackedVector2Array()
	for i in n:
		var a := PI + PI * (i + 0.5) / n + deg_to_rad(turn)
		var b := PI + PI * (i + 1.0) / n + deg_to_rad(turn)
		p.append(Vector2(cos(a), sin(a) * 0.86) * far * (0.9 + 0.1 * Ink.dice(i * 7 + n)))
		if i < n - 1:
			p.append(Vector2(cos(b), sin(b) * 0.86) * near)
	p.append(Vector2(near * 0.72, 0.16))
	p.append(Vector2(0, 0.26))
	p.append(Vector2(-near * 0.72, 0.16))
	return p

## One part of a limb along +x, from the radius at even steps on the upper side (y < 0) and on the lower side.
static func _segment(long: float, up: Array, low: Array) -> Dictionary:
	var n := up.size()
	var ring := PackedVector2Array()
	for i in n:
		ring.append(Vector2(long * i / (n - 1), -up[i]))
	ring.append(Vector2(long + up[n - 1] * 0.75, 0))
	for i in range(n - 1, -1, -1):
		ring.append(Vector2(long * i / (n - 1), low[i]))
	ring.append(Vector2(-up[0] * 0.75, 0))
	var out := {"long": long, "fill": Ink.smooth(ring, 3)}
	var line: PackedVector2Array = out.fill.duplicate()
	line.append(line[0])
	line.append(line[1])
	out["line"] = line
	for side: int in [0, 1]:
		var r: Array = up if side == 0 else low
		var way := -1.0 if side == 0 else 1.0
		var edge := PackedVector2Array()
		var inner := PackedVector2Array()
		var lit := PackedVector2Array()
		var lit_in := PackedVector2Array()
		for i in 13:
			var u := i / 12.0
			var at := u * (n - 1)
			var k := mini(int(at), n - 2)
			var rad := lerpf(r[k], r[k + 1], at - k)
			var x := long * u
			var thin := sin(PI * clampf(0.06 + u * 0.88, 0.0, 1.0))
			edge.append(Vector2(x, way * rad * 0.95))
			inner.append(Vector2(x, way * rad * (0.95 - 0.72 * thin)))
			if i > 0 and i < 11:
				var swell := sin(PI * (i - 0.5) / 10.5)
				lit.append(Vector2(x, way * rad * 0.8))
				lit_in.append(Vector2(x, way * rad * (0.8 - 0.42 * swell)))
		inner.reverse()
		lit_in.reverse()
		edge.append_array(inner)
		lit.append_array(lit_in)
		out["shade%d" % side] = edge
		out["lit%d" % side] = lit
	return out

# ---------------------------------------------------------------- drawing

static func _along(a: Vector2, b: Vector2, long: float) -> Transform2D:
	var d := b - a
	return Transform2D(d.angle(), Vector2(maxf(d.length(), 1.0) / long, 1.0), 0.0, a)

## The middle joint of a limb from a to b.
static func joint(a: Vector2, b: Vector2, one: float, two: float, bend: float) -> Vector2:
	var d := b - a
	var dist := clampf(d.length(), absf(one - two) + 0.5, one + two - 0.5)
	var along := (one * one - two * two + dist * dist) / (2.0 * dist)
	var side := sqrt(maxf(one * one - along * along, 0.0))
	var u := d.normalized() if d.length_squared() > 0.01 else Vector2(0, 1)
	return a + u * along + u.orthogonal() * side * bend

## look: what is not a joint. keys: clock, flash (true = white), light (1 or -1: the side the light comes from, in the body's own x),
## fire (size of the hair), drag (where the hair is blown), cloth (how the leaves hang late), mood, hand_a, hand_b, soles (0..1),
## armed (has the spear), glow (0..1, the marks), clock, blink, phase
func draw(c: CanvasItem, base: Transform2D, j: Array, look: Dictionary) -> void:
	var white: bool = look.flash
	var skin := Color.WHITE if white else SKIN
	var lit := Color.WHITE if white else SKIN_LIT
	var dark := Color("e9dfe6") if white else SKIN_DARK
	var far := Color.WHITE if white else SKIN.lerp(SKIN_DARK, 0.45)
	var far_dark := Color("e9dfe6") if white else SKIN_DARK.darkened(0.2)
	var light := Vector2(0.5 * look.light, 0.86)
	var hip: Vector2 = j[HIP]
	var chest: Vector2 = j[CHEST]
	var head: Vector2 = j[HEAD]
	var lean := (chest - hip).angle() + PI * 0.5            # 0 when the back is straight
	var ribs := Transform2D(lean, chest)
	var loins := Transform2D(lean * 0.45, hip)
	var near := ribs * Vector2(-9, -9)
	var beyond := ribs * Vector2(15, -11)
	var cloth: Vector2 = look.cloth
	# ------------------------------------------------ behind the body
	_cape(c, base, ribs, cloth, white, look)
	var elbow := joint(beyond, j[HAND_B], ARM, FORE, -1.0)
	_limb(c, base, beyond, elbow, j[HAND_B], arm, fore, far, far, far_dark, light)
	if look.armed:
		_spear(c, base, j, white, look)
	_hand(c, base, j[HAND_B], (j[HAND_B] - elbow).angle(), look.hand_b, far, far_dark)
	var foot_b: Vector2 = j[FOOT_B]
	var knee_b := joint(loins * Vector2(7, 0), foot_b, THIGH, SHIN, 1.0)
	_limb(c, base, loins * Vector2(7, 0), knee_b, foot_b, thigh, shin, far, far, far_dark, light)
	_foot(c, base, foot_b, deg_to_rad(j[ANKLE].y), far, far, far_dark, look.soles, white)
	# ------------------------------------------------ the body
	hair(c, base, j, look, false)
	_neck(c, base, ribs * Vector2(8, -22), head, skin, dark)
	_torso(c, base, ribs, loins, skin, lit, dark, look)
	var foot_a: Vector2 = j[FOOT_A]
	var knee_a := joint(loins * Vector2(-5, 2), foot_a, THIGH, SHIN, 1.0)
	_limb(c, base, loins * Vector2(-5, 2), knee_a, foot_a, thigh, shin, skin, lit, dark, light)
	_foot(c, base, foot_a, deg_to_rad(j[ANKLE].x), skin, lit, dark, look.soles, white)
	_skirt(c, base, loins, cloth, white, look)
	_necklace(c, base, ribs, cloth, white)
	_head(c, base, j, look, skin, lit, dark)
	hair(c, base, j, look, true)
	var elbow_a := joint(near, j[HAND_A], ARM, FORE, -1.0)
	_limb(c, base, near, elbow_a, j[HAND_A], arm, fore, skin, lit, dark, light)
	_shoulder(c, base, ribs, near, white, look)
	_hand(c, base, j[HAND_A], (j[HAND_A] - elbow_a).angle(), look.hand_a, skin, dark)
	c.draw_set_transform_matrix(Transform2D.IDENTITY)

func _limb(c: CanvasItem, base: Transform2D, a: Vector2, m: Vector2, b: Vector2, one: Dictionary, two: Dictionary, skin: Color, lit: Color, dark: Color, light: Vector2) -> void:
	var t1 := _along(a, m, one.long)
	var t2 := _along(m, b, two.long)
	var side1 := 1 if t1.y.dot(light) > 0.0 else 0
	var side2 := 1 if t2.y.dot(light) > 0.0 else 0
	t1 = base * t1
	t2 = base * t2
	c.draw_set_transform_matrix(t1)
	c.draw_polyline(one.line, LINE, 7.0)
	c.draw_set_transform_matrix(t2)
	c.draw_polyline(two.line, LINE, 7.0)
	c.draw_colored_polygon(two.fill, skin)
	c.draw_colored_polygon(two["shade%d" % side2], dark)
	if lit != skin:
		c.draw_colored_polygon(two["lit%d" % (1 - side2)], lit)
	c.draw_set_transform_matrix(t1)
	c.draw_colored_polygon(one.fill, skin)
	c.draw_colored_polygon(one["shade%d" % side1], dark)
	if lit != skin:
		c.draw_colored_polygon(one["lit%d" % (1 - side1)], lit)

## The foot points backward: the heel is in front. soles 1 = we look at the sole (he lies on his back).
func _foot(c: CanvasItem, base: Transform2D, at: Vector2, turn: float, skin: Color, lit: Color, dark: Color, soles: float, white: bool) -> void:
	if soles > 0.5:
		var t := base * Transform2D(turn, Vector2(1.06, 1.12), 0.0, at) * Transform2D(PI, Vector2(14, 0))
		c.draw_set_transform_matrix(t)
		sole_shape(c, skin.lightened(0.18), VEIN if not white else Color.WHITE, true)
		return
	c.draw_set_transform_matrix(base * Transform2D(turn, at))
	for t: PackedVector2Array in toes:
		_line(c, t, 6.0)
	_line(c, foot, 7.0)
	c.draw_colored_polygon(foot, skin)
	c.draw_colored_polygon(foot_shade, dark)
	if lit != skin:
		c.draw_colored_polygon(foot_lit, lit)
	for i in toes.size():
		c.draw_colored_polygon(toes[i], skin)
		_line(c, toes[i], 1.6)
		if lit != skin:
			c.draw_colored_polygon(toe_lit[i], lit)
		c.draw_colored_polygon(nails[i], NUT_TIP)
	# a ring of twisted vine on the ankle
	c.draw_line(Vector2(-9, -6), Vector2(9, -5), LINE, 9.0)
	c.draw_line(Vector2(-8, -6), Vector2(8, -5), LEAF_LIT if not white else Color.WHITE, 4.0)

## The sole or the footprint: heel at 0, toes to +x.
func sole_shape(c: CanvasItem, col: Color, mark: Color, ink: bool) -> void:
	var spots := [Vector2(60, -11), Vector2(65, -2), Vector2(63, 6), Vector2(58, 12), Vector2(51, 17)]
	var sizes := [7.0, 5.2, 4.7, 4.2, 3.7]
	if ink:
		_line(c, sole, 7.0)
		for i in 5:
			c.draw_circle(spots[i], sizes[i] + 3.2, LINE)
	c.draw_colored_polygon(sole, col)
	for i in 5:
		c.draw_circle(spots[i], sizes[i], col)
	c.draw_colored_polygon(sole_in, mark)
	for i in 5:
		c.draw_circle(spots[i], sizes[i] * 0.6, mark)

static func _line(c: CanvasItem, p: PackedVector2Array, wide: float, col := LINE) -> void:
	var q := p.duplicate()
	q.append(p[0])
	q.append(p[1])
	c.draw_polyline(q, col, wide)

func _hand(c: CanvasItem, base: Transform2D, at: Vector2, turn: float, kind: String, skin: Color, dark: Color) -> void:
	c.draw_set_transform_matrix(base * Transform2D(turn, at))
	var list: Array = HANDS[kind]
	var ends := []
	for f in list:
		var a: Vector2 = f[0]
		var m := a + Vector2.from_angle(deg_to_rad(f[1])) * f[2]
		var b := m + Vector2.from_angle(deg_to_rad(f[3])) * f[4]
		ends.append([a, m, b, f[5]])
	c.draw_circle(Vector2(7, 0), 14.0, LINE)
	for e in ends:
		var w: float = e[3]
		c.draw_line(e[0], e[1], LINE, w + 6.0)
		c.draw_line(e[1], e[2], LINE, w + 5.0)
		c.draw_circle(e[1], w * 0.5 + 3.0, LINE)
		c.draw_circle(e[2], w * 0.5 + 2.4, LINE)
	c.draw_circle(Vector2(7, 0), 10.8, skin)
	c.draw_line(Vector2(-3, 0), Vector2(5, 0), skin, 13.0)
	c.draw_line(Vector2(3, 7), Vector2(12, 8), dark, 3.0)
	for i in ends.size():
		var e: Array = ends[i]
		var w: float = e[3]
		if kind == "fist" or i == 4:
			c.draw_line(e[0], e[1], LINE, w + 3.0)
			c.draw_line(e[1], e[2], LINE, w + 3.0)
		c.draw_line(e[0], e[1], skin, w)
		c.draw_line(e[1], e[2], skin, w * 0.92)
		c.draw_circle(e[1], w * 0.5, skin)
		c.draw_circle(e[2], w * 0.46, skin)

func _neck(c: CanvasItem, base: Transform2D, a: Vector2, b: Vector2, skin: Color, dark: Color) -> void:
	c.draw_set_transform_matrix(base)
	c.draw_line(a, b, LINE, 27.0)
	c.draw_line(a, b, skin, 20.0)
	c.draw_line(a.lerp(b, 0.3) + Vector2(3, 0), b + Vector2(3, 0), dark, 12.0)

func _torso(c: CanvasItem, base: Transform2D, ribs: Transform2D, loins: Transform2D, skin: Color, lit: Color, dark: Color, look: Dictionary) -> void:
	var up := ribs * PackedVector2Array([Vector2(17, -23), Vector2(27, -12), Vector2(29, 5), Vector2(21, 24)])
	var low := loins * PackedVector2Array([Vector2(16, -20), Vector2(19, -4), Vector2(17, 11), Vector2(0, 18), Vector2(-19, 11), Vector2(-17, -13)])
	var back := ribs * PackedVector2Array([Vector2(-21, 25), Vector2(-29, 6), Vector2(-26, -14), Vector2(-5, -26)])
	var ring := up.duplicate()
	ring.append_array(low)
	ring.append_array(back)
	var p := Ink.smooth(ring, 3)
	c.draw_set_transform_matrix(base)
	_line(c, p, 7.0)
	c.draw_colored_polygon(p, skin)
	if look.light > 0.0:
		var shade := ribs * PackedVector2Array([Vector2(26, -10), Vector2(28, 5), Vector2(20, 24)])
		shade.append_array(loins * PackedVector2Array([Vector2(15, -20), Vector2(18, -4), Vector2(16, 10), Vector2(-2, 17), Vector2(3, 2), Vector2(4, -18)]))
		shade.append_array(ribs * PackedVector2Array([Vector2(8, 24), Vector2(16, 8), Vector2(18, -4)]))
		c.draw_colored_polygon(Ink.smooth(shade, 2), dark)
		c.draw_colored_polygon(Ink.smooth(ribs * PackedVector2Array([Vector2(-22, -12), Vector2(-7, -21), Vector2(6, -18), Vector2(-4, -11), Vector2(-15, -2), Vector2(-22, 8), Vector2(-25, 2)]), 2), lit)
	else:
		var shade := ribs * PackedVector2Array([Vector2(-25, -10), Vector2(-28, 6), Vector2(-20, 25)])
		shade.append_array(loins * PackedVector2Array([Vector2(-16, -13), Vector2(-18, 10), Vector2(-2, 17), Vector2(-4, 2), Vector2(-5, -16)]))
		shade.append_array(ribs * PackedVector2Array([Vector2(-9, 24), Vector2(-15, 8), Vector2(-16, -6)]))
		shade.reverse()
		c.draw_colored_polygon(Ink.smooth(shade, 2), dark)
		c.draw_colored_polygon(Ink.smooth(ribs * PackedVector2Array([Vector2(24, -10), Vector2(25, 4), Vector2(18, 10), Vector2(8, 6), Vector2(4, -6), Vector2(12, -17)]), 2), lit)
	# ribs and belly, two or three strokes
	c.draw_polyline(ribs * PackedVector2Array([Vector2(24, 7), Vector2(14, 11), Vector2(3, 8)]), dark.darkened(0.25), 2.4)
	c.draw_polyline(ribs * PackedVector2Array([Vector2(20, 18), Vector2(12, 20), Vector2(4, 18)]), dark.darkened(0.25), 2.0)
	# the veins of a leaf on the chest: they light up when the forest answers him
	var glow: float = look.glow
	var mark := Color.WHITE if look.flash else VEIN.darkened(0.18 * (1.0 - glow))
	var spine := PackedVector2Array([ribs * Vector2(13, -18), ribs * Vector2(13, 6), ribs * Vector2(9, 24), loins * Vector2(6, -14)])
	if glow > 0.05:
		c.draw_polyline(spine, Color(VEIN, 0.35 * glow), 11.0)
	c.draw_polyline(spine, mark, 3.4)
	c.draw_multiline(ribs * PackedVector2Array([Vector2(13, -8), Vector2(23, -15), Vector2(13, -8), Vector2(1, -16), Vector2(12.5, 3), Vector2(23, -3), Vector2(12.5, 3), Vector2(-3, -4), Vector2(11, 14), Vector2(19, 9), Vector2(11, 14), Vector2(-1, 8)]), mark, 2.8)

func _leaf(c: CanvasItem, t: Transform2D, col: Color, lit: Color, line := 5.5) -> void:
	c.draw_set_transform_matrix(t)
	_line(c, leaf, line)
	c.draw_colored_polygon(leaf, col)
	c.draw_colored_polygon(leaf_lit, lit)
	c.draw_line(Vector2(2, 0), Vector2(90, 0), LINE, 1.8)

## Long leaves on his back: the last thing to arrive.
func _cape(c: CanvasItem, base: Transform2D, ribs: Transform2D, cloth: Vector2, white: bool, look: Dictionary) -> void:
	var clock: float = look.clock
	for i in 5:
		var root := ribs * Vector2(-22 + i * 5, -12 - i * 2.5)
		var hang := Vector2(-34 + i * 7, 70 - i * 6) + cloth * (1.0 + 0.14 * i) + Vector2(sin(clock * 0.05 + i * 1.3) * 5.0, 0)
		var size := (0.74 + 0.1 * Ink.dice(i + 5)) * clampf(hang.length() / 74.0, 0.8, 1.25)
		var col: Color = [LEAF_DARK, LEAF, LEAF_DARK, LEAF, LEAF_DARK][i]
		_leaf(c, base * Transform2D(hang.angle(), Vector2(size, 0.92), 0.0, root), Color.WHITE if white else col, Color.WHITE if white else col.lerp(LEAF_LIT, 0.45))

func _skirt(c: CanvasItem, base: Transform2D, loins: Transform2D, cloth: Vector2, white: bool, look: Dictionary) -> void:
	var clock: float = look.clock
	for i in 6:
		var u := i / 5.0
		var root := loins * Vector2(-19 + 38 * u, -1 + 4.0 * sin(u * PI))
		var hang := Vector2(-26 + 48 * u, 46) + cloth * 0.5 * (0.7 + 0.5 * Ink.dice(i)) + Vector2(sin(clock * 0.06 + i) * 2.5, 0)
		var col: Color = [LEAF_DARK, LEAF, LEAF, LEAF_DARK, LEAF, LEAF_DARK][i]
		_leaf(c, base * Transform2D(hang.angle(), Vector2(0.46 + 0.08 * Ink.dice(i + 20), 0.78), 0.0, root), Color.WHITE if white else col, Color.WHITE if white else LEAF_LIT)
	c.draw_set_transform_matrix(base * loins)
	var belt := PackedVector2Array([Vector2(-20, -5), Vector2(-7, 0), Vector2(8, 0), Vector2(20, -7)])
	c.draw_polyline(belt, LINE, 12.0)
	c.draw_polyline(belt, WOOD_DARK if not white else Color.WHITE, 6.0)
	c.draw_polyline(belt, WOOD if not white else Color.WHITE, 2.4)

## Pine nuts on a string.
func _necklace(c: CanvasItem, base: Transform2D, ribs: Transform2D, cloth: Vector2, white: bool) -> void:
	var a := ribs * Vector2(-8, -23)
	var b := ribs * Vector2(23, -19)
	var low := (a + b) * 0.5 + Vector2(0, 20) + cloth * 0.18
	var line := PackedVector2Array()
	for i in 7:
		var u := i / 6.0
		line.append(a.lerp(low, u).lerp(low.lerp(b, u), u))
	c.draw_set_transform_matrix(base)
	c.draw_polyline(line, LINE, 5.0)
	for i in range(1, 6):
		var hang := Vector2(0.0, 1.0) * 10.0 + cloth * 0.12
		c.draw_set_transform_matrix(base * Transform2D(hang.angle() + (3 - i) * 0.16, Vector2.ONE * (0.72 + 0.1 * sin(i * PI / 6.0)), 0.0, line[i]))
		_line(c, nut, 4.6)
		c.draw_colored_polygon(nut, NUT if not white else Color.WHITE)
		c.draw_line(Vector2(1, 0), Vector2(6, 0), NUT_TIP, 5.0)
		c.draw_line(Vector2(8, -2.4), Vector2(16, -1.6), NUT.lightened(0.35), 1.6)

## He wears the needles of the araucaria on his shoulders.
func _shoulder(c: CanvasItem, base: Transform2D, ribs: Transform2D, at: Vector2, white: bool, look: Dictionary) -> void:
	var shake := sin(float(look.clock) * 0.07) * 0.04
	for i in 2:
		var spot := at + ribs.basis_xform(Vector2(-11 + i * 11, -1 - i * 4))
		c.draw_set_transform_matrix(base * Transform2D(ribs.get_rotation() - 0.38 + i * 0.5 + shake, Vector2(24 - i * 2, 25 - i * 2), 0.0, spot))
		_line(c, tuft, 0.25)
		c.draw_colored_polygon(tuft, (LEAF_DARK if i == 0 else LEAF) if not white else Color.WHITE)
		c.draw_colored_polygon(tuft_lit, (LEAF if i == 0 else LEAF_LIT) if not white else Color.WHITE)

func _spear(c: CanvasItem, base: Transform2D, j: Array, white: bool, look: Dictionary) -> void:
	var hand: Vector2 = j[HAND_B] + (j[HAND_B] as Vector2).direction_to(j[HAND_B]) * 0.0
	var turn := deg_to_rad(j[TURN].y)
	var hold: float = j[SPEAR].x
	var long: float = j[SPEAR].y
	var dir := Vector2.from_angle(turn)
	spear_at(c, base * Transform2D(turn, hand - dir * 204.0 * long * hold), long, white, look.glow, look.clock)

## The living spear: butt at 0, along +x. long 1 = 204 px of wood, plus the point.
func spear_at(c: CanvasItem, t: Transform2D, long: float, white: bool, glow: float, clock: float) -> void:
	c.draw_set_transform_matrix(t * Transform2D(0.0, Vector2(long, 1.0), 0.0, Vector2.ZERO))
	_line(c, shaft, 6.4)
	c.draw_colored_polygon(shaft, WOOD_DARK if not white else Color.WHITE)
	c.draw_polyline(PackedVector2Array([Vector2(3, -2.4), Vector2(32, -3.4), Vector2(62, -0.8), Vector2(96, -3.6), Vector2(130, -1.6), Vector2(168, -3), Vector2(200, -2)]), WOOD if not white else Color.WHITE, 3.2)
	var end := Vector2(204.0 * long, 0)
	c.draw_set_transform_matrix(t * Transform2D(0.0, end))
	if glow > 0.05:
		c.draw_circle(Vector2(22, 0), 20.0 + 3.0 * sin(clock * 0.5), Color(VEIN, 0.28 * glow))
	_line(c, tip, 6.4)
	c.draw_colored_polygon(tip, WOOD_LIT.lerp(VEIN, glow) if not white else Color.WHITE)
	c.draw_colored_polygon(tip_lit, Color("fff6d8"))
	# the tie: vine, and two leaves that never dried
	for i in 3:
		c.draw_line(Vector2(-12 + i * 5, -7), Vector2(-9 + i * 5, 7), LINE, 5.5)
		c.draw_line(Vector2(-12 + i * 5, -6), Vector2(-9 + i * 5, 6), LEAF_LIT if not white else Color.WHITE, 3.0)
	for i in 2:
		_leaf(c, t * Transform2D(PI * (0.72 if i == 0 else -0.78) + sin(clock * 0.08 + i) * 0.08, Vector2(0.26, 0.6), 0.0, end + Vector2(-10, 0)), LEAF if not white else Color.WHITE, LEAF_LIT if not white else Color.WHITE, 5.0)

# ---------------------------------------------------------------- the head

func _head(c: CanvasItem, base: Transform2D, j: Array, look: Dictionary, skin: Color, lit: Color, dark: Color) -> void:
	var white: bool = look.flash
	var mood: String = look.mood
	var clock: float = look.clock
	var t := base * Transform2D(deg_to_rad(j[TURN].x), Vector2(1.04, 1.04), 0.0, j[HEAD])
	c.draw_set_transform_matrix(t)
	_line(c, face, 7.0)
	c.draw_colored_polygon(face, skin)
	c.draw_colored_polygon(face_shade_front if look.light > 0.0 else face_shade_back, dark)
	# cheek and forehead in the light of his own hair
	if not white:
		c.draw_colored_polygon(PackedVector2Array([Vector2(-14, -22), Vector2(0, -27), Vector2(16, -25), Vector2(24, -17), Vector2(12, -19), Vector2(-4, -20)]), lit)
	# marks on the cheek
	c.draw_multiline(PackedVector2Array([Vector2(-13, 5), Vector2(-3, 11), Vector2(-14, 10), Vector2(-5, 15)]), VEIN if not white else Color.WHITE, 2.6)
	var shut := mood in ["shut", "laugh", "bow"]
	var dizzy := mood == "dizzy"
	var wide := mood in ["hurt", "whistle"]
	var angry := mood in ["strain", "strike"]
	var blink: bool = look.blink
	for k in 2:
		var at := Vector2(22.5, -5) if k == 1 else Vector2(5, -4)
		var shape := eye_far if k == 1 else eye_near
		c.draw_set_transform_matrix(t * Transform2D(0.0, at))
		if shut or blink:
			var up := -4.0 if shut else 3.0
			c.draw_polyline(PackedVector2Array([Vector2(-9 + k * 3, 3), Vector2(-4, 3 + up), Vector2(3, 3 + up), Vector2(9 - k * 3, 3)]), LINE, 4.2)
		else:
			_line(c, shape, 5.0)
			c.draw_colored_polygon(shape, EYE if not white else Color.WHITE)
			if dizzy:
				var a := clock * 0.3 + k * 2.0
				c.draw_arc(Vector2.ZERO, 4.6, a, a + 5.0, 10, LINE, 2.4)
				c.draw_circle(Vector2.ZERO, 1.6, LINE)
			else:
				var see := Vector2(2.6 - k * 0.8, 0.5)
				c.draw_circle(see, 5.4 if not wide else 4.2, IRIS)
				c.draw_circle(see, 3.0 if not wide else 1.8, LINE)
				c.draw_circle(see + Vector2(-1.8, -2.2), 1.5, Color.WHITE)
				var lid := -7.0 if wide else (-3.0 if angry else -5.2)
				c.draw_polyline(PackedVector2Array([Vector2(-12 + k * 4, lid - (3.0 if angry else 0.0)), Vector2(0, lid - 1.0), Vector2(11 - k * 3, lid + (4.0 if angry else 1.5))]), LINE, 4.6)
	# eyebrows: two small flames
	for k in 2:
		var at := Vector2(23, -15) if k == 1 else Vector2(5, -15)
		var lift := -4.0 if wide or shut else (2.5 if angry else 0.0)
		var tilt := 0.34 if angry else (-0.22 if wide or mood == "laugh" else 0.06)
		var flick := 1.0 + 0.1 * sin(clock * 0.41 + k * 2.0)
		c.draw_set_transform_matrix(t * Transform2D(tilt, Vector2((0.86 if k == 0 else 0.6) * flick, 0.86), 0.0, at + Vector2(0, lift)))
		_line(c, brow, 4.4)
		c.draw_colored_polygon(brow, FIRE[1] if not white else Color.WHITE)
	c.draw_set_transform_matrix(t)
	_line(c, nose, 3.0)
	c.draw_colored_polygon(nose, skin.lerp(lit, 0.45))
	c.draw_circle(Vector2(18.5, 9), 1.7, LINE)
	c.draw_circle(Vector2(25, 8.6), 1.5, LINE)
	_mouth(c, mood, white, clock)
	# the ear, a leaf of skin
	var droop := 0.5 if mood in ["hurt", "dizzy", "tired"] else (-0.25 if mood in ["whistle", "strain"] else 0.0)
	c.draw_set_transform_matrix(t * Transform2D(-droop + sin(clock * 0.045) * 0.05, Vector2(1, 1), 0.0, Vector2(-14, 2)))
	_line(c, ear, 6.0)
	c.draw_colored_polygon(ear, skin)
	c.draw_colored_polygon(ear_in, dark)

func _mouth(c: CanvasItem, mood: String, white: bool, clock: float) -> void:
	var tooth := TOOTH if not white else Color.WHITE
	var red := Color("5a1428")
	match mood:
		"whistle":
			c.draw_circle(Vector2(21, 19), 6.4, LINE)
			c.draw_circle(Vector2(21.5, 19), 3.4, red)
			c.draw_line(Vector2(10, 15), Vector2(13, 21), LINE, 2.4)
		"laugh":
			var gape := 5.0 + 3.0 * absf(sin(clock * 0.4))
			var p := Ink.smooth(PackedVector2Array([Vector2(-2, 13), Vector2(12, 16), Vector2(27, 13), Vector2(24, 21 + gape * 0.6), Vector2(13, 24 + gape), Vector2(2, 21 + gape * 0.5)]), 3)
			_line(c, p, 5.0)
			c.draw_colored_polygon(p, red)
			c.draw_colored_polygon(PackedVector2Array([Vector2(0, 14), Vector2(12, 16.5), Vector2(26, 14), Vector2(23, 19), Vector2(19, 18), Vector2(15, 21), Vector2(10, 19), Vector2(5, 20)]), tooth)
			c.draw_circle(Vector2(13, 22 + gape * 0.7), 4.4, Color("d8574f"))
		"hurt", "dizzy", "tired":
			var p := Ink.smooth(PackedVector2Array([Vector2(3, 20), Vector2(12, 15), Vector2(24, 16), Vector2(25, 23), Vector2(14, 26), Vector2(5, 25)]), 3)
			_line(c, p, 5.0)
			c.draw_colored_polygon(p, red)
			c.draw_line(Vector2(9, 18), Vector2(22, 18), tooth, 3.2)
		"strain", "strike":
			var p := Ink.smooth(PackedVector2Array([Vector2(-3, 14), Vector2(12, 15), Vector2(28, 11), Vector2(27, 21), Vector2(13, 26), Vector2(0, 22)]), 3)
			_line(c, p, 5.0)
			c.draw_colored_polygon(p, tooth)
			c.draw_polyline(PackedVector2Array([Vector2(-2, 18.5), Vector2(12, 20.5), Vector2(27, 16)]), LINE, 2.0)
			for x in [3.0, 8.5, 14.0, 19.5, 24.0]:
				c.draw_line(Vector2(x, 14.5), Vector2(x, 24.0 - absf(x - 12) * 0.12), LINE, 1.6)
		_:
			# the grin that says he knows something
			var p := Ink.smooth(PackedVector2Array([Vector2(-5, 11), Vector2(6, 17), Vector2(18, 17), Vector2(30, 9), Vector2(25, 20), Vector2(13, 25), Vector2(1, 20)]), 3)
			_line(c, p, 5.0)
			c.draw_colored_polygon(p, tooth)
			for x in [3.0, 8.5, 14.0, 19.0, 23.5]:
				c.draw_line(Vector2(x, 15.0), Vector2(x + 0.6, 23.0), LINE, 1.6)

# ---------------------------------------------------------------- the hair: living fire

## Two times per drawing: first the great flame behind the head, then the small locks over the forehead.
func hair(c: CanvasItem, base: Transform2D, j: Array, look: Dictionary, front: bool) -> void:
	var size: float = look.fire
	if size < 0.06:
		return
	var white: bool = look.flash
	var clock: float = look.clock
	var drag: Vector2 = look.drag
	var turn := deg_to_rad(j[TURN].x)
	var skull := Transform2D(turn, Vector2(1.04, 1.04), 0.0, j[HEAD])
	c.draw_set_transform_matrix(base)
	if front:
		for i in 3:
			var root := skull * ([Vector2(4, -26), Vector2(14, -24), Vector2(22, -17)][i] as Vector2)
			var a: float = turn + deg_to_rad([14.0, 42.0, 74.0][i]) - PI * 0.5
			Ink.lick(c, root, a, (24.0 - i * 3.0) * minf(size, 1.3), 7.0 - i, clock + i * 9.0, Color.WHITE if white else FIRE[1], Color.WHITE if white else FIRE[2])
		return
	var axes := []
	for i in TONGUES.size():
		var one: Array = TONGUES[i]
		var root := skull * (one[0] as Vector2)
		var a := turn * 0.6 + deg_to_rad(one[1]) - PI * 0.5
		var beat := 0.84 + 0.16 * sin(clock * 0.21 + i * 2.1) + 0.07 * sin(clock * 0.53 + i * 1.3)
		var long: float = one[2] * size * beat
		var out := Vector2.from_angle(a) * long + drag * (long / 90.0) + Vector2(0, -12.0 * size)
		axes.append([root, out, one[3] * (0.55 + 0.45 * size), i])
	var tones: Array = [LINE, FIRE[0], FIRE[1], FIRE[2], FIRE[3]]
	for ring in 5:
		var wide: float = [1.0, 1.0, 0.72, 0.44, 0.2][ring]
		var far: float = [1.0, 1.0, 0.84, 0.62, 0.36][ring]
		var col: Color = tones[ring] if not white or ring == 0 else Color.WHITE
		c.draw_circle(skull * Vector2(-3, -9), (27.0 if ring == 0 else 24.0 * wide), col)
		for one in axes:
			if ring == 4 and (one[3] < 1 or one[3] > 5):
				continue
			Ink.tongue(c, one[0], one[1], one[2] * wide, far, clock, one[3], col, 3.6 if ring == 0 else 0.0)
	# licks that leave the tips and die in the air
	for i in 4:
		var one: Array = axes[i + 1]
		var age := fposmod(clock * 0.9 + i * 12.5, 46.0) / 46.0
		var at: Vector2 = one[0] + one[1] * (0.86 + 0.1 * age) + Vector2(sin(clock * 0.13 + i * 2.0) * 5.0 + drag.x * 0.3 * age, -46.0 * age * size)
		var r := (7.0 - 0.6 * i) * (1.0 - age) * minf(size, 1.2)
		if r > 1.2:
			Ink.lick(c, at, -PI * 0.5 + sin(clock * 0.2 + i) * 0.3, r * 2.7, r, clock + i * 5.0, Color.WHITE if white else FIRE[1], Color.WHITE if white else FIRE[2])
