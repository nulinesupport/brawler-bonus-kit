extends "res://kit/piece.gd"
## THE TRAM IS COMING. Everything rolls down the line toward us: barrels, a sofa with a dog asleep on it, a cart of oranges... and the tram.
## Clear the rails before it is here. Its light grows on the rails and throws the long shadow of whatever comes next.
##
##  0 s   far away on the quay the little tram leaves the power station: ding. Barrels stand on our rails. The signal arm is up: red.
##  0-8   step 1, light things. A punch makes a barrel wobble, a kick sends it rolling: it bowls over the others (100, 200, 300...).
##  8-15  step 2, the heavy one. A long shadow with two ears, then the sofa slides in. Hit it or lean on it; two together count double.
##        It somersaults to the pavement. Pause. Its cushion lands on it. The dog walks to the front row.
##  15-26 step 3, the many. The cart catches a wheel in the rail and pours its oranges over the whole track. Run through them, kick them, up the scale.
##        All along: the wheels beat on the joints, nearer and nearer; at each beat stones, junk and water jump. Light, bell and dusk grow.
##  26    CLEAR: the arm falls, green light. The heroes leap off the line and brace. 900 px of tram at full speed, wind, oranges in the air. "BAH!"
##        NOT CLEAR: the dog runs in front of what is left and barks. Sparks, the car bows on its springs and stops at his nose. He licks it. "UFA!"
##  28-30 everybody cheers.
##
## Hits. Barrel: 3 ticks still, white, it tips away and swings back; the last one: 4 still, burst, it rolls off hopping and breaks on the wall.
## Sofa: 4 still, springs, dust, the dog is thrown up. Cart: 4 still, then planks, a lost wheel, the roof floats down. Oranges: no stop, a note.
const Ink := preload("res://pieces/tram/ink.gd")
const Things := preload("res://pieces/tram/things.gd")
const Tram := preload("res://pieces/tram/tram.gd")

const ARRIVE := 26 * 60        # the nose of the tram is at the edge of the screen
const LINE_Y := 415.0          # the middle of the track; rails at 396 and 434
const HALF_TRACK := 34.0
const WALL_Y := 362.0          # things that go away land on the pavement
const SOFA_X := 500.0
const CART_X := 640.0
const HOME := Vector2(84, 480) # where the dog sits
const SPEED := 34.0
const ENDING := 168
const AMBER := Color("ffe2a0")
# tick, what, where it stops, only for two players
const COMING := [[300, "barrel", 690.0, false], [480, "sofa", SOFA_X, false], [660, "barrel", 700.0, false], [740, "barrel", 760.0, true],
	[900, "cart", CART_X, false], [1080, "barrel", 740.0, false], [1170, "barrel", 760.0, true]]

var things := Things.new()     # brushes with shapes made of constants: no memory of the game
var car := Tram.new()
var stones := PackedVector2Array()
var stone_light := PackedVector2Array()
var stone_dark := PackedVector2Array()

func _init() -> void:
	var rows := [383.0, 393.0, 404.0, 415.0, 426.0, 437.0, 448.0]
	for r in 6:
		stones.append_array([Vector2(-20, rows[r]), Vector2(980, rows[r])])
		for i in 38:
			var x := -30.0 + i * 27.0 + 13.0 * (r % 2) + 5.0 * Kit.noise(r * 50 + i)
			stones.append_array([Vector2(x, rows[r]), Vector2(x - 3, rows[r + 1])])
			var kind := Kit.noise(r * 91 + i * 7)
			if kind > 0.66:
				stone_light.append_array([Vector2(x + 3, rows[r] + 5.2), Vector2(x + 22, rows[r] + 5.2)])
			elif kind < 0.3:
				stone_dark.append_array([Vector2(x + 3, rows[r] + 5.2), Vector2(x + 22, rows[r] + 5.2)])
	stones.append_array([Vector2(-20, 448), Vector2(980, 448)])

func info() -> Dictionary:
	return {"kind": "bonus", "title": "The tram is coming", "city": "porto_alegre", "seconds": 30}

func start() -> void:
	s.things = []
	s.fruit = []
	s.bits = []
	s.fx = []            # dust, rings, bursts, numbers: {k, x, y, t, n, size}
	s.wind_bits = []     # leaves, paper and fruit in the wind of the tram
	s.hold = 0
	s.shake = 0
	s.next = 0
	s.id = 0
	s.light = 0.03       # 0 to 1: how near the head light is
	s.beat = 0.6         # the wheels on the joints of the rail
	s.beats = 0
	s.thump = 99         # ticks since the last one
	s.ring = 99          # ticks since the last bell
	s.next_ring = 24
	s.phase = "play"     # play, go, late, pass, brake, cheer
	s.pt = 0
	s.won = false
	s.arm = 0.0          # the signal: 0 stop, 1 go
	s.arm_v = 0.0
	s.combo = 0
	s.combo_t = 0
	s.gust = 0.0
	s.cush = 0.0
	s.last_sofa = [-99, -99]
	s.tram = {"x": 1100.0, "from": 1000.0, "to": 700.0, "n": 60, "lean": 0.0, "lv": 0.0, "spin": 0.0, "v": 0.0}
	s.dog = {"st": "off", "t": 0, "x": 0.0, "y": 0.0, "z": 0.0, "dir": 1, "ear": 0.0, "ev": 0.0, "x0": 0.0, "y0": 0.0, "tx": 0.0, "ty": 0.0}
	s.scarf = []
	s.leap = []
	s.heroes[0].x = 190.0
	s.heroes[0].y = 446.0
	if s.players > 1:
		s.heroes[1].x = 850.0
		s.heroes[1].y = 440.0
	for h in s.heroes:
		var chain := []
		for i in 6:
			chain.append(_neck(h) + Vector2(-h.dir * 8.0 * i, i * 5.0))
		s.scarf.append(chain)
		s.leap.append(h.y)
	for x in ([350.0, 428.0, 506.0, 650.0] if s.players == 1 else [330.0, 408.0, 486.0, 620.0, 698.0]):
		_thing("barrel", x, "stand")
	s.things[2].z = 90.0   # one of them has only just come down

