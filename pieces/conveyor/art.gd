extends RefCounted
## Everything that is drawn in the conveyor. Each function paints a formula of its arguments and remembers nothing,
## except `kept`: outlines built once from constants.
const Ink := preload("res://pieces/conveyor/ink.gd")
const LINE := Color("1b1020")
const CREAM := Color("fff1d6")
const GOLD := Color("ffcf3f")
const RED := Color("d8382c")
const JUTE := Color("d9b276")
const JUTE_LOW := Color("8a5b45")
const GREEN := Color("2f7a43")
const RUBBER := Color("3b3249")
const STEEL := Color("9aa0b4")
const FRAME := Color("35587f")
const FRAME_LOW := Color("22304f")
const YELLOW := Color("f6b52e")
const YELLOW_LOW := Color("b9562a")
const BEAN := Color("6b3a24")

const TOP := 324.0      # the belt on the screen: far edge, near edge
const NEAR := 360.0
const FOOT := 352.0     # where things stand on it
const DRUM := Vector2(196, 384)
const DRUM_R := 24.0
const AXLE := 380.0
const ROLL := 11.0
const FLOOR := 424.0
const MOUTH := 868.0    # near corner of the tunnel; the far one is 32 px to the left

var base := Transform2D.IDENTITY   # moves a whole group: a jolt, the lifted sling. Written by draw before each use
var kept := {}

func at(c: CanvasItem, pos: Vector2, turn := 0.0, size := Vector2.ONE) -> void:
	c.draw_set_transform_matrix(base * Transform2D(turn, size, 0.0, pos))

func plain(c: CanvasItem) -> void:
	c.draw_set_transform_matrix(base)

static func dice(n: int) -> float:
	return Ink._dice(n)

## A closed shape with light from above left: `hi` runs into `lo` toward the lower right.
func form(c: CanvasItem, p: PackedVector2Array, hi: Color, lo: Color, line := 3.0) -> void:
	var low := INF
	var high := -INF
	for q in p:
		var v := q.y + q.x * 0.35
		low = minf(low, v)
		high = maxf(high, v)
	var cols := PackedColorArray()
	for q in p:
		cols.append(hi.lerp(lo, (q.y + q.x * 0.35 - low) / maxf(high - low, 0.01)))
	c.draw_polygon(p, cols)
	if line > 0.0:
		rim(c, p, LINE, line)

func rim(c: CanvasItem, p: PackedVector2Array, col: Color, wide: float) -> void:
	var q := p.duplicate()
	q.append(p[0])
	q.append(p[1])
	c.draw_polyline(q, col, wide, true)

func keep(name: String, points: Array, size := 1.0, per := 4) -> PackedVector2Array:
	if not kept.has(name):
		var p := PackedVector2Array()
		for q: Vector2 in points:
			p.append(q * size)
		kept[name] = Ink.smooth(p, per)
	return kept[name]

func quad(a: Vector2, b: Vector2, d: Vector2, e: Vector2) -> PackedVector2Array:
	return PackedVector2Array([a, b, d, e])

func bar(c: CanvasItem, a: Vector2, b: Vector2, wide: float, col: Color, line := 3.0) -> void:
	var u := (b - a).normalized() * line
	c.draw_line(a - u, b + u, LINE, wide + line * 2.0)
	c.draw_line(a, b, col, wide)
	var side := (b - a).orthogonal().normalized() * wide * 0.25
	if side.y > 0.0 or (side.y == 0.0 and side.x > 0.0):
		side = -side
	c.draw_line(a + side, b + side, col.lightened(0.25), wide * 0.25)

func stripes(c: CanvasItem, r: Rect2, step := 14.0) -> void:
	c.draw_rect(r.grow(2.5), LINE)
	c.draw_rect(r, YELLOW)
	var lean := minf(r.size.y, step)
	var x := r.position.x
	while x < r.end.x - 1.0:
		var x1 := minf(x + step * 0.5, r.end.x)
		c.draw_colored_polygon(quad(Vector2(minf(x + lean * 0.5, r.end.x - 0.5), r.position.y), Vector2(minf(x1 + lean * 0.5, r.end.x), r.position.y), Vector2(x1, r.end.y), Vector2(x, r.end.y)), Color("2b2233"))
		x += step

func shadow(c: CanvasItem, pos: Vector2, wide: float, high := 0.0) -> void:
	var k := clampf(1.0 - high / 420.0, 0.25, 1.0)
	at(c, pos, 0.0, Vector2(1.0, 0.22))
	c.draw_circle(Vector2.ZERO, wide * 0.5 * k, Color(0.07, 0.03, 0.12, 0.45 * k))
	plain(c)

# ---------------------------------------------------------------- the machine

## Behind everything: shadow, far rail, the band of rubber with its cleats.
func belt(c: CanvasItem, run: float, right: float) -> void:
	c.draw_colored_polygon(quad(Vector2(176, 414), Vector2(966, 414), Vector2(966, 440), Vector2(158, 440)), Color(0.07, 0.03, 0.12, 0.38))
	for x in [262.0, 420.0, 578.0, 736.0]:
		bar(c, Vector2(x + 10, 366), Vector2(x + 10, 392), 7, FRAME_LOW, 2.5)
	c.draw_rect(Rect2(196, TOP - 6, right - 196, 8), LINE)
	c.draw_rect(Rect2(196, TOP - 4, right - 196, 3), FRAME.lightened(0.2))
	var band := kept.get("band", PackedVector2Array()) as PackedVector2Array
	if band.is_empty():
		band = PackedVector2Array([Vector2(right, TOP)])
		for i in 9:   # around the drum: the far edge, then the near edge
			var a := -PI * 0.5 - PI * 0.5 * i / 8.0
			band.append(Vector2(DRUM.x, TOP + DRUM_R) + Vector2(cos(a), sin(a)) * DRUM_R)
		band.append_array([Vector2(DRUM.x - DRUM_R, DRUM.y), Vector2(DRUM.x, DRUM.y), Vector2(DRUM.x, NEAR), Vector2(right, NEAR)])
		kept["band"] = band
	c.draw_colored_polygon(band, RUBBER)
	c.draw_rect(Rect2(196, TOP + 2, right - 196, 9), RUBBER.lightened(0.17))
	var cleats := PackedVector2Array()
	var shine := PackedVector2Array()
	for i in 17:
		var x := fposmod(i * 44.0 - run, 748.0) + 190.0
		if x > 194.0 and x < right:
			cleats.append_array([Vector2(x, TOP + 2), Vector2(x - 6, NEAR)])
			shine.append_array([Vector2(x + 3.5, TOP + 2), Vector2(x - 2.5, NEAR)])
	for i in 3:   # cleats going over the drum
		var a := -PI * 0.5 - fposmod(run / DRUM_R + i * 0.6, 1.8)
		if a > -PI:
			var q := Vector2(cos(a), sin(a)) * DRUM_R
			cleats.append_array([Vector2(DRUM.x, TOP + DRUM_R) + q, DRUM + q])
	c.draw_multiline(cleats, Color("1f1729"), 4.0)
	c.draw_multiline(shine, Color("6d5b78"), 2.0)
	var joint := fposmod(1500.0 - run, 1540.0) + 170.0   # the mended place passes once in a while
	if joint < right - 14.0 and joint > 204.0:
		var z := PackedVector2Array()
		for i in 9:
			z.append(Vector2(joint + (5.0 if i % 2 == 0 else -5.0) - i * 0.7, TOP + 3 + i * 4.2))
		c.draw_polyline(z, GOLD.darkened(0.15), 2.5)
	rim(c, band, LINE, 3.0)

