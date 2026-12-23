extends "res://kit/piece.gd"
## STORM over the port of Santos.
const Brush := preload("res://pieces/weather_santos/brush.gd")

const LAST := 1023                 # the table of chance has 1024 numbers: index & LAST
const SPAN := 1080.0               # the rain repeats every so many px, 60 px beyond each side of the screen
const EDGE := 60.0

const FALL := 26.0                 # ticks a drop of the middle layer needs from above the screen to the floor
const LIFE := 50.0                 # fall, splash and ring: then the drop begins again somewhere else
const DROP_SPEED := 23.0           # px per tick

const HUSH := 30                   # the cloud glows before the bolt
const LEADER := 8                  # the bolt grows down, branch by branch
const STRIKE := HUSH + LEADER      # the light comes

const FAR := 0
const NEAR := 1
const GREAT := 2

# Two tables of constants, the same in every copy of the piece and never written again: everything that changes is in s.
var dice: PackedFloat32Array = Brush.table(1024)
var pools: Array = Brush.pools(12, dice)

func info() -> Dictionary:
	return {"kind": "weather", "title": "Storm", "city": "santos", "seconds": 20}

func start() -> void:
	s.clock = 500.0
	s.pace = 1.0
	s.rain = 0.25
	s.want = 0.6
	s.breath = 90
	s.water = 0.0
	s.wind = [0.16, 0.16, 0.16]
	s.gust = -900
	s.next_gust = 250
	s.bolt = {"t": -900, "kind": FAR, "x": 300.0, "arms": [], "wait": 0}
	s.plan = [[100, FAR, 690.0], [325, NEAR, 470.0], [602, GREAT, 205.0], [890, NEAR, 640.0], [1090, GREAT, 560.0]]
	s.next_bolt = 100
	s.boom = -900
	s.force = 0.0

func tick(_inputs: Array) -> void:
	_storm()
	_breathe()

# ---------------------------------------------------------------- what happens

func _storm() -> void:
	if s.t == s.next_bolt:
		var kind := FAR
		var x := 0.0
		if s.plan.size() > 0:
			var first: Array = s.plan.pop_front()
			kind = first[1]
			x = first[2]
		else:
			kind = [FAR, NEAR, GREAT][rand_int(0, 2)]
			x = rand_float(170.0, 790.0)
		_bolt(kind, x)
		s.next_bolt = s.plan[0][0] if s.plan.size() > 0 else s.t + rand_int(210, 330)
	var age: int = s.t - s.bolt.t
	if age == STRIKE + s.bolt.wait:
		s.boom = s.t
		s.force = [0.35, 0.65, 1.0][s.bolt.kind]
		s.want = [0.6, 0.85, 1.0][s.bolt.kind]
		s.breath = s.t + [90, 120, 170][s.bolt.kind]
	if s.t == s.next_gust:
		s.gust = s.t
		s.next_gust = s.t + rand_int(330, 520)

func _breathe() -> void:
	var age: int = s.t - s.bolt.t
	var kind: int = s.bolt.kind
	if s.t == s.breath:
		s.want = rand_float(0.3, 0.5) if s.want > 0.6 else rand_float(0.65, 0.9)
		s.breath = s.t + rand_int(100, 190)
	var want: float = s.want
	if kind != FAR and age >= 0 and age < STRIKE + s.bolt.wait:
		want = 0.35
	s.rain = lerpf(s.rain, want, 0.07 if s.t - s.boom < 40 else 0.024)
	s.water = clampf(s.water + (s.rain - 0.35) * 0.003, 0.0, 1.0)
	var pace := 1.0
	if age >= STRIKE - 1 and age < STRIKE + s.bolt.wait:
		pace = [1.0, 0.35, 0.04][kind]
	elif s.t - s.boom < 16 and s.force > 0.6:
		pace = 1.35
	s.pace = lerpf(s.pace, pace, 0.4)
	s.clock += s.pace
	var blow := Kit.swell(Kit.span(s.t - s.gust, 0, 120)) * 0.42
	var slant: float = 0.13 + 0.1 * s.rain + blow
	s.wind[0] = lerpf(s.wind[0], slant, 0.1)
	s.wind[1] = lerpf(s.wind[1], s.wind[0], 0.1)
	s.wind[2] = lerpf(s.wind[2], s.wind[1], 0.1)

