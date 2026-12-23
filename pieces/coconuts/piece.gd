extends "res://kit/piece.gd"
## COCONUTS. The sea wind has covered the avenue with sand and shakes the two palms: hit every coconut before it touches the sand.
##
## STORYBOARD (seconds of the stage)
##  0.0  Calm sunset. On the left palm one brown coconut already trembles on its stem; a small shadow waits on the sand.
##  0.6  The stem frays, gives way a little, holds its breath, snaps. The palm, lighter, springs up. The nut grows as it comes to us,
##       its shadow grows and slides with the wind. Player 1 is two steps away.
##  1.7  First hit: 3 ticks of stillness, white flash, a crack full of light; then two bowls of white meat fly apart and between
##       them the water opens: crown, tongues, drops. The drops wet the sand. Each hit in a chain is one note higher.
##  0-6  Step one: one nut at a time. 6-11 Step two: the wind pushes them far, first the golden one (x5). 11-17 Step three: faster.
##       A nut that is missed digs a hole in the sand and stays there, half buried. The multiplier under the score breaks and falls.
##  17   The storm. The left palm is bent back like a bow, all its stems shaking... and lets go: a volley. Then the right one. Then both.
##  22   Silence. Only the big green coconut is left, which has been growing on the right palm since the start. It drags the crown down,
##       the stem frays... the palm whips up, and the giant turns in the air over the middle of the sand.
##  24   Three blows keep it in the air. The third cuts its top off: it lands upright, the water rises in a fountain and rains on
##       everybody, a rainbow, a straw falls in, a paper parasol opens, the heroes cheer to a baiao. 3 s.
##
## HITS  punch or kick 100, jump kick 200, golden x5, chain x1 to x5 (one step each five hits). Each blow on the giant 500, the last 2000.
## A nut on the head of a hero who does nothing: bonk, he staggers, and the nut bounces off for a second chance.
const Palm := preload("res://pieces/coconuts/palm.gd")
const Nut := preload("res://pieces/coconuts/nut.gd")
const Sand := preload("res://pieces/coconuts/sand.gd")

const STEP_2 := 350
const STEP_3 := 690
const STORM := 1015
const HUSH := 1335
const LET_GO := 1402       # the giant leaves the palm
const LATEST := 1590       # it opens by itself at the latest
const ENDING := 168
const SIZE := 25.0         # radius of a coconut that arrives
const GIANT := 62.0
const SLOT := [Vector2(-25, 24), Vector2(24, 20), Vector2(-6, 34), Vector2(14, 34), Vector2(-40, 12), Vector2(38, 8), Vector2(-20, 40), Vector2(28, 40), Vector2(4, 44)]
const VOLLEYS := [[1085, 0], [1165, 1], [1250, 0], [1250, 1]]   # clock when a palm lets go

var palm := Palm.new()     # brushes with constant shapes, no state
var nut := Nut.new()
var sand := Sand.new()

func info() -> Dictionary:
	return {"kind": "bonus", "title": "Coconuts", "city": "fortaleza", "seconds": 30}

# ---------------------------------------------------------------- the plan: every fall is decided at the start, so that each one can be reached

func start() -> void:
	s.c = 0            # the clock of the stage: stands still while a hit holds
	s.hold = 0
	s.shake = 0
	s.chain = 0
	s.badge = {"n": 1, "t": 99, "lost": -1}
	s.nuts = []
	s.bits = []        # half coconuts, the lid
	s.water = []
	s.puffs = []
	s.wet = []
	s.stuck = []       # missed ones, half buried
	s.pops = []
	s.leaves = []
	s.wind = 0.2
	s.blown = 0.0      # how far the wind has travelled
	s.ids = 0
	s.palms = []
	for i in 2:
		s.palms.append({"b": 0.0, "bv": 0.0, "dip": 0.0, "dv": 0.0, "w": [0.2, 0.2, 0.2, 0.2, 0.2, 0.2, 0.2, 0.2, 0.2, 0.2], "slot": 0, "tug": 0.0})
	s.big = {"st": "hang", "t": 0, "x": 0.0, "y": 446.0, "z": 0.0, "x0": 0.0, "x1": 480.0, "z0": 0.0, "v0": 6.0, "fall": 74, "hits": 0, "a": 0.0, "va": 0.0,
		"sq": 0.0, "sv": 0.0, "lean": 0.0, "by": -1, "flash": 0}
	s.plan = []
	_make_plan()

## The wind at a moment of the stage: -1 to 1.
func _blow(c: int) -> float:
	if c < 170:
		return 0.3
	if c < STEP_2:
		return -0.35
	if c < 530:
		return 0.75
	if c < STEP_3:
		return -0.8
	if c < 805:
		return 1.0
	if c < 915:
		return -1.0
	if c < STORM:
		return 1.0
	if c < HUSH:
		return 0.9 * sin((c - STORM) * 0.045)
	return 0.12

func _make_plan() -> void:
	var many: int = s.players
	var runs := []     # where each player must have been, and when
	for i in many:
		runs.append({"x": 300.0 if i == 0 else 660.0, "y": 430.0, "at": 40})
	var land := 100
	var k := 0
	while land < STORM + 25:
		var level := 0 if land < STEP_2 else 1 if land < STEP_3 else 2
		var run: Dictionary = runs[k % many]
		var other: Dictionary = runs[(k + 1) % many]
		var d := _blow(land - 40)
		var best := {}
		var best_far := 9999.0
		for tries in 14:
			var from := rand_int(0, 1)
			var x := 0.0
			if d > 0.0:
				x = rand_float(225, 540) if from == 0 else rand_float(735, 885)
			else:
				x = rand_float(60, 150) if from == 0 else rand_float(330, 640)
			if level == 0 and absf(x - (180.0 if from == 0 else 697.0)) > 240.0:
				continue
			var far := absf(x - float(run.x))
			var too_near: bool = many > 1 and absf(x - float(other.x)) < 150.0
			var worth := far + (400.0 if far < 80.0 else 0.0) + (260.0 if too_near else 0.0) + rand_float(0, 160)
			if best.is_empty() or worth < best_far:
				best_far = worth
				best = {"palm": from, "x": x}
		if k == 0:
			best = {"palm": 0, "x": 392.0}
		var need := int(maxf(absf(float(best.x) - float(run.x)) - 40.0, 0.0) / 3.3) + 24
		land = maxi(land, int(run.at) + need)
		var y := clampf(float(run.y) + rand_float(-34, 34), 404.0, 466.0)
		var fall: int = [66, 62, 56][level]
		s.plan.append({"at": land - fall - 42, "shake": 42, "fall": fall, "palm": best.palm, "x": best.x, "y": y, "gold": k % 7 == 5, "run": k % many, "v0": 0.0})
		run.x = best.x
		run.y = y
		run.at = land
		land += ([78, 52, 38] if many > 1 else [86, 74, 62])[level] + rand_int(-3, 3)
		k += 1
	# the storm: three volleys; the nuts of each one land in a line that a runner can follow, two or three together
	var lines := [[1085, 0, 0, 250.0, 92.0], [1165, 1, 1, 685.0, -92.0], [1250, 0, 0, 400.0, -78.0], [1250, 1, 1, 540.0, 78.0]]
	if many == 1:
		lines = [[1085, 0, 0, 270.0, 85.0], [1165, 1, 0, 510.0, 75.0], [1250, 1, 0, 600.0, -80.0]]
	for line in lines:
		for j in 3:
			var y := rand_float(414, 452)
			var n := 3 if j == 1 or line[0] > 1200 else 2
			for i in n:
				s.plan.append({"at": line[0] - 46 - i, "shake": 46 + i, "fall": 64 + j * 24 + i * 3, "palm": line[1], "x": line[3] + j * line[4] + (i - (n - 1) * 0.5) * 46.0,
					"y": y + (i % 2) * 14.0 - 7.0, "gold": j == 2 and i == 0 and line[0] > 1200, "run": line[2], "v0": 4.5 + 0.5 * i})
	s.plan.sort_custom(func(a, b): return a.at < b.at if a.at != b.at else a.x < b.x)