func _thing(kind: String, x: float, st: String) -> Dictionary:
	s.id += 1
	var hard: int = {"barrel": 2, "sofa": 9 if s.players == 1 else 15, "cart": 4 if s.players == 1 else 7}[kind]
	var k := {"k": kind, "id": s.id, "x": x, "y": LINE_Y + rand_float(-4, 4), "z": 0.0, "vx": 0.0, "vy": 0.0, "vz": 0.0, "st": st, "t": 0, "a": 0.0, "va": 0.0,
		"hp": float(hard), "max": float(hard), "white": 0, "lean": 0.0, "lv": 0.0, "sq": 99, "lie": false, "done": false, "by": 0, "chain": 0, "to": 0.0, "full": 1.0, "push": 0}
	s.things.append(k)
	return k

# ---------------------------------------------------------------- one tick

func tick(inputs: Array) -> void:
	for f in s.fx:
		f.t += 1
	s.fx = s.fx.filter(func(f): return f.t < 48)
	s.shake = maxi(s.shake - 1, 0)
	_approach()
	_scarves()
	_dog()
	if s.hold > 0:
		s.hold -= 1
		return
	s.pt += 1
	s.combo_t = maxi(s.combo_t - 1, 0)
	if s.combo_t == 0:
		s.combo = 0
	if s.phase == "play":
		for i in s.players:
			Hero.step(s.heroes[i], inputs[i])
		while s.next < COMING.size() and s.t >= COMING[s.next][0]:
			_send(COMING[s.next])
			s.next += 1
		_lean_on()
		_hits()
		if s.t >= ARRIVE - 54:
			_turn("late")
		elif s.next == COMING.size() and _left() == 0:
			_turn("go")
	else:
		_last_act()
	_move_things()
	_move_fruit()
	_move_bits()

func _turn(phase: String) -> void:
	s.phase = phase
	s.pt = 0
	for i in s.players:
		s.leap[i] = s.heroes[i].y
	if phase == "go":
		s.won = true
		var spare: int = maxi(ARRIVE - int(s.t), 0) / 6 * 5
		for i in s.players:
			s.score[i] += spare / s.players
		play("clunk")
		_fx("number", 868, 200, spare)
	elif phase == "cheer":
		for h in s.heroes:
			Hero.cheer(h)
		play("party")
		_fx("shout", 480, 190, 1 if s.won else 0)
		if s.won:
			for i in s.players:
				s.score[i] += 1000 / s.players

func _left() -> int:
	var n := 0
	for k in s.things:
		n += int(not k.done)
	for o in s.fruit:
		n += int(not o.done)
	return n

## Light, bell, wheels on the joints: everything that says "nearer".
func _approach() -> void:
	s.thump += 1
	s.ring += 1
	var u: float = clampf(float(s.t) / ARRIVE, 0.0, 1.0)
	var want := 0.03 + 0.97 * pow(u, 1.9)
	if s.phase == "go":
		want = maxf(want, 0.4 + 0.6 * Kit.span(s.pt, 0, 60))
	elif s.phase in ["pass", "cheer"] and s.won:
		want = 0.0
	s.light = lerpf(s.light, want, 0.06)
	s.arm_v += ((1.0 if s.won else 0.0) - s.arm) * 0.09
	s.arm_v *= 0.8
	s.arm += s.arm_v
	if s.phase == "cheer":
		return
	s.beat += lerpf(0.011, 0.058, s.light)
	if s.beat >= 1.0:
		s.beat -= 1.0
		s.beats += 1
		s.thump = 0
		play("beat%d" % (0 if s.light < 0.25 else 1 if s.light < 0.6 else 2))
	s.next_ring -= 1
	if s.next_ring <= 0 and s.phase != "brake":
		s.next_ring = int(lerpf(250.0, 34.0, s.light)) if s.phase != "go" else 22
		s.ring = 0
		play("bell%d" % (0 if s.light < 0.2 else 1 if s.light < 0.55 else 2))

func _tremble() -> float:
	return s.light * (1.0 if s.phase != "cheer" else 0.0)

## How high a loose thing is thrown by the last beat of the wheels.
func _jolt(n: int) -> float:
	var t: float = s.thump - 2.0 * Kit.noise(n + 7)
	return Kit.swell(t / 13.0) * (1.0 + 10.0 * s.light) * (0.5 + 0.6 * Kit.noise(n)) if t > 0.0 and t < 13.0 else 0.0

