extends "res://kit/piece.gd"
## MIST AND PINE NUTS. A cold morning by the lake, in rounds of nine seconds and more that never repeat.
##
## The mist lies in sheets, each at its own depth and with its own speed: the lawn slow, the street faster, the near edge fastest.
## A sheet is a row of round lobes. What falls pushes the lobes aside: the road shows, the edge swells, then the sides meet again.
##
##  0 s   calm. The mist slides, the two fighters breathe. A pine nut drops from the araucaria at the left.
##        HIT: still for 2 ticks, white, the mist jumps open around it; it bounces three times, rocks and lies.
##  2 s   a second one, near the camera. The bough of the next araucaria comes in at the right.
##  5 s   THE GUST: first the bough shivers, then the mist runs, stretches, and swings back. It shakes three nuts loose.
##  8 s   THE CONE: it trembles in front of the sun, drops scales, cracks loose.
##        HIT: flat on the road, white, still for 5 ticks; then it bursts: scales, twelve nuts in arcs, a wide ring opens in the mist.
## 10 s   THE JAY of the pine woods lands in the opening, hops to a nut, looks at us, takes it and flies off to plant the next tree.
## 13 s   the light version: fewer sheets, wider steps, the same events.
##
## Where: trees stand every GAP px along the street. An event belongs to the even or to the odd trees, so tick never needs the camera,
## and no event is seen twice on one screen.
const Art := preload("res://pieces/weather_curitiba/art.gd")

const GAP := 815.0          # from one araucaria to the next; tree 0 and tree 2 are in the painting
const TREE := 150.0         # the tip of tree 0
const TIPS := [Vector2(28, 106), Vector2(0, 82)]   # where the cone hangs: in the painted trees, and in the bough drawn here
const FALL := 0.34          # px per tick per tick
const FLAT := 0.30          # a circle on the floor is this flat
const BACK := 372.0         # nuts fall along the curb, behind the fighters,
const FRONT := 500.0        # or near the camera, before them
const STEPS := 10           # shades of the body of the mist
const RIM := Color("fff3ea")

## The sheets, from far to near. line: where it lies; high: at most, always under a knee (48 px over the floor it stands on);
## cell: size of a lobe; more: how full.
const BEHIND := [
	{"line": 258.0, "high": 13.0, "low": 6.0, "cell": 58.0, "speed": 0.22, "depth": 1.0, "body": 0.34, "rim": 0.30, "more": -0.05, "key": 100, "light": false},
	{"line": 304.0, "high": 20.0, "low": 8.0, "cell": 66.0, "speed": 0.34, "depth": 1.0, "body": 0.40, "rim": 0.40, "more": 0.0, "key": 200, "light": false},
	{"line": 356.0, "high": 38.0, "low": 16.0, "cell": 62.0, "speed": 0.55, "depth": 1.0, "body": 0.56, "rim": 0.62, "more": 0.08, "key": 300, "light": true},
	{"line": 402.0, "high": 40.0, "low": 18.0, "cell": 74.0, "speed": 0.85, "depth": 1.0, "body": 0.50, "rim": 0.55, "more": 0.0, "key": 400, "light": true},
	{"line": 452.0, "high": 44.0, "low": 22.0, "cell": 88.0, "speed": 1.15, "depth": 1.0, "body": 0.48, "rim": 0.50, "more": -0.05, "key": 500, "light": false}]
const BEFORE := [
	{"line": 508.0, "high": 46.0, "low": 22.0, "cell": 104.0, "speed": 1.6, "depth": 1.12, "body": 0.42, "rim": 0.50, "more": 0.0, "key": 600, "light": false},
	{"line": 552.0, "high": 66.0, "low": 20.0, "cell": 126.0, "speed": 2.2, "depth": 1.25, "body": 0.62, "rim": 0.72, "more": 0.12, "key": 700, "light": true}]

var art := Art.new()        # shapes and shades made once from constants: nothing in them changes
var none := PackedVector2Array()
var shades: Array = _shades(Color("c6d3f6"))
var fan: Array = _fan(12)
var soft: Array = _soft(Color("eaf1ff"))

func info() -> Dictionary:
	return {"kind": "weather", "title": "Mist and pine nuts", "city": "curitiba", "seconds": 20}

