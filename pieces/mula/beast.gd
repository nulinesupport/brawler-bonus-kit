extends RefCounted
## The mule: a handful of numbers (a pose) -> a skeleton -> hide, iron, ribbons, fire.
## Her own space: x forward, y down, the stone under her middle is (0, 0). Nothing is remembered here and nothing is random.
const Ink := preload("res://pieces/mula/ink.gd")

const INK := Color("1b1020")
const COAT := Color("6b3647")
const LIT := Color("a85a55")
const DIM := Color("432238")
const CHAR := Color("2d1b2d")
const HORN := Color("51404d")
const IRON := Color("5b6480")
const SHINE := Color("c9d6e6")
const RED := Color("d8323f")
const BRASS := Color("ffc83a")
const RIBBONS := [Color("ffd21f"), Color("e24aa0"), Color("1fc4ae"), Color("f4f1e6"), Color("3f7be0")]

const STAND := {"x": 0.0, "y": 0.0, "pitch": 0.03, "gap": 92.0, "arch": 0.0, "neck": 0.95, "bend": 0.16, "head": -0.5, "tail": 0.0,
	"nf": Vector2(52, 0), "ff": Vector2(37, 0), "nh": Vector2(-49, 0), "fh": Vector2(-66, 0), "anf": 0.0, "aff": 0.0, "anh": 0.0, "afh": 0.0}

# ---------------------------------------------------------------- skeleton

static func ray(a: float, r: float) -> Vector2:
	return Vector2(cos(a) * r, -sin(a) * r)

static func _leg(top: Vector2, hoof: Vector2, turn: float, up: float, low: float, side: float) -> Array:
	var fet := hoof + Vector2(-7, -23).rotated(turn)
	var d := fet - top
	var far := d.length()
	var most := (up + low) * 0.995
	var k := 1.0
	if far > most:
		k = minf(far / most, 1.1)      # a leg may stretch a little
		if far > most * 1.1:
			var fix := d * (most * 1.1 / far) - d
			fet += fix
			hoof += fix
	return [top, Ink.joint(top, fet, up * k, low * k, side), fet, hoof, turn]

static func bones(p: Dictionary) -> Dictionary:
	var pitch: float = p.pitch
	var arch: float = p.arch
	var ax := ray(pitch, p.gap * 0.5)
	var mid := Vector2(p.x, p.y - 126.0)
	var tf := Transform2D(-(pitch - arch * 0.011), mid + ax)
	var tr := Transform2D(-(pitch + arch * 0.011), mid - ax)
	var a: float = p.neck
	var b: float = p.bend
	var n0 := tf * Vector2(12, -14)
	var n1 := n0 + ray(a + b, 27)
	var n2 := n1 + ray(a, 27)
	var n3 := n2 + ray(a - b, 25)
	var legs := []
	for i in 4:
		var hoof: Vector2 = p[["nf", "ff", "nh", "fh"][i]]
		var turn: float = p[["anf", "aff", "anh", "afh"][i]]
		var far := i % 2
		if i < 2:
			var q := tf.affine_inverse() * hoof
			var top := tf * Vector2(-3 + far * 5 + clampf(0.3 * q.x, -11, 17), 27 - far * 3)
			legs.append(_leg(top, hoof, turn, 42, 34, 1))
		else:
			var q := tr.affine_inverse() * hoof
			var top := tr * Vector2(20 + far * 4 + clampf(0.27 * (q.x + 4), -20, 15), 29 - far * 3)
			legs.append(_leg(top, hoof, turn, 46, 39, -1))
	return {"tf": tf, "tr": tr, "arch": arch, "n": [n0, n1, n2, n3], "a": [a + b, a, a - b], "legs": legs, "head": p.head, "tail": p.tail}

# ---------------------------------------------------------------- brushes

static func _cap(c: CanvasItem, a: Vector2, b: Vector2, ra: float, rb: float, ca: Color, cb: Color) -> void:
	c.draw_circle(a, ra, ca)
	c.draw_circle(b, rb, cb)
	if a.distance_squared_to(b) < 0.3:
		return
	var n := (b - a).orthogonal().normalized()
	c.draw_primitive(PackedVector2Array([a + n * ra, b + n * rb, b - n * rb, a - n * ra]), PackedColorArray([ca, cb, cb, ca]), PackedVector2Array())

static func _outline(c: CanvasItem, p: PackedVector2Array, thick := 8.0) -> void:
	var line := p.duplicate()
	line.append(p[0])
	line.append(p[1])
	c.draw_polyline(line, INK, thick)