func _fx(kind: String, x: float, y: float, n := 0, size := 40.0) -> void:
	s.fx.append({"k": kind, "x": x, "y": y, "t": 0, "n": n, "size": size})

# ---------------------------------------------------------------- what comes down the line

func _send(plan: Array) -> void:
	if plan[3] and s.players == 1:
		return
	var k := _thing(plan[1], 1010.0, "come")
	k.to = plan[2]
	k.lie = plan[1] == "barrel"
	k.vx = {"barrel": -6.6, "sofa": -9.5, "cart": -8.2}[plan[1]]
	k.x = 960.0 - k.vx * 34.0   # its shadow is here half a second before it
	k.seen = false
	if plan[1] == "sofa":
		s.dog.st = "sleep"
		s.dog.t = 0

func _half(k: Dictionary) -> float:
	return {"barrel": 36.0, "sofa": 90.0, "cart": 68.0}[k.k]

func _move_things() -> void:
	for k in s.things:
		k.t += 1
		k.white = maxi(k.white - 1, 0)
		k.sq += 1
		k.push = maxi(k.push - 1, 0)
		k.lv -= k.lean * 0.16
		k.lv *= 0.88
		k.lean += k.lv
		match k.st:
			"stand":
				_fall(k)
				k.x = clampf(k.x + k.vx, 50.0, 910.0)
				k.vx *= 0.8
				if k.k == "sofa":
					k.y = lerpf(k.y, LINE_Y - 44.0 * (1.0 - k.hp / k.max), 0.2)
			"come":
				_come(k)
			"roll":
				_roll(k)
			"fly":   # the somersault of the sofa
				k.x = clampf(k.x + k.vx, 120.0, 840.0)
				k.y = lerpf(k.y, WALL_Y, 0.1)
				k.z += k.vz
				k.vz -= 0.46
				k.a = k.by_dir * TAU * Kit.ease_io(Kit.span(k.t, 0, 40))
				if k.z <= 0.0 and k.vz < 0.0:
					k.z = 0.0
					k.a = 0.0
					k.y = WALL_Y
					k.st = "rest"
					k.t = 0
					k.sq = 0
					s.shake = 10
					play("thud")
					play("boing")
					_fx("dust", k.x - 60, k.y, 3, 60)
					_fx("dust", k.x + 60, k.y, 8, 60)
			"rest":
				if k.k == "sofa" and s.cush > 0.0:
					s.cush = maxf(s.cush - 7.0, 0.0) if k.t > 14 else s.cush
					if s.cush == 0.0:
						k.sq = 0
						play("puff")
						_fx("dust", k.x + 32, k.y - 34, 5, 24)
	s.things = s.things.filter(func(k): return k.st != "gone")

func _fall(k: Dictionary) -> void:
	if k.z > 0.0:
		k.vz -= 0.9
		k.z += k.vz
		if k.z <= 0.0:
			k.z = 0.0
			k.vz = 0.0
			k.sq = 0
			play("thud")
			_fx("dust", k.x, k.y, k.id, 34)

func _come(k: Dictionary) -> void:
	var stop: float = k.to
	for other in s.things:   # it pushes light things in front of it, and stops at heavy ones
		if other.id == k.id or other.done or other.st != "stand" or other.x > k.x:
			continue
		var room := _half(k) + _half(other)
		if other.k == "barrel" and k.k != "barrel":
			if k.x - other.x < room:
				if k.vx < -2.0 and other.lv == 0.0:
					play("knock")
				other.x = maxf(k.x - room, 50.0)
				other.lv = -0.05
		else:
			stop = maxf(stop, other.x + room)
	k.x += k.vx
	k.a += k.vx / 36.0
	if not k.seen and k.x < 990.0:
		k.seen = true
		play({"barrel": "rumble", "sofa": "slide", "cart": "rumble"}[k.k])
	var far: float = k.x - stop
	if k.k == "sofa":
		k.vx = -clampf(far * 0.045, 0.7, 9.5)
		k.lv += 0.004 * sin(k.t * 0.5)
		if k.t % 5 == 0 and k.x < 960.0:
			_fx("dust", k.x + 80, k.y, k.t, 26)
	elif k.k == "barrel":
		k.vx = -clampf(far * 0.05, 1.0, 6.6)
		k.z = absf(sin(k.x * 0.045)) * 7.0 * minf(-k.vx / 6.0, 1.0)
	else:
		k.lean = 0.05 * sin(k.t * 0.45)
	for h in s.heroes:
		if absf(h.y - k.y) < 24.0 and absf(h.x - k.x) < _half(k) + 4.0 and h.z < 46.0 and k.vx < -2.0:
			if Hero.hurt(h, 0, k.x) == "hit":
				play("ouch")
				s.hold = 3
				_fx("burst", (h.x + k.x) * 0.5, h.y - 70, 4, 34)
	if far <= 1.0:
		k.x = stop
		k.st = "stand"
		k.vx = 0.0
		k.z = 0.0
		if k.k == "cart":   # the wheel is caught in the rail
			_spill(k)
		else:
			k.sq = 0
			k.lv = -0.05
			play("knock")

