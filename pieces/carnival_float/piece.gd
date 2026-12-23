extends "res://kit/piece.gd"
## TAKE THE FLOAT APART. A carnival float is stuck in the street; two friends undress it to the beat of the drums.
##
## Storyboard
##  0.0  The float rolls in, its left wheel drops in a hole: BONK. The macaw king bows and swings back, the engine coughs smoke.
##  1.3  The drums start. All the loose parts light up on each beat: hit them when they shine and the blow counts double.
##  STEP 1  still targets at three heights. Wheels (kick): the end they held drops on the street and everything on it jumps.
##       Lanterns (punch). Plume masts (jump and kick): plumes sail down slowly, the garland and the lantern they held fall too.
##       Panels (kick): the painted skirt comes off, the old wooden frame shows, the deck sags in the middle.
##  STEP 2  faster drums, the tower sways. Three drums hold up the giant tambourine. One gone: it leans, the macaw flaps to stay up.
##       Two gone: it balances on the last one. Three gone: tambourine and macaw crash through the deck and all that was left flies.
##  STEP 3  faster again. The macaw is on the street, rocking like a roly-poly toy, and slaps with its wings (it lifts them a whole
##       beat before; guard, step away, or hit the wing first). Tail (kick), wings and beak (punch), crown (jump).
##       It ends as a plucked thing of wire and newspaper that still dances.
##  23   The drums stop. A roll. It swells and light comes through the cracks. One blow: it bursts,
##       and out of the paper bird fly the living ones. The crown comes down on the head of the best dancer.
##
## A hit: 3 ticks of stillness, white flash, the part leans away, the float rocks, scraps of paint. On the beat: gold star, bell, double.
## A break: 5 ticks, confetti, the whole part flies in an arc, bounces, settles; what it held follows a moment later.
const Ink := preload("res://pieces/carnival_float/ink.gd")
const Art := preload("res://pieces/carnival_float/art.gd")

const FX := 545.0       # the middle of the float when it is stuck
const FY := 424.0       # where its near wheels touch the street
const MY := 436.0       # and where the macaw lands
const NEAR := 440.0     # heroes stay on this side of it
const HALF := 260.0     # half the length of the deck
const DROP := 30.0      # how far an end falls when it loses its wheel
const DECK := 86.0      # height of the deck when level
const DRUM := 56.0      # height of the drums that hold the tambourine
const PAN := 30.0       # thickness of the tambourine
const STUCK := 72       # the tick of the bonk
const PLAY := 27 * 60   # the samba ends
const ROLL := 66        # the silence and the roll before the last blow
const BEATS := [40, 40, 36, 32, 32, 32, 32]   # ticks from beat to beat, by act
const WINDOW := 5       # a blow this close to the beat counts double
const POINTS := {"wheel": 300, "panel": 200, "lantern": 200, "fan": 400, "drum": 300, "tail": 300, "wing": 400, "crown": 500, "beak": 400, "body": 2000}
const LIFE := {"wheel": 3, "panel": 2, "lantern": 2, "fan": 2, "drum": 3}

var art := Art.new()    # shapes made once from constants

func info() -> Dictionary:
	return {"kind": "bonus", "title": "Take the float apart", "city": "rio", "seconds": 28}

func start() -> void:
	s.act = 0            # 0 arrives, 1 2 3 the steps, 4 the roll and the last blow, 5 burst, 6 the samba ended first
	s.since = 0          # ticks in this act
	s.over = 0           # tick of the end of play
	s.x = 1240.0
	s.vx = 0.0
	s.spin = 0.0         # wheels
	s.ends = [{"z": 0.0, "v": 0.0, "on": true}, {"z": 0.0, "v": 0.0, "on": true}]
	s.sag = 0.0
	s.sag_v = 0.0
	s.tilt = 0.0         # the tambourine
	s.tilt_v = 0.0
	s.sway = 0.0         # everything that dangles: arrives after the body
	s.sway_v = 0.0
	s.parts = []
	s.lost = []          # what is gone from the float, for the drawing
	s.loose = []         # parts in the air and on the street
	s.chain = []         # what falls because its support is gone
	s.fx = []
	s.bits = []          # confetti: one entry per burst
	s.floor = PackedVector2Array()
	s.floor_col = PackedColorArray()
	s.hold = 0
	s.shake = 0.0
	s.beat_t = 0
	s.beat_n = -1
	s.wreck = -1         # ticks since the deck broke
	s.pan_z = -1.0       # height of the tambourine while it falls
	s.pan_v = 0.0
	s.bird = {"x": 0.0, "z": 0.0, "v": 0.0, "a": 0.0, "va": 0.0, "face": -1.0, "to": -1, "jaw": 0.0, "flap": 0.0, "angry": 0,
		"slap": 0, "slap_t": 0, "rest": 0, "squash": 0.0, "squash_v": 0.0, "wide": 0.0, "hit": 0, "gone": false}
	s.best = 0
	for i in 2:
		_part("wheel", i, -185.0 if i == 0 else 185.0)
		_part("lantern", i, -172.0 if i == 0 else 172.0)
		_part("fan", i, -236.0 if i == 0 else 236.0)
	for i in 3:
		_part("panel", i, (i - 1) * 104.0)
		_part("drum", i, (i - 1) * 84.0)
	s.heroes[0].x = 170.0
	s.heroes[0].y = 456.0
	if s.players > 1:
		s.heroes[1].x = 880.0
		s.heroes[1].y = 462.0

func _part(kind: String, slot: int, x: float) -> void:
	var life: int = LIFE.get(kind, 2)
	if s.players > 1:
		life += 1
	s.parts.append({"kind": kind, "slot": slot, "x": x, "hp": life, "max": life, "hit": 0, "push": 0.0, "push_v": 0.0})

# ---------------------------------------------------------------- the beat

func beat_len() -> int:
	return BEATS[s.act]

