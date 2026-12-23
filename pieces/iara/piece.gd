extends "res://kit/boss.gd"
## WORKED EXAMPLE: the Straw Giant, a scarecrow. Read it for the shape of a fight, then make yours far better looking.
## Loop: rest -> wind up (the body says which attack) -> strike -> tired. Phase 2 adds the fork, phase 3 is faster.
## Weakness: after his spinning charge he is dizzy for 100 ticks, and every hit counts double.
const STRAW := Color("e8b84a")
const COAT := Color("7a3b5e")

func info() -> Dictionary:
	return {"kind": "boss", "title": "The Straw Giant", "city": "fortaleza", "seconds": 99, "intro": 130, "outro": 170}

func start() -> void:
	s.boss = {"x": 700.0, "y": 420.0, "half": 46.0, "tall": 215.0, "hp": 440 if s.players == 1 else 960, "z": 0.0}
	s.rest = 40
	s.turn = 0

func moves() -> Dictionary:
	return {
		"swipe": {"warn": 28, "live": 6, "wide": 190, "deep": 60, "damage": 12, "guard": true, "jump": false},
		"stomp": {"warn": 36, "live": 8, "wide": 330, "deep": 110, "damage": 15, "guard": false, "jump": true},
		"charge": {"warn": 42, "live": 62, "wide": 100, "deep": 46, "damage": 18, "guard": false, "jump": false},
		"fork": {"warn": 34, "live": 70, "wide": 60, "deep": 40, "damage": 12, "guard": true, "jump": true},
		"rain": {"warn": 50, "live": 12, "wide": 130, "deep": 60, "damage": 13, "guard": false, "jump": false},
	}

func poses() -> Array:
	return [["intro", "a heap of straw rises and becomes a giant, 130 ticks"], ["idle", "hangs from his pole and sways"], ["walk", "hops on the pole"],
		["swipe", "one arm far back, then across"], ["stomp", "jumps, lands flat"], ["charge", "leans back, then spins like a top"],
		["fork", "pulls the fork out of his back and throws"], ["rain", "both arms up, straw falls"], ["dizzy", "head turning, knees gone"],
		["phase", "tears the coat open, shouts"], ["defeat", "comes apart from the top down, the hat falls last"]]

func boss_tick() -> void:
	var b: Dictionary = s.boss
	var h := nearest_hero()
	match b.st:
		"idle", "walk":
			b.dir = 1 if h.x > b.x else -1
			var gap: float = absf(h.x - b.x)
			if gap > 120.0:
				b.x += b.dir * 1.6
			b.y = move_toward(b.y, h.y, 1.1)
			b.st = "walk" if gap > 120.0 or absf(h.y - b.y) > 2.0 else "idle"
			if b.t >= s.rest:
				_choose(h)
		"swipe", "stomp", "fork", "rain":
			if b.st == "stomp":
				b.z = 90.0 * Kit.swell(Kit.span(b.t, 14, 36))
				if b.t == 36:
					play("boom")
			if b.t == 28 and b.st in ["swipe", "fork"]:
				play("whoosh")
			if b.t >= table()[b.st].warn + 30:
				_rest()
		"charge":
			if b.t == 42:
				play("whoosh")
			if b.t > 42:
				b.x += b.dir * 9.0
				b.x = clampf(b.x, 70.0, Kit.W - 70.0)
			if b.t >= 104:
				go("dizzy")
				play("dizzy")
		"dizzy":
			if b.t >= 100:
				_rest()
		"phase":
			if b.t >= 60:
				_rest()

func _rest() -> void:
	go("idle")
	s.rest = [46, 34, 22][s.phase - 1]

func _choose(h: Dictionary) -> void:
	var b: Dictionary = s.boss
	s.turn += 1
	var list := ["swipe", "stomp", "charge"]
	if s.phase >= 2:
		list = ["swipe", "fork", "charge", "stomp", "fork"]
	if s.phase == 3:
		list = ["rain", "swipe", "charge", "fork", "stomp"]
	var pick: String = list[(s.turn + rand_int(0, 1)) % list.size()]
	if pick == "swipe" and absf(h.x - b.x) > 210.0:
		pick = "charge"
	go(pick)
	match pick:
		"swipe":
			strike("swipe", b.x + b.dir * 95.0, b.y)
		"stomp":
			strike("stomp", b.x, b.y)
		"charge":
			strike("charge", b.x + b.dir * 20.0, b.y, b.dir * 9.0)
		"fork":
			strike("fork", b.x + b.dir * 70.0, b.y, b.dir * 11.0)
		"rain":
			for one in s.heroes:
				if one.st != "down":
					strike("rain", one.x, one.y)
			strike("rain", rand_float(120, 840), rand_float(380, 460))

func boss_hurt(_kind: String, damage: int, _hero: Dictionary) -> int:
	if s.boss.st == "phase":
		return 0
	return damage * 2 if s.boss.st == "dizzy" else damage

func phase_changed(_phase: int) -> void:
	s.strikes.clear()
	go("phase")
	s.boss.z = 0.0
	play("roar")