func _spill(k: Dictionary) -> void:
	k.lv = -0.17
	k.full = 0.0
	s.hold = 4
	s.shake = 14
	play("crash")
	play("spill")
	_fx("burst", k.x - 60, k.y - 70, 11, 60)
	_fx("dust", k.x - 40, k.y, 12, 60)
	for i in (13 if s.players == 1 else 20):
		s.fruit.append({"x": k.x + rand_float(-50, 20), "y": LINE_Y + rand_float(-9, 9), "z": rand_float(70, 115), "vx": -rand_float(0.6, 8.4), "vy": rand_float(-0.7, 0.7),
			"vz": rand_float(2.0, 8.5), "a": rand_float(0, 6), "n": i, "done": false, "rest": false})

func _roll(k: Dictionary) -> void:
	k.x += k.vx
	k.y += k.vy
	k.vy *= 1.03
	k.a += k.vx / 36.0
	k.vz -= 0.7
	k.z += k.vz
	if k.z <= 0.0:
		k.z = 0.0
		if k.vz < -2.5:
			k.sq = 0
			play("knock")
			_fx("dust", k.x, k.y, k.id + k.t, 24)
		k.vz = -k.vz * 0.45 if k.vz < -1.5 else 0.0
	if not k.done:
		for other in s.things:   # bowling
			if other.id != k.id and not other.done and other.k == "barrel" and other.st in ["stand", "come"] and absf(other.x - k.x) < 62.0 and absf(other.y - k.y) < 26.0:
				_launch(other, 1.0 if k.vx > 0.0 else -1.0, -1.0 if k.vy > 0.0 else 1.0, k.by, k.chain + 1)
		if absf(k.y - LINE_Y) > HALF_TRACK or k.x < -50.0 or k.x > 1010.0:
			k.done = true
	if k.y <= WALL_Y and k.vy < 0.0:
		_shatter(k, 6, 40.0)
		play("crash")
		k.st = "gone"
	elif k.y > 640.0 or k.x < -60.0 or k.x > 1020.0:
		k.done = true
		k.st = "gone"

func _shatter(k: Dictionary, many: int, high: float) -> void:
	_fx("dust", k.x, k.y, k.id, 44)
	for i in many:
		_bit("plank", k.x + rand_float(-20, 20), k.y + rand_float(0, 6), rand_float(10, high), rand_float(-3, 3) + k.vx * 0.3, rand_float(3, 7), rand_float(22, 46), i)

func _bit(kind: String, x: float, y: float, z: float, vx: float, vz: float, long: float, n: int) -> void:
	s.bits.append({"k": kind, "x": x, "y": y, "z": z, "vx": vx, "vz": vz, "a": rand_float(0, 6) if kind == "plank" else 0.0, "va": rand_float(-0.35, 0.35), "t": 0, "long": long, "n": n})

func _move_bits() -> void:
	for b in s.bits:
		b.t += 1
		b.x += b.vx
		if b.k == "roof":   # it comes down like a leaf
			b.vz = maxf(b.vz - 0.35, -1.5)
			b.z = maxf(b.z + b.vz, 0.0)
			b.a = 0.3 * sin(b.t * 0.12) if b.z > 0.0 else b.a * 0.7
			b.vx = 1.6 * cos(b.t * 0.12) if b.z > 0.0 else 0.0
			b.y = lerpf(b.y, WALL_Y, 0.05)
			continue
		if b.k == "wheel":
			b.a += b.vx / 31.0
			b.y = minf(b.y + 0.9, 500.0)
		else:
			b.a += b.va
		b.vz -= 0.55
		b.z += b.vz
		if b.z < 4.0 and b.vz < 0.0:
			b.z = 4.0
			b.vz *= -0.42
			if b.k != "wheel":
				b.vx *= 0.6
				b.va *= 0.5
	s.bits = s.bits.filter(func(b): return b.t < (64 if b.k == "plank" else 190) and b.x > -60.0 and b.x < 1020.0)

func _move_fruit() -> void:
	for o in s.fruit:
		if o.rest:
			continue
		o.x += o.vx
		o.y += o.vy
		o.z += o.vz
		o.vz -= 0.6
		o.a += o.vx / 11.0
		if o.z <= 0.0:
			o.z = 0.0
			o.vz = -o.vz * 0.5 if o.vz < -1.8 else 0.0
			o.vx *= 0.93
			o.vy *= 0.93 if not o.done else 0.99
		if not o.done:   # the grooves of the rails keep it
			if o.y < LINE_Y - 24.0 or o.y > LINE_Y + 24.0:
				o.y = clampf(o.y, LINE_Y - 24.0, LINE_Y + 24.0)
				o.vy *= -0.5
			if o.x < 60.0 or o.x > 900.0:
				o.x = clampf(o.x, 60.0, 900.0)
				o.vx *= -0.6
		elif o.y < WALL_Y - 4.0:
			o.y = WALL_Y - 4.0
			o.vy = 0.0
			o.vx *= 0.7
			o.rest = o.z == 0.0
	s.fruit = s.fruit.filter(func(o): return o.y < 580.0 and o.x > -40.0 and o.x < 1000.0)

