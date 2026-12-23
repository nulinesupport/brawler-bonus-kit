extends "res://kit/piece.gd"
## PINE NUTS. A party game for two under the araucarias of Curitiba.
##
## Storyboard (28 s)
##  0-2 s    Two friends with empty baskets look up. The cone in the middle already swells, creaks and glows; a loose nut falls out of it
##           into a basket. Burst: a firework of nuts and husks. Nothing to read: it rains food and you hold a basket.
##  2-7 s    One cone at a time, left, right. The first jay lands on the road, struts, steals a nut, buries it on the grass
##           and stamps on it: a small araucaria springs up there. That is what the azure jay really does.
##  7-15 s   Two cones, one soon after the other: which one do you run to? Two jays. Whoever stands still gets one on the rim of the basket.
## 15-18 s   Five cones go off in a row like firecrackers, across the whole street.
## 18-22 s   The bough bends: a giant golden cone comes down, the evening darkens, everything trembles.
## 22-25 s   It bursts three times. Heaps are over their heads by now, so they run backwards, blind, and hit each other in the golden rain.
## 25-28 s   Bell. They compare. The one with the higher heap lifts it over his head and hops; the other sinks beside his basket, a jay
##           lands on his head, thinks, and gives him one nut back. So he cheers too.
##
## The hits
##  Burst:  the cone swells 1 to 1.5 s, shakes, goes white; 3 ticks of stillness (giant 5); star, ring, husks, sparks; the bough jumps up, needles fall later.
##  Catch:  the basket squashes, the heap hops, each catch in a row sounds one note higher.
##  Bump:   4 ticks of stillness, both fly apart, baskets tilt, up to 8 nuts jump out of each and bounce on the road for anybody.
##  Fright: 3 ticks, white flash, the jay puffs up, feathers fly, it drops what it took, flees to a perch, puts its wings on its hips and complains.
const Ink := preload("res://pieces/pine_nuts/ink.gd")
const Art := preload("res://pieces/pine_nuts/art.gd")
const PLAY := 1500
const ENDING := 180
const POINTS := 10
const BLIND := 19            # from this many nuts on you walk backwards
const HEAP := 46             # a basket holds no more
const DEEP := 420.0          # the cones hang over the middle of the road
const HANG := [Vector2(112, 146), Vector2(296, 130), Vector2(480, 122), Vector2(668, 132), Vector2(846, 148)]
const ROOT := [Vector2(104, 98), Vector2(296, 60), Vector2(480, 26), Vector2(668, 62), Vector2(846, 82)]   # where the stems leave the boughs
const BIG := Vector2(480, 168)
## when, which cone, nuts, ticks of swelling
const SHOW := [[2, 2, 7, 88], [165, 1, 7, 84], [300, 3, 7, 80], [440, 0, 7, 76], [505, 3, 7, 76], [640, 4, 7, 72], [695, 1, 7, 72], [830, 2, 8, 64],
	[930, 0, 5, 56], [952, 1, 5, 56], [974, 2, 5, 56], [996, 3, 5, 56], [1018, 4, 5, 56]]
const BIG_AT := 1120
const BIG_GOES := 1310
const BIG_NUTS := [12, 11, 10]
const JAYS_AT := [250, 520, 900]
const PERCH := [Vector3(416, 350, 185), Vector3(478, 350, 70), Vector3(596, 350, 70), Vector3(186, 350, 106), Vector3(538, 350, 70)]
const BLUE := Color("2f7be8")
const GOLD := Color("ffd45c")

var art := Art.new()         # shapes only, built from constants

func info() -> Dictionary:
	return {"kind": "bonus", "title": "Pine nuts", "city": "curitiba", "seconds": 28}

func start() -> void:
	s.nuts = []
	s.bits = []
	s.pops = []
	s.jays = []
	s.plants = []
	s.slots = []
	s.big = {"st": "away", "t": 0, "dip": 0.0, "dv": 0.0}
	s.hold = 0
	s.shake = 0
	s.next = 0
	s.id = 0
	s.dark = 0.0
	s.rival = 0
	s.win = -1               # after the bell: 0, 1, or 2 for a draw
	s.flip = rand_int(0, 1)
	s.men = []
	for i in HANG.size():
		s.slots.append({"st": "hang", "t": 0, "n": 0, "long": 80, "dip": 0.0, "dv": 0.0, "grow": 1.0})
	s.heroes[0].x = 330.0
	s.heroes[0].y = 428.0
	if s.players > 1:
		s.heroes[1].x = 630.0
		s.heroes[1].y = 412.0
	else:
		s.foe = Hero.make(1, 630.0, 412.0, -1)
	for i in 2:
		var d := 1.0 if i == 0 else -1.0
		s.men.append({"n": 0, "sway": 0.0, "sv": 0.0, "hop": 0.0, "hv": 0.0, "fresh": 99, "chain": 0, "chain_t": 0, "still": 0, "bump": 0, "turn": d, "face": 1.0,
			"vx": 0.0, "vy": 0.0, "step": i * 2.0, "squash": 99, "hits": {}, "whim": 50, "whim_t": 20 + i * 13, "drop": 0, "gaze": 1.0, "land": 99, "pose": _want_first()})

func _want_first() -> Dictionary:
	return {"hip": Vector2(-2, -84), "chest": Vector2(2, -132), "head": Vector2(8, -163), "hand_a": Vector2(26, -80), "hand_b": Vector2(58, -84),
		"foot_a": Vector2(18, -4), "foot_b": Vector2(-20, -4), "basket": Vector2(40, -114), "tilt": 0.0, "nod": -0.3, "toe_a": 0.0, "toe_b": 0.0,
		"eye": 1.0, "brow": 0.0, "mouth": 0.0, "smile": 0.6, "look": Vector2(0.5, -0.6)}

func _crew() -> Array:
	return s.heroes if s.players > 1 else [s.heroes[0], s.foe]

# ================================================================ one tick

func tick(inputs: Array) -> void:
	for list in [s.pops, s.bits]:
		for p in list:
			p.t += 1
	s.pops = s.pops.filter(func(p): return p.t < p.life)
	s.shake = maxi(s.shake - 1, 0)
	if s.hold > 0:
		s.hold -= 1
		return
	var crew := _crew()
	_whims()
	for i in 2:
		var input := 0
		if s.t < PLAY:
			input = inputs[i] if i < s.players else _brain(1)
		_man(i, crew[i], input)
	if s.t < PLAY:
		_blows(crew)
		_bump(crew)
	_slots()
	_big()
	_nuts(crew)
	_bits()
	_jays(crew)
	for p in s.plants:
		p.t += 1
		if p.t == 34:
			play("sprout")
	if s.t == 1:
		play("start")
	if s.t == PLAY:
		play("bell")
		var a: int = s.men[0].n
		var b: int = s.men[1].n
		s.win = 0 if a > b else 1 if b > a else 2
	if s.t >= PLAY:
		_after(crew, s.t - PLAY)
	else:
		for i in s.players:
			s.score[i] = int(s.men[i].n) * POINTS
		if s.players == 1:
			s.rival = int(s.men[1].n) * POINTS

func finished() -> bool:
	return s.t >= PLAY + ENDING

func _pop(kind: String, x: float, y: float, size: float, life := 30) -> void:
	s.pops.append({"k": kind, "x": x, "y": y, "s": size, "t": 0, "life": life, "n": s.t})

func _near(v: float, to: float, k: float) -> float:
	return v + (to - v) * k

# ---------------------------------------------------------------- the players

func _whims() -> void:
	for m in s.men:
		m.whim_t -= 1
		if m.whim_t <= 0:
			m.whim = rand_int(0, 99)
			m.whim_t = rand_int(100, 140) if m.whim < 10 else rand_int(26, 60)

func _man(i: int, h: Dictionary, input: int) -> void:
	var m: Dictionary = s.men[i]
	var ox: float = h.x
	var oy: float = h.y
	var was: String = h.st
	Hero.step(h, input)
	var load_k := clampf(m.n / 40.0, 0.0, 1.0)
	if h.st in ["walk", "jump"]:   # a full basket is heavy
		h.x = lerpf(ox, h.x, 1.0 - 0.24 * load_k)
		h.y = lerpf(oy, h.y, 1.0 - 0.24 * load_k)
	var vx: float = h.x - ox
	var jolt: float = vx - float(m.vx)
	m.vx = vx
	m.vy = h.y - oy
	var speed := absf(vx) + absf(float(m.vy)) * 0.8
	m.still = 0 if speed > 0.4 or h.st in ["punch", "kick", "jump"] else m.still + 1
	m.bump = maxi(m.bump - 1, 0)
	m.drop = maxi(m.drop - 1, 0)
	m.chain_t = maxi(m.chain_t - 1, 0)
	if m.chain_t == 0:
		m.chain = 0
	m.fresh += 1
	m.squash += 1
	m.land += 1
	if was != "punch" and h.st == "punch" or was != "kick" and h.st == "kick":
		play("swish")
	if was != "jump" and h.st == "jump":
		play("hup")
		_pop("dust", h.x, h.y, 26)
	if was == "jump" and h.st != "jump":
		m.land = 0
		m.hv += 2.4
		play("thud")
		_pop("dust", h.x, h.y, 34)
	# the heap leans against every change of speed and hops when the feet land
	m.sv += -0.075 * m.sway - 0.1 * m.sv - jolt * 0.075
	m.sway = clampf(m.sway + m.sv, -1.6, 1.6)
	m.hv += -0.35 if m.hop > 0.0 or m.hv > 0.0 else 0.0
	m.hop = m.hop + m.hv
	if m.hop <= 0.0:
		m.hop = 0.0
		m.hv = -m.hv * 0.4 if m.hv < -0.9 else 0.0
	if m.n > 24 and absf(float(m.sway)) > 0.62 - (m.n - 24) * 0.012 and m.drop == 0 and s.t < PLAY:
		m.drop = 26
		m.n -= 1
		_loose(h, m, signf(float(m.sway)) * 1.7, 2.4)
		play("tik")
	# steps
	var blind: bool = m.n >= BLIND
	var way := signf(vx) if absf(vx) > 0.5 else 0.0
	var to: float = h.dir
	if h.st in ["walk", "jump"] and blind and way != 0.0:
		to = -way
	elif blind and h.st == "idle":
		to = 1.0 if m.turn > 0.0 else -1.0
	if h.st != "hurt":
		m.turn = clampf(m.turn + clampf(to - m.turn, -0.24, 0.24), -1.0, 1.0)
	var face_to := 1.0
	if blind and h.st in ["walk", "jump"] and way != 0.0:
		face_to = -1.0
	m.face = clampf(m.face + clampf(face_to - m.face, -0.2, 0.2), -1.0, 1.0)
	if h.st == "walk":
		var before: float = m.step
		m.step += speed * 0.075 * (1.0 if way == 0.0 or way == signf(float(m.turn)) else -1.0)
		if floorf(before / PI) != floorf(float(m.step) / PI):
			m.hv += 0.5 + 0.7 * load_k
			if m.n > 8 or i == 0:
				_pop("step", h.x - 8.0 * way, h.y + 1, 13 + 8.0 * load_k, 22)
	_gaze(h, m)
	var want := _pose(i, h, m)
	var quick := 0.42 if h.st != "walk" else 0.55
	if h.st in ["punch", "kick"]:
		quick = 0.8
	elif s.win >= 0:
		quick = 0.3
	for key in want:
		var k := quick
		if key in ["head", "nod"]:
			k = quick * 0.6
		elif key in ["foot_a", "foot_b"] and h.st == "walk":
			k = 0.8
		elif key in ["basket", "hand_a", "hand_b", "tilt"] and h.st in ["walk", "idle"]:
			k = 0.34
		m.pose[key] = m.pose[key] + (want[key] - m.pose[key]) * k

