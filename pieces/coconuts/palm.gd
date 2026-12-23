extends RefCounted
## The two palms of the avenue, alive. They stand exactly where the painted ones stand: first a piece of sky, skyline and sea is laid
## over the painted palm, then the same palm is drawn again with a trunk that bends and fronds that the wind combs.
## Everything is a formula of the numbers given; `_leaf` and `_sky` only remember constant shapes.
const LINE := Color("141b29")
const INK := Color("1b1020")
const TOP := 60.0          # y where the fronds start, left palm
const SITE := [
	{"foot": Vector2(143, 322), "path": [143.0, 147.0, 153.0, 161.0, 172.0, 180.0], "head": 62.0, "size": 1.0},
	{"foot": Vector2(682, 322), "path": [682.0, 684.0, 686.0, 689.5, 694.0, 697.0], "head": 76.0, "size": 0.93}]
## one frond: direction at the crown, length, weight, lit 0..1, back or front
const FROND := [
	[Vector2(-0.62, -1.0), 88.0, 0.95, 0.35], [Vector2(0.55, -1.0), 88.0, 0.95, 0.45],
	[Vector2(-1.0, -0.72), 124.0, 1.25, 0.6], [Vector2(1.0, -0.70), 118.0, 1.25, 0.8],
	[Vector2(-1.0, -0.12), 122.0, 1.0, 0.35], [Vector2(1.0, -0.22), 122.0, 1.2, 0.85],
	[Vector2(-0.75, 0.42), 98.0, 1.5, 0.15], [Vector2(0.95, 0.30), 100.0, 1.6, 0.3],
	[Vector2(0.5, 0.62), 92.0, 1.2, 0.8], [Vector2(-0.95, -0.42), 62.0, 2.3, 1.0]]
const STEP := 0.15         # wind between two remembered shapes of a frond

var _leaf := {}
var _sky := {}
var _bark := {}

# ---------------------------------------------------------------- the trunk

## The middle of the trunk, u from 0 (foot) to 1 (crown). bend = px that the crown goes aside, dip = px that it goes down.
static func trunk(i: int, u: float, bend: float, dip: float) -> Vector2:
	var site: Dictionary = SITE[i]
	var path: Array = site.path
	var k := clampf(u, 0.0, 1.0) * 5.0
	var n := mini(int(k), 4)
	var a: float = path[n]
	var b: float = path[n + 1]
	var foot: Vector2 = site.foot
	var head: float = site.head
	var w := pow(u, 2.3)
	return Vector2(lerpf(a, b, k - n) + bend * w, lerpf(foot.y, head, u) + (absf(bend) * absf(bend) * 0.0022 + dip) * w)

static func crown(i: int, bend: float, dip: float) -> Vector2:
	return trunk(i, 1.0, bend, dip)

static func tilt(bend: float) -> float:
	return clampf(bend * 0.0075, -0.7, 0.7)