func start() -> void:
	# the two that the film shows; the game writes the places of the real fighters here, for their breath
	s.heroes = [Hero.make(0, 330.0, 440.0, 1), Hero.make(1, 640.0, 400.0, -1)]
	s.next_breath = [34, 96]
	s.breaths = []
	s.wind = 0.5
	s.slide = 0.0           # how far the wind has carried the mist
	s.sway = 0.0            # the bough: angle and speed
	s.sway_v = 0.0
	s.late = 0.0            # the tufts follow it
	s.gust = -999
	s.round = 0
	s.todo = []
	s.nuts = []
	s.holes = []
	s.cone = {"st": "grow", "t": 200, "row": 1, "x": 0.0, "y": BACK + 4.0, "z": 0.0, "v": 0.0, "a": 0.0}
	s.burst = {"t": -999, "row": 1, "x": 0.0, "y": BACK, "slide": 0.0}
	s.jay = {"st": "away", "t": 0, "row": 1, "x": 0.0, "y": BACK, "z": 0.0, "dir": -1.0, "x0": 0.0, "x1": 0.0, "z0": 0.0, "nut": -1}
	s.id = 0
	_plan(0)

# ---------------------------------------------------------------- what happens

## One round: a few nuts, a gust, the cone. Later rounds are longer, and none is like another.
func _plan(from: int) -> void:
	var slow := 1.0 if s.round < 2 else rand_float(1.5, 2.4)
	var row: int = s.cone.row
	var first := 0 if s.round == 0 else row
	for e in [[24, "nut", first, 0], [118, "nut", first, 1], [232, "nut", row, 0], [300, "gust", row, 0], [352, "nut", row, 1], [366, "nut", row, 0],
			[384, "nut", row, 0], [462, "cone", row, 0], [480 + rand_int(0, 12), "plan", row, 0]]:
		s.todo.append([from + int(e[0] * slow) + rand_int(0, 8), e[1], e[2], e[3]])
	s.round += 1

func _happen(what: String, row: int, lane: int) -> void:
	match what:
		"nut":
			var y := (BACK if lane == 0 else FRONT) + rand_float(-7.0, 9.0)
			var x := rand_float(-70.0, 40.0) if row == 0 else rand_float(4.0, 150.0)
			_nut(row, x, y, y - 84.0, 0.0, 0.0, 0.0)
			play("leaf")
		"gust":
			s.gust = s.t
			play("gust")
		"cone":
			if s.cone.st == "grow":
				s.cone.st = "shake"
				s.cone.t = 0
				play("creak")
		"plan":
			_plan(s.t + 40)

func _nut(row: int, x: float, y: float, z: float, vx: float, vy: float, vz: float) -> void:
	s.id += 1
	s.nuts.append({"id": s.id, "row": row, "x": x, "y": y, "z": z, "vx": vx, "vy": vy, "vz": vz, "a": rand_float(0.0, TAU), "va": rand_float(-0.22, 0.22),
		"hits": 0, "hold": 0, "since": 99, "rest": 0, "small": vz > 0.0})
	if s.nuts.size() > 26:
		s.nuts.pop_front()

func _hole(row: int, x: float, y: float, r: float, life: int) -> void:
	s.holes.append({"row": row, "x": x, "y": y, "r": r, "life": life, "t": 0, "slide": s.slide})
	if s.holes.size() > 12:
		s.holes.pop_front()

func tick(_inputs: Array) -> void:
	var due: Array = s.todo.filter(func(e): return e[0] <= s.t)
	s.todo = s.todo.filter(func(e): return e[0] > s.t)
	for e in due:
		_happen(e[1], e[2], e[3])
	_step_wind()
	for h in s.holes:
		h.t += 1
	s.holes = s.holes.filter(func(h): return h.t < h.life)
	for n in s.nuts:
		_step_nut(n)
	s.nuts = s.nuts.filter(func(n): return n.rest < 460)
	_step_cone()
	_step_jay()
	_step_breath()

func _step_wind() -> void:
	var g: float = s.t - s.gust
	var want := 0.55 + 0.16 * sin(s.t * 0.0093) + 0.11 * sin(s.t * 0.0231 + 1.0)
	want += 5.2 * Kit.swell(Kit.span(g, 26, 96)) - 0.75 * Kit.swell(Kit.span(g, 100, 170))
	s.wind += (want - s.wind) * 0.09
	s.slide += s.wind
	var bend: float = -0.012 * (s.wind - 0.5) + (0.012 * sin(g * 1.25) if g < 30.0 else 0.0)
	s.sway_v += (bend - s.sway) * 0.035 - s.sway_v * 0.07
	s.sway += s.sway_v
	s.late += (s.sway - s.late) * 0.16