## A bolt: the arms are made once, here, with the dice of the game. An arm = [points, when it begins to grow, when it is complete, thickness].
func _bolt(kind: int, x: float) -> void:
	var size: float = [0.5, 0.8, 1.0][kind]
	var arms := []
	var lean := 1.0 if x < 480.0 else -1.0
	var root := Vector2(x, 14.0)
	var foot := Vector2(x + lean * -45.0 * size, 14.0 + 150.0 * size + (40.0 if kind == GREAT else 0.0))
	var trunk := _crack(root, foot, 0.2, 5)
	arms.append([trunk, 0.0, 1.0, 1.0])
	var many: int = [2, 4, 6][kind]
	for i in many:
		var u := 0.1 + 0.68 * (i + rand_float(0.0, 0.7)) / many
		var at := int(u * (trunk.size() - 1))
		var side := lean if i % 2 == 0 else -lean
		_branch(arms, trunk[at], (foot - root).angle() + side * rand_float(-1.05, -0.45), (150.0 - 90.0 * u) * size * rand_float(0.8, 1.25), u, 0.55, 2)
	if kind == GREAT:
		for side: float in [-1.0, 1.0]:
			var far := root + Vector2(side * rand_float(250.0, 330.0), rand_float(4.0, 26.0))
			var crawl := _crack(root, far, 0.14, 5)
			arms.append([crawl, 0.9, 2.1, 0.6])
			for i in 3:
				var u := (i + 0.6) / 3.4
				_branch(arms, crawl[int(u * 32)], (0.35 if side > 0.0 else PI - 0.35) + side * rand_float(0.1, 0.7), rand_float(45.0, 90.0), 0.9 + 1.2 * u, 0.42, 1)
	s.bolt = {"t": s.t, "kind": kind, "x": x, "arms": arms, "wait": [64, 40, 24][kind]}

func _branch(arms: Array, from: Vector2, angle: float, long: float, when: float, thick: float, deep: int) -> void:
	var to := from + Vector2(cos(angle), sin(angle)) * long
	var line := _crack(from, to, 0.2, 4 if long > 70.0 else 3)
	var done := when + long / 190.0
	arms.append([line, when, done, thick])
	if deep <= 1:
		return
	for i in 2:
		var u := rand_float(0.25, 0.75)
		var turn := rand_float(0.4, 0.9) * (1.0 if i == 0 else -1.0)
		_branch(arms, line[int(u * (line.size() - 1))], angle + turn, long * rand_float(0.35, 0.55), when + (done - when) * u, thick * 0.62, deep - 1)

func _crack(from: Vector2, to: Vector2, rough: float, times: int) -> PackedVector2Array:
	var line := PackedVector2Array([from, to])
	for k in times:
		var next := PackedVector2Array()
		for i in line.size() - 1:
			var a := line[i]
			var b := line[i + 1]
			next.append(a)
			next.append(a.lerp(b, rand_float(0.38, 0.62)) + (b - a).orthogonal() * rand_float(-rough, rough))
		next.append(to)
		line = next
	return line

# ---------------------------------------------------------------- the light

## Light of the bolt at a place that it reaches `late` ticks after the strike: up in 3 ticks, then it dies slowly.
func _lit(late: float, slow := 15.0) -> float:
	var age: float = s.t - s.bolt.t - STRIKE - late
	if age <= 0.0 or age > 90.0:
		return 0.0
	return minf(age / 3.0, 1.0) * exp(-maxf(age - 3.0, 0.0) / slow) * [0.4, 0.7, 1.0][s.bolt.kind]

func draw(c: CanvasItem) -> void:
	_sky(c)
	_far_rain(c)
	_mirror(c)
	_puddles(c)
	_mist(c)
	_landing(c, false)

func draw_front(c: CanvasItem) -> void:
	_landing(c, true)
	_close_rain(c)

