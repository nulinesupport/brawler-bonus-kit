extends "res://kit/piece.gd"
## FLYING PANS. A stove gone mad stands in the street market of Salvador and throws the kitchen at everybody.
## Two rules, told by the things themselves:
##   cold steel that spins = EMPTY: punch it back into the stove.   warm food that steams = FULL: stand under it with guard held.
##
## Storyboard (seconds)
##  0.0  The stove shivers, clenches its glowing teeth. 0.2 the door falls open, a tray of acaraje sits on the hot door, 0.6 it is spat up.
##  1.4  At the top of the arc the tray turns once around itself while the food hangs in the air; 1.8 the food lands back on it: plop.
##  2.3  Caught: two ticks still, white, the food hops, the hero dips, dust, a note. It sits on his head and sways.
##  1.1  Meanwhile the burner on the other side roars, a pan jumps on it and flies, spinning. 2.6 the fist meets it: four ticks still,
##       white, the pan leans on the fist, RING: arcs of sound, it trembles all the way back and dents the stove, which sees crosses.
##  8.0  The stove runs out of breath. The stacks fly, tray by tray, to the raised hands of the market people: 100, 200, 300...
##  9.0  Step two: both sides at once, taller stacks that sway wide (turn too often and the top falls), the pipe is bent, a plaster.
## 16.5  Served. Step three: faster, the stove is red with rage.
## 23.0  Served. It swells, all fires up, and spits a GIANT POT out of the picture. A shadow grows, a long whistle...
## 25.5  BONG. BONG. BONG: each blow stops the whole world for five ticks and leaves a dent. The third sends it up, over, and down
## 27.5  on the head of the stove, like a hat. Dust, giddy eyes under the brim. Everybody cheers, the piles jump, ribbons rain. 30.5 end.
##
## What each hit looks like
##  pan and fist   4 ticks still, white, pushed 9 px, burst, three broken arcs of sound, the outline trembles, the pitch tells the pan
##  pan and stove  3 ticks still, white, it leans away and swings back, crossed eyes, soot, a dent every step
##  tray and head  2 ticks still, white, the whole stack is squeezed from the top down, one note higher for each tray
##  pan and head   the hero is thrown back, the stack scatters: trays bounce, food rolls
##  missed tray    splat, food on the stones          missed pan   three clangs, smaller and smaller
##  giant pot      5 ticks still, white, sides go in and out, ring over the floor; missed: it falls over the hero, who can box himself out
const Ink := preload("res://pieces/kitchen/ink.gd")
const Food := preload("res://pieces/kitchen/food.gd")
const Stove := preload("res://pieces/kitchen/stove.gd")

const SX := 480.0            # the stove stands here
const SY := 388.0
const WAIT := 28             # a thing is seen on the stove for so long before it flies
const THICK := 23.0          # one tray in the stack
const SERVE := [474, 924, 1362]     # the clock of the three pauses
const POT := 1386            # the last act begins
const ENDING := 172
const PALMS := [[325.0, 243.0], [156.0, 242.0], [601.0, 239.0], [788.0, 249.0]]   # the raised hands in the painting
const FULL := ["acaraje", "moqueca", "fish"]
const EMPTY := ["pan", "pot", "lid"]
const GOLD := Color("ffd23c")
const DUST := Color("e0a583")

var _stove = Stove.new()     # draws; remembers only constant shapes

func info() -> Dictionary:
	return {"kind": "bonus", "title": "Flying pans", "city": "salvador", "seconds": 28}

# ---------------------------------------------------------------- the plan

func start() -> void:
	s.clock = 0          # stands still while the world holds its breath
	s.hold = 0
	s.shake = 0.0
	s.items = []         # everything that flies
	s.bits = []          # food and drops that scatter
	s.fx = []            # {k, x, y, t, ...}
	s.stacks = [[], []]
	s.was = [[300.0, 0.0], [660.0, 0.0]]     # where the heroes were
	s.freeze = [0, 0]
	s.dip = [0, 0]
	s.piles = [[], [], [], []]
	s.plan = []
	s.next = 0
	s.over = -1
	s.stove = {"lean": 0.0, "lv": 0.0, "sq": 0.0, "sv": 0.0, "late": 0.0, "hurt": 0, "white": 0, "mouth": 0.0, "fl": 0.12, "fr": 0.12,
		"rage": 0.0, "puff": 0.0, "lx": 0.0, "ly": 0.0, "dmg": 0, "hat": 0, "pant": 0, "z": 0.0, "vz": 0.0}
	s.pot = {"st": "none", "t": 0, "x": SX, "y": 440.0, "z": 0.0, "vz": 0.0, "a": 0.0, "va": 0.0, "hits": 0, "ring": 0.0, "white": 0, "sq": 0.0, "who": 0,
		"fx": 0.0, "fz": 0.0, "fy": 0.0, "fa": 0.0}
	if s.players == 1:
		s.heroes[0].x = 330.0
		s.was[0][0] = 330.0
	for p in s.players:
		_plan_for(p)
	s.plan.sort_custom(func(a, b): return a.at < b.at or (a.at == b.at and a.who < b.who))

## One hero's things: when, what, where. Each lands a walk away from the one before: nobody finishes this standing still.
func _plan_for(p: int) -> void:
	var x: float = s.heroes[p].x
	var y := 420.0
	var late := p * 0.5
	var steps := [[34, 6, 72.0, 96, 60.0, 90.0], [540, 7, 46.0, 82, 55.0, 100.0], [984, 8, 38.0, 70, 45.0, 84.0]]
	for n in 3:
		var one: Array = steps[n]
		var fulls := 0
		var row := 0
		var last := false
		for i in int(one[1]):
			var full := rand_int(0, 99) < 56
			if n == 0:
				full = i % 2 == p % 2
			elif i > 0 and full == last and row >= (2 if full else 1):
				full = not full
			if full and fulls >= [3, 4, 5][n]:
				full = false
			row = row + 1 if i > 0 and full == last else 0
			last = full
			fulls += int(full)
			var go := rand_float(one[4], one[5]) * (1.0 if rand_int(0, 1) == 0 else -1.0)
			var low := 90.0 if s.players == 1 or p == 0 else 560.0
			var high := 870.0 if s.players == 1 or p == 1 else 400.0
			if x + go < low or x + go > high:
				go = -go
			x = clampf(x + go, low, high)
			y = clampf(y + rand_float(-26, 26), 412.0, 462.0)
			s.plan.append({"at": int(one[0] + (i + late) * one[2]), "kind": (FULL if full else EMPTY)[rand_int(0, 2) if n > 0 or i > 1 else 0], "full": full,
				"who": p, "x": x, "y": y, "T": int(one[3]) - (0 if full else 8), "slip": rand_int(0, 99) < [0, 5, 9][n], "seed": rand_int(0, 99)})

# ---------------------------------------------------------------- one tick

func tick(inputs: Array) -> void:
	for f in s.fx:
		f.t += 1
	s.fx = s.fx.filter(func(f): return f.t < f.life)
	s.shake *= 0.86
	if s.hold > 0:
		s.hold -= 1
		return
	s.clock += 1
	for p in s.players:
		s.dip[p] = maxi(s.dip[p] - 1, 0)
		if s.freeze[p] > 0:     # only he stands still: the friend goes on
			s.freeze[p] -= 1
			continue
		Hero.step(s.heroes[p], inputs[p] if s.over < 0 else 0)
		_keep_out(s.heroes[p])
	_throw()
	_stove_tick()
	for it in s.items.duplicate():
		_item(it)
	s.items = s.items.filter(func(it): return it.st != "gone")
	for p in s.players:
		_wobble(p)
	_bits()
	_pot_tick()
	var beat: int = s.clock % 120
	if s.over < 0 and s.clock < POT:
		if beat in [0, 60, 75]:
			play("drum")
		elif beat in [30, 45, 90, 105]:
			play("shaker")

