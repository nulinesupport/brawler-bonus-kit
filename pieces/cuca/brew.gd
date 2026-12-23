extends RefCounted
## The brew and its cauldron: a harbour buoy sawn in half, with the porthole of a ship and three anchors for feet.
## Everything lime is brew. Everything here is a formula of its arguments.
const Ink := preload("res://pieces/cuca/ink.gd")
const BREW := Color("b9f53a")
const BREW_L := Color("f3ffb0")
const BREW_D := Color("4fa436")
const DEEP := Color("1f5a3c")
const RUST := Color("cf5531")
const RUST_D := Color("7c2c33")
const RUST_L := Color("ff9a52")
const CREAM := Color("ecd9b8")
const IRON := Color("6f6a80")
const IRON_D := Color("3c3750")
const HOT := Color("ffb52e")

var a := {}

func _init() -> void:
	a.pot = Ink.bake(PackedVector2Array([Vector2(-50, -96), Vector2(0, -92), Vector2(50, -96), Vector2(60, -70), Vector2(58, -44), Vector2(40, -22), Vector2(0, -14), Vector2(-40, -22), Vector2(-58, -44), Vector2(-60, -70)]), 4, 0.84, Vector2(-0.07, -0.05))
	a.band = Ink.smooth(PackedVector2Array([Vector2(-60, -76), Vector2(0, -69), Vector2(60, -76), Vector2(61, -62), Vector2(0, -54), Vector2(-61, -62)]), 1)
	a.ring = PackedVector2Array()
	for i in 25:
		a.ring.append(Vector2(cos(TAU * i / 24.0), sin(TAU * i / 24.0)))
	a.pools = []
	for n in 4:
		var p := PackedVector2Array()
		for i in 11:
			var r := 0.86 + 0.24 * Ink.dice(n * 40 + i)
			p.append(Vector2(cos(TAU * i / 11.0), sin(TAU * i / 11.0)) * r)
		a.pools.append(Ink.smooth(p, 3))
	# a jet of brew: narrow foot, torn crown, 1 high and 1 wide
	a.jets = []
	for n in 3:
		var p := PackedVector2Array([Vector2(-0.42, 0.0), Vector2(-0.30, -0.3), Vector2(-0.30, -0.62)])
		for i in 5:
			var x := -0.34 + i * 0.17
			p.append(Vector2(x * 1.35 - 0.04, -0.80 - 0.22 * Ink.dice(n * 9 + i) - (0.12 if i == 2 else 0.0)))
			if i < 4:
				p.append(Vector2(x * 1.1 + 0.08, -0.66 - 0.08 * Ink.dice(n * 7 + i)))
		p.append_array([Vector2(0.30, -0.62), Vector2(0.30, -0.3), Vector2(0.42, 0.0), Vector2(0.0, 0.07)])
		a.jets.append(Ink.smooth(p, 2))

var white := 0.0

func _w(col: Color) -> Color:
	return col.lerp(Color(1, 1, 0.95), white) if white > 0.0 else col

# ---------------------------------------------------------------- the cauldron