func _sky(c: CanvasItem) -> void:
	var rain: float = s.rain
	var lit := _lit(0.0)
	var dark := Color(0.07, 0.03, 0.17)
	var a := 0.18 + 0.2 * rain
	c.draw_polygon(PackedVector2Array([Vector2(0, 0), Vector2(960, 0), Vector2(960, 190), Vector2(0, 190)]),
		PackedColorArray([Color(dark, a + 0.22), Color(dark, a + 0.22), Color(dark, a * 0.6), Color(dark, a * 0.6)]))
	c.draw_polygon(PackedVector2Array([Vector2(0, 190), Vector2(960, 190), Vector2(960, 540), Vector2(0, 540)]),
		PackedColorArray([Color(dark, a * 0.6), Color(dark, a * 0.6), Color(dark, a), Color(dark, a)]))
	# the clouds move: soft dark masses that the wind drives over the painted ones
	if not light:
		for i in 6:
			var x := fposmod(dice[i + 11] * 1500.0 - s.t * (0.35 + 0.25 * dice[i + 21]) - view_x * 0.5, 1500.0) - 270.0
			Brush.glow(c, Vector2(x, 20.0 + 70.0 * dice[i + 31]), 190.0 + 90.0 * dice[i + 41], 44.0 + 26.0 * dice[i + 51], Color(0.09, 0.03, 0.2, 0.62))
	var age: float = s.t - s.bolt.t
	if age >= 0.0 and age < 120.0:
		var x: float = s.bolt.x
		var size: float = [0.6, 0.85, 1.15][s.bolt.kind]
		var hush := Kit.swell(Kit.span(age, 0, HUSH + 10)) * 0.5
		Brush.glow(c, Vector2(x, 26), 190 * size, 70 * size, Color(0.72, 0.42, 0.95, 0.42 * hush))
		if lit > 0.01:
			c.draw_rect(Rect2(0, 0, 960, 540), Color(0.72, 0.6, 1.0, 0.1 * lit))
			Brush.glow(c, Vector2(x, 40), 430 * size, 190 * size, Color(0.8, 0.5, 1.0, 0.5 * lit))
			Brush.glow(c, Vector2(x, 30), 210 * size, 90 * size, Color(0.95, 0.8, 1.0, 0.5 * lit))
		_draw_bolt(c, age)
	# veils of rain in the distance
	if not light:
		var slant: float = s.wind[0]
		for i in 5:
			var wide := 60.0 + 70.0 * dice[i + 71]
			var x := fposmod(dice[i + 61] * 1400.0 - s.clock * (0.9 + 0.5 * dice[i + 81]) - view_x * 0.6, 1400.0) - 220.0
			var fog := Color(0.55, 0.45, 0.78, 0.2 * rain)
			var none := Color(fog, 0.0)
			var up := Vector2(slant * 340.0, 0)
			var low := Vector2(x, 345)
			var top := Vector2(x, 0) + up
			var w := Vector2(wide, 0)
			c.draw_primitive(PackedVector2Array([top - w, top, low, low - w]), PackedColorArray([none, fog, fog, none]), PackedVector2Array())
			c.draw_primitive(PackedVector2Array([top, top + w, low + w, low]), PackedColorArray([fog, none, none, fog]), PackedVector2Array())
	var haze := Color(0.5, 0.4, 0.72, 0.3 * rain)
	c.draw_polygon(PackedVector2Array([Vector2(0, 110), Vector2(960, 110), Vector2(960, 262), Vector2(0, 262)]),
		PackedColorArray([Color(haze, 0), Color(haze, 0), haze, haze]))
	c.draw_polygon(PackedVector2Array([Vector2(0, 262), Vector2(960, 262), Vector2(960, 384), Vector2(0, 384)]),
		PackedColorArray([haze, haze, Color(haze, 0), Color(haze, 0)]))

func _draw_bolt(c: CanvasItem, age: float) -> void:
	if age < HUSH or age > STRIKE + 44.0:
		return
	var grow := (age - HUSH) / LEADER
	var after := age - STRIKE
	for arm: Array in s.bolt.arms:
		var line: PackedVector2Array = arm[0]
		var from: float = arm[1]
		var to: float = arm[2]
		var thick: float = arm[3]
		if grow <= from:
			continue
		var tip := clampf((grow - from) / (to - from), 0.0, 1.0) * (line.size() - 1)
		var part := line
		if tip < line.size() - 1:
			part = line.slice(0, int(tip) + 1)
			part.append(line[int(tip)].lerp(line[int(tip) + 1], tip - int(tip) + 0.02))
		if part.size() < 2:
			continue
		var power := 0.55 + 0.1 * thick
		if after >= 0.0:
			power = exp(-after / (13.0 if thick == 1.0 else 7.0)) * 1.1
		if power < 0.03:
			continue
		var wide: float = thick * (2.2 if after < 0.0 else 4.2 * (0.45 + 0.55 * power)) * [0.6, 0.85, 1.0][s.bolt.kind]
		c.draw_polyline(part, Color(0.62, 0.3, 1.0, minf(0.12 * power, 1.0)), wide * 7.0)
		c.draw_polyline(part, Color(0.8, 0.5, 1.0, minf(0.35 * power, 1.0)), wide * 3.0)
		c.draw_polyline(part, Color(1.0, 0.95, 1.0, minf(power, 1.0)), maxf(wide, 0.9), true)

