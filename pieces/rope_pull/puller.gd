extends RefCounted
## The people at the rope: a skeleton of a few points on the screen, dressed with shapes that are built once from the tables below.
## d = 1 looks right, -1 looks left. All tables are written for d = 1, x forward, y down.
const Ink := preload("res://pieces/rope_pull/ink.gd")
const INK := Color("1b1020")

# bones: [px along the bone, px in front of it, px behind it]
const THIGH := [[-6, 11, 13], [6, 14.5, 16], [18, 14.5, 14.5], [32, 12.5, 11.5], [43, 11, 10]]
const SHIN := [[-4, 11, 10.5], [5, 11.5, 12.5], [14, 11, 12.5], [20, 12, 12]]
const CALF := [[4, 8, 10], [16, 8, 11.5], [27, 7, 8.5], [37, 5.8, 5.8], [43, 6, 6]]
const UPPER := [[-5, 9.5, 10], [4, 11.5, 11], [14, 10.5, 9.5], [25, 8.5, 8.5], [32, 7.6, 7.8]]
const FORE := [[-3, 7.6, 7.6], [7, 9.4, 8.8], [17, 8, 7.4], [27, 6, 5.8], [31, 5.6, 5.6]]
const NECK := [[-4, 9, 9], [6, 8, 8], [16, 8.5, 8]]
const LEN := {"thigh": 42.0, "shin": 41.0, "calf": 41.0, "upper": 32.0, "fore": 30.0, "neck": 22.0}

const SKULL := [[-3, -21], [8, -20.5], [16, -14], [18.5, -5], [18, 2], [19, 7], [17.5, 12.5], [12, 19], [4, 20.5], [-5, 17], [-12, 11], [-18, 3], [-19.5, -7], [-13, -17]]
const CROP := [[-6, -25], [2, -27.5], [10, -25.5], [18, -19], [19.5, -11], [8, -12], [-4, -10], [-10, -3], [-11, 7], [-16, 10], [-21, 3], [-23, -8], [-17, -19]]
const CURLS := [[2, -31], [10, -30], [15, -25], [21, -21], [20, -12], [8, -12], [-4, -10], [-9, -3], [-9, 8], [-15, 14], [-22, 10], [-26, 3], [-25, -5], [-28, -12], [-23, -19], [-19, -27], [-10, -28], [-5, -33]]
const BAND := [[18.5, -12.5], [20, -6], [8, -7], [-6, -5], [-19, -0.5], [-21, -7], [-8, -12], [6, -13.5]]
const EAR := [[-10, -1], [-6, -4], [-2, -1], [-3, 6], [-7, 9.5], [-10.5, 5]]
const NOSE := [[14, 0], [19.5, 1.5], [24, 6], [21, 10], [14.5, 9]]
const JAW := [[-12, 8], [-5, 13], [4, 16], [12, 13.5], [17, 9.5], [17, 13], [12, 19], [4, 20.5], [-5, 17], [-13, 11]]

const FIST := [[-8, -7.5], [0, -9.5], [8, -8], [10, 0], [8, 7.5], [0, 9], [-8, 7.5], [-10, 0]]
const PALM := [[-8, -5], [-3, -8], [-3, -14], [1, -16], [4, -13], [4, -8], [11, -13], [15, -11], [10, -4.5], [18, -5], [19, -1.5], [11, 0], [17, 3], [16.5, 6.5], [9, 5], [11, 10], [7.5, 12], [1, 7.5], [-8, 5]]
const FOOT := [[-6, -8], [-10, 0], [-10, 7], [-5, 10], [5, 8.5], [14, 10], [22, 10.5], [27, 7], [23, 2.5], [15, 0], [8, -7], [1, -10]]