func draw_trunk(c: CanvasItem, i: int, bend: float, dip: float) -> void:
	var left := PackedVector2Array()
	var right := PackedVector2Array()
	var mid := PackedVector2Array()
	var half := PackedFloat32Array()
	for k in 12:
		var u := k / 11.0
		var q := trunk(i, u, bend, dip)
		mid.append(q)
		half.append(lerpf(11.0, 6.6, sqrt(u)) + (3.0 if k == 0 else 0.0))
	for k in 12:
		var way := (mid[mini(k + 1, 11)] - mid[maxi(k - 1, 0)]).normalized().orthogonal()   # points to the left of the picture
		left.append(mid[k] + way * -half[k])
		right.append(mid[k] + way * half[k])
	var body := left.duplicate()
	for k in 12:
		body.append(right[11 - k])
	var rim := body.duplicate()
	rim.append(body[0])
	c.draw_polyline(rim, INK, 4.0)
	c.draw_colored_polygon(body, Color("5a2f33"))
	# the sun is low on the right: a warm edge, a brown middle, a violet side in shadow
	var a := PackedVector2Array()
	var b := PackedVector2Array()
	for k in 12:
		a.append(left[k].lerp(right[k], 0.66))
		b.append(left[k].lerp(right[k], 0.84))
	c.draw_polyline(a, Color("9a5234"), 6.5)
	c.draw_polyline(b, Color("d9812f"), 3.6)
	var rings := PackedVector2Array()
	var glints := PackedVector2Array()
	for k in 27:
		var u := (k + 0.5) / 27.0 * 11.0
		var n := mini(int(u), 10)
		var l := left[n].lerp(left[n + 1], u - n)
		var r := right[n].lerp(right[n + 1], u - n)
		var m := l.lerp(r, 0.5) + Vector2(0, 2.6)
		rings.append(l)
		rings.append(m)
		rings.append(m)
		rings.append(r)
		if k % 2 == 0:
			var g := l.lerp(r, 0.74) + Vector2(0, 4.2)
			glints.append(g)
			glints.append(g + (r - l) * 0.2)
	c.draw_multiline(rings, Color("2a1626"), 2.0)
	c.draw_multiline(glints, Color("ffb743"), 1.6)
	# grass at the foot
	var foot: Vector2 = SITE[i].foot
	var blades := PackedVector2Array()
	for k in 13:
		var x := (k - 6) * 2.9
		blades.append(foot + Vector2(x, 2 + 1.5 * (k % 2)))
		blades.append(foot + Vector2(x * 1.5 + bend * 0.02, -5.0 - 5.0 * _dice(k + i * 20)))
	c.draw_multiline(blades, Color("1f2a1c"), 4.0)
	c.draw_multiline(blades, Color("6f7a24"), 1.8)

# ---------------------------------------------------------------- the fronds

## The spine of frond k when the wind on it is w (-2.5 to 2.5).
static func spine(k: int, w: float) -> PackedVector2Array:
	var f: Array = FROND[k]
	var dir: Vector2 = f[0].normalized()
	var long: float = f[1]
	var heavy: float = f[2]
	var at := Vector2.ZERO
	var out := PackedVector2Array([at])
	for n in 11:
		var u := (n + 0.5) / 11.0
		var way := dir * (1.25 - 0.75 * u) + Vector2(w * u * 1.05, heavy * u * u * 1.25 - absf(w) * 0.20 * u)
		at += way.normalized() * long / 11.0
		out.append(at)
	return out

func _shape(k: int, level: int) -> Dictionary:
	var key := k * 1000 + level + 500
	if _leaf.has(key):
		return _leaf[key]
	var w := level * STEP
	var line := spine(k, w)
	var after := spine(k, w + STEP)
	var turn := line[11].angle_to(after[11])
	var f: Array = FROND[k]
	var lit: float = f[3]
	var ink := PackedVector2Array()
	var low := PackedVector2Array()
	var low_c := PackedColorArray()
	var high := PackedVector2Array()
	var high_c := PackedColorArray()
	var dark := Color("26301f").lerp(Color("4c4a22"), lit)
	var warm := Color("6a5a22").lerp(Color("d9981c"), lit)
	var many := 23
	for n in range(1, many):
		var u := float(n) / many
		var p := u * 11.0
		var m := mini(int(p), 10)
		var q := line[m].lerp(line[m + 1], p - m)
		var way := (line[m + 1] - line[m]).normalized()
		var size: float = (10.0 + 21.0 * sin(PI * pow(u, 0.72))) * f[1] / 118.0
		for side: float in [-1.0, 1.0]:
			var out := way.orthogonal() * side
			var under := out.y > 0.0           # the side that hangs
			var d := (way * 0.62 + out * 0.75 + Vector2(w * 0.35, 0.85 if under else 0.55)).normalized()
			var long := size * (1.0 if under else 0.62) * (0.88 + 0.24 * _dice(n * 7 + k * 31 + int(side)))
			var tip := q + d * long + Vector2(0, long * 0.06)
			ink.append(q)
			ink.append(tip + d * 1.8)
			low.append(q)
			low.append(tip)
			low_c.append(dark.lerp(warm, 0.42 * _dice(n * 5 + k * 17) + (0.0 if under else 0.25)))
			high.append(q + d * long * 0.08)
			high.append(q + d * long * (0.46 + 0.3 * _dice(n * 3 + k * 11 + int(side))))
			high_c.append(warm.lerp(Color("f4b41c"), lit * _dice(n * 13 + k * 3)) if n % 2 == 0 or not under else warm.darkened(0.25))
	var shape := {"ink": ink, "low": low, "low_c": low_c, "high": high, "high_c": high_c, "line": line, "turn": turn, "rib": Color("8a6a20").lerp(Color("ffcf4a"), lit)}
	_leaf[key] = shape
	return shape