func finished() -> bool:
	return s.over >= 0 and s.t >= s.over + ENDING

## The stove is solid: walk around it.
func _keep_out(h: Dictionary) -> void:
	var inside := 126.0 - absf(h.x - SX)
	if inside > 0.0 and h.y < 408.0:
		if 408.0 - h.y <= inside:
			h.y = minf(h.y + 4.0, 408.0) if 408.0 - h.y > 4.0 else 408.0
		else:
			h.x = SX + (126.0 if h.x >= SX else -126.0)

func _throw() -> void:
	while s.next < s.plan.size() and s.clock >= s.plan[s.next].at - WAIT:
		var n: Dictionary = s.plan[s.next]
		s.next += 1
		var side := 1.0 if n.x > SX else -1.0
		s.items.append({"kind": n.kind, "full": n.full, "who": n.who, "st": "wait", "t": 0, "T": n.T, "x": SX, "y": SY, "z": 100.0, "x1": n.x, "y1": n.y,
			"vx": 0.0, "vy": 0.0, "vz": 0.0, "g": 0.0, "a": 0.0, "va": 0.0, "side": side, "slip": n.slip, "seed": n.seed, "hold": 0, "white": 0, "ring": 0.0,
			"land": -99, "sq": 0.0, "ox": 0.0, "zo": 0.0, "n": 0, "x0": 0.0, "y0": 0.0, "z0": 0.0})
		if not n.full:
			play("fire")

func _place_on_stove(it: Dictionary) -> void:
	var v: Dictionary = s.stove
	var u := Kit.span(it.t, 0, 12)
	if it.full:
		var a: Vector2 = Stove.tongue(v.lean, v.sq)
		it.x = SX + a.x
		it.z = -a.y + v.z + 6.0
	else:
		var a: Vector2 = Stove.burner(it.side, v.lean, v.sq)
		it.x = SX + a.x
		it.z = -a.y + v.z + 26.0 + 26.0 * Kit.swell(u)
	it.y = SY

func _item(it: Dictionary) -> void:
	it.white = maxi(it.white - 1, 0)
	if it.hold > 0:
		it.hold -= 1
		return
	it.t += 1
	it.ring *= 0.965
	it.sq *= 0.8
	match it.st:
		"wait":
			_place_on_stove(it)
			if not it.full:
				it.a += it.side * 0.05
			if it.t >= WAIT:
				_launch(it)
		"fly":
			it.x += it.vx
			it.y += it.vy
			it.z += it.vz
			it.vz -= it.g
			it.a += it.va
			if it.full and it.t == int(it.T * 0.78):
				play("plop")
				it.sq = 0.25
				it.vz -= 0.4
			_meet(it)
		"back":
			var u := Kit.span(it.t, 0, 22)
			it.x = lerpf(it.x0, SX + it.side * 34.0, u)
			it.y = lerpf(it.y0, SY + 6.0, u)
			it.z = lerpf(it.z0, 118.0, u) + 60.0 * u * (1.0 - u) * 2.0
			it.a += it.va
			if it.t >= 22:
				_bonk(it)
		"loose":
			it.x += it.vx
			it.z += it.vz
			it.vz -= 0.5
			it.a += it.va
			if it.z < (4.0 if it.full else 12.0) and it.vz < 0.0:
				it.z = 4.0 if it.full else 12.0
				if it.vz < -2.0:
					play("clang")
					_fx("dust", it.x, it.y, 30, 0.5)
				it.vz *= -0.45
				it.vx *= 0.6
				it.va *= -0.55
				it.sq = 0.2
				it.n += 1
			if it.n >= 2:   # comes to lie flat
				it.a = lerp_angle(it.a, 0.0, 0.2)
				it.va *= 0.8
			if it.t > 74:
				it.st = "gone"
		"serve":
			if it.t == 1:
				play("up")
			if it.t >= 34:
				_served(it)

func _launch(it: Dictionary) -> void:
	var v: Dictionary = s.stove
	var tall: int = s.stacks[it.who].size() if it.full else 0
	var aim := 194.0 + THICK * tall if it.full else 128.0
	var lob := 560.0 + 30.0 * tall
	var many := float(it.T)
	it.st = "fly"
	it.t = 0
	it.g = 2.0 * lob / (many * many)
	it.vz = (aim - it.z + lob) / many
	it.vx = (it.x1 - it.x) / many
	it.vy = (it.y1 - it.y) / many
	it.va = 0.0 if it.full else it.side * rand_float(0.15, 0.21)
	v.lv += it.side * (0.1 if it.full else 0.16)
	v.sv -= 0.075
	v.vz = 2.4
	v.puff = 1.0
	_fx("smoke", SX, SY - 280.0, 40, 1.0)
	if it.full:
		play("spit")
	else:
		play("spring")
		_fx("puff", it.x, it.y - it.z + 20.0, 22, 0.7)

## A flying thing and the heroes and the floor.
func _meet(it: Dictionary) -> void:
	for p in s.players:
		var h: Dictionary = s.heroes[p]
		var stack: Array = s.stacks[p]
		if Hero.touches(h, it, it.x, it.y, 40.0 if it.full else 32.0, it.z - (0.0 if it.full else 26.0), it.z + 30.0) != "":
			if it.full:
				_spill(it, h.dir * 5.0)
				s.freeze[p] = 2
			else:
				_ring(it, h, p)
			return
		var top := _head(p).y + THICK * stack.size()
		var dx := absf(it.x - h.x)
		var dy := absf(it.y - h.y)
		if it.vz >= 0.0 or h.st in ["hurt", "down", "cheer"]:
			continue
		if it.full:
			if h.st == "guard" and dx < 46.0 and dy < 30.0 and it.z <= top + 5.0 and it.z > top - 34.0:
				_catch(it, h, p)
				return
			if dx < 32.0 and dy < 22.0 and it.z < top - 34.0 and it.z > 90.0:
				_spill(it, 2.5 if it.x > h.x else -2.5)
				_shove(p, 2.0 if it.x < h.x else -2.0)
				return
		elif dx < 30.0 and dy < 24.0 and h.blink == 0:
			if stack.size() > 0 and h.st == "guard" and it.z - 26.0 < top:     # it knocks at the stack
				_topple(p, stack.size() - 1, 4.0 if h.x > it.x else -4.0)
				_shove(p, 3.0)
				_bounce(it, h)
				return
			if it.z - 26.0 < 126.0:
				var from: float = it.x if absf(it.x - h.x) > 3.0 else h.x + h.dir
				if Hero.hurt(h, 0, from) == "hit":
					play("ouch")
					s.freeze[p] = 3
					_fx("burst", h.x, h.y - 160.0, 18, 1.0)
					_fx("stars", h.x, h.y - 190.0, 44, float(p))
					if stack.size() > 0:
						_topple(p, 0, h.vx * 0.8)
				_bounce(it, h)
				return
	if it.z <= (3.0 if it.full else 20.0) and it.vz < 0.0:
		if it.full:
			_spill(it, 0.0)
		else:
			play("clang")
			_fx("dust", it.x, it.y, 30, 0.9)
			it.st = "loose"
			it.t = 0
			it.sq = 0.3
			it.vz = 4.6
			it.vx *= 0.5
			it.ring = 0.6

func _bounce(it: Dictionary, h: Dictionary) -> void:
	play("clang")
	it.st = "loose"
	it.t = 0
	it.vz = 5.0
	it.vx = 3.0 if it.x > h.x else -3.0
	it.white = 3
	it.hold = 3
	it.ring = 0.7