const LOOKS := [
	{"cloth": Color("21b8a6"), "trim": Color("ffe36b"), "skin": Color("d9a074"), "pants": Color("f4ecd8"), "hair": Color("3a2130"), "curls": false, "beard": false},
	{"cloth": Color("ff8a3c"), "trim": Color("fff1d6"), "skin": Color("a96a43"), "pants": Color("f4ecd8"), "hair": Color("2a1a2c"), "curls": true, "beard": false},
	{"cloth": Color("4a63c8"), "trim": Color("f25c54"), "skin": Color("8a5638"), "pants": Color("f4ecd8"), "hair": Color("241826"), "curls": false, "beard": true}]

var bone := {}
var flat := {}
var tone := []

func _init() -> void:
	bone = {"thigh": Ink.tube(THIGH), "shin": Ink.tube(SHIN), "calf": Ink.tube(CALF), "upper": Ink.tube(UPPER), "fore": Ink.tube(FORE), "neck": Ink.tube(NECK)}
	for pair in [["skull", SKULL, 3], ["crop", CROP, 3], ["curls", CURLS, 3], ["band", BAND, 2], ["ear", EAR, 2], ["nose", NOSE, 2], ["jaw", JAW, 2], ["fist", FIST, 3], ["palm", PALM, 2], ["foot", FOOT, 3]]:
		var p := PackedVector2Array()
		for q in pair[1]:
			p.append(Vector2(q[0], q[1]))
		p = Ink.smooth(p, pair[2])
		flat[pair[0]] = [Ink.grown(p, 3.0), p, Ink.lit(p, 0.8, Vector2(-1.2, -2.0)), Ink.lit(p, 0.8, Vector2(1.2, -2.0))]
	for l in LOOKS:
		var t := {}
		for k in ["cloth", "trim", "skin", "pants", "hair"]:
			var col: Color = l[k]
			t[k] = [_deep(col), col, col.lightened(0.22)]
		tone.append(t)

static func _deep(col: Color) -> Color:
	return col.darkened(0.22).lerp(Color("5a2a58"), 0.2)

# ---------------------------------------------------------------- the skeleton on the screen

## The middle joint of a two-part limb.
static func joint(a: Vector2, b: Vector2, len1: float, len2: float, bend: float) -> Vector2:
	var way := b - a
	var dist := clampf(way.length(), absf(len1 - len2) + 0.01, len1 + len2 - 0.01)
	var along := (len1 * len1 - len2 * len2 + dist * dist) / (2.0 * dist)
	var side := sqrt(maxf(len1 * len1 - along * along, 0.0))
	var u := way.normalized()
	return a + u * along + u.orthogonal() * side * bend

static func _frame(a: Vector2, b: Vector2, long: float, d: float) -> Transform2D:
	var x := b - a
	var size := x.length()
	if size < 0.5:
		x = Vector2(0, 1)
		size = 1.0
	var u := x / size
	return Transform2D(u * maxf(size / long, 0.3), Vector2(-u.y, u.x) * d, a)

## Which of the three lit outlines fits a bone lying in this frame (the light comes from above left).
static func _side(t: Transform2D) -> int:
	var k := t.y.dot(Vector2(-0.45, -0.9))
	return 4 if k > 0.25 else 2 if k < -0.25 else 3

## Two bones that share one outline: first all the ink, then all the colour.
func limb(c: CanvasItem, a: Vector2, j: Vector2, b: Vector2, one: String, two: String, col1: Array, col2: Array, d: float) -> void:
	var t1 := _frame(a, j, LEN[one], d)
	var t2 := _frame(j, b, LEN[two], d)
	var p1: Array = bone[one]
	var p2: Array = bone[two]
	c.draw_set_transform_matrix(t2)
	c.draw_colored_polygon(p2[0], INK)
	c.draw_set_transform_matrix(t1)
	c.draw_colored_polygon(p1[0], INK)
	c.draw_set_transform_matrix(t2)
	c.draw_colored_polygon(p2[1], col2[0])
	c.draw_colored_polygon(p2[_side(t2)], col2[1])
	c.draw_set_transform_matrix(t1)
	c.draw_colored_polygon(p1[1], col1[0])
	c.draw_colored_polygon(p1[_side(t1)], col1[1])

