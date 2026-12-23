extends RefCounted
## The key poses of the Saci: a function of (state, tick). Named parts only; the rest stays as in REST.
const Ink := preload("res://pieces/saci/ink.gd")

const REST := {"foot": Vector2(0, 0), "toe": 0.0, "hip": Vector2(-4, -80), "chest": Vector2(-1, -119), "head": Vector2(5, -159), "tilt": 0.0,
	"hand_a": Vector2(-44, -92), "hand_b": Vector2(42, -98), "bend_a": 1.0, "bend_b": -1.0, "wrist_a": 0.0, "wrist_b": 0.0,
	"rot": 0.0, "scale": Vector2.ONE, "turn": 1.0, "up": 0.0}
## The whole weight on one bent leg: the hip stays over the foot, the chest goes forward to balance.
const LOW := {"hip": Vector2(-14, -54), "chest": Vector2(-1, -88), "head": Vector2(16, -121), "tilt": 0.10, "hand_a": Vector2(-50, -64), "hand_b": Vector2(-6, -52), "toe": 0.0, "foot": Vector2(0, 0)}
const LONG := {"hip": Vector2(2, -92), "chest": Vector2(9, -133), "head": Vector2(16, -173), "tilt": -0.12, "hand_a": Vector2(-24, -160), "hand_b": Vector2(56, -150), "toe": 0.85, "foot": Vector2(-6, -2)}
const TUCK := {"hip": Vector2(-2, -78), "chest": Vector2(6, -114), "head": Vector2(14, -152), "tilt": 0.0, "hand_a": Vector2(-54, -132), "hand_b": Vector2(56, -128), "toe": 0.5, "foot": Vector2(-10, -22)}
const REACH := {"hip": Vector2(-3, -88), "chest": Vector2(0, -126), "head": Vector2(6, -165), "tilt": 0.06, "hand_a": Vector2(-60, -150), "hand_b": Vector2(56, -152), "toe": -0.3, "foot": Vector2(6, -2)}
const SQUASH := {"hip": Vector2(-16, -44), "chest": Vector2(-3, -76), "head": Vector2(12, -106), "tilt": 0.16, "hand_a": Vector2(-62, -104), "hand_b": Vector2(58, -100), "toe": 0.0, "foot": Vector2(0, 0)}
const LATE := {"head": 1.5, "tilt": 2.5, "hand_a": 2.0, "hand_b": 3.0}

const HOP_AIR := 7
const HOP_LAND := 21
const HOP_END := 31

static func _with(base: Dictionary, more: Dictionary) -> Dictionary:
	var out := base.duplicate()
	out.merge(more, true)
	return out