func _ring(it: Dictionary, h: Dictionary, p: int) -> void:
	var b: Dictionary = Hero.blow(h)
	var fist := Vector2(h.x + h.dir * minf(b.reach - 34.0, absf(it.x - h.x) + 6.0), b.z)
	it.x = fist.x + h.dir * 16.0
	it.z = lerpf(it.z, fist.y, 0.75)
	it.side = -1.0 if it.x < SX else 1.0
	it.st = "back"
	it.t = 0
	it.x0 = it.x
	it.y0 = it.y
	it.z0 = it.z
	it.va = -it.side * 0.42
	it.hold = 5
	it.white = 4
	it.sq = -0.25
	it.ring = 1.0
	s.freeze[p] = 4
	s.shake = maxf(s.shake, 4.0)
	play("ring_" + it.kind)
	_fx("burst", fist.x, it.y - fist.y, 18, 0.8)
	_fx("arcs", it.x, it.y - it.z, 26, h.dir)
	_points(p, 150, it.x, it.y - it.z - 46.0)

func _bonk(it: Dictionary) -> void:
	var v: Dictionary = s.stove
	play("bonk")
	v.hurt = 26
	v.white = 4
	v.lv = -it.side * 0.24
	v.sv = 0.06
	it.st = "loose"
	it.t = 0
	it.hold = 3
	it.white = 3
	it.vz = 7.0
	it.vx = it.side * rand_float(2.0, 3.6)
	it.va = it.side * 0.3
	it.y = SY + 12.0
	_fx("burst", it.x, it.y - it.z, 18, 1.1)
	_fx("soot", SX, SY - 270.0, 44, 1.0)
	s.shake = maxf(s.shake, 3.0)

func _catch(it: Dictionary, h: Dictionary, p: int) -> void:
	var stack: Array = s.stacks[p]
	it.st = "stack"
	it.ox = it.x - h.x
	it.vx = 0.0
	it.vz = 0.0
	it.zo = 0.0
	it.white = 3
	stack.append(it)
	s.items.erase(it)
	for i in stack.size():       # the squeeze runs down the stack
		stack[i].land = -(stack.size() - 1 - i) * 2
	s.freeze[p] = 2
	s.dip[p] = 9
	play("note%d" % mini(stack.size(), 5))
	_fx("dust", h.x, h.y, 26, 0.6)
	_fx("shine", it.x, h.y - it.z, 20, 1.0)
	_points(p, 100, h.x, h.y - it.z - 50.0)

func _points(p: int, n: int, x: float, y: float) -> void:
	s.score[p] += n
	s.fx.append({"k": "points", "x": x, "y": maxf(y, 74.0), "t": 0, "life": 46, "n": n})

func _fx(k: String, x: float, y: float, life: int, n: float) -> void:
	s.fx.append({"k": k, "x": x, "y": y, "t": 0, "life": life, "n": n})
	if s.fx.size() > 60:
		s.fx.pop_front()

## The tray turns over and the food scatters.
func _spill(it: Dictionary, vx: float) -> void:
	play("splat")
	it.st = "loose"
	it.t = 0
	it.n = 0
	it.vx = vx + it.vx * 0.3
	it.vz = 4.0
	it.va = 0.3 if it.vx > 0.0 else -0.3
	it.white = 2
	it.empty = true
	for i in 7:
		s.bits.append({"k": it.kind, "x": it.x + rand_float(-26, 26), "y": it.y + rand_float(-8, 10), "z": it.z + 14.0, "vx": vx * 0.6 + rand_float(-3.4, 3.4), "vz": rand_float(2, 7.5),
			"t": 0, "a": rand_float(0, 6), "n": i})
	while s.bits.size() > 70:
		s.bits.pop_front()

func _bits() -> void:
	for b in s.bits:
		b.t += 1
		if b.z > 0.0 or b.vz > 0.0:
			b.x += b.vx
			b.z += b.vz
			b.vz -= 0.5
			b.a += b.vx * 0.07
			if b.z <= 0.0:
				b.z = 0.0
				b.vz = -b.vz * 0.35 if b.vz < -3.0 else 0.0
				b.vx *= 0.45
	s.bits = s.bits.filter(func(b): return b.t < 100)

# ---------------------------------------------------------------- the stack on the head

## Top of the head: x offset and height. By the state, not by the drawing of the kit: another fighter may take its place.
func _head(p: int) -> Vector2:
	var h: Dictionary = s.heroes[p]
	var out := Vector2(9, 180)
	var t: float = h.t
	match h.st:
		"guard":
			out = Vector2(9, 180).lerp(Vector2(3, 169), Kit.span(t, 0, 3))
		"walk":
			out = Vector2(13, 180 + 4.0 * absf(sin(t * 0.24 - 0.6)))
		"punch":
			var k := Kit.ease_out(Kit.span(t, 3, 5.5)) * (1.0 - Kit.ease_io(Kit.span(t, 9, 16)))
			out.x += 13.0 * k - 6.0 * Kit.swell(Kit.span(t, 0, 5))
		"kick":
			out += Vector2(-24, -8) * Kit.ease_out(Kit.span(t, 5, 10)) * (1.0 - Kit.ease_io(Kit.span(t, 15, 27)))
	return Vector2(out.x * h.dir, out.y + h.z)

func _shove(p: int, much: float) -> void:
	var stack: Array = s.stacks[p]
	for i in stack.size():
		stack[i].vx += much * (0.4 + 0.6 * i)

## Each tray hangs on the one below by a soft spring: starts, turns and blows run up the stack like a whip.
func _wobble(p: int) -> void:
	var stack: Array = s.stacks[p]
	var h: Dictionary = s.heroes[p]
	var head := _head(p)
	var moved: float = h.x + head.x - s.was[p][0]
	var rose: float = head.y - s.was[p][1]
	s.was[p] = [h.x + head.x, head.y]
	if s.freeze[p] > 0 or stack.is_empty():
		return
	moved = clampf(moved, -9.0, 9.0)
	var low := 0.0
	var low_v := 0.0
	var fall := -1
	for i in stack.size():
		var it: Dictionary = stack[i]
		it.white = maxi(it.white - 1, 0)
		it.t += 1
		it.land += 1
		it.ox -= moved * (0.55 if i == 0 else 1.0)
		it.vx += (low - it.ox) * (0.2 if i == 0 else 0.1) + (low_v - it.vx) * 0.16
		it.vx = clampf(it.vx, -14.0, 14.0)
		if i > 0 and moved != 0.0:   # the walk carries it
			it.vx += moved * 0.115
		it.ox += it.vx
		if absf(it.ox - low) > 27.0 and fall < 0 and i > 0:
			fall = i
		low = it.ox
		low_v = it.vx
		# up and down: it leaves the head when the head drops faster than it falls
		if it.zo > 0.0 or rose < -1.0:
			it.zo = maxf(it.zo - rose + it.vz, 0.0)
			it.vz -= 0.55
			if it.zo <= 0.0:
				it.zo = 0.0
				it.vz = 0.0
				it.land = 0
		else:
			it.vz = 0.0
	if fall > 0:
		_topple(p, fall, stack[fall].vx * 0.6)

## The stack falls from tray `from` upward.
func _topple(p: int, from: int, vx: float) -> void:
	var stack: Array = s.stacks[p]
	var h: Dictionary = s.heroes[p]
	play("tumble")
	while stack.size() > from:
		var i := stack.size() - 1
		var it: Dictionary = stack.pop_back()
		it.x = h.x + _head(p).x + it.ox
		it.y = clampf(h.y + 5.0, 0.0, 484.0)
		it.z = _head(p).y + i * THICK
		it.vx = 0.0
		_spill(it, vx * (0.6 + 0.35 * i))
		it.vz = 3.0 + 0.7 * i
		s.items.append(it)

