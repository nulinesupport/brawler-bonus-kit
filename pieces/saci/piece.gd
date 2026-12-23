extends "res://kit/boss.gd"
## SACI: the one-legged prankster of the street, all wind and tricks.
##
## 0.0 s  A dust devil crosses the street from the right and steals the petals of the arches. It grows, two eyes open in it.
## 1.4 s  It bursts into ribbons, he drops out of it, lands on his only foot and folds like a spring, whistles his two notes, tips his cap.
## Loop   He hops around you (crouch, stretch, tuck, squash), plays a trick, and then strikes a cheeky pose: that is when he can be hit.
## Tricks kick   coils, a slow pirouette on the toes with the arms up, then the leg goes round at the height of the belt. Guard, or leave his lane.
##        whirl  pulls the cap down, turns into wind from the foot up, wanders across the whole street. Leave its lane.
##        cap    winds up behind the shoulder and throws it. It flies out, hangs spinning, comes back. Guard, jump, or leave the lane.
##        smoke  sucks on the pipe until the ember glows, chest full, then leans out and blows a slow cloud. (phase 2)
##        fake   splits into two dust devils that cross each other. One is him: it hops and has a red ribbon. Hit that one! (phase 2)
##        storm  conducts three dust devils, one lane after the other, standing on his toes. (phase 3)
## Weak   Without the cap he has no magic: he tries to vanish, only a cough of dust comes, he holds his head and hops in panic. Double damage.
##        A blow on the flying cap knocks it to the ground, and he must hop after it and pick it up.
## Hits   Four ticks still, white, bent back over the foot, burst and dust; three in a row and he vanishes. Without the cap he can only hop away.
## Pace   1: a trick and a long pose. 2: vanishes first and comes from the other side. 3: three tricks in one breath, then he has no breath left.
## End    He flies, sits down hard, the cap floats away, he folds his arms and sulks. A bottle hops in, drinks him up, the cap falls on the neck
##        as a stopper, and the bottle hops away, furious, in his own rhythm.
const Ink := preload("res://pieces/saci/ink.gd")
const Imp := preload("res://pieces/saci/imp.gd")
const Wind := preload("res://pieces/saci/wind.gd")
const Poses := preload("res://pieces/saci/poses.gd")

const INTRO := 150
const BURST := 88           # intro: the tick in which the wind opens
const CAP_OUT := 50         # ticks of each flight of the cap, the same as its `live`
const CAP_WARN := 34
const TWIST := 22           # ticks to become wind
const HIDDEN := 18
const LANES := [382.0, 424.0, 465.0]
const SAND := Color("e9c4b4")

var imp := Imp.new()        # only keeps smooth outlines made from constants

func info() -> Dictionary:
	return {"kind": "boss", "title": "Saci", "city": "rio", "seconds": 99, "intro": INTRO, "outro": 336}

func start() -> void:
	s.boss = {"x": 690.0, "y": 420.0, "half": 34.0, "tall": 185.0, "hp": 330 if s.players == 1 else 720, "z": 0.0}
	s.rest = 40             # ticks until the next trick
	s.turn = 0              # tricks played
	s.chain = 0             # phase 3: tricks in this breath
	s.next = ""             # the trick that waits for the end of a hop or of the magic
	s.hop = [0.0, 0.0, 0.0, 0.0]
	s.vx = 0.0
	s.hold = 0
	s.combo = 0
	s.combo_t = 0
	s.was = Poses.REST.duplicate()
	s.mix_at = -100
	s.mix = 1
	s.cap = {"st": "on", "x": 0.0, "y": 0.0, "z": 0.0, "vx": 0.0, "vz": 0.0, "t": 0, "id": -1}
	s.decoy = {"on": false, "x": 0.0, "y": 0.0, "t": 0, "id": -1}
	s.real = -1
	s.tail = []
	s.tail_v = []
	s.smoke = []
	s.marks = []            # [kind, x, y, z, tick, size]: dust, bursts, petals
	s.gust = 0.0            # the wind over the whole street in phase 3

func moves() -> Dictionary:
	return {
		"kick": {"warn": 30, "live": 9, "wide": 250, "deep": 54, "damage": 12, "guard": true, "jump": false},
		"whirl": {"warn": 36, "live": 88, "wide": 92, "deep": 46, "damage": 13, "guard": false, "jump": false},
		"cap": {"warn": CAP_WARN, "live": CAP_OUT, "wide": 62, "deep": 40, "damage": 11, "guard": true, "jump": true},
		"smoke": {"warn": 42, "live": 140, "wide": 124, "deep": 56, "damage": 9, "guard": false, "jump": false},
		"fake": {"warn": 40, "live": 52, "wide": 88, "deep": 46, "damage": 13, "guard": false, "jump": false},
		"storm": {"warn": 46, "live": 116, "wide": 92, "deep": 40, "damage": 14, "guard": true, "jump": false},
	}