func make_sounds() -> Dictionary:
	return {
		"boom": Synth.mix([Synth.tone(90, 32, 0.5, 0.8), Synth.hiss(0.3, 0.5, 0.8)]),
		"whoosh": Synth.hiss(0.3, 0.35, 0.75),
		"dizzy": Synth.after(Synth.tone(700, 500, 0.18, 0.3), Synth.tone(600, 380, 0.25, 0.3), 0.16),
		"roar": Synth.mix([Synth.tone(150, 70, 0.8, 0.4, "saw", 0.08), Synth.hiss(0.8, 0.4, 0.85)]),
	}

# ---------------------------------------------------------------- drawing: the body is a set of joints, each state moves them

func draw(c: CanvasItem) -> void:
	draw_warnings(c)
	var b: Dictionary = s.boss
	var order := []
	for h in s.heroes:
		order.append([h.y, h])
	order.append([b.y, b])
	order.sort_custom(func(p, q): return p[0] < q[0])
	for one in order:
		if one[1].has("slot"):
			Hero.draw(c, one[1], s.t)
		else:
			_giant(c, b)
	for k in s.strikes:
		var m: Dictionary = table()[k.name]
		if k.name == "fork" and k.t > m.warn:
			Kit.shadow(c, Vector2(k.x, k.y), 90, 110)
			_fork(c, Vector2(k.x, k.y - 112), 1.0 if k.vx > 0 else -1.0)
		elif k.name == "rain":
			var u := Kit.ease_in(Kit.span(k.t, 18, m.warn))
			for i in 9:
				var p := Vector2(k.x + (Kit.noise(i + k.id) - 0.5) * 110, k.y + (Kit.noise(i + 30) - 0.5) * 44)
				c.draw_line(p + Vector2(6, -430 * (1.0 - u) - 40), p + Vector2(0, -430 * (1.0 - u)), STRAW, 5)

func _fork(c: CanvasItem, at: Vector2, dir: float) -> void:
	Kit.limb(c, at - Vector2(dir * 60, 0), at + Vector2(dir * 24, 0), 4, 4, Color("8a5a34"), 2.5)
	for i in [-1, 0, 1]:
		Kit.limb(c, at + Vector2(dir * 24, i * 10), at + Vector2(dir * 56, i * 10), 3, 2, Color("cfd6dd"), 2.5)

