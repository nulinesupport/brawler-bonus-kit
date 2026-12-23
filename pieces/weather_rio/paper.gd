extends RefCounted
## Paper cut once, when the piece is made: every shape here is a constant built from constants.
## A small piece of paper is a row of stations along its length, bent like a real cutting. It is turned in space in 64 steps and
## flattened to the screen, so each step has its own outline, its own light, and shows the bright side or the dark side.
const INK := Color("1b1020")
const ROAD := Color("8a5580")

## glint, light, base, deep: the bright side. The last two are the dark side: with light on it, and without.
const HUES := [
	["fffbdc", "ffe25c", "ffc01c", "e79a14", "bf6a17", "82401a"],   # the tram
	["ffdcf0", "ff72c0", "e32590", "bd1c7e", "8c1a6b", "571450"],   # the bougainvillea
	["fff0d2", "ffa050", "f4662c", "d44c26", "a63426", "6c202c"],   # the roof tiles
	["ecffcc", "9ae65c", "43b84a", "2f9a48", "1f7445", "154a3c"],   # the hill
	["ffffff", "fffaf0", "fff0da", "f0d3c4", "c49cb0", "87648c"],   # the arches
	["daf0ff", "74c2ff", "2f6be4", "2553c4", "203c98", "1a2258"]]   # the banners

const STEPS := 64    # one whole turn
const PARTS := 3     # quads of one piece
const LYING := 16    # ways to lie on the floor
const TILT := 0.42   # how much the axis of the turn leaves the picture

## half length, half width, bend, twist, and how the width runs along the four stations
const KINDS := [
	[4.3, 4.3, 0.9, 0.0, [0.42, 0.95, 0.95, 0.42], [-1.0, -0.42, 0.42, 1.0]],   # confete: a punched dot
	[6.6, 4.0, 2.4, 0.0, [1.0, 1.0, 1.0, 1.0], [-1.0, -0.34, 0.34, 1.0]],       # a cut sheet
	[4.8, 4.4, 1.4, 0.0, [0.9, 1.0, 1.0, 0.8], [-1.0, -0.3, 0.4, 1.0]],         # a square of foil
	[9.5, 2.0, 3.0, 1.0, [0.8, 1.0, 1.0, 0.8], [-1.0, -0.36, 0.36, 1.0]]]       # a shred that twists

## One paint per hue and tone, ready for draw_primitive. `lying`: dimmer, with some of the road in it.
static func paints(lying: bool) -> Array[PackedColorArray]:
	var out: Array[PackedColorArray] = []
	for h in HUES:
		for tone in h:
			var col := Color(tone)
			if lying:
				col = col.lerp(ROAD, 0.2).darkened(0.06)
			out.append(PackedColorArray([col]))
	return out

## Fills three lists: the ink, the paper, and the tone of every quad. Index = (kind * STEPS + step) * PARTS + part.
static func turning(ink: Array[PackedVector2Array], paper: Array[PackedVector2Array], tones: PackedInt32Array) -> void:
	for kind in KINDS:
		for n in STEPS:
			_one(kind, n * TAU / STEPS, ink, paper, tones)

static func _one(kind: Array, phi: float, ink: Array[PackedVector2Array], paper: Array[PackedVector2Array], tones: PackedInt32Array) -> void:
	var long: float = kind[0]
	var wide: float = kind[1]
	var bend: float = kind[2]
	var up := PackedVector2Array()
	var low := PackedVector2Array()
	for k in PARTS + 1:
		var u: float = kind[5][k]
		var half: float = wide * float(kind[4][k])
		var turn: float = phi + float(kind[3]) * u
		var z := bend * (u * u - 0.4) if kind[3] == 0.0 else bend * 0.6 * sin(u * 2.6)
		var x := long * u * cos(TILT) + z * cos(phi) * sin(TILT)
		var y := -z * sin(phi)
		var a := Vector2(x + half * sin(turn) * sin(TILT), y + half * cos(turn))
		var b := Vector2(x - half * sin(turn) * sin(TILT), y - half * cos(turn))
		if absf(a.y - b.y) < 1.5:   # seen from its edge it is still paper
			var side := 0.75 if a.y >= b.y else -0.75
			a.y = y + side
			b.y = y - side
		up.append(a)
		low.append(b)
	for k in PARTS:
		paper.append(PackedVector2Array([up[k], up[k + 1], low[k + 1], low[k]]))
		var g := 1.35
		var from := Vector2(-g if k == 0 else 0.0, 0.0)
		var to := Vector2(g if k == PARTS - 1 else 0.0, 0.0)
		var s1 := signf(up[k].y - low[k].y) * g
		var s2 := signf(up[k + 1].y - low[k + 1].y) * g
		ink.append(PackedVector2Array([up[k] + from + Vector2(0, s1), up[k + 1] + to + Vector2(0, s2), low[k + 1] + to - Vector2(0, s2), low[k] + from - Vector2(0, s1)]))
		var u: float = (float(kind[5][k]) + float(kind[5][k + 1])) * 0.5
		var turn: float = phi + float(kind[3]) * u
		var n := Vector3(-2.0 * bend * u / long, 0.0, 1.0).normalized()
		n = Vector3(n.x, -sin(turn) * n.z, cos(turn) * n.z)
		n = Vector3(n.x * cos(TILT) + n.z * sin(TILT), n.y, n.z * cos(TILT) - n.x * sin(TILT))
		tones.append(tone_of(n))