# ---------------------------------------------------------------- blows and shoulders

func _hits() -> void:
	for h in s.heroes:
		var blow: Dictionary = Hero.blow(h)
		for k in s.things:
			if k.done or not k.st in ["stand", "come"] or blow.is_empty():
				continue
			if Hero.touches(h, k, k.x, k.y, _half(k), k.z, k.z + 96.0) != "":
				_strike(h, k, blow)
				break
		for o in s.fruit:   # walk through them, or sweep them all away with one kick
			if o.done or o.z > 60.0:
				continue
			var swept: bool = not blow.is_empty() and Hero.touches(h, o, o.x, o.y, 10.0, o.z, o.z + 80.0) != ""
			if swept or absf(o.x - h.x) < 24.0 and absf(o.y - h.y) < 15.0 and h.z < 20.0 and o.z < 20.0:
				_kick_fruit(h, o, swept)

func _strike(h: Dictionary, k: Dictionary, blow: Dictionary) -> void:
	var dir: float = h.dir
	var hard := 1.0 if blow.kind == "punch" else 2.0
	var side := -1.0 if h.y >= k.y - 6.0 else 1.0   # away from the hero: to the pavement or to the front
	if k.st == "come":   # caught on the way: it goes at once
		if k.k == "barrel":
			hard = 9.0
		else:
			return
	k.white = 5
	k.sq = 0
	s.hold = 3
	s.shake = 6
	_fx("burst", k.x - dir * _half(k) * 0.6, k.y - blow.z, k.id, 26.0 + 8.0 * hard)
	if k.k == "sofa":
		s.last_sofa[h.slot] = s.t
		if s.players > 1 and s.t - s.last_sofa[1 - h.slot] < 26:   # together
			hard *= 2.0
			s.hold = 4
			_fx("ring", k.x, k.y, 0, 130)
		play("boing")
		k.vx = dir * 3.0
		k.lv += dir * 0.035 * hard
		_fx("dust", k.x + dir * 70.0, k.y, s.t, 34)
		if s.dog.st in ["sleep", "ride"]:
			s.dog.st = "ride"
			s.dog.t = 0
			s.dog.z = maxf(s.dog.z, 1.0)
			s.dog.vz = 4.0 + hard
	k.hp -= hard
	if k.hp > 0.0:
		play("knock")
		k.vx = dir * (3.0 if k.k == "sofa" else 1.6)
		k.lv += dir * (0.07 if k.k != "sofa" else 0.0)
		return
	s.hold = 5
	s.shake = 10
	_points(h.slot, {"barrel": 100, "sofa": 500, "cart": 300}[k.k], k.x, k.y - 90.0)
	match k.k:
		"barrel":
			s.score[h.slot] -= 100
			s.fx.pop_back()
			_launch(k, dir, -side, h.slot, 1)
		"sofa":
			_flip(k, dir)
		"cart":
			play("crash")
			_shatter(k, 9, 80.0)
			_bit("wheel", k.x, k.y + 4.0, 20.0, dir * 5.5, 5.0, 0.0, 0)
			_bit("roof", k.x, k.y, 20.0, 0.0, 9.0, 0.0, 0)
			k.done = true
			k.st = "gone"

func _launch(k: Dictionary, dir: float, side: float, who: int, chain: int) -> void:
	k.st = "roll"
	k.t = 0
	k.lie = true
	k.white = 5
	k.vx = dir * 8.0
	k.vy = -side * 1.5
	k.vz = 5.0
	k.by = who
	k.chain = chain
	s.hold = 4 if chain == 1 else 3
	s.shake = 8
	play("strike%d" % mini(chain, 3))
	_fx("burst", k.x, k.y - 50, k.id, 46)
	_points(who, 100 * chain, k.x, k.y - 96.0)

func _flip(k: Dictionary, dir: float) -> void:
	k.done = true
	k.st = "fly"
	k.t = 0
	k.by_dir = dir
	k.vx = dir * 1.6
	k.vz = 9.6
	k.white = 6
	s.cush = 170.0
	play("strike3")
	_fx("ring", k.x, k.y, 0, 170)
	if s.dog.st in ["sleep", "ride"]:
		_dog_leap(k)

func _dog_leap(k: Dictionary) -> void:
	var d: Dictionary = s.dog
	d.st = "leap"
	d.t = 0
	d.x0 = k.x - 8.0
	d.y0 = k.y
	d.z0 = 34.0 + d.z
	d.tx = clampf(k.x - 150.0, 90.0, 800.0)
	d.ty = 478.0
	d.dir = -1
	play("bark")

func _kick_fruit(h: Dictionary, o: Dictionary, swept: bool) -> void:
	o.done = true
	var side := -1.0 if h.y >= o.y - 3.0 else 1.0
	o.vx = h.dir * (rand_float(3, 7) if swept else rand_float(2, 4.5))
	o.vy = side * rand_float(1.6, 2.6)
	o.vz = rand_float(6, 9) if swept else rand_float(4, 6)
	s.combo = mini(s.combo + 1, 10)
	s.combo_t = 70
	s.shake = maxi(s.shake, 2)
	play("note%d" % (mini(s.combo, 6) - 1))
	_fx("pop", o.x, o.y - 10, o.n, 20)
	_points(h.slot, 10 * s.combo, o.x, o.y - 34.0)