func poses() -> Array:
	return [["entrance", "a dust devil crosses the street with petals, two eyes open in it, it bursts and he lands on one foot, tips the cap; 150 ticks"],
		["idle", "balances on one leg, hip over the foot, arms out, toes grip, the ember breathes; loop of 70"],
		["hop", "crouch 6, push off the toes 3, tuck 6, reach for the floor 6, squash 4, rise 6"],
		["kick", "coil 10, pirouette on the toes with arms up 14, crouch 4, spinning leg at belt height 9, landing 15"],
		["vanish", "pulls the cap down, twists on the toes, becomes ribbons from the foot up, thins out; 22"],
		["appear", "ribbons open, drops out of them, lands, squash; 27"],
		["whirl", "only wind, the colours of his clothes in the ribbons, the foot hops below; 88"],
		["smoke", "hand to the pipe, breathes in leaning back until the chest is round 37, leans out on the toes and blows 14, back 14"],
		["cap throw", "takes the cap off, winds up behind the shoulder 29, throws over the front 4, follows through"],
		["fizzle", "tries to vanish without the cap: a cough of dust, feels his bare head; 40"],
		["panic hop", "the hop with both hands on the bare head"],
		["reach", "bounces on the toes with both hands up to the returning cap; 50"],
		["catch", "catches it, pulls it down with both hands so hard that he squats; 26"],
		["pick up", "bends down to the fallen cap, lifts it high, pulls it on; 44"],
		["split", "becomes wind and the wind divides into two dust devils; 50"],
		["storm", "conducts on the toes, one beat every 26 ticks, sways from side to side; 200"],
		["pose nose", "thumb on the nose, fingers wave, bouncing on the knee; 66"], ["pose bow", "tips the cap and bows without looking down; 66"],
		["pose cushion", "lies on a cushion of wind, hands behind the head, foot swinging; 68"], ["pose laugh", "points, holds his belly and laughs; 66"],
		["ouch", "bent back over the foot, heel up, eyes shut; 18"], ["tumble", "thrown out of the wind, one turn in the air, lands, dizzy; 100"],
		["tired", "hands on the knee, no breath; 110"], ["phase", "thrown up, pulls the cap down trembling, leaps with arms open, wind rises; 80"],
		["defeat", "flies back and sits down 34, folds the arms and sulks until 130, looks up at the bottle, is drunk by it 144 to 190"],
		["bottle", "hops in, drinks him, the cap falls on the neck 206, trembles, hops away in his rhythm until 336"]]

# ---------------------------------------------------------------- the fight

func magic() -> bool:
	return s.cap.st == "on"

## Is he only wind now, or away?
func is_wind() -> bool:
	var b: Dictionary = s.boss
	match b.st:
		"whirl":
			return b.t > 16
		"split":
			return b.t > 14 and b.t < 90
		"cross", "vanish", "away":
			return b.st != "vanish" or b.t > 12
	return false

func bot_goal(p: int) -> Dictionary:
	var h: Dictionary = s.heroes[p]
	if is_wind() and s.boss.st != "split" or s.boss.st == "phase":
		return {"x": h.x, "y": h.y, "attack": false}
	return {"x": s.boss.x, "y": s.boss.y, "attack": true}

## Changes the state and blends from the pose of this moment, so that no pose changes in one frame.
func _to(state: String, mix := 5) -> void:
	s.was = body()
	s.mix_at = s.t
	s.mix = mix
	go(state)

func mark(kind: String, x: float, y: float, z: float, size: float) -> void:
	s.marks.append([kind, x, y, z, s.t, size])

func step(inputs: Array) -> void:
	super(inputs)
	_scene()
	_loose()
	s.marks = s.marks.filter(func(m): return s.t - m[4] < 60)

