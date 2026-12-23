extends RefCounted
## The beach of the footvolley: sand, a fishing net with cork floats, the crabs who run the match, the ball and the flying sand.
## Everything is a formula of its arguments. The only things kept are shapes made of constants.
const Body := preload("res://pieces/footvolley/body.gd")
const INK := Color("1b1020")
const LIGHT := Color("fbd090")
const MID := Color("f2b672")
const DARK := Color("d08a5c")
const SHADE := Color("9a5a6c")
const NET_TOP := 150.0
const NET_LOW := 66.0
const SLANT := 0.42
const FAR := 364.0
const NEAR := 492.0

var ground := PackedVector2Array()
var tones := PackedColorArray()
var edge := PackedVector2Array()
var ripples := PackedVector2Array()
var ripples_lit := PackedVector2Array()
var grains := PackedVector2Array()
var crab_shell := PackedVector2Array()

static func dice(n: int) -> float:
	var v := (n * 374761393 + 668265263) & 0x7fffffff
	v = ((v ^ (v >> 13)) * 1274126177) & 0x7fffffff
	return float((v ^ (v >> 16)) % 10007) / 10006.0

static func net_x(y: float) -> float:
	return 480.0 + SLANT * (428.0 - y)

func _init() -> void:
	for i in 49:
		var x := i * 20.0
		edge.append(Vector2(x, 361.0 - 7.0 * sin(i * 0.55) * sin(i * 0.21 + 1.0) - 4.0 * dice(i)))
	ground = edge.duplicate()
	for i in 49:
		tones.append(LIGHT)
	ground.append_array(PackedVector2Array([Vector2(960, 440), Vector2(960, 545), Vector2(0, 545), Vector2(0, 440)]))
	tones.append_array(PackedColorArray([MID, Color("dc9462"), Color("dc9462"), MID]))
	for i in 74:      # wind marks: closer together far away
		var u := dice(i + 200)
		var y := 372.0 + 165.0 * u * u + 4.0 * dice(i)
		var x := dice(i + 300) * 1000.0 - 30.0
		var long := (22.0 + 40.0 * dice(i + 400)) * (0.6 + 0.7 * u)
		for k in 4:
			var a := k / 4.0
			var b := (k + 1) / 4.0
			ripples.append(Vector2(x + long * a, y - 4.0 * sin(a * PI)))
			ripples.append(Vector2(x + long * b, y - 4.0 * sin(b * PI)))
			ripples_lit.append(Vector2(x + long * a, y + 3.0 - 4.0 * sin(a * PI)))
			ripples_lit.append(Vector2(x + long * b, y + 3.0 - 4.0 * sin(b * PI)))
	for i in 130:
		var g := Vector2(dice(i + 700) * 960.0, 366.0 + dice(i + 900) * 174.0)
		grains.append(g)
		grains.append(g + Vector2(2.0, 0.6))
	crab_shell = Body.smooth(PackedVector2Array([Vector2(-20, -8), Vector2(-15, -17), Vector2(0, -20), Vector2(15, -17), Vector2(20, -8), Vector2(13, 2), Vector2(0, 5), Vector2(-13, 2)]), 3)

# ---------------------------------------------------------------- the ground

func sand(c: CanvasItem) -> void:
	c.draw_polygon(ground, tones)
	c.draw_multiline(ripples, Color(SHADE, 0.36), 2.2)
	c.draw_multiline(ripples_lit, Color(1.0, 0.9, 0.68, 0.55), 1.8)
	c.draw_multiline(grains, Color(SHADE, 0.5), 2.0)
	c.draw_polyline(edge, INK, 3.0)
	var lit := PackedVector2Array()
	for q in edge:
		lit.append(q + Vector2(0, 4))
	c.draw_polyline(lit, Color("ffe6b4"), 3.5)
	# the court: blue ribbon pegged to the sand, half covered here and there
	for pass_n in 2:
		var col := Color(SHADE, 0.75) if pass_n == 0 else Color("2f7fa8")
		var w := 7.0 if pass_n == 0 else 4.0
		var d := Vector2(1.5, 2.5) if pass_n == 0 else Vector2.ZERO
		for y in [370.0, 488.0]:
			for i in 6:
				var x0: float = lerpf(26.0 + SLANT * (428.0 - y), 934.0 + SLANT * (428.0 - y), i / 6.0)
				var x1: float = x0 + 151.3 - (14.0 if dice(i + int(y)) > 0.5 else 0.0)
				c.draw_line(Vector2(x0, y) + d, Vector2(x1, y + 1.5 * sin(i * 2.0)) + d, col, w)
		for x in [26.0, 934.0]:
			c.draw_line(Vector2(x + SLANT * 58.0, 370) + d, Vector2(x - SLANT * 60.0, 488) + d, col, w)