## Where the eyes go: 1 up to the cones and the rain, -1 down to a thief.
func _gaze(h: Dictionary, m: Dictionary) -> void:
	var to := 0.0
	for k in s.slots:
		if k.st == "swell":
			to = 1.0
	if s.big.st in ["swell", "burst"]:
		to = 1.0
	for n in s.nuts:
		if n.st == 0 and n.z > 120.0 and absf(n.x - h.x) < 260.0:
			to = 1.0
			break
	for j in s.jays:
		if j.st == "rob" and absf(j.x - h.x) < 90.0 and j.t > 10:
			to = -1.0
	m.gaze = _near(m.gaze, to, 0.12)

## The joints this moment wants. x forward, y down, feet at 0. The body follows them softly (see _man), so nothing changes in one tick.
func _pose(i: int, h: Dictionary, m: Dictionary) -> Dictionary:
	var load_k := clampf(m.n / 34.0, 0.0, 1.0)
	var t: float = h.t
	var breath := sin(s.t * 0.09 + i * 2.0) * (1.4 + load_k)
	var up := maxf(m.gaze, 0.0)
	var down := maxf(-m.gaze, 0.0)
	var p := {"hip": Vector2(-3 - 3 * load_k, -84 + 5 * load_k), "chest": Vector2(2 - 8 * load_k, -132 + 6 * load_k - breath), "head": Vector2(8 - 13 * load_k - 4 * up, -163 + 5 * load_k - breath),
		"hand_a": Vector2(24, -78 - breath), "hand_b": Vector2(60, -82 - breath), "foot_a": Vector2(18 + 4 * load_k, -4), "foot_b": Vector2(-20 - 3 * load_k, -4),
		"basket": Vector2(40, -114 - breath), "tilt": -0.05 * load_k, "nod": -0.42 * up + 0.3 * down - 0.1 * load_k, "toe_a": 0.0, "toe_b": 0.0, "eye": 1.0 + 0.25 * up + 0.5 * down,
		"brow": -0.6 * down, "mouth": 0.5 * down, "smile": 0.7, "look": Vector2(0.5, -0.7 * up + 0.7 * down)}
	match h.st:
		"walk":
			var a: float = m.step
			var back: bool = signf(float(m.vx)) != signf(float(m.turn)) and absf(float(m.vx)) > 0.5
			var wide := 21.0 if back else 27.0
			p.foot_a = Vector2(cos(a) * wide, -4 - maxf(-sin(a), 0.0) * 17)
			p.foot_b = Vector2(-cos(a) * wide, -4 - maxf(sin(a), 0.0) * 17)
			p.toe_a = 0.55 * maxf(-sin(a + 0.5), 0.0) - 0.32 * maxf(cos(a), 0.0) * float(sin(a) < 0.2)
			p.toe_b = 0.55 * maxf(sin(a + 0.5), 0.0) - 0.32 * maxf(-cos(a), 0.0) * float(sin(a) > -0.2)
			var bob := absf(sin(a)) * 5.0 - 2.5
			var ahead := -9.0 if back else 6.0 * (1.0 - load_k * 1.4)
			p.hip.y -= bob
			p.chest += Vector2(ahead, -bob * 1.1)
			p.head += Vector2(ahead * 1.3, -absf(sin(a - 0.6)) * 4.0)
			p.basket += Vector2(ahead * 0.4, 3.0 - absf(sin(a - 0.9)) * 6.0)
			p.hand_a += Vector2(ahead * 0.4, 3.0 - absf(sin(a - 0.9)) * 6.0)
			p.hand_b += Vector2(ahead * 0.4, 3.0 - absf(sin(a - 0.9)) * 6.0)
			p.tilt += sin(a) * 0.05
			if back:   # over the shoulder, worried
				p.nod = 0.05
				p.brow = -0.8
				p.eye = 1.3
				p.look = Vector2(0.8, 0.1)
				p.smile = -0.5
				p.mouth = 0.3
		"punch":
			var out := Kit.ease_out(Kit.span(t, 2, 5)) * (1.0 - Kit.ease_io(Kit.span(t, 9, 16)))
			var wind := Kit.swell(Kit.span(t, 0, 4))
			p.hand_a = Vector2(10 - 26 * wind, -128).lerp(Vector2(98, -138), out)
			p.chest.x += 13 * out - 6 * wind
			p.head.x += 12 * out - 4 * wind
			p.foot_a.x += 13 * out
			p.basket = Vector2(16, -92)
			p.hand_b = Vector2(38, -66)
			p.tilt = -0.16
			p.brow = 1.0
			p.mouth = 0.7 * out
		"kick":
			var lift := Kit.ease_out(Kit.span(t, 5, 10)) * (1.0 - Kit.ease_io(Kit.span(t, 15, 26)))
			var fold := Kit.swell(Kit.span(t, 1, 11))
			p.foot_a = Vector2(18, -4).lerp(Vector2(108, -98), lift) + Vector2(-10, -40) * fold * (1.0 - lift)
			p.toe_a = -1.1 * lift
			p.hip.x += 10 * lift
			p.chest += Vector2(-16, 5) * lift
			p.head += Vector2(-20, 7) * lift
			p.basket = Vector2(20 - 14 * lift, -122)
			p.hand_a = Vector2(4 - 14 * lift, -92)
			p.hand_b = Vector2(40 - 14 * lift, -92)
			p.tilt = -0.2 * lift
			p.brow = 1.0
			p.mouth = 0.6 * lift
		"jump":
			var u := Kit.swell(t / Hero.JUMP_TICKS)
			p.foot_a = Vector2(20, -4 - 30 * u)
			p.foot_b = Vector2(-18, -4 - 14 * u)
			p.toe_a = 0.4 * u
			p.toe_b = 0.8 * u
			if h.air >= 0:
				var k := Kit.ease_out(Kit.span(h.air, 0, 4)) * (1.0 - Kit.span(h.air, 18, 26))
				p.foot_a = p.foot_a.lerp(Vector2(90, -58), k)
				p.toe_a = -0.7 * k
				p.chest.x -= 12 * k
				p.head.x -= 14 * k
				p.brow = 1.0
			else:
				var reach := Kit.ease_io(Kit.span(t, 2, 10)) * (1.0 - Kit.ease_io(Kit.span(t, 28, 38)))
				p.basket = p.basket.lerp(Vector2(20, -205), reach)
				p.hand_a = p.hand_a.lerp(Vector2(-4, -186), reach)
				p.hand_b = p.hand_b.lerp(Vector2(46, -186), reach)
				p.nod = -0.6
				p.mouth = 0.8
		"guard":   # hugs the basket: nothing gets in, little falls out
			p.hip.y += 12
			p.chest += Vector2(8, 16)
			p.head += Vector2(10, 18)
			p.basket = Vector2(34, -96)
			p.hand_a = Vector2(58, -108)
			p.hand_b = Vector2(56, -92)
			p.eye = 0.1
			p.brow = 1.0
			p.smile = -0.6
		"hurt":
			var k := Kit.swell(Kit.span(t, 0, 20))
			p.chest += Vector2(-20, 4) * k
			p.head += Vector2(-30, 8) * k
			p.hip += Vector2(-8, 8) * k
			p.basket += Vector2(-2, -12) * k
			p.hand_a += Vector2(-2, -10) * k
			p.hand_b += Vector2(-2, -10) * k
			p.tilt = -0.5 * k
			p.foot_a += Vector2(16, -20) * k
			p.toe_a = -0.6 * k
			p.eye = 1.5
			p.mouth = 1.0
	if m.land < 12:
		var give := Kit.swell(m.land / 12.0)
		p.hip.y += 11 * give
		p.chest.y += 14 * give
		p.head.y += 16 * give
		p.basket.y += 17 * give
		p.hand_a.y += 15 * give
		p.hand_b.y += 15 * give
	if s.win >= 0 and h.st != "jump" and h.st != "hurt":
		_end_pose(i, p, s.t - PLAY)
	return p