## The pause: the trays fly, the top one first, to the raised hands of the market people.
func _serve(p: int) -> void:
	var stack: Array = s.stacks[p]
	var h: Dictionary = s.heroes[p]
	var step: int = s.stove.dmg
	var to: int = [0, 1, 0][step] + p * 2
	if s.players == 1:
		to = [0, 2, 1][step]
	var many := stack.size()
	for i in many:
		var it: Dictionary = stack.pop_back()
		it.x0 = h.x + _head(p).x + it.ox
		it.y0 = h.y - _head(p).y - (many - 1 - i) * THICK
		it.st = "serve"
		it.t = -i * 9
		it.n = i
		it.to = to
		s.items.append(it)

func _served(it: Dictionary) -> void:
	it.st = "gone"
	var pile: Array = s.piles[it.to]
	pile.append([it.kind, it.seed, 0])
	play("bell%d" % mini(it.n + 1, 5))
	var at: Array = PALMS[it.to]
	_points(it.who, 100 * (it.n + 1), at[0], at[1] - 11.0 * pile.size() - 26.0)
	_fx("shine", at[0], at[1] - 11.0 * pile.size(), 20, 0.6)

# ---------------------------------------------------------------- the stove

func _stove_tick() -> void:
	var v: Dictionary = s.stove
	var lean := 0.0
	var squash := 0.0
	var mouth := 0.0
	var fire := [0.1 + 0.1 * v.rage, 0.1 + 0.1 * v.rage]
	var look := Vector2(0, 0.4)
	for it in s.items:
		if it.st == "wait":
			var u := Kit.ease_io(Kit.span(it.t, 2, WAIT - 4))
			squash = maxf(squash, 0.13 * u)
			if it.full:
				mouth = 1.0
				squash = maxf(squash, 0.16 * u)
				lean -= it.side * 0.1 * u
			else:
				fire[0 if it.side < 0.0 else 1] = 0.3 + 0.7 * u
				lean -= it.side * 0.32 * u
			look = Vector2(it.side, -0.5 if not it.full else 0.7)
		elif it.st == "fly" and it.t < 14:
			look = Vector2(it.side * 0.8, -1.0)
			if it.full and it.t < 9:
				mouth = 1.0
			if not it.full and it.t < 6:
				fire[0 if it.side < 0.0 else 1] = 1.0
	var stomp := sin(PI * float(s.clock % 30) / 30.0)
	if s.clock in SERVE:
		for p in s.players:
			_serve(p)
		v.dmg += 1
		v.pant = 58
		play("sigh")
		_fx("soot", SX, SY - 270.0, 50, 1.4)
	if v.pant > 0:       # out of breath: tongue out, it heaves
		v.pant -= 1
		mouth = 0.45 + 0.25 * sin(v.pant * 0.45)
		squash = 0.1 + 0.08 * sin(v.pant * 0.45)
		look = Vector2(0.8 * sin(v.pant * 0.12), 0.9)
		fire = [0.0, 0.0]
	var rage: float = [0.0, 0.22, 0.5, 0.5][v.dmg]
	var st: String = s.pot.st
	if s.clock >= POT + 20 and st == "none":     # it swells for the last throw
		var u := Kit.span(s.clock, POT + 20, POT + 62)
		rage = 0.5 + 0.5 * u
		squash = 0.26 * Kit.ease_io(u) + 0.02 * sin(s.clock * 1.7) * u
		lean = 0.1 * sin(s.clock * 1.3) * u
		fire = [u, u]
		look = Vector2(0, 0.2)
		v.pant = 0
	elif st in ["up", "fall", "floor", "trap"]:
		rage = 0.25
		mouth = 0.5 + 0.12 * sin(s.clock * 0.4)
		look = Vector2(0, -1.0 if s.pot.z > 200.0 else 0.6)
		fire = [0.15, 0.15]
		if st in ["floor", "trap"]:      # it laughs
			squash = 0.09 * sin(s.clock * 0.55)
	elif v.hat > 0:
		v.hat += 1
		rage = 0.0
		fire = [0.0, 0.0]
		lean = 0.16 * sin(v.hat * 0.11) * exp(-v.hat * 0.012)
	else:
		lean += 0.07 * sin(PI * s.clock / 30.0)
		squash += 0.035 - 0.05 * stomp
	v.hurt = maxi(v.hurt - 1, 0)
	v.white = maxi(v.white - 1, 0)
	if v.white > 1:
		return
	v.lv += (lean - v.lean) * 0.12
	v.lv *= 0.8
	v.lean = clampf(v.lean + v.lv, -0.62, 0.62)
	v.sv += (squash - v.sq) * 0.17
	v.sv *= 0.76
	v.sq = clampf(v.sq + v.sv, -0.3, 0.42)
	v.late = lerpf(v.late, v.lean, 0.16)
	v.mouth = move_toward(v.mouth, mouth, 0.14)
	v.fl = lerpf(v.fl, fire[0], 0.2)
	v.fr = lerpf(v.fr, fire[1], 0.2)
	v.rage = lerpf(v.rage, rage, 0.08)
	v.puff *= 0.9
	v.lx = lerpf(v.lx, look.x, 0.25)
	v.ly = lerpf(v.ly, look.y, 0.25)
	if v.z > 0.0 or v.vz > 0.0:
		v.z += v.vz
		v.vz -= 0.5
		if v.z <= 0.0:
			v.z = 0.0
			v.vz = 0.0
			v.sv += 0.04
			_fx("dust", SX - 78.0, SY + 2.0, 24, 0.45)
			_fx("dust", SX + 78.0, SY + 2.0, 24, 0.45)

# ---------------------------------------------------------------- the giant pot

func _pot_tick() -> void:
	var k: Dictionary = s.pot
	k.t += 1
	k.ring *= 0.955
	k.sq *= 0.84
	k.white = maxi(k.white - 1, 0)
	if s.clock == POT + 18:
		play("boil")
	if k.st == "none":
		if s.clock >= POT + 64:
			k.st = "up"
			k.t = 0
			k.z = 210.0
			k.vz = 17.0
			k.y = SY
			k.sq = -0.35
			s.stove.sv = -0.16
			s.stove.vz = 5.0
			s.stove.puff = 2.0
			s.shake = 10.0
			s.hold = 3
			play("cannon")
			_fx("puff", SX, SY - 200.0, 30, 2.2)
			_fx("smoke", SX - 60.0, SY - 210.0, 44, 1.4)
			_fx("smoke", SX + 60.0, SY - 210.0, 44, 1.4)
		return
	var age: int = s.clock - POT - 64
	if s.over < 0 and age > 288 and k.st != "fly":     # nobody boxed it: the market cheers for the food alone
		_finish()
	match k.st:
		"up":
			k.z += k.vz
			k.a = 0.05 * sin(k.t * 0.3)
			if k.t == 32:
				play("whistle")
			if k.t >= 56:
				k.st = "fall"
				k.z = 520.0
				k.y = 446.0
				k.vz = -4.4
		"fall":
			k.vz = maxf(k.vz - 0.3, -5.4)
			k.z += k.vz
			k.a = 0.09 * sin(s.clock * 0.13)
			_box_pot()
			if k.st != "fall" or k.vz > 0.0:
				return
			for p in s.players:
				var h: Dictionary = s.heroes[p]
				if absf(h.x - k.x) < 56.0 and absf(h.y - k.y) < 34.0 and k.z < 118.0 and k.z > 60.0:
					k.st = "trap"        # over the hero, like a bell
					k.who = p
					k.a = PI
					k.ring = 0.8
					k.t = 0
					s.shake = 6.0
					play("bong1")
					return
			if k.z <= 0.0:
				k.z = 0.0
				k.st = "floor"
				k.t = 0
				k.a = 0.0
				k.sq = 0.3
				k.ring = 1.0
				s.shake = 14.0
				play("boom")
				_fx("wave", k.x, k.y, 34, 1.0)
				_fx("dust", k.x, k.y, 30, 2.6)
				for h in s.heroes:
					if absf(h.x - k.x) < 170.0:
						Hero.hurt(h, 0, k.x, false)
		"floor":
			_box_pot()
		"trap":
			var h: Dictionary = s.heroes[k.who]
			k.x = h.x
			k.y = h.y + 1.0
			k.z = 46.0 + 5.0 * absf(sin(h.t * 0.24)) + h.z
			_box_pot()
		"fly":
			var u := Kit.span(k.t, 0, 40)
			k.x = lerpf(k.fx, SX, Kit.ease_io(u))
			k.y = lerpf(k.fy, SY + 1.0, u)
			k.z = lerpf(k.fz, 172.0, u) + 230.0 * 4.0 * u * (1.0 - u) * 0.62
			k.a = k.fa + (3.0 * PI * (1.0 if k.va >= 0.0 else -1.0) - k.fa) * Kit.ease_io(minf(u * 1.12, 1.0))
			if u >= 1.0:
				k.st = "hat"
				k.t = 0
				k.sq = 0.3
				k.ring = 1.0
				k.white = 5
				s.stove.hat = 1
				s.stove.white = 5
				s.stove.sv = 0.17
				s.stove.hurt = 34
				s.hold = 7
				s.shake = 16.0
				play("hat")
				_fx("wave", SX, SY + 4.0, 40, 1.3)
				_fx("dust", SX, SY + 6.0, 30, 2.4)
				_fx("soot", SX - 110.0, SY - 160.0, 60, 1.6)
				_fx("soot", SX + 110.0, SY - 160.0, 60, 1.6)
				_points(k.who, 1000, SX, 120.0)
				_finish()

