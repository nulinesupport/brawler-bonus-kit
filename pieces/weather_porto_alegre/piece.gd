extends "res://kit/piece.gd"
## JACARANDA DUSK. The end of the afternoon by the lake of Porto Alegre, in the weeks when the city is purple.
##
## STORYBOARD (the opening is written; after it chance decides, inside `s`, so that everybody sees the same)
##  0.0 s  Last sun. Boughs in flower above us, flowers come down turning like small propellers, a few already lie on the stones.
##         One stroke of a far bell. Cormorants go home over the lake.
##  0.7 s  The first lamp tries: a pink spark, dark; a second, stronger, dark again; then it takes, a little too bright, and settles.
##         Its light falls on the road as a pool. The flowers that cross it shine. One note of a melody of four, one for each lamp.
##  2.5 s  Moths come out of the dark in crooked lines and circle the lantern; their large soft shadows dance on the pool.
##         The ovenbird that built its clay house on this lamp looks out to see who turned on the light.
##  3.7 s  First gust, from left to right: the boughs bend, the flowers on the floor shiver, then roll and hop; the lanterns swing and
##         the pools of light swing with them; the bird goes in.
##  5.8 s  A second lamp, far from the first, with another stutter.  8.4 s  the third, between them.
##  9.8 s  THE MOMENT. The strong gust: the fallen flowers stand up in a whirl that walks through the pools of light and opens;
##         a purple rain comes after it.
## 15.8 s  Another gust.  16.8 s  the last lamp.  From here the lamps hold; now and then one stumbles, goes dark and tries again,
##         its moths leave it for the next one and come back.
## HITS: a flower lands: it squashes, hops once, lies down on its side and rocks. A lamp takes: a note, a ring of light, overshoot.
const Flower := preload("res://pieces/weather_porto_alegre/flower.gd")
const Street := preload("res://pieces/weather_porto_alegre/street.gd")

const SPAN := 1360.0        # the state knows one stretch of street; it repeats, wider than the screen, so a repeat is never seen
const EDGE := 250.0
const LAMP_X := [120.0, 452.0, 800.0, 1150.0]
const LAMP_Y := 353.0
const POOL_Y := 420.0
const POOL_R := 178.0
const NEST := 1             # the lamp where the ovenbird lives

const BACK := 72            # flowers that fall and lie behind the fighters
const FRONT := 11           # and those of the near edge of the road
const ALL := BACK + FRONT
const MOTHS := 11
const FAST := 11.0          # px per tick: how fast a gust crosses the street
const WHIRL := 210.0        # ticks

enum {FALL, LIE, WAIT, SPIN}

## How each lamp starts: [tick, power]. Never more than two flashes in one second.
const TRIES := [
	[[0, 0.0], [2, 0.6], [6, 0.45], [10, 0.04], [35, 0.07], [37, 0.85], [44, 0.7], [49, 0.1], [76, 0.16], [84, 1.2], [98, 0.95], [116, 1.0]],
	[[0, 0.0], [3, 0.4], [30, 0.24], [35, 0.03], [66, 0.06], [68, 0.9], [74, 0.8], [79, 0.12], [104, 0.2], [113, 1.2], [128, 0.95], [146, 1.0]],
	[[0, 0.0], [2, 0.9], [7, 0.7], [11, 0.02], [36, 0.03], [38, 0.5], [47, 0.4], [51, 0.05], [104, 0.08], [112, 1.22], [126, 0.95], [146, 1.0]]]
const SPARKS := [[1, 36], [1, 67], [1, 37]]
const HOLDS := [77, 105, 105]
const FAILS := [[0, 1.0], [4, 0.3], [10, 0.8], [18, 0.65], [26, 0.05], [44, 0.02]]
const DARK := 190           # a lamp that failed waits so long before it tries again

var book := {}              # pictures built once from constants: not state

func info() -> Dictionary:
	return {"kind": "weather", "title": "Jacaranda dusk", "city": "porto_alegre", "seconds": 20}

# ---------------------------------------------------------------- state

func start() -> void:
	s.lamps = []
	for i in 4:
		s.lamps.append({"mode": "off", "since": 0, "kind": 0, "p": 0.0, "a": 0.0, "v": 0.0})
	s.script = [[42, 1, 0], [345, 3, 1], [500, 2, 2], [1008, 0, 0]]     # tick, lamp, way of starting
	s.fail = 1500
	s.gust = {"t": -9999, "dir": 1.0, "power": 0.0, "x": 0.0}
	s.gusts = [[222, 0.72, 0.0, 0], [588, 1.0, 470.0, 1], [950, 0.7, 60.0, 0]]   # tick, power, where it begins, whirl or not
	s.count = 0
	s.whirl = {"t": -9999, "x": 0.0, "dir": 1.0}
	s.carried = 0.0          # how many gusts the petals of the carpet have already travelled
	s.travel = 0.0           # the same for the far petals, px
	s.boughs = [0.0, 0.0, 0.0, 0.0, 0.0, 0.0]     # bend and speed of the three boughs
	s.hang = [0.0, 0.0, 0.0, 0.0, 0.0, 0.0]       # and of what hangs from them
	s.bird = {"out": 0.0, "want": 0.0, "look": 1.0, "next": 150, "blink": 0}
	s.birds = 30
	s.tap = 0
	for name in ["fx", "fy", "fz", "vx", "vz", "ang", "va", "face", "roll", "age", "size", "land"]:
		var a := PackedFloat32Array()
		a.resize(ALL)
		s[name] = a
	s.mode = PackedInt32Array()
	s.mode.resize(ALL)
	for i in ALL:
		_new_flower(i, 0.0)
		var kind := i % 9
		if kind < 2:                      # some lie there already
			s.mode[i] = LIE
			s.fz[i] = 0.0
			s.age[i] = rand_float(0.0, 260.0)
			s.ang[i] = _bed(rand_float(-3.0, 3.0))
			s.land[i] = -100.0
		elif kind < 6:                    # some are in the air
			s.fz[i] *= rand_float(0.08, 1.0)
		else:
			s.mode[i] = WAIT
			s.age[i] = -rand_float(20.0, 420.0)
	for name in ["mx", "my", "mvx", "mvy"]:
		var a := PackedFloat32Array()
		a.resize(MOTHS)
		s[name] = a
	s.mt = PackedInt32Array()            # which lamp each moth has found, -1 none
	s.mt.resize(MOTHS)
	for i in MOTHS:
		s.mt[i] = -1
		s.mx[i] = rand_float(0.0, SPAN)
		s.my[i] = rand_float(-90.0, -40.0)