func _step_nut(n: Dictionary) -> void:
	n.since += 1
	if n.hold > 0:
		n.hold -= 1
		return
	if n.rest > 0:
		n.rest += 1
		# it rocks on its belly until it lies flat
		var flat: float = roundf(n.a / PI) * PI
		n.va = (n.va + (flat - n.a) * 0.05) * 0.93
		n.a += n.va
		n.x += n.vx
		n.vx *= 0.9
		return
	n.vz = maxf(n.vz - FALL, -13.0)
	n.x += n.vx
	n.y += n.vy
	n.z += n.vz
	n.a += n.va
	if n.z > 0.0:
		return
	n.z = 0.0
	n.hits += 1
	n.since = 0
	var force := minf(-float(n.vz), 13.0)
	n.vz = force * rand_float(0.36, 0.47)
	n.vx = n.vx * 0.6 + rand_float(-1.1, 1.1) * force / 9.0
	n.vy *= 0.5
	n.va = rand_float(0.14, 0.34) * (1.0 if n.vx > 0.0 else -1.0)
	if n.hits == 1:
		n.hold = 2 if n.small else 3
		_hole(n.row, n.x, n.y, 50.0 if n.small else 86.0, 120 if n.small else 170)
	if n.hits <= 3:
		play("tock%d" % n.hits)
	if n.vz < 1.1:
		n.vz = 0.0
		n.vy = 0.0
		n.rest = 1

func _step_cone() -> void:
	var k: Dictionary = s.cone
	k.t += 1
	match k.st:
		"shake":
			k.a = 0.16 * sin(k.t * 0.9) * Kit.span(k.t, 0, 50)
			if k.t == 34:
				play("creak")
			if k.t >= 58:
				k.st = "fall"
				k.t = 0
				k.x = TIPS[k.row].x
				k.z = k.y - TIPS[k.row].y
				k.v = 0.0
				play("crack")
		"fall":
			k.v = minf(k.v + FALL * 1.05, 14.0)
			k.z -= k.v
			k.a += 0.035
			if k.z <= 0.0:
				k.z = 0.0
				k.st = "hit"
				k.t = 0
				play("thump")
				_hole(k.row, k.x, k.y, 215.0, 270)
		"hit":
			if k.t >= 5:
				_open_cone()
		"grow":
			pass

func _open_cone() -> void:
	var k: Dictionary = s.cone
	s.burst = {"t": s.t, "row": k.row, "x": k.x, "y": k.y, "slide": s.slide}
	play("burst")
	for i in 12:
		var way := (i + 0.5) / 6.0 - 1.0
		_nut(k.row, k.x + way * 8.0, k.y, 10.0, way * 3.1 + rand_float(-0.4, 0.4), rand_float(-0.12, 0.2) if i % 4 != 1 else 1.9, rand_float(5.2, 8.6) - absf(way) * 1.6)
	s.jay = {"st": "wait", "t": 0, "row": k.row, "x": k.x, "y": k.y, "z": 0.0, "dir": -1.0, "x0": 0.0, "x1": 0.0, "z0": 0.0, "nut": -1}
	k.st = "grow"
	k.t = 0
	k.a = 0.0
	k.row = 0 if s.round == 1 else rand_int(0, 1)

func _find(id: int) -> int:
	for i in s.nuts.size():
		if s.nuts[i].id == id:
			return i
	return -1