## The near side: thickness of the rubber, rollers, rail, legs, the big drum and the ten bulbs.
func side(c: CanvasItem, run: float, right: float, lit: int, party: float, flash: float) -> void:
	# the way back, under the rollers
	c.draw_rect(Rect2(196, 396, right - 196, 9), LINE)
	var back := PackedVector2Array()
	for i in 18:
		var x := fposmod(i * 44.0 + run, 792.0) + 196.0
		if x < right - 5.0:
			back.append_array([Vector2(x, 400), Vector2(x + 14, 400)])
	c.draw_multiline(back, Color("5a4a66"), 5.0)
	for x in [250.0, 408.0, 566.0, 724.0]:
		bar(c, Vector2(x, 398), Vector2(x, FLOOR - 2), 11, FRAME, 3.0)
		bar(c, Vector2(x - 9, FLOOR), Vector2(x + 9, FLOOR), 5, STEEL.darkened(0.25), 2.5)
	var n := int((right - 236.0) / 40.0) + 1
	for i in n:
		roller(c, Vector2(236.0 + i * 40.0, AXLE), ROLL, -run / ROLL + i * 0.9)
	c.draw_rect(Rect2(196, NEAR - 1, right - 196, 9), LINE)
	c.draw_rect(Rect2(196, NEAR, right - 196, 5), Color("54465f"))
	var teeth := PackedVector2Array()
	for i in 36:
		var x := fposmod(i * 22.0 - run, 792.0) + 196.0
		if x < right - 9.0:
			teeth.append_array([Vector2(x, NEAR + 2.5), Vector2(x + 9, NEAR + 2.5)])
	c.draw_multiline(teeth, Color("8d7790"), 3.0)
	# rail
	c.draw_rect(Rect2(218, 387, right - 218, 19), LINE)
	c.draw_rect(Rect2(221, 390, right - 221, 13), FRAME)
	c.draw_rect(Rect2(221, 390, right - 221, 3.5), FRAME.lightened(0.3))
	c.draw_rect(Rect2(221, 400, right - 221, 3), FRAME_LOW)
	for i in 10:
		var p := Vector2(291.0 + i * 53.0, 397.0)
		var on := i < lit or party >= 0.0
		var hot := 0.0
		if party >= 0.0:   # the light runs along the row
			hot = maxf(0.0, 1.0 - fposmod(party * 0.35 - i, 10.0) * 0.3)
		elif i == lit - 1:
			hot = flash
		if on:
			c.draw_circle(p, 13.0 + 7.0 * hot, Color(1.0, 0.8, 0.25, 0.22 + 0.2 * hot))
		c.draw_circle(p, 8.5, LINE)
		c.draw_circle(p, 6.0, (GOLD.lerp(CREAM, hot)) if on else Color("4b3d5e"))
		c.draw_circle(p + Vector2(-1.8, -2.0), 2.0, CREAM if on else Color("8474a0"))
	# drum
	c.draw_circle(DRUM, DRUM_R + 1.5, LINE)
	c.draw_circle(DRUM, DRUM_R - 1.5, RUBBER.lightened(0.12))
	c.draw_circle(DRUM, DRUM_R - 6.0, LINE)
	c.draw_circle(DRUM, DRUM_R - 8.0, YELLOW_LOW.lightened(0.1))
	c.draw_circle(DRUM + Vector2(-2, -2.5), DRUM_R - 11.0, YELLOW)
	var spokes := PackedVector2Array()
	for i in 3:
		var a := -run / DRUM_R + i * TAU / 3.0
		spokes.append_array([DRUM + Vector2(cos(a), sin(a)) * 4.0, DRUM + Vector2(cos(a), sin(a)) * 15.0])
	c.draw_multiline(spokes, LINE, 5.0)
	c.draw_circle(DRUM, 5.5, LINE)
	c.draw_circle(DRUM, 3.0, STEEL.lightened(0.3))

func roller(c: CanvasItem, p: Vector2, r: float, turn: float) -> void:
	c.draw_circle(p, r + 2.5, LINE)
	c.draw_circle(p, r, STEEL.darkened(0.38))
	c.draw_circle(p + Vector2(-1.4, -1.6), r - 2.0, STEEL)
	var u := Vector2(cos(turn), sin(turn))
	var w := u.orthogonal()
	c.draw_colored_polygon(quad(p + u * (r - 1.0) + w * 3.5, p + w * 2.5, p - w * 2.5, p + u * (r - 1.0) - w * 3.5), YELLOW)   # a painted mark: one sees it go round
	c.draw_line(p - u * (r - 2.0), p - u * 3.0, LINE, 3.5)
	c.draw_circle(p, 3.6, LINE)
	c.draw_circle(p, 1.8, CREAM)

## The tunnel, behind the things that come out: opening and dark inside.
func tunnel_back(c: CanvasItem) -> void:
	c.draw_colored_polygon(quad(Vector2(MOUTH - 32, 212), Vector2(MOUTH + 4, 200), Vector2(MOUTH + 4, NEAR + 2), Vector2(MOUTH - 32, TOP)), Color("150d1c"))
	form(c, quad(Vector2(MOUTH - 36, 192), Vector2(MOUTH - 28, 190), Vector2(MOUTH - 28, 388), Vector2(MOUTH - 36, 384)), FRAME, FRAME_LOW)

func strips(c: CanvasItem, bends: Array) -> void:
	for i in bends.size():
		var u := i / float(bends.size() - 1)
		var top := Vector2(MOUTH - 27 + 23.0 * u, 209 - 6.0 * u)
		var long: float = 112.0 + 30.0 * u
		var b: float = bends[i]
		var knee := top + Vector2(-sin(b * 0.7), cos(b * 0.7)) * long * 0.5
		var tip := knee + Vector2(-sin(b * 1.35), cos(b * 1.35)) * long * 0.5
		var w := Vector2(4.4, 1.0)
		var p := PackedVector2Array([top - w, top + w, knee + w, tip + w, tip - w, knee - w])
		c.draw_colored_polygon(p, Color("b9803a") if i % 2 == 0 else Color("d29a44"))
		rim(c, p, LINE, 2.0)
		c.draw_line(top - w * 0.4, knee - w * 0.4, Color("f0c878"), 1.5)