func _new_flower(i: int, wait: float) -> void:
	s.mode[i] = FALL if wait <= 0.0 else WAIT
	s.age[i] = -wait
	s.fx[i] = rand_float(0.0, SPAN)
	s.fy[i] = rand_float(358.0, 482.0) if i < BACK else rand_float(494.0, 530.0)
	s.fz[i] = s.fy[i] + rand_float(-30.0, 24.0)
	s.vx[i] = 0.0
	s.vz[i] = -0.6
	s.ang[i] = rand_float(-0.6, 0.6)
	s.va[i] = 0.0
	s.face[i] = rand_float(0.0, TAU)
	s.roll[i] = rand_float(0.0, TAU)
	s.size[i] = (0.62 + 0.36 * (s.fy[i] - 356.0) / 130.0 if i < BACK else 1.25) * rand_float(0.86, 1.14)
	s.land[i] = -100.0

## A flower that lies: on its left or on its right side, a little askew.
func _bed(a: float) -> float:
	var turn := roundf(a / TAU) * TAU
	return turn + (1.72 if a - turn >= 0.0 else -1.72)

# ---------------------------------------------------------------- the wind

## Shape of a gust at one place, `age` ticks after it arrived there.
static func _swell(age: float) -> float:
	if age <= 0.0 or age >= 124.0:
		return 0.0
	return Kit.ease_io(minf(age / 16.0, 1.0)) * (1.0 - Kit.ease_io(clampf((age - 44.0) / 80.0, 0.0, 1.0)))

func _gust_age(x: float) -> float:
	return s.t - s.gust.t - fposmod((x - s.gust.x) * s.gust.dir, SPAN) / FAST

func _wind(x: float) -> float:
	return s.gust.dir * s.gust.power * _swell(_gust_age(x))

# ---------------------------------------------------------------- tick

func tick(_inputs: Array) -> void:
	if s.t == 12:
		play("bell")
	if s.t == s.birds + 1400:
		s.birds = s.t + rand_int(200, 700)
	_tick_gusts()
	_tick_lamps()
	_tick_flowers()
	_tick_moths()
	_tick_bird()
	if s.t > 300 and s.t % 60 == 0 and rand_int(0, 5) == 0:
		play("cricket")

func _tick_gusts() -> void:
	if s.gusts.is_empty():
		s.count += 1
		s.gusts.append([s.t + rand_int(330, 720), rand_float(0.5, 1.0), rand_float(0.0, SPAN), 1 if s.count % 3 == 2 else 0])
	var g: Array = s.gusts[0]
	if s.t >= g[0]:
		s.gusts.remove_at(0)
		s.carried += s.gust.dir * s.gust.power
		var back: bool = s.t > 1200 and rand_int(0, 3) == 0
		s.gust = {"t": s.t, "dir": -1.0 if back else 1.0, "power": g[1], "x": g[2]}
		play("gust" if g[1] < 0.85 else "big_gust")
		play("rustle")
		if g[3] == 1:
			s.whirl = {"t": s.t + 26, "x": g[2] + s.gust.dir * 345.0, "dir": s.gust.dir}
		for i in ALL:                             # the shaken boughs let go of what was waiting
			if s.mode[i] == WAIT:
				s.age[i] = maxf(s.age[i], -rand_float(8.0, 170.0))
	if s.t == s.whirl.t + 14:
		play("whirl")
	var push: float = s.gust.dir * s.gust.power
	for k in 3:
		var w := push * _swell(s.t - s.gust.t - 6.0 - 26.0 * k)
		s.boughs[k + 3] = (s.boughs[k + 3] - 0.011 * s.boughs[k] + 0.0011 * w) * 0.95
		s.boughs[k] += s.boughs[k + 3]
		s.hang[k + 3] = (s.hang[k + 3] - 0.0085 * s.hang[k] + 0.0036 * w - s.boughs[k + 3] * 0.12) * 0.968
		s.hang[k] += s.hang[k + 3]
	s.travel += 0.25 + 3.4 * push * _swell(s.t - s.gust.t - 4.0)