## heat 0..1 = how near it is to blowing up. steps = phase of its trot (trot 0..1 = how much). full 0..1 = brew inside.
func pot(c: CanvasItem, place: Transform2D, heat: float, steps: float, trot: float, clock: int, full := 1.0, swirl := 0.0) -> void:
	var hot := clampf(heat, 0.0, 1.0)
	c.draw_set_transform_matrix(place)
	for i in 3:          # three legs, each one an anchor
		var u: float = steps * TAU + i * TAU / 3.0
		var x: float = [-36.0, 4.0, 38.0][i]
		var foot := Vector2(x + cos(u) * 11.0 * trot, -maxf(sin(u), 0.0) * 13.0 * trot)
		var bone := PackedVector2Array([Vector2(x * 0.8, -30), Vector2(x * 1.25, -20), foot + Vector2(0, -5)])
		var fluke := PackedVector2Array([foot + Vector2(-13, -9), foot + Vector2(-7, -2), foot + Vector2(0, -1), foot + Vector2(7, -2), foot + Vector2(13, -9)])
		c.draw_polyline(bone, Ink.LINE, 16)
		c.draw_polyline(fluke, Ink.LINE, 11)
		c.draw_polyline(bone, _w(IRON_D if i == 1 else IRON), 9)
		c.draw_polyline(fluke, _w(IRON), 5)
	# the chain that hangs at the side
	for i in 4:
		var q := Vector2(-61 - 3.0 * sin(i * 0.9) - swirl * 3.0 * i, -66 + i * 11)
		c.draw_circle(q, 6.5, Ink.LINE)
		c.draw_circle(q, 4.0, _w(IRON))
		c.draw_circle(q, 1.6, Ink.LINE)
	# the back of the mouth, the brew inside
	c.draw_set_transform_matrix(place * Ink.at(0.0, Vector2(50, 13), Vector2(0, -97)))
	c.draw_circle(Vector2.ZERO, 1.12, Ink.LINE)
	c.draw_circle(Vector2.ZERO, 1.04, _w(RUST_D))
	c.draw_circle(Vector2(0, 0.08), 0.92, _w(Color("2a1626")))
	if full > 0.05:
		var tone := BREW.lerp(HOT, hot * 0.55)
		c.draw_circle(Vector2(0, 0.26), 0.86, _w(BREW_D))
		c.draw_circle(Vector2(0, 0.20), 0.80, _w(tone))
		for i in 3:
			var w := swirl * 6.0 + i * TAU / 3.0
			c.draw_circle(Vector2(cos(w) * 0.42, 0.2 + sin(w) * 0.42), 0.16, _w(BREW_L))
	# the front of the buoy
	c.draw_set_transform_matrix(place)
	Ink.part(c, a.pot, _w(RUST_D), _w(RUST.lerp(Color("ff7a3a"), hot * 0.5)), 4.0)
	c.draw_colored_polygon(a.band, _w(CREAM))
	c.draw_colored_polygon(PackedVector2Array([Vector2(26, -72.5), Vector2(60, -76), Vector2(61, -62), Vector2(26, -57.5)]), _w(CREAM.darkened(0.26)))
	c.draw_line(Vector2(-52, -86), Vector2(-50, -40), _w(RUST_L), 5)
	for i in 6:          # rivets and the rust that runs from them
		var x := -45.0 + i * 18.0
		var y := -86.0 + 4.0 * (1.0 - absf(x) / 50.0)
		if i % 2 == 0:
			c.draw_line(Vector2(x, y), Vector2(x + 1, y + 13 + 9 * Ink.dice(i)), Color(RUST_D, 0.8), 4)
		c.draw_circle(Vector2(x, y), 3.6, Ink.LINE)
		c.draw_circle(Vector2(x - 0.6, y - 0.6), 2.0, _w(RUST_L))
	for i in 5:          # barnacles
		var q: Vector2 = [Vector2(-42, -32), Vector2(-33, -27), Vector2(-36, -38), Vector2(44, -33), Vector2(36, -26)][i]
		c.draw_circle(q, 5.4, Ink.LINE)
		c.draw_circle(q, 3.6, _w(CREAM))
		c.draw_circle(q, 1.5, Ink.LINE)
	# the porthole: the brew behind the glass climbs as she stirs
	var eye := Vector2(3, -50)
	c.draw_circle(eye, 24.5, Ink.LINE)
	c.draw_circle(eye, 21.5, _w(Color("c98a34")))
	c.draw_circle(eye + Vector2(-1, -1.5), 19.5, _w(Color("ffd36a")))
	c.draw_circle(eye, 16.5, Ink.LINE)
	c.draw_circle(eye, 14.5, _w(Color("20404a")))
	if full > 0.05:
		var level := lerpf(6.0, -11.0, hot) + (1.0 - full) * 10.0
		var fill := PackedVector2Array()
		for i in 9:
			var x := -13.6 + i * 3.4
			var arc := sqrt(maxf(14.5 * 14.5 - x * x, 0.0))
			fill.append(eye + Vector2(x, clampf(level + sin(clock * 0.2 + i * 0.9) * (1.2 + 1.8 * hot), -arc + 0.3, arc - 0.3)))
		for i in range(8, -1, -1):
			var x := -13.6 + i * 3.4
			fill.append(eye + Vector2(x, sqrt(maxf(14.5 * 14.5 - x * x, 0.0)) + 0.4))
		c.draw_colored_polygon(fill, _w(BREW.lerp(HOT, hot * 0.7)))
		for i in 3:
			var u := fposmod(clock * (0.012 + 0.02 * hot) + i * 0.37, 1.0)
			var y := lerpf(12.0, level, u)
			c.draw_circle(eye + Vector2(-7 + i * 6.5, y), 1.6 + 1.6 * u, _w(BREW_L))
	c.draw_arc(eye, 11.5, PI * 1.05, PI * 1.5, 8, Color(1, 1, 1, 0.75), 3.0)
	for i in 4:
		c.draw_circle(eye + Vector2(19, 0).rotated(i * PI * 0.5 + PI * 0.25), 2.2, Ink.LINE)
	c.draw_set_transform(Vector2.ZERO)