static func at(state: String, t: float, clock: float, extra: Dictionary) -> Dictionary:
	var keys := []
	var late := LATE
	match state:
		"idle":
			keys = [[0, REST]]
		"hop":
			keys = [[0, REST], [6, LOW, "out"], [9, LONG, "in"], [15, TUCK, "out"], [21, REACH], [25, SQUASH, "out"], [HOP_END, REST, "over"]]
			if extra.get("bare", false):     # both hands look for the cap that is not there
				for k in keys:
					k[1] = _with(k[1], {"hand_a": k[1].head + Vector2(-20, -18), "hand_b": k[1].head + Vector2(18, -22)})
				late = {"head": 1.5, "tilt": 2.0, "hand_a": 1.5, "hand_b": 1.5}
		"kick":
			keys = [[0, REST], [10, _with(LOW, {"hand_a": Vector2(20, -80), "hand_b": Vector2(-30, -84)}), "out"],
				[15, _with(LONG, {"hand_a": Vector2(-20, -184), "hand_b": Vector2(24, -186), "toe": 0.9, "turn": 1.0, "hip": Vector2(-4, -90), "chest": Vector2(-3, -131), "head": Vector2(2, -170)}), "over"],
				[24, {"hip": Vector2(-4, -90), "chest": Vector2(-3, -131), "head": Vector2(2, -170), "hand_a": Vector2(-20, -184), "hand_b": Vector2(24, -186), "toe": 0.9, "foot": Vector2(-6, -2)}],
				[28, _with(LOW, {"up": 0.0}), "out"],
				[32, {"foot": Vector2(64, -76), "toe": -1.25, "hip": Vector2(-4, -86), "chest": Vector2(-28, -116), "head": Vector2(-42, -150), "tilt": -0.3, "hand_a": Vector2(-88, -132), "hand_b": Vector2(8, -140), "up": 26.0}, "out"],
				[40, {"foot": Vector2(64, -76), "toe": -1.25, "hip": Vector2(-4, -86), "chest": Vector2(-28, -116), "head": Vector2(-42, -150), "tilt": -0.3, "hand_a": Vector2(-88, -132), "hand_b": Vector2(8, -140), "up": 30.0}],
				[45, _with(REACH, {"up": 0.0}), "in"], [49, SQUASH, "out"], [60, REST, "over"]]
			late = {"head": 1.0, "hand_a": 1.0, "hand_b": 1.0}
		"whirl", "split", "vanish":
			keys = [[0, REST], [7, _with(LOW, {"hand_a": Vector2(-10, -140), "hand_b": Vector2(34, -142)}), "out"], [13, _with(LONG, {"hand_a": Vector2(-14, -190), "hand_b": Vector2(22, -192), "chest": Vector2(0, -132), "head": Vector2(2, -172), "hip": Vector2(-2, -91)}), "over"]]
		"appear":
			keys = [[0, _with(LONG, {"scale": Vector2(0.5, 1.25), "up": 20.0})], [8, _with(TUCK, {"up": 34.0, "scale": Vector2.ONE}), "out"], [14, _with(REACH, {"up": 0.0}), "in"], [18, SQUASH, "out"], [27, REST, "over"]]
		"smoke":
			keys = [[0, REST], [10, {"hand_b": Vector2(44, -148), "hand_a": Vector2(-28, -88)}], [32, {"hip": Vector2(-12, -76), "chest": Vector2(-20, -115), "head": Vector2(-20, -156), "tilt": -0.28, "hand_b": Vector2(18, -154), "hand_a": Vector2(-54, -80), "scale": Vector2(1.06, 1.02)}],
				[37, {"scale": Vector2(1.1, 1.04), "hip": Vector2(-12, -76)}], [42, {"hip": Vector2(2, -74), "chest": Vector2(18, -108), "head": Vector2(38, -142), "tilt": 0.16, "hand_b": Vector2(66, -88), "hand_a": Vector2(-44, -128), "scale": Vector2(0.96, 0.98), "toe": 0.35}, "in"],
				[56, {"hip": Vector2(2, -74), "chest": Vector2(16, -108), "head": Vector2(34, -143), "tilt": 0.14, "hand_b": Vector2(62, -92), "hand_a": Vector2(-44, -124), "toe": 0.3}], [70, _with(REST, {}), "over"]]
		"cap":
			keys = [[0, REST], [8, {"hand_a": Vector2(-12, -190), "hip": Vector2(-6, -76)}, "out"], [14, {"hand_a": Vector2(-34, -196), "chest": Vector2(-4, -118), "head": Vector2(4, -158)}],
				[26, {"hand_a": Vector2(-78, -146), "hip": Vector2(-16, -64), "chest": Vector2(-24, -100), "head": Vector2(-16, -139), "tilt": -0.16, "hand_b": Vector2(44, -128), "toe": 0.0}, "io"],
				[29, {"hand_a": Vector2(-80, -140)}],
				[33, {"hand_a": Vector2(74, -118), "hip": Vector2(8, -78), "chest": Vector2(20, -112), "head": Vector2(36, -148), "tilt": 0.18, "hand_b": Vector2(-20, -84), "toe": 0.55}, "in"],
				[40, {"hand_a": Vector2(66, -92), "chest": Vector2(22, -108), "head": Vector2(38, -143)}, "out"], [54, REST, "over"]]
			late = {"head": 1.0}
		"fizzle":     # he snaps his fingers to vanish, by habit: only a cough of dust comes, and then he feels his head
			keys = [[0, REST], [6, _with(LOW, {"hand_a": Vector2(-28, -140), "hand_b": Vector2(34, -140)}), "out"], [11, _with(LONG, {"hand_a": Vector2(-26, -186), "hand_b": Vector2(34, -188)}), "over"],
				[20, _with(LONG, {"toe": 0.8, "hand_a": Vector2(-26, -186), "hand_b": Vector2(34, -188)})], [26, _with(LOW, {"hand_a": Vector2(-12, -146), "hand_b": Vector2(32, -148)}), "out"], [40, _with(REST, {"hand_a": Vector2(-18, -184), "hand_b": Vector2(24, -186)}), "over"]]
		"reach":
			var beat := absf(sin(t * 0.21))
			keys = [[0, REST], [8, {"hand_a": Vector2(34, -178), "hand_b": Vector2(62, -164), "hip": Vector2(0, -78), "chest": Vector2(7, -117), "head": Vector2(18, -155), "tilt": -0.1, "toe": 0.3}, "over"]]
			var p := Ink.pose(keys, t)
			p.hand_a += Vector2(4, -10) * beat
			p.hand_b += Vector2(4, 8) * beat
			p.up = 9.0 * beat
			return p
		"catch":
			keys = [[0, {"hand_a": Vector2(38, -170), "hand_b": Vector2(56, -156), "hip": Vector2(-8, -70), "chest": Vector2(-8, -108), "head": Vector2(0, -148)}], [8, {"hand_a": Vector2(2, -190), "hand_b": Vector2(28, -186), "hip": Vector2(-10, -64), "chest": Vector2(-4, -101), "head": Vector2(4, -139)}, "out"],
				[13, {"hand_a": Vector2(2, -176), "hand_b": Vector2(26, -172), "hip": Vector2(-14, -52), "chest": Vector2(-4, -86), "head": Vector2(8, -121)}, "in"], [26, REST, "over"]]
		"pick":
			keys = [[0, REST], [12, {"hip": Vector2(-18, -50), "chest": Vector2(12, -66), "head": Vector2(36, -88), "tilt": 0.5, "hand_a": Vector2(26, -12), "hand_b": Vector2(44, -14)}, "out"], [18, {"hand_a": Vector2(26, -12), "hand_b": Vector2(44, -14), "hip": Vector2(-18, -50)}],
				[28, {"hand_a": Vector2(0, -190), "hand_b": Vector2(26, -190), "hip": Vector2(-2, -84), "chest": Vector2(0, -122), "head": Vector2(6, -161), "tilt": 0.0}, "out"], [33, {"hand_a": Vector2(-10, -160), "hand_b": Vector2(24, -160), "hip": Vector2(-12, -58), "chest": Vector2(-4, -94), "head": Vector2(4, -131)}, "in"], [44, REST, "over"]]
		"ouch":
			keys = [[0, REST], [2, {"hip": Vector2(6, -76), "chest": Vector2(-20, -110), "head": Vector2(-34, -144), "tilt": -0.42, "hand_a": Vector2(-10, -72), "hand_b": Vector2(46, -140), "foot": Vector2(4, -4), "toe": -0.35}, "out"], [6, {"head": Vector2(-34, -144), "chest": Vector2(-20, -110)}], [18, REST, "over"]]
			late = {"hand_a": 1.0, "hand_b": 2.0}
		"tumble":
			keys = [[0, REST], [3, {"rot": -0.5, "up": 14.0, "hand_a": Vector2(-60, -150), "hand_b": Vector2(56, -150), "foot": Vector2(26, -30)}, "out"], [18, {"rot": -5.6, "up": 34.0, "foot": Vector2(10, -34), "hip": Vector2(-6, -70), "chest": Vector2(4, -104), "head": Vector2(16, -138)}],
				[24, _with(SQUASH, {"rot": -6.283, "up": 0.0}), "in"], [40, {"hip": Vector2(-10, -66), "chest": Vector2(-8, -104), "head": Vector2(2, -142), "hand_a": Vector2(-40, -74), "hand_b": Vector2(34, -78), "tilt": 0.1}, "over"]]
			var p := Ink.pose(keys, t)
			var w := clampf((t - 34.0) / 12.0, 0.0, 1.0)
			p.chest += Vector2(sin(t * 0.13) * 9.0, 0) * w
			p.head += Vector2(sin(t * 0.13 - 0.5) * 20.0, cos(t * 0.26) * 4.0) * w
			p.tilt += 0.24 * sin(t * 0.13 - 0.9) * w
			p.hand_a += Vector2(8, 10) * sin(t * 0.13 + 1.0) * w
			p.hand_b += Vector2(8, -10) * sin(t * 0.13 + 1.0) * w
			return p
		"tired":
			keys = [[0, REST], [12, {"hip": Vector2(-18, -62), "chest": Vector2(8, -86), "head": Vector2(30, -114), "tilt": 0.3, "hand_a": Vector2(8, -52), "hand_b": Vector2(26, -50), "bend_a": 1.0, "bend_b": -1.0}, "over"]]
			var p := Ink.pose(keys, t)
			var puffing := sin(t * 0.22)
			p.chest += Vector2(0, -4.0 * puffing)
			p.head += Vector2(1.0, -5.0 * sin(t * 0.22 - 0.5))
			p.scale = Vector2(1.0 + 0.02 * puffing, 1.0)
			return p
		"storm":
			# he conducts it, standing on his toes, one beat every 26 ticks
			var beat := fposmod(t, 26.0) / 26.0
			var side := 1.0 if int(t / 26.0) % 2 == 0 else -1.0
			keys = [[0, REST], [14, _with(LOW, {"hand_a": Vector2(-34, -80), "hand_b": Vector2(24, -80)}), "out"], [24, _with(LONG, {"hip": Vector2(-4, -90), "chest": Vector2(-3, -131), "head": Vector2(2, -170), "hand_a": Vector2(-54, -178), "hand_b": Vector2(54, -182), "toe": 0.8, "foot": Vector2(-6, -2)}), "over"]]
			var p := Ink.pose(keys, t)
			var w := clampf((t - 24.0) / 10.0, 0.0, 1.0)
			var wave := sin(beat * TAU)
			p.hand_a += Vector2(-10.0 * side * wave, 26.0 * absf(wave)) * w
			p.hand_b += Vector2(14.0 * side * wave, 34.0 * absf(sin(beat * TAU + 0.6))) * w
			p.chest.x += 6.0 * side * wave * w
			p.head.x += 9.0 * side * sin(beat * TAU - 0.5) * w
			p.tilt += 0.14 * side * sin(beat * TAU - 0.6) * w
			p.up = 10.0 * maxf(sin(beat * TAU), 0.0) * w
			return p
		"phase":
			var shake := sin(t * 1.7) * 2.5
			keys = [[0, REST], [8, {"rot": -0.35, "up": 16.0, "hand_a": Vector2(-62, -130), "hand_b": Vector2(50, -150), "foot": Vector2(18, -16)}, "out"], [15, _with(SQUASH, {"rot": 0.0, "up": 0.0}), "in"],
				[26, _with(LOW, {"hand_a": Vector2(-14, -140), "hand_b": Vector2(34, -140)}), "io"], [44, _with(LOW, {"hip": Vector2(-15, -48), "chest": Vector2(-3, -80), "head": Vector2(12, -112), "hand_a": Vector2(-14, -130), "hand_b": Vector2(30, -130)})],
				[50, _with(LONG, {"hand_a": Vector2(-62, -168), "hand_b": Vector2(66, -166), "up": 22.0}), "over"], [60, _with(LONG, {"hand_a": Vector2(-62, -168), "hand_b": Vector2(66, -166), "up": 0.0}), "in"], [64, SQUASH, "out"], [80, REST, "over"]]
			var p := Ink.pose(keys, t)
			if t > 26.0 and t < 48.0:
				p.head.x += shake
				p.chest.x += shake * 0.6
			return p
		"taunt0":     # the thumb on the nose, the fingers wave
			var bob := absf(sin(t * 0.24))
			keys = [[0, REST], [5, LOW, "out"], [12, {"hip": Vector2(-10, -76), "chest": Vector2(4, -110), "head": Vector2(20, -148), "tilt": 0.10, "hand_a": Vector2(47, -146), "wrist_a": -0.8, "bend_a": 1.0, "hand_b": Vector2(52, -80), "toe": 0.0, "foot": Vector2(0, 0)}, "over"],
				[56, {"hand_a": Vector2(47, -146)}], [66, REST]]
			var p := Ink.pose(keys, t)
			for k in ["hip", "chest", "head", "hand_a", "hand_b"]:
				p[k].y += 6.0 * bob
			return p
		"taunt1":     # tips the cap and bows, never losing the eyes of the other one
			keys = [[0, REST], [8, {"hand_a": Vector2(2, -186), "hand_b": Vector2(50, -110)}, "out"], [20, {"hip": Vector2(-24, -72), "chest": Vector2(10, -92), "head": Vector2(36, -114), "tilt": 0.42, "hand_a": Vector2(26, -142), "hand_b": Vector2(-40, -112), "bend_b": -1.0}, "io"],
				[42, {"hip": Vector2(-24, -72), "chest": Vector2(10, -92), "head": Vector2(36, -114), "tilt": 0.34, "hand_a": Vector2(26, -142), "hand_b": Vector2(-40, -112)}], [54, {"hip": Vector2(-4, -84), "chest": Vector2(-5, -123), "head": Vector2(-1, -163), "tilt": -0.12, "hand_a": Vector2(-52, -150), "hand_b": Vector2(50, -146)}, "over"], [66, REST]]
		"taunt2":     # lies on a cushion of wind, hands behind the head
			var float_y := 4.0 * sin(t * 0.12)
			keys = [[0, REST], [5, LOW, "out"], [15, {"up": 36.0, "rot": -0.5, "hip": Vector2(0, -66), "chest": Vector2(-3, -104), "head": Vector2(4, -142), "tilt": 0.3, "foot": Vector2(44, -36), "toe": -0.6, "hand_a": Vector2(-26, -146), "hand_b": Vector2(26, -166)}, "over"],
				[52, {"up": 36.0, "rot": -0.5, "foot": Vector2(44, -36)}], [58, _with(SQUASH, {"up": 0.0, "rot": 0.0}), "in"], [68, REST, "over"]]
			var p := Ink.pose(keys, t)
			if t > 12.0 and t < 54.0:
				p.up += float_y
				p.toe += 0.25 * sin(t * 0.3)
			return p
		"taunt3":     # points and holds his belly
			var ha := absf(sin(t * 0.4))
			keys = [[0, REST], [5, LOW, "out"], [11, {"hip": Vector2(-8, -74), "chest": Vector2(-12, -112), "head": Vector2(-10, -151), "tilt": -0.2, "hand_b": Vector2(72, -118), "hand_a": Vector2(8, -94), "toe": 0.0, "foot": Vector2(0, 0)}, "over"], [56, {"hand_b": Vector2(72, -118), "hand_a": Vector2(8, -94)}], [66, REST]]
			var p := Ink.pose(keys, t)
			p.chest.y += 5.0 * ha
			p.head += Vector2(-3.0 * ha, 7.0 * ha)
			p.hand_a.y += 5.0 * ha
			return p
		"sit":        # the end: flies back, sits down hard, folds the arms, looks away
			keys = [[0, REST], [3, {"rot": -0.4, "hand_a": Vector2(-20, -160), "hand_b": Vector2(56, -160), "foot": Vector2(34, -30), "toe": -0.5}, "out"], [26, {"rot": -0.9, "hip": Vector2(-8, -72), "foot": Vector2(48, -52)}],
				[34, {"rot": 0.0, "hip": Vector2(-14, -22), "chest": Vector2(-22, -58), "head": Vector2(-20, -97), "foot": Vector2(46, 0), "toe": -0.6, "hand_a": Vector2(-58, -30), "hand_b": Vector2(34, -34), "scale": Vector2(1.16, 0.84)}, "in"],
				[44, {"scale": Vector2.ONE, "tilt": 0.0}, "over"], [60, {"tilt": 0.1, "hand_a": Vector2(-58, -30), "hand_b": Vector2(34, -34)}],
				[70, {"hand_a": Vector2(12, -60), "hand_b": Vector2(-26, -58), "tilt": -0.22, "chest": Vector2(-18, -60), "head": Vector2(-20, -99), "toe": -0.4}, "over"], [130, {"tilt": -0.22, "head": Vector2(-20, -99)}],
				[138, {"tilt": 0.05, "head": Vector2(-14, -102), "hand_a": Vector2(-50, -90), "hand_b": Vector2(30, -96)}, "over"]]
			return Ink.pose(keys, t)
	return Ink.pose(keys, t, late)
