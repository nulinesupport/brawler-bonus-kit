extends "res://kit/piece.gd"
## STORM over the port of Santos.
const Brush := preload("res://pieces/weather_santos/brush.gd")

const LAST := 1023                 # the table of chance has 1024 numbers
const SPAN := 1080.0               # the rain repeats every so many px, 60 px beyond each side of the screen
const EDGE := 60.0

const FALL := 26.0                 # ticks a drop of the middle layer needs from above the screen to the floor
const LIFE := 48.0                 # fall, splash and ring: then the drop begins again somewhere else
const DROP_SPEED := 23.0

const HUSH := 30                   # the cloud glows before the bolt
const LEADER := 8                  # the bolt grows down, branch by branch
const STRIKE := HUSH + LEADER      # the light comes

const FAR := 0
const NEAR := 1
const GREAT := 2

var dice: PackedFloat32Array = Brush.table(1024)   # fixed numbers from 0 to 1, never written again

func info() -> Dictionary:
	return {"kind": "weather", "title": "Storm", "city": "santos", "seconds": 20}

func start() -> void:
	s.clock = 500.0
	s.pace = 1.0
	s.rain = 0.2
	s.want = 0.5
	s.breath = 60
	s.wind = [0.16, 0.16, 0.16]
	s.gust = -900
	s.next_gust = 250
	s.bolt = {"t": -900, "kind": FAR, "x": 300.0, "arms": [], "wait": 0}
	s.next_bolt = 100
	s.plan = [[100, FAR, 690.0], [325, NEAR, 470.0], [602, GREAT, 205.0]]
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
		s.want = rand_float(0.3, 0.55) if s.want > 0.6 else rand_float(0.6, 0.85)
		s.breath = s.t + rand_int(100, 190)
	var want: float = s.want
	if kind != FAR and age >= 0 and age < STRIKE + s.bolt.wait:
		want = 0.25
	var quick := 0.06 if s.t - s.boom < 40 else 0.022
	s.rain = lerpf(s.rain, want, quick)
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
	_near_floor(c, false)

func draw_front(c: CanvasItem) -> void:
	_near_floor(c, true)
	_close_rain(c)

func _sky(c: CanvasItem) -> void:
	var rain: float = s.rain
	var lit := _lit(0.0)
	var dark := Color(0.07, 0.03, 0.17)
	var a := 0.16 + 0.2 * rain
	c.draw_polygon(PackedVector2Array([Vector2(0, 0), Vector2(960, 0), Vector2(960, 190), Vector2(0, 190)]),
		PackedColorArray([Color(dark, a + 0.22), Color(dark, a + 0.22), Color(dark, a * 0.6), Color(dark, a * 0.6)]))
	c.draw_polygon(PackedVector2Array([Vector2(0, 190), Vector2(960, 190), Vector2(960, 540), Vector2(0, 540)]),
		PackedColorArray([Color(dark, a * 0.6), Color(dark, a * 0.6), Color(dark, a), Color(dark, a)]))
	var age: float = s.t - s.bolt.t
	if age < 0.0 or age > 120.0:
		return
	var x: float = s.bolt.x
	var size: float = [0.6, 0.85, 1.15][s.bolt.kind]
	# before the bolt the cloud glows from inside
	var hush := Kit.swell(Kit.span(age, 0, HUSH + 10)) * 0.5
	if hush > 0.0:
		Brush.glow(c, Vector2(x, 26), 190 * size, 70 * size, Color(0.72, 0.42, 0.95, 0.42 * hush))
	if lit > 0.01:
		c.draw_rect(Rect2(0, 0, 960, 540), Color(0.72, 0.6, 1.0, 0.1 * lit))
		Brush.glow(c, Vector2(x, 40), 430 * size, 190 * size, Color(0.8, 0.5, 1.0, 0.5 * lit))
		Brush.glow(c, Vector2(x, 30), 210 * size, 90 * size, Color(0.95, 0.8, 1.0, 0.5 * lit))
	_draw_bolt(c, age)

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
	_veil(c, 40 if light else 120, 0, 12.0, 20.0, 330.0, 0.35, s.wind[0], Color(0.78, 0.8, 0.98, 0.42), 1.1)

func _close_rain(c: CanvasItem) -> void:
	_veil(c, 5 if light else 14, 700, 38.0, 120.0, 700.0, 1.4, s.wind[2], Color(0.86, 0.88, 1.0, 0.2), 2.6)

## Rain without a landing: each streak falls to `low` and begins again elsewhere.
func _veil(c: CanvasItem, many: int, base: int, speed: float, long: float, low: float, depth: float, slant: float, col: Color, wide: float) -> void:
	var clock: float = s.clock
	var pace: float = s.pace
	var n := int(many * (0.25 + 0.75 * float(s.rain)))
	var reach := long * clampf(pace, 0.05, 1.2)
	var way := Vector2(-slant, 1.0) * reach
	var heads := PackedVector2Array()
	var tails := PackedVector2Array()
	heads.resize(n * 2)
	tails.resize(n * 2)
	for i in n:
		var fall := (low + long) / (speed * (0.85 + 0.3 * dice[(base + i) & LAST]))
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