## The fists on the pot: each blow stops the world.
func _box_pot() -> void:
	var k: Dictionary = s.pot
	for h in s.heroes:
		var blow: String = Hero.touches(h, k, k.x, k.y, 96.0, k.z, k.z + 140.0)
		if blow == "" or k.white > 0:
			continue
		k.hits += 1
		k.white = 4
		k.ring = 1.0
		k.sq = -0.2
		s.hold = 6
		s.shake = 9.0 + 2.0 * k.hits
		play("bong%d" % mini(k.hits, 3))
		var at := Vector2(clampf(h.x + h.dir * 92.0, k.x - 104.0, k.x + 104.0), k.y - Hero.blow(h).z)
		_fx("burst", at.x, at.y, 18, 1.7)
		_fx("arcs", k.x, k.y - k.z - 70.0, 30, h.dir * 3.0)
		_fx("wave", k.x, k.y, 30, 0.8)
		_points(h.slot, 200, at.x, at.y - 60.0)
		if k.st == "trap":
			k.a = 0.0
		if k.hits >= 3:
			k.st = "fly"
			k.t = 0
			k.who = h.slot
			k.fx = k.x
			k.fy = k.y
			k.fz = k.z + 6.0
			k.fa = k.a
			k.va = h.dir
		else:
			k.st = "fall"
			k.vz = 5.2
			k.z += 8.0
		return

func _finish() -> void:
	s.over = s.t
	play("cheer")
	for h in s.heroes:
		Hero.cheer(h)

# ---------------------------------------------------------------- the simple player

func _toward(h: Dictionary, x: float, y: float, near := 8.0) -> int:
	var out := 0
	if absf(x - h.x) > near:
		out |= Kit.RIGHT if x > h.x else Kit.LEFT
	if absf(y - h.y) > 7.0:
		out |= Kit.DOWN if y > h.y else Kit.UP
	return out

func bot(p: int) -> int:
	var h: Dictionary = s.heroes[p]
	if s.over >= 0:
		return 0
	var k: Dictionary = s.pot
	if s.clock > POT - 10:
		var side := (-1.0 if p == 0 else 1.0) if s.players > 1 else (-1.0 if h.x < SX else 1.0)
		var out := _toward(h, k.x + side * (166.0 if k.hits == 0 else 160.0), 444.0)
		if k.st == "trap" and k.who == p:
			return Kit.PUNCH if s.t % 24 == 0 else 0
		if out != 0:
			return out
		if h.dir != -int(side):
			return Kit.LEFT if side > 0.0 else Kit.RIGHT
		var turn: bool = s.players == 1 or int(k.hits) % 2 == p     # one after the other
		if k.st in ["fall", "floor"] and turn and k.vz < 0.0 and k.z < 116.0 and s.t % 4 == 0:
			return Kit.PUNCH
		return 0
	var it := {}
	var left := 999.0
	for one in s.items:
		if one.who != p or not one.st in ["wait", "fly"]:
			continue
		var e: float = (WAIT - one.t + one.T) if one.st == "wait" else one.T - one.t
		if e < left and e > -6.0:
			left = e
			it = one
	if it.is_empty():
		return 0
	if it.full:
		var go := _toward(h, it.x1 + (30.0 if it.slip else 0.0), it.y1)
		if go == 0 and left < 24.0 or left < 5.0:
			return Kit.GUARD
		return go
	var from := -1.0 if h.x < it.x1 else 1.0
	if absf(it.x1 + from * 78.0 - SX) < 130.0 and it.y1 < 412.0 or it.x1 + from * 78.0 > 930.0 or it.x1 + from * 78.0 < 30.0:
		from = -from
	var walk := _toward(h, it.x1 + from * 78.0, it.y1)
	if left > 7.0 and walk != 0:
		return walk
	if h.dir != -int(from) and left > 6.0:
		return Kit.LEFT if from > 0.0 else Kit.RIGHT
	if left <= (6.0 if not it.slip else -3.0) and not (int(h.last) & Kit.PUNCH):
		return Kit.PUNCH
	return 0

# ---------------------------------------------------------------- drawing

func draw(c: CanvasItem) -> void:
	var clock: float = s.clock
	var shake: float = s.shake
	var jolt := Vector2(sin(s.t * 2.3), cos(s.t * 3.1)) * shake * 0.5
	_draw_piles(c)
	_draw_marks(c)
	_draw_floor_bits(c)
	var order := [[SY, 0, null]]
	for h in s.heroes:
		order.append([h.y, 1, h])
	for it in s.items:
		if it.st != "serve":
			order.append([it.y + (3.0 if it.st != "wait" else 0.5), 2, it])
	for b in s.bits:
		if b.z > 0.0:
			order.append([b.y, 3, b])
	if not s.pot.st in ["none", "hat"]:
		order.append([s.pot.y + (2.0 if s.pot.st != "up" else -1.0), 4, s.pot])
	order.sort_custom(func(a, b): return a[0] < b[0])
	for one in order:
		match one[1]:
			0:
				_draw_stove(c, jolt)
			1:
				_draw_hero(c, one[2], clock)
			2:
				_draw_item(c, one[2], clock)
			3:
				_draw_bit(c, one[2])
			4:
				_draw_pot(c, jolt)
	for it in s.items:
		if it.st == "serve":
			_draw_serve(c, it, clock)
	_draw_fx(c)
	if s.over >= 0:
		_draw_party(c)

func _draw_stove(c: CanvasItem, jolt: Vector2) -> void:
	var v: Dictionary = s.stove
	Kit.shadow(c, Vector2(SX, SY), 270.0, v.z * 3.0)
	var shiver := Vector2.ZERO
	if s.clock < 24:
		shiver.x = 2.0 * sin(s.clock * 1.9)
	if s.stove.white > 0:
		shiver += jolt
	var blink := 1.0 if int(s.clock) % 97 < 4 else 0.0
	var hurt: float = v.hurt
	_stove.draw(c, Vector2(SX, SY - v.z) + shiver, {"lean": v.lean, "sq": v.sq, "late": v.late, "clock": float(s.clock), "rage": v.rage, "hop": v.z, "white": v.white > 1,
		"hat": v.hat > 0, "fl": v.fl, "fr": v.fr, "mouth": v.mouth, "puff": v.puff, "dmg": mini(v.dmg, 2), "look": Vector2(v.lx, v.ly), "hurt": minf(hurt / 14.0, 1.0), "blink": blink})
	if s.pot.st == "hat":
		var lid: Vector2 = Stove.bend(Vector2(0, -240), v.lean, v.sq)
		var k: Dictionary = s.pot
		Food.giant(c, Vector2(SX, SY - v.z) + lid + shiver, PI + Stove.tilt(1.0, v.lean) + 0.05 * sin(s.clock * 0.9) * float(k.ring), Vector2(1.0 + k.sq, 1.0 - k.sq), k.ring, s.t, k.white > 1, k.hits)