func _step_jay() -> void:
	var j: Dictionary = s.jay
	j.t += 1
	match j.st:
		"wait":
			if j.t >= 62:
				var best := 9999.0
				for n in s.nuts:
					var far: float = absf(n.x - j.x - 30.0)
					if n.row == j.row and n.rest > 0 and n.y < 390.0 and far < best:
						best = far
						j.nut = n.id
						j.x1 = n.x + 66.0
						j.y = n.y + 1.0
				j.x0 = j.x1 + 330.0
				j.z0 = 250.0
				j.x = j.x0
				j.z = j.z0
				_jay(j, "in" if best < 9999.0 else "away")
				if best < 9999.0:
					play("jay")
		"in":
			var u: float = j.t / 54.0
			j.x = lerpf(j.x0, j.x1, 1.0 - (1.0 - u) * (1.0 - u))
			j.z = j.z0 * (1.0 - u) * (1.0 - u) * (1.0 + 0.8 * u) + 7.0 * Kit.swell(u)
			if j.t % 11 == 4:
				play("flap")
			if u >= 1.0:
				j.z = 0.0
				_hole(j.row, j.x, j.y, 70.0, 130)
				_jay(j, "land")
		"land":
			if j.t >= 18:
				_jay(j, "hop")
		"hop":
			var u: float = (j.t % 15) / 15.0
			j.z = 13.0 * 4.0 * u * (1.0 - u)
			j.x -= 18.0 / 15.0
			if j.t >= 30:
				j.z = 0.0
				_jay(j, "look")
		"look":
			if j.t >= 34:
				_jay(j, "peck")
		"peck":
			if j.t == 11:
				var i := _find(j.nut)
				if i >= 0:
					s.nuts.remove_at(i)
				play("tock3")
			if j.t >= 26:
				_jay(j, "proud")
		"proud":
			if j.t == 8:
				play("jay")
			if j.t >= 24:
				_hole(j.row, j.x, j.y, 84.0, 150)
				_jay(j, "out")
		"out":
			var u: float = j.t / 80.0
			j.x -= 1.2 + 5.6 * Kit.ease_out(u)
			j.z += 1.0 + 6.0 * Kit.swell(u * 0.75)
			if j.t % 9 == 1 and j.t < 60:
				play("flap")
			if j.t >= 110:
				_jay(j, "away")

func _jay(j: Dictionary, state: String) -> void:
	j.st = state
	j.t = 0

func _step_breath() -> void:
	for i in s.heroes.size():
		var h: Dictionary = s.heroes[i]
		if i < 2 and s.t >= s.next_breath[i]:
			s.next_breath[i] = s.t + rand_int(118, 168)
			s.breaths.append({"x": h.x + h.dir * 27.0, "y": h.y - h.z - 157.0, "dir": h.dir, "t": 0, "slide": s.slide, "n": rand_int(0, 999)})
	for b in s.breaths:
		b.t += 1
	s.breaths = s.breaths.filter(func(b): return b.t < 84)

# ---------------------------------------------------------------- brushes for mist

func _shades(col: Color) -> Array:
	var out := []
	for a in STEPS + 1:
		for b in STEPS + 1:
			out.append(PackedColorArray([Color(col, float(a) / STEPS), Color(col, float(b) / STEPS), Color(col, 0.0), Color(col, 0.0)]))
	return out

## A round soft puff: quads that share the centre, solid there and clear at the edge.
func _fan(n: int) -> Array:
	var out := []
	for q in n / 2:
		var p := PackedVector2Array([Vector2.ZERO])
		for k in 3:
			var a := TAU * (q * 2 + k) / n
			p.append(Vector2(cos(a), sin(a)))
		out.append(p)
	return out

func _soft(col: Color) -> Array:
	var out := []
	for i in 21:
		var e := Color(col, 0.0)
		out.append(PackedColorArray([Color(col, i / 20.0), e, e, e]))
	return out

func _puff(c: CanvasItem, at: Vector2, size: Vector2, strength: float) -> void:
	var level := clampi(int(strength * 20.0 + 0.5), 0, 20)
	if level == 0:
		return
	c.draw_set_transform(at, 0.0, size)
	var col: PackedColorArray = soft[level]
	for quad: PackedVector2Array in fan:
		c.draw_primitive(quad, col, none)

# ---------------------------------------------------------------- the picture

## Screen x of the tree of this row (0 even, 1 odd) that is nearest to the middle of the screen. Its neighbours are always out of sight.
func _tree(row: int) -> float:
	var n := maxi(roundi((view_x + 480.0 - TREE - row * GAP) / (2.0 * GAP)), 0)
	return TREE + (row + 2 * n) * GAP - view_x

func _open(h: Dictionary) -> float:
	var t: float = h.t
	return h.r * Kit.overshoot(Kit.span(t, 0, 13)) * (1.0 - Kit.ease_io(Kit.span(t, h.life * 0.3, h.life)))