# ---------------------------------------------------------------- one tick

func tick(inputs: Array) -> void:
	for p in s.pops:
		p.t += 1
	s.pops = s.pops.filter(func(p): return p.t < 48)
	s.shake = maxi(s.shake - 1, 0)
	s.badge.t += 1
	if s.badge.lost >= 0:
		s.badge.lost += 1
	if s.hold > 0:
		s.hold -= 1
		if s.hold == 0:
			_split_struck()
		return
	s.c += 1
	var over: bool = s.big.st == "open"
	for i in s.players:
		Hero.step(s.heroes[i], _end_steps(i) if over else inputs[i])
	_weather()
	_palms()
	while not s.plan.is_empty() and s.plan[0].at <= s.c:
		_grow(s.plan.pop_front())
	_nuts()
	_big()
	_hits()
	_loose()

## The end: the heroes go to the two sides of the big coconut and cheer.
func _end_steps(i: int) -> int:
	var h: Dictionary = s.heroes[i]
	if h.st == "cheer":
		return 0
	var side := -1.0 if i == 0 else 1.0
	if s.players == 1:
		side = -1.0 if h.x < s.big.x else 1.0
	var goal: float = s.big.x + side * 128.0
	var out := 0
	if s.big.t < 48:
		if absf(goal - h.x) > 5.0:
			out |= Kit.RIGHT if goal > h.x else Kit.LEFT
		if absf(452.0 - h.y) > 4.0:
			out |= Kit.DOWN if h.y < 452.0 else Kit.UP
	if out == 0 and h.st in ["idle", "walk"] and s.big.t > 14:
		h.dir = -int(side)
		Hero.cheer(h)
	return out

func _weather() -> void:
	var goal := _blow(s.c)
	s.wind = lerpf(s.wind, goal, 0.05)
	s.blown += s.wind * 9.0
	if s.c in [STEP_2, 530, STEP_3, 805, 915]:
		play("gust")

func _palms() -> void:
	for i in 2:
		var p: Dictionary = s.palms[i]
		var goal: float = s.wind * 20.0 + 3.0 * sin(s.c * 0.045 + i * 2.0)
		var stiff := 0.026
		for v in VOLLEYS:
			if v[1] != i:
				continue
			var way := 1.0 if i == 0 else -1.0
			if s.c > v[0] - 58 and s.c < v[0]:   # pulled back like a bow, trembling
				goal = -way * (74.0 + 5.0 * sin(s.c * 1.3))
				stiff = 0.014
			elif s.c == v[0]:
				p.bv = way * 15.0
				play("whip")
				_leaves(i, 9)
			elif s.c > v[0] and s.c < v[0] + 10:
				goal = way * 60.0
		p.bv += (goal - p.b) * stiff - p.bv * 0.085
		p.b += p.bv
		var weight := 0.0
		if i == 1 and s.big.st == "hang":
			weight = 3.0 + 7.0 * s.c / float(HUSH) + 62.0 * Kit.ease_io(Kit.span(s.c, HUSH + 6, LET_GO - 6)) + 1.5 * sin(s.c * 0.9) * Kit.span(s.c, HUSH, LET_GO)
		weight += p.tug
		p.tug = 0.0
		p.dv += (weight - p.dip) * 0.05 - p.dv * 0.11
		p.dip = maxf(p.dip + p.dv, -26.0)
		for k in 10:   # each frond follows the air that passes it, some sooner, some later
			var air: float = s.wind * 0.95 - p.bv * 0.24 + 0.13 * sin(s.c * (0.07 + 0.011 * k) + k * 1.9) + 0.12 * s.wind * sin(s.c * 0.5 + k * 2.3)
			p.w[k] = lerpf(p.w[k], air, 0.10 + 0.05 * (k % 4))
	if s.c == 1030 or s.c == 1110 or s.c == 1195:
		play("creak")

func _leaves(i: int, many: int) -> void:
	var at := _crown(i)
	for n in many:
		s.leaves.append({"x": at.x + rand_float(-60, 60), "y": at.y + rand_float(-20, 40), "vx": rand_float(-1.5, 1.5) + s.wind * 2.0, "vy": rand_float(-2.5, 0.5), "t": 0, "n": rand_int(0, 99)})
	while s.leaves.size() > 26:
		s.leaves.pop_front()

func _crown(i: int) -> Vector2:
	return Palm.crown(i, s.palms[i].b, s.palms[i].dip)

func _grow(p: Dictionary) -> void:
	var tree: Dictionary = s.palms[p.palm]
	s.ids += 1
	s.nuts.append({"id": s.ids, "palm": p.palm, "slot": tree.slot, "st": "hang", "t": 0, "shake": p.shake, "fall": p.fall, "x1": p.x, "y": p.y, "x0": 0.0, "z0": 0.0,
		"v0": p.v0, "x": p.x, "z": 340.0, "a": 0.0, "va": 0.0, "gold": p.gold, "run": p.run, "lean": 0.0, "r": 12.0, "head": false})
	tree.slot = (tree.slot + 1) % (9 if p.v0 > 0.0 else 4)
	if p.v0 == 0.0:
		play("creak")