## What the feet and the falls leave in the sand.
func mark(c: CanvasItem, m: Dictionary) -> void:
	var gone: float = 1.0 - clampf((m.t - 420.0) / 120.0, 0.0, 1.0)
	var at := Vector2(m.x, m.y)
	match m.k:
		"print":
			c.draw_set_transform(at, 0.0, Vector2(1.0, 0.42))
			c.draw_circle(Vector2(1.5, 3.5), 8.0, Color(LIGHT, 0.75 * gone))
			c.draw_circle(Vector2.ZERO, 7.5, Color(SHADE, 0.55 * gone))
		"hole":
			var r: float = m.r * minf(1.0, 0.4 + m.t * 0.2)
			c.draw_set_transform(at, 0.0, Vector2(1.0, 0.34))
			c.draw_circle(Vector2(0, 3), r * 1.28, Color(LIGHT.lightened(0.2), 0.9 * gone))
			c.draw_circle(Vector2(0, -2), r * 1.08, Color(DARK, gone))
			c.draw_circle(Vector2(0, 5), r * 0.82, Color(SHADE.darkened(0.12), 0.85 * gone))
		"groove":
			var long: float = m.r * m.dir
			var p := PackedVector2Array([at, at + Vector2(long * 0.5, 2), at + Vector2(long, 0)])
			c.draw_polyline(p, Color(LIGHT.lightened(0.2), 0.8 * gone), 24.0)
			c.draw_polyline(p, Color(DARK, gone), 17.0)
			c.draw_line(at + Vector2(0, -3), at + Vector2(long, -3), Color(SHADE, 0.7 * gone), 6.0)
	c.draw_set_transform(Vector2.ZERO)

## Where the ball will fall. left = ticks to go. The ring closes on the shadow.
func target(c: CanvasItem, at: Vector2, left: float, col: Color, hot: float, clock: int) -> void:
	var near := 1.0 - clampf(left / 75.0, 0.0, 1.0)
	c.draw_set_transform(at, 0.0, Vector2(1.0, 0.34))
	c.draw_circle(Vector2.ZERO, 34.0, Color(0.16, 0.05, 0.16, 0.24 + 0.4 * near))
	c.draw_circle(Vector2.ZERO, 19.0, Color(0.16, 0.05, 0.16, 0.2 + 0.3 * near))
	var r := lerpf(94.0, 34.0, near)
	c.draw_arc(Vector2.ZERO, r, 0, TAU, 36, INK, 13.0)
	c.draw_arc(Vector2.ZERO, r, 0, TAU, 36, col.lerp(Color("ffd23f"), hot * (0.5 + 0.5 * sin(clock * 0.5))), 7.5)
	c.draw_set_transform(Vector2.ZERO)

# ---------------------------------------------------------------- the net: seen from the side, the far post to the right

## knock = {t, y, z, power}: ticks since the net was last touched, and where.
func net_at(u: float, v: float, knock: Dictionary, clock: int) -> Vector2:
	var y := lerpf(FAR, NEAR, u)
	var z := lerpf(NET_LOW, NET_TOP, v)
	var hang := sin(u * PI)
	z -= hang * (5.0 * v + 3.0)
	var wind := sin(clock * 0.05 + u * 5.0) * 2.0 * (1.0 - v) * hang
	var age: float = knock.t
	var push := 0.0
	if age < 90:
		var way := absf(y - float(knock.y)) / 128.0
		push = float(knock.power) * exp(-age * 0.045) * cos(age * 0.42 - way * 3.0) * (1.0 - 0.6 * way) * hang * (1.25 - 0.5 * v)
		z += push * 0.35 * sin(age * 0.6 + u * 9.0) * hang
	return Vector2(net_x(y) + wind + push, y - z)