func _patch(x: float) -> float:
	return sin(x * 0.0061 + 1.3) + 0.6 * sin(x * 0.0137 + 4.1) + 0.35 * sin(x * 0.031 + 2.2)

## One sheet of mist: lobes in a row, their common outline, a body that fades to the floor and a lit rim.
func _sheet(c: CanvasItem, m: Dictionary, gaps: Array) -> void:
	var wide := 16.0 if light else 8.0
	var line: float = m.line
	var speed: float = m.speed
	var cell: float = m.cell
	var high: float = m.high
	var key: int = m.key
	var gone: float = s.slide * speed + view_x * float(m.depth)
	var left := -fposmod(gone, wide) - wide
	var count := int(Kit.W / wide) + 4
	var tops := PackedFloat32Array()
	tops.resize(count)
	var rush: float = clampf((s.wind - 0.6) * 0.2, 0.0, 0.8)
	var clock: float = s.t
	var near: Array = gaps.filter(func(g): return absf(line - high * 0.35 - g.y) / FLAT < g.z * 1.5)
	var from := floori((gone - 170.0) / cell)
	for j in range(from, from + int((Kit.W + 340.0) / cell) + 1):
		var n := key * 1000 + j * 3
		var x := (j + 0.7 * Kit.noise(n)) * cell
		var full := clampf(0.42 + 0.62 * _patch(x * 1.15 + key * 7.7 + clock * 0.24) + float(m.more), 0.0, 1.0)
		if full < 0.04:
			continue
		x += 7.0 * sin(clock * 0.013 + j * 2.1) - gone
		var ry := high * (0.42 + 0.58 * Kit.noise(n + 1)) * sqrt(full) * (0.93 + 0.07 * sin(clock * 0.021 + j)) * (1.0 - 0.28 * rush)
		var rx := cell * (0.62 + 0.55 * Kit.noise(n + 2)) * (0.5 + 0.5 * full) * (1.0 + 0.5 * rush)
		for g: Vector3 in near:
			var dy := (line - high * 0.35 - g.y) / FLAT
			var dx := x - (g.x)
			var d := maxf(sqrt(dx * dx + dy * dy), 1.0)
			var r := g.z
			if d < r * 2.4:
				x += dx / d * (sqrt(d * d + r * r) - d)
				var keep := smoothstep(0.35 * r, 1.15 * r, d)
				ry *= keep * (1.0 + 0.3 * Kit.swell(Kit.span(d, r * 0.8, r * 2.4)) * minf(r / 60.0, 1.0))
				rx *= 0.35 + 0.65 * keep
		if ry < 1.0:
			continue
		var a := maxi(ceili((x - rx - left) / wide), 0)
		var b := mini(floori((x + rx - left) / wide), count - 1)
		for i in range(a, b + 1):
			var u := (left + i * wide - x) / rx
			tops[i] = maxf(tops[i], ry * sqrt(maxf(1.0 - u * u, 0.0)))
	var solid: float = m.body
	var lit: float = m.rim
	var foot := line + float(m.low)
	var points := PackedVector2Array()
	var colours := PackedColorArray()
	var before := tops[0]
	var before_x := left
	var before_a := mini(int(solid * minf(before / (high * 0.5), 1.0) * STEPS + 0.5), STEPS)
	for i in range(1, count):
		var h := tops[i]
		var x := before_x + wide
		var level := mini(int(solid * minf(h / (high * 0.5), 1.0) * STEPS + 0.5), STEPS)
		if before_a > 0 or level > 0:
			c.draw_primitive(PackedVector2Array([Vector2(before_x, line - before), Vector2(x, line - h), Vector2(x, foot), Vector2(before_x, foot)]), shades[before_a * (STEPS + 1) + level], none)
		points.append(Vector2(x, line - h))
		colours.append(Color(RIM, lit * clampf(h / high * 1.5 - 0.25, 0.0, 1.0) * clampf(1.0 - absf(h - before) / wide * 0.8, 0.15, 1.0)))
		before = h
		before_x = x
		before_a = level
	c.draw_polyline_colors(points, colours, 2.6, true)