func boss_tick() -> void:
	var b: Dictionary = s.boss
	s.combo_t += 1
	if s.combo_t > 50:
		s.combo = 0
	_cap_tick()
	if s.phase == 3:
		s.gust = minf(s.gust + 0.01, 1.0)
	if s.hold > 0:
		s.hold -= 1
		b.t -= 1
		return
	var h := nearest_hero()
	match b.st:
		"idle":
			b.dir = 1 if h.x > b.x else -1
			s.rest -= 1
			if s.cap.st == "back":
				_to("reach")
			elif s.cap.st == "fallen" and absf(b.x - s.cap.x) < 30.0 and absf(b.y - s.cap.y) < 26.0:
				_to("pick")
			elif magic() and s.next == "kick" and absf(h.x - b.x) < 150.0 and absf(h.y - b.y) < 26.0:
				s.next = ""
				_begin("kick", h)
			elif magic() and s.rest <= 0:
				_choose(h)
			elif b.t >= _pause():
				_hop(h)
		"hop":
			_hop_tick()
		"kick":
			if b.t == 11:
				play("twirl")
			if b.t == 30:
				play("kick")
			if b.t == 46:
				_land(1.0)
			if b.t >= 60:
				_after()
		"whirl":
			_whirl_tick()
		"smoke":
			if b.t == 8:
				play("breath")
			if b.t == 42:
				play("puff")
			if b.t >= 72:
				_after()
		"cap":
			if b.t == 9:
				mark("glint", b.x, b.y, 200.0, 20.0)
			if b.t == CAP_WARN - 1:
				play("throw")
			if b.t >= 54:
				_to("fizzle", 8)
		"fizzle":
			if b.t == 11:
				play("fizzle")
				mark("dust", b.x, b.y, 0.0, 26.0)
			if b.t >= 40:
				_to("idle", 8)
		"reach":
			b.dir = 1 if s.cap.x > b.x else -1
			if s.cap.st != "back":
				_to("idle" if not magic() else "catch")
		"catch":
			if b.t == 13:
				play("snap")
				mark("petals", b.x, b.y, 120.0, 60.0)
			if b.t >= 28:
				_after()
		"pick":
			if b.t == 18:
				s.cap.st = "hand"
			if b.t == 33:
				s.cap.st = "on"
				s.tail = []
				play("snap")
				mark("petals", b.x, b.y, 120.0, 60.0)
			if b.t >= 44:
				s.rest = 20
				_to("idle")
		"split":
			_split_tick(h)
		"cross":
			_cross_tick()
		"storm":
			_storm_tick()
		"taunt0", "taunt1", "taunt2", "taunt3":
			if b.t == 14:
				play("laugh")
			if b.t == 58 and b.st == "taunt2":
				_land(0.9)
			if b.t >= 68:
				s.rest = [34, 20, 10][s.phase - 1]
				_to("idle")
		"tired":
			if b.t % 28 == 12:
				play("pant")
			if b.t >= 110:
				s.chain = 0
				s.rest = 16
				_to("idle")
		"ouch":
			b.x = clampf(b.x + s.vx, 60.0, Kit.W - 60.0)
			s.vx *= 0.8
			if b.t >= 16:
				_shaken(h)
		"tumble":
			b.x = clampf(b.x + s.vx, 60.0, Kit.W - 60.0)
			s.vx *= 0.93
			if b.t == 24:
				s.vx = 0.0
				_land(1.4)
			if b.t == 44:
				play("dizzy")
			if b.t >= 104:
				s.rest = 14
				_to("idle")
		"vanish":
			if b.t == 6:
				play("vanish")
			if b.t >= TWIST:
				mark("petals", b.x, b.y, 90.0, 90.0)
				mark("dust", b.x, b.y, 0.0, 34.0)
				b.z = 900.0
				go("away")
		"away":
			if b.t == 2:
				_elsewhere(h)
			if b.t >= HIDDEN:
				b.z = 0.0
				b.dir = 1 if h.x > b.x else -1
				s.tail = []
				s.smoke = []
				go("appear")
				s.mix = 0
				play("appear")
		"appear":
			if b.t == 1:
				mark("petals", b.x, b.y, 100.0, 80.0)
			if b.t == 15:
				_land(1.0)
			if b.t >= 24:
				var trick: String = s.next
				s.next = ""
				if trick != "":
					_begin(trick, h)
				else:
					s.rest = mini(s.rest, 24)
					_to("idle")
		"phase":
			if b.t == 15:
				_land(1.2)
			if b.t == 28:
				play("breath")
			if b.t == 48:
				play("whistle")
				play("storm")
			if b.t == 62:
				_land(1.8)
				mark("ring", b.x, b.y, 0.0, 200.0)
				mark("petals", b.x, b.y, 80.0, 160.0)
			if b.t >= 80:
				s.rest = 0
				s.chain = 0
				s.turn = 0
				_to("idle")

func _pause() -> int:
	if not magic():
		return 5
	return [15, 11, 7][s.phase - 1]

func _land(force: float) -> void:
	play("land" if force > 0.9 else "hop")
	mark("dust", s.boss.x, s.boss.y, 0.0, 26.0 * force)

func _hop(h: Dictionary) -> void:
	var b: Dictionary = s.boss
	var x: float = b.x
	var y: float = b.y
	var far := 96.0
	if s.cap.st == "fallen":
		x = s.cap.x
		y = s.cap.y
	elif s.cap.st != "on":        # panic: to and fro, away from the fists
		x = b.x + (1.0 if b.x > h.x else -1.0) * rand_float(40, 80) * (1.0 if rand_int(0, 2) > 0 else -1.0)
		y = b.y + rand_float(-18, 18)
		far = 72.0
	elif s.next == "kick":
		x = h.x + (1.0 if b.x > h.x else -1.0) * 104.0
		y = h.y
		far = 125.0
	else:
		x = h.x + (1.0 if b.x > h.x else -1.0) * rand_float(130, 220)
		y = h.y + rand_float(-34, 34)
	var way := Vector2(x - b.x, (y - b.y)).limit_length(far)
	if absf(way.y) > 42.0:
		way.y = 42.0 * signf(way.y)
	s.hop = [b.x, b.y, clampf(b.x + way.x, 70.0, Kit.W - 70.0), clampf(b.y + way.y, 372.0, 474.0)]
	_to("hop", 3)