func net_floor(c: CanvasItem) -> void:
	c.draw_line(Vector2(net_x(FAR), FAR) + Vector2(3, 2), Vector2(net_x(NEAR), NEAR) + Vector2(3, 2), Color(SHADE, 0.45), 8.0)
	for y in [FAR, NEAR]:
		c.draw_set_transform(Vector2(net_x(y), y), 0.0, Vector2(1.0, 0.36))
		c.draw_circle(Vector2(0, 2), 25.0, LIGHT.lightened(0.25))
		c.draw_circle(Vector2(3, 5), 21.0, DARK)
	c.draw_set_transform(Vector2.ZERO)

func net(c: CanvasItem, knock: Dictionary, clock: int) -> void:
	_post(c, FAR, knock)
	var grid := []
	for i in 13:
		var line := []
		for k in 7:
			line.append(net_at(i / 12.0, k / 6.0, knock, clock))
		grid.append(line)
	var mesh := PackedVector2Array()
	for i in 12:
		for k in 6:
			if (i + k) % 2 == 0:
				mesh.append(grid[i][k])
				mesh.append(grid[i + 1][k + 1])
			else:
				mesh.append(grid[i][k + 1])
				mesh.append(grid[i + 1][k])
	c.draw_multiline(mesh, Color(INK, 0.75), 4.0)
	c.draw_multiline(mesh, Color("fff1d6"), 1.7)
	for k in [0, 6]:
		var rope := PackedVector2Array()
		for i in 13:
			rope.append(grid[i][k])
		c.draw_polyline(rope, INK, 8.0 if k == 6 else 6.0)
		c.draw_polyline(rope, Color("f6e2b8") if k == 6 else Color("d8a868"), 4.0 if k == 6 else 2.6)
	for i in 6:       # floats of cork, painted by hand
		var at: Vector2 = grid[1 + i * 2][6]
		c.draw_circle(at, 9.0, INK)
		var col: Color = [Color("ff5a3c"), Color("ffd23f")][i % 2]
		c.draw_circle(at, 6.4, col.darkened(0.18))
		c.draw_circle(at + Vector2(-1.2, -1.6), 4.3, col)
		c.draw_circle(at + Vector2(-2, -2.6), 1.7, col.lightened(0.55))
	_post(c, NEAR, knock)

func _post(c: CanvasItem, y: float, knock: Dictionary) -> void:
	var foot := Vector2(net_x(y), y)
	var bend: float = float(knock.power) * 0.2 * exp(-float(knock.t) * 0.06) * cos(float(knock.t) * 0.5)
	var top := foot + Vector2(bend, -176)
	var mid := foot + Vector2(bend * 0.3, -86)
	var wood := Color("a8683a")
	c.draw_polyline(PackedVector2Array([foot, mid, top]), INK, 17.0)
	c.draw_circle(top, 8.5, INK)
	c.draw_polyline(PackedVector2Array([foot, mid, top]), wood.darkened(0.25), 11.0)
	c.draw_polyline(PackedVector2Array([foot + Vector2(-2, 0), mid + Vector2(-2, 0), top + Vector2(-2, 0)]), wood, 6.5)
	c.draw_polyline(PackedVector2Array([foot + Vector2(-3.5, -4), mid + Vector2(-3.5, 0), top + Vector2(-3.5, 3)]), wood.lightened(0.35), 2.0)
	for z in [146.0, 68.0]:   # rope lashings, as on the mast of a raft
		for i in 4:
			var at := foot + Vector2(bend * z / 176.0, -z - i * 5.0)
			c.draw_line(at + Vector2(-8.5, 2), at + Vector2(8.5, -2), INK, 6.0)
			c.draw_line(at + Vector2(-7.5, 1.8), at + Vector2(7.5, -1.8), Color("f6e2b8"), 3.2)