static func _grown(p: PackedVector2Array, k: float, to := Vector2.ZERO) -> PackedVector2Array:
	var mid := Vector2.ZERO
	for q in p:
		mid += q
	mid /= p.size()
	return Transform2D(0.0, Vector2(k, k), 0.0, mid * (1.0 - k) + to) * p

# ---------------------------------------------------------------- the parts

## One leg: pass 0 is the ink behind it, pass 1 the hide. thick = the part above the elbow or stifle.
static func _limb(c: CanvasItem, l: Array, hind: bool, ink: bool, tone: Color, low: Color, lift: Vector2) -> void:
	var top: Vector2 = l[0] + lift
	var mid: Vector2 = l[1] + lift
	var fet: Vector2 = l[2] + lift
	var hoof: Vector2 = l[3] + lift
	var g := 4.0 if ink else 0.0
	var c0 := INK if ink else tone
	var c1 := INK if ink else tone.lerp(low, 0.55)
	var c2 := INK if ink else low
	if hind:
		_cap(c, top, mid, 17 + g, 8.5 + g, c0, c1)
		var back := (mid - fet).normalized() * 4.0 + (mid - top).normalized() * 3.0
		c.draw_circle(mid + back, 5.5 + g, c1)
	else:
		_cap(c, top, mid, 14.5 + g, 8.5 + g, c0, c1)
		c.draw_circle(mid, 9.0 + g, c1)
	_cap(c, mid, fet, 6.8 + g, 6.4 + g, c1, c2)
	c.draw_circle(fet, 7.4 + g, c2)
	var t := Transform2D(float(l[4]), hoof)
	_cap(c, fet, t * Vector2(-3, -11), 6.0 + g, 7.0 + g, c2, c2)
	if ink:
		c.draw_colored_polygon(t * PackedVector2Array([Vector2(-14, 4), Vector2(-15, -13), Vector2(5, -20), Vector2(18, 4)]), INK)

static func _hoof(c: CanvasItem, l: Array, lift: Vector2, far: bool, white: float) -> void:
	var t := Transform2D(float(l[4]), Vector2(l[3]) + lift)
	var col := (HORN.darkened(0.3) if far else HORN).lerp(Color.WHITE, white)
	c.draw_colored_polygon(t * PackedVector2Array([Vector2(-10, 0), Vector2(-11, -10), Vector2(3, -15), Vector2(13, 0)]), col)
	c.draw_line(t * Vector2(-10.5, -1.5), t * Vector2(13, -1.5), IRON.lerp(SHINE, 0.2 if far else 0.75), 3.5)
	# the tuft behind the fetlock
	var f := t * Vector2(-7, -23)
	c.draw_colored_polygon(PackedVector2Array([f + (t.basis_xform(Vector2(-4, -6))), f + t.basis_xform(Vector2(-13, 9)), f + t.basis_xform(Vector2(0, 7))]), INK)

static func _torso(b: Dictionary) -> PackedVector2Array:
	var tf: Transform2D = b.tf
	var tr: Transform2D = b.tr
	var p := PackedVector2Array([tf * Vector2(-12, -36), tf * Vector2(14, -31), tf * Vector2(34, -15), tf * Vector2(41, 5), tf * Vector2(33, 25), tf * Vector2(11, 36), tf * Vector2(-13, 38)])
	var girth := p[6]
	var flank := tr * Vector2(18, 31)
	p.append(girth.lerp(flank, 0.5) + Vector2(0, 3.0 - b.arch * 0.25))
	p.append(flank)
	for q in [Vector2(-10, 34), Vector2(-34, 22), Vector2(-44, 0), Vector2(-38, -22), Vector2(-15, -37), Vector2(16, -34)]:
		p.append(tr * q)
	p.append(p[14].lerp(p[0], 0.5) + Vector2(0, 5.0 - b.arch))
	return p

static func _neck(b: Dictionary) -> PackedVector2Array:
	var tf: Transform2D = b.tf
	var n: Array = b.n
	var a: Array = b.a
	var u1 := ray(a[0] + PI * 0.5, 1.0)
	var u2 := ray(a[1] + PI * 0.5, 1.0)
	var u3 := ray(a[2] + PI * 0.5, 1.0)
	return PackedVector2Array([tf * Vector2(-26, -30), n[1] + u1 * 29, n[2] + u2 * 24, n[3] + u3 * 18, n[3] + ray(a[2], 5), n[3] - u3 * 16, n[2] - u2 * 20, n[1] - u1 * 27, tf * Vector2(38, 2), tf * Vector2(4, 8)])