## Ticks to the nearest beat, 0 on it.
func off_beat() -> int:
	return mini(s.beat_t, beat_len() - s.beat_t) if s.beat_n >= 0 else 99

## 0 dark, 1 on the beat: what shines counts double.
func shine() -> float:
	if s.beat_n < 0 or s.act >= 5 or s.act == 4 and s.since < ROLL:
		return 0.0
	var t: float = s.beat_t
	return maxf(1.0 - t / 11.0, 1.0 - (beat_len() - t) / 7.0)

func _music() -> void:
	if s.act == 0 or s.act >= 5:
		return
	s.beat_t += 1
	if s.beat_t >= beat_len() or s.beat_n < 0:
		s.beat_t = 0
		s.beat_n += 1
	var quarter := beat_len() / 4
	if s.beat_t % quarter != 0:
		return
	var step: int = (s.beat_n % 4) * 4 + s.beat_t / quarter
	if s.act == 4 and s.since < ROLL:
		if s.beat_t % quarter == 0:
			play("roll")
		return
	if step % 8 == 4:
		play("surdo")
	elif step % 8 == 0:
		play("surdo_high")
	if step % 16 == 11:
		play("surdo_ghost")
	play("caixa" if step % 4 in [0, 3] else "shaker")
	if [1, 0, 1, 0, 1, 1, 0, 1, 0, 1, 0, 1, 1, 0, 1, 0][step] == 1:
		play("tamborim")
	if s.act >= 2 and [1, 0, 0, 2, 0, 0, 2, 0, 1, 0, 1, 0, 2, 0, 0, 0][step] > 0:
		play("agogo" if [1, 0, 0, 2, 0, 0, 2, 0, 1, 0, 1, 0, 2, 0, 0, 0][step] == 1 else "agogo_high")
	if s.act >= 3 and step in [0, 6]:
		play("cuica")

# ---------------------------------------------------------------- one tick

func tick(inputs: Array) -> void:
	_music()
	s.shake *= 0.86
	for list in [s.fx, s.bits]:
		for p in list:
			p.t += 1
	s.fx = s.fx.filter(func(p): return p.t < 46)
	_settle_confetti()
	if s.hold > 0:
		s.hold -= 1
		return
	s.since += 1
	if s.act == 0:
		_arrive()
	if s.act in [1, 2, 3, 4] and s.t >= PLAY:
		_samba_ends()
	for i in s.players:
		var h: Dictionary = s.heroes[i]
		Hero.step(h, inputs[i] if s.act < 5 else 0)
		h.y = maxf(h.y, NEAR)
		if s.act in [3, 4]:
			_make_room(h)
	_springs()
	_bird()
	if s.act in [1, 2, 3] or s.act == 4 and s.since >= ROLL:
		_blows()
	_chain()
	_fly()
	if s.act == 1 and s.lost.size() >= (4 if s.players == 1 else 5):
		_go(2)
	if s.act == 3 and s.since > 40 and s.parts.is_empty() and s.chain.is_empty():
		_start_roll()
	if s.act == 4 and s.since == ROLL:
		_part("body", 0, 0.0)
		s.parts[-1].hp = 3
		s.beat_t = 0
	if s.act == 5:
		_after_burst()
	if s.wreck >= 0:
		s.wreck += 1

func _go(act: int) -> void:
	s.act = act
	s.since = 0
	s.beat_t = mini(s.beat_t, beat_len() - 1)
	if act == 2:
		play("whistle")

func finished() -> bool:
	return s.over > 0 and s.t >= s.over

func _samba_ends() -> void:
	_go(6)
	s.over = s.t + 140
	play("final")
	play("kraa")
	for h in s.heroes:
		Hero.cheer(h)

func _arrive() -> void:
	var u := float(s.since) / STUCK
	var before: float = s.x
	s.x = lerpf(1240.0, FX, 1.0 - pow(1.0 - u, 1.35)) if u < 1.0 else FX
	s.vx = s.x - before
	s.spin += s.vx / 33.0
	if s.since % 9 == 1:
		play("motor")
	if s.since % 7 == 0:
		_fx("dust", s.x + 215.0, FY + 2.0, 26.0)
	if s.since == STUCK:   # the wheel is in the hole
		play("bonk")
		play("horn")
		s.shake = 13.0
		s.hold = 4
		s.ends[0].v = -3.4
		s.sway_v = -0.075
		s.tilt_v = -0.022
		s.bird.va = -0.05
		s.bird.squash_v = 0.05
		_fx("dust", s.x - 185.0, FY + 4.0, 66.0)
	if s.since == STUCK + 10:
		play("whistle")
		_go(1)

# ---------------------------------------------------------------- the float as a body

## How far the deck has come down at x (from the middle), and its slope there. Negative = lower.
func deck_z(x: float) -> float:
	var u := (x + HALF) / (2.0 * HALF)
	return lerpf(s.ends[0].z, s.ends[1].z, u) - s.sag * 4.0 * u * (1.0 - u)

func deck_angle(x: float) -> float:
	return -(deck_z(x + 20.0) - deck_z(x - 20.0)) / 40.0

func _has(kind: String, slot: int) -> bool:
	for k in s.parts:
		if k.kind == kind and k.slot == slot:
			return true
	return false