func _points(who: int, n: int, x: float, y: float) -> void:
	s.score[who] += n
	_fx("number", x, y, n)

## Nobody walks through a sofa: he leans on it, and it gives way. Two shoulders are much more than twice one.
func _lean_on() -> void:
	for k in s.things:
		if k.done or k.st != "stand" or k.k == "barrel":
			continue
		var pushing := 0
		for h in s.heroes:
			if h.z > 30.0:
				continue
			var dx: float = h.x - k.x
			var dy: float = h.y - k.y
			var wide := _half(k) + 14.0
			if absf(dx) >= wide or absf(dy) >= 17.0:
				continue
			if wide - absf(dx) < (17.0 - absf(dy)) * 2.0:
				h.x = k.x + (wide if dx >= 0.0 else -wide)
			else:
				h.y = clampf(k.y + (17.0 if dy >= 0.0 else -17.0), Kit.Y_BACK, Kit.Y_FRONT)
			if h.st == "walk":
				pushing += 1
				k.by = h.slot
				k.dir_push = -signf(dx)
		if pushing > 0 and k.k == "sofa":
			k.hp -= 0.035 if pushing == 1 else 0.17
			k.push = 6
			if int(s.t) % 16 == 0:
				k.sq = 6
				play("slide" if pushing > 1 else "puff")
				_fx("dust", k.x + 70.0 * k.dir_push, k.y, s.t, 28)
			if s.dog.st == "sleep":
				s.dog.st = "ride"
			if k.hp <= 0.0:
				s.shake = 10
				_points(k.by, 500, k.x, k.y - 90.0)
				_flip(k, k.dir_push)

# ---------------------------------------------------------------- the last act

func _last_act() -> void:
	var pt: int = s.pt
	var tram: Dictionary = s.tram
	match s.phase:
		"go", "late":
			for i in s.players:
				_leap_off(s.heroes[i], i, pt - (10 if s.phase == "go" else 2) - i * 3)
			if s.phase == "late" and pt == 1:
				_dog_guard()
			if pt == (66 if s.phase == "go" else 54):
				_turn("pass" if s.phase == "go" else "brake")
				if s.won:
					tram.x = 1000.0
					play("pass")
					_gather_wind()
				else:
					tram.from = 1010.0
					tram.to = clampf(s.dog.tx + 58.0, 420.0, 850.0)
					tram.n = int(clampf((1010.0 - tram.to) / 5.0, 40, 74))
					tram.x = 1010.0
					play("squeal")
		"pass":
			tram.x -= SPEED
			tram.v = SPEED
			tram.spin -= SPEED / 29.0
			s.shake = 8
			for h in s.heroes:
				Hero.step(h, Kit.GUARD)
				h.dir = 1
				h.x = maxf(h.x - (1.0 if tram.x < h.x else 0.0) - (0.6 if tram.x + 900.0 < h.x else 0.0), 150.0)
				if pt % 7 == h.slot * 3 and tram.x < h.x:
					_fx("dust", h.x - 14, h.y, pt, 20)
			_blow_wind()
			if pt == 68:
				_turn("cheer")
		"brake":
			for h in s.heroes:
				Hero.step(h, Kit.GUARD if pt < tram.n else 0)
			if pt <= tram.n:
				var u := float(pt) / tram.n
				var x: float = tram.to + (tram.from - tram.to) * (1.0 - u) * (1.0 - u)
				tram.v = tram.x - x
				tram.x = x
				tram.lv -= 0.0011
				s.shake = 4
				if pt % 2 == 0:
					for w in [128.0, 236.0]:
						if tram.x + w < 990.0:
							_fx("sparks", tram.x + w - 26.0, LINE_Y + 20.0, pt + int(w), 40)
				if pt == tram.n:
					play("clunk")
					s.shake = 10
					_fx("dust", tram.x + 40, LINE_Y + 22, 5, 60)
			else:
				tram.v = 0.0
			if pt == tram.n + 62:
				_turn("cheer")
		"cheer":
			for h in s.heroes:
				Hero.step(h, 0)
			if s.won:
				tram.x -= SPEED
			_blow_wind()
	tram.lv -= tram.lean * 0.05
	tram.lv *= 0.86
	tram.lean += tram.lv

func _leap_off(h: Dictionary, i: int, t: int) -> void:
	var to := 472.0 - 8.0 * i
	if s.leap[i] >= 462.0 or t < 0:
		Hero.step(h, 0)
		if t >= 0:
			h.dir = 1
		return
	if t == 0:
		play("puff")
		_fx("dust", h.x, h.y, 2, 30)
	if t <= 32:
		h.st = "jump"
		h.air = -1
		h.dir = 1
		h.t = int(Hero.JUMP_TICKS * t / 32.0)
		h.z = Hero.JUMP_HIGH * Kit.swell(t / 32.0)
		h.y = lerpf(s.leap[i], to, Kit.ease_io(t / 32.0))
		if t == 32:
			h.st = "idle"
			h.t = 0
			h.z = 0.0
			_fx("dust", h.x, h.y, 6, 40)
			play("thud")
	else:
		Hero.step(h, Kit.GUARD if t > 38 else 0)