func _tick_lamps() -> void:
	if not s.script.is_empty() and s.t >= s.script[0][0]:
		var e: Array = s.script[0]
		s.script.remove_at(0)
		s.lamps[e[1]].mode = "try"
		s.lamps[e[1]].kind = e[2]
		s.lamps[e[1]].since = s.t
	if s.t >= s.fail:
		s.fail = s.t + rand_int(700, 1300)
		var l: Dictionary = s.lamps[rand_int(0, 3)]
		if l.mode == "on":
			l.mode = "fail"
			l.since = s.t
			play("spark")
	for i in 4:
		var l: Dictionary = s.lamps[i]
		var age: int = s.t - l.since
		match l.mode:
			"try":
				l.p = _along(TRIES[l.kind], age)
				if age in SPARKS[l.kind]:
					play("spark")
				elif age == HOLDS[l.kind]:
					play("lamp_%d" % i)
				if age > 146:
					l.mode = "on"
			"on":
				l.p = 1.0
			"fail":
				l.p = _along(FAILS, age)
				if age >= DARK:
					l.mode = "try"
					l.since = s.t
					l.kind = rand_int(0, 2)
		var w := _wind(LAMP_X[i] + 58.0) + 0.05 * sin(s.t * 0.023 + i * 2.0)
		l.v = (l.v - 0.0078 * l.a + 0.0032 * w) * 0.978
		l.a += l.v

static func _along(keys: Array, t: float) -> float:
	for i in range(1, keys.size()):
		if t < keys[i][0]:
			var u := Kit.span(t, keys[i - 1][0], keys[i][0])
			return lerpf(keys[i - 1][1], keys[i][1], Kit.ease_io(u))
	return keys[-1][1]

func _tick_flowers() -> void:
	var fx: PackedFloat32Array = s.fx
	var fy: PackedFloat32Array = s.fy
	var fz: PackedFloat32Array = s.fz
	var vx: PackedFloat32Array = s.vx
	var vz: PackedFloat32Array = s.vz
	var ang: PackedFloat32Array = s.ang
	var va: PackedFloat32Array = s.va
	var face: PackedFloat32Array = s.face
	var roll: PackedFloat32Array = s.roll
	var age: PackedFloat32Array = s.age
	var land: PackedFloat32Array = s.land
	var mode: PackedInt32Array = s.mode
	var t: float = s.t
	var gt: float = s.gust.t
	var gx: float = s.gust.x
	var dir: float = s.gust.dir
	var power: float = s.gust.power * dir
	var blowing := t - gt < SPAN / FAST + 124.0
	var turn: float = t - s.whirl.t                 # age of the whirl
	var whirling := turn >= 0.0 and turn < WHIRL
	var wx: float = s.whirl.x + s.whirl.dir * (0.5 * turn + 0.0062 * turn * turn)
	var grip := Kit.ease_io(Kit.span(turn, 0, 40))
	for i in ALL:
		age[i] += 1.0
		var m := mode[i]
		if m == WAIT:
			if age[i] >= 0.0:
				mode[i] = FALL
			continue
		var w := 0.0
		if blowing:
			w = power * _swell(t - gt - fposmod((fx[i] - gx) * dir, SPAN) / FAST)
		if m == SPIN:
			# carried by the whirl: it turns about the axis, climbs, and is let go at the end
			var dx := fposmod(fx[i] - wx + SPAN * 0.5, SPAN) - SPAN * 0.5
			var dy := (fy[i] - POOL_Y) / 0.3
			var r := sqrt(dx * dx + dy * dy)
			var top := 60.0 + 190.0 * Kit.noise(i)
			var a := atan2(dy, dx) + 0.13 * grip * dir * (1.15 - 0.3 * Kit.noise(i + 50))
			var r2 := lerpf(r, 20.0 + fz[i] * 0.36 + 22.0 * Kit.noise(i + 90), 0.05 * grip)
			var x := wx + cos(a) * r2
			vx[i] = x - (wx + dx)
			fx[i] = fposmod(x, SPAN)
			fy[i] = POOL_Y + sin(a) * r2 * 0.3
			vz[i] = lerpf(vz[i], clampf((top - fz[i]) * 0.045, -1.2, 2.7) * grip, 0.09)
			fz[i] = maxf(fz[i] + vz[i], 0.0)
			roll[i] += 0.3
			face[i] += 0.11
			va[i] = lerpf(va[i], 0.07 * dir, 0.1)
			ang[i] += va[i]
			if turn > WHIRL - 46.0 * Kit.noise(i + 20):
				mode[i] = FALL
				vx[i] = clampf(vx[i], -5.0, 5.0) + dir * 1.5
			continue
		if whirling and i < BACK and turn < 110.0:
			var dx := fposmod(fx[i] - wx + SPAN * 0.5, SPAN) - SPAN * 0.5
			if absf(dx) < 60.0 + 70.0 * grip and fz[i] < 150.0 and i % 4 != 0:
				mode[i] = SPIN
				continue
		if m == FALL:
			var sway := t * 0.052 + i * 2.4
			var heavy := 0.86 + 0.3 * Kit.noise(i + 400)
			vx[i] = lerpf(vx[i], w * 5.2 * (0.7 + 0.6 * Kit.noise(i)) + cos(sway) * 0.95 + 0.12, 0.055)
			vz[i] = lerpf(vz[i], -1.75 * heavy - 0.4 * sin(sway * 2.0) + absf(w) * 1.5, 0.08)
			fz[i] += vz[i]
			roll[i] += 0.17 + 0.2 * absf(w)
			face[i] += 0.027 + 0.09 * absf(w)
			va[i] = lerpf(va[i], (sin(sway) * 0.62 - wrapf(ang[i], -PI, PI)) * 0.05 + w * 0.13, 0.12)
			ang[i] += va[i]
			if fz[i] <= 0.0:
				fz[i] = 0.0
				if land[i] < 0.0:
					land[i] = 0.0
				if vz[i] < -0.9:                    # it touches: squash, one small hop
					vz[i] = 1.0 + 0.25 * absf(w)
					land[i] = 0.01
					va[i] += 0.05 * signf(vx[i] + 0.01)
					if i >= BACK and t > s.tap:
						play("tap")
						s.tap = t + 25
				else:
					mode[i] = LIE
					age[i] = 0.0
					vz[i] = 0.0
			elif land[i] >= 0.0:                    # in the hop: it weighs more than in the air
				vz[i] -= 0.09
		else:
			var push := absf(w)
			if push > 0.12:
				vx[i] = lerpf(vx[i], w * (3.4 + 2.6 * Kit.noise(i + 30)), 0.07)
			else:
				vx[i] *= 0.92
			if push > 0.4 and fz[i] <= 0.0 and rand_int(0, 26) == 0:
				vz[i] = rand_float(1.2, 3.1) * push * (1.0 if i < BACK else 0.7)
				land[i] = 0.01
			if fz[i] > 0.0 or vz[i] > 0.0:
				vz[i] -= 0.11
				fz[i] += vz[i]
				if fz[i] <= 0.0:
					fz[i] = 0.0
					land[i] = 0.01
					vz[i] = -vz[i] * 0.4 if vz[i] < -0.8 else 0.0
			if absf(vx[i]) > 0.8:                   # rolls like a wheel, in step with the floor
				va[i] = lerpf(va[i], vx[i] * 0.075, 0.25)
				roll[i] += vx[i] * 0.05
				age[i] = minf(age[i], 500.0)
			else:                                    # lies down and rocks
				var bed := 1.72 + 0.3 * (Kit.noise(i + 700) - 0.5)
				var lie := roundf(ang[i] / TAU) * TAU
				lie += bed if ang[i] - lie >= 0.0 else -bed
				va[i] = (va[i] + (lie - ang[i]) * 0.035) * 0.86
			ang[i] += va[i]
			var rest := 0.5 + 2.4 * Kit.noise(i + 800)
			var near := face[i] - wrapf(face[i] - rest, -PI, PI)
			face[i] = lerpf(face[i], near, 0.08)
			if age[i] > 660.0 + 420.0 * Kit.noise(i + 900):
				_new_flower(i, rand_float(1.0, 190.0))
				continue
		if land[i] >= 0.0:
			land[i] += 1.0
		fx[i] = fposmod(fx[i] + vx[i], SPAN)