func _springs() -> void:
	var slope: float = deck_angle(0.0)
	for i in 2:
		var e: Dictionary = s.ends[i]
		if e.on:
			var rest := -8.0 if i == 0 and s.act > 0 else 0.0     # the left one is in the hole
			e.v = (e.v + (rest - e.z) * 0.13) * 0.86
			e.z += e.v
		else:
			e.v -= 0.75
			e.z += e.v
			if e.z <= -DROP:
				e.z = -DROP
				if e.v < -2.0:
					s.shake = maxf(s.shake, -e.v * 1.5)
					s.tilt_v += (-0.0045 if i == 0 else 0.0045) * -e.v
					s.sway_v += (0.012 if i == 0 else -0.012) * -e.v
					s.bird.squash_v += 0.012 * -e.v
					_fx("dust", s.x + (-200.0 if i == 0 else 200.0), FY + 4.0, -e.v * 11.0)
					play("land")
				e.v *= -0.34
	var gone := 0
	for k in s.lost:
		gone += 1 if k[0] == "panel" else 0
	var low := minf(4.0 * gone + 1.0 * s.lost.size(), 18.0) if s.wreck < 0 else 0.0
	low = minf(low, maxf(DROP + (s.ends[0].z + s.ends[1].z) * 0.5, 0.0))   # it cannot go into the street
	s.sag_v = (s.sag_v + (low - s.sag) * 0.12) * 0.86
	s.sag += s.sag_v
	# the tambourine leans to the side where its drum is missing
	var to := 0.0
	var l := _has("drum", 0)
	var m := _has("drum", 1)
	var r := _has("drum", 2)
	if not l and r:
		to = -0.09 if m else -0.21
	elif l and not r:
		to = 0.09 if m else 0.21
	elif m and not l and not r:
		to = 0.13 * sin(s.t * 0.075)
	if s.act == 2:   # step 2: the tower dances
		to += 0.028 * sin(PI * (s.beat_n + float(s.beat_t) / beat_len()))
	s.tilt_v = (s.tilt_v + (to - s.tilt) * 0.05) * 0.88
	s.tilt = clampf(s.tilt + s.tilt_v, -0.34, 0.34)
	s.sway_v = (s.sway_v - s.sway * 0.03 - (deck_angle(0.0) - slope) * 0.5) * 0.955
	s.sway = clampf(s.sway + s.sway_v, -0.9, 0.9)
	for k in s.parts:
		k.hit = maxi(k.hit - 1, 0)
		k.push_v = (k.push_v - k.push * 0.24) * 0.8
		k.push += k.push_v

## Where the tambourine turns: over the drums that are left (x from the middle of the float).
func _pivot() -> float:
	var sum := 0.0
	var n := 0
	for k in s.parts:
		if k.kind == "drum":
			sum += k.x
			n += 1
	return sum / n if n > 0 else 0.0

## Top of the tambourine: middle of its skin, on the screen (without the height of the street).
func pan_at() -> Transform2D:
	var px := _pivot()
	var foot := Vector2(s.x + px, FY - DECK - DRUM - deck_z(px))
	if s.pan_z >= 0.0:
		foot = Vector2(s.x, FY - s.pan_z)
		px = 0.0
	return Transform2D(s.tilt + (deck_angle(px) if s.pan_z < 0.0 else 0.0), foot) * Transform2D(0.0, Vector2(-px, 0.0))

## The bird: origin between its feet.
func bird_at() -> Transform2D:
	var b: Dictionary = s.bird
	var sq := Vector2(1.0 + b.squash, 1.0 - b.squash)
	if s.act >= 3:
		return Transform2D(b.a, sq, 0.0, Vector2(s.x + b.x, MY - b.z))
	var p := pan_at()
	return Transform2D(b.a + p.get_rotation() * 0.4, sq, 0.0, p * Vector2(0.0, -PAN - 1.0))

## Solid box of a part: x of its left side, lowest height, width, tall.
func box_of(k: Dictionary) -> Rect2:
	var x: float = s.x + k.x
	var z := deck_z(k.x)
	match k.kind:
		"wheel":
			return Rect2(x - 32, 0, 64, 60)
		"panel":
			return Rect2(x - 48, 30 + z, 96, 52)
		"lantern":
			return Rect2(x - 18, 134 + z, 36, 40)
		"fan":
			return Rect2(x - 20, 176 + z, 40, 40)
		"drum":
			return Rect2(x - 22, DECK + z, 44, DRUM)
	var b := bird_at()
	var spots := {"tail": Vector3(96, 26, 26), "wing": Vector3(88, 108, 34), "crown": Vector3(-8, 204, 30), "beak": Vector3(52, 160, 26), "body": Vector3(0, 90, 46)}
	var q: Vector3 = spots[k.kind]
	var way := 1.0
	if k.kind in ["tail", "wing"]:
		way = -1.0 if k.slot == 0 else 1.0
	elif k.kind != "body":
		way = s.bird.face
	var at := b * Vector2(q.x * way, -q.y)
	return Rect2(at.x - q.z, MY - at.y - 24.0, q.z * 2.0, 48.0)

# ---------------------------------------------------------------- blows

func _late() -> bool:
	return s.act == 1 and s.t > 660 or s.act == 2 and s.t > 930 or s.act == 3 and s.t > 1350

func _blows() -> void:
	for h in s.heroes:
		if h.get("spent", -1) == h.swing:
			continue
		var b := Hero.blow(h)
		if b.is_empty():
			continue
		var best := {}
		var near := 1.0e9
		var aim := Vector2(h.x + h.dir * 78.0, {"punch": 138.0, "kick": 40.0, "air": 190.0}[b.kind])
		for k in s.parts:
			var r := box_of(k)
			var mid := r.get_center()
			if b.kind == "air" and r.end.y < 160.0 and h.air < 13:   # a flying kick is for what is high
				continue
			if Hero.touches(h, {}, mid.x, 455.0, r.size.x * 0.5, r.position.y, r.end.y) == "":
				continue
			var far := Vector2((mid.x - aim.x) * 0.7, mid.y - aim.y).length()
			if far < near:
				near = far
				best = k
		if not best.is_empty():
			h.spent = h.swing
			_strike(best, h, b)