## The light of the bolt on the wet floor: the bolt upside down, in broken dashes, first far away and then near.
func _mirror(c: CanvasItem) -> void:
	var age: float = s.t - s.bolt.t - STRIKE
	if age < 0.0 or age > 80.0:
		return
	var trunk: PackedVector2Array = s.bolt.arms[0][0]
	var lines := PackedVector2Array()
	var cols := PackedColorArray()
	var y := 280.0
	var i := 0
	while y < 536.0:
		if y > 314.0 and y < 343.0:
			y = 343.0
		var e := _lit(3.0 + (y - 280.0) * 0.045, 13.0)
		if e > 0.02:
			var near := (y - 280.0) / 256.0
			var x: float = trunk[int((1.0 - near) * (trunk.size() - 1))].x + sin(y * 0.7 + s.t * 0.4) * (3.0 + 5.0 * near)
			var half := (7.0 + 16.0 * dice[i & LAST]) * (0.6 + 0.9 * near)
			lines.append(Vector2(x - half, y))
			lines.append(Vector2(x + half, y))
			cols.append(Color(0.88, 0.78, 1.0, 0.5 * e))
			lines.append(Vector2(x - half * 2.2, y + 2.0))
			lines.append(Vector2(x + half * 2.2, y + 2.0))
			cols.append(Color(0.75, 0.55, 1.0, 0.22 * e))
		y += 4.5 + 3.0 * dice[(i + 60) & LAST]
		i += 1
	if cols.size() > 0:
		c.draw_multiline_colors(lines, cols, 2.4)

# ---------------------------------------------------------------- the puddles

func _puddles(c: CanvasItem) -> void:
	var first := int(floorf((view_x - 180.0) / 300.0))
	for k in range(first, first + 5):
		_puddle(c, k)

func _puddle(c: CanvasItem, k: int) -> void:
	var h := (k * 97 + 4000) & LAST
	var lane := posmod(k, 3)
	var near: float = [0.86, 0.12, 0.45][lane] + 0.1 * dice[h]
	var at := Vector2(k * 300.0 + 40.0 + 160.0 * dice[(h + 1) & LAST] - view_x, 392.0 + 140.0 * near)
	var wide := (60.0 + 45.0 * dice[(h + 2) & LAST]) * (0.7 + 0.7 * near)
	var tall := wide * (0.1 + 0.07 * near)
	var top := PackedVector2Array()
	for i in 24:
		var a := TAU * i / 24.0
		var r := 1.0 + 0.16 * sin(a * 2.0 + h) + 0.1 * sin(a * 3.0 + h * 1.7) + 0.06 * sin(a * 5.0 + h * 0.3)
		top.append(at + Vector2(cos(a) * wide * r, sin(a) * tall * r))
	c.draw_colored_polygon(top, Color(0.2, 0.13, 0.34, 0.75))
	var e := _lit(3.0 + (at.y - 280.0) * 0.045, 18.0) * exp(-absf(at.x - s.bolt.x) / 420.0)
	if e > 0.01:
		c.draw_colored_polygon(top, Color(0.82, 0.7, 1.0, 0.6 * e))
	top.append(top[0])
	c.draw_polyline(top, Color(0.62, 0.5, 0.75, 0.6), 1.6, true)
	# the drops that fall into it
	var many := 3 if light else 8
	var rain: float = s.rain
	var clock: float = s.clock
	var slant: float = s.wind[1]
	var heads := PackedVector2Array()
	for j in many:
		var turns := clock / LIFE + dice[(h + 40 + j) & LAST]
		var turn := int(turns)
		var age := (turns - turn) * LIFE
		var n := (h + j * 31 + turn * 17) & LAST
		if dice[n] > rain + 0.15:
			continue
		var a := dice[(n + 100) & LAST] * TAU
		var r := sqrt(dice[(n + 200) & LAST]) * 0.72
		var spot := at + Vector2(cos(a) * wide * r, sin(a) * tall * r)
		if age < FALL:
			var up := (FALL - age) * DROP_SPEED
			var head := spot + Vector2(slant, -1.0) * up
			heads.append(head)
			heads.append(head + Vector2(slant, -1.0) * 40.0 * clampf(s.pace, 0.06, 1.2))
		else:
			var u := (age - FALL) / (LIFE - FALL)
			var ring := (5.0 + 15.0 * (0.5 + near)) * Kit.ease_out(u)
			c.draw_set_transform(spot, 0.0, Vector2(1.0, 0.27))
			c.draw_arc(Vector2.ZERO, ring, 0.0, TAU, 20, Color(0.86, 0.82, 1.0, 0.75 * (1.0 - u)), 2.2, true)
			if u > 0.2:
				c.draw_arc(Vector2.ZERO, ring * 0.55, 0.0, TAU, 16, Color(0.86, 0.82, 1.0, 0.5 * (1.0 - u)), 1.8, true)
			c.draw_set_transform(Vector2.ZERO)
	if heads.size() > 0:
		c.draw_multiline(heads, Color(0.84, 0.86, 1.0, 0.5), 1.6, true)

# ---------------------------------------------------------------- the rain that lands on the road

func _near_floor(c: CanvasItem, front: bool) -> void:
	var many := (10 if light else 26) if front else (24 if light else 80)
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
		if dice[n] > rain:
			continue
		var age := (turns - turn) * LIFE
		var v := dice[(n + 300) & LAST]
		var y := (490.0 + 48.0 * v) if front else (346.0 + 140.0 * v)
		var near := (y - 346.0) / 190.0
		var x := fposmod(dice[(n + 600) & LAST] * SPAN - view_x, SPAN) - EDGE
		if age < FALL:
			var head := Vector2(x, y) + way * (FALL - age) * DROP_SPEED
			var long := (26.0 + 26.0 * near) * pace
			var mid := head + way * long * 0.45
			heads.append(head)
			heads.append(mid)
			tails.append(mid)
			tails.append(head + way * long)
		elif age < FALL + 9.0:
			var a := age - FALL
			var k := 0.55 + 0.7 * near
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
		c.draw_multiline(crowns, Color(0.86, 0.86, 1.0, 0.7), 1.7 if front else 1.4, true)

func make_sounds() -> Dictionary:
	return {}