func _tick_moths() -> void:
	for i in MOTHS:
		var x: float = s.mx[i]
		var y: float = s.my[i]
		var vx: float = s.mvx[i]
		var vy: float = s.mvy[i]
		var goal: int = s.mt[i]
		if goal >= 0 and s.lamps[goal].p < 0.4:
			goal = -1
		if goal < 0 and (s.t + i * 13) % 40 == 0:      # it looks for the nearest light, not too crowded
			var best := 900.0
			for k in 4:
				if s.lamps[k].mode == "on" and s.lamps[k].p > 0.9 and s.mt.count(k) < 4:
					var far := absf(wrapf(LAMP_X[k] + 58.0 - x, -SPAN * 0.5, SPAN * 0.5)) + 60.0 * Kit.noise(i * 7 + k)
					if far < best:
						best = far
						goal = k
		var w := _wind(x)
		var ax := w * 0.62
		var ay := absf(w) * 0.1
		if goal >= 0:
			var l: Dictionary = s.lamps[goal]
			var at := Street.flame_at(Vector2(LAMP_X[goal], LAMP_Y), -l.a)
			var d := Vector2(wrapf(at.x - x, -SPAN * 0.5, SPAN * 0.5), at.y - y)
			var far := d.length()
			var n := d / maxf(far, 1.0)
			var ring := 30.0 + 22.0 * Kit.noise(i + 5) + 16.0 * sin(s.t * 0.017 + i * 2.0)
			var pull := clampf((far - ring) * 0.012, -0.2, 0.17)
			var spin := (0.12 if i % 2 == 0 else -0.12) * clampf(1.4 - far / 200.0, 0.0, 1.0)
			ax += n.x * pull - n.y * spin
			ay += n.y * pull + n.x * spin
			if far < 21.0:                               # against the glass, and back
				vx = -n.x * 2.4
				vy = -n.y * 2.4
				if rand_int(0, 2) == 0:
					play("moth")
		else:
			ax += cos(s.t * 0.013 + i * 1.9) * 0.05
			ay += (30.0 + 60.0 * Kit.noise(i + 60) - y) * 0.0006 if s.t > 420 else (-60.0 - y) * 0.001
		if (s.t + i * 5) % 9 == 0:                      # a moth never flies straight
			ax += rand_float(-0.55, 0.55)
			ay += rand_float(-0.6, 0.5)
		vx = (vx + ax) * 0.95
		vy = (vy + ay) * 0.95
		s.mx[i] = fposmod(x + vx, SPAN)
		s.my[i] = minf(y + vy, 330.0)
		s.mvx[i] = vx
		s.mvy[i] = vy
		s.mt[i] = goal

func _tick_bird() -> void:
	var b: Dictionary = s.bird
	var wind := absf(_wind(LAMP_X[NEST]))
	if wind > 0.2:
		b.want = 0.0
		b.next = s.t + rand_int(90, 200)
	elif s.t >= b.next:
		b.want = 1.0 if b.want == 0.0 and s.lamps[NEST].p > 0.5 else 0.0
		b.next = s.t + (rand_int(120, 260) if b.want > 0.0 else rand_int(180, 420))
		if b.want > 0.0:
			play("bird")
	elif b.want > 0.0 and rand_int(0, 50) == 0:
		b.look = -b.look
	b.out = lerpf(b.out, b.want, 0.3 if b.want < b.out else 0.14)
	if b.blink > 0:
		b.blink -= 1
	elif rand_int(0, 90) == 0:
		b.blink = 6