func _strike(k: Dictionary, h: Dictionary, b: Dictionary) -> void:
	var on := off_beat() <= WINDOW
	var r := box_of(k)
	var at := Vector2(clampf(h.x + h.dir * (float(b.reach) - 34.0), r.position.x + 4.0, r.end.x - 4.0), clampf(b.z, r.position.y + 6.0, r.end.y - 6.0))
	k.hp -= (2 if on else 1) + int(_late())
	if k.kind == "body" and on:
		k.hp = 0
	k.hit = 6
	k.push_v = h.dir * 6.0
	s.hold = 3
	s.shake = maxf(s.shake, 5.0)
	if k.kind in ["wheel", "panel", "lantern", "fan", "drum"]:
		s.sway_v += h.dir * 0.02
		s.tilt_v += h.dir * (0.012 if k.kind == "drum" else 0.004)
		s.bird.va += h.dir * 0.01
	else:
		s.bird.va += h.dir * 0.026
		s.bird.squash_v += 0.02
		s.bird.hit = 8
		s.bird.to = -h.dir
		s.bird.angry = 26
		if s.bird.slap != 0 and k.kind == "wing" and s.bird.slap == (-1 if k.slot == 0 else 1):
			s.bird.slap = 0       # hit first: no slap
			s.bird.rest = 1
	_fx("star" if on else "burst", at.x, FY + 16.0 - at.y, 44.0 if on else 28.0)
	s.fx.append({"kind": "scraps", "x": at.x, "y": FY + 16.0 - at.y, "t": 0, "size": float(h.dir), "n": rand_int(0, 900), "tone": k.kind})
	play({"wheel": "clang", "lantern": "glass", "drum": "conga", "panel": "wood"}.get(k.kind, "paper"))
	if on:
		play("bell")
	if k.hp <= 0:
		_break(k, h.dir, h.slot, on, false)

func _break(k: Dictionary, dir: int, slot: int, on: bool, chained: bool) -> void:
	var r := box_of(k)
	var mid := r.get_center()
	var points: int = POINTS[k.kind] * (2 if on else 1)
	if chained:
		points /= 2
	s.score[slot] += points
	s.parts.erase(k)
	s.lost.append([k.kind, k.slot])
	s.fx.append({"kind": "points", "x": mid.x, "y": FY + 8.0 - mid.y, "t": 0, "size": float(points), "n": int(on)})
	if k.kind == "body":
		_burst(slot, on)
		return
	s.hold = maxi(s.hold, 3 if chained else 5)
	s.shake = maxf(s.shake, 9.0)
	_confetti(mid.x, FY + 8.0, mid.y, 26 if on else 18, 7.0 if on else 6.0, dir)
	play("crash")
	play("pop")
	match k.kind:
		"wheel":
			s.ends[k.slot].on = false
			s.ends[k.slot].v = 1.5
			_throw(k, mid, dir * 0.0 + (-5.6 if k.slot == 0 else 5.6), 5.5, 0.0)
			play("creak")
		"lantern":
			_throw(k, mid, dir * rand_float(3.0, 5.0), 8.5, dir * 0.16)
		"panel":
			_throw(k, mid, dir * rand_float(2.0, 3.6), 7.5, dir * 0.07)
			s.sag_v += 2.4
			play("creak")
		"fan":
			for i in 5:
				s.loose.append({"kind": "plume", "slot": i, "x": s.x + k.x + (i - 2) * 9.0, "y": FY + 10.0, "z": mid.y + 40.0 - absf(i - 2.0) * 8.0, "vx": (i - 2) * 1.5 + dir * 1.4,
					"vz": rand_float(5.5, 9.0), "a": (i - 2) * 0.42, "va": rand_float(-0.05, 0.05), "t": 0})
			if _has("lantern", k.slot):
				s.chain.append({"t": 11, "kind": "lantern", "slot": k.slot, "by": slot, "dir": 0})
		"drum":
			_throw(k, mid, dir * rand_float(4.0, 6.0), 7.0, dir * 0.2)
			s.tilt_v += (-0.02 if k.slot == 0 else 0.02) if k.slot != 1 else 0.0
			s.bird.flap = 1.0
			play("creak")
			play("kraa")
			if not (_has("drum", 0) or _has("drum", 1) or _has("drum", 2)):
				s.pan_z = DECK + DRUM + deck_z(0.0)
				s.pan_v = 2.0
				s.best = slot
		"tail":
			for i in 3:
				s.loose.append({"kind": "quill", "slot": i, "x": mid.x, "y": MY + 4.0, "z": 30.0 + i * 8.0, "vx": (-1.0 if k.slot == 0 else 1.0) * (2.0 + i), "vz": rand_float(5.0, 8.0), "a": i * 0.5, "va": 0.05, "t": 0})
		"wing":
			_throw(k, mid, (-5.0 if k.slot == 0 else 5.0), 9.0, (-0.13 if k.slot == 0 else 0.13))
			play("kraa")
		"crown":
			_throw(k, mid, dir * 2.4, 13.0, dir * 0.12)
			play("kraa")
		"beak":
			_throw(k, mid, s.bird.face * 4.4, 9.0, s.bird.face * 0.2)
			play("quack")

func _throw(k: Dictionary, mid: Vector2, vx: float, vz: float, va: float) -> void:
	s.loose.append({"kind": k.kind, "slot": k.slot, "x": mid.x, "y": FY + 10.0, "z": mid.y, "vx": vx, "vz": vz, "a": 0.0, "va": va, "t": 0})

func _fx(kind: String, x: float, y: float, size: float) -> void:
	s.fx.append({"kind": kind, "x": x, "y": y, "t": 0, "size": size, "n": rand_int(0, 900)})

func _confetti(x: float, y: float, z: float, many: int, power: float, dir: int) -> void:
	s.bits.append({"x": x, "y": y, "z": z, "t": 0, "n": rand_int(0, 299), "many": many, "power": power, "dir": dir})

