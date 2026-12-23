extends "res://kit/piece.gd"
## WORKED EXAMPLE: smash the crates. Three stacks; when all are gone a new load drops from above.
## Storyboard: 0-1 s the stacks are there, nothing to read. Hit: 3 ticks of stillness, white flash, the crate leans away.
## Third hit: it bursts, the ones above drop, squash and settle. Every sixth crate is golden (+500). 24 s, then everybody cheers.
const CRATE := 70.0
const PLAY := 24 * 60
const ENDING := 120
const STACKS := [[230.0, 392.0], [480.0, 440.0], [730.0, 392.0]]
const WOOD := Color("c98442")
const GOLD := Color("ffcf3f")

func info() -> Dictionary:
	return {"kind": "bonus", "title": "Crates", "city": "santos", "seconds": 24}

func start() -> void:
	s.crates = []
	s.bits = []      # flying planks
	s.pops = []      # bursts and numbers: {x, y, t, points}
	s.hold = 0       # hit-stop
	s.shake = 0
	s.load = 0
	s.heroes[0].x = 90.0
	if s.players > 1:
		s.heroes[1].x = 870.0
	_new_load()
	for c in s.crates:   # the first load is already on the floor
		c.z = c.level * CRATE

func _new_load() -> void:
	s.load += 1
	for i in STACKS.size():
		for level in 3:
			s.crates.append({"stack": i, "level": level, "z": 420.0 + level * 110.0 + i * 60.0, "vz": 0.0, "hp": 3, "hit": 0,
				"push": 0.0, "squash": 0.0, "gold": rand_int(1, 6) == 1, "grain": rand_int(0, 999)})

func tick(inputs: Array) -> void:
	for list in [s.pops, s.bits]:
		for p in list:
			p.t += 1
	s.pops = s.pops.filter(func(p): return p.t < 45)
	s.shake = maxi(s.shake - 1, 0)
	if s.hold > 0:   # the whole stage stands still for a moment: that is what makes a hit heavy
		s.hold -= 1
		return
	for i in s.players:
		Hero.step(s.heroes[i], inputs[i] if s.t < PLAY else 0)
	if s.t == PLAY:
		play("bell")
		for h in s.heroes:
			Hero.cheer(h)
	_fall()
	_hits()
	for b in s.bits:
		b.x += b.vx
		b.z += b.vz
		b.vz -= 0.55
		b.a += b.va
		if b.z < 5.0 and b.vz < 0.0:
			b.z = 5.0
			b.vz *= -0.35
			b.vx *= 0.6
			b.va *= 0.5
	s.bits = s.bits.filter(func(b): return b.t < 70)
	if s.crates.is_empty() and s.t < PLAY - 90:
		_new_load()

func _fall() -> void:
	for c in s.crates:
		c.hit = maxi(c.hit - 1, 0)
		c.push *= 0.8
		c.squash *= 0.84
		var floor_z: float = c.level * CRATE
		if c.z > floor_z:
			c.vz -= 0.9
			c.z += c.vz
			if c.z <= floor_z:
				c.z = floor_z
				c.squash = minf(-c.vz * 0.025, 0.35)
				c.vz = 0.0
				play("land")

func _hits() -> void:
	for h in s.heroes:
		if h.get("spent", -1) == h.swing:   # one swing, one crate
			continue
		var broken: Dictionary = {}
		for c in s.crates:
			var at: Array = STACKS[c.stack]
			if Hero.touches(h, c, at[0], at[1], CRATE * 0.5, c.z, c.z + CRATE) == "":
				continue
			h.spent = h.swing
			var blow: Dictionary = Hero.blow(h)
			c.hp -= 1 if blow.kind == "punch" else 2
			c.hit = 6
			c.push = h.dir * 12.0
			s.hold = 3
			s.shake = 4
			play("knock")
			s.pops.append({"x": at[0] - h.dir * CRATE * 0.4, "y": at[1] - blow.z, "t": 0, "points": 0})
			if c.hp <= 0:
				broken = c
			break
		if not broken.is_empty():
			_break(broken, h)