func _end_pose(i: int, p: Dictionary, e: int) -> void:
	if e < 30:   # they look at each other's heap
		p.look = Vector2(0.9, 0.0)
		p.nod = 0.0
		p.eye = 1.3
		p.smile = 0.0
		p.head.x += 6
	elif s.win == i or s.win == 2:
		if e < 44:   # down first, to throw it up
			p.hip.y += 20
			p.chest += Vector2(5, 26)
			p.head += Vector2(8, 28)
			p.basket.y += 34
			p.hand_a.y += 32
			p.hand_b.y += 32
			p.eye = 0.1
			return
		var hop := absf(sin((e - 44) * 0.13))
		p.hip = Vector2(-1, -86 - 15 * hop)
		p.chest = Vector2(1, -134 - 16 * hop)
		p.head = Vector2(6, -160 - 16 * hop)
		p.basket = Vector2(6, -208 - 20 * hop)
		p.hand_a = Vector2(-22, -178 - 19 * hop)
		p.hand_b = Vector2(36, -178 - 19 * hop)
		p.foot_a.y -= 15 * hop
		p.foot_b.y -= 15 * hop
		p.toe_a = 0.6 * hop
		p.toe_b = 0.6 * hop
		p.tilt = 0.06 * sin((e - 44) * 0.13)
		p.nod = -0.12
		p.eye = 0.1 if hop > 0.35 else 1.0
		p.mouth = 1.0
	else:
		var sad := Kit.ease_io(Kit.span(e, 30, 58))
		var glad := Kit.ease_io(Kit.span(e, 128, 142))
		var dip := Kit.swell(Kit.span(e, 84, 100)) * 7.0    # the jay sits down on the head
		p.hip = p.hip.lerp(Vector2(-10, -46), sad)
		p.chest = p.chest.lerp(Vector2(4, -88 + dip * 0.5), sad)
		p.head = p.head.lerp(Vector2(18, -112 + dip), sad)
		p.foot_a = p.foot_a.lerp(Vector2(22, -4), sad)
		p.foot_b = p.foot_b.lerp(Vector2(-34, -6), sad)
		p.toe_b = 0.9 * sad
		p.basket = p.basket.lerp(Vector2(62, -46), sad)
		p.hand_a = p.hand_a.lerp(Vector2(20, -46), sad)
		p.hand_b = p.hand_b.lerp(Vector2(34, -56), sad)
		p.tilt = 0.0
		p.nod = 0.42 * sad * (1.0 - glad)
		p.eye = lerpf(0.75, 1.2, glad)
		p.brow = -1.0
		p.smile = lerpf(-1.0, 1.0, glad)
		p.mouth = 0.9 * glad
		p.look = Vector2(0.4, 0.8).lerp(Vector2(0.7, 0.0), glad)
		var wave := sin((e - 128) * 0.35) * 8.0 * glad
		p.hand_a = p.hand_a.lerp(Vector2(24 + wave, -172), glad)
		p.chest = p.chest.lerp(Vector2(0, -96), glad)
		p.head = p.head.lerp(Vector2(8, -126), glad)

# ---------------------------------------------------------------- baskets, bumps, blows

func _mouth(h: Dictionary, m: Dictionary) -> Vector2:   # x on the road, height of the rim
	return Vector2(h.x + m.pose.basket.x * m.turn, h.z - m.pose.basket.y)

func _loose(h: Dictionary, m: Dictionary, vx: float, vz: float) -> void:
	var at := _mouth(h, m)
	_new_nut(at.x, h.y + rand_float(-3, 3), at.y + art.heap_high(m.n) + 6.0, vx, rand_float(-1.0, 1.0), vz, 26)

func _new_nut(x: float, y: float, z: float, vx: float, vy: float, vz: float, wait := 0) -> void:
	if s.nuts.size() >= 70:
		return
	s.id += 1
	s.nuts.append({"id": s.id, "x": x, "y": y, "z": z, "vx": vx, "vy": vy, "vz": vz, "a": rand_float(0, TAU), "va": rand_float(-0.22, 0.22), "t": 0, "st": 0, "b": 0, "wait": wait, "p": 0})

## Nuts jump out of the basket of player i.
func _spill(i: int, h: Dictionary, many: int, away: float) -> void:
	var m: Dictionary = s.men[i]
	many = mini(many, m.n)
	for k in many:
		m.n -= 1
		_loose(h, m, away * rand_float(-0.6, 4.6), rand_float(2.6, 5.6))
	m.sv += away * 0.22
	m.hv += 2.6
	m.chain = 0
	if many > 0:
		play("spill")

func _bump(crew: Array) -> void:
	var a: Dictionary = crew[0]
	var b: Dictionary = crew[1]
	var ma: Dictionary = s.men[0]
	var mb: Dictionary = s.men[1]
	if ma.bump > 0 or mb.bump > 0 or absf(a.y - b.y) > 24.0 or absf(a.x - b.x) > 62.0 or absf(a.z - b.z) > 70.0:
		return
	var side := 1.0 if b.x >= a.x else -1.0
	if (ma.vx - mb.vx) * side < 1.6:
		return
	_knock(0, a, b.x, clampi(roundi(ma.n * 0.28), 2, 8))
	_knock(1, b, a.x, clampi(roundi(mb.n * 0.28), 2, 8))
	s.hold = 4
	s.shake = 9
	play("bump")
	_pop("hit", (a.x + b.x) * 0.5, (a.y + b.y) * 0.5 - 112.0 - (a.z + b.z) * 0.5, 46, 18)

func _knock(i: int, h: Dictionary, from_x: float, many: int) -> void:
	var m: Dictionary = s.men[i]
	var hug: bool = h.st == "guard"
	var away := 1.0 if h.x >= from_x else -1.0
	h.blink = 0
	if Hero.hurt(h, 0, from_x) == "hit":
		h.vx = away * 8.5
		m.turn = -away     # he keeps looking at what hit him
	m.bump = 70
	_spill(i, h, 1 if hug else many, away)

func _blows(crew: Array) -> void:
	for i in 2:
		var h: Dictionary = crew[i]
		if Hero.blow(h).is_empty():
			continue
		for j in s.jays:
			if j.st in ["perch", "fright", "scold", "gift"]:
				continue
			if Hero.touches(h, j.mem, j.x, j.y, 26.0, minf(j.z, 150.0), maxf(j.z + 50.0, 80.0)) != "":
				_fright(j, 1.0 if j.x >= h.x else -1.0)
		var o: Dictionary = crew[1 - i]
		if s.men[1 - i].bump == 0 and Hero.touches(h, s.men[1 - i].hits, o.x, o.y, 24.0, o.z, o.z + 180.0) != "":
			_knock(1 - i, o, h.x, clampi(roundi(s.men[1 - i].n * 0.22), 2, 6))
			s.hold = 4
			s.shake = 6
			play("bump")
			_pop("hit", lerpf(h.x, o.x, 0.7), o.y - 118.0 - o.z, 36, 18)

# ---------------------------------------------------------------- cones

func _slots() -> void:
	while s.next < SHOW.size() and s.t >= SHOW[s.next][0]:
		var one: Array = SHOW[s.next]
		var i: int = one[1] if s.flip == 0 else 4 - one[1]
		var k: Dictionary = s.slots[i]
		k.st = "swell"
		k.t = 0
		k.grow = 1.0
		k.n = one[2]
		k.long = one[3]
		s.next += 1
		play("creak")
	for i in s.slots.size():
		var k: Dictionary = s.slots[i]
		k.t += 1
		k.dv += -0.09 * k.dip - 0.1 * k.dv
		k.dip += k.dv
		match k.st:
			"swell":
				k.dv += 0.05
				var at: Vector2 = HANG[i]
				if k.t == int(k.long * 0.34) and k.n > 5:   # the first one falls out alone: that is how you learn the game
					_new_nut(at.x, DEEP, DEEP - at.y - 30.0, (-1.3 if s.next % 2 == 1 else 1.3), 0.0, 1.2)
					play("tik")
				if k.t % 11 == 0:
					_husk(at.x + rand_float(-22, 22), DEEP - at.y - 20.0, 0.5, "needle")
				if k.t == int(k.long * 0.62):
					play("creak2")
				if k.t >= k.long:
					_burst(at + Vector2(0, k.dip), k.n, 1.0)
					k.st = "gone"
					k.t = 0
					k.dv = -4.6
					s.hold = 3
					s.shake = 7
					play("burst")
			"gone":
				if k.t > 80 and s.t < 1000:
					k.st = "hang"
					k.t = 0
					k.grow = 0.0
			"hang":
				k.grow = minf(k.grow + 0.022, 1.0)

func _burst(at: Vector2, many: int, power: float) -> void:
	_pop("burst", at.x, at.y, 60.0 * power, 60)
	var turn := rand_float(0, TAU)
	for k in many:
		var a := turn + TAU * k / many
		var v := rand_float(5.4, 7.4) * power
		_new_nut(at.x + cos(a) * 14, DEEP, DEEP - at.y + sin(a) * 14, cos(a) * v * 1.12, rand_float(-2.1, 2.1), sin(a) * v * 0.86 + 1.4)
	for k in int(9 * power):
		var a := TAU * (k + rand_float(0, 0.7)) / int(9 * power)
		_husk(at.x + cos(a) * 24 * power, DEEP - at.y + sin(a) * 24 * power, power, "husk", Vector2(cos(a), sin(a)) * rand_float(5, 9) * power)

func _husk(x: float, z: float, _power: float, kind: String, v := Vector2.ZERO) -> void:
	if s.bits.size() < 64:
		s.bits.append({"k": kind, "x": x, "y": DEEP + rand_float(-34, 34), "z": z, "vx": v.x, "vz": v.y, "a": rand_float(0, TAU), "va": rand_float(-0.2, 0.2), "t": 0, "g": rand_float(0.8, 1.6)})