## After it has come down, part of the confetti stays on the street until the end.
func _settle_confetti() -> void:
	for b in s.bits:
		if b.t == 150 and s.floor.size() < 700:
			var made := art.confetti(b, 150.0, 3)
			s.floor.append_array(made[0])
			s.floor_col.append_array(made[1])
	s.bits = s.bits.filter(func(b): return b.t < 150)

func _chain() -> void:
	for c in s.chain:
		c.t -= 1
	for c in s.chain.duplicate():
		if c.t > 0:
			continue
		s.chain.erase(c)
		for k in s.parts:
			if k.kind == c.kind and k.slot == c.slot:
				_break(k, c.dir if c.dir != 0 else (-1 if k.slot == 0 else 1), c.by, false, true)
				break

func _fly() -> void:
	for p in s.loose:
		p.t += 1
		if p.kind in ["plume", "quill"]:     # feathers sail
			p.vx *= 0.965
			p.vz = maxf(p.vz - 0.42, -1.5)
			if p.z > 3.0:
				p.x += p.vx + sin(p.t * 0.085 + p.slot * 1.7) * 1.9 * clampf(p.t / 25.0, 0.0, 1.0)
				p.a = lerpf(p.a, sin(p.t * 0.085 + p.slot * 1.7 + 0.9) * 0.75 + 1.2, 0.07)
			p.z = maxf(p.z + p.vz, 2.0)
			continue
		p.x += p.vx
		p.z += p.vz
		p.vz -= 0.62
		p.a += p.va
		var low: float = {"wheel": 32.0, "lantern": 15.0, "panel": 24.0, "drum": 20.0, "wing": 16.0, "crown": 18.0, "beak": 14.0, "pan": 14.0}.get(p.kind, 12.0)
		if p.kind == "wheel":
			p.va = p.vx / 32.0
		if p.z < low:
			p.z = low
			if p.vz < -2.2:
				_fx("dust", p.x, p.y + 2.0, minf(-p.vz * 4.0, 34.0))
				if p.vz < -4.0:
					play("clack")
			p.vz *= -0.42
			if absf(p.vz) < 1.0:
				p.vz = 0.0
			p.vx *= 0.985 if p.kind == "wheel" else 0.66
			p.va *= 0.6
	s.loose = s.loose.filter(func(p): return p.t < (190 if p.kind in ["plume", "quill"] else 130) or p.kind == "crown")

# ---------------------------------------------------------------- the bird

func _bird() -> void:
	var b: Dictionary = s.bird
	b.squash_v = (b.squash_v - b.squash * 0.16) * 0.84
	b.squash = clampf(b.squash + b.squash_v, -0.16, 0.22)
	b.hit = maxi(b.hit - 1, 0)
	b.angry = maxi(b.angry - 1, 0)
	b.flap = maxf(b.flap - 0.012, 0.0)
	if s.act < 3 and absf(s.tilt) > 0.08:
		b.flap = maxf(b.flap, 0.55)
	b.face = move_toward(b.face, float(b.to), 0.16)
	var sing := 1.0 if s.beat_n >= 0 and s.beat_t < 9 and s.act < 5 else 0.0
	b.jaw = lerpf(b.jaw, 1.0 if b.angry > 8 else sing * 0.75, 0.35)
	if s.beat_t == 0 and s.beat_n >= 0:
		b.squash_v += 0.012
	if s.pan_z >= 0.0 and s.act < 3:
		_crash()
		return
	if s.act < 3:
		b.va = (b.va - (b.a - 0.0) * 0.06 - s.tilt_v * 0.35) * 0.93
		b.a = clampf(b.a + b.va, -0.3, 0.3)
		if s.beat_n % 4 == 0 and s.beat_t == 0 and s.beat_n > 0:
			b.to = -b.to
		return
	b.wide = minf(b.wide + 0.035, 1.0)
	if s.act == 3:
		_dance(b)
	elif s.act == 4:
		b.va = (b.va - b.a * 0.1) * 0.86
		b.a += b.va
	elif s.act == 6:
		b.va = (b.va - b.a * 0.05) * 0.95
		b.a = b.a + b.va
		if s.since % 26 == 1:
			b.squash_v += 0.03
			b.angry = 18

## Nothing holds the tambourine: it goes through the deck with the bird on it, and all that was left flies.
func _crash() -> void:
	var b: Dictionary = s.bird
	b.flap = 1.0
	s.pan_v -= 0.42
	s.pan_z += s.pan_v
	s.tilt *= 0.96
	if s.pan_z > 26.0:
		return
	_go(3)
	b.z = s.pan_z + PAN
	b.v = 7.0
	b.a = s.tilt
	b.squash = 0.0
	b.squash_v = 0.07
	b.angry = 40
	s.hold = 7
	s.shake = 20.0
	s.wreck = 0
	play("crash")
	play("boom")
	play("jingle")
	play("kraa")
	for i in 3:
		_fx("dust", s.x + (i - 1) * 130.0, FY + 6.0, 95.0)
	_confetti(s.x - 90.0, FY + 6.0, 70.0, 34, 9.0, -1)
	_confetti(s.x + 90.0, FY + 6.0, 70.0, 34, 9.0, 1)
	s.loose.append({"kind": "pan", "slot": 0, "x": s.x + 30.0, "y": FY - 8.0, "z": 40.0, "vx": 6.4, "vz": 9.5, "a": 0.0, "va": 0.17, "t": 0})
	var t := 3
	for k in s.parts:
		s.chain.append({"t": t, "kind": k.kind, "slot": k.slot, "by": s.best, "dir": -1 if k.x < 0.0 else 1})
		t += 6
	for i in 2:
		s.ends[i].on = false
	for h in s.heroes:   # the wind of the fall
		if absf(h.x - s.x) < 150.0 and h.z == 0.0:
			Hero.hurt(h, 0, s.x)