## Where a hanging nut is on the screen: [top of the stem, middle of the nut, angle].
func _hang(n: Dictionary) -> Array:
	var tree: Dictionary = s.palms[n.palm]
	var lean := Palm.tilt(tree.b)
	var top := _crown(n.palm) + Vector2(0, 8).rotated(lean) + SLOT[n.slot].rotated(lean) * 0.4
	var u := float(n.t) / n.shake
	# it swells out of the bunch, shakes more and more, gives way by a finger, holds its breath
	var out := Kit.overshoot(Kit.span(n.t, 0, 10))
	var power := 0.10 + 0.55 * Kit.span(u, 0.1, 0.8)
	var quiet := 1.0 - 0.8 * Kit.span(u, 0.86, 0.92)
	var swing: float = sin(n.t * 1.15) * power * quiet - tree.bv * 0.05
	var long := 20.0 * out + 5.0 * Kit.span(u, 0.2, 0.7) + 9.0 * Kit.overshoot(Kit.span(u, 0.76, 0.88))
	var way: Vector2 = (SLOT[n.slot] * 0.02 + Vector2(0, 1)).normalized().rotated(swing + lean * 0.4)
	return [top, top + way * long, swing * 0.9]

func _z(n: Dictionary, t: float) -> float:
	var far: float = n.fall
	var g: float = 2.0 * (n.z0 + n.v0 * far) / (far * far)
	return n.z0 + n.v0 * t - 0.5 * g * t * t

func _nuts() -> void:
	for n in s.nuts:
		n.t += 1
		if n.st == "hang":
			var h := _hang(n)
			s.palms[n.palm].tug += 2.5 * Kit.span(n.t, 0, n.shake)
			n.x = h[1].x
			n.a = h[2]
			n.z = n.y - h[1].y
			if n.t >= n.shake:
				n.st = "fall"
				n.t = 0
				n.x0 = n.x
				n.z0 = n.z
				n.va = (n.x1 - n.x0) * 0.0004 + rand_float(-0.03, 0.03)
				var tree: Dictionary = s.palms[n.palm]
				tree.dv -= 3.4 if n.v0 == 0.0 else 0.5    # lighter now: the palm springs up
				tree.bv -= signf(n.x1 - n.x0) * (2.0 if n.v0 == 0.0 else 0.0)
				if n.v0 == 0.0:
					play("snap")
					_leaves(n.palm, 3)
		elif n.st == "fall":
			var u: float = clampf(float(n.t) / n.fall, 0.0, 1.0)
			n.x = lerpf(n.x0, n.x1, 1.0 - pow(1.0 - u, 1.8))
			n.z = _z(n, n.t)
			n.a += n.va + s.wind * 0.02
			n.r = lerpf(12.0, SIZE, Kit.ease_io(minf(u * 1.35, 1.0)))
			if n.z < 178.0 and not n.head:
				_bonk(n)
			if n.z <= SIZE * 0.55:
				_miss(n)
	s.nuts = s.nuts.filter(func(n): return n.st != "gone")

func _bonk(n: Dictionary) -> void:
	for h in s.heroes:
		if h.st in ["idle", "walk", "guard"] and absf(n.x - h.x) < 19.0 and absf(n.y - h.y) < 20.0:
			n.head = true
			if Hero.hurt(h, 0, n.x + h.dir * 4.0, false) == "hit":
				var away := 1.0 if n.x >= h.x else -1.0
				n.x0 = n.x
				n.x1 = clampf(n.x + away * 84.0, 40.0, 920.0)
				n.z0 = n.z + 8.0
				n.v0 = 5.5
				n.fall = 46
				n.t = 0
				n.va = away * 0.2
				play("bonk")
				s.pops.append({"x": n.x, "y": n.y - n.z + 20.0, "t": 0, "points": 0, "size": 24.0, "tone": 1})
			return

func _miss(n: Dictionary) -> void:
	n.st = "gone"
	play("thud")
	s.shake = 4
	s.puffs.append({"x": n.x, "y": n.y, "t": 0, "size": 46.0, "n": n.id})
	s.stuck.append({"x": n.x, "y": n.y, "t": 0, "a": fposmod(n.a, TAU), "gold": n.gold, "hop": 0.0, "hv": 0.0})
	if s.stuck.size() > 9:
		s.stuck.pop_front()
	if s.badge.n > 1:
		s.badge.lost = 0
		play("lost")
	s.chain = 0

func _hits() -> void:
	if s.big.st == "open":
		return
	for h in s.heroes:
		for n in s.nuts:
			if n.st != "fall":
				continue
			var how := Hero.touches(h, n, n.x, n.y, n.r + 5.0, n.z - n.r, n.z + n.r)
			if how == "":
				continue
			n.st = "struck"
			n.lean = float(h.dir)
			s.chain += 1
			var mult := mini(1 + s.chain / 5, 5)
			if mult != s.badge.n or s.badge.lost >= 0:
				if mult > 1:
					play("up")
				s.badge.n = mult
				s.badge.lost = -1
				s.badge.t = 0
			elif s.badge.t > 12:
				s.badge.t = 4
			var points: int = (200 if how == "air" else 100) * (5 if n.gold else 1) * mult
			s.score[h.slot] += points
			var heavy: bool = n.gold or how == "air"
			s.hold = maxi(s.hold, (3 if s.c < STORM else 2) + int(heavy))
			s.pops.append({"x": n.x, "y": n.y - n.z, "t": 0, "points": points, "size": 58.0 if heavy else 46.0, "tone": int(n.gold)})
			play("crack")
			play("note%d" % mini(s.chain % 10 if s.chain < 10 else 5 + s.chain % 3, 7))
			if n.gold:
				play("gold")
		_strike_big(h)

## After the stillness of the blow: two bowls and the water between them.
func _split_struck() -> void:
	var some := false
	for n in s.nuts:
		if n.st != "struck":
			continue
		n.st = "gone"
		some = true
		var kind := int(n.gold)
		s.water.append({"x": n.x, "y": n.y, "z": n.z, "t": 0, "lean": n.lean * 0.7, "size": 66.0 if n.gold else 54.0, "n": n.id * 13, "many": 7 if s.c < STORM else 5})
		for k in 2:
			var side := -1.0 if k == 0 else 1.0
			s.bits.append({"what": "half", "x": n.x + side * 9.0, "y": n.y + side * 4.0, "z": n.z, "vx": n.lean * 2.6 + side * rand_float(2.0, 3.4), "vz": rand_float(3.4, 6.2), "a": side * 1.35, "va": side * rand_float(0.10, 0.22),
				"t": 0, "kind": kind, "sq": 0.0, "down": false, "open": rand_float(0.45, 0.62)})
	while s.bits.size() > 18:
		s.bits.pop_front()
	while s.water.size() > 6:
		s.water.pop_front()
	if some:
		play("splash")
	s.nuts = s.nuts.filter(func(n): return n.st != "gone")