# ---------------------------------------------------------------- drawing

func _book() -> void:
	if book.is_empty():
		book = {"flower": Flower.build(), "post": Street.post_book(), "boughs": Street.bough_book()}

## Where a thing of the street is on the screen.
func _sx(x: float) -> float:
	return fposmod(x - view_x + EDGE, SPAN) - EDGE

func _dusk(c: CanvasItem) -> void:
	# the evening comes down from above and from the right; the horizon keeps its fire longest
	var u := 1.0 - exp(-(s.t + 90.0) / 620.0)
	var none := PackedVector2Array()
	var ys := [0.0, 130.0, 240.0, 345.0, 392.0, 540.0]
	var left := [Color(0.16, 0.08, 0.42, 0.42 * u), Color(0.3, 0.1, 0.44, 0.27 * u), Color(0.5, 0.12, 0.34, 0.15 * u),
		Color(0.14, 0.05, 0.3, 0.36 * u), Color(0.12, 0.05, 0.3, 0.46 * u), Color(0.09, 0.04, 0.28, 0.58 * u)]
	for i in 5:
		var a: Color = left[i]
		var b: Color = left[i + 1]
		var a2 := Color(a.r * 0.8, a.g, a.b, minf(a.a * 1.25, 0.66))
		var b2 := Color(b.r * 0.8, b.g, b.b, minf(b.a * 1.25, 0.66))
		c.draw_primitive(PackedVector2Array([Vector2(0, ys[i]), Vector2(960, ys[i]), Vector2(960, ys[i + 1]), Vector2(0, ys[i + 1])]), PackedColorArray([a, a2, b2, b]), none)

func _cormorants(c: CanvasItem) -> void:
	var age: float = s.t - s.birds
	if age < 0.0 or age > 1400.0:
		return
	for i in (3 if light else 7):
		var rank := (i + 1) / 2
		var side := 1.0 if i % 2 == 0 else -1.0
		var p := Vector2(1010.0 - age * 0.85 + rank * 21.0 + side * 3.0, 96.0 + rank * (9.0 if side > 0.0 else -5.0) + 7.0 * sin(age * 0.011) + 1.6 * sin(age * 0.05 + i))
		p.x -= view_x * 0.12
		var flap := sin(age * 0.19 - rank * 0.8) * 5.0
		var ink := Color(0.16, 0.07, 0.24, 0.82)
		c.draw_polyline(PackedVector2Array([p + Vector2(-1, -flap - 1), p + Vector2(1.5, -1.5), p + Vector2(3, 0), p + Vector2(9, -flap * 0.8 - 1)]), ink, 1.9)
		c.draw_line(p + Vector2(-8, -1.2), p + Vector2(7, 0.6), ink, 2.2)

## Petals that fall far away, over the lake and the lawn.
func _far_petals(c: CanvasItem) -> void:
	var n := 7 if light else 22
	var lines := PackedVector2Array()
	var cols := PackedColorArray()
	for i in n:
		var deep := 0.45 + 0.4 * Kit.noise(i + 40)
		var clock: float = s.t * (0.8 + 0.4 * Kit.noise(i + 80)) + 900.0 * Kit.noise(i)
		var x := fposmod(Kit.noise(i + 120) * 1100.0 + s.travel * deep + 24.0 * sin(clock * 0.03) - view_x * deep, 1040.0) - 40.0
		var y := fposmod(clock * 0.95 + 5.0 * sin(clock * 0.06), 345.0)
		var a := clock * 0.09 + i
		var d := Vector2(cos(a), sin(a) * 0.7) * (2.0 + 2.6 * deep)
		lines.append(Vector2(x, y) - d)
		lines.append(Vector2(x, y) + d)
		var tone := Color("6f52b8").lerp(Color("dcbcf6"), 0.5 + 0.5 * sin(a * 2.0))
		tone.a = 0.9 * clampf((345.0 - y) / 30.0, 0.0, 1.0)
		cols.append(tone)
	c.draw_multiline_colors(lines, cols, 3.0)

## The carpet: petals that gather along the kerb and the wall, and travel with every gust.
func _carpet(c: CanvasItem) -> void:
	var n := int(lerpf(70.0, 150.0, Kit.span(s.t, 0, 1500)) * (0.4 if light else 1.0))
	var under := PackedVector2Array()
	var over := PackedVector2Array()
	var cols := PackedColorArray()
	var g: Dictionary = s.gust
	for i in n:
		var place := Kit.noise(i + 3000)
		var y := 387.0 + 7.0 * place if i % 5 < 3 else 347.0 + 5.0 * place if i % 5 == 3 else 398.0 + 134.0 * place
		var light_foot := 70.0 + 110.0 * Kit.noise(i + 3500)
		var x0: float = Kit.noise(i + 4000) * SPAN + s.carried * light_foot
		var age := s.t - float(g.t) - fposmod((x0 - g.x) * g.dir, SPAN) / FAST - 14.0 * Kit.noise(i + 60)
		var go := Kit.ease_io(clampf(age / 96.0, 0.0, 1.0))
		var x := _sx(x0 + go * g.power * g.dir * light_foot)
		if x < -10.0 or x > 970.0:
			continue
		var hop := absf(sin(go * PI * (2.0 + 3.0 * place))) * 9.0 * g.power * (1.0 - go) if go > 0.0 and go < 1.0 else 0.0
		var a := Kit.noise(i + 5000) * TAU + go * 9.0
		var d := Vector2(cos(a), sin(a) * 0.45) * (2.2 + 1.6 * Kit.noise(i + 5500))
		var p := Vector2(x, y - hop)
		under.append(p - d * 1.35 + Vector2(0.4, 1.2))
		under.append(p + d * 1.35 + Vector2(0.4, 1.2))
		over.append(p - d)
		over.append(p + d)
		cols.append(Color("7156bd").lerp(Color("c3a4f2"), Kit.noise(i + 5800)))
	if over.size() > 0:
		c.draw_multiline(under, Color(0.12, 0.05, 0.2, 0.55), 3.6)
		c.draw_multiline_colors(over, cols, 2.8)

