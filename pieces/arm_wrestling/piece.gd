extends "res://kit/piece.gd"
## ARM WRESTLING (rules first, drawing later)

const ENTER := 108      # they plant the elbows and clasp hands
const BACK := 156       # from a slam to the next clasp
const ENDING := 180     # the last slam and the party
const EDGE := 0.68      # from here on the hand hangs over the wood
## tire: both arms begin to give; stop: one of them gives way; lid: before this the hand cannot touch the wood
const LAWS := [
	{"tire": 390, "stop": 480, "lid": 330, "pace": 1.0, "air": 0.0125},
	{"tire": 390, "stop": 480, "lid": 330, "pace": 1.15, "air": 0.0150},
	{"tire": 200, "stop": 300, "lid": 120, "pace": 1.3, "air": 0.0180}]
const SPEED := 0.0098

func info() -> Dictionary:
	return {"kind": "bonus", "title": "Arm wrestling", "city": "santos", "seconds": 30}

func start() -> void:
	s.mode = "enter"
	s.mt = 0
	s.round = 0
	s.wins = [0, 0]
	s.rival = 0
	s.arm = 0.0
	s.varm = 0.0
	s.clock = 0
	s.tired = 0.0
	s.loser = -1
	s.hold = 0
	s.shake = 0.0
	s.fx = []
	s.salt = rand_int(0, 9999)
	s.dice = [0.5, 0.5, 0.5]
	s.dice_n = -1
	s.f = [_man(), _man()]

func _man() -> Dictionary:
	return {"do": "hold", "t": 0, "n": 0, "str": 1.0, "grip": 1.0, "low": false, "back": false, "miss": 0.0, "hit": -1, "wait": 0}

func tick(inputs: Array) -> void:
	for e in s.fx:
		e.t += 1
	s.fx = s.fx.filter(func(e): return e.t < 60)
	s.shake = maxf(s.shake * 0.88 - 0.05, 0.0)
	if s.mode == "fight":
		s.clock += 1
	if s.hold > 0:
		s.hold -= 1
		return
	s.mt += 1
	match s.mode:
		"enter":
			if s.mt >= ENTER:
				_go_fight()
		"fight":
			_fight(inputs)
		"slam":
			if s.mt == 96:
				for p in 2:
					s.f[p] = _man()
			s.arm *= 0.97
			if s.mt >= BACK:
				s.round += 1
				_go_fight()

func _go_fight() -> void:
	s.mode = "fight"
	s.mt = 0
	s.clock = 0
	s.tired = 0.0
	s.arm = 0.0
	s.varm = 0.0
	for p in 2:
		var keep: float = s.f[p].str
		s.f[p] = _man()
	play("clap")

func _wish(p: int, mask: int) -> String:
	var to := Kit.RIGHT if p == 0 else Kit.LEFT
	var off := Kit.LEFT if p == 0 else Kit.RIGHT
	if mask & (Kit.PUNCH | Kit.KICK | to):
		return "push"
	if mask & (Kit.GUARD | Kit.JUMP | Kit.DOWN | off):
		return "hold"
	return "rest"

func _go(f: Dictionary, what: String) -> void:
	if f.do == what:
		return
	f.do = what
	f.t = 0
	f.n += 1
	f.wait = 0
	if what == "push":
		f.str = maxf(f.str - 0.09, 0.0)
		f.grip = 0.0