func draw_frond(c: CanvasItem, k: int, at: Vector2, angle: float, size: float, w: float) -> void:
	var level := floori(clampf(w, -2.8, 2.8) / STEP)
	var f := _shape(k, level)
	var turn: float = f.turn
	c.draw_set_transform(at, angle + turn * (clampf(w, -2.8, 2.8) / STEP - level), Vector2(size, size))
	c.draw_multiline(f.ink, LINE, 5.4)
	c.draw_multiline_colors(f.low, f.low_c, 3.1)
	c.draw_multiline_colors(f.high, f.high_c, 2.0)
	c.draw_polyline(f.line, LINE, 4.0)
	c.draw_polyline(f.line, f.rib, 2.0)

func draw_back(c: CanvasItem, i: int, at: Vector2, angle: float, winds: Array) -> void:
	for k in 6:
		draw_frond(c, k, at, angle, SITE[i].size, winds[k])
	c.draw_set_transform(Vector2.ZERO)

func draw_low(c: CanvasItem, i: int, at: Vector2, angle: float, winds: Array) -> void:
	for k in [6, 7, 8]:
		draw_frond(c, k, at + Vector2(0, 4), angle, SITE[i].size, winds[k])
	c.draw_set_transform(Vector2.ZERO)

func draw_near(c: CanvasItem, i: int, at: Vector2, angle: float, winds: Array) -> void:
	draw_frond(c, 9, at + Vector2(6, -2), angle, SITE[i].size, winds[9])
	c.draw_set_transform(Vector2.ZERO)

# ---------------------------------------------------------------- what was behind the painted palm

const SKY := ["f467ae", "f667ab", "f869a6", "fb6da1", "fc6f9e", "fc709b", "fc7298", "fc7496", "fb7695", "fc7994", "fc7a93", "fc7d91", "fc8090", "fc828e", "fc868f", "fc898f", "fc8c91", "fc8f95"]
const SEA := ["4a6bb8", "4768b7", "386cb6", "307ab5", "357ab0", "3182a3", "2480a6", "3ba3a8", "3aa29f", "2b9890", "1f9b98", "25959e", "3ca7a5", "58b699"]
## left and right edge of the hole to fill, every 8 px down
const HOLE := [
	[[106, 240], [80, 264], [72, 276], [66, 284], [66, 288], [66, 288], [66, 288], [66, 288], [68, 290], [68, 290], [68, 290], [68, 290], [68, 290], [84, 288], [112, 262], [116, 258], [118, 256], [130, 238], [142, 222], [142, 184]],
	[[640, 748], [630, 754], [614, 766], [602, 780], [594, 786], [592, 790], [592, 790], [600, 790], [604, 786], [604, 784], [602, 786], [601, 786], [601, 786], [601, 784], [620, 772], [642, 756], [644, 754], [648, 750], [664, 726], [668, 712]]]

func draw_hole(c: CanvasItem, i: int) -> void:
	if not _sky.has(i):
		_sky[i] = _fill(i)
	c.draw_multiline_colors(_sky[i][0], _sky[i][1], 2.0)