func _pool(c: CanvasItem, at: Vector2, i: int, p: float) -> void:
	Street.halo(c, at, POOL_R, 0.29, Color("ffb95c"), 0.62 * p, 0.34 * p, 6 if light else 12)
	if light:
		return
	# the grain of the road shows where it is lit
	var grain := PackedVector2Array()
	for k in 18:
		var a := Kit.noise(i * 40 + k) * TAU
		var r := sqrt(Kit.noise(i * 40 + k + 20)) * 0.72
		var q := Vector2(LAMP_X[i] + 58.0 + cos(a) * r * POOL_R, POOL_Y + sin(a) * r * POOL_R * 0.29)
		q.x += at.x - _sx(LAMP_X[i] + 58.0)          # it stays on the road; the light moves over it only a little
		grain.append(q - Vector2(5, 0) + Vector2(_sx(LAMP_X[i] + 58.0) - LAMP_X[i] - 58.0, 0))
		grain.append(grain[-1] + Vector2(7.0 + 7.0 * Kit.noise(k), 0))
	c.draw_multiline(grain, Color(1.0, 0.93, 0.72, 0.3 * p), 1.4)

func _lit(x: float, y: float, xs: Array, ps: Array) -> float:
	var best := 0.0
	var half := 26.0 + 150.0 * clampf((y - 100.0) / 310.0, 0.0, 1.0)
	if y < 84.0:
		half = 34.0
	for k in xs.size():
		best = maxf(best, ps[k] * (1.0 - absf(x - xs[k]) / half) * 1.5)
	return minf(best, 1.0)

func _flowers(c: CanvasItem, from: int, to: int, xs: Array, ps: Array) -> void:
	var fx: PackedFloat32Array = s.fx
	var fy: PackedFloat32Array = s.fy
	var fz: PackedFloat32Array = s.fz
	var ang: PackedFloat32Array = s.ang
	var face: PackedFloat32Array = s.face
	var roll: PackedFloat32Array = s.roll
	var age: PackedFloat32Array = s.age
	var size: PackedFloat32Array = s.size
	var land: PackedFloat32Array = s.land
	var mode: PackedInt32Array = s.mode
	var seen := PackedInt32Array()
	var shade := PackedVector2Array()
	var shade_col := PackedColorArray()
	var air := PackedInt32Array()
	for i in range(from, to, 3 if light else 1):
		if mode[i] == WAIT:
			continue
		var x := _sx(fx[i])
		if x < -30.0 or x > 990.0:
			continue
		(seen if fz[i] < 14.0 else air).append(i)
		if fz[i] < 200.0:
			var half := 9.5 * size[i] * (1.0 - fz[i] / 320.0)
			shade.append(Vector2(x - half + 2.0, fy[i] + 1.5))
			shade.append(Vector2(x + half + 2.0, fy[i] + 1.5))
			shade_col.append(Color(0.08, 0.03, 0.14, 0.5 * (1.0 - fz[i] / 200.0)))
	if shade.size() > 0:
		c.draw_multiline_colors(shade, shade_col, 4.6)
	seen.append_array(air)
	for i in seen:
		var x := _sx(fx[i])
		var y := fy[i] - fz[i]
		var k := size[i]
		var level := int(_lit(x, y, xs, ps) * (Flower.LEVELS - 0.01))
		var pinch := Vector2(k, k)
		if mode[i] == LIE:
			k *= 1.0 - Kit.ease_in(clampf((age[i] - 560.0) / 400.0, 0.0, 0.75))     # old flowers shrivel
			pinch = Vector2(k, k)
		var low := 0.0
		if land[i] >= 0.0 and land[i] < 16.0:              # squash on touching, then taller, then still
			var q := 0.42 * exp(-0.2 * land[i]) * cos(0.55 * land[i])
			pinch *= Vector2(1.0 + q, 1.0 - q)
		if fz[i] < 14.0:
			low = 5.0 * k * (1.0 - fz[i] / 14.0)              # it lies on its side, not through the stones
		# first turned, then pressed against the floor
		c.draw_set_transform_matrix(Transform2D(ang[i], Vector2.ZERO).scaled(pinch).translated(Vector2(x, y - low)))
		Flower.draw(c, book.flower, Flower.side(sin(face[i]), roll[i]), level, light)
	c.draw_set_transform(Vector2.ZERO)