func tunnel_front(c: CanvasItem, glow: String, next: String, clock: float) -> void:
	var wall := quad(Vector2(MOUTH, 186), Vector2(970, 186), Vector2(970, FLOOR), Vector2(MOUTH, FLOOR))
	form(c, wall, Color("4a7096"), Color("26395c"))
	c.draw_colored_polygon(quad(Vector2(MOUTH - 36, 194), Vector2(MOUTH, 186), Vector2(MOUTH, 202), Vector2(MOUTH - 36, 208)), YELLOW)
	rim(c, quad(Vector2(MOUTH - 36, 194), Vector2(MOUTH, 186), Vector2(MOUTH, 202), Vector2(MOUTH - 36, 208)), LINE, 2.5)
	for i in 3:
		c.draw_line(Vector2(MOUTH - 30 + i * 12, 206 - i * 2.6), Vector2(MOUTH - 25 + i * 12, 192 - i * 2.6), LINE, 4.5)
	for x in [886.0, 912.0, 938.0]:   # pressed ribs, like the containers behind it
		c.draw_line(Vector2(x, 310), Vector2(x, 396), Color("1e2c4a"), 5.0)
		c.draw_line(Vector2(x - 4, 310), Vector2(x - 4, 396), Color("6f98ba"), 2.0)
	c.draw_line(Vector2(MOUTH + 4, 190), Vector2(970, 190), Color("8fb6cf"), 3.0)
	stripes(c, Rect2(MOUTH + 2, 404, 104, 13))
	for p in [Vector2(877, 200), Vector2(877, 394), Vector2(951, 200)]:
		c.draw_circle(p, 3.0, LINE)
		c.draw_circle(p + Vector2(-0.6, -0.8), 1.6, STEEL)
	c.draw_polyline(PackedVector2Array([Vector2(930, 256), Vector2(927, 300), Vector2(921, 330), Vector2(924, 402)]), Color("a5502c"), 2.0)   # rust that ran down
	# the screen: what is coming, seen through
	var r := Rect2(884, 214, 68, 68)
	c.draw_rect(r.grow(6), LINE)
	c.draw_rect(r.grow(3), STEEL.darkened(0.2))
	c.draw_rect(r, Color("0f3a38"))
	c.draw_rect(Rect2(r.position + Vector2(0, fposmod(clock * 0.8, 62.0)), Vector2(68, 5)), Color(0.5, 1.0, 0.8, 0.16))
	var mid := r.get_center()
	match next:
		"s":
			_ray_sack(c, mid + Vector2(0, 22), 1.0)
		"c", "b":
			_ray_crate(c, mid + Vector2(0, 22), 1.0 if next == "c" else 1.2)
		"k":
			_ray_crate(c, mid + Vector2(0, 3), 0.66)
			_ray_sack(c, mid + Vector2(0, 28), 0.62)
		"o":
			_ray_crate(c, mid + Vector2(0, 28), 0.66)
			_ray_sack(c, mid + Vector2(0, -2), 0.62)
	c.draw_line(r.position + Vector2(6, 16), r.position + Vector2(18, 4), Color(1, 1, 1, 0.35), 3.0)
	lamp(c, Vector2(918, 180), glow, clock)

func _ray_sack(c: CanvasItem, p: Vector2, k: float) -> void:
	var g := Color("7dffb0")
	var q := PackedVector2Array([Vector2(-18, 0), Vector2(18, 0), Vector2(21, -14), Vector2(12, -30), Vector2(4, -35), Vector2(9, -43), Vector2(-9, -43), Vector2(-4, -35), Vector2(-12, -30), Vector2(-21, -14)])
	for i in q.size():
		q[i] = p + q[i] * k
	c.draw_colored_polygon(q, Color(g, 0.28))
	rim(c, q, g, 2.5)
	c.draw_line(p + Vector2(-4, -20) * k, p + Vector2(4, -10) * k, g, 9.0 * k)

func _ray_crate(c: CanvasItem, p: Vector2, k: float) -> void:
	var g := Color("ff7a5c")
	var r := Rect2(p + Vector2(-20, -40) * k, Vector2(40, 40) * k)
	c.draw_rect(r, Color(g, 0.28))
	c.draw_rect(r, g, false, 2.5)
	c.draw_line(r.position + Vector2(5, 5) * k, r.end - Vector2(5, 5) * k, CREAM, 5.0 * k)
	c.draw_line(r.position + Vector2(35, 5) * k, r.position + Vector2(5, 35) * k, CREAM, 5.0 * k)

func lamp(c: CanvasItem, p: Vector2, mood: String, clock: float) -> void:
	var col := Color("55e07a") if mood == "go" else Color("ff4a38") if mood == "stop" else GOLD if mood == "warn" else Color("5b4a68")
	if mood != "":
		var beat := 0.75 + 0.25 * sin(clock * (0.1 if mood == "go" else 0.22))
		c.draw_circle(p + Vector2(0, -10), 40, Color(col, 0.10 * beat))
		c.draw_circle(p + Vector2(0, -10), 25, Color(col, 0.22 * beat))
	var dome := kept.get("dome", PackedVector2Array()) as PackedVector2Array
	if dome.is_empty():
		for i in 9:
			var a := -PI * i / 8.0
			dome.append(Vector2(cos(a) * 12.0, sin(a) * 19.0))
		kept["dome"] = dome
	at(c, p)
	form(c, dome, col.lightened(0.35), col.darkened(0.15))
	c.draw_rect(Rect2(-17, -1, 34, 8), LINE)
	c.draw_rect(Rect2(-14, 1, 28, 3.5), STEEL)
	if mood == "stop" or mood == "warn":   # the mirror that turns inside
		c.draw_line(Vector2(cos(clock * 0.16) * 8.0, -14), Vector2(cos(clock * 0.16) * 8.0, -3), CREAM, 4.0)
	else:
		c.draw_circle(Vector2(-4, -11), 2.6, CREAM)
	plain(c)

## The gate at the end of the belt. swing 0 = open, 1 = shut.
func gate_post(c: CanvasItem) -> void:
	bar(c, Vector2(214, 196), Vector2(214, 384), 11, FRAME, 3.0)
	stripes(c, Rect2(208.5, 268, 11, 52), 13.0)

func gate_arm(c: CanvasItem, swing: float, mood: String, clock: float) -> void:
	var pin := Vector2(214, 218)
	at(c, pin, lerpf(-0.5, PI * 0.5, swing))
	c.draw_rect(Rect2(-14, -9, 128, 18), LINE)
	c.draw_rect(Rect2(-11, -6, 122, 12), CREAM)
	for i in 4:
		c.draw_colored_polygon(quad(Vector2(12 + i * 26, -6), Vector2(25 + i * 26, -6), Vector2(20 + i * 26, 6), Vector2(7 + i * 26, 6)), RED)
	c.draw_line(Vector2(-10, -4), Vector2(110, -4), Color(1, 1, 1, 0.5), 2.0)
	plain(c)
	c.draw_circle(pin, 11, LINE)
	c.draw_circle(pin, 8, FRAME.lightened(0.2))
	c.draw_circle(pin, 3, LINE)
	lamp(c, Vector2(214, 194), mood, clock)

# ---------------------------------------------------------------- crates