func _big() -> void:
	var g: Dictionary = s.big
	g.dv += -0.05 * g.dip - 0.09 * g.dv
	g.dip += g.dv
	if g.st == "away":
		if s.t >= BIG_AT:
			g.st = "come"
			g.t = 0
			play("groan")
		return
	g.t += 1
	s.dark = _near(s.dark, 1.0 if g.st == "swell" else 0.0, 0.035 if g.st == "swell" else 0.09)
	if g.st == "come" and g.t >= 46:
		g.st = "swell"
		g.t = 0
		g.dv += 3.0
		s.shake = 6
		play("thud")
		for k in 7:
			_husk(480.0 + rand_float(-160, 160), DEEP - rand_float(30, 70), 1.0, "needle")
	elif g.st == "swell":
		if g.t % 26 == 1:
			play("creak" if g.t % 52 == 1 else "creak2")
		if g.t % 9 == 0:
			_husk(BIG.x + rand_float(-70, 70), DEEP - BIG.y - 40.0, 1.0, "needle")
		if s.t >= BIG_GOES:
			g.st = "burst"
			g.t = 0
			g.left = 0
	if g.st == "burst" and g.left < BIG_NUTS.size() and g.t >= g.left * 13:
		_burst(BIG + Vector2([0, -46, 50][g.left], [0, -16, 4][g.left]), BIG_NUTS[g.left], 1.35 - 0.1 * g.left)
		s.hold = 5 if g.left == 0 else 3
		s.shake = 15 - g.left * 3
		play("boom" if g.left == 0 else "burst")
		g.dv -= 7.0 if g.left == 0 else 1.0
		g.left += 1

# ---------------------------------------------------------------- nuts, husks, feathers

func _nuts(crew: Array) -> void:
	var gone := false
	var toks := 0
	var open := s.t < PLAY
	var mouths := []
	for i in 2:
		mouths.append(_mouth(crew[i], s.men[i]))
	for n in s.nuts:
		n.t += 1
		n.wait = maxi(n.wait - 1, 0)
		if n.st == 0:
			n.vx *= 0.958
			n.vy *= 0.958
			n.vz = n.vz * 0.965 - 0.145
			n.x += n.vx
			n.y += n.vy
			n.z += n.vz
			n.a += n.va
			if n.x < 40.0 or n.x > 920.0:
				n.x = clampf(n.x, 40.0, 920.0)
				n.vx *= -0.7
			if n.y < 362.0 or n.y > 482.0:
				n.y = clampf(n.y, 362.0, 482.0)
				n.vy *= -0.5
			if n.z <= 4.0 and n.vz < 0.0:
				n.z = 4.0
				n.b += 1
				if n.b < 4:
					n.vz = -n.vz * (0.92 if n.b == 1 else 0.6) + rand_float(-0.3, 0.3)
					n.vx = n.vx * 0.7 + rand_float(-0.9, 0.9)
					n.va = rand_float(-0.3, 0.3)
					if toks < 2:
						play("tok" if n.b == 1 else "tik")
						toks += 1
					_pop("puff", n.x, n.y, 9 if n.b > 1 else 14, 18)
				else:
					n.st = 1
					n.vz = 0.0
					n.t = 0
					n.a = fposmod(n.a, TAU)
			if open and n.wait == 0 and n.vz < 1.0:
				for i in 2:
					var h: Dictionary = crew[i]
					var at: Vector2 = mouths[i]
					var m: Dictionary = s.men[i]
					if absf(n.x - at.x) < 47.0 and absf(n.y - h.y) < 40.0 and n.z > at.y - 26.0 and n.z < at.y + 22.0 + art.heap_high(m.n) and m.n < HEAP and not h.st in ["hurt", "guard"]:
						_catch(i, h, m, at, n)
						gone = true
						break
		elif n.st == 1:   # it lies there, for a foot or for a beak
			n.a += (roundf(n.a / PI) * PI - n.a) * 0.2
			n.z = _near(n.z, 3.0, 0.3)
			if open:
				for i in 2:
					var h: Dictionary = crew[i]
					if absf(n.x - h.x - 8.0 * s.men[i].turn) < 38.0 and absf(n.y - h.y) < 24.0 and h.z < 10.0 and s.men[i].n < HEAP and h.st in ["walk", "idle", "punch", "kick"]:
						n.st = 2   # flicked up with the foot
						n.t = 0
						n.p = i
						n.from = Vector3(n.x, n.y, n.z)
						play("flick")
						break
		elif n.st == 2:
			var i: int = n.p
			var h: Dictionary = crew[i]
			var at: Vector2 = mouths[i]
			var u: float = n.t / 15.0
			var top: float = at.y + art.heap_high(s.men[i].n) + 6.0
			n.x = lerpf(n.from.x, at.x, u)
			n.y = lerpf(n.from.y, h.y + 1.0, u)
			n.z = lerpf(n.from.z, top, Kit.ease_out(u)) + 44.0 * u * (1.0 - u) * 2.0
			n.a += 0.4
			if h.st == "hurt" or not open:
				n.st = 0
				n.b = 1
				n.wait = 20
				n.vx = 0.0
				n.vy = 0.0
				n.vz = 1.5
			elif n.t >= 15:
				_catch(i, h, s.men[i], at, n)
				gone = true
	if gone:
		s.nuts = s.nuts.filter(func(n): return n.st != 9)

func _catch(i: int, _h: Dictionary, m: Dictionary, at: Vector2, n: Dictionary) -> void:
	n.st = 9
	m.n += 1
	m.fresh = 0
	m.squash = 0
	m.hv += 1.0
	m.chain_t = 40
	play("in%d" % mini(m.chain, 7))
	m.chain = mini(m.chain + 1, 7)
	_pop("plus", at.x, crew_y(i) - at.y - art.heap_high(m.n) - 6.0, 14 + 2.0 * m.chain, 16)

func crew_y(i: int) -> float:
	return _crew()[i].y

func _bits() -> void:
	for b in s.bits:
		if b.z <= 2.0:
			continue
		b.vx *= 0.92
		b.vz = maxf(b.vz * 0.92 - 0.14, -b.g)
		b.x += b.vx + sin(b.t * 0.09 + b.a) * 0.7
		b.z += b.vz
		b.a += b.va * (0.4 + 0.6 * absf(sin(b.t * 0.07)))
		if b.z <= 2.0:
			b.z = 2.0
			b.t = maxi(b.t, 200)
	s.bits = s.bits.filter(func(b): return b.t < 330)

# ---------------------------------------------------------------- the jays

func _jays(crew: Array) -> void:
	if s.jays.size() < JAYS_AT.size() and s.t >= JAYS_AT[s.jays.size()]:
		var from := -60.0 if s.jays.size() % 2 == 0 else 1020.0
		var j := {"id": s.jays.size(), "st": "perch", "t": 0, "x": from, "y": 350.0, "z": 250.0, "dir": 1 if from < 0.0 else -1, "took": 0, "mood": 60, "goal": "", "from": Vector3.ZERO,
			"to": Vector3.ZERO, "long": 30, "who": 0, "nut": -1, "mem": {}, "vx": 0.0, "vz": 0.0, "perch": s.jays.size(), "flap": 0.0}
		s.jays.append(j)
		_fly(j, "perch", PERCH[j.perch])
		play("caw")
	for j in s.jays:
		j.t += 1
		match j.st:
			"perch":
				if j.t >= j.mood and s.t < PLAY - 40:
					_hunt(j, crew)
			"fly":
				_flying(j, crew)
			"strut":
				_strut(j, crew)
			"rob":
				_rob(j, crew)
			"plant":
				_plant(j)
			"fright":
				j.x = clampf(j.x + j.vx, 40.0, 920.0)
				j.z = maxf(j.z + j.vz, 0.0)
				j.vx *= 0.95
				j.vz = maxf(j.vz - 0.2, 0.6)
				if j.t >= 26:
					j.perch = (j.id + int(s.t / 60.0)) % PERCH.size()
					for o in s.jays:
						if o != j and o.perch == j.perch:
							j.perch = (j.perch + 1) % PERCH.size()
					_fly(j, "scold", PERCH[j.perch])
			"scold":
				if j.t in [10, 27, 44]:
					play("scold")
				if j.t >= 78:
					_sit(j)
			"gift":
				_gift(j, crew)

func _sit(j: Dictionary) -> void:
	j.st = "perch"
	j.t = 0
	j.took = 0
	j.mood = rand_int(20, 60)

func _fly(j: Dictionary, goal: String, to: Vector3) -> void:
	j.st = "fly"
	j.t = 0
	j.goal = goal
	j.from = Vector3(j.x, j.y, j.z)
	j.to = to
	var d := Vector2(to.x - j.x, (to.y - to.z) - (j.y - j.z)).length()
	j.long = clampi(int(d / 6.4), 24, 90)
	if absf(to.x - j.x) > 4.0:
		j.dir = 1 if to.x > j.x else -1

func _hunt(j: Dictionary, crew: Array) -> void:
	for i in 2:   # somebody stands still
		var m: Dictionary = s.men[i]
		var h: Dictionary = crew[i]
		if m.still > 46 and m.n > 1 and h.st == "idle" and not s.jays.any(func(o): return o != j and o.goal == "rob" and o.who == i and o.st in ["fly", "rob"]):
			j.who = i
			var at := _mouth(h, m)
			_fly(j, "rob", Vector3(at.x, h.y + 2.0, at.y))
			play("caw")
			return
	var best := -1
	var least := 9999.0
	for n in s.nuts:
		if n.st != 1 or s.jays.any(func(o): return o != j and o.nut == n.id):
			continue
		var far := absf(n.x - j.x)
		for h in crew:
			if absf(h.x - n.x) < 90.0 and absf(h.y - n.y) < 40.0:
				far += 300.0
		if far < least:
			least = far
			best = n.id
			j.to = Vector3(n.x, n.y, 0)
	if best >= 0 and least < 900.0:
		j.nut = best
		var side := -1.0 if j.to.x > j.x else 1.0
		_fly(j, "strut", Vector3(clampf(j.to.x + side * 46.0, 40.0, 920.0), j.to.y, 0))
		return
	j.t = 0
	j.mood = 14