# ---------------------------------------------------------------- the ball: glow 0 to 1

func ball(c: CanvasItem, at: Vector2, spin: float, axis: float, squash: float, glow: float, white: bool, clock: int, r := 17.0) -> void:
	if glow > 0.02:
		var beat := 1.0 + 0.1 * sin(clock * 0.4)
		c.draw_circle(at, r * 2.7 * beat, Color(1.0, 0.78, 0.2, 0.16 * glow))
		c.draw_circle(at, r * 1.9 * beat, Color(1.0, 0.85, 0.3, 0.3 * glow))
		for i in 8:   # rays
			var a := i * TAU / 8.0 + clock * 0.05
			var d := Vector2(cos(a), sin(a))
			c.draw_line(at + d * r * 1.35, at + d * r * (1.8 + 0.4 * sin(clock * 0.31 + i * 2.0)), Color(1.0, 0.92, 0.5, 0.85 * glow), 3.5)
	var form := Transform2D(axis, at) * Transform2D(0.0, Vector2(1.0 + squash, 1.0 - squash * 0.8), 0.0, Vector2.ZERO) * Transform2D(-axis, Vector2.ZERO)
	c.draw_set_transform_matrix(form)
	c.draw_circle(Vector2.ZERO, r + 3.2, INK)
	if white:
		c.draw_circle(Vector2.ZERO, r + 1.0, Color.WHITE)
		c.draw_set_transform_matrix(Transform2D())
		return
	var pale := Color("fff6e2").lerp(Color("ffe45c"), glow)
	c.draw_circle(Vector2.ZERO, r, pale)
	c.draw_set_transform_matrix(form * Transform2D(spin, Vector2.ZERO))
	for i in 3:       # three curved panels
		var pts := PackedVector2Array()
		var from := TAU * i / 3.0
		for k in 5:
			var u := k / 4.0
			var a := from + u * 0.9
			pts.append(Vector2(cos(a), sin(a)) * r * (0.12 + 0.86 * u))
		for k in 3:
			var a := from + 0.9 + 0.62 * (k + 1) / 3.0
			pts.append(Vector2(cos(a), sin(a)) * r * 0.98)
		for k in 4:
			var u := 1.0 - (k + 1) / 5.0
			var a := from + 0.62 + u * 0.9
			pts.append(Vector2(cos(a), sin(a)) * r * (0.12 + 0.86 * u))
		var col: Color = [Color("2f86c8"), Color("ffcf3f"), Color("ff5f57")][i]
		c.draw_colored_polygon(pts, col.lerp(Color("ff9a2e"), glow * 0.75))
		pts.append(pts[0])
		c.draw_polyline(pts, Color(INK, 0.75), 1.6)
	c.draw_set_transform_matrix(form)
	# the dark side and the shine do not turn with it
	var moon := PackedVector2Array()
	for k in 9:
		var a := -0.45 + 2.5 * k / 8.0
		moon.append(Vector2(cos(a), sin(a)) * r)
	for k in 7:
		var a := 1.85 - 2.1 * k / 6.0
		moon.append(Vector2(cos(a), sin(a)) * r * 0.82 + Vector2(-2.6, -2.6))
	c.draw_colored_polygon(moon, Color(0.3, 0.05, 0.3, 0.34 - 0.2 * glow))
	c.draw_circle(Vector2(-6, -7), 4.2, Color(1, 1, 1, 0.8))
	c.draw_set_transform_matrix(Transform2D())

## The tail of a fast ball: line[0] is the ball itself.
func trail(c: CanvasItem, line: PackedVector2Array, heat: float, glow: float) -> void:
	var n := line.size()
	if n < 3:
		return
	var out := Color("ff7a2e") if glow > 0.5 else Color("fff1d6")
	for ring in (2 if glow > 0.5 else 1):
		var left := PackedVector2Array()
		var right := PackedVector2Array()
		for i in n:
			var d := (line[maxi(i - 1, 0)] - line[mini(i + 1, n - 1)])
			if d.length_squared() < 0.5:
				return
			var side := d.normalized().orthogonal() * (13.0 if ring == 0 else 7.0) * (1.0 - float(i) / (n - 1))
			left.append(line[i] + side)
			if i < n - 1:
				right.append(line[i] - side)
		for i in n - 2:
			var a := (0.2 + 0.55 * heat) * (1.0 - float(i) / n)
			c.draw_colored_polygon(PackedVector2Array([left[i], left[i + 1], right[i + 1], right[i]]), Color(out if ring == 0 else Color("fff0a0"), a))