## Everything of hide: `white` 1 = the flash of a blow.
static func hide(c: CanvasItem, b: Dictionary, look: Dictionary) -> void:
	var legs: Array = b.legs
	var white: float = look.white
	var coat := COAT.lerp(Color.WHITE, white)
	var lit := LIT.lerp(Color.WHITE, white)
	var dim := DIM.lerp(Color.WHITE, white)
	var soot := CHAR.lerp(Color.WHITE, white)
	var tf: Transform2D = b.tf
	var tr: Transform2D = b.tr
	# far side
	var up := Vector2(0, -7)
	var far_coat := coat.darkened(0.42)
	for i in [3, 1]:
		_limb(c, legs[i], i > 1, true, coat, soot, up)
		_limb(c, legs[i], i > 1, false, far_coat, soot.darkened(0.25), up)
		_hoof(c, legs[i], up, true, white)
	# near side: first all the ink, then all the hide, so that it is one body
	var down := Vector2(0, 4)
	var body := Ink.smooth(_torso(b), 4)
	var neck := Ink.smooth(_neck(b), 4)
	var hip := tr * Vector2(-6, -6)
	var stifle: Vector2 = legs[2][0]
	var shoulder := tf * Vector2(-4, -12)
	var elbow: Vector2 = legs[0][0]
	_outline(c, body)
	_outline(c, neck)
	_cap(c, hip, stifle, 36, 21, INK, INK)
	_cap(c, shoulder, elbow + down, 30, 18.5, INK, INK)
	_limb(c, legs[2], true, true, coat, soot, down)
	_limb(c, legs[0], false, true, coat, soot, down)
	c.draw_colored_polygon(body, dim)
	c.draw_colored_polygon(neck, dim)
	c.draw_colored_polygon(_grown(body, 0.9, Vector2(-3, -5)), coat)
	c.draw_colored_polygon(_grown(neck, 0.88, Vector2(-3, -2)), coat)
	# back in the light
	_cap(c, hip, stifle, 34, 20, dim, dim)
	_cap(c, hip + Vector2(-1, -1), stifle + Vector2(-2, -2), 31, 17, coat, coat)
	_limb(c, legs[2], true, false, coat, soot, down)
	_hoof(c, legs[2], down, false, white)
	_cap(c, shoulder, elbow + down, 28, 17, dim, dim)
	_cap(c, shoulder + Vector2(-1, -1), elbow + down + Vector2(-2, -2), 25, 14, coat, coat)
	_limb(c, legs[0], false, false, coat, soot, down)
	_hoof(c, legs[0], down, false, white)
	var top := Ink.smooth(PackedVector2Array([tr * Vector2(-26, -26), tr * Vector2(-10, -31), tr * Vector2(16, -28), (tr * Vector2(16, -28)).lerp(tf * Vector2(-12, -30), 0.5) + Vector2(0, 5.0 - b.arch),
		tf * Vector2(-12, -30), tf * Vector2(-4, -20), (tr * Vector2(16, -20)).lerp(tf * Vector2(-12, -20), 0.5) + Vector2(0, 6.0 - b.arch), tr * Vector2(14, -19), tr * Vector2(-12, -18)]), 3)
	c.draw_colored_polygon(top, lit)

# ---------------------------------------------------------------- fire

const WIDE := [0.66, 0.96, 1.0, 0.84, 0.56, 0.28]

## A tongue of fire: angle seen from her side (0 = forward, PI/2 = up); lean turns it backward, more at the tip than at the root.
static func tongue(at: Vector2, angle: float, long: float, wide: float, lean: Vector2, clock: float, n: int) -> PackedVector2Array:
	var left := PackedVector2Array()
	var right := PackedVector2Array()
	var q := at
	var beat := long * (0.88 + 0.12 * sin(clock * 0.37 + n * 2.4)) / 6.0
	for i in 6:
		var u := i / 5.0
		var a := angle + lerpf(lean.x, lean.y, u) + sin(clock * 0.27 - u * 4.6 + n * 1.9) * 0.42 * u
		var half: float = wide * WIDE[i] * (1.0 + 0.13 * sin(clock * 0.5 - i * 1.4 + n * 2.1))
		var d := ray(a, 1.0)
		var side := Vector2(d.y, -d.x) * half
		left.append(q + side)
		right.append(q - side)
		q += d * beat
	left.append(q)
	right.reverse()
	left.append_array(right)
	return left

static func inner(p: PackedVector2Array, about: Vector2, k: float) -> PackedVector2Array:
	return Transform2D(0.0, Vector2(k, k), 0.0, about * (1.0 - k)) * p