func _far_rain(c: CanvasItem) -> void:
	_veil(c, 60 if light else 200, 0, 13.0, 22.0, 420.0, 0.35, s.wind[0], Color(0.74, 0.74, 0.96, 0.42), 1.15)

func _close_rain(c: CanvasItem) -> void:
	_veil(c, 6 if light else 16, 700, 40.0, 130.0, 700.0, 1.4, s.wind[2], Color(0.86, 0.88, 1.0, 0.2), 2.6)

## Rain without a landing: each streak falls to `low` and begins again elsewhere.
func _veil(c: CanvasItem, many: int, base: int, speed: float, long: float, low: float, depth: float, slant: float, col: Color, wide: float) -> void:
	var clock: float = s.clock
	var pace: float = s.pace
	var n := int(many * (0.2 + 0.8 * float(s.rain)))
	var reach := long * clampf(pace, 0.05, 1.2)
	var way := Vector2(-slant, 1.0) * reach
	var heads := PackedVector2Array()
	var tails := PackedVector2Array()
	heads.resize(n * 2)
	tails.resize(n * 2)
	for i in n:
		var fall := (low + long) / (speed * (0.8 + 0.4 * dice[(base + i) & LAST]))
		var turns := clock / fall + dice[(base + i * 3 + 200) & LAST]
		var turn := int(turns)
		var y := (turns - turn) * (low + long)
		var x := fposmod(dice[(base + i * 7 + turn * 53) & LAST] * SPAN - view_x * depth + slant * (low - y), SPAN) - EDGE
		var head := Vector2(x, y)
		var mid := head - way * 0.45
		heads[i * 2] = head
		heads[i * 2 + 1] = mid
		tails[i * 2] = mid
		tails[i * 2 + 1] = head - way
	if n > 0:
		c.draw_multiline(tails, Color(col, col.a * 0.45), wide * 0.75, true)
		c.draw_multiline(heads, col, wide, true)

## The light of the bolt on the wet floor: the bolt upside down, in broken touches of the brush, first far away and then near.
func _mirror(c: CanvasItem) -> void:
	var age: float = s.t - s.bolt.t - STRIKE
	if age < 0.0 or age > 80.0:
		return
	var trunk: PackedVector2Array = s.bolt.arms[0][0]
	var y := 280.0
	var i := 0
	while y < 536.0:
		if y > 314.0 and y < 343.0:
			y = 343.0
		var near := (y - 280.0) / 256.0
		var e := _lit(3.0 + near * 11.0, 13.0)
		if e > 0.02:
			var x: float = trunk[int((1.0 - near) * (trunk.size() - 1))].x + sin(y * 0.33 + s.t * 0.3) * (2.0 + 5.0 * near)
			var half := (14.0 + 34.0 * dice[(i + 5) & LAST]) * (0.5 + 1.1 * near)
			Brush.dash(c, Vector2(x, y), half * 1.7, half * 1.5, 1.6 + 2.2 * near, Color(0.72, 0.5, 1.0, 0.45 * e))
			Brush.dash(c, Vector2(x, y), half * 0.6, half * 0.7, 1.0 + 1.5 * near, Color(1.0, 0.94, 1.0, 0.9 * e))
		y += (3.0 + 4.0 * near) * (0.8 + 0.6 * dice[(i + 60) & LAST])
		i += 1

# ---------------------------------------------------------------- the puddles

## What the wet floor mirrors at this height of the screen: the gold of the horizon far away, the dark cloud near.
func _mirrored(y: float) -> Color:
	var u := clampf((y - 386.0) / 150.0, 0.0, 1.0)
	return Color(0.72, 0.42, 0.44).lerp(Color(0.4, 0.23, 0.5), minf(u * 2.4, 1.0)).lerp(Color(0.17, 0.1, 0.33), clampf(u * 1.5 - 0.35, 0.0, 1.0))

func _puddles(c: CanvasItem) -> void:
	var first := int(floorf((view_x - 200.0) / 290.0))
	for k in range(first, first + 5):
		_puddle(c, k)