func _draw_hero(c: CanvasItem, h: Dictionary, clock: float) -> void:
	var p: int = h.slot
	var dip := 5.0 * Kit.swell(s.dip[p] / 9.0)
	if dip > 0.1:
		var low: Dictionary = h.duplicate()
		low.z = h.z - dip
		Hero.draw(c, low, clock)
	else:
		Hero.draw(c, h, clock)
	var stack: Array = s.stacks[p]
	if stack.is_empty():
		return
	var at := Vector2(h.x + _head(p).x, h.y - _head(p).y + dip)
	var before := 0.0
	for i in stack.size():
		var it: Dictionary = stack[i]
		var lean: float = clampf((it.ox - before) / THICK, -1.2, 1.2) * 0.55
		before = it.ox
		var land: float = it.land
		var sq := 0.0
		var hop := 0.0
		if land >= 0.0:
			sq = 0.3 * exp(-0.2 * land) * cos(land * 0.55)
			hop = maxf(2.6 * land - 0.27 * land * land, 0.0) if land < 10.0 else 0.0
		var q := at + Vector2(it.ox, -i * THICK - it.zo)
		Food.full(c, it.kind, q, lean, hop, sq, clock, it.seed, it.white > 1)
		if i == stack.size() - 1:
			Food.steam(c, q + Vector2(0, -36), Vector2(it.vx * 0.6, 0), clock, it.seed, 0.85)

func _draw_item(c: CanvasItem, it: Dictionary, clock: float) -> void:
	var at := Vector2(it.x, it.y - it.z)
	if it.full and not it.has("empty"):
		if it.st == "wait":
			var u := Kit.overshoot(Kit.span(it.t, 5, 17))
			if u <= 0.02:
				return
			Food.full(c, it.kind, at + Vector2(0, 2.0 * sin(clock * 0.9)), 0.0, 0.0, 0.0, clock, it.seed, false, u)
			return
		var w: float = float(it.t) / it.T
		var off := Kit.span(w, 0.3, 0.52)
		var on := Kit.span(w, 0.6, 0.78)
		var lift := 50.0 * Kit.ease_io(off) * (1.0 - Kit.ease_in(on))
		if w >= 0.78:
			var after: float = it.t - it.T * 0.78
			lift = maxf(1.7 * after - 0.3 * after * after, 0.0)
		var turn: float = it.side * TAU * Kit.ease_io(Kit.span(w, 0.36, 0.66)) + 0.16 * sin(it.t * 0.13) * (1.0 - Kit.swell(Kit.span(w, 0.3, 0.7)))
		var sway: float = it.side * 9.0 * Kit.swell(Kit.span(w, 0.3, 0.76))
		Food.steam(c, at + Vector2(0, -32.0 - lift), Vector2(it.vx, -it.vz), clock, it.seed, 1.15)
		Food.full(c, it.kind, at + Vector2(-sway * 0.0, 0), turn, lift, it.sq, clock, it.seed, it.white > 0)
		return
	var fade := 1.0 - Kit.span(it.t, 60, 74) if it.st == "loose" else 1.0
	if it.full:
		c.draw_set_transform(at, it.a, Vector2(1.0 + it.sq, 1.0 - it.sq) * maxf(fade, 0.05))
		match it.kind:
			"acaraje":
				Food._tray(c, Food.BRASS, true)
			"moqueca":
				Food._bowl(c, true)
			_:
				Food._platter(c, true)
		c.draw_set_transform(Vector2.ZERO)
		return
	var size := 1.12
	if it.st == "wait":
		size *= maxf(Kit.overshoot(Kit.span(it.t, 0, 12)), 0.05)
	var push := Vector2.ZERO
	if it.hold > 0:
		push = Vector2(sin(s.t * 2.9) * 3.0, 0)
	Food.empty(c, it.kind, at + push, it.a, it.sq, it.white > 1, it.ring if it.st != "fly" else 0.0, fade, size)
	if it.st in ["wait", "fly"]:
		Food.glint(c, at + Vector2(-16, -18), 15.0 * Kit.swell(float((int(it.t) + int(it.seed)) % 26) / 13.0) if (int(it.t) + int(it.seed)) % 26 < 13 else 0.0)

func _draw_serve(c: CanvasItem, it: Dictionary, clock: float) -> void:
	var to: Array = PALMS[it.to]
	var u := Kit.span(it.t, 0, 34)
	var from := Vector2(it.x0, it.y0)
	if it.t < 0:       # still on the head, squatting before it leaves
		from.y += 3.0
	var end := Vector2(to[0], to[1] - 11.0 * s.piles[it.to].size())
	var at := from.lerp(end, Kit.ease_io(u) * 0.4 + u * 0.6)
	at.y -= 120.0 * 4.0 * u * (1.0 - u) * 0.6
	Food.full(c, it.kind, at, 0.3 * sin(u * TAU), 26.0 * Kit.swell(Kit.span(u, 0.25, 0.85)), 0.2 * Kit.swell(Kit.span(it.t, -6, 2)), clock, it.seed, false, lerpf(1.0, 0.5, u))

## What the market people hold on their raised hands.
func _draw_piles(c: CanvasItem) -> void:
	for n in 4:
		var pile: Array = s.piles[n]
		var at := Vector2(PALMS[n][0], PALMS[n][1])
		for i in pile.size():
			var hop := 0.0
			if s.over >= 0:
				hop = absf(sin((s.t - s.over) * 0.13 + n)) * (6.0 + 5.0 * i)
			var q := at + Vector2(sin(s.clock * 0.06 + n * 2.0 + i * 0.3) * i * 0.8, -11.0 * i - hop)
			Food.full(c, pile[i][0], q, 0.0, hop * 0.4, 0.0, s.clock, pile[i][1], false, 0.5)