func _break(c: Dictionary, h: Dictionary) -> void:
	var at: Array = STACKS[c.stack]
	var points: int = 500 if c.gold else 100
	s.score[h.slot] += points
	s.crates.erase(c)
	for other in s.crates:
		if other.stack == c.stack and other.level > c.level:
			other.level -= 1
	s.hold = 5
	s.shake = 9
	play("crash")
	if c.gold:
		play("coin")
	s.pops.append({"x": at[0], "y": at[1] - c.z - CRATE * 0.5, "t": 0, "points": points})
	for i in 9:
		s.bits.append({"x": at[0] + rand_float(-25, 25), "y": at[1] + rand_float(-6, 6), "z": c.z + rand_float(10, 60), "t": 0,
			"vx": h.dir * rand_float(1, 7) + rand_float(-2, 2), "vz": rand_float(3, 10), "a": rand_float(0, 6), "va": rand_float(-0.4, 0.4),
			"long": rand_float(16, 40), "gold": c.gold})

func finished() -> bool:
	return s.t >= PLAY + ENDING

func bot(p: int) -> int:
	var h: Dictionary = s.heroes[p]
	var best := {}
	for c in s.crates:   # the lowest crate of the nearest stack
		if c.level == 0 and (best.is_empty() or absf(STACKS[c.stack][0] - h.x) < absf(STACKS[best.stack][0] - h.x)):
			best = c
	if best.is_empty():
		return 0
	var side := -1.0 if h.x < STACKS[best.stack][0] else 1.0
	var dx: float = STACKS[best.stack][0] + side * 92.0 - h.x
	var dy: float = STACKS[best.stack][1] + 6.0 - h.y
	var out := 0
	if absf(dx) > 8.0:
		out |= Kit.RIGHT if dx > 0.0 else Kit.LEFT
	if absf(dy) > 8.0:
		out |= Kit.DOWN if dy > 0.0 else Kit.UP
	if out == 0:
		if h.dir != -int(side):
			return Kit.RIGHT if side < 0.0 else Kit.LEFT
		if s.t % 14 == 0:
			return Kit.KICK if best.hp == 2 else Kit.PUNCH
	return out

# ---------------------------------------------------------------- drawing

func draw(c: CanvasItem) -> void:
	var jolt: Vector2 = Vector2(sin(s.t * 2.3), cos(s.t * 3.1)) * s.shake * 0.5
	# far to near: whoever is lower on the screen is in front
	var order := []
	for k in s.crates:
		order.append([STACKS[k.stack][1] + k.level * 0.01, k])
	for h in s.heroes:
		order.append([h.y, h])
	order.sort_custom(func(a, b): return a[0] < b[0])
	for i in STACKS.size():
		var low := 999.0
		for k in s.crates:
			if k.stack == i:
				low = minf(low, k.z)
		if low < 999.0:
			Kit.shadow(c, Vector2(STACKS[i][0], STACKS[i][1]), 100, low)
	for one in order:
		if one[1].has("slot"):
			Hero.draw(c, one[1], s.t)
		else:
			_crate(c, one[1], jolt)
	for b in s.bits:
		_plank(c, b)
	for p in s.pops:
		Kit.burst(c, Vector2(p.x, p.y), p.t, 60.0 if p.points > 0 else 26.0, GOLD, int(p.x))
		if p.points > 0:
			var up := Kit.ease_out(Kit.span(p.t, 0, 14))
			Kit.text(c, str(p.points), Vector2(p.x, p.y - 20 - 34 * up), 22 if p.points < 500 else 34, Color(1, 1, 1, 1.0 - Kit.span(p.t, 34, 45)))
	if s.t >= PLAY:
		var u := Kit.overshoot(Kit.span(s.t, PLAY, PLAY + 16))
		c.draw_set_transform(Vector2(480, 210), 0.0, Vector2(u, u))
		Kit.text(c, "TIME!", Vector2(0, 0), 76, GOLD)
		c.draw_set_transform(Vector2.ZERO)