func _strike_big(h: Dictionary) -> void:
	var b: Dictionary = s.big
	if not b.st in ["fly", "sit"] or b.hits >= 3:
		return
	if Hero.touches(h, b, b.x, b.y, GIANT, b.z, b.z + GIANT * 2.0) == "":
		return
	b.hits += 1
	b.lean = float(h.dir)
	b.by = h.slot
	b.flash = 7
	s.hold = 4 if b.hits < 3 else 6
	s.shake = 9
	var points := 500 if b.hits < 3 else 2000
	s.score[h.slot] += points
	s.pops.append({"x": b.x - h.dir * 34.0, "y": b.y - clampf(Hero.blow(h).z, b.z + 20.0, b.z + 100.0), "t": 0, "points": points, "size": 90.0, "tone": 1})
	play("knock")
	play("note%d" % (3 + b.hits))
	b.sv = 0.11
	if b.hits >= 3:
		_open()
		return
	b.st = "fly"
	b.t = 0
	b.x0 = b.x
	b.x1 = clampf(b.x + h.dir * 46.0, 380.0, 580.0)
	b.z0 = b.z
	b.v0 = 7.0
	b.fall = 46
	b.va = h.dir * 0.11

func _open() -> void:
	var b: Dictionary = s.big
	b.st = "open"
	b.t = 0
	b.v0 = 2.0
	play("crack")
	play("gold")
	s.bits.append({"what": "lid", "x": b.x, "y": b.y - 30.0, "z": b.z + 112.0, "vx": (b.lean if b.lean != 0.0 else 1.0) * 5.0, "vz": 9.5, "a": 0.0, "va": 0.27 * (b.lean if b.lean != 0.0 else 1.0), "t": 0, "kind": 2, "sq": 0.0, "down": false, "open": 0.8})
	for n in s.nuts:
		n.st = "gone"

func _big() -> void:
	var b: Dictionary = s.big
	b.flash = maxi(b.flash - 1, 0)
	b.sv += -b.sq * 0.16 - b.sv * 0.13
	b.sq = clampf(b.sq + b.sv, -0.3, 0.3)
	b.t += 1
	match b.st:
		"hang":
			var h := _big_hang()
			b.x = h.x
			b.z = b.y - h.y
			b.a = 0.10 * sin(s.c * 0.06) * (0.4 + absf(s.wind)) - s.palms[1].bv * 0.03 + 0.10 * sin(s.c * 1.2) * Kit.span(s.c, HUSH + 20, LET_GO)
			if s.c == HUSH + 14 or s.c == HUSH + 40:
				play("creak")
			if s.c >= LET_GO:
				b.st = "fly"
				b.t = 0
				b.x0 = b.x
				b.z0 = b.z - 22.0
				b.va = -0.085
				s.palms[1].dv = -15.0
				s.palms[1].bv = 7.0
				_leaves(1, 14)
				play("snap")
				play("whip")
		"fly":
			var u: float = clampf(float(b.t) / b.fall, 0.0, 1.0)
			b.x = lerpf(b.x0, b.x1, 1.0 - pow(1.0 - u, 1.6))
			b.z = _z(b, b.t)
			b.a += b.va
			b.va *= 0.985
			if b.z <= 0.0:
				b.z = 0.0
				b.st = "sit"
				b.t = 0
				_quake(b)
		"sit":
			b.a = lerp_angle(b.a, 0.0, 0.14)
			if b.t > 44:
				_open()
		"open":
			b.a = lerp_angle(b.a, 0.0, 0.2)
			if b.z > 0.0:
				b.v0 -= 1.0
				b.z += b.v0
				if b.z <= 0.0:
					b.z = 0.0
					_quake(b)
			if b.t == 10:
				play("pour")
			if b.t == 16:
				play("cheer")
			if b.t in [52, 74]:
				play("plop")
				b.sv = 0.03
	if s.c >= LATEST and b.st in ["fly", "sit"]:
		_open()

## The giant touches the sand: everything on the beach jumps.
func _quake(b: Dictionary) -> void:
	play("boom")
	s.shake = 14
	b.sv = 0.13
	s.puffs.append({"x": b.x, "y": b.y + 4.0, "t": 0, "size": 118.0, "n": 77})
	for k in s.stuck:
		k.hv = 5.0
	for k in s.bits:
		if k.what == "half" and k.t < 140:
			k.vz = 4.5
			k.down = false
	for p in s.palms:
		p.dv += 5.0

func _big_size() -> float:
	return lerpf(20.0, 46.0, Kit.ease_io(Kit.span(s.c, 0, HUSH)))

func _big_hang() -> Vector2:
	var lean := Palm.tilt(s.palms[1].b)
	var swing: float = 0.06 * sin(s.c * 0.06) - s.palms[1].bv * 0.04
	return _crown(1) + Vector2(18, 10).rotated(lean) + Vector2(0, 26.0 + _big_size() + 16.0 * Kit.span(s.c, HUSH, LET_GO)).rotated(swing)

## Things that fly and settle by themselves.
func _loose() -> void:
	for list in [s.water, s.puffs, s.wet, s.stuck, s.leaves]:
		for p in list:
			p.t += 1
	for w in s.water:
		if w.t == 24:
			s.wet.append({"x": w.x + w.lean * 40.0, "y": w.y, "t": 0, "wide": w.size * 0.75})
	s.water = s.water.filter(func(w): return w.t < 46)
	s.puffs = s.puffs.filter(func(w): return w.t < 34)
	s.wet = s.wet.filter(func(w): return w.t < 200)
	while s.wet.size() > 10:
		s.wet.pop_front()
	for k in s.stuck:
		if k.hop > 0.0 or k.hv > 0.0:
			k.hv -= 0.6
			k.hop = maxf(k.hop + k.hv, 0.0)
			if k.hop == 0.0:
				k.hv = 0.0
	for l in s.leaves:
		l.vy = minf(l.vy + 0.06, 1.7)
		l.vx = lerpf(l.vx, s.wind * 5.0 + 1.6 * sin(l.t * 0.11 + l.n), 0.05)
		l.x += l.vx
		l.y += l.vy
	s.leaves = s.leaves.filter(func(l): return l.t < 210 and l.y < 440.0 + l.n * 0.6)
	for b in s.bits:
		b.t += 1
		b.sq *= 0.82
		if b.down:   # it rocks on its round back until it is still
			b.va += -b.a * 0.10
			b.va *= 0.90
			b.a += b.va
			continue
		b.vz -= 0.46
		b.x = clampf(b.x + b.vx, 16.0, 944.0)
		b.z += b.vz
		b.a += b.va
		if b.z <= 0.0 and b.vz < 0.0:
			b.z = 0.0
			b.sq = minf(-b.vz * 0.035, 0.3)
			b.a = wrapf(b.a, -PI, PI) * 0.6
			if b.vz > -2.6:
				b.down = true
				b.vz = 0.0
			else:
				if b.vz < -6.0:
					s.puffs.append({"x": b.x, "y": b.y, "t": 6, "size": 24.0, "n": int(b.x)})
				b.vz *= -0.42
				b.vx *= 0.55
				b.va *= 0.6
	s.bits = s.bits.filter(func(b): return b.t < 170 or b.what == "lid")