## Foot = middle of the lower front edge. `age` = ticks since the last blow, way = where it was pushed. broken 0 to 1.
func crate(c: CanvasItem, foot: Vector2, wide: float, high: float, lean: float, size: Vector2, age: float, broken: float, seed_n: int, glow: float) -> void:
	at(c, foot, lean, size)
	var w := wide * 0.5
	var deep := wide * 0.17
	if glow > 0.0:   # a mark that nobody can miss
		c.draw_rect(Rect2(-w - 9, -high - deep - 8, wide + 18, high + deep + 14), Color(1.0, 0.36, 0.2, 0.20 * glow))
		c.draw_rect(Rect2(-w - 5, -high - deep - 4, wide + 10, high + deep + 7), Color(1.0, 0.72, 0.3, 0.42 * glow))
	var top := quad(Vector2(-w, -high), Vector2(-w + deep * 0.7, -high - deep), Vector2(w - deep * 0.7, -high - deep), Vector2(w, -high))
	c.draw_colored_polygon(top, Color("f0a45c"))
	c.draw_line(Vector2(-w * 0.35, -high), Vector2(-w * 0.28, -high - deep), Color("9c4f30"), 2.0)
	c.draw_line(Vector2(w * 0.35, -high), Vector2(w * 0.28, -high - deep), Color("9c4f30"), 2.0)
	rim(c, top, LINE, 3.0)
	c.draw_rect(Rect2(-w - 1.5, -high - 1.5, wide + 3, high + 3), LINE)
	var boards := 4 if wide < 90.0 else 5
	var bh := (high - 3.0) / boards
	for i in boards:
		var col := RED.lerp(Color("a3283a"), 0.18 + 0.5 * dice(seed_n + i) * 0.7 + 0.28 * i / boards)
		var y := -high + 1.5 + i * bh
		c.draw_rect(Rect2(-w + 1.5, y, wide - 3, bh - 1.5), col)
		c.draw_line(Vector2(-w + 3, y + 1.5), Vector2(w - 3, y + 1.5), col.lightened(0.22), 2.0)
		var k := dice(seed_n * 3 + i)
		c.draw_line(Vector2(-w + 14 + 20 * k, y + bh * 0.62), Vector2(w - 26 + 12 * k, y + bh * 0.55), col.darkened(0.3), 1.5)
	# frame of bare wood
	var f := 7.5 if wide < 90.0 else 10.0
	var wood := Color("e09a55")
	for r in [Rect2(-w, -high, f, high), Rect2(w - f, -high, f, high), Rect2(-w, -high, wide, f), Rect2(-w, -f, wide, f)]:
		c.draw_rect(r, LINE)
		c.draw_rect(r.grow(-1.3), wood if r.position.x < 0.0 and r.position.y < -f - 1.0 else wood.darkened(0.25))
	var nails := PackedVector2Array()
	for sx in [-1.0, 1.0]:
		for y in [-f * 0.5, -high * 0.5, -high + f * 0.5]:
			nails.append_array([Vector2(sx * (w - f * 0.5) - 1.2, y), Vector2(sx * (w - f * 0.5) + 1.2, y)])
	c.draw_multiline(nails, LINE, 2.6)
	_cross(c, Vector2(0, -high * 0.5), minf(w, high * 0.5) - f - 2.0, 13.0 * wide / 74.0, seed_n)
	if broken > 0.0:
		var many := 2 + int(broken * 5.0)
		for i in many:
			var a := Vector2((dice(seed_n + i * 7) - 0.5) * wide * 0.8, -high * (0.12 + 0.76 * dice(seed_n + i * 11)))
			var d := Vector2(wide * 0.10, high * 0.11)
			if i % 2 == 0:
				d.x = -d.x
			var line := PackedVector2Array([a - d, a - d * 0.3 + Vector2(d.x, 0) * 0.5, a + d * 0.2 - Vector2(d.x, 0) * 0.5, a + d])
			c.draw_polyline(line, LINE, 4.5)
			c.draw_polyline(line, Color("ffcf8a"), 1.2)
	if age < 4.0:
		c.draw_rect(Rect2(-w, -high, wide, high), Color(1, 1, 0.94, 0.92 - 0.22 * age))
	plain(c)

func _cross(c: CanvasItem, mid: Vector2, r: float, thick: float, seed_n: int) -> void:
	var a := mid + Vector2(-r, -r * 0.94)
	var b := mid + Vector2(r, r)
	var d := mid + Vector2(r * 0.96, -r)
	var e := mid + Vector2(-r, r * 0.92)
	c.draw_line(a, b, LINE, thick + 5.0)
	c.draw_line(d, e, LINE, thick + 5.0)
	c.draw_line(a, b, CREAM, thick)
	c.draw_line(d, e, CREAM, thick)
	c.draw_line(d + Vector2(-1, 1) * thick * 0.35, d.lerp(e, 0.3) + Vector2(-1, 1) * thick * 0.3, Color("d9c3b4"), 2.0)
	var x := -r * (0.4 + 0.3 * dice(seed_n))   # wet paint that ran
	c.draw_line(mid + Vector2(x, -x * 0.92 + thick * 0.4), mid + Vector2(x, -x * 0.92 + thick * 1.15), CREAM, 3.5)

## A flying piece: a plank, or half of the marked face.
func bit(c: CanvasItem, pos: Vector2, turn: float, long: float, kind: int, fade: float, face: float) -> void:
	at(c, pos, turn, Vector2(1.0, face))
	if kind == 0 or kind == 3:
		var col := Color("e09a55") if kind == 0 else RED.darkened(0.12)
		var p := PackedVector2Array([Vector2(-long * 0.5, -4), Vector2(long * 0.42, -5), Vector2(long * 0.5, -1), Vector2(long * 0.38, 1), Vector2(long * 0.47, 5), Vector2(-long * 0.46, 4), Vector2(-long * 0.36, 1)])
		c.draw_colored_polygon(p, Color(col, fade))
		rim(c, p, Color(LINE, fade), 2.5)
		c.draw_line(Vector2(-long * 0.34, -2), Vector2(long * 0.3, -2.5), Color(col.lightened(0.3), fade), 1.5)
	else:
		var m := 1.0 if kind == 1 else -1.0
		var h := long
		var p := PackedVector2Array([Vector2(-h * 0.26 * m, -h * 0.5), Vector2(h * 0.2 * m, -h * 0.5), Vector2(h * 0.06 * m, -h * 0.2), Vector2(h * 0.26 * m, -h * 0.02), Vector2(h * 0.08 * m, h * 0.2), Vector2(h * 0.2 * m, h * 0.5), Vector2(-h * 0.26 * m, h * 0.5)])
		c.draw_colored_polygon(p, Color(RED, fade))
		c.draw_line(Vector2(-h * 0.16 * m, -h * 0.36), Vector2(h * 0.14 * m, -h * 0.03), Color(CREAM, fade), h * 0.17)
		c.draw_line(Vector2(-h * 0.16 * m, h * 0.36), Vector2(h * 0.14 * m, h * 0.03), Color(CREAM, fade), h * 0.17)
		c.draw_line(Vector2(-h * 0.22 * m, -h * 0.5), Vector2(-h * 0.22 * m, h * 0.5), Color(Color("e09a55"), fade), h * 0.1)
		rim(c, p, Color(LINE, fade), 3.0)
	plain(c)

# ---------------------------------------------------------------- coffee

## A sack that stands. hw = half width, h = height of the body, slump = how far the top leans, flop = the tied ears, later.
func sack(c: CanvasItem, foot: Vector2, hw: float, h: float, slump: float, flop: float, turn: float, white: float, seed_n: int, dent := 0.0) -> void:
	at(c, foot, turn)
	var r := dice(seed_n) * 0.06
	var p := PackedVector2Array([Vector2(-0.84, 0), Vector2(0, 0.02), Vector2(0.86, 0), Vector2(1.06 + r, -0.17), Vector2(1.0, -0.46), Vector2(0.78, -0.74), Vector2(0.24, -0.93), Vector2(-0.24, -0.93), Vector2(-0.74 - r, -0.75), Vector2(-0.98, -0.45), Vector2(-1.08, -0.16)])
	for i in p.size():
		var k := -p[i].y
		p[i] = Vector2(p[i].x * hw + slump * k * k, p[i].y * h)
	if dent != 0.0:   # the fist is in it
		var j := 9 if dent > 0.0 else 4
		p[j].x += dent
		p[j + (-1 if dent > 0.0 else 1)].x += dent * 0.6
	_sack_body(c, Ink.smooth(p, 3), hw, h, slump, flop, seed_n)
	if white > 0.0:
		c.draw_colored_polygon(Ink.smooth(p, 3), Color(1, 1, 0.94, white))
	plain(c)