func _gather_wind() -> void:
	for i in 16:
		s.wind_bits.append({"k": "leaf" if i % 4 != 0 else "paper", "x": 900.0 - i * 52.0 + rand_float(-20, 20), "y": rand_float(446, 500), "z": 0.0, "vx": 0.0, "vz": 0.0,
			"a": rand_float(0, 6), "va": rand_float(-0.2, 0.2), "n": i, "on": false})
	for i in 9:
		s.wind_bits.append({"k": "fruit", "x": 860.0 - i * 88.0 + rand_float(-20, 20), "y": rand_float(448, 462), "z": 0.0, "vx": 0.0, "vz": 0.0, "a": rand_float(0, 6), "va": 0.2, "n": i, "on": false})

## When the car passes, it takes them along; behind it they turn and come down.
func _blow_wind() -> void:
	var nose: float = s.tram.x
	for b in s.wind_bits:
		if not b.on:
			if nose < b.x + 30.0 and s.won:
				b.on = true
				b.vx = -rand_float(4, 11)
				b.vz = rand_float(4, 9.5)
			continue
		b.x += b.vx
		b.z += b.vz
		b.a += b.va
		var heavy: bool = b.k == "fruit"
		b.vz -= 0.36 if heavy else 0.13
		b.vz = maxf(b.vz, -9.0 if heavy else -1.6)
		b.vx *= 0.985 if heavy else 0.965
		if not heavy and b.z > 0.0:
			b.vx += 0.25 * sin(b.a * 1.3 + b.n)
		if b.z <= 0.0:
			b.z = 0.0
			b.vz = -b.vz * 0.5 if heavy and b.vz < -2.0 else 0.0
			b.vx *= 0.9
			b.va *= 0.8
	s.wind_bits = s.wind_bits.filter(func(b): return b.x > -40.0)

# ---------------------------------------------------------------- the dog and the scarves

func _dog_guard() -> void:
	var edge := 0.0
	for k in s.things:
		if not k.done:
			edge = maxf(edge, k.x + _half(k))
	for o in s.fruit:
		if not o.done:
			edge = maxf(edge, o.x + 12.0)
	var d: Dictionary = s.dog
	var goal := clampf(edge + 40.0, 200.0, 760.0)
	if d.st in ["sleep", "ride"]:
		for k in s.things:
			if k.k == "sofa":
				_dog_leap(k)
	d.guard = true
	d.tx = goal
	d.ty = LINE_Y + 14.0
	if d.st != "leap":
		d.st = "run"
		d.t = 0
	else:
		d.dir = 1
	play("bark")

func _dog() -> void:
	var d: Dictionary = s.dog
	d.t += 1
	var wind: float = s.gust
	d.ev += ((wind if d.dir > 0 else -wind) - d.ear) * 0.22 + 0.05 * wind * sin(s.t * 0.9)
	d.ev *= 0.78
	d.ear += d.ev
	match d.st:
		"sleep", "ride":
			if d.z > 0.0:
				d.vz -= 0.6
				d.z = maxf(d.z + d.vz, 0.0)
		"leap":
			var u := Kit.span(d.t, 0, 30)
			d.x = lerpf(d.x0, d.tx, u)
			d.y = lerpf(d.y0, d.ty, u)
			d.z = lerpf(d.z0, 0.0, u) + 70.0 * Kit.swell(u)
			d.ev -= 0.02 * d.dir
			if d.t == 30:
				_fx("dust", d.x, d.y, 4, 26)
				d.st = "run"
				d.t = 0
				if not d.get("guard", false):
					d.tx = HOME.x
					d.ty = HOME.y
		"run":
			var way := Vector2(d.tx - d.x, d.ty - d.y)
			if way.length() < 10.0:
				d.x = d.tx
				d.y = d.ty
				d.dir = 1
				d.st = "bark" if d.get("guard", false) else "sit"
				d.t = 0
			else:
				var go := way.normalized() * minf(9.0 if d.get("guard", false) else 5.0, 2.0 + d.t * 0.5)
				d.x += go.x
				d.y += go.y
				if absf(go.x) > 0.5:
					d.dir = 1 if go.x > 0.0 else -1
				if int(d.t) % 9 == 0:
					_fx("dust", d.x - d.dir * 20, d.y, d.t, 14)
		"sit":
			if s.phase == "pass":
				d.st = "brace"
				d.t = 0
			elif s.ring == 0 and s.light > 0.3:
				d.st = "bark"
				d.t = 0
				play("bark")
		"bark":
			if not d.get("guard", false):
				if d.t > 28:
					d.st = "sit"
					d.t = 0
			elif s.phase == "brake" and s.pt > s.tram.n + 14:
				d.st = "lick"
				d.t = 0
				play("puff")
			elif int(d.t) % 30 == 2:
				play("bark")
	if s.phase == "cheer" and s.pt == 6 and d.st != "off":
		d.st = "hop"
		d.t = 0
	if s.phase == "cheer" and s.pt in [14, 50, 90] and d.st != "off":
		play("bark")