func finished() -> bool:
	return s.big.st == "open" and s.big.t >= ENDING or s.t >= 1970

# ---------------------------------------------------------------- the automatic player

func bot(p: int) -> int:
	var h: Dictionary = s.heroes[p]
	var goal := {}
	var soon := 9999
	for n in s.nuts:
		if s.players > 1 and n.run != p or not n.st in ["hang", "fall"]:
			continue
		var left: int = n.fall - n.t if n.st == "fall" else n.shake - n.t + n.fall
		if left < soon and left > 4:
			soon = left
			goal = n
	if goal.is_empty():
		return _bot_big(p, h) if s.c > HUSH - 20 else 0
	var x: float = goal.x1
	var side := -1.0 if h.x < x else 1.0
	if x + side * 70.0 < 40.0 or x + side * 70.0 > 920.0:
		side = -side
	var late: float = 78.0 if Kit.noise(goal.id * 29 + 4) < 0.09 and goal.id > 4 else 0.0     # a small human mistake now and then
	var flying: bool = goal.st == "fall"
	var ready: bool = absf(x + side * 70.0 - h.x) < 30.0 and absf(goal.y - h.y) < 26.0 and h.dir == -int(side)
	var jumper: bool = Kit.noise(goal.id * 13 + 1) < 0.4 and goal.id > 2
	if h.st == "jump":
		return Kit.KICK if h.air < 0 and flying and _z(goal, goal.t + 5) < h.z + 120.0 else 0
	if flying and ready:
		if jumper and soon > 18:
			return Kit.JUMP if _z(goal, goal.t + 15) < 205.0 else 0
		if _z(goal, goal.t + (11 if goal.id % 3 == 0 else 6)) < 152.0 - late:
			return Kit.KICK if goal.id % 3 == 0 else Kit.PUNCH
	return _bot_walk(h, x + side * 70.0, goal.y + 3.0, -int(side))

func _bot_walk(h: Dictionary, x: float, y: float, face: int) -> int:
	var out := 0
	if absf(x - h.x) > 7.0:
		out |= Kit.RIGHT if x > h.x else Kit.LEFT
	if absf(y - h.y) > 7.0:
		out |= Kit.DOWN if y > h.y else Kit.UP
	if out == 0 and h.dir != face:
		out = Kit.RIGHT if face > 0 else Kit.LEFT
	return out

func _bot_big(p: int, h: Dictionary) -> int:
	var b: Dictionary = s.big
	var side := -1.0 if (p == 0 if s.players > 1 else h.x < 480.0) else 1.0
	var x: float = b.x1 + side * 96.0
	if b.st in ["fly", "sit"] and absf(x - h.x) < 50.0 and h.dir == -int(side):
		var z: float = _z(b, b.t + 6) if b.st == "fly" else 0.0
		if z < 118.0 - p * 30.0 and (b.st == "sit" or b.t > 20):
			return Kit.PUNCH if s.t % 2 == 0 else 0
	return _bot_walk(h, x, b.y, -int(side))

# ---------------------------------------------------------------- drawing

func draw(c: CanvasItem) -> void:
	palm.draw_hole(c, 0)
	palm.draw_hole(c, 1)
	sand.floor_sand(c)
	var gloom := Kit.ease_io(Kit.span(s.c, STORM - 20, STORM + 60)) * (1.0 - Kit.ease_io(Kit.span(s.big.t, 0, 40)) if s.big.st == "open" else 1.0)
	if gloom > 0.0:
		c.draw_rect(Rect2(0, 0, 960, 540), Color(0.17, 0.04, 0.32, 0.30 * gloom))
	for w in s.wet:
		sand.wet(c, Vector2(w.x, w.y), w.t, 200.0, w.wide)
	_paint_wind(c)
	for i in 2:
		_paint_palm(c, i)
	_paint_leaves(c)
	if s.big.st == "open":
		_paint_rainbow(c)
	_paint_floor(c)
	for w in s.water:
		nut.burst(c, Vector2(w.x + w.lean * w.t * 0.8, w.y - w.z), w.t, w.size, w.lean * 0.5, w.z, w.n, w.many)
	for p in s.puffs:
		sand.puff(c, Vector2(p.x, p.y), p.t, p.size, p.n)
	_paint_pops(c)

func _paint_palm(c: CanvasItem, i: int) -> void:
	var p: Dictionary = s.palms[i]
	var at := _crown(i)
	var lean := Palm.tilt(p.b)
	palm.draw_back(c, i, at, lean, p.w)
	palm.draw_trunk(c, i, p.b, p.dip)
	palm.draw_low(c, i, at, lean, p.w)
	for k in 6:   # the green bunch that stays
		var q: Vector2 = at + ([Vector2(-15, 14), Vector2(13, 12), Vector2(-7, 22), Vector2(9, 24), Vector2(-20, 24), Vector2(0, 14)][k] + Vector2(sin(s.c * 0.3 + k) * minf(absf(p.bv), 3.0), 0)).rotated(lean)
		Kit.disc(c, q, 6.5 + Kit.noise(k + i * 9) * 1.6, [Color("8f8a2a"), Color("b5a02c"), Color("a39329")][k % 3], 2.0)
	if i == 1 and s.big.st == "hang":
		var h := _big_hang()
		var fray := Kit.span(s.c, HUSH + 10, LET_GO)
		var tremble := Vector2(sin(s.c * 2.1), 0) * 2.4 * Kit.span(s.c, HUSH + 24, LET_GO)
		nut.stem(c, at + Vector2(18, 10).rotated(lean), h + tremble + Vector2(0, -_big_size() * 1.15), fray)
		nut.giant(c, h + tremble, _big_size(), s.big.a, Vector2.ONE, 0, 0.0, false)
	for n in s.nuts:
		if n.st == "hang" and n.palm == i:
			var g := _hang(n)
			var u := float(n.t) / n.shake
			nut.stem(c, g[0], g[1], u * 0.9)
			var r := (12.5 + 1.5 * int(n.gold)) * maxf(Kit.overshoot(Kit.span(n.t, 0, 10)), 0.05)
			if u > 0.15 and u < 0.86 and n.v0 == 0.0:   # the trembling, drawn as in a comic
				for side: float in [-1.0, 1.0]:
					var far := r + 8.0 + 3.0 * sin(n.t * 1.15) * side
					var a := 0.0 if side > 0.0 else PI
					c.draw_arc(g[1], far, a - 0.6, a + 0.6, 7, Kit.INK, 4.0)
					c.draw_arc(g[1], far, a - 0.55, a + 0.55, 7, Color("fff3c8"), 2.0)
			nut.whole(c, g[1], r, g[2], Vector2.ONE, int(n.gold))
			if n.gold:
				nut.glints(c, g[1], r + 4.0, s.t)
	palm.draw_near(c, i, at, lean, p.w)