func _sack_body(c: CanvasItem, body: PackedVector2Array, hw: float, h: float, slump: float, flop: float, seed_n: int) -> void:
	var neck := Vector2(slump * 0.88, -h * 0.93)
	var ears := PackedVector2Array([Vector2(-5, 3), Vector2(-15, -11), Vector2(-9, -12), Vector2(-6, -17), Vector2(1, -13), Vector2(8, -18), Vector2(10, -11), Vector2(16, -9), Vector2(5, 3)])
	for i in ears.size():
		var q := ears[i]
		q = q.rotated(flop * (0.5 - q.y / 26.0))
		ears[i] = neck + q
	form(c, ears, JUTE.lightened(0.12), JUTE_LOW.lightened(0.15), 2.5)
	form(c, body, JUTE.lightened(0.14), JUTE_LOW, 3.2)
	var folds := PackedVector2Array()
	for i in 4:   # creases that run down from the string
		var x := (i - 1.5) * 0.36
		folds.append_array([neck + Vector2(x * 9.0, 7), Vector2(slump * 0.5 + x * hw * 0.95, -h * (0.72 - 0.05 * absf(x) * 3.0))])
	c.draw_multiline(folds, Color(JUTE_LOW.darkened(0.15), 0.8), 2.0)
	var sag := PackedVector2Array()   # the belly hangs over the lower seam
	for i in 7:
		var u := i / 6.0 * 2.0 - 1.0
		sag.append(Vector2(u * hw * 0.9, -h * (0.10 + 0.05 * u * u)))
	c.draw_polyline(sag, Color(JUTE_LOW.darkened(0.25), 0.75), 2.5)
	c.draw_line(Vector2(-hw * 0.82 + slump * 0.2, -h * 0.46), Vector2(-hw * 0.60 + slump * 0.5, -h * 0.70), Color("ffeec2"), 4.0)
	if h > 30.0:
		stamp(c, Vector2(slump * 0.2 + hw * 0.04, -h * 0.42), minf(hw / 40.0, h / 58.0))
	c.draw_line(neck + Vector2(-8, 3), neck + Vector2(8, 3), LINE, 7.0)
	c.draw_line(neck + Vector2(-7, 3), neck + Vector2(7, 3), RED if seed_n < 0 else Color("e8d9a8"), 3.5)

## The print on the sack: a bean between two leaves.
func stamp(c: CanvasItem, p: Vector2, k: float) -> void:
	var leaf := keep("leaf", [Vector2(0, 0), Vector2(9, -10), Vector2(22, -8), Vector2(12, 1)], 1.0, 3)
	var bean := keep("bean", [Vector2(-8, 10), Vector2(-11, -2), Vector2(-3, -14), Vector2(8, -10), Vector2(11, 2), Vector2(3, 14)], 1.0, 3)
	var q := PackedVector2Array()
	for v in leaf:
		q.append(p + (v + Vector2(6, 3)) * k)
	c.draw_colored_polygon(q, GREEN)
	for i in leaf.size():
		q[i] = p + Vector2(-leaf[i].x - 6.0, leaf[i].y + 3.0) * k
	c.draw_colored_polygon(q, GREEN)
	q.clear()
	for v in bean:
		q.append(p + v * k)
	c.draw_colored_polygon(q, Color("55291c"))
	c.draw_polyline(PackedVector2Array([p + Vector2(4, -11) * k, p + Vector2(-1.5, -4) * k, p + Vector2(1.5, 4) * k, p + Vector2(-4, 11) * k]), JUTE.lightened(0.1), 3.0 * k)

## A sack in the pile, lying: the same body, built once.
func lying(c: CanvasItem, pos: Vector2, flip: bool, size: Vector2, kind: int) -> void:
	var name := "lying%d" % (kind % 3)
	if not kept.has(name):
		var p := PackedVector2Array([Vector2(-40, -5), Vector2(-20, 1), Vector2(14, 2), Vector2(37, -3), Vector2(42, -16), Vector2(36, -31), Vector2(12, -35 - kind % 3 * 2), Vector2(-16, -33 + kind % 3 * 2), Vector2(-37, -29), Vector2(-43, -17)])
		kept[name] = Ink.smooth(p, 3)
	var body: PackedVector2Array = kept[name]
	at(c, pos, 0.0, Vector2(-size.x if flip else size.x, size.y))
	var ear := keep("ear", [Vector2(-38, -22), Vector2(-52, -30), Vector2(-49, -18), Vector2(-54, -9), Vector2(-39, -11)], 1.0, 2)
	c.draw_colored_polygon(ear, JUTE)
	rim(c, ear, LINE, 2.5)
	form(c, body, JUTE.lightened(0.14), JUTE_LOW.darkened(0.08), 3.0)
	c.draw_line(Vector2(-39, -24), Vector2(-39, -10), Color("e8d9a8"), 3.5)
	c.draw_line(Vector2(-27, -29), Vector2(12, -31), Color("ffeec2"), 3.0)
	c.draw_polyline(PackedVector2Array([Vector2(-34, -9), Vector2(-10, -4), Vector2(18, -4), Vector2(37, -10)]), Color(JUTE_LOW.darkened(0.3), 0.7), 2.5)
	stamp(c, Vector2(5, -17), 0.62)
	plain(c)

## The empty skin after a sack burst. u 0 = full, 1 = flat.
func rag(c: CanvasItem, foot: Vector2, hw: float, u: float, fade: float) -> void:
	var h := lerpf(58.0, 13.0, 1.0 - pow(1.0 - u, 2.0))
	at(c, foot)
	var p := Ink.smooth(PackedVector2Array([Vector2(-hw * 1.05, 0), Vector2(0, 1.5), Vector2(hw * 1.1, 0), Vector2(hw * 0.95, -h * 0.5), Vector2(hw * 0.45, -h * 0.86), Vector2(hw * 0.12, -h * 0.5), Vector2(-hw * 0.2, -h * 0.9), Vector2(-hw * 0.7, -h * 0.95), Vector2(-hw * 1.05, -h * 0.4)]), 3)
	c.draw_colored_polygon(p, Color(JUTE.darkened(0.12), fade))
	rim(c, p, Color(LINE, fade), 3.0)
	c.draw_line(Vector2(-hw * 0.6, -h * 0.55), Vector2(-hw * 0.1, -h * 0.35), Color(JUTE_LOW, fade), 2.5)
	c.draw_line(Vector2(hw * 0.2, -h * 0.3), Vector2(hw * 0.7, -h * 0.4), Color(JUTE_LOW, fade), 2.5)
	plain(c)