func _fill(i: int) -> Array:
	var p := PackedVector2Array()
	var col := PackedColorArray()
	for row in 122:
		var y := row * 2.0 + 1.0
		var a := 0.0
		var b := 0.0
		if y < 158.0:
			var h := y / 8.0
			var n := mini(int(h), 18)
			a = lerpf(HOLE[i][n][0], HOLE[i][n + 1][0], h - n)
			b = lerpf(HOLE[i][n][1], HOLE[i][n + 1][1], h - n)
		else:
			var u := (322.0 - y) / (322.0 - float(SITE[i].head))
			var mid := trunk(i, u, 0.0, 0.0).x
			a = mid - 15.0
			b = mid + (15.0 if y < 200.0 else 10.0)
		if y > 191.0:
			_row(p, col, a, b, y, Color(SEA[mini(int((y - 191.0) / 4.0), 13)]))
			if row % 5 == 0:
				_row(p, col, a + 3.0, b - 6.0, y, Color("6fc4c0"), 0.5)
			continue
		var s := y / 11.0
		var g := mini(int(s), 16)
		var base := Color(SKY[g]).lerp(Color(SKY[g + 1]), s - g)
		_row(p, col, a, b, y, base)
		# clouds: long wisps, one row of dots at a time, like the painted ones
		var x := a + 8.0
		while x < b - 8.0:
			var v := _cloud(x + i * 517.0, y)
			if v > 0.52:
				var lift := clampf((v - 0.52) * 9.0, 0.0, 1.0)
				p.append(Vector2(x, y))
				p.append(Vector2(x + 4.0, y))
				col.append(base.lerp(Color("ffb26e"), 0.45 + 0.5 * roundf(lift * 2.0) / 2.0))
			x += 4.0
		if i == 1 and y > 166.0:   # the towers behind the right palm
			x = a
			while x < b:
				var n := int(x / 7.0)
				if y > 170.0 + 14.0 * _dice(n * 3):
					p.append(Vector2(x, y))
					p.append(Vector2(x + 3.5, y))
					col.append(Color("c98fae") if int(x / 3.5) % 2 == 0 else Color("f3b9a6"))
				x += 3.5
			if y > 186.0:
				_row(p, col, a, b, y, Color("f0c49a"))
	return [p, col]

## One row; its ends fade over 12 px so that no edge shows.
static func _row(p: PackedVector2Array, col: PackedColorArray, a: float, b: float, y: float, tone: Color, power := 1.0) -> void:
	for k in 3:
		var fade := Color(tone, power * [0.3, 0.55, 0.8][k])
		p.append(Vector2(a + k * 3.0, y))
		p.append(Vector2(a + k * 3.0 + 3.0, y))
		col.append(fade)
		p.append(Vector2(b - k * 3.0 - 3.0, y))
		p.append(Vector2(b - k * 3.0, y))
		col.append(fade)
	p.append(Vector2(a + 9.0, y))
	p.append(Vector2(b - 9.0, y))
	col.append(Color(tone, power))

static func _cloud(x: float, y: float) -> float:
	return 0.55 * _soft(x / 52.0 + y * 0.03, y / 13.0) + 0.3 * _soft(x / 21.0 + 40.0, y / 6.0) + 0.15 * _soft(x / 8.0, y / 2.6 + 9.0)

static func _soft(x: float, y: float) -> float:
	var i := floori(x)
	var j := floori(y)
	var u := x - i
	var v := y - j
	u = u * u * (3.0 - 2.0 * u)
	v = v * v * (3.0 - 2.0 * v)
	return lerpf(lerpf(_dice(i + j * 57), _dice(i + 1 + j * 57), u), lerpf(_dice(i + j * 57 + 57), _dice(i + 58 + j * 57), u), v)

static func _dice(n: int) -> float:
	var v := (n * 374761393 + 668265263) & 0x7fffffff
	v = ((v ^ (v >> 13)) * 1274126177) & 0x7fffffff
	return float((v ^ (v >> 16)) % 10007) / 10006.0