func _gaps(speed: float) -> Array:
	var out := []
	for h in s.holes:
		var r := _open(h)
		var x: float = _tree(h.row) + h.x - (s.slide - h.slide) * speed * 0.6
		if r > 3.0 and x > -300.0 and x < 1260.0:
			out.append(Vector3(x, h.y, r))
	return out

func _veil(c: CanvasItem) -> void:
	var rows := [[0.0, Color(0.42, 0.60, 0.86, 0.42)], [150.0, Color(0.74, 0.82, 0.96, 0.46)], [232.0, Color(0.86, 0.90, 0.98, 0.50)], [300.0, Color(0.62, 0.78, 0.92, 0.30)],
		[382.0, Color(0.55, 0.66, 0.90, 0.26)], [540.0, Color(0.30, 0.38, 0.70, 0.34)]]
	for i in rows.size() - 1:
		var a: Color = rows[i][1]
		var b: Color = rows[i + 1][1]
		var y0: float = rows[i][0]
		var y1: float = rows[i + 1][0]
		c.draw_primitive(PackedVector2Array([Vector2(0, y0), Vector2(960, y0), Vector2(960, y1), Vector2(0, y1)]), PackedColorArray([a, a, b, b]), none)

func draw(c: CanvasItem) -> void:
	_veil(c)
	for m in BEHIND.slice(0, 3):
		if m.light or not light:
			_sheet(c, m, _gaps(m.speed))
	_draw_tree(c)
	_draw_nuts(c, false)
	_draw_cone(c)
	_draw_jay(c)
	for m in BEHIND.slice(3):
		if m.light or not light:
			_sheet(c, m, _gaps(m.speed))

func draw_front(c: CanvasItem) -> void:
	_draw_breath(c)
	_draw_nuts(c, true)
	for m in BEFORE:
		if m.light or not light:
			_sheet(c, m, _gaps(m.speed))

func _draw_tree(c: CanvasItem) -> void:
	for k in 2:
		var x := _tree(k)
		var painted: bool = k == 0 and x + view_x < TREE + 3.0 * GAP
		if not painted and x > -460.0 and x < 1010.0:
			art.paint_bough(c, Vector2(x, 0), s.sway, s.late, light)

func _draw_nuts(c: CanvasItem, front: bool) -> void:
	var x0 := [_tree(0), _tree(1)]
	for n in s.nuts:
		if (n.y > 487.0) != front:
			continue
		var at := Vector2(x0[n.row] + n.x, n.y - n.z)
		if at.x < -30.0 or at.x > 990.0:
			continue
		var fade := 1.0 - Kit.span(n.rest, 400, 460)
		var size := 1.35 if front else 1.0
		if n.z > 0.0 or n.rest < 400:
			Kit.shadow(c, Vector2(at.x, n.y + 3.0), 26.0 * size, n.z)
		var since: float = n.since
		var k: float = 0.34 * exp(-0.3 * since) * cos(0.7 * since) if since < 20.0 else 0.0
		if n.vz < -5.0 and not light:   # it falls fast: a trace behind it
			c.draw_line(at + Vector2(0, 5.0 * n.vz), at, Color(1, 0.93, 0.85, 0.35), 4.0 * size)
		art.paint_nut(c, at - Vector2(0, 5.0 * size), n.a, Vector2(1.0 + k, 1.0 - k) * size, n.hold > 0, fade)