## Beans: every one flies by a formula of its number, bounces once and stays. `ride` = what the belt has carried since.
func beans(c: CanvasItem, from: Vector2, age: float, way: float, seed_n: int, ride: float) -> void:
	var fade := 1.0 - clampf((age - 330.0) / 60.0, 0.0, 1.0)
	if fade <= 0.0:
		return
	var ink := PackedVector2Array()
	var low := PackedVector2Array()
	var lit := PackedVector2Array()
	for i in 84:
		var a := dice(seed_n + i)
		var b := dice(seed_n + i + 200)
		var d := dice(seed_n + i + 400)
		var born := d * 16.0
		var t := age - born
		if t < 0.0:
			continue
		var vx := (a - 0.5) * 7.0 + way * (1.0 + 2.6 * b)
		var vy := 3.0 + 7.5 * b
		var start := Vector2(from.x + (a - 0.5) * 34.0, from.y - 14.0 - 34.0 * d)
		var on_belt := i % 6 == 0
		var ground := FOOT - 14.0 * d if on_belt else FLOOR + 2.0 + 44.0 * b * (0.35 + 0.65 * a)
		var drop := ground - start.y
		var g := 0.42
		var land := (vy + sqrt(vy * vy + 2.0 * g * drop)) / g
		var q := Vector2.ZERO
		var turn := a * TAU
		if t < land:
			q = start + Vector2(vx * t, -vy * t + 0.5 * g * t * t)
			turn += t * (0.3 + 0.3 * b)
		else:
			var hop := (t - land) / (9.0 + 7.0 * b)
			q = Vector2(start.x + vx * land + vx * 6.0 * (1.0 - pow(1.0 - minf(hop, 1.0), 2.0)), ground - (sin(minf(hop, 1.0) * PI) * (6.0 + 8.0 * d)))
			turn += land * 0.4 + minf(hop, 1.0) * 2.0
			if on_belt:
				q.x -= ride
				if q.x < 190.0:
					continue
		var u := Vector2(cos(turn), sin(turn) * 0.7) * 2.6
		ink.append_array([q - u * 1.7, q + u * 1.7])
		low.append_array([q - u, q + u])
		lit.append_array([q - u * 0.5 + Vector2(-0.6, -1.2), q + u * 0.5 + Vector2(-0.6, -1.2)])
	if ink.size() > 0:
		c.draw_multiline(ink, Color(LINE, fade), 8.0)
		c.draw_multiline(low, Color(BEAN, fade), 5.0)
		c.draw_multiline(lit, Color(Color("b9764a"), fade), 1.6)

# ---------------------------------------------------------------- the sling

func board(c: CanvasItem, mid: Vector2, pull: float) -> void:
	form(c, quad(mid + Vector2(-84, -22), mid + Vector2(84, -22), mid + Vector2(90, 0), mid + Vector2(-90, 0)), Color("c98a55"), Color("9a5a40"))
	c.draw_line(mid + Vector2(-86, -11), mid + Vector2(86, -11), Color("7a4434"), 2.0)
	form(c, quad(mid + Vector2(-90, 0), mid + Vector2(90, 0), mid + Vector2(90, 9), mid + Vector2(-90, 9)), Color("a5643f"), Color("6d3a34"))
	for x in [-62.0, 0.0, 62.0]:
		c.draw_rect(Rect2(mid.x + x - 9, mid.y + 9, 18, 7 + pull), LINE)
		c.draw_rect(Rect2(mid.x + x - 6.5, mid.y + 10, 13, 4), Color("8a4f39"))

func ropes(c: CanvasItem, mid: Vector2, hook: Vector2, near: bool, slack: float) -> void:
	for sx in [-1.0, 1.0]:
		var foot := mid + (Vector2(sx * 88, 2) if near else Vector2(sx * 82, -20))
		var line := PackedVector2Array()
		for i in 7:
			var u := i / 6.0
			line.append(foot.lerp(hook, u) + Vector2(sx * sin(u * PI) * slack, 0))
		c.draw_polyline(line, LINE, 8.0 if near else 6.0)
		c.draw_polyline(line, Color("e2b86a") if near else Color("9a6a48"), 4.0 if near else 3.0)
		if near:
			c.draw_circle(foot, 6.5, LINE)
			c.draw_circle(foot, 3.5, STEEL)

func hook(c: CanvasItem, p: Vector2) -> void:
	c.draw_line(p + Vector2(-4, -60), p + Vector2(-4, -400), LINE, 5.0)
	c.draw_line(p + Vector2(5, -60), p + Vector2(5, -400), LINE, 5.0)
	c.draw_line(p + Vector2(-4, -60), p + Vector2(-4, -400), STEEL, 2.0)
	c.draw_line(p + Vector2(5, -60), p + Vector2(5, -400), STEEL, 2.0)
	at(c, p)
	form(c, keep("block", [Vector2(-15, -58), Vector2(0, -68), Vector2(15, -58), Vector2(17, -38), Vector2(0, -26), Vector2(-17, -38)]), YELLOW, YELLOW_LOW)
	c.draw_circle(Vector2(0, -47), 7, LINE)
	c.draw_circle(Vector2(0, -47), 4, STEEL)
	var iron := PackedVector2Array([Vector2(0, -27), Vector2(0, -15), Vector2(10, -8), Vector2(11, 3), Vector2(1, 10), Vector2(-10, 4), Vector2(-11, -4)])
	c.draw_polyline(iron, LINE, 12.0)
	c.draw_polyline(iron, STEEL.darkened(0.1), 6.5)
	plain(c)

# ---------------------------------------------------------------- ducks

const DUCK := [Vector2(-21, -19), Vector2(-14, -12), Vector2(-5, -13), Vector2(-3, -21), Vector2(3, -31), Vector2(12, -32), Vector2(18, -24), Vector2(14, -15), Vector2(18, -8), Vector2(12, -1), Vector2(-6, 0), Vector2(-18, -6)]

func duck(c: CanvasItem, foot: Vector2, face: float, turn: float, size: Vector2) -> void:
	at(c, foot, turn, Vector2(size.x * face, size.y))
	var p := keep("duck", DUCK, 1.0, 3)
	if not kept.has("duck_cols"):
		var cols := PackedColorArray()
		for q in p:
			cols.append(Color("fff07a").lerp(Color("f09a24"), clampf((q.y + 32.0) / 32.0, 0.0, 1.0)))
		kept["duck_cols"] = cols
	c.draw_polygon(p, kept["duck_cols"])
	rim(c, p, LINE, 2.6)
	c.draw_colored_polygon(quad(Vector2(16, -27), Vector2(27, -25), Vector2(26, -20), Vector2(15, -19)), Color("f0602c"))
	c.draw_polyline(PackedVector2Array([Vector2(16, -28), Vector2(27.5, -25.5), Vector2(26.5, -19.5), Vector2(15, -18.5)]), LINE, 2.0)
	c.draw_circle(Vector2(10, -25), 2.7, LINE)
	c.draw_polyline(PackedVector2Array([Vector2(-10, -10), Vector2(-3, -5), Vector2(5, -8)]), Color("b9562a"), 2.4)
	plain(c)