## Life of its parts by the time that is left, so that the last blow comes at the end of the samba for quick and for slow hands.
func _new_bird() -> void:
	var left := clampf((1330.0 - s.t) / 60.0, 3.0, 14.0)
	var all := left * (1.0 if s.players == 1 else 1.75)
	for one in [["tail", 0, 0.14], ["tail", 1, 0.14], ["wing", 0, 0.2], ["wing", 1, 0.2], ["crown", 0, 0.14], ["beak", 0, 0.18]]:
		_part(one[0], one[1], 0.0)
		var k: Dictionary = s.parts[-1]
		k.hp = clampi(roundi(all * one[2]), 1, 5)
		k.max = k.hp

func _dance(b: Dictionary) -> void:
	if b.z > 0.0 or b.v > 0.0:
		b.v -= 0.7
		b.z += b.v
		if b.z <= 0.0:
			b.z = 0.0
			if b.v < -3.0:
				b.squash_v += 0.05
				s.shake = maxf(s.shake, 8.0)
				_fx("dust", s.x, MY + 2.0, 70.0)
				play("land")
			b.v = 0.0 if b.v > -3.0 else -b.v * 0.35
	if s.since == 34:
		_new_bird()
		play("cuica")
	var u: float = s.beat_n + float(s.beat_t) / beat_len()
	var to := 0.085 * sin(PI * u) if s.since > 30 else 0.0
	if b.slap != 0:
		to = -0.13 * b.slap if b.slap_t < beat_len() else 0.12 * b.slap
	b.va = (b.va + (to - b.a) * 0.045) * 0.9
	b.a = clampf(b.a + b.va, -0.3, 0.3)
	if b.angry == 0 and s.beat_t == 0 and s.beat_n % 2 == 0:   # looks at the nearest one
		var near := 9999.0
		for h in s.heroes:
			if absf(h.x - s.x) < near:
				near = absf(h.x - s.x)
				b.to = -1 if h.x < s.x else 1
	# a slap: one whole beat with the wing up, then down on the beat
	if b.slap == 0:
		if s.beat_t == 0 and s.since > 60:
			b.rest += 1
			if b.rest >= 4:
				for h in s.heroes:
					var side := -1 if h.x < s.x else 1
					if _has("wing", 0 if side < 0 else 1) and absf(h.x - s.x) < 230.0 and (b.slap == 0 or rand_int(0, 1) == 0):
						b.slap = side
				if b.slap != 0:
					b.slap_t = 0
					b.rest = 0
					b.to = b.slap
					play("cuica")
	else:
		b.slap_t += 1
		if b.slap_t == beat_len():
			play("swish")
			b.squash_v += 0.03
		if b.slap_t >= beat_len() and b.slap_t < beat_len() + 5:
			for h in s.heroes:
				var ahead: float = (h.x - s.x) * b.slap
				if ahead > 20.0 and ahead < 168.0 and h.z < 70.0:
					if Hero.hurt(h, 0, s.x) != "":
						h.vx *= 1.7
						play("slap")
						s.shake = 6.0
						s.hold = 3
						_fx("burst", h.x, h.y - 120.0, 34.0)
		if b.slap_t > beat_len() + 16:
			b.slap = 0

## The body is round and heavy: heroes walk around it.
func _make_room(h: Dictionary) -> void:
	var dx: float = h.x - s.x
	if absf(dx) < 84.0 and s.bird.z < 120.0:
		h.x += (1.0 if dx >= 0.0 else -1.0) * minf(84.0 - absf(dx), 4.5)

func _start_roll() -> void:
	_go(4)
	s.beat_t = 0
	s.bird.angry = ROLL
	s.bird.squash_v = 0.08
	s.shake = 8.0
	play("kraa")
	for h in s.heroes:    # it blows them away and stands alone
		if absf(h.x - s.x) < 210.0:
			h.blink = 0
			Hero.hurt(h, 0, s.x)
			h.vx *= 1.5
	_fx("ring", s.x, MY, 190.0)

func _burst(slot: int, _on: bool) -> void:
	_go(5)
	s.best = 0 if s.players == 1 or s.score[0] >= s.score[1] else 1
	s.over = maxi(s.t + 178, 1206)
	s.hold = 16
	s.shake = 16.0
	s.bird.hit = 40
	play("crack")
	s.heroes[slot].dir = 1 if s.heroes[slot].x < s.x else -1

func _after_burst() -> void:
	if s.since == 1:
		s.bird.gone = true
		s.shake = 26.0
		s.hold = 3
		for sound in ["boom", "crash", "final"]:
			play(sound)
		_confetti(s.x, MY + 4.0, 110.0, 90, 13.0, 0)
		_confetti(s.x - 30.0, MY + 4.0, 130.0, 60, 9.0, -1)
		_confetti(s.x + 30.0, MY + 4.0, 130.0, 60, 9.0, 1)
		_fx("ring", s.x, MY, 330.0)
		_fx("dust", s.x, MY + 2.0, 120.0)
		for i in 9:
			s.loose.append({"kind": "shell", "slot": i, "x": s.x + (i - 4) * 12.0, "y": MY + 2.0, "z": rand_float(40, 170), "vx": (i - 4) * 1.5 + rand_float(-1, 1), "vz": rand_float(5, 11), "a": rand_float(0, 6),
				"va": rand_float(-0.25, 0.25), "t": 0})
	if s.since == 14:
		for h in s.heroes:
			Hero.cheer(h)
		play("cheer")
	if s.since in [20, 38, 60, 86]:
		play("squawk")
	if s.since == 24:
		play("melody")
	if s.since == 62:
		_confetti(180.0, MY + 20.0, 40.0, 40, 14.0, 1)
		_confetti(800.0, MY + 20.0, 40.0, 40, 14.0, -1)
		play("pop")
	if s.since == 92:
		play("bell")
		_fx("star", s.heroes[s.best].x, s.heroes[s.best].y - 190.0, 40.0)