## Where things come down: a gold ring with two raised hands = catch it here; a cold one with a fist = punch it. The outer ring closes in time.
func _draw_marks(c: CanvasItem) -> void:
	for it in s.items:
		if it.st in ["fly", "loose", "back"]:
			Kit.shadow(c, Vector2(it.x, it.y), 84.0 if it.full else 66.0, it.z)
		if it.st != "fly":
			continue
		var u := clampf(float(it.t) / it.T, 0.0, 1.0)
		var show := Kit.ease_out(Kit.span(it.t, 0, 12))
		var col := GOLD if it.full else Color("9fe4ff")
		c.draw_set_transform(Vector2(it.x1, it.y1), 0.0, Vector2(1.0, 0.36) * show)
		c.draw_circle(Vector2.ZERO, 47, Color(Kit.INK, 0.42))
		c.draw_arc(Vector2.ZERO, 44, 0, TAU, 28, Kit.INK, 11.0)
		c.draw_arc(Vector2.ZERO, 44, 0, TAU, 28, col, 6.0)
		var r := 46.0 + 64.0 * (1.0 - u)
		for i in 4:
			var a := TAU * i / 4.0 + u * 2.0
			c.draw_arc(Vector2.ZERO, r, a, a + 0.8, 6, Color(col, 0.35 + 0.6 * u), 6.0)
		if it.full:
			for d: float in [-1.0, 1.0]:
				_palm(c, Vector2(15.0 * d, 4), d, col)
		else:
			_fist(c, col)
		c.draw_set_transform(Vector2.ZERO)
	var k: Dictionary = s.pot
	if k.st in ["fall", "up"] or k.st == "fly":
		var at := Vector2(k.x, k.y if k.st != "up" else 446.0)
		var u := Kit.span(k.t, 20, 56) if k.st == "up" else 1.0
		if u > 0.0:
			c.draw_set_transform(at, 0.0, Vector2(1.0, 0.27))
			var r := lerpf(50.0, 126.0, u) * (1.0 - 0.3 * Kit.span(k.z, 150, 520) if k.st == "fall" else 0.7)
			c.draw_circle(Vector2.ZERO, r, Color(0.08, 0.03, 0.12, 0.5))
			if k.st != "fly":
				var beat := fposmod(s.clock * 0.045, 1.0)
				c.draw_arc(Vector2.ZERO, 132.0, 0, TAU, 36, Color(Kit.INK, u), 13.0)
				c.draw_arc(Vector2.ZERO, 132.0, 0, TAU, 36, Color(Color("9fe4ff"), u), 7.0)
				c.draw_arc(Vector2.ZERO, 134.0 + 60.0 * (1.0 - beat), 0, TAU, 36, Color(Color("9fe4ff"), u * beat), 6.0)
			c.draw_set_transform(Vector2.ZERO)
	elif k.st in ["floor", "trap"]:
		Kit.shadow(c, Vector2(k.x, k.y), 250.0)

func _palm(c: CanvasItem, at: Vector2, d: float, col: Color) -> void:
	for i in 4:
		var x := -7.0 + i * 4.6
		c.draw_line(at + Vector2(x, 2), at + Vector2(x * 1.25, -19 + 4 * absf(i - 1.6)), col, 4.0)
	c.draw_circle(at + Vector2(0, 7), 9.5, col)
	c.draw_line(at + Vector2(-6 * d, 9), at + Vector2(-14 * d, 0), col, 4.5)

func _fist(c: CanvasItem, col: Color) -> void:
	c.draw_colored_polygon(PackedVector2Array([Vector2(-17, -13), Vector2(16, -15), Vector2(20, -8), Vector2(20, 9), Vector2(12, 16), Vector2(-12, 16), Vector2(-19, 8)]), col)
	for i in 3:
		c.draw_line(Vector2(-8.5 + i * 9.0, -14), Vector2(-8.5 + i * 9.0, 0), Kit.INK, 2.5)
	c.draw_polyline(PackedVector2Array([Vector2(-18, 1), Vector2(6, 1), Vector2(10, 6), Vector2(4, 9)]), Kit.INK, 2.5)

const BITS := {"acaraje": Color("d9812a"), "moqueca": Color("ff8a1c"), "fish": Color("f2932f")}

func _draw_floor_bits(c: CanvasItem) -> void:
	for b in s.bits:
		if b.z <= 0.0:
			_draw_bit(c, b)

func _draw_bit(c: CanvasItem, b: Dictionary) -> void:
	var fade := 1.0 - Kit.span(b.t, 80, 100)
	var at := Vector2(b.x, b.y - b.z)
	var n: int = b.n
	var col: Color = BITS[b.k]
	if n % 3 == 1:
		col = Food.LEAF
	elif n % 3 == 2:
		col = Food.SHRIMP
	if b.z <= 0.0 and n % 3 == 0:      # a splash of sauce that stays
		c.draw_colored_polygon(Food.oval(at, 17, 5, 10), Color(col.darkened(0.15), 0.85 * fade))
	c.draw_set_transform(at, b.a, Vector2.ONE)
	if n % 3 == 0:
		var p := Food.oval(Vector2.ZERO, 10, 8, 9)
		c.draw_colored_polygon(Food.oval(Vector2.ZERO, 13, 11, 9), Color(Kit.INK, fade))
		c.draw_colored_polygon(p, Color(col, fade))
		c.draw_circle(Vector2(-3, -3), 2.5, Color(col.lightened(0.5), fade))
	elif n % 3 == 1:
		c.draw_colored_polygon(PackedVector2Array([Vector2(-11, 0), Vector2(0, -7), Vector2(11, 0), Vector2(0, 7)]), Color(Kit.INK, fade))
		c.draw_colored_polygon(PackedVector2Array([Vector2(-8, 0), Vector2(0, -4), Vector2(8, 0), Vector2(0, 4)]), Color(col, fade))
	else:
		c.draw_arc(Vector2.ZERO, 6.0, 0.4, 4.6, 8, Color(Kit.INK, fade), 10.0)
		c.draw_arc(Vector2.ZERO, 6.0, 0.4, 4.6, 8, Color(col, fade), 5.5)
	c.draw_set_transform(Vector2.ZERO)

func _draw_pot(c: CanvasItem, jolt: Vector2) -> void:
	var k: Dictionary = s.pot
	var size := 1.0
	if k.st == "up":
		size = 0.5 + 0.5 * Kit.ease_out(Kit.span(k.t, 0, 10))
	var at := Vector2(k.x, k.y - k.z - 72.0)
	if k.white > 0:
		at += jolt * 1.4
	Food.giant(c, at, k.a, Vector2(1.0 + k.sq, 1.0 - k.sq) * size, k.ring, s.t, k.white > 1, k.hits)

func _draw_fx(c: CanvasItem) -> void:
	for f in s.fx:
		var t: float = f.t
		var u: float = t / f.life
		var at := Vector2(f.x, f.y)
		var n: float = f.n
		match f.k:
			"burst":
				Kit.burst(c, at, t, 52.0 * n, GOLD, int(f.x))
			"arcs":      # the ring: broken arcs of sound
				var big := maxf(absf(n), 1.0)
				for i in 3:
					var v := Kit.span(t, i * 3.0, f.life - 6 + i * 3.0)
					if v <= 0.0 or v >= 1.0:
						continue
					var r := (36.0 + 62.0 * Kit.ease_out(v)) * (0.62 + 0.38 * big)
					for q in 4:
						var a := TAU * q / 4.0 + 0.5 + i * 0.35
						c.draw_arc(at, r, a, a + 0.95, 7, Color(Kit.INK, 0.8 * (1.0 - v)), 8.0 * (1.0 - v) + 2.0)
						c.draw_arc(at, r, a, a + 0.95, 7, Color(Color("d8f4ff"), 1.0 - v), 5.0 * (1.0 - v) + 1.0)
			"dust":
				Ink.dust(c, at, t * 30.0 / f.life, 44.0 * n, DUST, int(f.x), 6)
			"wave":
				Ink.ring(c, at, t, f.life, 60.0, 330.0 * n, Color("ffe9c4"), 14.0)
			"smoke", "soot", "puff":
				var col := Color("f6ead8") if f.k != "soot" else Color("5b4a66")
				for i in 4:
					var go := Kit.ease_out(u)
					var q := at + Vector2((Kit.noise(int(f.x) + i * 7) - 0.5) * 60.0 * n * go, -(16.0 + 22.0 * i) * go * n)
					var r := (8.0 + 9.0 * Kit.noise(i * 3 + 5)) * n * (0.5 + go) * (1.0 - u * u)
					if r > 0.8:
						c.draw_circle(q, r + 2.5, Color(Kit.INK, 0.5 * (1.0 - u)))
						c.draw_circle(q, r, Color(col, 0.95 - 0.6 * u))
						c.draw_circle(q + Vector2(-0.3, -0.3) * r, r * 0.5, Color(col.lightened(0.25), 0.8 - 0.7 * u))
			"shine":
				for i in 5:
					var a := -PI * (0.1 + 0.2 * i)
					var dir := Vector2(cos(a), sin(a))
					Food.glint(c, at + dir * (30.0 + 44.0 * Kit.ease_out(u)) * n, 13.0 * n * (1.0 - u))
			"stars":
				var h: Dictionary = s.heroes[int(n)]
				for i in 3:
					var a := t * 0.17 + TAU * i / 3.0
					_star(c, Vector2(h.x + cos(a) * 30.0, h.y - h.z - 196.0 + sin(a) * 9.0), 9.0 * (1.0 - Kit.span(u, 0.8, 1.0)))
			"points":
				var up := Kit.ease_out(Kit.span(t, 0, 12))
				var pop := maxf(Kit.overshoot(Kit.span(t, 0, 10)), 0.05)
				var pts: int = f.n
				c.draw_set_transform(at - Vector2(0, 22.0 * up), 0.0, Vector2(pop, pop))
				Kit.text(c, str(pts), Vector2.ZERO, 23 if pts < 200 else (28 if pts < 1000 else 50), Color(Color.WHITE if pts < 200 else GOLD, 1.0 - Kit.span(t, 36, 46)))
				c.draw_set_transform(Vector2.ZERO)