## The big one. k = size, squeeze = spring, blink 0 to 1, open = beak.
func big_duck(c: CanvasItem, foot: Vector2, k: float, face: float, turn: float, size: Vector2, blink: float, open: float) -> void:
	at(c, foot, turn, Vector2(size.x * face, size.y))
	var p := PackedVector2Array()
	for q in keep("duck5", DUCK, 1.0, 5):
		p.append(q * k)
	form(c, p, Color("fff48e"), Color("ee8a22"), 4.5)
	# belly shade, chest light, wing
	var wing := PackedVector2Array()
	for q in keep("wing", [Vector2(-15, -12), Vector2(-6, -14), Vector2(4, -12), Vector2(7, -7), Vector2(-2, -3), Vector2(-11, -5)], 1.0, 4):
		wing.append(q * k)
	form(c, wing, Color("ffe35a"), Color("e07a1e"), 3.5)
	for i in 2:
		c.draw_polyline(PackedVector2Array([Vector2(-9 + i * 6, -5.5) * k, Vector2(-6 + i * 5, -7.5) * k]), LINE, 3.0)
	c.draw_polyline(PackedVector2Array([Vector2(2, -28.5) * k, Vector2(5, -30.6) * k, Vector2(9, -30.9) * k]), Color(1, 1, 0.92, 0.9), 1.3 * k)
	c.draw_line(Vector2(-13, -14.5) * k, Vector2(-9, -13.6) * k, Color(1, 1, 0.92, 0.7), 0.9 * k)
	c.draw_polyline(PackedVector2Array([Vector2(-15, -3.2) * k, Vector2(-4, -1.6) * k, Vector2(9, -2.2) * k]), Color(1.0, 0.9, 0.5, 0.45), 0.7 * k)   # light thrown up by the wet floor
	var gape := open * 3.0
	form(c, quad(Vector2(15.5, -23) * k, Vector2(25, -21.5 + gape * 0.5) * k, Vector2(23, -18.6 + gape) * k, Vector2(15, -19) * k), Color("d9481f"), Color("8a2a20"), 3.0)
	form(c, PackedVector2Array([Vector2(15, -27) * k, Vector2(20, -27.4 - gape * 0.5) * k, Vector2(28, -24.5 - gape) * k, Vector2(27, -22.2 - gape * 0.7) * k, Vector2(15.5, -21.6) * k]), Color("ff8a3c"), Color("d9481f"), 3.5)
	c.draw_circle(Vector2(20, -25.6 - gape * 0.5) * k, 0.45 * k, LINE)
	var eye := Vector2(9.8, -25) * k
	c.draw_circle(eye, 3.3 * k, LINE)
	c.draw_circle(eye, 2.8 * k, CREAM)
	c.draw_circle(eye + Vector2(0.8, 0.2) * k, 1.9 * k, LINE)
	c.draw_circle(eye + Vector2(0.1, -0.7) * k, 0.7 * k, CREAM)
	if blink > 0.05:
		c.draw_rect(Rect2(eye + Vector2(-3.2, -3.2) * k, Vector2(6.4, 6.4 * blink) * k), Color("ffd84e"))
		c.draw_line(eye + Vector2(-3.2, -3.2 + 6.4 * blink) * k, eye + Vector2(3.2, -3.2 + 6.4 * blink) * k, LINE, 3.0)
	plain(c)

# ---------------------------------------------------------------- the forklift: looks to the left, x = front axle

func forklift(c: CanvasItem, x: float, y: float, lift: float, pitch: float, clock: float, wave: float) -> void:
	c.draw_colored_polygon(quad(Vector2(x - 330, y + 10), Vector2(x + 6, y - 14), Vector2(x + 6, y + 6), Vector2(x - 330, y + 34)), Color(1.0, 0.86, 0.45, 0.13))   # head lights on the wet floor
	shadow(c, Vector2(x + 72, y + 2), 210)
	var roll := x / 23.0
	var tilt := pitch * 0.5
	at(c, Vector2(x, y), tilt)
	# far posts and the driver
	bar(c, Vector2(52, -64), Vector2(60, -164), 6, YELLOW_LOW.darkened(0.2), 2.5)
	bar(c, Vector2(116, -164), Vector2(132, -84), 6, YELLOW_LOW.darkened(0.2), 2.5)
	form(c, keep("seat", [Vector2(92, -56), Vector2(90, -70), Vector2(104, -74), Vector2(108, -108), Vector2(118, -108), Vector2(118, -56)]), Color("5a4a68"), Color("2b2233"))
	var nod := Vector2(-pitch * 60.0, sin(clock * 0.5) * 0.8)
	var skin := Color("a8653f")
	form(c, keep("trousers", [Vector2(70, -52), Vector2(66, -68), Vector2(88, -76), Vector2(106, -70), Vector2(106, -56), Vector2(84, -54)]), Color("4a6a9a"), Color("26375c"))
	var trunk := PackedVector2Array()
	for q in keep("trunk", [Vector2(84, -66), Vector2(80, -92), Vector2(86, -112), Vector2(100, -112), Vector2(108, -92), Vector2(106, -66)]):
		trunk.append(q + nod * ((-q.y - 60.0) / 50.0))
	form(c, trunk, Color("ff8a3c"), Color("b9432c"))
	c.draw_line(trunk[4] + Vector2(1, 0), trunk[17] + Vector2(-1, 0), Color("ffe36b"), 5.0)
	var head := Vector2(90, -128) + nod * 1.5
	c.draw_line(Vector2(93, -112) + nod, head + Vector2(2, 8), LINE, 15.0)
	c.draw_line(Vector2(93, -112) + nod, head + Vector2(2, 8), skin.darkened(0.2), 9.0)
	var face := PackedVector2Array()
	for q in keep("face", [Vector2(-13, -8), Vector2(-14, 0), Vector2(-18, 4), Vector2(-13, 7), Vector2(-11, 14), Vector2(0, 15), Vector2(11, 8), Vector2(12, -8)], 1.0, 3):
		face.append(head + q)
	form(c, face, skin.lightened(0.18), skin.darkened(0.25), 2.8)
	c.draw_circle(head + Vector2(-8, -1), 1.9, LINE)
	c.draw_line(head + Vector2(-12, -5), head + Vector2(-5, -5.5), LINE, 2.5)
	c.draw_polyline(PackedVector2Array([head + Vector2(-12, 9), head + Vector2(-8, 10.5), head + Vector2(-3, 8)]), LINE, 2.0)
	c.draw_line(head + Vector2(-14, 6), head + Vector2(-5, 5), Color("2b1a20"), 3.5)
	var hat := PackedVector2Array()
	for q in keep("hat", [Vector2(-20, -6), Vector2(-14, -9), Vector2(-11, -20), Vector2(1, -25), Vector2(12, -19), Vector2(15, -6), Vector2(0, -5)], 1.0, 3):
		hat.append(head + q)
	form(c, hat, CREAM, Color("c9a58c"), 2.8)
	c.draw_line(head + Vector2(-3, -23), head + Vector2(-5, -8), Color("e0c8ac"), 3.0)
	# arm on the wheel, or waving
	var hand := Vector2(56, -92).lerp(Vector2(58 + sin(clock * 0.35) * 9.0, -150), wave)
	var elbow := Vector2(74, -86).lerp(Vector2(70, -118), wave) + nod * 0.4
	bar(c, Vector2(46, -64), Vector2(56, -90), 5, STEEL.darkened(0.3), 2.0)
	c.draw_line(Vector2(49, -100), Vector2(63, -82), LINE, 7.0)
	Ink.ribbon(c, PackedVector2Array([Vector2(90, -104) + nod, elbow, hand]), 7.0, 5.5, skin, 2.6)
	c.draw_circle(hand, 8.5, LINE)
	c.draw_circle(hand, 6, CREAM.darkened(0.1))
	# body
	form(c, keep("body", [Vector2(-2, -24), Vector2(-2, -62), Vector2(14, -70), Vector2(36, -66), Vector2(46, -48), Vector2(82, -46), Vector2(98, -52), Vector2(108, -84), Vector2(136, -88), Vector2(158, -76), Vector2(163, -48), Vector2(158, -22), Vector2(130, -14), Vector2(40, -14)]), Color("ffd05a"), Color("b9512a"), 3.8)
	form(c, keep("vent", [Vector2(116, -74), Vector2(146, -76), Vector2(150, -58), Vector2(118, -56)]), Color("5a4a68"), Color("2b2233"), 2.5)
	c.draw_line(Vector2(121, -69), Vector2(145, -70), Color("8d7790"), 2.0)
	c.draw_line(Vector2(121, -62), Vector2(146, -63), Color("8d7790"), 2.0)
	c.draw_polyline(PackedVector2Array([Vector2(50, -40), Vector2(84, -38), Vector2(102, -42)]), Color("8a3f2a"), 3.0)
	c.draw_line(Vector2(6, -62), Vector2(30, -61), Color("fff0b0"), 3.0)
	for i in 3:
		c.draw_line(Vector2(56 + i * 13, -20), Vector2(62 + i * 13, -33), LINE, 6.0)
	_wheel(c, Vector2(24, -23), 23.0, roll)
	_wheel(c, Vector2(130, -19), 19.0, x / 19.0)
	# near posts, roof, lamp
	bar(c, Vector2(24, -66), Vector2(38, -168), 7, YELLOW, 3.0)
	bar(c, Vector2(128, -168), Vector2(146, -84), 7, YELLOW, 3.0)
	form(c, keep("roof", [Vector2(28, -168), Vector2(32, -176), Vector2(84, -179), Vector2(134, -176), Vector2(138, -168), Vector2(84, -169)]), Color("ffd05a"), YELLOW_LOW, 3.0)
	c.draw_circle(Vector2(34, -122), 9.5, LINE)
	c.draw_circle(Vector2(33, -122), 6.5, CREAM)
	c.draw_circle(Vector2(30, -122), 15, Color(1.0, 0.92, 0.6, 0.25))
	var blinker := 0.5 + 0.5 * sin(clock * 0.2)
	c.draw_circle(Vector2(112, -186), 20, Color(1.0, 0.55, 0.15, 0.28 * blinker))
	c.draw_rect(Rect2(103, -193, 18, 15), LINE)
	c.draw_rect(Rect2(105.5, -190.5, 13, 11), Color("c2501f").lerp(Color("ffc24a"), blinker))
	# mast
	at(c, Vector2(x, y), tilt * 0.6)
	for mx in [-18.0, -7.0]:
		bar(c, Vector2(mx, -8), Vector2(mx, -206), 6, STEEL.darkened(0.35), 2.8)
	for my in [-60.0, -130.0, -204.0]:
		bar(c, Vector2(-19, my), Vector2(-5, my), 5, STEEL.darkened(0.2), 2.5)
	var links := PackedVector2Array()
	for i in 12:
		var ly := -30.0 - fposmod(i * 15.0 + lift * 2.0, 172.0)
		links.append_array([Vector2(-12.5, ly), Vector2(-12.5, ly - 7)])
	c.draw_multiline(links, GOLD.darkened(0.25), 3.0)
	bar(c, Vector2(-26, -lift - 6), Vector2(-26, -lift - 58), 7, Color("4b3d5e"), 3.0)
	bar(c, Vector2(-26, -lift - 5), Vector2(-136, -lift - 4), 5, STEEL.darkened(0.15), 2.8)
	plain(c)