# ---------------------------------------------------------------- the crabs

## at = where the feet are. up = [left claw, right claw] from 0 (down) to 1 (up). legs > 0: they walk. sunk hides the legs.
func crab(c: CanvasItem, at: Vector2, size: float, col: Color, up: Array, look: Vector2, clock: float, legs := 1.0, whistle := false) -> void:
	c.draw_set_transform(at, 0.0, Vector2(size, size))
	var dark := col.darkened(0.28)
	if legs > 0.0:
		for i in 6:
			var s := -1.0 if i < 3 else 1.0
			var k := i % 3
			var step := sin(clock * 0.5 + i * 2.1) * 3.0 * (legs - 1.0)
			var hip := Vector2(s * (10.0 + k * 1.5), -6.0 + k * 2.0)
			var knee := Vector2(s * (24.0 + 3.0 * (2 - k)), -14.0 + k * 5.0 + step)
			var foot := Vector2(s * (27.0 + 4.0 * (2 - k)) + step, 9.0 + minf(step, 0.0))
			var line := PackedVector2Array([hip, knee, foot])
			c.draw_polyline(line, INK, 6.5)
			c.draw_polyline(line, dark, 3.0)
	for i in 2:      # claws
		var s := -1.0 if i == 0 else 1.0
		var u: float = up[i]
		var elbow := Vector2(s * (25.0 + 3.0 * u), -12.0 - 7.0 * u)
		var hand := elbow + Vector2(s * lerpf(3.0, 2.0, u), lerpf(4.0, -17.0, u))
		c.draw_line(Vector2(s * 14.0, -9), elbow, INK, 8.5)
		c.draw_line(elbow, hand, INK, 8.5)
		c.draw_line(Vector2(s * 14.0, -9), elbow, dark, 4.5)
		c.draw_line(elbow, hand, dark, 4.5)
		var snap := 0.35 + 0.35 * absf(sin(clock * 0.35 + i)) * u
		claw(c, hand, Vector2(s * lerpf(-0.75, 0.25, u), -1.0).angle(), 1.0, snap, col)
	for i in 2:      # eyes on stalks
		var s := -1.0 if i == 0 else 1.0
		var eye := Vector2(s * 6.5, -31.0) + look * Vector2(3.0, 2.0)
		c.draw_line(Vector2(s * 5.0, -16), eye, INK, 6.0)
		c.draw_line(Vector2(s * 5.0, -16), eye, col, 2.6)
		c.draw_circle(eye, 7.2, INK)
		c.draw_circle(eye, 5.0, Color("fff8ea"))
		c.draw_circle(eye + look * 2.2, 2.5, INK)
	c.draw_colored_polygon(crab_shell, dark)
	c.draw_set_transform(at + Vector2(-1.6, -3.0) * size, 0.0, Vector2(size * 0.84, size * 0.76))
	c.draw_colored_polygon(crab_shell, col)
	c.draw_set_transform(at, 0.0, Vector2(size, size))
	c.draw_polyline(crab_shell, INK, 3.2)
	c.draw_line(crab_shell[-1], crab_shell[0], INK, 3.2)
	c.draw_circle(Vector2(-8, -13), 2.6, col.lightened(0.45))
	c.draw_circle(Vector2(-2, -15), 1.6, col.lightened(0.45))
	if whistle:
		c.draw_circle(Vector2(1, -3), 6.0, INK)
		c.draw_line(Vector2(1, -5), Vector2(11, -6), INK, 6.5)
		c.draw_circle(Vector2(1, -3), 3.6, Color("cfe8ee"))
		c.draw_line(Vector2(1, -5), Vector2(10, -6), Color("cfe8ee"), 3.0)
	else:
		c.draw_arc(Vector2(0, -6), 5.0, 0.3, PI - 0.3, 6, INK, 2.2)
	c.draw_set_transform(Vector2.ZERO)