func _flying(j: Dictionary, crew: Array) -> void:
	if j.goal == "rob":
		var h: Dictionary = crew[j.who]
		var m: Dictionary = s.men[j.who]
		if m.still < 8 or h.st == "guard" or s.t >= PLAY:   # he moved: the jay sails past, offended
			_fly(j, "perch", PERCH[j.perch])
			return
		var at := _mouth(h, m)
		j.to = Vector3(at.x + 24.0 * m.turn, h.y + 2.0, at.y)
	var u := Kit.ease_io(clampf(float(j.t) / j.long, 0.0, 1.0))
	u = lerpf(clampf(float(j.t) / j.long, 0.0, 1.0), u, 0.7)
	var high := 34.0 + j.long * 0.7
	if j.goal in ["plant"]:
		high = 60.0
	j.x = lerpf(j.from.x, j.to.x, u)
	j.y = lerpf(j.from.y, j.to.y, u)
	j.z = lerpf(j.from.z, j.to.z, u) + high * 4.0 * u * (1.0 - u) * 0.6
	if j.t % 13 == 1 and j.t < j.long - 8:
		play("flap")
	if j.t >= j.long:
		j.t = 0
		j.st = j.goal
		if j.goal == "perch":
			_sit(j)
		elif j.goal in ["strut", "plant"]:
			_pop("puff", j.x, j.y, 14, 18)
		elif j.goal == "rob":
			s.men[j.who].hv += 1.4
			s.men[j.who].squash = 0
			play("tik")

func _nut_of(j: Dictionary) -> Dictionary:
	for n in s.nuts:
		if n.id == j.nut and n.st == 1:
			return n
	return {}

func _strut(j: Dictionary, crew: Array) -> void:
	for i in 2:   # run at it and it flees
		var h: Dictionary = crew[i]
		if absf(h.x - j.x) < 34.0 and absf(h.y - j.y) < 20.0 and absf(float(s.men[i].vx)) > 1.5 and h.z < 20.0:
			_fright(j, 1.0 if j.x >= h.x else -1.0)
			return
	var n := _nut_of(j)
	if n.is_empty() and j.took == 0:
		if j.t > 14:
			j.nut = -1
			_fly(j, "perch", PERCH[j.perch])
		return
	if j.took == 0:
		j.dir = 1 if n.x > j.x else -1
		if j.t > 10 and j.t < 50:   # three proud steps, not one more than needed
			var step := Kit.swell(fposmod((j.t - 10) / 13.0, 1.0))
			var gap: float = n.x - 24.0 * j.dir - j.x
			j.x += clampf(gap, -2.2, 2.2) * step
		if j.t == 62:
			j.took = 1
			n.st = 9
			s.nuts = s.nuts.filter(func(q): return q.st != 9)
			play("steal")
	elif j.t >= 84:
		_to_verge(j)

func _to_verge(j: Dictionary) -> void:
	j.nut = -1
	var best := 480.0
	var least := 9999.0
	for k in 14:   # a place on the grass where nothing grows yet
		var x := 72.0 + k * 63.0
		if s.plants.any(func(q): return absf(q.x - x) < 40.0) or absf(x - 418.0) < 24.0:
			continue
		if absf(x - j.x) < least:
			least = absf(x - j.x)
			best = x
	_fly(j, "plant", Vector3(best - 14.0, 351, 0))

func _rob(j: Dictionary, crew: Array) -> void:
	var h: Dictionary = crew[j.who]
	var m: Dictionary = s.men[j.who]
	var at := _mouth(h, m)
	j.x = _near(j.x, at.x + 24.0 * m.turn, 0.5)
	j.y = h.y + 2.0
	j.z = _near(j.z, at.y + 2.0, 0.5)
	j.dir = -1 if m.turn > 0.0 else 1
	if m.still == 0 and h.st != "punch" or s.t >= PLAY:
		if j.took > 0:
			_to_verge(j)
		else:
			_fly(j, "perch", PERCH[j.perch])
		return
	if j.t in [38, 66, 94] and m.n > 0:
		m.n -= 1
		m.hv += 0.8
		j.took += 1
		play("steal")
	if j.t >= 116 or m.n == 0 and j.t > 70:
		_to_verge(j)

func _plant(j: Dictionary) -> void:
	j.dir = 1
	if j.t in [14, 25]:
		play("tik")
		_pop("puff", j.x + 24.0, j.y, 10, 18)
	if j.t == 36:
		if s.plants.size() < 12 and not s.plants.any(func(q): return absf(q.x - j.x - 16.0) < 20.0):
			s.plants.append({"x": j.x + 16.0, "y": 352.0, "t": 0})
		j.took = 0
	if j.t in [44, 56]:
		play("pat")
		_pop("puff", j.x + 12.0, j.y, 10, 18)
	if j.t >= 84:
		_fly(j, "perch", PERCH[j.perch])

func _fright(j: Dictionary, away: float) -> void:
	for k in j.took:
		_new_nut(j.x, clampf(j.y, 364.0, 480.0), j.z + 34.0, away * rand_float(-1.0, 2.0), rand_float(0.0, 1.0), rand_float(2.0, 3.6), 10)
	j.took = 0
	j.nut = -1
	j.st = "fright"
	j.t = 0
	j.goal = ""
	j.vx = away * 6.0
	j.vz = 6.0
	j.dir = -1 if away > 0.0 else 1     # it stares at who did this
	s.hold = 3
	s.shake = maxi(s.shake, 4)
	play("squawk")
	_pop("hit", j.x, j.y - j.z - 30.0, 30, 18)
	for k in 7:
		var a := TAU * k / 7.0
		if s.bits.size() < 70:
			s.bits.append({"k": "feather", "x": j.x, "y": clampf(j.y, 362.0, 480.0), "z": j.z + 30.0, "vx": cos(a) * 4.0 + away, "vz": sin(a) * 4.0 + 1.5, "a": a, "va": rand_float(-0.15, 0.15), "t": 0, "g": rand_float(0.6, 1.0)})

# ---------------------------------------------------------------- after the bell

func _after(crew: Array, e: int) -> void:
	for i in 2:
		var h: Dictionary = crew[i]
		if e > 4 and h.st in ["idle", "walk"]:
			Hero.cheer(h)
		if s.win == i or s.win == 2:
			if e == 46:
				s.men[i].hv += 4.6
				_pop("dust", h.x, h.y, 40)
				play("win" if i == s.win or i == 0 else "in4")
			if e > 46 and (e - 44) % 24 == 0:
				s.men[i].hv += 1.6
				play("thud")
				_pop("dust", h.x, h.y, 24)
		if s.win < 2 and i == 1 - s.win and e == 34:
			play("aww")
	if s.win < 2 and e == 44 and not s.jays.is_empty():
		var j: Dictionary = s.jays[0]
		var h: Dictionary = crew[1 - s.win]
		for o in s.jays:   # the nearest one that has nothing better to do
			if o.st in ["perch", "scold"] and absf(o.x - h.x) < absf(j.x - h.x):
				j = o
		j.took = 1
		j.who = 1 - s.win
		_fly(j, "gift", Vector3(h.x + 16.0 * s.men[1 - s.win].turn, h.y + 2.0, 130))
		j.long = 40
	if e in [50, 74, 98]:
		for k in 8:
			_husk(rand_float(60, 900), rand_float(370, 410), 1.0, "husk", Vector2(rand_float(-1, 1), 0))

func _gift(j: Dictionary, crew: Array) -> void:
	var h: Dictionary = crew[j.who]
	var m: Dictionary = s.men[j.who]
	j.x = h.x + (m.pose.head.x - 2.0) * m.turn
	j.y = h.y + 2.0
	j.z = -m.pose.head.y + 17.0
	j.dir = 1 if m.turn > 0.0 else -1
	if j.t == 32 and j.took > 0:
		j.took = 0
		_new_nut(j.x + 34.0 * j.dir, h.y + 1.0, j.z + 34.0, 0.3 * j.dir, 0.0, 0.6, 99)
		play("in6")

# ================================================================ the simple player: the bot, and the rival of a player who is alone

func bot(p: int) -> int:
	return _brain(p)

func _brain(p: int) -> int:
	var h: Dictionary = _crew()[p]
	var m: Dictionary = s.men[p]
	var foe: Dictionary = _crew()[1 - p]
	if h.st == "hurt":
		return 0
	for j in s.jays:   # a thief within reach: noticed late
		var near: bool = absf(j.x - h.x) < 96.0 and absf(j.y - h.y) < 28.0
		if near and (j.st == "rob" and j.who == p and j.t > 48 + m.whim * 0.3 or j.st in ["strut", "fly"] and j.took > 0 and m.whim > 40):
			if signf(j.x - h.x) != h.dir and absf(j.x - h.x) > 26.0:
				return Kit.RIGHT if j.x > h.x else Kit.LEFT
			return Kit.PUNCH if s.t % 5 == 0 else 0
	if m.whim < 10:   # a human mistake: stares at the tree and forgets the basket
		return 0
	var best := {}
	var least := 100000.0
	var bx: float = m.pose.basket.x * m.turn
	for n in s.nuts:
		if n.st > 1:
			continue
		var wait: float = maxf(n.z - 120.0, 0.0) / 3.5
		var tx: float = n.x + n.vx * 16.0
		var go := absf(tx - h.x - bx * 0.6) / 3.3 + absf(n.y + n.vy * 16.0 - h.y) / 2.6
		var cost := maxf(go, wait) + maxf(go - wait - 10.0, 0.0) * 1.5
		if n.st == 1:
			cost = go + 14.0
		cost += Kit.noise(n.id * 13 + p * 7 + int(m.whim) * 31) * 26.0    # he does not always see the best one
		if absf(foe.x - tx) < absf(h.x - tx) - 60.0:
			cost += 34.0
		if cost < least:
			least = cost
			best = n
	var to := Vector2(h.x, h.y)
	if not best.is_empty() and least < 120.0:
		var stand: float = bx * 0.75 if best.st == 0 else 0.0
		to = Vector2(best.x + best.vx * 16.0 - stand, best.y + best.vy * 12.0)
		if best.st == 0 and m.whim > 82 and absf(best.x - h.x) < 46.0 and best.z > 200.0 and best.z < 250.0 and h.st in ["idle", "walk"]:
			return Kit.JUMP
	else:
		for i in s.slots.size():
			if s.slots[i].st == "swell":
				to = Vector2(HANG[i].x + (-64.0 if p == 0 else 64.0), 428.0 if p == 0 else 408.0)
				break
		if s.big.st in ["come", "swell"]:
			to = Vector2(480.0 + (-104.0 if p == 0 else 104.0), 424.0)
		to.x += (m.whim - 50.0) * 0.7
	var out := 0
	if absf(to.x - h.x) > 13.0:
		out |= Kit.RIGHT if to.x > h.x else Kit.LEFT
	if absf(to.y - h.y) > 11.0:
		out |= Kit.DOWN if to.y > h.y else Kit.UP
	return out