## Bubbles that swell over the mouth and burst: n of them, big when it is hot.
func boil(c: CanvasItem, place: Transform2D, heat: float, clock: int) -> void:
	c.draw_set_transform_matrix(place)
	var tone := BREW.lerp(HOT, clampf(heat, 0.0, 1.0) * 0.55)
	for i in 5:
		var u := fposmod(clock * (0.014 + 0.012 * heat) + Ink.dice(i + 5), 1.0)
		var r := (3.0 + 9.0 * heat + 3.0 * Ink.dice(i)) * sqrt(u)
		var q := Vector2(-32 + i * 16, -96 + 3.0 * sin(i * 2.0) - r * 0.45)
		if u > 0.9:
			c.draw_arc(q, r + 2.0, PI, TAU, 8, BREW_L, 2.5)
			continue
		c.draw_circle(q, r + 2.5, Ink.LINE)
		c.draw_circle(q, r, tone)
		c.draw_circle(q + Vector2(-0.3, -0.35) * r, r * 0.3, BREW_L)
	c.draw_set_transform(Vector2.ZERO)

## Steam rises from where the mouth was some moments ago: trail = the last places, newest first, one each 6 ticks.
func steam(c: CanvasItem, trail: Array, clock: int, heat: float, thick := 1.0) -> void:
	var many := 7 if heat < 0.4 else 10
	for i in many:
		var u := fposmod(clock * 0.011 + float(i) / many, 1.0)
		var k := u * (trail.size() - 1.001)
		var from: Vector2 = Vector2(trail[int(k)]).lerp(trail[int(k) + 1], k - int(k))
		var curl := sin(u * 7.0 + i * 1.9) * (4.0 + 20.0 * u)
		var q := from + Vector2(curl + 14.0 * u, -8.0 - (88.0 + 60.0 * heat) * u)
		var r := (6.0 + 17.0 * u) * thick * (0.8 + 0.5 * heat)
		var alpha := (1.0 - u) * minf(u * 6.0, 1.0) * (0.34 + 0.22 * heat)
		c.draw_circle(q, r, Color(0.90, 1.0, 0.80, alpha * 0.55))
		c.draw_circle(q + Vector2(-0.2, -0.25) * r, r * 0.62, Color(1.0, 1.0, 0.92, alpha * 0.7))

# ---------------------------------------------------------------- brew on the floor