## A claw. It uses the transform that is already there; big ones are drawn with size.
func claw(c: CanvasItem, at: Vector2, angle: float, size: float, open: float, col: Color) -> void:
	for i in 2:
		var s := -1.0 if i == 0 else 1.0
		var wide := 1.0 if i == 0 else 0.62
		var pts := PackedVector2Array()
		for q in [Vector2(-5, 0), Vector2(1, 8), Vector2(11, 9), Vector2(20, 1), Vector2(10, 2.4), Vector2(3, -1)]:
			var v: Vector2 = q * Vector2(1.0, s * wide)
			pts.append(at + v.rotated(angle + s * open) * size)
		c.draw_colored_polygon(pts, col.darkened(0.1 if i == 0 else 0.25))
		pts.append(pts[0])
		pts.append(pts[1])
		c.draw_polyline(pts, INK, 2.6 * sqrt(size))

# ---------------------------------------------------------------- flying sand: age in ticks

## The crown of sand of a falling ball or body.
func crown(c: CanvasItem, at: Vector2, age: float, power: float, seed_n: int, lean := 0.0) -> void:
	if age < 0.0 or age > 46.0:
		return
	var many := int(clampf(10.0 + power * 1.4, 10.0, 30.0))
	var up := clampf(1.0 - age / 20.0, 0.0, 1.0)
	if age < 20.0:    # the sheet that opens
		var tall := power * 10.0 * sin(clampf((age + 3.0) / 22.0, 0.0, 1.0) * PI)
		var wide := power * (3.0 + 3.2 * (1.0 - up * up))
		if tall > 2.0:
			var pts := PackedVector2Array()
			for i in 13:
				var u := i / 12.0
				var spike := (0.55 + 0.45 * dice(seed_n + i)) if i % 2 == 1 else 0.38
				pts.append(at + Vector2((u * 2.0 - 1.0) * wide * (0.72 + 0.28 * spike) + lean * tall * 0.4 * spike, -tall * spike * sin((0.08 + 0.84 * u) * PI)))
			pts.append(at + Vector2(wide * 0.5, 5))
			pts.append(at + Vector2(-wide * 0.5, 5))
			c.draw_colored_polygon(pts, Color(MID, 0.5 + 0.5 * up))
			pts.append(pts[0])
			c.draw_polyline(pts, Color(INK, up), 3.0)
	for i in many:
		var a := -PI * (0.12 + 0.76 * (i + dice(seed_n + i)) / many)
		var v := Vector2(cos(a) * 0.8 + lean, sin(a)) * power * (0.45 + 0.65 * dice(seed_n + i + 31))
		var q := v * age + Vector2(0, 0.26 * age * age)
		if q.y > 8.0:
			continue
		var r := (2.0 + 3.4 * dice(seed_n + i + 77)) * (1.0 - age / 60.0)
		if i % 2 == 0:
			c.draw_circle(at + q, r + 1.8, INK)
		c.draw_circle(at + q, r, LIGHT if i % 3 else DARK)

func puff(c: CanvasItem, at: Vector2, age: float, size: float, seed_n: int, many := 5, away := 0.0) -> void:
	if age < 0.0 or age >= 28.0:
		return
	var u := age / 28.0
	var go := 1.0 - (1.0 - u) * (1.0 - u) * (1.0 - u)
	for i in many:
		var way := (i + 0.5) / many * 2.0 - 1.0 + 0.3 * (dice(seed_n + i) - 0.5)
		var q := at + Vector2((way + away) * size * (0.4 + go), -size * (0.1 + 0.55 * dice(seed_n + i + 9)) * go)
		var r := size * (0.15 + 0.17 * dice(seed_n + i + 20)) * (0.6 + 0.8 * go) * (1.0 - u * u)
		if r > 0.8:
			c.draw_circle(q, r + 2.0, Color(SHADE, 0.6 * (1.0 - u)))
			c.draw_circle(q, r, Color(LIGHT, 0.95 - 0.6 * u))