func _fight(inputs: Array) -> void:
	var law: Dictionary = LAWS[s.round]
	s.tired = Kit.span(s.clock, law.tire, law.stop)
	var masks := []
	for p in 2:
		masks.append(int(inputs[p]) if p < inputs.size() else _rival(p))
	for p in 2:
		_man_step(p, _wish(p, masks[p]), law)
	var go := [0.0, 0.0]
	var stop := [0.0, 0.0]
	for p in 2:
		var f: Dictionary = s.f[p]
		match f.do:
			"push":
				var bad: bool = s.arm * _side(p) < -0.35
				go[p] = f.grip * (0.7 + 0.3 * f.str) * (1.25 if bad else 1.0)
				stop[p] = 0.2
			"hold":
				stop[p] = 0.94 * f.grip * (1.0 - 0.45 * s.tired)
			"rest":
				stop[p] = 0.12 * (1.0 - f.grip) + 0.6 * f.grip
	var force: float = go[0] * (1.0 - stop[1]) - go[1] * (1.0 - stop[0])
	var arm: float = s.arm
	var gain: float = SPEED * law.pace * (1.0 + 0.7 * s.tired)
	if force * arm > 0.0 and absf(arm) > EDGE:   # over the edge the last hand of space is the hardest
		gain *= lerpf(0.42, 1.0, s.tired)
	elif force * arm < 0.0:
		gain *= 1.15
	var speed: float = force * gain
	if go[0] == 0.0 and go[1] == 0.0 and absf(arm) > 0.02:   # holding wins a little ground back
		var under := 0 if arm < 0.0 else 1
		if s.f[under].do == "hold":
			speed = -signf(arm) * 0.0013 * s.f[under].grip
	for p in 2:   # the mistakes: caught breathing, or pushing against a wall
		var f: Dictionary = s.f[p]
		var other: Dictionary = s.f[1 - p]
		if go[1 - p] > 0.3 and f.do in ["rest", "spent"]:
			f.miss += 0.02
			if other.hit != other.n and other.grip > 0.45:
				other.hit = other.n
				s.hold = 3
				s.shake = 3.0
				play("catch")
				s.fx.append({"k": "catch", "t": 0, "p": 1 - p})
		elif go[p] > 0.3 and other.do == "hold":
			f.miss += 0.006
			if f.hit != f.n and f.grip > 0.6:
				f.hit = f.n
				play("creak")
				s.fx.append({"k": "block", "t": 0, "p": p})
	if s.clock >= law.stop:   # nobody has anything left: the one with more mistakes gives way
		var gives := _worse()
		speed = lerpf(speed, -_side(gives) * 0.045, 0.7)
	s.varm = lerpf(s.varm, speed, 0.3)
	arm += s.varm
	var lid := lerpf(0.93, 1.0, Kit.span(s.clock, law.lid, law.lid + 54))
	if absf(arm) >= lid and lid < 1.0:
		arm = signf(arm) * lid
		s.varm = 0.0
	s.arm = arm
	for p in 2:
		var f: Dictionary = s.f[p]
		if arm * _side(p) < -EDGE:
			if not f.low:
				f.low = true
				play("ooh")
		elif f.low and not f.back and arm * _side(p) > 0.05:
			f.back = true
			play("roar")
	if absf(arm) >= 1.0:
		_slam(1 if arm > 0.0 else 0)

func _side(p: int) -> float:
	return 1.0 if p == 0 else -1.0

func _worse() -> int:
	var a: float = s.f[0].miss - s.arm * 0.6
	var b: float = s.f[1].miss + s.arm * 0.6
	if absf(a - b) < 0.001:
		return s.salt % 2
	return 0 if a > b else 1

func _man_step(p: int, wish: String, law: Dictionary) -> void:
	var f: Dictionary = s.f[p]
	var other: Dictionary = s.f[1 - p]
	f.t += 1
	match f.do:
		"push":
			f.grip = Kit.span(f.t, 5, 15)
			f.str -= 0.0085
			if f.str > 0.0 and f.t >= 20 and wish != "push":
				_go(f, wish)
		"hold":
			f.grip = minf(f.grip + 0.12, 1.0)
			f.str -= 0.0017
			if other.do == "push":
				f.str -= 0.0024 * other.grip
			if f.str > 0.0 and wish != "hold" and f.t >= 6:
				_go(f, wish)
		"rest":
			f.grip = maxf(f.grip - 0.18, 0.0)
			if f.t > 12:
				f.str += law.air
			if wish != "rest" and f.t >= 10:
				_go(f, wish)
		"spent":
			f.grip = maxf(f.grip - 0.18, 0.0)
			f.str += 0.006
			if f.t >= 70:
				_go(f, "rest")
	f.str = clampf(f.str, 0.0, 1.0 - 0.72 * s.tired)
	if f.str <= 0.0 and f.do != "spent" and f.do != "rest":
		_go(f, "spent")
		f.miss += 0.4
		play("gasp")