func _hop_tick() -> void:
	var b: Dictionary = s.boss
	var u := Kit.span(b.t, Poses.HOP_AIR, Poses.HOP_LAND)
	b.x = lerpf(s.hop[0], s.hop[2], u)
	b.y = lerpf(s.hop[1], s.hop[3], u)
	b.z = (30.0 + 0.16 * absf(s.hop[2] - s.hop[0])) * 4.0 * u * (1.0 - u)
	if b.t == Poses.HOP_AIR:
		play("hop")
		mark("dust", b.x, b.y, 0.0, 13.0)
	if b.t == Poses.HOP_LAND:
		b.z = 0.0
		play("tap")
		mark("dust", b.x, b.y, 0.0, 19.0)
	if b.t >= Poses.HOP_END:
		_to("idle", 3)

func _elsewhere(h: Dictionary) -> void:
	var b: Dictionary = s.boss
	var side := -1.0 if b.x > h.x else 1.0
	if rand_int(0, 3) == 0:
		side = -side
	if h.x + side * 190.0 < 90.0 or h.x + side * 190.0 > Kit.W - 90.0:
		side = -side
	var gap := 110.0 if s.next == "kick" else 190.0
	b.x = h.x + side * gap
	b.y = clampf(h.y + (0.0 if s.next == "kick" else rand_float(-20, 20)), 374.0, 472.0)

func _choose(h: Dictionary) -> void:
	var list := ["kick", "cap", "whirl"]
	if s.phase == 2:
		list = ["fake", "cap", "smoke", "kick", "whirl", "cap"]
	elif s.phase == 3:
		list = ["storm", "kick", "cap", "fake", "smoke", "cap", "whirl", "kick", "cap"]
	var trick: String = list[s.turn % list.size()]
	s.turn += 1
	if s.phase == 1 and s.turn > 1 and rand_int(0, 4) == 0:
		trick = "kick"
	if s.phase >= 2 and trick != "whirl" and trick != "fake" and s.chain == 0:
		s.next = trick
		_to("vanish")
	elif trick == "kick" and (absf(h.x - s.boss.x) > 150.0 or absf(h.y - s.boss.y) > 26.0):
		s.next = "kick"
		s.rest = 0
		_hop(h)
	else:
		_begin(trick, h)

func _begin(trick: String, h: Dictionary) -> void:
	var b: Dictionary = s.boss
	var dir: int = 1 if h.x > b.x else -1
	b.dir = dir
	match trick:
		"kick":
			strike("kick", b.x, b.y)
			_to("kick")
		"whirl":
			dir = 1 if b.x < Kit.W * 0.5 else -1       # always the long way
			b.dir = dir
			var to := Kit.W - 96.0 if dir > 0 else 96.0
			strike("whirl", b.x, b.y, (to - b.x) / 88.0)
			s.real = s.next_id - 1
			_to("whirl")
		"cap":
			if b.x + dir * 170.0 < 40.0 or b.x + dir * 170.0 > Kit.W - 40.0:
				dir = -dir
				b.dir = dir
			var end := clampf(b.x + dir * 470.0, 60.0, Kit.W - 60.0)
			strike("cap", b.x + dir * 56.0, b.y, (end - b.x - dir * 56.0) / CAP_OUT)
			s.cap.id = s.next_id - 1
			s.cap.st = "wind"
			s.cap.t = 0
			_to("cap")
		"smoke":
			strike("smoke", clampf(b.x + dir * 118.0, 60.0, Kit.W - 60.0), b.y, dir * 2.1)
			_to("smoke")
		"fake":
			_to("split")
		"storm":
			_to("storm")

## A trick is over: the cheeky pose, or the next trick of the same breath.
func _after() -> void:
	s.chain += 1
	if s.phase < 3:
		s.chain = 0
		var n: int = (s.turn + s.phase) % 4
		_to("taunt%d" % n, 6)
	elif s.chain >= 3:
		_to("tired", 8)
	else:
		s.rest = 8
		_to("idle")

func _whirl_tick() -> void:
	var b: Dictionary = s.boss
	for k in s.strikes:
		if k.id == s.real and k.t >= 36:
			k.vy = 1.5 * cos((k.t - 36) * 0.10) * (1.0 if k.id % 2 == 0 else -1.0)
			if k.y < 376.0 and k.vy < 0.0 or k.y > 470.0 and k.vy > 0.0:
				k.vy = 0.0
			b.x = k.x
			b.y = k.y
	if b.t == 8 or b.t == 40 or b.t == 72 or b.t == 104:
		play("wind")
	if b.t % 14 == 0 and b.t > 36:
		mark("dust", b.x, b.y, 0.0, 12.0)
	if b.t >= 125:
		_out()

## He steps out of the wind.
func _out() -> void:
	go("appear")
	s.mix = 0
	s.tail = []
	s.smoke = []
	play("appear")
	s.next = ""
	s.rest = 0
	mark("petals", s.boss.x, s.boss.y, 100.0, 80.0)
	go("pop")