func _puddle(c: CanvasItem, k: int) -> void:
	var h := posmod(k * 97, 700)
	var near: float = [0.84, 0.13, 0.47][posmod(k, 3)] + 0.09 * dice[h]
	var at := Vector2(k * 290.0 + 40.0 + 150.0 * dice[h + 1] - view_x, 390.0 + 140.0 * near)
	var grown: float = 0.7 + 0.4 * s.water
	var wide := (78.0 + 40.0 * dice[h + 2]) * (0.62 + 0.75 * near) * grown
	if at.x < -wide * 1.3 or at.x > 960.0 + wide * 1.3:
		return
	var tall := wide * (0.12 + 0.05 * near)
	var pool: Dictionary = pools[posmod(k * 5, pools.size())]
	var unit: PackedVector2Array = pool.edge
	var edge := PackedVector2Array()
	var cols := PackedColorArray()
	edge.resize(unit.size())
	cols.resize(unit.size())
	var far := _mirrored(at.y - tall).lightened(0.12)
	var close := _mirrored(at.y + tall * 2.0)
	var e := _lit(3.0 + near * 11.0, 17.0) * exp(-absf(at.x - s.bolt.x) / 480.0)
	if e > 0.01:
		far = far.lerp(Color(0.93, 0.84, 1.0), 0.75 * e)
		close = close.lerp(Color(0.72, 0.55, 0.98), 0.75 * e)
	far.a = 0.9
	close.a = 0.9
	for i in unit.size():
		var q := unit[i]
		edge[i] = Vector2(at.x + q.x * wide, at.y + q.y * tall)
		cols[i] = far.lerp(close, q.y * 0.5 + 0.5)
	c.draw_polygon(edge, cols)
	# touches of the sky: gold far away, violet near
	for j in (2 if light else 5):
		var v := -0.72 + 1.3 * (j + 0.6 * dice[h + 60 + j]) / 5.0
		var sides := Brush.shore(pool, v)
		var u := 0.2 + 0.6 * dice[h + 70 + j]
		var room := (sides.y - sides.x) * wide
		var spot := Vector2(at.x + lerpf(sides.x, sides.y, u) * wide, at.y + v * tall)
		var beat := 0.55 + 0.45 * sin(s.clock * 0.05 + j * 2.1 + h)
		var tone := Color(1.0, 0.74, 0.4, 0.55 * beat) if v < 0.0 - near * 0.5 else Color(0.66, 0.47, 0.85, 0.5 * beat)
		Brush.dash(c, spot, room * u * 0.62, room * (1.0 - u) * 0.62, 1.2 + 1.6 * near, tone)
	# the shore
	edge.append(edge[0])
	c.draw_polyline(edge, Color(0.09, 0.05, 0.16, 0.75), 2.2, true)
	var lip := edge.slice(int(unit.size() * 0.3), int(unit.size() * 0.72))
	for i in lip.size():
		lip[i] += Vector2(1.0, -2.0)
	c.draw_polyline(lip, Color(0.78, 0.66, 0.95, 0.55 + 0.4 * e), 1.3, true)
	_rings(c, h, at, wide, tall, near, pool)

## The drops that fall into this puddle: each one comes down, opens a ring where it touches, throws up a small column, and is gone.
func _rings(c: CanvasItem, h: int, at: Vector2, wide: float, tall: float, near: float, pool: Dictionary) -> void:
	var rain: float = s.rain
	var clock: float = s.clock
	var way := Vector2(s.wind[1], -1.0)
	var pace := clampf(s.pace, 0.06, 1.2)
	var heads := PackedVector2Array()
	var glint := Color(0.92, 0.88, 1.0)
	var deep := Color(0.1, 0.05, 0.24)
	for j in (3 if light else 9):
		var turns := clock / LIFE + dice[h + 90 + j]
		var turn := int(turns)
		var age := (turns - turn) * LIFE
		var n := (h + j * 31 + turn * 17) & LAST
		if dice[n] > rain + 0.2:
			continue
		var v := -0.7 + 1.4 * dice[(n + 100) & LAST]
		var sides := Brush.shore(pool, v)
		var u := 0.16 + 0.68 * dice[(n + 200) & LAST]
		var spot := Vector2(at.x + lerpf(sides.x, sides.y, u) * wide, at.y + v * tall)
		if age < FALL:
			var head := spot + way * (FALL - age) * DROP_SPEED
			heads.append(head)
			heads.append(head + way * (30.0 + 18.0 * near) * pace)
			continue
		var a := age - FALL
		var w := a / (LIFE - FALL)
		var room := minf(minf(u, 1.0 - u) * (sides.y - sides.x) * wide, (1.0 - absf(v)) * tall * 3.6)
		var ring := minf(10.0 + 20.0 * near, room) * Kit.ease_out(w)
		var fade := (1.0 - w) * (1.0 - w * 0.4)
		c.draw_set_transform(spot, 0.0, Vector2(1.0, 0.28))
		c.draw_arc(Vector2(0, 5), ring, 0.0, TAU, 18, Color(deep, 0.5 * fade), 2.6, true)
		c.draw_arc(Vector2.ZERO, ring, 0.0, TAU, 18, Color(glint, 0.9 * fade), 1.5 + 1.2 * near, true)
		if a > 5.0:
			c.draw_arc(Vector2.ZERO, ring * 0.5, 0.0, TAU, 14, Color(glint, 0.6 * fade), 1.4 + near, true)
		c.draw_set_transform(Vector2.ZERO)
		if a < 11.0:
			var up := (5.0 + 9.0 * near) * sin(PI * a / 11.0)
			c.draw_line(spot, spot - Vector2(0, up), Color(glint, 0.85), 1.4 + 1.2 * near)
	if heads.size() > 0:
		c.draw_multiline(heads, Color(0.84, 0.86, 1.0, 0.5), 1.6, true)