## The light comes from above left and a little from the front. A normal that looks away shows the dark side.
static func tone_of(n: Vector3) -> int:
	var lit := (n if n.z >= 0.0 else -n).dot(Vector3(-0.42, -0.68, 0.6))
	if n.z >= 0.0:
		return 0 if lit > 0.93 else 1 if lit > 0.66 else 2 if lit > 0.12 else 3
	return 4 if lit > 0.34 else 5

## Paper at rest on the floor, its ends a little up. Index = (kind * LYING + way) * PARTS + part.
static func lying(shade: Array[PackedVector2Array], paper: Array[PackedVector2Array], tones: PackedInt32Array) -> void:
	for kind in KINDS:
		for n in LYING:
			var dir := Vector2.from_angle(n * TAU / LYING + 0.13)
			var side := dir.orthogonal()
			var long: float = kind[0]
			var wide: float = kind[1]
			var bend: float = kind[2]
			for k in PARTS:
				var q := PackedVector2Array()
				var flat := PackedVector2Array()
				for corner in [[k, 1.0], [k + 1, 1.0], [k + 1, -1.0], [k, -1.0]]:
					var u: float = kind[5][corner[0]]
					var p: Vector2 = dir * long * u + side * wide * float(kind[4][corner[0]]) * float(corner[1])
					q.append(Vector2(p.x, p.y * 0.42 - bend * u * u))
					flat.append(Vector2(p.x + 1.2 + signf(p.x) * 0.6, p.y * 0.42 + 1.8 + signf(p.y) * 0.4))
				paper.append(q)
				shade.append(flat)
				var u: float = (float(kind[5][k]) + float(kind[5][k + 1])) * 0.5
				var slope := -2.0 * bend * u / long
				var n3 := Vector3(slope * dir.x, slope * dir.y, 1.0).normalized()
				var lit := n3.dot(Vector3(-0.5, 0.2, 0.84))
				tones.append(1 if lit > 0.94 else 2 if lit > 0.66 else 3)

# ---------------------------------------------------------------- streamers

const RUNGS := 10    # strokes of the pen in half a turn

## Half a turn of a curl, written with a broad pen: every stroke lies along the way of the strip, so the ribbon is wide where it
## crosses and thin where it turns. x: along the way, one turn = 1. y: across, from 0 to 2 radii. loop: how far it turns back.
static func curl(loop: float, back: bool, nib: float) -> PackedVector2Array:
	var out := PackedVector2Array()
	for i in RUNGS:
		var a := acos(1.0 - 2.0 * (i + 0.5) / RUNGS)
		if back:
			a += PI
		var x := a / TAU - loop * sin(a)
		var y := 1.0 - cos(a)
		out.append(Vector2(x - nib, y))
		out.append(Vector2(x + nib, y))
	return out

## The light on the same strokes: the near half shows the bright side, the far half the dark side.
static func curl_paint(hue: int, back: bool, on_floor: bool) -> PackedColorArray:
	var out := PackedColorArray()
	for i in RUNGS:
		var a := acos(1.0 - 2.0 * (i + 0.5) / RUNGS)
		var tone := 0
		if back:
			tone = 4 if 0.68 * cos(a) + 0.6 * sin(a) > 0.3 else 5
		else:
			var lit := 0.68 * cos(a) + 0.6 * sin(a)
			tone = 0 if lit > 0.89 else 1 if lit > 0.62 else 2 if lit > 0.05 else 3
		var col := Color(HUES[hue][tone])
		if on_floor:
			col = col.lerp(ROAD, 0.2).darkened(0.06)
		out.append(col)
	return out