func _split_tick(h: Dictionary) -> void:
	var b: Dictionary = s.boss
	if b.t == 6:
		play("vanish")
	if b.t == 22:
		var middle := clampf(h.x, 330.0, Kit.W - 330.0)
		var side := 1.0 if rand_int(0, 1) == 0 else -1.0
		s.hop = [b.x, b.y, middle + side * 245.0, clampf(h.y, 378.0, 468.0)]
		s.decoy = {"on": true, "x": b.x, "y": b.y, "t": 0, "id": -1, "to": middle - side * 245.0, "from": b.x}
		play("wind")
	if b.t > 22 and b.t <= 50:
		var u := Kit.ease_io(Kit.span(b.t, 22, 50))
		b.x = lerpf(s.hop[0], s.hop[2], u)
		b.y = lerpf(s.hop[1], s.hop[3], u)
		s.decoy.x = lerpf(s.decoy.from, s.decoy.to, u)
		s.decoy.y = b.y
	if b.t == 50:
		var v: float = (s.decoy.x - b.x) / 52.0
		strike("fake", b.x, b.y, v)
		s.real = s.next_id - 1
		strike("fake", s.decoy.x, b.y, -v)
		s.decoy.id = s.next_id - 1
		play("whistle")
	if b.t > 50:
		_decoy_hit()
		if b.t % 20 == 10:
			play("tap")
	if b.t >= 90:
		go("cross")
		play("wind")

func _cross_tick() -> void:
	var b: Dictionary = s.boss
	for k in s.strikes:
		if k.id == s.real:
			b.x = k.x
			b.y = k.y
		elif k.id == s.decoy.id:
			s.decoy.x = k.x
	if b.t >= 52:
		if s.decoy.on:
			_leaves()
		_out()

func _leaves() -> void:
	s.decoy.on = false
	mark("petals", s.decoy.x, s.decoy.y, 90.0, 130.0)
	mark("dust", s.decoy.x, s.decoy.y, 0.0, 30.0)
	mark("burst", s.decoy.x, s.decoy.y, 90.0, 30.0)
	play("leaves")

func _decoy_hit() -> void:
	if not s.decoy.on:
		return
	for h in s.heroes:
		if Hero.touches(h, s.decoy, s.decoy.x, s.decoy.y, 34.0, 0.0, 185.0) != "":
			s.strikes = s.strikes.filter(func(k): return k.id != s.decoy.id)
			_leaves()
			play("laugh")
			return

func _storm_tick() -> void:
	var b: Dictionary = s.boss
	if b.t == 1 or b.t == 27 or b.t == 53:
		var n: int = b.t / 26
		if n == 0:
			s.hop[0] = float(rand_int(0, 5))
		var order: Array = [[0, 1, 2], [2, 1, 0], [1, 0, 2], [1, 2, 0], [0, 2, 1], [2, 0, 1]][int(s.hop[0])]
		var from := -50.0 if (n + int(s.hop[0])) % 2 == 0 else Kit.W + 50.0
		strike("storm", from, LANES[order[n]], 9.0 if from < 0.0 else -9.0)
		play("storm" if n == 0 else "wind")
	if b.t % 52 == 26:
		play("whistle")
	if b.t >= 205:
		_after()

# ---------------------------------------------------------------- the cap

func _cap_tick() -> void:
	var b: Dictionary = s.boss
	var k: Dictionary = s.cap
	k.t += 1
	var mine := {}
	for one in s.strikes:
		if one.id == k.id:
			mine = one
	match k.st:
		"wind":
			if k.t >= CAP_WARN:
				k.st = "out"
				k.t = 0
				k.x = b.x + b.dir * 56.0
				k.y = b.y
				k.z = 112.0
				s.tail = []
		"out":
			if not mine.is_empty():
				k.x = mine.x
			if k.t % 11 == 5:
				play("fwip")
			if k.t > CAP_OUT:
				k.st = "hang"
				k.t = 0
				strike("cap", k.x, k.y, 1.0 if b.x > k.x else -1.0)
				k.id = s.next_id - 1
		"hang":
			if k.t % 11 == 5:
				play("fwip")
			if k.t >= CAP_WARN - 1:
				k.st = "back"
				k.t = 0
		"back":
			if not mine.is_empty():
				var left := maxf(CAP_OUT - k.t, 1.0)
				mine.vx = clampf((b.x - mine.x) / left, -11.0, 11.0)
				mine.vy = clampf((b.y - mine.y) / left, -1.6, 1.6)
				k.x = mine.x
				k.y = mine.y
			if k.t % 11 == 5:
				play("fwip")
			if absf(k.x - b.x) < 40.0 or k.t > CAP_OUT:
				s.strikes = s.strikes.filter(func(one): return one.id != k.id)
				k.st = "on"
				s.tail = []
				play("catch")
				if b.st in ["reach", "idle", "hop", "fizzle", "ouch"]:
					b.z = 0.0
					_to("catch")
		"fallen":
			k.z += k.vz
			k.x = clampf(k.x + k.vx, 70.0, Kit.W - 70.0)
			k.vz -= 0.7
			if k.z <= 0.0:
				k.z = 0.0
				if k.vz < -3.0:
					mark("dust", k.x, k.y, 0.0, 16.0)
					play("tap")
				k.vz *= -0.42
				k.vx *= 0.5
	if k.st in ["out", "hang", "back"]:
		for h in s.heroes:
			if Hero.touches(h, k, k.x, k.y, 30.0, 80.0, 140.0) != "":
				s.strikes = s.strikes.filter(func(one): return one.id != k.id)
				k.st = "fallen"
				k.t = 0
				k.vz = 7.5
				k.vx = 3.0 * h.dir
				mark("burst", k.x, k.y, k.z, 34.0)
				play("bonk")
				break