func _flat(c: CanvasItem, name: String, cols: Array, d: float) -> void:
	var p: Array = flat[name]
	c.draw_colored_polygon(p[0], INK)
	c.draw_colored_polygon(p[1], cols[0])
	c.draw_colored_polygon(p[2 if d > 0.0 else 3], cols[1])

func leg(c: CanvasItem, hip: Vector2, ankle: Vector2, angle: float, d: float, t: Dictionary, far: bool) -> void:
	var knee := joint(hip, ankle, LEN.thigh, LEN.shin, d)
	var skin: Array = t.skin if not far else t.skin_far
	var pants: Array = t.pants if not far else t.pants_far
	# foot
	c.draw_set_transform(ankle, angle * d, Vector2(d, 1.0))
	_flat(c, "foot", skin, d)
	for i in 3:
		c.draw_line(Vector2(17.0 + i * 3.2, 3.0 + i * 1.3), Vector2(16.0 + i * 3.4, 7.5 + i * 0.7), INK, 1.4)
	# bare calf, then the rolled trouser over it
	var t2 := _frame(knee, ankle, LEN.calf, d)
	c.draw_set_transform_matrix(t2)
	c.draw_colored_polygon(bone.calf[0], INK)
	c.draw_colored_polygon(bone.calf[1], skin[0])
	c.draw_colored_polygon(bone.calf[_side(t2)], skin[1])
	limb(c, hip, knee, ankle, "thigh", "shin", pants, pants, d)
	c.draw_set_transform_matrix(t2)
	c.draw_line(Vector2(15.5, -12.0), Vector2(15.5, 12.5), INK, 1.8)
	c.draw_line(Vector2(19.5, -11.5), Vector2(19.5, 11.5), t.cloth[1] if not far else t.cloth[0], 3.0)

func arm(c: CanvasItem, shoulder: Vector2, hand: Vector2, d: float, skin: Array) -> Vector2:
	var elbow := joint(shoulder, hand, LEN.upper, LEN.fore, -d)
	limb(c, shoulder, elbow, hand, "upper", "fore", skin, skin, d)
	return elbow

## A hand closed around the rope (along = direction of the rope), or open.
func hand(c: CanvasItem, at: Vector2, along: float, open: bool, d: float, skin: Array) -> void:
	c.draw_set_transform(at, along, Vector2(d, 1.0))
	if open:
		_flat(c, "palm", skin, d)
		return
	_flat(c, "fist", skin, d)
	for i in 3:
		c.draw_line(Vector2(-4.2 + i * 4.4, -8.0), Vector2(-3.4 + i * 4.2, 3.0), INK, 1.5)
	c.draw_arc(Vector2(1.0, 4.4), 4.0, 0.2, 2.6, 5, INK, 1.5)

func torso(c: CanvasItem, hip: Vector2, chest: Vector2, arch: float, d: float, t: Dictionary) -> void:
	var up := (chest - hip)
	var long := maxf(up.length(), 8.0)
	up /= long
	var front := Vector2(-up.y, up.x) * d
	var mid := (hip + chest) * 0.5 + front * arch
	var fat := clampf(48.0 / long, 0.85, 1.35)
	var a := PackedVector2Array()
	var b := PackedVector2Array()
	for r in [[-0.02, 16.0, 16.5], [0.2, 15.5, 16.0], [0.45, 14.5, 15.0], [0.72, 19.0, 17.5], [0.95, 17.5, 16.5], [1.14, 9.5, 11.0]]:
		var u: float = r[0]
		var q := hip.lerp(mid, u).lerp(mid.lerp(chest, u), u)
		a.append(q + front * r[1] * fat)
		b.append(q - front * r[2] * fat)
	b.reverse()
	var line := a.duplicate()
	line.append_array(b)
	line = Ink.smooth(line, 3)
	c.draw_colored_polygon(Ink.grown(line, 3.0), INK)
	c.draw_colored_polygon(line, t.cloth[0])
	c.draw_colored_polygon(Ink.lit(line, 0.8, Vector2(-2.6, -2.6)), t.cloth[1])
	# a wide band across the chest, the hem, the neckline
	var n := a.size()
	c.draw_colored_polygon(PackedVector2Array([a[2].lerp(a[3], 0.55), a[3].lerp(a[4], 0.1), b[n - 4].lerp(b[n - 5], 0.1), b[n - 3].lerp(b[n - 4], 0.55)]), t.trim[1])
	c.draw_line(a[0] + (a[1] - a[0]) * 0.1, b[n - 1] + (b[n - 2] - b[n - 1]) * 0.1, t.trim[0], 4.0)
	c.draw_line(a[5] - up * 1.5, b[0] - up * 1.5, t.trim[1], 4.0)