# ================================================================ drawing

func draw(c: CanvasItem) -> void:
	var jolt := Vector2(sin(s.t * 2.3), cos(s.t * 3.1)) * s.shake * 0.45
	if s.dark > 0.02:
		c.draw_rect(Rect2(0, 0, 960, 540), Color(0.12, 0.03, 0.22, 0.34 * s.dark))
	_tree(c, jolt)
	for p in s.plants:
		art.sapling(c, Vector2(p.x, p.y), p.t, s.t)
	for j in s.jays:
		if _far(j):
			_jay(c, j)
	# shadows first, then everything from far to near
	var crew := _crew()
	for n in s.nuts:
		var k := clampf(1.0 - n.z / 420.0, 0.3, 1.0)
		c.draw_set_transform(Vector2(n.x, n.y + 2), 0.0, Vector2(1.0, 0.3))
		c.draw_circle(Vector2.ZERO, 14.0 * k, Color(0.08, 0.03, 0.12, 0.5 * k))
	c.draw_set_transform(Vector2.ZERO)
	for i in 2:
		var h: Dictionary = crew[i]
		Kit.shadow(c, Vector2(h.x + 10.0 * s.men[i].turn, h.y), 104, h.z)
	for j in s.jays:
		if not _far(j):
			Kit.shadow(c, Vector2(j.x, j.y), 44, j.z)
	for p in s.pops:
		if p.k in ["dust", "step", "puff"]:
			Ink.dust(c, Vector2(p.x, p.y), p.t * 30.0 / p.life, p.s, Color("b98aa0"), p.n, 5 if p.k == "dust" else 3)
	var order := PackedInt32Array()
	for i in s.nuts.size():
		order.append(int(s.nuts[i].y * 8.0) * 1024 + i)
	for i in 2:
		order.append(int(crew[i].y * 8.0) * 1024 + 900 + i)
	for i in s.jays.size():
		if not _far(s.jays[i]):
			order.append(int(s.jays[i].y * 8.0) * 1024 + 910 + i)
	order.sort()
	for key in order:
		var i := key % 1024
		if i >= 910:
			_jay(c, s.jays[i - 910])
		elif i >= 900:
			_fighter(c, i - 900, crew[i - 900])
		else:
			_nut(c, s.nuts[i])
	c.draw_set_transform(Vector2.ZERO)
	for b in s.bits:
		_bit(c, b)
	for p in s.pops:
		match p.k:
			"burst":
				_firework(c, p)
			"hit":
				Kit.burst(c, Vector2(p.x, p.y), p.t, p.s, GOLD, p.n)
			"plus":
				_glint(c, Vector2(p.x, p.y), p.t / 16.0, p.s)

func _far(j: Dictionary) -> bool:
	return j.st in ["perch", "scold", "plant"] or j.st == "fly" and j.y < 356.0

func _tree(c: CanvasItem, jolt: Vector2) -> void:
	var dip := []
	for k in s.slots:
		dip.append(clampf(k.dip, -16.0, 16.0))
	var g: Dictionary = s.big
	var mid: float = dip[2] + clampf(g.dip, -20.0, 26.0) + (18.0 if g.st in ["come", "swell"] else 0.0) * Kit.ease_io(Kit.span(g.t, 0, 40) if g.st == "come" else 1.0)
	var w := sin(s.t * 0.025) * 1.5
	art.bough(c, PackedVector2Array([Vector2(130, -26), Vector2(178, 16 + dip[1] * 0.4), Vector2(236, 46 + dip[1] * 0.8), Vector2(296, 56 + dip[1]), Vector2(346, 40 + dip[1] * 1.1 + w)]), 11, 6)
	art.bough(c, PackedVector2Array([Vector2(990, 36), Vector2(918, 66 + dip[4] * 0.6), Vector2(846, 80 + dip[4]), Vector2(764, 78 + dip[4] * 0.4 + dip[3] * 0.4), Vector2(668, 58 + dip[3]), Vector2(622, 34 + dip[3] * 1.1 - w)]), 13, 6)
	art.bough(c, PackedVector2Array([Vector2(404, -30), Vector2(436, 6 + mid * 0.7), Vector2(480, 20 + mid), Vector2(526, 6 + mid * 0.7), Vector2(560, -30)]), 10, 10)
	art.bough(c, PackedVector2Array([Vector2(764, 78 + dip[4] * 0.4 + dip[3] * 0.4), Vector2(752, 46), Vector2(756, 26 - w)]), 6, 5)
	art.tuft(c, Vector2(248, 8 + dip[1] * 0.4), 40, 0.1 + w * 0.02)
	art.tuft(c, Vector2(362, 22 + dip[1] * 1.1 + w), 40, -0.2 - dip[1] * 0.01)
	art.tuft(c, Vector2(756, 10 - w), 42, 0.1)
	art.tuft(c, Vector2(608, 16 + dip[3] * 1.1 - w), 38, 0.2 + dip[3] * 0.01)
	art.tuft(c, Vector2(934, 20 + dip[4] * 0.5), 46, -0.1)
	for i in s.slots.size():
		_slot(c, i, dip[i], jolt)
	if g.st in ["come", "swell"]:
		_giant(c, g, mid, jolt)

func _slot(c: CanvasItem, i: int, dip: float, jolt: Vector2) -> void:
	var k: Dictionary = s.slots[i]
	if k.st == "gone":
		return
	var root: Vector2 = ROOT[i] + Vector2(0, dip)
	var heat := 0.0
	var r := 27.0 * maxf(Kit.overshoot(k.grow), 0.02)
	var at: Vector2 = HANG[i] + Vector2(sin(s.t * 0.03 + i * 1.7) * 2.5, dip)
	var turn := sin(s.t * 0.03 + i * 1.7) * 0.06
	var white := 0.0
	var squash := Vector2.ONE
	if k.st == "swell":
		var u: float = float(k.t) / k.long
		heat = Kit.ease_io(clampf(u * 1.1, 0.0, 1.0))
		var beat := sin(k.t * (0.25 + 0.35 * u)) * 0.05 * (0.3 + u)
		r *= 1.0 + 0.52 * heat
		squash = Vector2(1.0 + beat, 1.0 - beat)
		var mad := u * u * 5.0
		at += Vector2(sin(k.t * 1.9), cos(k.t * 2.7) * 0.6) * mad
		turn += sin(k.t * 1.3) * 0.13 * u
		white = Kit.span(k.t, k.long - 7, k.long) * 0.95
		Ink.glow(c, at, r * 1.9, Color(1.0, 0.8, 0.3, 0.42 * heat), 3)
	if k.grow < 0.12:
		return
	c.draw_polyline(PackedVector2Array([root, root.lerp(at, 0.4) + Vector2(3, 0), at - Vector2(0, r * 0.8)]), Kit.INK, 9.0)
	c.draw_polyline(PackedVector2Array([root, root.lerp(at, 0.4) + Vector2(3, 0), at - Vector2(0, r * 0.8)]), Color("8d5a33"), 4.6)
	art.cone(c, at + (jolt if k.st == "swell" else Vector2.ZERO), r, heat, squash, turn, white)

func _giant(c: CanvasItem, g: Dictionary, mid: float, jolt: Vector2) -> void:
	var u := 0.0
	var at := BIG + Vector2(sin(s.t * 0.05) * 4.0, clampf(g.dip, -20.0, 26.0) * 0.8)
	var heat := 0.25
	var r := 66.0
	var white := 0.0
	if g.st == "come":
		at.y -= 250.0 * (1.0 - Kit.ease_out(Kit.span(g.t, 0, 46)))
	else:
		u = clampf(g.t / float(BIG_GOES - BIG_AT - 46), 0.0, 1.0)
		heat = 0.25 + 0.75 * Kit.ease_io(u)
		r += 24.0 * Kit.ease_io(u) + sin(g.t * (0.16 + 0.3 * u)) * 4.0 * (0.3 + u)
		at += Vector2(sin(g.t * 1.9), cos(g.t * 2.7) * 0.6) * u * u * 7.0
		white = Kit.span(s.t, BIG_GOES - 9, BIG_GOES) * 0.95
	Ink.glow(c, at, r * (1.7 + 0.2 * sin(s.t * 0.2)), Color(1.0, 0.82, 0.35, 0.3 + 0.45 * u), 4)
	for i in 10:   # rays that turn slowly behind it
		if u <= 0.02:
			break
		var a := TAU * i / 10.0 + s.t * 0.012
		var d := Vector2(cos(a), sin(a))
		var far := r * (1.25 + 0.75 * u + 0.1 * sin(s.t * 0.3 + i * 2.0))
		c.draw_colored_polygon(PackedVector2Array([at + d.orthogonal() * 9.0, at + d.rotated(0.09) * far, at + d.rotated(-0.09) * far, at - d.orthogonal() * 9.0]), Color(1.0, 0.86, 0.4, 0.42 * u))
	var root := Vector2(480, 24 + mid)
	c.draw_line(root, at - Vector2(0, r * 0.8), Kit.INK, 17.0)
	c.draw_line(root, at - Vector2(0, r * 0.8), Color("8d5a33"), 10.0)
	c.draw_line(root - Vector2(2.5, 0), at - Vector2(2.5, r * 0.8), Color("d9843c"), 3.0)
	art.cone(c, at + jolt * 0.5, r, heat, Vector2.ONE, sin(g.t * 1.1) * 0.05 * u, white)