# ---------------------------------------------------------------- the rain that lands on the road

## In strong rain the road smokes: low clouds of broken drops that the wind drives over it.
func _mist(c: CanvasItem) -> void:
	if light:
		return
	var rain: float = s.rain
	for i in 6:
		var near := (i + 0.5) / 6.0
		var x := fposmod(dice[i + 301] * 1400.0 - s.clock * (3.0 + 3.0 * near) - view_x, 1400.0) - 220.0
		var beat := 0.5 + 0.5 * sin(s.clock * 0.03 + i * 1.9)
		Brush.glow(c, Vector2(x, 384.0 + 140.0 * near), 150.0 + 90.0 * near, 12.0 + 12.0 * near, Color(0.78, 0.72, 0.95, 0.2 * rain * beat), 6)

func _landing(c: CanvasItem, front: bool) -> void:
	var many := (10 if light else 30) if front else (34 if light else 130)
	var base := 500 if front else 100
	var rain: float = s.rain
	var clock: float = s.clock
	var pace := clampf(s.pace, 0.06, 1.2)
	var slant: float = s.wind[1]
	var way := Vector2(slant, -1.0)
	var heads := PackedVector2Array()
	var tails := PackedVector2Array()
	var crowns := PackedVector2Array()
	for i in many:
		var turns := clock / LIFE + dice[(base + i) & LAST]
		var turn := int(turns)
		var n := (base + i * 37 + turn * 101) & LAST
		if dice[n] > rain + 0.05:
			continue
		var age := (turns - turn) * LIFE
		if age >= FALL + 9.0:
			continue
		var v := dice[(n + 300) & LAST]
		var y := (490.0 + 48.0 * v) if front else (346.0 + 140.0 * v)
		var near := (y - 346.0) / 190.0
		var x := fposmod(dice[(n + 600) & LAST] * SPAN - view_x, SPAN) - EDGE
		if age < FALL:
			var head := Vector2(x, y) + way * (FALL - age) * DROP_SPEED
			var long := (28.0 + 28.0 * near) * pace
			var mid := head + way * long * 0.45
			heads.append(head)
			heads.append(mid)
			tails.append(mid)
			tails.append(head + way * long)
		else:
			var a := age - FALL
			var k := 0.6 + 0.8 * near
			for j in 3:
				var push := (j - 1) * (0.9 + 0.5 * dice[(n + j) & LAST]) - slant * 0.8
				var jump := 2.0 + 0.8 * dice[(n + j + 9) & LAST] + (0.5 if j == 1 else 0.0)
				var b := a + 1.6
				crowns.append(Vector2(x + push * a * k, y - (jump * a - 0.3 * a * a) * k))
				crowns.append(Vector2(x + push * b * k, y - (jump * b - 0.3 * b * b) * k))
	if heads.size() > 0:
		c.draw_multiline(tails, Color(0.8, 0.83, 1.0, 0.24), 1.3, true)
		c.draw_multiline(heads, Color(0.86, 0.88, 1.0, 0.55), 1.7, true)
	if crowns.size() > 0:
		c.draw_multiline(crowns, Color(0.86, 0.86, 1.0, 0.75), 1.9 if front else 1.6, true)

func make_sounds() -> Dictionary:
	return {}