func _neck(h: Dictionary) -> Vector2:
	var p := Vector2(0, 146)
	match h.st:
		"punch":
			p.x += 10.0 * Kit.swell(Kit.span(h.t, 3, 13))
		"kick":
			p.x -= 20.0 * Kit.swell(Kit.span(h.t, 3, 26))
		"guard":
			p += Vector2(-3, -9)
		"hurt":
			p.x -= 24.0 * Kit.swell(Kit.span(h.t, 0, 15))
		"walk":
			p += Vector2(4, 2)
		"cheer":
			p.y += 12.0 * absf(sin(h.t * 0.13))
	return Vector2(h.x + h.dir * p.x, h.y - h.z - p.y)

func _scarves() -> void:
	var want := 0.0
	if s.phase == "pass":
		want = 1.0 if s.tram.x < 760.0 else 0.35
	elif s.phase == "brake":
		want = 0.5 * clampf(s.tram.v / 8.0, 0.0, 1.0)
	elif s.phase in ["go", "late"]:
		want = 0.25 * Kit.span(s.pt, 30, 66)
	s.gust = lerpf(s.gust, want, 0.2)
	for i in s.players:
		var h: Dictionary = s.heroes[i]
		var chain: Array = s.scarf[i]
		var g: float = s.gust
		var sway := sin(s.t * (0.08 + 0.7 * g) + i * 2.0)
		var before: Vector2 = chain[0]
		var neck := _neck(h) + Vector2(-h.dir * 10.0, 2.0)
		var drag := (neck - before) * -0.5
		Ink.follow(chain, neck, 10.0, Vector2(-g * 9.0 - h.dir * 0.8 * (1.0 - g), 2.6 * (1.0 - g) + sway * (0.5 + 4.0 * g)) + drag, 0.2)

# ---------------------------------------------------------------- the simple player

func bot(p: int) -> int:
	if s.phase != "play":
		return 0
	var h: Dictionary = s.heroes[p]
	var other: Dictionary = s.heroes[1 - p] if s.players > 1 else {}
	var best := {}
	var near := INF
	for k in s.things:
		if k.done or k.st != "stand" and k.st != "come" or k.x > 930.0:
			continue
		if k.st == "come":
			if k.k == "barrel" and absf(k.y - h.y) < 30.0 and absf(k.x - h.x) < 175.0:
				if h.dir != (1 if k.x > h.x else -1):
					return Kit.RIGHT if k.x > h.x else Kit.LEFT
				return Kit.KICK if int(s.t) % 9 == 0 else 0
			if absf(k.y - h.y) < 40.0 and k.x - h.x < 330.0 and k.x > h.x - 40.0:   # out of the way
				return Kit.DOWN | Kit.LEFT
			continue
		var far: float = absf(k.x - h.x)
		if k.k == "sofa":
			far -= 90.0
		elif not other.is_empty() and absf(k.x - other.x) + 30.0 < far:
			far += 420.0
		if far < near:
			near = far
			best = k
	for o in s.fruit:
		if o.done or o.z > 8.0 or absf(o.vx) > 2.5:
			continue
		var far: float = absf(o.x - h.x) + absf(o.y - h.y) * 1.4 + 30.0
		if not other.is_empty() and absf(o.x - other.x) + 20.0 < absf(o.x - h.x):
			far += 260.0
		if far < near:
			near = far
			best = o
	if best.is_empty():   # nothing yet: near the middle, out of the line
		var rest := 330.0 if p == 0 else 700.0
		return (Kit.RIGHT if rest > h.x else Kit.LEFT) if absf(rest - h.x) > 20.0 else Kit.DOWN if h.y < 455.0 else 0
	var fruit := not best.has("k")
	var side := -1.0 if h.x < best.x else 1.0
	if not fruit and best.k == "sofa" and s.players > 1:
		side = -1.0 if p == 0 else 1.0
	var goal := Vector2(best.x + side * (0.0 if fruit else _half(best) + 62.0), best.y + (2.0 if fruit else 7.0))
	var dx := goal.x - h.x
	var dy := goal.y - h.y
	for k in s.things:   # around the sofa and the cart, not through them
		if not k.done and k.st == "stand" and k.k != "barrel" and (k.x - h.x) * (k.x - goal.x) < 0.0 and h.y < k.y + 26.0:
			dy = 30.0
			if absf(k.x - h.x) < _half(k) + 30.0:
				dx = 0.0
	if fruit and absf(dx) < 150.0 and absf(dx) > 60.0 and absf(dy) < 20.0 and h.dir == int(signf(dx)) and Kit.noise(best.n + p) > 0.55 and int(s.t) % 11 == 0:
		return Kit.KICK
	var out := 0
	if absf(dx) > 9.0:
		out |= Kit.RIGHT if dx > 0.0 else Kit.LEFT
	if absf(dy) > 8.0:
		out |= Kit.DOWN if dy > 0.0 else Kit.UP
	if out == 0 and not fruit:
		if h.dir != -int(side):
			return Kit.RIGHT if side < 0.0 else Kit.LEFT
		var beat := int(s.t) + p * 5
		if beat % 13 == 0:
			return Kit.KICK if int(best.id + beat / 13) % 3 != 0 else Kit.PUNCH
	return out

func finished() -> bool:
	return s.phase == "cheer" and s.pt >= ENDING