# ---------------------------------------------------------------- the bot: walks to a part, waits for the beat, is sometimes early or late

const ORDER := [
	["wheel0", "lantern0", "panel0", "fan0", "panel1", "drum0", "drum1", "wheel1", "fan1", "lantern1", "panel2", "drum2"],
	["fan1", "wheel1", "panel2", "lantern1", "drum2", "panel1", "drum1", "fan0", "lantern0", "wheel0", "panel0", "drum0"]]
const LAST := [["tail0", "crown0", "wing0", "beak0", "tail1", "wing1"], ["wing1", "tail1", "beak0", "crown0", "wing0", "tail0"]]

func bot(p: int) -> int:
	var h: Dictionary = s.heroes[p]
	if s.act in [0, 5, 6] or not h.st in ["idle", "walk", "jump", "guard"]:
		return 0
	if h.st == "jump":
		return Kit.KICK if h.t >= 13 and h.air < 0 else 0
	var best := {}
	var rank := 99.0
	var list: Array = (LAST if s.act >= 3 else ORDER)[p]
	for k in s.parts:
		var name: String = k.kind + str(k.slot)
		var r: float = list.find(name)
		if s.players > 1 and _other_wants(p, k):
			r += 6.0
		r += absf(s.x + k.x - h.x) * 0.004 if s.act < 3 else 0.0
		if r < rank:
			rank = r
			best = k
	var side := -1.0 if h.x < s.x else 1.0
	if best.is_empty():   # waits for the bird to stand still
		if absf(h.x - s.x) < 200.0 and s.act >= 3:
			return Kit.LEFT if side < 0.0 else Kit.RIGHT
		return 0
	if s.bird.slap == int(side) and s.act == 3 and absf(h.x - s.x) < 185.0 and s.bird.slap_t > 12 and Kit.noise(s.beat_n + p * 31) < 0.6:
		return Kit.GUARD
	var box := box_of(best)
	var mid := box.get_center()
	if s.act < 3:
		side = -1.0 if h.x < mid.x else 1.0
		if mid.x < 330.0:
			side = -1.0
		elif mid.x > 760.0:
			side = 1.0
	var kick := mid.y < 84.0
	var high := box.position.y > 158.0
	var stand := mid.x + side * (118.0 if kick else 96.0)
	if s.act >= 3:
		stand = s.x + side * (150.0 if kick else 128.0)
		if best.kind in ["tail", "wing"]:
			side = -1.0 if best.slot == 0 else 1.0
			stand = s.x + side * (190.0 if kick else 165.0)
	stand = clampf(stand, 40.0, 920.0)
	var dx := stand - h.x
	var dy: float = (452.0 if p == 0 else 464.0) - h.y
	var out := 0
	if absf(dx) > 9.0:
		out |= Kit.RIGHT if dx > 0.0 else Kit.LEFT
	if absf(dy) > 6.0:
		out |= Kit.DOWN if dy > 0.0 else Kit.UP
	if out != 0:
		return out
	if h.dir != -int(side):
		return Kit.RIGHT if side < 0.0 else Kit.LEFT
	if s.act == 4 and s.since < ROLL + 8:
		return 0
	var lead := 18 if high else 10 if kick else 5
	var slip := int(Kit.noise(s.beat_n * 13 + p * 57 + s.lost.size()) * 15.0) - 7      # human hands
	if beat_len() - s.beat_t == lead + slip or (s.beat_t - (beat_len() - lead)) % beat_len() == -slip:
		return Kit.JUMP if high else Kit.KICK if kick else Kit.PUNCH
	return 0

func _other_wants(p: int, k: Dictionary) -> bool:
	var o: Dictionary = s.heroes[1 - p]
	var x := box_of(k).get_center().x
	return absf(o.x - x) < absf(s.heroes[p].x - x) and absf(o.x - x) < 150.0

# ---------------------------------------------------------------- drawing

func draw(c: CanvasItem) -> void:
	art.jolt = Vector2(sin(s.t * 2.3), cos(s.t * 3.1)) * s.shake * 0.45
	art.scene(c, self)

## For the drawing file, which cannot reach the kit.
func paint_hero(c: CanvasItem, h: Dictionary) -> void:
	Hero.draw(c, h, s.t)

func shadow(c: CanvasItem, at: Vector2, wide: float, z := 0.0) -> void:
	Kit.shadow(c, at, wide, z)

func burst(c: CanvasItem, at: Vector2, age: float, size: float, col: Color, n: int) -> void:
	Kit.burst(c, at, age, size, col, n)

func text(c: CanvasItem, words: String, at: Vector2, size: int, col: Color) -> void:
	Kit.text(c, words, at, size, col)

# ---------------------------------------------------------------- sound