## A puddle. grow 0..1 (may pass 1), left = ticks until it dries, wake 0..1 = it is about to burst.
func pool(c: CanvasItem, at: Vector2, r: float, grow: float, left: float, wake: float, n: int, clock: int) -> void:
	var dry := clampf(left / 70.0, 0.0, 1.0)
	var k := r * grow * (0.35 + 0.65 * dry)
	if k < 3.0:
		return
	var shape: PackedVector2Array = a.pools[n % 4]
	var beat := 1.0 + 0.02 * sin(clock * 0.08 + n) + wake * 0.06 * sin(clock * 0.9)
	var flat := 0.40
	c.draw_set_transform(at + Vector2(0, 3), 0.0, Vector2(k * beat + 3.0, k * flat / beat + 3.0))
	c.draw_colored_polygon(shape, Color(Ink.LINE, 0.85 * dry))
	c.draw_set_transform(at, 0.0, Vector2(k * beat, k * flat / beat))
	c.draw_colored_polygon(shape, Color(BREW_D, 0.35 + 0.6 * dry))
	c.draw_set_transform(at + Vector2(-1, -1.5 - 5.0 * wake), 0.0, Vector2(k * beat * 0.9, k * flat / beat * 0.82))
	c.draw_colored_polygon(shape, Color(BREW.darkened(0.12 * (1.0 - wake)).lerp(HOT, wake * 0.5), 0.3 + 0.7 * dry))
	c.draw_set_transform(at + Vector2(-k * 0.2, -k * 0.10 - 5.0 * wake), -0.05, Vector2(k * 0.45, k * 0.13))
	c.draw_arc(Vector2.ZERO, 1.0, PI * 0.95, PI * 1.7, 10, Color(BREW_L, 0.9 * dry), 0.13)
	c.draw_set_transform(Vector2.ZERO)
	for i in 4:
		var u := fposmod(clock * (0.010 + 0.03 * wake) + Ink.dice(n * 5 + i), 1.0)
		var b := (2.5 + 3.5 * Ink.dice(n + i * 3) + 9.0 * wake) * sqrt(u) * dry
		var q := at + Vector2((Ink.dice(n * 3 + i) - 0.5) * k * 1.2, (Ink.dice(n * 7 + i) - 0.5) * k * 0.45)
		if u > 0.88:
			c.draw_arc(q, b + 2.0, PI, TAU, 7, Color(BREW_L, dry), 2.0)
		elif b > 1.0:
			c.draw_circle(q - Vector2(0, b * 0.4), b + 1.8, Color(Ink.LINE, dry))
			c.draw_circle(q - Vector2(0, b * 0.4), b, Color(BREW.lerp(HOT, wake * 0.5), dry))
			c.draw_circle(q - Vector2(b * 0.3, b * 0.75), b * 0.3, Color(BREW_L, dry))

## A jet that leaps out of the floor, stands and falls. age from 0, life 26. low = a boiling floor instead of a jet.
func jet(c: CanvasItem, at: Vector2, age: float, wide: float, high: float, n: int) -> void:
	if age < 0.0 or age >= 28.0:
		return
	var up := 1.0 - pow(1.0 - Ink.span(age, 0, 6), 3.0)
	var down := Ink.span(age, 12, 28)
	var tall := high * up * (1.0 - down * down)
	var fat := wide * (0.75 + 0.25 * up) * (1.0 - 0.45 * down) * (1.0 + 0.05 * sin(age * 1.3 + n))
	if tall > 4.0:
		var shape: PackedVector2Array = a.jets[n % 3]
		var flip := 1.0 if n % 2 == 0 else -1.0
		c.draw_set_transform(at + Vector2(0, 3), 0.0, Vector2((fat + 9.0) * flip, tall + 7.0))
		c.draw_colored_polygon(shape, Color(Ink.LINE, 0.95))
		c.draw_set_transform(at, 0.0, Vector2(fat * flip, tall))
		c.draw_colored_polygon(shape, BREW_D)
		c.draw_set_transform(at + Vector2(-fat * 0.03, 0), 0.0, Vector2(fat * 0.78 * flip, tall * 0.94))
		c.draw_colored_polygon(shape, BREW)
		c.draw_set_transform(at + Vector2(-fat * 0.07, 0), 0.0, Vector2(fat * 0.34 * flip, tall * 0.8))
		c.draw_colored_polygon(shape, BREW_L)
		c.draw_set_transform(Vector2.ZERO)
	Ink.splash(c, at, age - 1.0, 5.0 + high * 0.012, BREW, n * 13, 6)

## A drop or a flask in the air: head and tail of brew along its way.
func drop(c: CanvasItem, at: Vector2, way: Vector2, r: float) -> void:
	var back := at - way.limit_length(5.0) * r * 0.75
	Ink.tube(c, PackedVector2Array([back, back.lerp(at, 0.5), at]), PackedFloat32Array([r * 0.2, r * 0.6, r]), BREW, BREW_D, 3.0)
	c.draw_circle(at + Vector2(-0.3, -0.35) * r, r * 0.3, BREW_L)

# ---------------------------------------------------------------- the floor boils over, one dry way through it