func _wheel(c: CanvasItem, p: Vector2, r: float, turn: float) -> void:
	c.draw_circle(p, r + 3.0, LINE)
	c.draw_circle(p, r, Color("3b3249"))
	var tread := PackedVector2Array()
	for i in 10:
		var a := turn + i * TAU / 10.0
		var u := Vector2(cos(a), sin(a))
		tread.append_array([p + u * (r - 5.0), p + u * r])
	c.draw_multiline(tread, Color("75627f"), 3.0)
	c.draw_circle(p, r * 0.56, LINE)
	c.draw_circle(p, r * 0.46, CREAM.darkened(0.12))
	var bolts := PackedVector2Array()
	for i in 5:
		var a := turn + i * TAU / 5.0
		var q := p + Vector2(cos(a), sin(a)) * r * 0.29
		bolts.append_array([q + Vector2(-1.5, 0), q + Vector2(1.5, 0)])
	c.draw_multiline(bolts, LINE, 3.0)

func pallet(c: CanvasItem, foot: Vector2, wide: float) -> void:
	var w := wide * 0.5
	c.draw_rect(Rect2(foot.x - w - 2, foot.y - 13, wide + 4, 15), LINE)
	c.draw_rect(Rect2(foot.x - w, foot.y - 11, wide, 5), Color("d99a5c"))
	c.draw_rect(Rect2(foot.x - w, foot.y - 3, wide, 3), Color("9a5a40"))
	for x in [-w, -9.0, w - 18.0]:
		c.draw_rect(Rect2(foot.x + x, foot.y - 6, 18, 4), Color("b9784a"))

# ---------------------------------------------------------------- signs for whoever has never played

func sign_hit(c: CanvasItem, p: Vector2, clock: float, fade: float) -> void:
	var beat := fposmod(clock, 40.0)
	var go := Ink.ease_by(clampf(beat / 9.0, 0.0, 1.0), "in") * (1.0 - Ink.ease_by(clampf((beat - 16.0) / 20.0, 0.0, 1.0), "io"))
	at(c, p + Vector2(-26.0 + 22.0 * go, 0))
	var fist := keep("fist", [Vector2(-13, -11), Vector2(4, -14), Vector2(15, -9), Vector2(17, 2), Vector2(13, 12), Vector2(-2, 14), Vector2(-13, 9)], 1.15, 3)
	var cuff := quad(Vector2(-31, -10), Vector2(-13, -10), Vector2(-13, 10), Vector2(-31, 10))
	c.draw_colored_polygon(cuff, Color(Color("21b8a6"), fade))
	rim(c, cuff, Color(LINE, fade), 3.0)
	c.draw_colored_polygon(fist, Color(GOLD, fade))
	rim(c, fist, Color(LINE, fade), 3.5)
	for i in 3:
		c.draw_line(Vector2(6, -6.5 + i * 6.5), Vector2(17, -6.5 + i * 6.5), Color(LINE, fade), 2.5)
	plain(c)
	if go > 0.7:
		for i in 5:
			var a := -1.1 + i * 0.55
			var u := Vector2(cos(a), sin(a))
			c.draw_line(p + Vector2(19, 0) + u * 8.0, p + Vector2(19, 0) + u * 19.0, Color(LINE, fade), 7.0)
			c.draw_line(p + Vector2(19, 0) + u * 9.0, p + Vector2(19, 0) + u * 18.0, Color(CREAM, fade), 3.5)

func sign_pass(c: CanvasItem, p: Vector2, clock: float, fade: float) -> void:
	for i in 3:   # three arrows that run with the belt
		var u := fposmod(clock / 36.0 + i / 3.0, 1.0)
		var a := sin(u * PI) * fade
		var q := p + Vector2(34.0 - 68.0 * u, 0)
		var v := PackedVector2Array([q + Vector2(9, -13), q + Vector2(-5, 0), q + Vector2(9, 13)])
		c.draw_polyline(v, Color(LINE, a), 13.0)
		c.draw_polyline(v, Color(Color("6ef08a"), a), 7.0)