func make_sounds() -> Dictionary:
	var kraa := Synth.mix([Synth.tone(620, 430, 0.26, 0.24, "saw", 0.02), Synth.tone(655, 470, 0.26, 0.2, "square", 0.02), Synth.hiss(0.22, 0.2, 0.2)])
	var trill := PackedFloat32Array()
	for i in 9:
		trill = Synth.after(trill, Synth.tone(2350 if i % 2 == 0 else 2050, 2300, 0.055, 0.16, "sine"), i * 0.036)
	var melody := PackedFloat32Array()
	for one in [[0.0, 784], [0.14, 988], [0.28, 1175], [0.49, 1047], [0.63, 988], [0.84, 1175], [1.05, 1568]]:
		melody = Synth.after(melody, Synth.mix([Synth.tone(one[1], one[1], 0.32, 0.17, "square"), Synth.tone(one[1] * 0.5, one[1] * 0.5, 0.3, 0.16, "triangle")]), one[0])
	var joy := PackedFloat32Array()
	for i in 8:
		joy = Synth.after(joy, Synth.tone(420 + 90 * (i % 5), 640 + 110 * (i % 4), 0.5, 0.05, "saw", 0.1), i * 0.05)
	return {
		"surdo": Synth.mix([Synth.tone(82, 47, 0.42, 0.75), Synth.tone(170, 70, 0.08, 0.3, "triangle")]),
		"surdo_high": Synth.mix([Synth.tone(118, 76, 0.26, 0.45), Synth.tone(210, 110, 0.06, 0.2, "triangle")]),
		"surdo_ghost": Synth.tone(104, 80, 0.16, 0.3),
		"caixa": Synth.mix([Synth.hiss(0.075, 0.2, 0.1), Synth.tone(260, 190, 0.04, 0.12, "triangle")]),
		"shaker": Synth.hiss(0.04, 0.08, 0.0),
		"tamborim": Synth.mix([Synth.tone(760, 640, 0.045, 0.2, "triangle"), Synth.hiss(0.015, 0.14, 0.0)]),
		"agogo": Synth.mix([Synth.tone(790, 786, 0.13, 0.1, "square"), Synth.tone(1980, 1970, 0.08, 0.06)]),
		"agogo_high": Synth.mix([Synth.tone(1060, 1054, 0.13, 0.1, "square"), Synth.tone(2650, 2640, 0.08, 0.06)]),
		"cuica": Synth.after(Synth.tone(430, 760, 0.13, 0.14, "saw", 0.02), Synth.tone(740, 480, 0.16, 0.14, "saw", 0.02), 0.13),
		"roll": Synth.after(Synth.hiss(0.06, 0.24, 0.15), Synth.hiss(0.06, 0.18, 0.15), 0.065),
		"whistle": trill,
		"motor": Synth.mix([Synth.tone(74, 58, 0.12, 0.3, "saw"), Synth.hiss(0.08, 0.14, 0.8)]),
		"horn": Synth.after(Synth.tone(392, 380, 0.17, 0.2, "saw", 0.01), Synth.tone(311, 262, 0.42, 0.22, "saw", 0.01), 0.2),
		"bonk": Synth.mix([Synth.tone(150, 42, 0.3, 0.7), Synth.hiss(0.14, 0.4, 0.5), Synth.tone(520, 380, 0.09, 0.2, "square")]),
		"clang": Synth.mix([Synth.tone(330, 300, 0.2, 0.3, "square"), Synth.tone(871, 860, 0.26, 0.2), Synth.hiss(0.04, 0.35, 0.2)]),
		"glass": Synth.mix([Synth.tone(1900, 1850, 0.12, 0.2), Synth.tone(2790, 2750, 0.09, 0.14), Synth.hiss(0.05, 0.3, 0.05)]),
		"wood": Synth.mix([Synth.tone(240, 100, 0.12, 0.55, "triangle"), Synth.hiss(0.05, 0.35, 0.3)]),
		"conga": Synth.mix([Synth.tone(300, 170, 0.22, 0.6), Synth.hiss(0.02, 0.35, 0.1)]),
		"paper": Synth.mix([Synth.hiss(0.09, 0.45, 0.55), Synth.tone(180, 80, 0.12, 0.5, "triangle")]),
		"bell": Synth.after(Synth.tone(1319, 1319, 0.1, 0.17, "square"), Synth.tone(1976, 1976, 0.22, 0.17, "square"), 0.05),
		"pop": Synth.mix([Synth.tone(300, 900, 0.07, 0.3), Synth.hiss(0.16, 0.22, 0.05)]),
		"crash": Synth.mix([Synth.hiss(0.3, 0.45, 0.5), Synth.tone(130, 48, 0.2, 0.5), Synth.after(Synth.hiss(0.06, 0.25, 0.1), Synth.hiss(0.09, 0.22, 0.2), 0.1)]),
		"creak": Synth.mix([Synth.tone(150, 320, 0.24, 0.09, "saw", 0.05), Synth.tone(158, 300, 0.24, 0.08, "square", 0.05)]),
		"land": Synth.mix([Synth.tone(96, 40, 0.24, 0.6), Synth.hiss(0.14, 0.35, 0.75)]),
		"clack": Synth.mix([Synth.tone(420, 210, 0.05, 0.25, "triangle"), Synth.hiss(0.03, 0.15, 0.2)]),
		"boom": Synth.mix([Synth.tone(105, 30, 0.7, 0.85), Synth.hiss(0.5, 0.4, 0.8)]),
		"jingle": Synth.mix([Synth.hiss(0.5, 0.16, 0.0), Synth.tone(5200, 5100, 0.4, 0.08), Synth.tone(4100, 4050, 0.3, 0.08)]),
		"kraa": kraa,
		"quack": Synth.after(Synth.tone(300, 210, 0.13, 0.28, "saw", 0.01), Synth.tone(260, 170, 0.2, 0.28, "saw", 0.01), 0.15),
		"swish": Synth.hiss(0.16, 0.3, 0.35),
		"slap": Synth.mix([Synth.hiss(0.09, 0.5, 0.2), Synth.tone(200, 90, 0.12, 0.5)]),
		"crack": Synth.after(Synth.hiss(0.05, 0.5, 0.05), Synth.after(Synth.hiss(0.05, 0.45, 0.1), Synth.hiss(0.08, 0.5, 0.05), 0.08), 0.07),
		"final": Synth.after(Synth.after(Synth.tone(82, 47, 0.3, 0.7), Synth.tone(82, 47, 0.3, 0.7), 0.16), Synth.mix([Synth.tone(90, 40, 0.6, 0.8), Synth.hiss(0.3, 0.3, 0.1)]), 0.32),
		"squawk": Synth.after(Synth.tone(1150, 820, 0.11, 0.13, "saw", 0.01), Synth.tone(1240, 760, 0.15, 0.13, "saw", 0.01), 0.13),
		"melody": melody,
		"cheer": Synth.mix([joy, Synth.hiss(0.8, 0.1, 0.4)]),
	}