## Small petals that only the whirl lifts: a spiral that climbs, walks and opens.
func _whirl(c: CanvasItem, xs: Array, ps: Array, behind: bool) -> void:
	var age: float = s.t - s.whirl.t
	if age < 0.0 or age > WHIRL + 50.0:
		return
	var up := Kit.ease_io(Kit.span(age, 0, 60))
	var gone := Kit.ease_io(Kit.span(age, WHIRL - 50.0, WHIRL + 50.0))
	var cx := _sx(s.whirl.x + s.whirl.dir * (0.5 * minf(age, WHIRL) + 0.0062 * minf(age, WHIRL) * minf(age, WHIRL)))
	var lines := PackedVector2Array()
	var cols := PackedColorArray()
	for i in (22 if light else 84):
		var h := fposmod(Kit.noise(i + 6000) + age * 0.0042 * (0.7 + 0.6 * Kit.noise(i + 6100)), 1.0)
		var z := h * 285.0 * up
		var r := (14.0 + 104.0 * h * h + 26.0 * Kit.noise(i + 6200)) * (0.35 + 0.65 * up) * (1.0 + 2.2 * gone)
		var a: float = s.whirl.dir * (age * 0.15 - h * 3.2) + (i % 3) * TAU / 3.0 + 0.8 * Kit.noise(i + 6300)
		if (sin(a) < 0.0) != behind:
			continue
		var p := Vector2(cx + cos(a) * r + s.whirl.dir * h * 22.0, POOL_Y + sin(a) * r * 0.3 - z + gone * gone * 60.0)
		var along := Vector2(-sin(a), cos(a) * 0.3 - 0.1) * (3.5 + 3.5 * Kit.noise(i + 6400)) * s.whirl.dir
		var tone := Color("7c5cc8").lerp(Color("cdb0f6"), Kit.noise(i + 6500)).lerp(Color("ffe2f0"), 0.75 * _lit(p.x, p.y, xs, ps))
		tone.a = up * (1.0 - gone) * (0.65 if behind else 1.0) * minf((1.0 - h) * 6.0, 1.0)
		lines.append(p - along)
		lines.append(p + along)
		cols.append(tone)
	if lines.size() > 0:
		c.draw_multiline_colors(lines, cols, 3.4)

func _moths(c: CanvasItem, xs: Array, ps: Array) -> void:
	var none := PackedVector2Array()
	for i in range(0, MOTHS, 2 if light else 1):
		var p := Vector2(_sx(s.mx[i]), s.my[i])
		if p.y < -20.0 or p.x < -20.0 or p.x > 980.0:
			continue
		var bright := _lit(p.x, p.y, xs, ps)
		var goal: int = s.mt[i]
		var beat := sin(s.t * (0.85 + 0.1 * (i % 3)) + i * 2.0)
		var open := 0.25 + 0.75 * absf(beat)
		if goal >= 0 and not light:
			# its shadow on the lit floor is larger than itself
			var l: Dictionary = s.lamps[goal]
			var from := Street.flame_at(Vector2(_sx(LAMP_X[goal]), LAMP_Y), -l.a)
			var d := p - from
			if absf(d.x) < 70.0 and d.length() < 90.0:
				var q := Vector2(from.x + d.x * 1.75, POOL_Y + d.y * 0.3)
				var w := 15.0 * open + 3.0
				var dark := Color(0.2, 0.07, 0.2, 0.34 * l.p)
				for side in [-1.0, 1.0]:
					c.draw_colored_polygon(PackedVector2Array([q, q + Vector2(w * 0.6 * side, -4.4), q + Vector2(w * side, -2.4), q + Vector2(w * 0.8 * side, 1.4), q + Vector2(w * 0.35 * side, 3.6)]), dark)
		var lean := clampf(s.mvx[i] * 0.16, -0.7, 0.7)
		var big := 1.0 + 0.35 * Kit.noise(i + 70)
		c.draw_set_transform(p, lean, Vector2(big, big))
		var wing := Color("8b6a72").lerp(Color("fff0c8"), bright)
		var tip := Color("5a3e55").lerp(Color("d89a5e"), bright)
		for side in [-1.0, 1.0]:
			var x: float = side * open
			if not light:
				c.draw_colored_polygon(PackedVector2Array([Vector2(0, -4), Vector2(10.5 * x, -8.5 - 3.0 * beat), Vector2(11.5 * x, -2.5 - 2.0 * beat), Vector2(7.5 * x, 5.5), Vector2(0, 4)]), Kit.INK)
			c.draw_primitive(PackedVector2Array([Vector2(0, -2.6), Vector2(9.0 * x, -7.0 - 3.0 * beat), Vector2(9.8 * x, -2.8 - 2.0 * beat), Vector2(0, 1.6)]), PackedColorArray([wing, tip, tip, wing]), none)
			c.draw_primitive(PackedVector2Array([Vector2(0, 0), Vector2(8.0 * x, -1.0), Vector2(6.0 * x, 4.2), Vector2(0, 3.0)]), PackedColorArray([wing, wing, tip, wing]), none)
		c.draw_line(Vector2(0, -4.6), Vector2(0, 4.6), Kit.INK, 2.8)
	c.draw_set_transform(Vector2.ZERO)

## Screen places of the flames that can be seen, and their power.
func _lamps_seen() -> Array:
	var xs := []
	var ps := []
	for i in 4:
		var l: Dictionary = s.lamps[i]
		if l.p > 0.02:
			xs.append(_sx(LAMP_X[i]) + 58.0 + 60.0 * l.a)
			ps.append(l.p)
	return [xs, ps]