func _paint_leaves(c: CanvasItem) -> void:
	if s.leaves.is_empty():
		return
	var lines := PackedVector2Array()
	var col := PackedColorArray()
	for l in s.leaves:
		var a: float = l.t * 0.09 + l.n
		var way := Vector2(cos(a), 0.5 * sin(a * 1.3)) * (6.0 + l.n * 0.07)
		var at := Vector2(l.x, l.y)
		lines.append(at - way)
		lines.append(at + way)
		col.append(Color("b98a1e") if int(l.n) % 2 == 0 else Color("6a7424"))
	c.draw_multiline(lines, Palm.LINE, 5.5)
	c.draw_multiline_colors(lines, col, 3.0)

## The wind that one can see: long curls in the sky, sand that runs over the floor.
func _paint_wind(c: CanvasItem) -> void:
	var power := clampf(absf(s.wind) * 1.25 - 0.25, 0.0, 1.0)
	if power < 0.05:
		return
	var way := signf(s.wind)
	for i in 6:
		var x := fposmod(s.blown * (1.0 + 0.25 * Kit.noise(i)) + i * 231.0, 1300.0) - 170.0
		var y := 130.0 + 40.0 * i + 24.0 * Kit.noise(i * 7) if i < 4 else 398.0 + 62.0 * (i - 4) + 20.0 * Kit.noise(i)
		var line := PackedVector2Array()
		var tones := PackedColorArray()
		for k in 12:
			var u := k / 11.0
			line.append(Vector2(x - way * 150.0 * (1.0 - u), y + 7.0 * sin(u * 5.0 + s.t * 0.05 + i)))
			tones.append(Color(1.0, 0.95, 0.86, 0.62 * power * sin(u * PI) * (1.0 if i < 4 else 0.7)))
		c.draw_polyline_colors(line, tones, 2.6)

## Everything that stands on or over the floor, far to near.
func _paint_floor(c: CanvasItem) -> void:
	var order := []
	for k in s.stuck:
		order.append([k.y - 6.0, 0, k])
		sand.crater(c, Vector2(k.x, k.y), 27.0 * Kit.overshoot(Kit.span(k.t, 0, 8)))
	for b in s.bits:
		order.append([b.y, 1, b])
		sand.shade(c, Vector2(b.x, b.y), (46.0 if b.what == "half" else 90.0) * (1.0 - Kit.span(b.t, 150, 168) if b.what == "half" else 1.0), clampf(1.0 - b.z / 240.0, 0.1, 1.0))
	for n in s.nuts:
		if n.st == "gone":
			continue
		order.append([n.y + 0.5, 2, n])
		# the shadow waits where the nut will fall; while the wind pushes, it slides there
		var u := Kit.span(n.t, 0, n.fall) if n.st == "fall" else 0.0
		if n.st == "struck":
			u = 0.85
		var wait := Kit.span(n.t, 4, n.shake) if n.st == "hang" else 1.0
		var from: float = n.x1 - clampf(n.x1 - (180.0 if n.palm == 0 else 697.0), -110.0, 110.0) * (0.0 if n.head else 1.0)
		var wide := 12.0 + 12.0 * wait + 40.0 * u * u
		sand.shade(c, Vector2(lerpf(from, n.x1, Kit.ease_out(minf(u * 1.3, 1.0))), n.y), wide, 0.45 * wait + 0.55 * u if n.st != "hang" else 0.35 * wait)
	for h in s.heroes:
		order.append([h.y, 3, h])
	var b: Dictionary = s.big
	if b.st != "hang":
		order.append([b.y, 4, b])
		sand.shade(c, Vector2(b.x, b.y + 2.0), 150.0 * clampf(1.0 - b.z / 520.0, 0.3, 1.0), clampf(1.0 - b.z / 420.0, 0.15, 1.0))
	elif s.c > HUSH + 20:
		sand.shade(c, Vector2(b.x1, b.y + 2.0), 46.0 * Kit.span(s.c, HUSH + 20, LET_GO), 0.2)
	order.sort_custom(func(m, n): return m[0] < n[0])
	var jolt: Vector2 = Vector2(sin(s.t * 2.3), cos(s.t * 3.1)) * minf(s.shake, 9.0) * 0.45
	for one in order:
		var k: Dictionary = one[2]
		match one[1]:
			0:
				var hit := 0.34 * exp(-0.13 * k.t) * cos(0.5 * k.t)
				nut.whole(c, Vector2(k.x, k.y - 9.0 - k.hop), SIZE, k.a, Vector2(1.0 + hit, 1.0 - hit), int(k.gold), 0.0, 0.0, false)
				if k.hop < 3.0:   # the lip of sand in front: it is half buried
					c.draw_set_transform(Vector2(k.x, k.y + 11.0), 0.0, Vector2(1.0, 0.3))
					c.draw_circle(Vector2.ZERO, 27.0, Color("e79a6e"))
					c.draw_circle(Vector2(-4, -6), 21.0, Color("f6bb84"))
					c.draw_set_transform(Vector2.ZERO)
			1:
				_paint_bit(c, k)
			2:
				_paint_nut(c, k, jolt)
			3:
				Hero.draw(c, k, s.t)
				if k.st == "hurt":
					_paint_stars(c, k)
			4:
				_paint_big(c, k, jolt)

func _paint_bit(c: CanvasItem, b: Dictionary) -> void:
	var at := Vector2(b.x, b.y - b.z - (13.0 if b.what == "half" else 8.0))
	if b.what == "lid":
		nut.lid(c, at, GIANT, b.a if not b.down else PI + b.a, 0.45 + 0.4 * absf(sin(b.t * 0.12)) if not b.down else 0.6)
		return
	var gone := Kit.span(b.t, 150, 170)
	nut.half(c, at + Vector2(0, 12.0 * gone), 22.0 * (1.0 - 0.6 * gone), b.a, b.open, Vector2(1.0 + b.sq, 1.0 - b.sq), b.kind, 1.0 - gone)