# ---------------------------------------------------------------- blows

func boss_hurt(_kind: String, damage: int, hero: Dictionary) -> int:
	var b: Dictionary = s.boss
	if b.st in ["phase", "whirl", "cross", "away", "vanish"]:
		return 0
	if b.st == "split" and b.t <= 22:
		return 0
	var out := damage if magic() else damage * 2
	var away := 1.0 if b.x >= hero.x else -1.0
	s.combo += 1
	s.combo_t = 0
	mark("gold" if not magic() else "burst", b.x - away * 16.0, b.y + 1.0, b.z + Hero.blow(hero).z - 14.0, 46.0 if not magic() else 32.0)
	play("ouch2" if not magic() else "ouch")
	if out >= b.hp:
		s.was = body()
		s.mix_at = s.t
		s.mix = 5
		b.dir = -int(away)
		b.z = 0.0
		s.end_x = clampf(b.x + away * 70.0, 210.0, Kit.W - 210.0)
		return out
	if b.st == "split":           # found in his own wind: thrown out of it
		s.strikes = s.strikes.filter(func(k): return k.id != s.real and k.id != s.decoy.id)
		if s.decoy.on:
			_leaves()
		b.dir = -int(away)
		s.tail = []
		s.smoke = []
		s.vx = away * 7.0
		play("gotcha")
		go("tumble")
		s.mix = 0
		s.hold = 5
	elif b.st in ["idle", "hop", "taunt0", "taunt1", "taunt2", "taunt3", "tired", "reach", "fizzle", "ouch"]:
		b.z = 0.0
		b.dir = -int(away)
		s.vx = away * (6.0 if not magic() else 4.5)
		var breathless: bool = b.st == "tired" or s.combo > 1 and s.chain >= 3
		_to("ouch", 2)
		s.hold = 4
		if breathless and s.combo < 4:
			s.combo = maxi(s.combo, 1)
	return out

func _shaken(h: Dictionary) -> void:
	if s.phase == 3 and s.chain >= 3:
		s.chain = 0
	if s.combo >= 3 and magic():
		s.combo = 0
		_to("vanish")
	elif s.combo >= 3 and s.cap.st != "back":
		s.combo = 0
		_hop(h)
	else:
		s.rest = mini(s.rest, 26)
		_to("idle")

func phase_changed(_phase: int) -> void:
	for k in s.strikes:
		if k.name in ["storm", "smoke"] and k.t > 20:
			mark("petals", k.x, k.y, 70.0, 100.0)
			mark("dust", k.x, k.y, 0.0, 34.0)
	s.strikes.clear()
	if s.decoy.on:
		_leaves()
	s.next = ""
	s.combo = 0
	if not magic():              # the magic brings it home
		mark("petals", s.cap.x, s.cap.y, s.cap.z, 50.0)
		s.cap.st = "on"
		s.tail = []
	s.boss.z = 0.0
	s.hold = 0
	_to("phase", 4)

# ---------------------------------------------------------------- what the kit does not move: the entrance, the end, the loose parts

func _scene() -> void:
	var b: Dictionary = s.boss
	if b.st == "intro":
		match int(b.t):
			4, 36:
				play("wind")
			62:
				play("vanish")
			BURST:
				play("appear")
				mark("petals", b.x, b.y, 110.0, 150.0)
			103:
				_land(1.5)
				mark("ring", b.x, b.y, 0.0, 120.0)
			112:
				play("whistle")
			126:
				play("laugh")
	elif b.st == "pop":
		if b.t == 15:
			_land(1.0)
		if b.t >= 24 and s.over == "":
			_after()
	elif b.st == "defeat":
		match int(b.t):
			2:
				play("fall")
				s.cap.st = "end"
				s.decoy.on = false
			34:
				play("land")
				mark("dust", s.end_x, b.y, 0.0, 44.0)
			72, 100:
				play("grump")
			98, 118, 138:
				play("glass")
			141:
				play("pop")
			150:
				play("suck")
			206:
				play("snap")
				play("glass")
			222:
				play("tune")
			240, 262, 284, 306:
				play("glass")
		if b.t == 34:
			b.x = s.end_x