func _star(c: CanvasItem, at: Vector2, r: float) -> void:
	if r < 1.0:
		return
	var p := PackedVector2Array()
	for i in 10:
		var a := TAU * i / 10.0 - PI * 0.5
		p.append(at + Vector2(cos(a), sin(a)) * (r if i % 2 == 0 else r * 0.45))
	Kit.shape(c, p, GOLD, 2.5)

## The market celebrates: wish ribbons rain, stars turn over the brim.
func _draw_party(c: CanvasItem) -> void:
	var t: float = s.t - s.over
	var won: bool = s.pot.st == "hat"
	for i in (46 if won else 16):
		var from := -30.0 - 330.0 * Kit.noise(i + 7)
		var y := from + t * (3.4 + 1.6 * Kit.noise(i + 50))
		if y < -20.0:
			continue
		var x := 960.0 * Kit.noise(i * 3 + 1) + sin(t * 0.07 + i) * 16.0
		if y > 500.0:
			y = 500.0
		var a := t * (0.09 + 0.08 * Kit.noise(i + 90)) + i
		var wave := Vector2(cos(a) * 11.0, sin(a * 0.7) * 6.0)
		var p := PackedVector2Array([Vector2(x, y) - wave, Vector2(x + 4.0 * sin(a), y - 5.0), Vector2(x, y) + wave])
		c.draw_polyline(p, Kit.INK, 8.0)
		c.draw_polyline(p, Stove.RIBBONS[i % 7], 5.0)
	if won:
		var top := Vector2(SX, SY - 205.0)
		for i in 5:
			var a := t * 0.09 + TAU * i / 5.0
			_star(c, top + Vector2(cos(a) * 150.0, sin(a) * 26.0), 13.0)

# ---------------------------------------------------------------- sounds

## A struck piece of metal: partials that do not agree, each dies in its own time.
func _metal(hz: float, long: float, loud: float) -> PackedFloat32Array:
	return Synth.mix([Synth.tone(hz, hz * 0.995, long, 0.34 * loud), Synth.tone(hz * 2.32, hz * 2.31, long * 0.7, 0.24 * loud),
		Synth.tone(hz * 3.86, hz * 3.85, long * 0.42, 0.16 * loud), Synth.tone(hz * 5.4, hz * 5.38, long * 0.2, 0.12 * loud), Synth.hiss(0.025, 0.45 * loud, 0.1)])

func _wood(hz: float, long := 0.3) -> PackedFloat32Array:
	return Synth.mix([Synth.tone(hz, hz, long, 0.36), Synth.tone(hz * 3.9, hz * 3.9, long * 0.3, 0.12), Synth.hiss(0.02, 0.2, 0.4)])

func make_sounds() -> Dictionary:
	var out := {
		"drum": Synth.mix([Synth.tone(96, 52, 0.2, 0.34), Synth.hiss(0.02, 0.1, 0.6)]),
		"shaker": Synth.after(Synth.hiss(0.05, 0.07, 0.0), Synth.hiss(0.04, 0.04, 0.0), 0.06),
		"fire": Synth.mix([Synth.hiss(0.35, 0.16, 0.7), Synth.tone(70, 150, 0.3, 0.1, "saw", 0.1)]),
		"spring": Synth.mix([Synth.tone(170, 620, 0.2, 0.28, "triangle"), Synth.hiss(0.06, 0.2, 0.3)]),
		"spit": Synth.mix([Synth.tone(150, 360, 0.13, 0.45), Synth.hiss(0.13, 0.25, 0.6)]),
		"plop": Synth.tone(300, 760, 0.07, 0.3),
		"ring_pan": _metal(392, 0.75, 1.0),
		"ring_pot": _metal(294, 0.8, 1.0),
		"ring_lid": _metal(587, 0.7, 0.9),
		"bonk": Synth.mix([_metal(140, 0.35, 0.9), Synth.tone(110, 48, 0.18, 0.5)]),
		"clang": Synth.after(_metal(520, 0.22, 0.45), _metal(560, 0.18, 0.28), 0.09),
		"splat": Synth.mix([Synth.hiss(0.18, 0.4, 0.75), Synth.tone(190, 70, 0.14, 0.3)]),
		"ouch": Synth.mix([_metal(230, 0.4, 0.8), Synth.tone(420, 130, 0.22, 0.25, "triangle")]),
		"tumble": Synth.after(Synth.after(_wood(520, 0.14), _wood(430, 0.14), 0.07), _wood(330, 0.16), 0.14),
		"up": Synth.tone(420, 900, 0.1, 0.18, "triangle"),
		"sigh": Synth.mix([Synth.hiss(0.6, 0.22, 0.6), Synth.tone(330, 120, 0.55, 0.16, "saw", 0.05)]),
		"boil": Synth.mix([Synth.hiss(0.8, 0.3, 0.8), Synth.tone(80, 420, 0.78, 0.22, "saw", 0.3)]),
		"cannon": Synth.mix([Synth.tone(150, 34, 0.5, 0.8), Synth.hiss(0.4, 0.5, 0.75)]),
		"whistle": Synth.tone(1500, 380, 1.0, 0.24, "sine", 0.2),
		"bong1": _metal(98, 0.9, 1.2),
		"bong2": _metal(123, 0.9, 1.25),
		"bong3": Synth.mix([_metal(147, 1.2, 1.2), Synth.tone(74, 60, 0.5, 0.4)]),
		"boom": Synth.mix([_metal(82, 0.9, 1.2), Synth.tone(90, 30, 0.4, 0.6), Synth.hiss(0.3, 0.4, 0.8)]),
		"hat": Synth.mix([_metal(110, 1.1, 1.1), Synth.tone(120, 32, 0.45, 0.6), Synth.after(Synth.hiss(0.3, 0.4, 0.6), _metal(330, 0.5, 0.5), 0.16)]),
	}
	var scale := [523.3, 587.3, 659.3, 784.0, 880.0]
	for i in 5:
		out["note%d" % (i + 1)] = _wood(scale[i], 0.34)
		out["bell%d" % (i + 1)] = Synth.mix([_wood(scale[i] * 2.0, 0.3), Synth.tone(scale[i] * 3.0, scale[i] * 3.0, 0.22, 0.1)])
	var song := PackedFloat32Array()
	for n in [[0.0, 523.3], [0.17, 659.3], [0.34, 784.0], [0.6, 880.0], [0.77, 784.0], [1.0, 1046.5], [1.36, 880.0], [1.53, 1046.5]]:
		song = Synth.after(song, Synth.mix([_wood(n[1], 0.36), Synth.tone(n[1] * 0.5, n[1] * 0.5, 0.3, 0.14, "triangle")]), n[0])
	for n in 8:
		song = Synth.after(song, out.drum if n % 4 != 3 else out.shaker, 0.255 * n)
	out.cheer = song
	return out