func draw(c: CanvasItem) -> void:
	_book()
	_dusk(c)
	_cormorants(c)
	_far_petals(c)
	var seen := _lamps_seen()
	for i in 4:
		var l: Dictionary = s.lamps[i]
		if l.p > 0.02:
			var x := _sx(LAMP_X[i])
			_pool(c, Vector2(x + 58.0 + 130.0 * l.a, POOL_Y), i, minf(l.p, 1.15))
	_carpet(c)
	for i in 4:
		var l: Dictionary = s.lamps[i]
		var at := Vector2(_sx(LAMP_X[i]), LAMP_Y)
		if at.x < -110.0 or at.x > 990.0:
			continue
		Kit.shadow(c, at + Vector2(3, 0), 46.0)
		Street.post(c, book.post, at, l.p)
		if i == NEST:
			Street.nest(c, at + Vector2(22, -312), s.bird.out, s.bird.look, s.bird.blink > 0, l.p)
		var flame := Street.flame_at(at, -l.a)
		if l.p > 0.02:
			Street.beam(c, flame, Vector2(at.x + 58.0 + 130.0 * l.a, POOL_Y), POOL_R * 0.9, l.p)
			Street.halo(c, flame, 84.0, 1.0, Color("ffb050"), 0.6 * l.p, 0.16 * l.p, 5 if light else 9)
		var warm: float = 0.0 if l.mode == "off" else clampf(l.p * 3.0 + 0.25, 0.0, 1.0)
		Street.lantern(c, at, -l.a, l.p, warm)
		if l.mode == "try":                       # the moment it takes: one ring of light
			var u := Kit.span(s.t - l.since, HOLDS[l.kind], HOLDS[l.kind] + 26)
			if u > 0.0 and u < 1.0:
				c.draw_arc(flame, 18.0 + 74.0 * Kit.ease_out(u), 0.0, TAU, 32, Color(1.0, 0.9, 0.62, 0.6 * (1.0 - u)), 5.0 * (1.0 - u) + 0.5)
	_whirl(c, seen[0], seen[1], true)
	_flowers(c, 0, BACK, seen[0], seen[1])
	_whirl(c, seen[0], seen[1], false)
	_moths(c, seen[0], seen[1])

func draw_front(c: CanvasItem) -> void:
	_book()
	var seen := _lamps_seen()
	_flowers(c, BACK, ALL, seen[0], seen[1])
	# the boughs are nearer than the street, so they pass faster
	var roots := [[-10.0, 1], [560.0, 2], [1010.0, 0], [1330.0, 1], [1700.0, 0]]
	for k in roots.size():
		var b: int = roots[k][1] if k != 1 else 2
		var x := fposmod(roots[k][0] - view_x * 1.2 + 380.0, 2050.0) - 380.0
		if x > 1240.0:
			continue
		Street.bough(c, book.boughs[b], Vector2(x, 0), s.boughs[b] * -1.0, -s.hang[b], s.t + k * 40.0, light)

# ---------------------------------------------------------------- sounds

## Gives a sound a slow beginning and a soft end.
func _breath(a: PackedFloat32Array, rise: float, tremble := 0.0, beat := 0.0) -> PackedFloat32Array:
	var n := a.size()
	for i in n:
		var u := float(i) / n
		var k := u / rise if u < rise else (1.0 - u) / (1.0 - rise)
		a[i] *= k * (1.0 - tremble * (0.5 + 0.5 * sin(i * beat)))
	return a

func _chime(hz: float) -> PackedFloat32Array:
	var note := Synth.mix([Synth.tone(hz, hz, 0.8, 0.2), Synth.tone(hz * 2.01, hz * 2.0, 0.45, 0.07), Synth.tone(hz * 0.5, hz * 0.5, 0.6, 0.08, "triangle")])
	return Synth.mix([note, Synth.hiss(0.03, 0.2, 0.2), Synth.tone(100, 100, 0.5, 0.035, "square")])

func make_sounds() -> Dictionary:
	var chirp := Synth.tone(4100, 4300, 0.035, 0.05)
	var cricket := Synth.after(Synth.after(chirp, chirp, 0.055), chirp, 0.11)
	var call_note := Synth.tone(2100, 1500, 0.06, 0.09, "triangle")
	var song := call_note
	for at in [0.12, 0.22, 0.31, 0.39, 0.46]:
		song = Synth.after(song, call_note, at)
	var leaf := PackedFloat32Array()
	for k in 7:
		leaf = Synth.after(leaf, Synth.hiss(0.09, 0.07 + 0.02 * (k % 3), 0.15), k * 0.07 + 0.02 * (k % 2))
	return {
		"bell": Synth.mix([Synth.tone(262, 261, 1.6, 0.13), Synth.tone(314, 313, 1.2, 0.07), Synth.tone(524, 523, 0.8, 0.06), Synth.tone(131, 131, 1.6, 0.08)]),
		"spark": Synth.mix([Synth.tone(120, 100, 0.13, 0.12, "square"), Synth.hiss(0.05, 0.22, 0.05), Synth.tone(3200, 1800, 0.03, 0.08)]),
		"lamp_1": _chime(440.0), "lamp_3": _chime(554.4), "lamp_2": _chime(659.3), "lamp_0": _chime(880.0),
		"gust": _breath(Synth.hiss(1.5, 0.3, 0.92), 0.4),
		"big_gust": Synth.mix([_breath(Synth.hiss(2.0, 0.42, 0.94), 0.35), _breath(Synth.tone(210, 330, 1.7, 0.08, "triangle"), 0.4)]),
		"rustle": leaf,
		"whirl": _breath(Synth.mix([Synth.hiss(1.7, 0.26, 0.7), Synth.tone(260, 620, 1.7, 0.09)]), 0.5, 0.7, 0.0032),
		"tap": Synth.mix([Synth.tone(420, 240, 0.05, 0.1), Synth.hiss(0.03, 0.06, 0.4)]),
		"moth": Synth.after(Synth.tone(1900, 1500, 0.02, 0.07), Synth.tone(1700, 1400, 0.02, 0.05), 0.05),
		"cricket": Synth.after(cricket, cricket, 0.42),
		"bird": song}