## The tail of the cap and the thread of smoke live on their own: they follow late, swing past and settle.
func _loose() -> void:
	if s.boss.st in ["away", "cross"] or s.boss.st == "defeat" and s.boss.t > 190:
		return
	var p := body()
	var x := _place(p)
	if magic() or s.cap.st == "wind":
		var root := Imp.crown(x, p)
		if s.tail.is_empty():
			for i in 5:
				s.tail.append(root[1] + Vector2(-s.boss.dir * i * 8.0, -8.0 * i + i * i * 3.0))
				s.tail_v.append(Vector2.ZERO)
			s.tail_v = s.tail_v.slice(0, 5)
			while s.tail_v.size() < 5:
				s.tail_v.append(Vector2.ZERO)
		var up: Vector2 = (root[1] - root[0]).normalized()
		s.tail[0] = root[1]
		for i in range(1, 5):
			var one: Vector2 = s.tail[i]
			var v: Vector2 = s.tail_v[i]
			var before: Vector2 = s.tail[i - 1]
			# stiff near the head, loose at the end
			var stand := before + (up.rotated(-0.75 * s.boss.dir * i) * 15.0)
			v += (stand - one) * [0.0, 0.30, 0.10, 0.045, 0.02][i] + Vector2(-0.35 * s.gust * s.boss.dir, 0.55)
			v *= 0.80
			var there := one + v
			var d := there - before
			if d.length_squared() < 0.01:
				d = Vector2(0, 1)
			there = before + d.normalized() * 14.0
			s.tail_v[i] = (there - one).limit_length(26.0)
			s.tail[i] = there
	var mouth := Imp.pipe_mouth(x, p)
	for i in s.smoke.size():
		s.smoke[i] += Vector2(0.5 * sin(s.t * 0.06 + i * 0.7) - 0.8 * s.gust, -1.0 - 0.05 * i)
	if s.smoke.is_empty():
		s.smoke.append(mouth)
	s.smoke[0] = mouth
	if s.t % 5 == 0:
		s.smoke.insert(0, mouth)
		if s.smoke.size() > 10:
			s.smoke.pop_back()

# ---------------------------------------------------------------- the body now

func _raw() -> Dictionary:
	var b: Dictionary = s.boss
	var t: float = b.t
	var name: String = b.st
	if name == "intro":
		if t < BURST:
			name = "vanish"
			t = 13.0
		elif t < BURST + 34:
			name = "appear"
			t -= BURST
		else:
			name = "taunt1"
			t = minf(t - BURST - 34, 8.0) if t < INTRO - 12 else 8.0
	elif name == "pop":
		name = "appear"
	elif name in ["cross", "away"]:
		name = "vanish"
		t = 13.0
	elif name == "defeat":
		name = "sit"
	var p: Dictionary = Poses.REST.duplicate()
	p.merge(Poses.at(name, t, s.t, {"bare": not magic()}), true)
	if name == "idle":
		var a := sin(s.t * 0.09)
		var w := sin(s.t * 0.09 - 0.7)
		p.hip += Vector2(1.5 * w, 2.5 * a)
		p.chest += Vector2(2.5 * a, 3.5 * a)
		p.head += Vector2(3.0 * w, 3.5 * w)
		p.hand_a += Vector2(-3, -7) * sin(s.t * 0.09 - 1.2)
		p.hand_b += Vector2(3, 8) * sin(s.t * 0.09 - 1.2)
		p.tilt += 0.04 * w
		if not magic():
			p.hand_a = p.head + Vector2(-22, -20 - 3 * a)
			p.hand_b = p.head + Vector2(20, -24 + 3 * a)
	elif name == "kick":
		if t > 11.0 and t < 27.0:
			p.turn = cos((t - 11.0) / 16.0 * TAU)
		elif t >= 30.0 and t < 42.0:
			p.turn = cos((t - 30.0) / 12.0 * TAU * 2.0)
	elif name in ["vanish", "whirl", "split"]:
		if t > 8.0:
			p.turn = cos((t - 8.0) * (0.35 + 0.05 * minf(t - 8.0, 14.0)))
	if name != "defeat" and b.flash > 0 and not b.st in ["ouch", "tumble"]:
		p.chest.x -= b.flash * 1.4       # armour: the blow still bends him
		p.head.x -= b.flash * 2.4
	return p

func body() -> Dictionary:
	var p := _raw()
	var u := Kit.span(s.t, s.mix_at, s.mix_at + s.mix)
	if u < 1.0:
		var k := Kit.ease_io(u)
		for part in p:
			p[part] = lerp(s.was[part], p[part], k)
	return p

func _place(p: Dictionary) -> Transform2D:
	var b: Dictionary = s.boss
	var at := Vector2(b.x, b.y - (b.z if b.z < 500.0 else 0.0))
	if b.st == "defeat":
		at.x = lerpf(b.x, s.end_x, Kit.span(b.t, 0, 34))
		at.y -= 92.0 * 4.0 * Kit.span(b.t, 0, 34) * (1.0 - Kit.span(b.t, 0, 34)) + 9.0 * Kit.swell(Kit.span(b.t, 34, 44))
	elif b.st == "intro":
		at = _intro_at()
	if s.hold > 0:
		at.x += 4.0 * (1.0 if s.hold % 2 == 0 else -1.0)
	return Imp.place(at, b.dir, p)