func _paint_nut(c: CanvasItem, n: Dictionary, jolt: Vector2) -> void:
	if n.st == "hang":
		return
	var at := Vector2(n.x, n.y - n.z)
	if n.st == "struck":   # the stillness of the blow: pressed flat, white, full of cracks
		var white := 0.9 if s.hold >= 2 else 0.35
		nut.whole(c, at + Vector2(n.lean * 9.0, -2.0) + jolt, n.r * 1.1, n.a + n.lean * 0.25, Vector2(0.78, 1.16), int(n.gold), white, 1.0)
		return
	# falling: a little longer the faster it goes, two strokes of air behind it
	var speed := clampf((_z(n, n.t - 1.0) - n.z) / 11.0, 0.0, 1.0)
	if speed > 0.3:
		var back := Vector2(n.x0 - n.x1, 0) * 0.05 + Vector2(0, -1) * 40.0
		var air := PackedVector2Array()
		for side: float in [-0.75, 0.0, 0.75]:
			air.append(at + Vector2(side * n.r, -n.r * (1.05 if side == 0.0 else 0.8)))
			air.append(at + Vector2(side * n.r, -n.r) + back * speed * (1.0 if side == 0.0 else 0.65))
		c.draw_multiline(air, Color(1.0, 0.96, 0.84, 0.6 * speed), 2.6)
	nut.whole(c, at, n.r, n.a, Vector2(1.0 - 0.07 * speed, 1.0 + 0.09 * speed), int(n.gold))
	if n.gold:
		nut.glints(c, at, n.r, s.t)

func _paint_stars(c: CanvasItem, h: Dictionary) -> void:
	for i in 4:
		var a: float = s.t * 0.2 + i * TAU / 4.0
		var q := Vector2(h.x - h.dir * 14.0 + cos(a) * 30.0, h.y - 196.0 + sin(a) * 9.0)
		c.draw_circle(q, 6.0, Kit.INK)
		c.draw_circle(q, 3.6, Color("ffe36b"))

func _paint_big(c: CanvasItem, b: Dictionary, jolt: Vector2) -> void:
	var opened: bool = b.st == "open"
	var r := GIANT
	if b.st == "fly" and b.hits == 0:
		r = lerpf(46.0, GIANT, Kit.ease_io(Kit.span(b.t, 0, 40)))
	var squash := Vector2(1.0 + b.sq, 1.0 - b.sq)
	var sink := 7.0 if b.z <= 0.0 else 0.0
	var at := Vector2(b.x, b.y - b.z - r * 0.93 * squash.y + sink)
	if s.hold > 0 and b.flash > 0:
		at += Vector2(b.lean * 8.0, 0) + jolt
		squash = Vector2(0.87, 1.1)
	var mouth := at + Vector2(0, -36.0 * r / 60.0 * squash.y)
	nut.giant(c, at, r, b.a, squash, b.hits, 0.85 if s.hold > 1 and b.flash > 0 else 0.0, opened)
	if not opened:
		return
	if sink > 0.0:
		c.draw_set_transform(Vector2(b.x, b.y + 5.0), 0.0, Vector2(1.0, 0.24))
		c.draw_circle(Vector2(0, 0), 50.0, Color("e79a6e"))
		c.draw_circle(Vector2(-6, -8), 40.0, Color("f6bb84"))
		c.draw_set_transform(Vector2.ZERO)
	_paint_fountain(c, mouth, b.t - 8.0)
	if b.t >= 40:   # the straw drops in and trembles
		var fall := Kit.ease_in(Kit.span(b.t, 40, 52))
		nut.straw(c, mouth + Vector2(13, 5) + Vector2(60, -420) * (1.0 - fall), 0.22 * exp(-0.09 * maxf(b.t - 52.0, 0.0)) * sin((b.t - 52.0) * 0.7) if b.t > 52 else 0.0)
	if b.t >= 62:
		var fall := Kit.ease_in(Kit.span(b.t, 62, 74))
		nut.parasol(c, mouth + Vector2(-20, 4) + Vector2(-50, -420) * (1.0 - fall), 0.2 * exp(-0.09 * maxf(b.t - 74.0, 0.0)) * sin((b.t - 74.0) * 0.6) if b.t > 74 else 0.0, Kit.overshoot(Kit.span(b.t, 78, 92)))
	if b.t > 8 and b.t < 120:
		var u := Kit.overshoot(Kit.span(b.t, 8, 22))
		var up := 40.0 * Kit.ease_in(Kit.span(b.t, 104, 120))
		c.draw_set_transform(Vector2(480, 128 - up), -0.05, Vector2(maxf(u, 0.05), maxf(u, 0.05)))
		Kit.text(c, "OBA!", Vector2(0, 0), 84, Color(1.0, 0.89, 0.42, 1.0 - Kit.span(b.t, 108, 119)))
		c.draw_set_transform(Vector2.ZERO)

## The fountain of the end: a thick rope of water that opens like a palm, and drops that fall on everybody.
func _paint_fountain(c: CanvasItem, mouth: Vector2, age: float) -> void:
	if age < 0.0:
		return
	var power := Kit.overshoot(Kit.span(age, 0, 14)) * (1.0 - Kit.ease_io(Kit.span(age, 96, 140)))
	if power < 0.03:
		return
	var high := 172.0 * power * (1.0 + 0.05 * sin(age * 0.4))
	for pass_n in 3:
		for i in 7:
			var way := (i - 3) / 3.0
			var line := PackedVector2Array()
			for k in 9:
				var u := k / 8.0
				var side := way * (6.0 + 128.0 * u * u * power) + 2.5 * sin(age * 0.5 - u * 7.0 + i * 2.0) * u
				line.append(mouth + Vector2(side, -high * (1.0 - 0.10 * absf(way)) * 4.0 * u * (1.0 - u * 0.78) * 0.75))
			c.draw_polyline(line, [Kit.INK, Color("9adcf0"), Color("f4fdff")][pass_n], [11.0, 6.5, 2.4][pass_n] * (0.55 + 0.45 * power))
	for i in 34:
		var t := fposmod(age + i * 5.3, 62.0)
		if t > age:
			continue
		var v := Vector2((Kit.noise(i) - 0.5) * 13.0, -(6.2 + 3.4 * Kit.noise(i + 50))) * (0.7 + 0.3 * power)
		var q := mouth + v * t + Vector2(0, 0.17 * t * t)
		if q.y > 404.0 + 90.0 * Kit.noise(i + 9):
			continue
		var r := 2.4 + 2.6 * Kit.noise(i + 80)
		c.draw_circle(q, r + 1.8, Kit.INK)
		c.draw_circle(q, r, Color("d8f6ff"))

func _paint_rainbow(c: CanvasItem) -> void:
	var u := Kit.span(s.big.t, 34, 70)
	if u <= 0.0:
		return
	var tones := [Color("ff5a6a"), Color("ffb03c"), Color("fff07a"), Color("6fe0a0"), Color("6fb8ff"), Color("b08aff")]
	for i in 6:
		c.draw_arc(Vector2(s.big.x, 392), 292.0 - i * 9.0, -PI * 0.98, -PI * 0.98 + PI * 0.96 * Kit.ease_io(u), 40, Color(tones[i], 0.42), 9.5)