func _draw_cone(c: CanvasItem) -> void:
	var k: Dictionary = s.cone
	var x := _tree(k.row)
	var hang: Vector2 = TIPS[k.row] + Vector2(0, -420.0 * sin(s.sway) if k.row == 1 else 0.0)
	match k.st:
		"grow", "shake":
			var size := Kit.ease_io(Kit.span(k.t, 60, 260)) if k.st == "grow" else 1.0 + 0.07 * sin(k.t * 0.5) * Kit.span(k.t, 0, 40)
			if size > 0.05:
				art.paint_cone(c, Vector2(x, 0) + hang, k.a + s.late * 3.0, Vector2(size, size), false)
			if k.st == "shake":
				for i in 5:   # small scales fall first
					var t: float = k.t - 12 - i * 9
					if t > 0.0 and t < 50.0:
						_scale(c, Vector2(x, 0) + hang + Vector2((Kit.noise(i + 60) - 0.5) * 30.0, 14.0 + 0.13 * t * t), t * 0.3 + i, 0.6, 1.0 - t / 50.0)
		"fall", "hit":
			var at := Vector2(x + k.x, k.y - k.z)
			Kit.shadow(c, Vector2(at.x, k.y + 4.0), 74.0, k.z)
			if k.st == "fall" and k.v > 5.0:
				c.draw_line(at + Vector2(0, -5.0 * k.v), at, Color(1, 0.93, 0.85, 0.3), 24.0)
			var flat := Vector2(1.32, 0.66) if k.st == "hit" else Vector2(0.95, 1.06)
			art.paint_cone(c, at - Vector2(0, 19.0 * flat.y), k.a, flat, k.st == "hit" and k.t < 4)
	var age: float = s.t - s.burst.t
	if age < 100.0:
		var at := Vector2(_tree(s.burst.row) + s.burst.x, s.burst.y)
		Kit.burst(c, at - Vector2(0, 18), age, 44.0, Color("ffe9b8"), 5)
		for i in (7 if light else 16):
			var a := -PI * (0.08 + 0.84 * Kit.noise(i + 10))
			var v := Vector2(cos(a) * 4.6, sin(a) * 6.4) * (0.5 + 0.6 * Kit.noise(i + 30))
			var t := minf(age, -v.y / 0.13)
			_scale(c, at + Vector2(v.x * 12.0 * (1.0 - exp(-t / 12.0)), -14.0 * (1.0 - t / 60.0) + v.y * t + 0.13 * t * t), i + t * 0.2, 1.0, 1.0 - Kit.span(age, 70, 100))

## A scale of the cone: a small wedge.
func _scale(c: CanvasItem, at: Vector2, angle: float, size: float, fade: float) -> void:
	c.draw_set_transform(at, angle, Vector2(size, size * (0.55 + 0.45 * absf(cos(angle * 1.7)))))
	c.draw_colored_polygon(PackedVector2Array([Vector2(-7.5, 0), Vector2(3, -5.5), Vector2(7.5, 0), Vector2(3, 5.5)]), Color(Kit.INK, fade))
	c.draw_colored_polygon(PackedVector2Array([Vector2(-4.5, 0), Vector2(2, -3), Vector2(5, 0), Vector2(2, 3)]), Color(Color("c39a55"), fade))
	c.draw_set_transform(Vector2.ZERO)

func _draw_jay(c: CanvasItem) -> void:
	var j: Dictionary = s.jay
	if j.st in ["away", "wait"]:
		return
	var at := Vector2(_tree(j.row) + j.x, j.y - j.z)
	if at.x < -80.0 or at.x > 1040.0 or at.y < -60.0:
		return
	var t: float = j.t
	var air := 0.0
	var flap := 0.0
	var dip := 0.0
	var look := 0.0
	var lean := 0.0
	var size := Vector2.ONE
	var holds: bool = j.st in ["proud", "out"] or j.st == "peck" and t >= 11.0
	match j.st:
		"in":
			air = 1.0
			flap = sin(t * 0.56) * (0.45 + 0.55 * Kit.span(t, 26, 44))
			lean = lerpf(0.38, -0.62, Kit.ease_io(Kit.span(t, 22, 50)))
		"land":
			var k := 0.26 * exp(-0.16 * t) * cos(0.5 * t)
			size = Vector2(1.0 + k, 1.0 - k)
			air = 1.0 if t < 5.0 else 0.0
			flap = 0.7 - t * 0.12
			lean = -0.5 * (1.0 - Kit.ease_out(t / 14.0))
		"hop":
			lean = -0.22 * sin(int(t) % 15 / 15.0 * PI)
			size = Vector2(1.0, 1.0) + Vector2(-0.07, 0.09) * sin(int(t) % 15 / 15.0 * TAU)
		"look":
			look = 1.0 if t > 7.0 and t < 27.0 else 0.4 if t > 4.0 and t < 30.0 else 0.0
			lean = 0.06 * sin(t * 0.35)
		"peck":
			dip = Kit.ease_in(Kit.span(t, 4, 11)) * (1.0 - Kit.ease_out(Kit.span(t, 14, 26))) - 0.22 * Kit.swell(Kit.span(t, 0, 8))
		"proud":
			look = 1.0 if t > 4.0 and t < 17.0 else 0.0
			var k := Kit.ease_io(Kit.span(t, 15, 23))
			size = Vector2(1.0 + 0.14 * k, 1.0 - 0.2 * k)
		"out":
			air = 1.0
			flap = cos(t * 0.62) * (1.0 - 0.35 * Kit.span(t, 40, 80))
			lean = lerpf(-0.75, -0.2, Kit.ease_io(Kit.span(t, 8, 60)))
	Kit.shadow(c, Vector2(at.x, j.y + 2.0), 52.0, j.z)
	art.paint_jay(c, at, j.dir, size * 1.05, air, flap, dip, look, lean, holds)