## The fire that stands where a head should be. In the space of the head: x along the muzzle, y toward the jaw.
static func fire_head(c: CanvasItem, b: Dictionary, look: Dictionary) -> void:
	var level: float = look.fire
	if level <= 0.02:
		return
	var clock: float = look.clock
	var at: Vector2 = b.n[3]
	var ha: float = b.head
	var k := clampf(level, 0.0, 1.0) * 0.72 + 0.28
	var size := k * (1.0 + 0.1 * maxf(level - 1.0, 0.0))
	var t := Transform2D(-ha, Vector2(size, size), 0.0, at)
	var lean: Vector2 = look.lean
	var jaw: float = look.jaw
	var face: String = look.face
	var ear: float = {"calm": 1.75, "angry": 2.65, "fear": 1.45, "tired": 3.3, "breath": 2.8}.get(face, 1.9)
	# back to front: mane tongues, ears, the lobe of the head
	var parts := []
	var roots := []
	for one in [[1.72, 58.0, 14.0, Vector2(-2, -16)], [2.15, 88.0, 19.0, Vector2(-10, -12)], [2.55, 74.0, 17.0, Vector2(-14, -2)], [2.95, 50.0, 13.0, Vector2(-14, 8)]]:
		var root := t * Vector2(one[3])
		parts.append(tongue(root, one[0], one[1] * level, one[2] * size, lean, clock, parts.size()))
		roots.append(root)
	for one in [[Vector2(4, -20), 32.0, 7.5], [Vector2(14, -23), 36.0, 8.0]]:
		var root := t * Vector2(one[0])
		parts.append(tongue(root, ha + ear + sin(clock * 0.21 + parts.size()) * 0.08, one[1] * size, one[2] * size, lean * 0.25, clock, parts.size()))
		roots.append(root)
	var lobe := PackedVector2Array()
	var pts := [Vector2(-12, -20), Vector2(9, -27), Vector2(31, -23), Vector2(52, -16), Vector2(69, -10), Vector2(77, 1), Vector2(71, 11), Vector2(54, 14), Vector2(33, 19), Vector2(12, 26), Vector2(-8, 21), Vector2(-20, 1)]
	for i in 12:
		var q: Vector2 = pts[i]
		if i in [6, 7, 8]:
			q = q.rotated(jaw * [0.42, 0.42, 0.2][i - 6])
		var push := sin(clock * 0.33 - i * 1.7) * 2.4
		lobe.append(t * (q + (q - Vector2(26, 0)).normalized() * push))
	lobe = Ink.smooth(lobe, 3)
	parts.append(lobe)
	roots.append(t * Vector2(26, 1))
	var tones: Array = look.tones
	for p in parts:
		_outline(c, p, 7.0)
	for p in parts:
		c.draw_colored_polygon(p, tones[0])
	for i in parts.size():
		c.draw_colored_polygon(inner(parts[i], roots[i], 0.7 if i < 6 else 0.82), tones[1])
	for i in parts.size():
		if i < 4 or i == 6:
			c.draw_colored_polygon(inner(parts[i], roots[i], 0.4 if i < 6 else 0.62), tones[2])
	if level > 0.25:
		_face(c, t, look)

static func _face(c: CanvasItem, t: Transform2D, look: Dictionary) -> void:
	var dark := Color("3a0d1c")
	var face: String = look.face
	var gaze: Vector2 = look.gaze
	for i in 2:
		var at := Vector2(24, -7) if i == 0 else Vector2(43, -10)
		var w := 9.5 if i == 0 else 7.0
		var h := 7.5 if i == 0 else 6.5
		var slant := 0.0
		var lid := -0.2
		match face:
			"angry":
				slant = 0.42
				lid = 0.25
			"fear":
				w *= 1.15
				h *= 1.5
				lid = -1.0
			"tired":
				lid = 0.55
				slant = -0.3
			"breath":
				slant = 0.3
				lid = 0.45
		var p := PackedVector2Array()
		for j in 12:
			var a := TAU * j / 12.0
			var q := Vector2(cos(a) * w, sin(a) * h)
			q.y = maxf(q.y, h * lid + q.x * slant)
			p.append(t * (at + q))
		c.draw_colored_polygon(p, dark)
		var look_at := Vector2(clampf(gaze.x, -1, 1) * w * 0.35, clampf(gaze.y, -1, 1) * h * 0.3 + maxf(h * lid * 0.5, 0.0))
		c.draw_circle(t * (at + look_at), w * 0.3, Color("fffbe0"))
	c.draw_circle(t * Vector2(66, -2), 2.6, dark)
	var jaw: float = look.jaw
	if jaw > 0.1:
		c.draw_colored_polygon(t * PackedVector2Array([Vector2(74, 4), Vector2(44, 6), Vector2(68, 6 + 18 * jaw)]), dark)
	else:
		c.draw_line(t * Vector2(72, 6), t * Vector2(50, 7), dark, 2.0)