func _nut(c: CanvasItem, n: Dictionary) -> void:
	var at := Vector2(n.x, n.y - n.z)
	var v := Vector2(n.vx, -n.vz)
	var fast := v.length()
	if n.st == 0 and n.b == 0 and n.t < 44 and fast > 1.6 and n.wait == 0:   # the tail of the firework
		var back := v * minf(6.0, n.t * 0.8)
		var k := 1.0 - n.t / 44.0
		c.draw_set_transform(Vector2.ZERO)
		var side := v.orthogonal().normalized() * 6.5
		c.draw_colored_polygon(PackedVector2Array([at + side, at - back * 1.25, at - side]), Color(1.0, 0.62, 0.2, 0.85 * k))
		c.draw_colored_polygon(PackedVector2Array([at + side * 0.5, at - back, at - side * 0.5]), Color(1.0, 0.95, 0.65, 0.95 * k))
	var sq := Vector2(1.08, 1.08)
	if n.st == 0 and n.z < 14.0 and n.b > 0:
		sq = Vector2(1.22, 0.9)
	art.nut(c, Transform2D(n.a, sq, 0.0, at))

func _fighter(c: CanvasItem, i: int, h: Dictionary) -> void:
	var m: Dictionary = s.men[i]
	var p: Dictionary = m.pose.duplicate()
	var t: float = m.turn
	var face: float = m.face
	p.face = signf(face) * maxf(absf(face), 0.3) if face != 0.0 else 0.3
	var give := Ink.spring(m.squash, 0.13, 0.55, 0.2)
	p.sqx = give.x
	p.sqy = give.y
	p.bend = 1.0
	var wide := (signf(t) if t != 0.0 else 1.0) * maxf(absf(t), 0.22)
	var base := Transform2D(0.0, Vector2(wide, 1.0), 0.0, Vector2(h.x, h.y - h.z))
	if s.hold > 0 and h.st == "hurt":
		base.origin.x += sin(s.t * 2.6) * 3.0
	art.fighter(c, base, i, p, m, s.t)

func _bit(c: CanvasItem, b: Dictionary) -> void:
	var fade := 1.0 - Kit.span(b.t, 300, 330)
	var at := Vector2(b.x, b.y - b.z)
	var flat := 0.35 + 0.65 * absf(sin(b.t * 0.11 + b.a)) if b.z > 2.0 else 0.5
	if b.k == "husk":
		c.draw_set_transform(at, b.a, Vector2(1.35, 1.35 * flat))
		c.draw_colored_polygon(art.husk, Color(Kit.INK, fade))
		c.draw_set_transform(at, b.a, Vector2(1.0, 0.95 * flat))
		c.draw_colored_polygon(art.husk, Color(Color("e08a34"), fade))
	elif b.k == "feather":
		c.draw_set_transform(at, b.a, Vector2(1.25, 1.3 * flat))
		c.draw_colored_polygon(art.husk, Color(Kit.INK, fade))
		c.draw_set_transform(at, b.a, Vector2(0.95, 0.85 * flat))
		c.draw_colored_polygon(art.husk, Color(BLUE.lightened(0.15), fade))
	else:
		c.draw_set_transform(at, b.a, Vector2.ONE)
		c.draw_line(Vector2(-7, 0), Vector2(7, 1), Color(Kit.INK, fade), 4.0)
		c.draw_line(Vector2(-6, 0), Vector2(6, 1), Color(Color("6f8c2b"), fade), 1.8)
	c.draw_set_transform(Vector2.ZERO)

## The flash, the ring and the sparks of a cone that bursts. Only a formula of its age.
func _firework(c: CanvasItem, p: Dictionary) -> void:
	var at := Vector2(p.x, p.y)
	var t: float = p.t
	var size: float = p.s
	if t < 7.0:
		var star := PackedVector2Array()
		var core := PackedVector2Array()
		for i in 20:
			var a := TAU * i / 20.0 + 0.1
			var r := size * (1.5 if i % 2 == 0 else 0.72) * (0.7 + 0.1 * t) * (0.85 + 0.3 * Kit.noise(p.n + i))
			star.append(at + Vector2(cos(a), sin(a)) * r)
			core.append(at + Vector2(cos(a), sin(a)) * r * 0.68)
		c.draw_colored_polygon(star, Color(1.0, 0.72, 0.25, 1.0 - t / 8.0))
		c.draw_colored_polygon(core, Color(1.0, 1.0, 0.9, 1.0 - t / 9.0))
	if t < 22.0:
		var u := t / 22.0
		var r := size * (0.8 + 1.7 * Kit.ease_out(u))
		c.draw_arc(at, r, 0.0, TAU, 40, Color(Kit.INK, 0.5 * (1.0 - u)), 12.0 * (1.0 - u) + 2.0)
		c.draw_arc(at, r, 0.0, TAU, 40, Color(1.0, 0.93, 0.6, 1.0 - u), 8.0 * (1.0 - u) + 1.0)
	var fade := 1.0 - Kit.span(t, 26, 60)
	var warm := PackedVector2Array()
	var pale := PackedVector2Array()
	var many := 16 if size < 65.0 else 26
	for i in many:
		var a := TAU * (i + 0.7 * Kit.noise(p.n + i * 3)) / many
		var v := Vector2(cos(a), sin(a)) * size * (0.13 + 0.07 * Kit.noise(p.n + i * 5))
		var go := (1.0 - pow(0.94, t)) / 0.06
		var was := (1.0 - pow(0.94, maxf(t - 7.0, 0.0))) / 0.06
		var q := at + v * go + Vector2(0, 0.022 * t * t)
		var z := at + v * was + Vector2(0, 0.022 * maxf(t - 7.0, 0.0) * maxf(t - 7.0, 0.0))
		(warm if i % 2 == 0 else pale).append_array([z, q])
	c.draw_multiline(warm, Color(1.0, 0.6, 0.2, fade), 4.0)
	c.draw_multiline(pale, Color(1.0, 0.95, 0.7, fade), 3.0)

func _glint(c: CanvasItem, at: Vector2, u: float, r: float) -> void:
	var k := Kit.swell(0.25 + u * 0.75)
	var d := r * (0.5 + u)
	var b := r * 0.2 * k
	c.draw_colored_polygon(PackedVector2Array([at + Vector2(0, -d), at + Vector2(b, -b), at + Vector2(d, 0), at + Vector2(b, b), at + Vector2(0, d), at + Vector2(-b, b), at + Vector2(-d, 0), at + Vector2(-b, -b)]), Color(1.0, 0.97, 0.75, 1.0 - u))