func _draw_breath(c: CanvasItem) -> void:
	for b in s.breaths:
		var u: float = b.t / 84.0
		var strong := 0.62 * Kit.ease_out(Kit.span(u, 0.0, 0.12)) * (1.0 - Kit.ease_io(Kit.span(u, 0.3, 1.0)))
		var blown: float = (s.slide - b.slide) * 0.12
		for i in (2 if light else 5):
			var far := (12.0 + 30.0 * Kit.noise(b.n + i)) * Kit.ease_out(minf(u * 1.5, 1.0))
			var r := 3.0 + (8.0 + 6.0 * Kit.noise(b.n + i + 9)) * Kit.ease_out(u)
			_puff(c, Vector2(b.x + b.dir * far - blown, b.y + 3.0 - 13.0 * u * (0.4 + Kit.noise(b.n + i + 20)) + (Kit.noise(b.n + i + 5) - 0.5) * 12.0 * u), Vector2(r * 1.5, r), strong * (1.5 if light else 1.0))
	c.draw_set_transform(Vector2.ZERO)

# ---------------------------------------------------------------- sounds

## Wind: noise that swells and goes, instead of starting loud.
func _wind(seconds: float, volume: float) -> PackedFloat32Array:
	var out := Synth.hiss(seconds, 1.0, 0.93)
	var n := out.size()
	for i in n:
		var u := float(i) / n
		out[i] = out[i] / maxf((1.0 - u) * (1.0 - u), 0.02) * volume * pow(sin(u * PI), 1.6)
	return out

func make_sounds() -> Dictionary:
	var out := {}
	for i in 3:
		var hz := 620.0 + 190.0 * i
		var loud := 0.34 - 0.09 * i
		out["tock%d" % (i + 1)] = Synth.mix([Synth.tone(hz, hz * 0.8, 0.06, loud, "triangle", 0.001), Synth.tone(hz * 2.7, hz * 2.4, 0.025, loud * 0.5, "sine", 0.001), Synth.hiss(0.02, loud * 0.5, 0.2)])
	out.leaf = Synth.after(Synth.hiss(0.05, 0.07, 0.1), Synth.hiss(0.08, 0.05, 0.3), 0.05)
	out.gust = _wind(1.7, 0.34)
	var creak := Synth.tone(210, 260, 0.04, 0.16, "saw")
	for i in 4:
		creak = Synth.after(creak, Synth.tone(200 + 24 * i, 265 + 30 * i, 0.035, 0.15, "saw"), 0.07 * (i + 1))
	out.creak = creak
	out.crack = Synth.mix([Synth.hiss(0.07, 0.4, 0.1), Synth.tone(900, 240, 0.06, 0.3, "square", 0.001)])
	out.thump = Synth.mix([Synth.tone(150, 48, 0.24, 0.7), Synth.hiss(0.09, 0.4, 0.6)])
	var rattle := Synth.mix([Synth.hiss(0.16, 0.45, 0.25), Synth.tone(330, 110, 0.14, 0.4, "triangle")])
	for i in 9:
		rattle = Synth.after(rattle, Synth.tone(700 + 140 * ((i * 5) % 7), 600 + 120 * ((i * 5) % 7), 0.035, 0.17, "triangle", 0.001), 0.05 + 0.032 * i)
	out.burst = rattle
	var call_1 := Synth.mix([Synth.tone(980, 760, 0.13, 0.16, "saw", 0.01), Synth.tone(1470, 1130, 0.13, 0.08, "square", 0.01), Synth.hiss(0.12, 0.08, 0.2)])
	out.jay = Synth.after(Synth.after(call_1, call_1, 0.17), Synth.tone(1060, 800, 0.2, 0.15, "saw", 0.01), 0.34)
	out.flap = Synth.hiss(0.07, 0.13, 0.75)
	return out