# ---------------------------------------------------------------- the head

func head(c: CanvasItem, at: Vector2, tilt: float, d: float, look: int, t: Dictionary, f: Dictionary) -> void:
	c.draw_set_transform(at, tilt * d, Vector2(d, 1.0))
	var skin: Array = t.skin
	var curls: bool = LOOKS[look].curls
	c.draw_colored_polygon(flat[("curls" if curls else "crop")][0], INK)
	c.draw_colored_polygon(flat.skull[0], INK)
	c.draw_colored_polygon(flat.nose[0], INK)
	c.draw_colored_polygon(flat.skull[1], skin[1])
	c.draw_colored_polygon(flat.jaw[1], skin[0])
	c.draw_colored_polygon(flat.nose[1], skin[1])
	_face(c, f, skin, LOOKS[look].beard, t)
	_flat(c, "ear", skin, d)
	var hair: Array = flat["curls" if curls else "crop"]
	c.draw_colored_polygon(hair[1], t.hair[0])
	c.draw_colored_polygon(hair[2 if d > 0.0 else 3], t.hair[1])
	c.draw_colored_polygon(flat.band[0], INK)
	c.draw_colored_polygon(flat.band[1], t.trim[1])

func _face(c: CanvasItem, f: Dictionary, skin: Array, beard: bool, t: Dictionary) -> void:
	var eyes: String = f.eyes
	var see: Vector2 = f.see
	var near := Vector2(4.0, 0.5)
	var far := Vector2(13.6, 0.0)
	match eyes:
		"shut":     # the whole face pulls together
			c.draw_polyline(PackedVector2Array([near + Vector2(-4.5, -4.0), near + Vector2(3.0, 0.5), near + Vector2(-4.5, 3.5)]), INK, 2.4)
			c.draw_polyline(PackedVector2Array([far + Vector2(3.6, -4.0), far + Vector2(-2.0, 0.5), far + Vector2(3.6, 3.5)]), INK, 2.4)
		"glad":
			c.draw_arc(near + Vector2(0, 2.0), 4.6, PI + 0.2, TAU - 0.2, 7, INK, 2.6)
			c.draw_arc(far + Vector2(0, 2.0), 3.8, PI + 0.2, TAU - 0.2, 7, INK, 2.6)
		"cross":
			for e in [near, far]:
				c.draw_line(e + Vector2(-3.4, -3.4), e + Vector2(3.4, 3.4), INK, 2.4)
				c.draw_line(e + Vector2(3.4, -3.4), e + Vector2(-3.4, 3.4), INK, 2.4)
		_:
			var wide := 6.4 if eyes == "wide" else 5.0
			var dot := 1.7 if eyes == "wide" else 2.5
			for one in [[near, wide], [far, wide * 0.84]]:
				var e: Vector2 = one[0]
				var r: float = one[1]
				c.draw_circle(e, r + 1.7, INK)
				c.draw_circle(e, r, Color("fffaf0"))
				c.draw_circle(e + see * (r - dot * 0.8), dot, INK)
				if eyes == "sly":   # half a lid
					c.draw_colored_polygon(PackedVector2Array([e + Vector2(-r - 1.4, 0.6), e + Vector2(-r * 0.75, -r - 1.0), e + Vector2(0, -r - 2.0), e + Vector2(r * 0.75, -r - 1.0), e + Vector2(r + 1.4, -0.8)]), skin[0])
					c.draw_line(e + Vector2(-r - 1.6, 0.6), e + Vector2(r + 1.6, -0.8), INK, 1.8)
	var brow: float = f.brow     # -1 worried, 1 angry
	var high: float = f.high
	c.draw_line(near + Vector2(-6.5, -7.5 - high + brow * -1.8), near + Vector2(4.5, -7.0 - high + brow * 2.6), t.hair[1], 3.4)
	c.draw_line(far + Vector2(-3.0, -7.0 - high + brow * 2.6), far + Vector2(5.0, -7.5 - high + brow * -1.8), t.hair[1], 3.4)
	var m := Vector2(9.5, 13.0)
	var red := Color("8c1f35")
	var white := Color("fffaf0")
	match f.mouth:
		"teeth":   # clenched
			c.draw_colored_polygon(PackedVector2Array([m + Vector2(-7.5, -3), m + Vector2(0, -4.6), m + Vector2(7.5, -3.6), m + Vector2(8, 2), m + Vector2(1, 4.4), m + Vector2(-7, 3)]), INK)
			c.draw_colored_polygon(PackedVector2Array([m + Vector2(-5.8, -1.7), m + Vector2(0, -3.0), m + Vector2(6.0, -2.2), m + Vector2(6.4, 1.0), m + Vector2(1, 2.8), m + Vector2(-5.4, 1.6)]), white)
			c.draw_line(m + Vector2(-5.6, 0.0), m + Vector2(6.2, -0.6), INK, 1.2)
			for i in 3:
				c.draw_line(m + Vector2(-2.6 + i * 2.9, -2.6), m + Vector2(-2.4 + i * 2.9, 2.2), INK, 1.1)
		"scream":
			c.draw_colored_polygon(PackedVector2Array([m + Vector2(-6, -4), m + Vector2(0, -6), m + Vector2(6.5, -4.4), m + Vector2(7.4, 2), m + Vector2(4, 8.4), m + Vector2(-2.5, 8.4), m + Vector2(-6.6, 3)]), INK)
			c.draw_colored_polygon(PackedVector2Array([m + Vector2(-4.4, -2.8), m + Vector2(0, -4.4), m + Vector2(5, -3.2), m + Vector2(5.6, 2), m + Vector2(3, 6.6), m + Vector2(-1.8, 6.6), m + Vector2(-5, 2.4)]), red)
			c.draw_colored_polygon(PackedVector2Array([m + Vector2(-4.2, -2.8), m + Vector2(0, -4.4), m + Vector2(4.9, -3.2), m + Vector2(4.6, -1.2), m + Vector2(-4, -0.8)]), white)
			c.draw_circle(m + Vector2(1.0, 4.6), 2.4, Color("f0708a"))
		"laugh":
			c.draw_colored_polygon(PackedVector2Array([m + Vector2(-8.4, -4.4), m + Vector2(0, -3), m + Vector2(8.4, -5), m + Vector2(6.8, 2.6), m + Vector2(1.6, 6.4), m + Vector2(-5, 4)]), INK)
			c.draw_colored_polygon(PackedVector2Array([m + Vector2(-6.4, -2.8), m + Vector2(0, -1.6), m + Vector2(6.6, -3.2), m + Vector2(5.2, 1.8), m + Vector2(1.4, 4.6), m + Vector2(-3.8, 2.8)]), red)
			c.draw_colored_polygon(PackedVector2Array([m + Vector2(-6.4, -2.8), m + Vector2(0, -1.6), m + Vector2(6.6, -3.2), m + Vector2(6.0, -0.6), m + Vector2(0, 1.0), m + Vector2(-5.4, -0.2)]), white)
		"grin":
			c.draw_colored_polygon(PackedVector2Array([m + Vector2(-6.5, 1.5), m + Vector2(1, 0.6), m + Vector2(8.8, -5.6), m + Vector2(8.2, 0.4), m + Vector2(3, 4.4), m + Vector2(-4, 4)]), INK)
			c.draw_colored_polygon(PackedVector2Array([m + Vector2(-3.8, 2.4), m + Vector2(1.6, 2.0), m + Vector2(7.4, -2.8), m + Vector2(6.8, 0.2), m + Vector2(2.6, 3.0)]), white)
		"o":
			c.draw_circle(m + Vector2(1.5, 0.5), 4.4, INK)
			c.draw_circle(m + Vector2(1.5, 0.9), 2.7, red)
		"puff":
			c.draw_circle(m + Vector2(-6.0, -1.0), 7.0, INK)
			c.draw_circle(m + Vector2(-6.0, -1.0), 5.4, skin[1].lerp(Color("ff7a6a"), 0.3))
			c.draw_circle(m + Vector2(4.6, 0.0), 2.4, INK)
		"wave":
			c.draw_polyline(PackedVector2Array([m + Vector2(-6, 0.6), m + Vector2(-3, -1.4), m + Vector2(0, 0.8), m + Vector2(3, -1.4), m + Vector2(6.6, 0.4)]), INK, 2.2)
		_:
			c.draw_polyline(PackedVector2Array([m + Vector2(-4, 0.0), m + Vector2(1, 1.0), m + Vector2(6, -0.8)]), INK, 2.2)
	if beard:
		c.draw_colored_polygon(PackedVector2Array([m + Vector2(-7, -2), m + Vector2(-2, -6.4), m + Vector2(3.4, -5.4), m + Vector2(8, -6.8), m + Vector2(11, -2.6), m + Vector2(4, -3.4)]), t.hair[1])