func _slam(loser: int) -> void:
	var winner := 1 - loser
	s.loser = loser
	s.wins[winner] += 1
	var points: int = 1500 if s.f[winner].back else 1000
	if winner < s.players:
		s.score[winner] += points
	else:
		s.rival += points
	s.arm = _side(winner)
	s.mode = "end" if s.wins[winner] == 2 else "slam"
	s.mt = 0
	s.hold = 5
	s.shake = 12.0
	play("slam")

func finished() -> bool:
	return s.mode == "end" and s.mt >= ENDING

# ---------------------------------------------------------------- the ones who play by themselves

## What a person would do: a, b, c are dice from 0 to 1 that change each time one of the two does something new.
func _mind(p: int, a: float, b: float, c: float) -> int:
	var me: Dictionary = s.f[p]
	var foe: Dictionary = s.f[1 - p]
	var eye := 10.0 + 16.0 * a   # ticks until he sees it
	var seen: bool = foe.t > eye
	var push := Kit.PUNCH
	var hold := Kit.GUARD
	if me.do == "spent":
		return 0
	if foe.do == "push" and seen:
		if me.do == "push" and me.str > foe.str:
			return push
		return hold if b < 0.86 else push
	if foe.do in ["rest", "spent"] and seen and me.str > 0.16 + 0.2 * b:
		return push
	if me.do == "push":
		return push if me.str > 0.2 and (foe.do != "hold" or foe.t < eye + 6.0) else 0
	if me.do == "rest":
		return 0 if me.str < 0.62 + 0.3 * b else hold
	if me.str < 0.3 + 0.3 * c:
		return 0
	if me.t > 26 + 50 * b:   # he cannot wait any longer
		return push if c > 0.55 else 0
	return hold

func bot(p: int) -> int:
	var key: int = s.salt + s.round * 911 + (s.f[0].n + s.f[1].n) * 37 + p * 5003
	return _mind(p, Kit.noise(key), Kit.noise(key + 1), Kit.noise(key + 2))

func _rival(p: int) -> int:
	var n: int = s.round * 1000 + s.f[0].n + s.f[1].n
	if n != s.dice_n:
		s.dice_n = n
		for i in 3:
			s.dice[i] = rand_float(0.0, 1.0)
	return _mind(p, minf(s.dice[0] * 1.15, 1.0), s.dice[1], s.dice[2])

# ---------------------------------------------------------------- drawing

func draw(c: CanvasItem) -> void:
	var at := Vector2(480, 390) + Vector2(sin(s.arm * 1.4), -cos(s.arm * 1.4)) * 105.0
	for p in 2:
		var f: Dictionary = s.f[p]
		Kit.limb(c, Vector2(480 - 40 * _side(p), 394), at, 20, 16, Color("a8a6d8").lerp(Color("f2452b"), f.str))
		Kit.disc(c, Vector2(480 - 180 * _side(p), 210), 60, {"push": Color.RED, "hold": Color.BLUE, "rest": Color.WHITE, "spent": Color.GRAY}[f.do])

func make_sounds() -> Dictionary:
	return {"clap": Synth.tone(300, 100, 0.1), "catch": Synth.tone(300, 100, 0.1), "creak": Synth.tone(300, 100, 0.1), "ooh": Synth.tone(300, 100, 0.1),
		"roar": Synth.tone(300, 100, 0.1), "gasp": Synth.tone(300, 100, 0.1), "slam": Synth.tone(300, 100, 0.1)}