func _crate(c: CanvasItem, k: Dictionary, jolt: Vector2) -> void:
	var at: Array = STACKS[k.stack]
	var foot := Vector2(at[0] + k.push, at[1] - k.z)
	if k.hit > 0:
		foot += jolt
	c.draw_set_transform(foot, k.push * 0.008, Vector2(1.0 + k.squash, 1.0 - k.squash))
	var col: Color = GOLD if k.gold else WOOD.darkened(0.12 * Kit.noise(k.grain))
	var half := CRATE * 0.5
	Kit.box(c, Rect2(-half + 2, -CRATE + 2, CRATE - 4, CRATE - 4), col.darkened(0.3))
	for i in 4:
		c.draw_rect(Rect2(-half + 8, -CRATE + 9 + i * 13.5, CRATE - 16, 11), col.darkened(0.08 * Kit.noise(k.grain + i)))
		c.draw_line(Vector2(-half + 12 + 20 * Kit.noise(k.grain + i + 9), -CRATE + 15 + i * 13.5), Vector2(half - 14, -CRATE + 15 + i * 13.5), col.darkened(0.25), 1.5)
	c.draw_line(Vector2(-half + 10, -10), Vector2(half - 10, -CRATE + 10), Kit.INK, 13)
	c.draw_line(Vector2(-half + 10, -10), Vector2(half - 10, -CRATE + 10), col.lightened(0.12), 8)
	for r in [Rect2(-half + 2, -CRATE + 2, CRATE - 4, 9), Rect2(-half + 2, -11, CRATE - 4, 9), Rect2(-half + 2, -CRATE + 2, 9, CRATE - 4), Rect2(half - 11, -CRATE + 2, 9, CRATE - 4)]:
		c.draw_rect(r, col.lightened(0.2))
		c.draw_rect(r, Kit.INK, false, 1.5)
	if k.hp < 3:   # cracks say how much is left
		for i in (3 - k.hp) * 2:
			var a := Vector2(-20 + 40 * Kit.noise(k.grain + i * 3), -56 + 40 * Kit.noise(k.grain + i * 5))
			c.draw_polyline(PackedVector2Array([a, a + Vector2(9, 8), a + Vector2(4, 16), a + Vector2(14, 25)]), Kit.INK, 3)
	if k.hit > 3:
		c.draw_rect(Rect2(-half, -CRATE, CRATE, CRATE), Color(1, 1, 1, 0.75))
	c.draw_set_transform(Vector2.ZERO)

func _plank(c: CanvasItem, b: Dictionary) -> void:
	var fade := 1.0 - Kit.span(b.t, 52, 70)
	Kit.shadow(c, Vector2(b.x, b.y), b.long, b.z)
	c.draw_set_transform(Vector2(b.x, b.y - b.z), b.a, Vector2.ONE)
	c.draw_rect(Rect2(-b.long * 0.5 - 2, -6, b.long + 4, 12), Color(Kit.INK, fade))
	c.draw_rect(Rect2(-b.long * 0.5, -4, b.long, 8), Color(GOLD if b.gold else WOOD.lightened(0.1), fade))
	c.draw_set_transform(Vector2.ZERO)

func make_sounds() -> Dictionary:
	return {
		"knock": Synth.mix([Synth.tone(230, 90, 0.11, 0.6, "triangle"), Synth.hiss(0.05, 0.4, 0.2)]),
		"crash": Synth.mix([Synth.hiss(0.4, 0.6, 0.45), Synth.tone(120, 45, 0.25, 0.6), Synth.after(Synth.hiss(0.1, 0.3, 0.1), Synth.hiss(0.15, 0.3, 0.2), 0.12)]),
		"land": Synth.mix([Synth.tone(110, 50, 0.14, 0.5), Synth.hiss(0.08, 0.3, 0.7)]),
		"coin": Synth.after(Synth.tone(988, 988, 0.12, 0.3, "square"), Synth.tone(1319, 1319, 0.4, 0.3, "square"), 0.08),
		"bell": Synth.mix([Synth.tone(880, 878, 1.2, 0.35), Synth.tone(2217, 2210, 0.7, 0.2), Synth.tone(3520, 3500, 0.3, 0.1)]),
	}