func _giant(c: CanvasItem, b: Dictionary) -> void:
	var t: float = b.t
	var sway := sin(s.t * 0.06)
	var lean := sway * 5.0
	var hand_a := Vector2(74, -128 + sway * 5)      # front hand, x forward
	var hand_b := Vector2(-70, -124 - sway * 5)
	var head := Vector2(4 + sway * 3, -196)
	var turn := 1.0
	var sink := 0.0
	match b.st:
		"intro":
			sink = 1.0 - Kit.overshoot(Kit.span(t, 40, 100))
		"walk":
			sink = 0.05 * absf(sin(s.t * 0.16))
			lean += 6
		"swipe":
			var back := Kit.ease_io(Kit.span(t, 0, 20))
			var hit := Kit.ease_out(Kit.span(t, 25, 32))
			var home := Kit.ease_io(Kit.span(t, 40, 58))
			hand_a = hand_a.lerp(Vector2(-80, -196), back).lerp(Vector2(132, -92), hit).lerp(Vector2(74, -128), home)
			lean += lerpf(lerpf(-18.0 * back, 26.0, hit), 0.0, home)
		"stomp":
			sink = 0.22 * Kit.swell(Kit.span(t, 0, 16)) + 0.32 * Kit.swell(Kit.span(t, 35, 56))
			hand_a.y -= 66 * Kit.swell(Kit.span(t, 10, 38))
			hand_b.y -= 66 * Kit.swell(Kit.span(t, 10, 38))
		"charge":
			lean -= 24 * Kit.ease_io(Kit.span(t, 0, 30)) * (1.0 - Kit.span(t, 40, 46))
			if t > 40:
				turn = cos((t - 40) * 0.7)
				hand_a = Vector2(98, -132)
				hand_b = Vector2(-98, -132)
		"fork":
			var back := Kit.ease_io(Kit.span(t, 0, 24))
			var hit := Kit.ease_out(Kit.span(t, 30, 38))
			hand_a = hand_a.lerp(Vector2(-54, -206), back).lerp(Vector2(116, -118), hit)
			lean += lerpf(-14 * back, 20, hit)
		"rain":
			var up := Kit.ease_out(Kit.span(t, 0, 24)) * (1.0 - Kit.span(t, 58, 78))
			hand_a = hand_a.lerp(Vector2(62, -262 + sin(t * 0.7) * 5), up)
			hand_b = hand_b.lerp(Vector2(-58, -262 - sin(t * 0.7) * 5), up)
		"dizzy":
			head += Vector2(sin(t * 0.14) * 16, 12 + cos(t * 0.14) * 5)
			lean = sin(t * 0.1) * 14
			hand_a = Vector2(50, -70 + sin(t * 0.2) * 8)
			hand_b = Vector2(-46, -66 + cos(t * 0.2) * 8)
			sink = 0.12
		"phase":
			var up := Kit.overshoot(Kit.span(t, 6, 22)) * (1.0 - Kit.span(t, 48, 60))
			hand_a = hand_a.lerp(Vector2(108, -214), up)
			hand_b = hand_b.lerp(Vector2(-108, -214), up)
			head += Vector2(sin(t * 1.9) * 3, -10 * up)
		"defeat":
			sink = Kit.ease_in(Kit.span(t, 30, 80)) * 0.86
			head += Vector2(sin(t * 0.5) * 8 * (1.0 - Kit.span(t, 0, 60)), 8)
			hand_a = hand_a.lerp(Vector2(84, -24), Kit.ease_in(Kit.span(t, 10, 40)))
			hand_b = hand_b.lerp(Vector2(-92, -22), Kit.ease_in(Kit.span(t, 18, 48)))
	sink = clampf(sink, -0.1, 0.92)
	Kit.shadow(c, Vector2(b.x, b.y), 150, b.z)
	var flat: float = turn * b.dir
	if absf(flat) < 0.15:
		flat = 0.15 * b.dir
	c.draw_set_transform(Vector2(b.x, b.y - b.z), 0.0, Vector2(flat * (1.0 + sink * 0.35), 1.0 - sink))
	var white: bool = b.flash > 3
	var straw := Color.WHITE if white else STRAW
	var coat := Color.WHITE if white else COAT if s.phase < 3 else Color("b03a4a")
	var hip := Vector2(lean * 0.3, -76)
	var chest := Vector2(lean, -146)
	Kit.limb(c, Vector2(0, -4), hip, 8, 8, Color("8a5a34"))
	_arm(c, chest + Vector2(-22, 0), hand_b, coat.darkened(0.25), straw.darkened(0.2), 10)
	_tuft(c, hip + Vector2(0, 6), PI * 0.5, 34, straw, 11)
	Kit.shape(c, PackedVector2Array([chest + Vector2(-38, -12), chest + Vector2(38, -12), hip + Vector2(34, 8), hip + Vector2(-34, 8)]), coat, 4)
	c.draw_line(chest + Vector2(-4, -8), hip + Vector2(-2, 6), Kit.INK, 3)
	for i in 3:
		c.draw_circle(chest.lerp(hip, 0.2 + i * 0.3) + Vector2(8, 0), 4, straw)
	var nod := head + Vector2(lean * 1.1, 0)
	_tuft(c, nod + Vector2(0, 18), PI * 0.5, 22, straw, 9)
	Kit.disc(c, nod, 27, Color("d9c08a") if not white else straw, 4)
	c.draw_line(nod + Vector2(4, -6), nod + Vector2(14, -3), Kit.INK, 5)      # two stitched eyes, seen from the side
	c.draw_line(nod + Vector2(-14, -6), nod + Vector2(-5, -4), Kit.INK, 5)
	c.draw_polyline(PackedVector2Array([nod + Vector2(-12, 10), nod + Vector2(-4, 7), nod + Vector2(4, 12), nod + Vector2(14, 8)]), Kit.INK, 3)
	var hat := nod + Vector2(0, -18 - (Kit.swell(Kit.span(t, 60, 110)) * 50 if b.st == "defeat" else 0.0))
	Kit.shape(c, PackedVector2Array([hat + Vector2(-44, 4), hat + Vector2(44, 0), hat + Vector2(24, -8), hat + Vector2(8, -46), hat + Vector2(-20, -40), hat + Vector2(-25, -6)]), coat.darkened(0.35), 4)
	_arm(c, chest + Vector2(24, 0), hand_a, coat, straw, 40)
	if b.st == "fork" and t < 34:
		_fork(c, hand_a, 1.0)
	c.draw_set_transform(Vector2.ZERO)
	if b.st == "dizzy":
		for i in 4:
			var a: float = t * 0.12 + i * TAU / 4
			Kit.disc(c, Vector2(b.x + cos(a) * 44, b.y - 222 + sin(a) * 11), 5, Color("ffe36b"), 2)

func _arm(c: CanvasItem, from: Vector2, hand: Vector2, sleeve: Color, straw: Color, n: int) -> void:
	var elbow := Kit.joint(from, hand, 58, 58, -1)
	Kit.limb(c, from, elbow, 15, 13, sleeve, 4)
	Kit.limb(c, elbow, hand, 13, 15, sleeve, 4)
	_tuft(c, hand, (hand - elbow).angle(), 30, straw, n)

func _tuft(c: CanvasItem, at: Vector2, angle: float, long: float, col: Color, n: int) -> void:
	for pass_n in 2:
		for i in 7:
			var a := angle + (i - 3) * 0.24 + sin(s.t * 0.13 + i + n) * 0.05
			var tip := at + Vector2(cos(a), sin(a)) * long * (0.8 + 0.4 * Kit.noise(i + n))
			c.draw_line(at, tip, Kit.INK if pass_n == 0 else col.darkened(0.2 * Kit.noise(i * 7 + n)), 9 if pass_n == 0 else 5)