func _paint_pops(c: CanvasItem) -> void:
	for p in s.pops:
		Kit.burst(c, Vector2(p.x, p.y), p.t, p.size, Color("fff0a0") if p.tone == 0 else Color("ffc52e"), int(p.x))
		if p.points > 0 and p.t > 3:
			var up := Kit.ease_out(Kit.span(p.t, 3, 18))
			var big := 22 if p.points < 300 else 28 if p.points < 1000 else 40
			Kit.text(c, str(p.points), Vector2(p.x, p.y - 34 - 40 * up), big, Color(Color.WHITE if p.tone == 0 else Color("ffe36b"), 1.0 - Kit.span(p.t, 38, 48)))
	var b: Dictionary = s.badge
	if b.n > 1 and s.big.st != "open" and b.lost < 40:
		var jump := 1.0 + 0.5 * exp(-0.16 * b.t) * cos(b.t * 0.4)
		var at := Vector2(480, 74)
		var turn := -0.06
		if b.lost >= 0:   # the chain is broken: the number loses its nail, swings and falls
			var t: float = b.lost
			turn = 0.9 * Kit.overshoot(Kit.span(t, 0, 12))
			at.y += 0.35 * maxf(t - 10.0, 0.0) * maxf(t - 10.0, 0.0)
		c.draw_set_transform(at, turn, Vector2(jump, jump))
		Kit.text(c, "x%d" % b.n, Vector2(0, 10), 32, Color("ffc52e") if b.lost < 0 else Color("a08a9a"))
		c.draw_set_transform(Vector2.ZERO)

# ---------------------------------------------------------------- sound

func make_sounds() -> Dictionary:
	var out := {
		"creak": Synth.after(Synth.after(Synth.tone(310, 380, 0.05, 0.16, "saw"), Synth.tone(350, 430, 0.05, 0.18, "saw"), 0.09), Synth.tone(390, 520, 0.08, 0.2, "saw"), 0.2),
		"snap": Synth.mix([Synth.tone(900, 240, 0.05, 0.4, "square"), Synth.hiss(0.04, 0.5, 0.05), Synth.after(Synth.hiss(0.01, 0.0), Synth.hiss(0.22, 0.14, 0.2), 0.05)]),
		"crack": Synth.mix([Synth.tone(520, 120, 0.09, 0.55, "triangle"), Synth.hiss(0.05, 0.55, 0.1), Synth.tone(150, 60, 0.13, 0.5)]),
		"splash": Synth.mix([Synth.hiss(0.32, 0.28, 0.55), Synth.after(Synth.tone(700, 1100, 0.05, 0.12), Synth.after(Synth.tone(900, 1500, 0.05, 0.12), Synth.tone(620, 1000, 0.05, 0.1), 0.07), 0.08)]),
		"thud": Synth.mix([Synth.tone(120, 44, 0.2, 0.7), Synth.hiss(0.18, 0.35, 0.8)]),
		"lost": Synth.after(Synth.tone(392, 370, 0.14, 0.2, "triangle"), Synth.tone(294, 220, 0.3, 0.2, "triangle"), 0.13),
		"bonk": Synth.mix([Synth.tone(640, 300, 0.12, 0.5, "triangle"), Synth.after(Synth.tone(200, 90, 0.08, 0.5), Synth.tone(980, 700, 0.18, 0.14), 0.06)]),
		"gold": Synth.after(Synth.tone(1319, 1319, 0.1, 0.2, "square"), Synth.after(Synth.tone(1760, 1760, 0.1, 0.2, "square"), Synth.tone(2637, 2637, 0.35, 0.16), 0.07), 0.07),
		"up": Synth.after(Synth.tone(784, 800, 0.08, 0.2, "triangle"), Synth.tone(1175, 1190, 0.18, 0.22, "triangle"), 0.07),
		"gust": Synth.mix([_wind(1.1, 0.3), Synth.tone(300, 470, 0.9, 0.05, "sine", 0.4)]),
		"whip": Synth.mix([_wind(0.35, 0.5), Synth.tone(180, 620, 0.16, 0.3, "saw"), Synth.after(Synth.hiss(0.05, 0.4, 0.1), Synth.hiss(0.4, 0.25, 0.3), 0.12)]),
		"knock": Synth.mix([Synth.tone(210, 60, 0.2, 0.7, "triangle"), Synth.hiss(0.07, 0.5, 0.2), Synth.tone(95, 50, 0.3, 0.5)]),
		"boom": Synth.mix([Synth.tone(90, 30, 0.55, 0.85), Synth.hiss(0.5, 0.4, 0.88)]),
		"pour": Synth.mix([_wind(1.4, 0.4), Synth.hiss(1.2, 0.14, 0.3)]),
		"plop": Synth.mix([Synth.tone(260, 900, 0.09, 0.45), Synth.hiss(0.05, 0.12, 0.5)]),
		"cheer": _baiao(),
	}
	var scale := [523.0, 587.0, 659.0, 784.0, 880.0, 1047.0, 1175.0, 1319.0]   # a hit in a chain is one note higher
	for i in 8:
		out["note%d" % i] = Synth.mix([Synth.tone(scale[i], scale[i], 0.22, 0.24, "triangle"), Synth.tone(scale[i] * 2.0, scale[i] * 2.0, 0.1, 0.09)])
	return out

## Air: noise that swells and goes.
func _wind(seconds: float, volume: float) -> PackedFloat32Array:
	var out := Synth.hiss(seconds, volume, 0.86)
	var n := out.size()
	for i in n:
		var u := float(i) / n
		out[i] *= sin(minf(u * 2.2, 1.0) * PI * 0.5) * 1.5
	return out

## Two bars of baiao: the zabumba limps, the triangle never rests, the accordion sings.
func _baiao() -> PackedFloat32Array:
	var out := PackedFloat32Array()
	var beat := 0.125
	for i in 16:
		out = Synth.after(out, Synth.tone(4200, 4180, 0.10 if i % 4 == 2 else 0.035, 0.07, "square"), i * beat)
		if i % 8 in [0, 3]:
			out = Synth.after(out, Synth.tone(110, 62, 0.2, 0.5), i * beat)
		elif i % 8 == 6:
			out = Synth.after(out, Synth.hiss(0.05, 0.25, 0.2), i * beat)
	var tune := [[0, 659, 2], [2, 784, 1], [3, 880, 2], [5, 784, 1], [6, 932, 2], [8, 880, 2], [10, 784, 1], [11, 659, 2], [13, 784, 1], [14, 1047, 6]]
	for n in tune:
		var long: float = n[2] * beat * 1.5
		out = Synth.after(out, Synth.mix([Synth.tone(n[1], n[1], long, 0.16, "saw", 0.015), Synth.tone(n[1] * 1.006, n[1] * 1.006, long, 0.12, "square", 0.015), Synth.tone(n[1] * 0.5, n[1] * 0.5, long, 0.1, "square", 0.015)]), n[0] * beat)
	return out