## lane = the y of the middle of the dry way in each column. reach = how far the brew has run from x0, in px.
func flood(c: CanvasItem, lane: Array, x0: float, reach: float, left: float, wake: float, clock: int) -> void:
	if reach < 8.0 or left <= 0.0:
		return
	var from := maxf(x0 - reach, -6.0)
	var to := minf(x0 + reach, 966.0)
	if to - from < 12.0:
		return
	var many := 26
	var tops := PackedVector2Array()      # upper edge of the dry way
	var lows := PackedVector2Array()      # its lower edge
	var sink := clampf(left / 40.0, 0.0, 1.0)
	for i in many + 1:
		var x := lerpf(from, to, float(i) / many)
		var y := way(lane, x)
		var half := 24.0 + 3.0 * sin(x * 0.045 + clock * 0.05) + (1.0 - sink) * 30.0
		var near := clampf(minf(x - from, to - x) / 46.0, 0.0, 1.0)     # the running edge is round
		half = lerpf(70.0, half, sqrt(near)) if (from > 0.0 or to < 960.0) else half
		tops.append(Vector2(x, maxf(y - half, 346.0)))
		lows.append(Vector2(x, minf(y + half, 497.0)))
	_bank(c, tops, 340.0, sink, wake, true)
	_bank(c, lows, 503.0, sink, wake, false)
	for i in 18:
		var u := fposmod(clock * (0.012 + 0.022 * wake) + Ink.dice(i + 60), 1.0)
		var x := 20.0 + 920.0 * Ink.dice(i * 3 + 7)
		if absf(x - x0) > reach - 30.0:
			continue
		var y := 352.0 + 138.0 * Ink.dice(i * 5 + 2)
		if absf(y - way(lane, x)) < 32.0:
			continue
		var b := (4.0 + 5.0 * Ink.dice(i) + 9.0 * wake) * sqrt(u) * sink
		if u > 0.9:
			c.draw_arc(Vector2(x, y), b + 3.0, PI, TAU, 8, BREW_L, 2.5)
		elif b > 1.0:
			c.draw_circle(Vector2(x, y - b * 0.4), b + 2.2, Color(Ink.LINE, 0.9))
			c.draw_circle(Vector2(x, y - b * 0.4), b, BREW.lerp(HOT, wake * 0.55))
			c.draw_circle(Vector2(x - b * 0.3, y - b * 0.8), b * 0.3, BREW_L)

func _bank(c: CanvasItem, edge: PackedVector2Array, far: float, sink: float, wake: float, upper: bool) -> void:
	var way := 1.0 if upper else -1.0
	var mass := PackedColorArray([Color(BREW.darkened(0.16).lerp(HOT, wake * 0.5), 0.93 * sink)])
	var rim := PackedColorArray([Color(BREW_D, 0.95 * sink)])
	for i in edge.size() - 1:
		var p := edge[i]
		var q := edge[i + 1]
		if (p.y - far) * way < 2.0 and (q.y - far) * way < 2.0:
			continue
		var p2 := Vector2(p.x, p.y - minf(9.0, absf(p.y - far)) * way)
		var q2 := Vector2(q.x, q.y - minf(9.0, absf(q.y - far)) * way)
		c.draw_primitive(PackedVector2Array([p, q, q2, p2]), rim, PackedVector2Array())
		c.draw_primitive(PackedVector2Array([p2, q2, Vector2(q.x, far), Vector2(p.x, far)]), mass, PackedVector2Array())
	c.draw_polyline(edge, Color(Ink.LINE, 0.95 * sink), 4.0, true)
	var shine := PackedVector2Array()
	for q in edge:
		shine.append(q - Vector2(0, 14.0 * way))
	for i in range(0, shine.size() - 3, 5):
		c.draw_polyline(shine.slice(i, i + 3), Color(BREW_L, 0.8 * sink), 3.0, true)

## The middle of the dry way at x: steps between the columns made soft.
static func way(lane: Array, x: float) -> float:
	var n := lane.size()
	var u := clampf(x / 960.0, 0.0, 0.9999) * n - 0.5
	var i := clampi(int(floorf(u)), 0, n - 1)
	var k := clampi(i + 1, 0, n - 1)
	if u < 0.0:
		return lane[0]
	var v := clampf((u - i - 0.30) / 0.40, 0.0, 1.0)
	return lerpf(lane[i], lane[k], v * v * (3.0 - 2.0 * v))