## The jay acts: tilt, head, lid and wings for each thing it does.
func _jay(c: CanvasItem, j: Dictionary) -> void:
	var t: float = j.t
	var p := {"took": j.took, "tail": sin(s.t * 0.06 + j.id) * 0.05, "lid": 0.36}
	var at := Vector2(j.x, j.y - j.z)
	var dir: float = j.dir
	match j.st:
		"perch":
			var beat := int(s.t / 34.0 + j.id * 5)
			var turn := Kit.ease_io(clampf(fposmod(s.t / 34.0, 1.0) * 5.0, 0.0, 1.0))
			p.nod = lerpf(Kit.noise(beat - 1), Kit.noise(beat), turn) * 0.7 - 0.25
			p.look = Vector2(1.8, 1.2)
			p.sq = Vector2(1.0, 1.0 + 0.02 * sin(s.t * 0.12 + j.id))
			dir = 1.0 if j.x < 480.0 else -1.0
			if s.win >= 0 and t > 10.0:
				p.beak = 0.8 * absf(sin(s.t * 0.2 + j.id))
				p.wing = "fly"
				p.w = sin(s.t * 0.5 + j.id) * 0.8
		"fly":
			var u: float = t / j.long
			var beat := s.t * 0.52 + j.id * 2.0
			p.wing = "fly"
			p.w = sin(beat)
			p.leg = "tuck"
			p.a = lerpf(-0.25, 0.3, clampf(u * 1.4, 0.0, 1.0))
			at.y += sin(beat - 0.8) * 4.0
			p.tail = 0.25
			p.lid = 0.3
			if j.goal == "rob" and u > 0.25 and u < 0.7:   # wings half shut: it dives
				p.w = 0.7 + 0.1 * sin(beat)
				p.a = 0.55
			if u > 0.76:   # brakes: body up, tail spread, feet first
				var k := Kit.span(u, 0.76, 0.96)
				p.a = lerpf(0.3, -0.5, k)
				p.leg = "reach"
				p.fan = k
				p.nod = 0.4 * k
			p.sq = Vector2(1.0 + 0.04 * sin(beat), 1.0 - 0.04 * sin(beat))
		"strut":
			p.sq = Ink.spring(t, 0.22, 0.5, 0.16)
			if t < 10.0:
				p.head = Vector2(0, 0)
			elif t < 50.0:   # chest out, head thrown at each step
				var beat := fposmod((t - 10.0) / 13.0, 1.0)
				p.a = -0.2
				p.tail = 0.3
				p.head = Vector2(6.0 * Kit.swell(beat) - 2.0, 0)
				p.stamp = Kit.swell(beat)
				at.y -= 3.0 * Kit.swell(beat)
			elif t < 62.0:
				var k := Kit.swell(Kit.span(t, 48, 72))
				p.a = 0.75 * k
				p.tail = -0.1 * k
				p.head = Vector2(5, 7) * k
				p.nod = 0.6 * k
				p.beak = 0.7 * k
			else:   # got it: head high, and a look at everybody
				var k := Kit.span(t, 62, 70)
				p.a = lerpf(0.75, -0.2, Kit.overshoot(k))
				p.head = Vector2(5, 7).lerp(Vector2(0, -4), k)
				p.nod = lerpf(0.6, -0.35, k)
				p.lid = 0.62
				p.look = Vector2(-1.4 if t > 74.0 else 1.6, 0.6)
				p.tail = 0.35 * k
		"rob":
			var peck := maxf(maxf(Kit.swell(Kit.span(t, 28, 48)), Kit.swell(Kit.span(t, 56, 76))), Kit.swell(Kit.span(t, 84, 104)))
			p.sq = Ink.spring(t, 0.25, 0.5, 0.16)
			p.a = 0.6 * peck - 0.12
			p.head = Vector2(4, 8) * peck
			p.nod = 0.7 * peck - 0.15
			p.beak = 0.6 * peck if j.took == 0 else 0.25
			p.lid = 0.6
			p.look = Vector2(-1.6, 0.3) if fposmod(t, 28.0) < 10.0 else Vector2(1.6, 0.8)
			p.tail = 0.3 - 0.4 * peck
		"plant":
			var peck := maxf(Kit.swell(Kit.span(t, 8, 20)), maxf(Kit.swell(Kit.span(t, 20, 31)), Kit.swell(Kit.span(t, 30, 43))))
			p.sq = Ink.spring(t, 0.2, 0.5, 0.16)
			p.a = 0.72 * peck - 0.08
			p.head = Vector2(5, 7) * peck
			p.nod = 0.6 * peck
			p.stamp = maxf(Kit.swell(Kit.span(t, 40, 46)), Kit.swell(Kit.span(t, 51, 58)))
			if t > 58.0:   # proud of its work
				p.wing = "hip"
				p.nod = 0.25 * sin((t - 58.0) * 0.45) * (1.0 - Kit.span(t, 70, 84))
				p.lid = 0.5
		"fright":
			p.wing = "fly"
			p.w = sin(t * 1.5)
			p.puff = 1.0 - Kit.span(t, 10, 26)
			p.beak = 1.0
			p.lid = 0.0
			p.look = Vector2.ZERO
			p.leg = "reach"
			p.fan = 1.0
			p.a = -0.5 + 0.2 * sin(t * 0.8)
			p.white = 0.9 if s.hold > 0 else maxf(0.6 - t * 0.12, 0.0)
			if s.hold > 0:
				p.sq = Vector2(1.25, 0.78)
				at.x += sin(s.t * 2.8) * 3.0
		"scold":   # wings on its hips
			var cry := maxf(maxf(Kit.swell(Kit.span(t, 6, 20)), Kit.swell(Kit.span(t, 23, 37))), Kit.swell(Kit.span(t, 40, 56)))
			p.wing = "hip" if t > 3.0 else "fold"
			p.beak = cry
			p.cross = 1.0
			p.lid = 0.3
			p.nod = -0.1 + 0.35 * cry
			p.head = Vector2(5, 1) * cry
			p.a = 0.14 * cry
			p.puff = 0.35 * cry
			p.stamp = Kit.swell(Kit.span(t, 58, 66)) + Kit.swell(Kit.span(t, 67, 75))
			dir = 1.0 if j.x < 480.0 else -1.0
		"gift":
			p.sq = Ink.spring(t, 0.25, 0.5, 0.16)
			var bow := Kit.swell(Kit.span(t, 20, 46))
			p.a = 0.5 * bow
			p.head = Vector2(5, 6) * bow
			p.nod = 0.5 * bow
			p.beak = 0.6 * bow
			p.lid = 0.25
			if t > 50.0:
				p.wing = "fly"
				p.w = sin(t * 0.5) * 0.7
				p.beak = 0.7 * absf(sin(t * 0.2))
	art.jay(c, at, dir, p)

# ================================================================ sounds

func make_sounds() -> Dictionary:
	var out := {
		"creak": Synth.mix([Synth.tone(95, 180, 0.34, 0.3, "saw", 0.05), Synth.tone(142, 262, 0.34, 0.16, "square", 0.08)]),
		"creak2": Synth.mix([Synth.tone(150, 330, 0.3, 0.3, "saw", 0.05), Synth.tone(228, 495, 0.3, 0.14, "square", 0.08)]),
		"groan": Synth.mix([Synth.tone(48, 110, 0.9, 0.5, "saw", 0.1), Synth.tone(72, 160, 0.8, 0.2, "triangle", 0.1)]),
		"burst": Synth.mix([Synth.tone(300, 50, 0.24, 0.7), Synth.hiss(0.3, 0.5, 0.35), Synth.after(Synth.hiss(0.05, 0.25, 0.05), _crackle(9, 0.3), 0.09)]),
		"boom": Synth.mix([Synth.tone(150, 32, 0.7, 0.9), Synth.hiss(0.6, 0.6, 0.7), Synth.tone(523, 1046, 0.5, 0.14, "triangle"), Synth.after(Synth.hiss(0.05, 0.2, 0.05), _crackle(18, 0.75), 0.12)]),
		"tok": Synth.mix([Synth.tone(760, 430, 0.055, 0.42, "triangle"), Synth.hiss(0.018, 0.2, 0.1)]),
		"tik": Synth.tone(1150, 780, 0.035, 0.24, "triangle"),
		"flick": Synth.tone(330, 760, 0.09, 0.18, "triangle"),
		"bump": Synth.mix([Synth.tone(170, 48, 0.2, 0.85), Synth.hiss(0.09, 0.5, 0.4), Synth.after(Synth.tone(500, 260, 0.06, 0.3, "triangle"), Synth.tone(420, 210, 0.07, 0.25, "triangle"), 0.05)]),
		"spill": _rattle(9),
		"swish": Synth.hiss(0.11, 0.22, 0.25),
		"hup": Synth.tone(240, 520, 0.12, 0.2, "triangle"),
		"thud": Synth.mix([Synth.tone(120, 52, 0.12, 0.45), Synth.hiss(0.06, 0.2, 0.7)]),
		"flap": Synth.hiss(0.06, 0.13, 0.7),
		"steal": Synth.after(Synth.tone(620, 880, 0.06, 0.24, "square"), Synth.tone(930, 1240, 0.08, 0.22, "square"), 0.07),
		"pat": Synth.tone(190, 90, 0.07, 0.4),
		"sprout": Synth.after(Synth.tone(260, 620, 0.13, 0.28, "triangle"), Synth.tone(780, 1040, 0.16, 0.24, "triangle"), 0.1),
		"caw": _kra(0.16, 1.0, 0.3),
		"scold": Synth.after(_kra(0.1, 1.15, 0.3), _kra(0.15, 0.92, 0.32), 0.1),
		"squawk": Synth.mix([_kra(0.3, 1.5, 0.4), Synth.tone(1500, 500, 0.2, 0.14, "saw")]),
		"bell": Synth.after(_ding(880), _ding(880), 0.22),
		"aww": Synth.after(Synth.after(Synth.tone(311, 300, 0.24, 0.26, "saw", 0.03), Synth.tone(293, 282, 0.24, 0.26, "saw", 0.03), 0.23), Synth.tone(277, 208, 0.6, 0.28, "saw", 0.03), 0.46),
	}
	var scale := [523.0, 587.0, 659.0, 784.0, 880.0, 1047.0, 1175.0, 1319.0]
	for i in 8:   # a marimba that climbs while you go on catching
		out["in%d" % i] = Synth.mix([Synth.tone(scale[i], scale[i], 0.2, 0.36), Synth.tone(scale[i] * 3.93, scale[i] * 3.9, 0.05, 0.14), Synth.hiss(0.012, 0.14, 0.2)])
	out["start"] = _tune([[392, 0.0], [523, 0.12], [659, 0.24], [784, 0.36], [659, 0.5], [784, 0.62]], 0.22)
	out["win"] = _tune([[523, 0.0], [659, 0.12], [784, 0.24], [1047, 0.36], [784, 0.54], [1047, 0.66], [1319, 0.8], [1568, 1.0]], 0.3)
	return out

func _tune(notes: Array, volume: float) -> PackedFloat32Array:
	var out := PackedFloat32Array()
	for n in notes:
		var hz: float = n[0]
		out = Synth.after(out, Synth.mix([Synth.tone(hz, hz, 0.36, volume, "triangle"), Synth.tone(hz * 0.5, hz * 0.5, 0.24, volume * 0.5), Synth.tone(hz * 2.0, hz * 2.0, 0.08, volume * 0.3)]), n[1])
	return out

func _ding(hz: float) -> PackedFloat32Array:
	return Synth.mix([Synth.tone(hz, hz, 0.7, 0.34), Synth.tone(hz * 2.52, hz * 2.5, 0.4, 0.16), Synth.tone(hz * 4.1, hz * 4.0, 0.15, 0.1)])

func _crackle(many: int, seconds: float) -> PackedFloat32Array:
	var out := PackedFloat32Array()
	for i in many:
		out = Synth.after(out, Synth.mix([Synth.hiss(0.02, 0.3, 0.05), Synth.tone(1500 + 1400 * Kit.noise(i), 900, 0.03, 0.14)]), seconds * (i + Kit.noise(i + 40)) / many)
	return out

func _rattle(many: int) -> PackedFloat32Array:
	var out := PackedFloat32Array()
	for i in many:
		var hz := 520.0 + 520.0 * Kit.noise(i + 7)
		out = Synth.after(out, Synth.tone(hz, hz * 0.6, 0.045, 0.3, "triangle"), 0.04 * i + 0.02 * Kit.noise(i))
	return out

## The voice of the jay: a saw cut in slices, with breath in it.
func _kra(seconds: float, high: float, volume: float) -> PackedFloat32Array:
	var out := Synth.mix([Synth.tone(820 * high, 560 * high, seconds, volume, "saw", 0.01), Synth.tone(1240 * high, 850 * high, seconds, volume * 0.5, "square", 0.01), Synth.hiss(seconds, volume * 0.6, 0.2)])
	for i in out.size():
		out[i] *= 0.45 + 0.55 * absf(sin(i * 0.0125))
	return out