func _intro_at() -> Vector2:
	var b: Dictionary = s.boss
	var u := Kit.ease_io(Kit.span(b.t, 0, 70))
	return Vector2(lerpf(1040.0, b.x, u) + 34.0 * sin(b.t * 0.09) * (1.0 - u), b.y - 26.0 * sin(u * PI * 2.0))

func _mood() -> String:
	var b: Dictionary = s.boss
	match b.st:
		"intro":
			return "laugh" if b.t > 126 else "wink" if b.t > 112 else "grin"
		"ouch", "tumble":
			return "ouch" if b.t < 26 else "tired"
		"taunt0":
			return "wink" if b.t > 10 else "sly"
		"taunt1":
			return "sly"
		"taunt2":
			return "sly" if b.t < 50 else "grin"
		"taunt3":
			return "laugh"
		"kick":
			return "sly" if b.t < 28 else "laugh"
		"smoke":
			return "puff" if b.t < 48 else "grin"
		"cap":
			return "sly" if b.t < 34 else "grin"
		"fizzle":
			return "grin" if b.t < 14 else "panic"
		"reach", "pick":
			return "panic" if b.t < 30 else "grin"
		"tired":
			return "tired"
		"storm":
			return "laugh" if (int(b.t) / 26) % 2 == 1 else "grin"
		"phase":
			return "ouch" if b.t < 14 else "angry" if b.t < 48 else "laugh"
		"defeat":
			return "ouch" if b.t < 46 else "sulk" if b.t < 134 else "panic"
	if not magic():
		return "panic"
	return "angry" if s.phase == 3 and b.st == "idle" else "grin"

func _grips() -> Array:
	match s.boss.st:
		"taunt0":
			return ["wiggle", "fist"]
		"taunt3":
			return ["open", "point"]
		"cap":
			return ["hold" if s.boss.t < 33 else "open", "open"]
		"smoke":
			return ["fist", "hold" if s.boss.t < 36 else "open"]
		"storm":
			return ["open", "point"]
		"tired":
			return ["fist", "fist"]
		"defeat":
			return ["open", "open"] if s.boss.t < 60 or s.boss.t > 134 else ["fist", "fist"]
	return ["open", "open"]

# ---------------------------------------------------------------- drawing

func draw(c: CanvasItem) -> void:
	var b: Dictionary = s.boss
	for k in s.strikes:
		var m: Dictionary = table()[k.name]
		Wind.warning(c, Vector2(k.x, k.y), m.wide, m.deep, minf(float(k.t) / m.warn, 1.0), k.t > m.warn, s.t)
	for m in s.marks:
		if m[0] == "ring":
			Ink.ring(c, Vector2(m[1], m[2]), s.t - m[4], 26, 20, m[5], SAND, 10.0)
	var order := []
	for h in s.heroes:
		order.append([h.y, 0, h])
	order.append([b.y, 1, b])
	if s.decoy.on:
		order.append([s.decoy.y - 0.5, 2, s.decoy])
	if s.cap.st in ["out", "hang", "back", "fallen", "end"]:
		order.append([s.cap.y + 0.5, 3, s.cap])
	for k in s.strikes:
		if k.name in ["storm", "smoke"]:
			order.append([k.y, 4, k])
	order.sort_custom(func(p, q): return p[0] < q[0])
	for one in order:
		match one[1]:
			0:
				Hero.draw(c, one[2], s.t)
			1:
				_him(c)
			2:
				_devil(c, Vector2(s.decoy.x, s.decoy.y), 1.0, 0.0, 40, _gather(s.boss.t))
			3:
				_cap_alone(c)
			4:
				if one[2].name == "storm":
					_storm_devil(c, one[2])
				else:
					_cloud(c, one[2])
	for m in s.marks:
		_mark(c, m)
	if s.gust > 0.0 and s.over == "":
		_street_wind(c)

func _gather(t: float) -> float:
	return Kit.ease_io(Kit.span(t, 22, 40)) if s.boss.st == "split" else 1.0

## One dust devil: ribbons behind, whatever is inside, ribbons in front.
func _devil(c: CanvasItem, at: Vector2, grow: float, his: float, seed_n: int, size := 1.0, many := 8, inside := Callable()) -> void:
	var tall := 205.0 * lerpf(0.55, 1.0, size)
	var wide := 58.0 * size
	if wide < 6.0:
		return
	Kit.shadow(c, at, 120.0 * size * grow)
	Wind.skirt(c, at, s.t, wide * 1.15, grow)
	var r: Dictionary = Wind.ribbons(s.t, tall, wide, grow, seed_n, his, many)
	Wind.paint(c, at, r.back)
	Wind.petals(c, at, s.t, tall, wide, seed_n, false, 7, grow)
	if inside.is_valid():
		inside.call_it()
	Wind.paint(c, at, r.front)
	Wind.petals(c, at, s.t, tall, wide, seed_n, true, 7, grow)