# ---------------------------------------------------------------- the whole person

## Everything that lies behind the rope. f = the points on the screen and the face (see poses.gd).
func body(c: CanvasItem, f: Dictionary) -> void:
	var t := _tones(f)
	var d: float = f.d
	var hip: Vector2 = f.hip
	var chest: Vector2 = f.chest
	var up := (chest - hip).normalized()
	var front := Vector2(-up.y, up.x) * d
	arm(c, chest + front * 7.0 - up * 3.0, f.fh, d, t.skin_far)
	leg(c, hip + Vector2(4.0 * d, -1.0), f.ff, f.fa, d, t, true)
	leg(c, hip + Vector2(-2.0 * d, 0.0), f.nf, f.na, d, t, false)
	# neck, shirt, head
	var n := _frame(chest + up * 4.0, f.head, LEN.neck, d)
	c.draw_set_transform_matrix(n)
	c.draw_colored_polygon(bone.neck[0], INK)
	c.draw_colored_polygon(bone.neck[1], t.skin[0])
	c.draw_set_transform(Vector2.ZERO)
	torso(c, hip, chest, f.arch, d, t)
	head(c, f.head, f.tilt, d, f.look, t, f)
	c.draw_set_transform(Vector2.ZERO)

## The hands on the rope and the near arm: over the rope.
func grip(c: CanvasItem, f: Dictionary) -> void:
	var t := _tones(f)
	var d: float = f.d
	var hip: Vector2 = f.hip
	var chest: Vector2 = f.chest
	var up := (chest - hip).normalized()
	var front := Vector2(-up.y, up.x) * d
	var along: float = f.along
	hand(c, f.fh, along, f.open_f, d, t.skin_far)
	arm(c, chest - front * 3.0 - up * 5.0, f.nh, d, t.skin)
	hand(c, f.nh, along, f.open_n, d, t.skin)
	c.draw_set_transform(Vector2.ZERO)

func _tones(f: Dictionary) -> Dictionary:
	var t: Dictionary = tone[f.look].duplicate()
	var hot: float = f.red
	if hot > 0.02:
		var s: Array = t.skin
		t.skin = [s[0].lerp(Color("b8283a"), hot), s[1].lerp(Color("ff5a48"), hot), s[2]]
	t.skin_far = [t.skin[0].darkened(0.12), t.skin[0].lerp(t.skin[1], 0.45)]
	t.pants_far = [t.pants[0].darkened(0.14), t.pants[0].lerp(t.pants[1], 0.35)]
	return t
