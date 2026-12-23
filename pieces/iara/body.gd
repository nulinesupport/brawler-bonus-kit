extends RefCounted
## Iara herself, drawn from a list of numbers (a pose, see pose.gd). Nothing is remembered here.
## Every loose part (hair, fins, tail) is drawn from older poses: `late[k]` is the pose 3 * k ticks ago.
const Ink := preload("res://pieces/iara/ink.gd")

# places of a pose: positions are (x on the street, height over it)
const HIP := 0
const COLLAR := 1
const HEAD := 2
const HAND_A := 3      # the hand nearer to the camera
const HAND_B := 4
const TAIL := 5        # 8 joints, 5 to 12, the last one holds the fin
const POOL := 13       # (x, y) of the pool on the floor
const FACE := 14       # (tilt of the head, which way she looks: -1 to 1)
const WRIST_A := 15    # (angle of the hand, how open)
const WRIST_B := 16
const FIN := 17        # (angle added to the fin, how open)
const HAIR := 18       # (0 flows back, 1 open like a fan; 0 floats, 1 hangs wet)
const EYE := 19        # (open, frown)
const MOUTH := 20      # (open, golden light of the song)
const COLUMN := 21     # (height of the water that lifts her, how much it turns)
const SIZE := 22       # (size of the pool, height of the swelling when she swims under it)
const GONE := 23       # (height up to which she is foam, how dry the pool is)
const COUNT := 24

const SKIN := Color("b5683f")
const SKIN_LIT := Color("dc9560")
const SKIN_DARK := Color("7b3b35")
const LIPS := Color("a02b3f")
const HAIR_ROOT := Color("171735")
const HAIR_MID := Color("20365f")
const HAIR_TIP := Color("2b8d95")
const HAIR_GLOW := Color("8ff5dc")
const SCALE := Color("1d6660")
const SCALE_LIT := Color("5bb58a")
const SCALE_DARK := Color("12403f")
const RED := Color("c22d48")
const RED_LIT := Color("ff7a5e")
const RED_DARK := Color("74193a")
const GOLD := Color("ffd76a")
const PEARL := Color("fff0dc")
const HOT := Color("fff8ea")

## Smooth outlines that never change: made once by the piece and handed back at every draw.
static func shapes() -> Dictionary:
	return {
		"yoke": Ink.smooth(PackedVector2Array([Vector2(-7, -10), Vector2(7, -11), Vector2(10, -3), Vector2(20, -1), Vector2(27, 5), Vector2(26, 15), Vector2(20, 25),
			Vector2(11, 28), Vector2(3, 25), Vector2(-6, 29), Vector2(-17, 27), Vector2(-26, 17), Vector2(-29, 7), Vector2(-21, 0), Vector2(-10, -3)]), 3),
		"face": Ink.smooth(PackedVector2Array([Vector2(-15, -18), Vector2(-6, -26), Vector2(7, -26), Vector2(17, -18), Vector2(20, -7), Vector2(18.6, 0), Vector2(19.6, 6),
			Vector2(17, 15), Vector2(11, 23.5), Vector2(5, 26.5), Vector2(-2, 24), Vector2(-10, 16), Vector2(-15, 6), Vector2(-17, -7)]), 3),
		"cheek": Ink.smooth(PackedVector2Array([Vector2(18, 2), Vector2(19, 7), Vector2(16.5, 15), Vector2(10.5, 23), Vector2(5, 26), Vector2(-2, 23.5), Vector2(-9, 16.5), Vector2(0, 18.5), Vector2(8, 18), Vector2(14, 11)]), 3),
		"cap": Ink.smooth(PackedVector2Array([Vector2(-13, 9), Vector2(-20, 8), Vector2(-22, -8), Vector2(-18, -23), Vector2(-6, -32), Vector2(8, -32), Vector2(20, -24), Vector2(24, -11), Vector2(21.5, -3), Vector2(19, -10),
			Vector2(13, -17), Vector2(5, -20), Vector2(-3, -16), Vector2(-9, -8), Vector2(-12, 0)]), 3),
		"petal": Ink.smooth(PackedVector2Array([Vector2(0, 2), Vector2(4.6, -6), Vector2(3.4, -14), Vector2(0, -20), Vector2(-3.4, -14), Vector2(-4.6, -6)]), 2),
	}

static func hot(col: Color, white: float) -> Color:
	return col.lerp(HOT, white) if white > 0.0 else col

static func spot(v: Vector2, floor_y: float) -> Vector2:
	return Vector2(v.x, floor_y - v.y)

## q: clock, white (0 to 1), phase, bank (the shapes), cut (screen y of the water line)
static func draw(c: CanvasItem, p: PackedVector2Array, late: Array, q: Dictionary) -> void:
	var y0: float = p[POOL].y
	var hip := spot(p[HIP], y0)
	var collar := spot(p[COLLAR], y0)
	var head := spot(p[HEAD], y0)
	var turn := p[FACE].y
	var way := 1.0 if turn >= 0.0 else -1.0
	var up := (collar - hip).normalized()
	var front := Vector2(-up.y, up.x) * way
	var wide := maxf(absf(turn), 0.55)
	var chest := Transform2D(front * wide, -up, collar)
	var neck := (head - collar).normalized().rotated((p[FACE].x - 0.2) * way)
	var skull := Transform2D(Vector2(-neck.y, neck.x) * way * wide, -neck, head)
	_hair_back(c, p, late, q, skull, way)
	_arm(c, chest * Vector2(21, 7), spot(p[HAND_B], y0), p[WRIST_B], way, q, true)
	_fish(c, p, late, q, y0, way, front)
	_chest(c, chest, q)
	_head(c, p, late, q, skull, collar + up * 2.0, way)
	_arm(c, chest * Vector2(-22, 8), spot(p[HAND_A], y0), p[WRIST_A], way, q, false)

# ---------------------------------------------------------------- hair

## [x, y on the skull, angle (0 forward, 90 up), length, width]
const LOCKS := [[4.0, -28.0, 112.0, 112.0, 9.0], [-3.0, -29.0, 126.0, 136.0, 11.0], [-9.0, -27.0, 141.0, 156.0, 12.0], [-14.0, -22.0, 156.0, 170.0, 13.0], [-18.0, -14.0, 172.0, 172.0, 13.0],
	[-19.0, -5.0, 189.0, 164.0, 12.5], [-18.0, 4.0, 206.0, 148.0, 11.5], [-14.0, 11.0, 224.0, 126.0, 10.0]]

static func lock(late: Array, q: Dictionary, root: Vector2, angle: float, long: float, seed_n: float, skull: Transform2D, way: float, spread: float) -> PackedVector2Array:
	var line := PackedVector2Array()
	var n := late.size()
	var seg := long / (n - 1)
	var clock: float = q.clock
	var at := skull * root
	var from := at
	line.append(at)
	var head_now: Vector2 = late[0][HEAD]
	var rel := Vector2.ZERO
	for j in range(1, n):
		var then: PackedVector2Array = late[j]
		var u := float(j) / (n - 1)
		var fan: float = then[HAIR].x
		var wet: float = then[HAIR].y
		# at rest the hair streams back and a little up; open, it stands around her head like a sun
		var a := lerpf(angle, 166.0, 0.62 * u)
		a = lerpf(a, spread + 26.0 * u * (1.0 if spread > 100.0 else -1.0), fan)
		a += (7.0 + 15.0 * u) * sin(clock * 0.052 - u * 4.0 + seed_n)
		var dir := Vector2.from_angle(deg_to_rad(-a))
		if wet > 0.0:
			dir = dir.lerp(Vector2(-0.12 - 0.1 * sin(seed_n * 2.0), 1.0), wet * minf(1.0, 0.45 + u * 1.4)).normalized()
		rel += Vector2(dir.x * then[FACE].y, dir.y) * seg
		var moved := Vector2(then[HEAD].x - head_now.x, (then[POOL].y - then[HEAD].y) - (late[0][POOL].y - head_now.y))
		var to := from + rel + moved
		var step := to - at
		var most := seg * (1.45 + 0.1 * fan)
		if step.length_squared() > most * most:
			to = at + step.normalized() * most
		line.append(to)
		at = to
	return line

static func _hair_back(c: CanvasItem, p: PackedVector2Array, late: Array, q: Dictionary, skull: Transform2D, way: float) -> void:
	var cut: float = q.cut
	var white: float = q.white
	var glow: float = p[MOUTH].y
	var tip := HAIR_TIP.lerp(HAIR_GLOW, 0.75 if q.phase == 3 else 0.0).lerp(GOLD, glow * 0.35)
	var fills := []
	for i in LOCKS.size():
		var k: Array = LOCKS[i]
		var line := lock(late, q, Vector2(k[0], k[1]), k[2], k[3] * (1.0 + 0.12 * p[HAIR].x), i * 0.83, skull, way, 38.0 + 30.0 * i)
		line = Ink.thread(line, 2)
		var n := line.size()
		var r := PackedFloat32Array()
		var cols := PackedColorArray()
		for j in n:
			var u := float(j) / (n - 1)
			r.append(float(k[4]) * (0.72 + 0.75 * u) * pow(1.0 - u, 0.62) + 0.4)
			cols.append(hot(HAIR_ROOT.lerp(HAIR_MID, minf(u * 1.6, 1.0)).lerp(tip, maxf(u * 1.7 - 0.7, 0.0)), white))
		var e := Ink.edges(line, r)
		Ink.stroke(c, e[0], Ink.LINE, 5.0, cut)
		Ink.stroke(c, e[1], Ink.LINE, 5.0, cut)
		fills.append([e, cols, line])
	for f in fills:
		Ink.strip(c, f[0][0], f[0][1], f[1], f[1], cut)
	var shine := hot(Color(tip.lightened(0.15), 0.75), white)
	for i in fills.size():
		var e: Array = fills[i][0]
		var line: PackedVector2Array = fills[i][2]
		var a := PackedVector2Array()
		for j in range(3, line.size() - 2):
			a.append(line[j].lerp(e[0][j] if way > 0.0 else e[1][j], 0.45))
		Ink.stroke(c, a, shine, 1.8 if i % 2 == 0 else 1.2, cut)

# ---------------------------------------------------------------- body and tail: one ribbon from the ribs to the fin

const HALF_F := [15.0, 22.5, 14.5, 23.0, 24.5, 22.5, 20.0, 17.0, 14.0, 11.0, 8.5, 6.5]   # half width toward the front at each joint
const HALF_B := [17.0, 19.0, 14.5, 25.5, 25.0, 22.5, 20.0, 17.0, 14.0, 11.0, 8.5, 6.5]

static func _fish(c: CanvasItem, p: PackedVector2Array, late: Array, q: Dictionary, y0: float, way: float, front: Vector2) -> void:
	var cut: float = q.cut
	var white: float = q.white
	var hip := spot(p[HIP], y0)
	var collar := spot(p[COLLAR], y0)
	var bow: float = q.get("bow", 0.0)
	var joints := PackedVector2Array([collar, collar.lerp(hip, 0.32) + front * 1.5, collar.lerp(hip, 0.66) - front * (2.0 + bow), hip])
	for i in 8:
		joints.append(spot(p[TAIL + i], y0))
	var line := Ink.thread(joints, 3)
	var n := line.size()
	var left := PackedVector2Array()
	var right := PackedVector2Array()
	var side := front
	for i in n:
		var d := line[mini(i + 1, n - 1)] - line[maxi(i - 1, 0)]
		if d.length_squared() > 0.001:
			side = d.orthogonal().normalized()
		var k := i / 3
		var f := (i % 3) / 3.0
		var k2 := mini(k + 1, 11)
		var hf := lerpf(HALF_F[k], HALF_F[k2], f)
		var hb := lerpf(HALF_B[k], HALF_B[k2], f)
		left.append(line[i] + side * (hf if way > 0.0 else hb))
		right.append(line[i] - side * (hb if way > 0.0 else hf))
	_tail_fins(c, p, late, q, y0, line, left, right, way)
	var lit_l := PackedColorArray()
	var lit_r := PackedColorArray()
	var mid := PackedVector2Array()
	for i in n:
		var u := clampf((i - 12.0) / (n - 13.0), 0.0, 1.0)
		var base := hot(SCALE.lerp(RED_DARK, u * u * 0.9), white)
		var light := hot(SCALE_LIT.lerp(RED, u * u * 0.9), white)
		var out := left[i] - line[i]
		var sun := clampf((-0.55 * out.x - 0.83 * out.y) / maxf(out.length(), 0.1) * 0.5 + 0.5, 0.0, 1.0)
		lit_l.append(base.lerp(light, sun))
		lit_r.append(base.lerp(light, 1.0 - sun))
		mid.append(line[i])
	Ink.stroke_runs(c, left, Ink.LINE, 7.0, cut)
	Ink.stroke_runs(c, right, Ink.LINE, 7.0, cut)
	Ink.strip(c, left, right, lit_l, lit_r, cut)
	# scales: rows of small arcs, each row half a scale beside the one before; toward the tail their rims are red
	for i in range(3, n - 1):
		if line[i].y > cut + 4.0:
			continue
		var u := clampf((i - 10.0) / (n - 12.0), 0.0, 1.0)
		var down := (line[mini(i + 1, n - 1)] - line[i - 1]).normalized() * 4.6
		var row := PackedVector2Array()
		var many := 4 if i < 20 else 3
		for j in many * 3 + 1:
			var v := (j + (1.5 if i % 2 == 0 else 0.0)) / (many * 3.0)
			if v > 1.0:
				break
			var bulge := sin(fposmod(j / 3.0, 1.0) * PI)
			row.append(left[i].lerp(right[i], 0.04 + 0.92 * v) + down * bulge)
		if row.size() > 1:
			Ink.stroke(c, row, hot(Color(RED if i > 14 else SCALE_DARK, 0.85), white), 2.0 if i > 14 else 1.6, cut)
	# the belt: the diamonds of the promenade
	_belt(c, left, right, q)

static func _belt(c: CanvasItem, left: PackedVector2Array, right: PackedVector2Array, q: Dictionary) -> void:
	var cut: float = q.cut
	var white: float = q.white
	var a := 7
	var b := 8
	if left[a].y > cut or right[a].y > cut:
		return
	Ink.shape(c, PackedVector2Array([left[a], left[b], right[b], right[a]]), hot(Color("f3cf96"), white), 2.2, cut)
	for j in 4:
		var v := (j + 0.5) / 4.0
		var top := left[a].lerp(right[a], v)
		var low := left[b].lerp(right[b], v)
		var m := (top + low) * 0.5
		var w := (left[a] - right[a]) * 0.085
		Ink.shape(c, PackedVector2Array([top.lerp(m, 0.2), m + w, low.lerp(m, 0.2), m - w]), hot(RED_DARK, white), 0.0, cut)

static func _tail_fins(c: CanvasItem, p: PackedVector2Array, late: Array, q: Dictionary, y0: float, line: PackedVector2Array, left: PackedVector2Array, right: PackedVector2Array, way: float) -> void:
	var cut: float = q.cut
	var white: float = q.white
	var clock: float = q.clock
	var n := line.size()
	# two long low fins on both edges of the tail, as river fish have them
	for edge: PackedVector2Array in [left, right]:
		var out := PackedVector2Array()
		var base := PackedVector2Array()
		for i in range(21, n - 2):
			var u := (i - 21.0) / (n - 24.0)
			var away := (edge[i] - line[i]).normalized()
			var back := (line[mini(i + 1, n - 1)] - line[i - 1]).normalized()
			base.append(line[i])
			out.append(edge[i] + (away * 15.0 + back * 9.0) * pow(sin(minf(u * 1.1 + 0.05, 1.0) * PI), 0.6) * (0.9 + 0.1 * sin(clock * 0.12 - u * 6.0)))
		var cols := PackedColorArray()
		var rim := PackedColorArray()
		for i in out.size():
			cols.append(hot(RED_DARK, white))
			rim.append(hot(RED_LIT, white))
		Ink.stroke_runs(c, out, Ink.LINE, 5.0, cut)
		Ink.strip(c, out, base, rim, cols, cut)
	_fan(c, p, late, q, y0, line)

const RAYS := [0.80, 0.97, 1.06, 1.0, 0.86, 0.74, 0.86, 1.0, 1.06, 0.97, 0.80]

static func _fan(c: CanvasItem, p: PackedVector2Array, late: Array, q: Dictionary, y0: float, line: PackedVector2Array) -> void:
	var cut: float = q.cut
	var white: float = q.white
	var n := line.size()
	var root := line[n - 1]
	var dir := (line[n - 1] - line[n - 3]).normalized().rotated(-p[FIN].x)
	var open := p[FIN].y
	# the outer half of the fin still points where the tail was going a moment ago
	var before: PackedVector2Array = late[2]
	var was := (spot(before[TAIL + 7], before[POOL].y) - root)
	var drag := was * 0.55
	if drag.length() > 34.0:
		drag = drag.normalized() * 34.0
	var long := 58.0
	var rim := PackedVector2Array()
	var middle := PackedVector2Array()
	var many := RAYS.size()
	for i in many:
		var a := (float(i) / (many - 1) - 0.5) * 2.1 * open
		var ray := dir.rotated(a)
		var wave := 3.0 * sin(q.clock * 0.09 + i * 0.7)
		middle.append(root + ray * long * 0.5 * RAYS[i] + drag * 0.3)
		rim.append(root + ray * (long * RAYS[i] + wave) + drag)
		if i < many - 1:
			var a2 := ((i + 0.5) / (many - 1) - 0.5) * 2.1 * open
			var r2: float = (RAYS[i] + RAYS[i + 1]) * 0.5 - 0.09
			rim.append(root + dir.rotated(a2) * (long * r2 + wave) + drag)
	var whole := PackedVector2Array([root - dir * 6.0 + dir.orthogonal() * -5.0])
	whole.append_array(rim)
	whole.append(root - dir * 6.0 + dir.orthogonal() * 5.0)
	var inner := PackedVector2Array([root])
	inner.append_array(middle)
	if not _simple(rim, root):
		return
	Ink.shape(c, whole, hot(RED, white), 4.0, cut)
	Ink.shape(c, inner, hot(RED_DARK, white), 0.0, cut)
	for i in many:
		Ink.stroke(c, PackedVector2Array([root, middle[i], rim[i * 2].lerp(middle[i], 0.12)]), hot(RED_LIT if i % 2 == 0 else RED_DARK, white), 1.8, cut)
	# the false eye that river bass carry at the root of the tail
	var eye := root + dir * 13.0 + drag * 0.08
	if eye.y < cut - 6.0:
		c.draw_circle(eye, 8.5, Ink.LINE)
		c.draw_circle(eye, 7.0, hot(GOLD, white))
		c.draw_circle(eye, 4.6, Ink.LINE)
		c.draw_circle(eye + Vector2(-1.5, -1.8), 1.5, PEARL)

## Does the fan open in one direction, seen from its root? A folded one could cross itself.
static func _simple(rim: PackedVector2Array, root: Vector2) -> bool:
	var before := rim[0] - root
	for i in range(1, rim.size()):
		var now := rim[i] - root
		if before.cross(now) <= 0.0:
			return false
		before = now
	return true

# ---------------------------------------------------------------- chest and arms

static func _chest(c: CanvasItem, x: Transform2D, q: Dictionary) -> void:
	var cut: float = q.cut
	var white: float = q.white
	var yoke: PackedVector2Array = x * (q.bank.yoke as PackedVector2Array)
	Ink.shape(c, yoke, hot(SKIN, white), 3.2, cut)
	if x.origin.y > cut:
		return
	Ink.shape(c, x * PackedVector2Array([Vector2(-27, 6), Vector2(-20, 1), Vector2(-9, -1), Vector2(-4, 4), Vector2(-9, 12), Vector2(-20, 15)]), hot(SKIN_LIT, white), 0.0, cut)
	Ink.stroke(c, x * PackedVector2Array([Vector2(-16, 5), Vector2(-9, 7.5), Vector2(-3, 7)]), hot(SKIN_DARK, white), 1.6, cut)
	Ink.stroke(c, x * PackedVector2Array([Vector2(17, 3.5), Vector2(11, 6.5), Vector2(6, 7)]), hot(SKIN_DARK, white), 1.6, cut)
	# upper edge of the scales: a red and a pale cord
	var hem := x * PackedVector2Array([Vector2(-27, 17), Vector2(-18, 25), Vector2(-7, 27), Vector2(3, 23), Vector2(11, 26), Vector2(20, 23), Vector2(27, 14)])
	Ink.stroke(c, hem, Ink.LINE, 6.0, cut)
	Ink.stroke(c, hem, hot(RED, white), 3.0, cut)

const HAND := [[-0.62, 12.0], [-0.24, 16.5], [0.02, 18.0], [0.28, 16.0], [0.95, 10.5]]   # angle and length of each finger, the thumb last

static func _arm(c: CanvasItem, from: Vector2, to: Vector2, wrist: Vector2, way: float, q: Dictionary, far: bool) -> void:
	var cut: float = q.cut
	var white: float = q.white
	var reach := to - from
	if reach.length() > 88.0:
		to = from + reach.normalized() * 88.0
	var elbow := Ink.joint(from, to, 46.0, 43.0, -way)
	var line := PackedVector2Array([from, from.lerp(elbow, 0.5), from.lerp(elbow, 0.84).lerp(elbow.lerp(to, 0.16), 0.3), from.lerp(elbow, 0.84).lerp(elbow.lerp(to, 0.16), 0.75), elbow.lerp(to, 0.45), elbow.lerp(to, 0.8), to])
	var r := PackedFloat32Array([10.0, 8.6, 7.4, 7.6, 7.6, 5.8, 5.0])
	var e := Ink.edges(line, r)
	var col := hot(SKIN.darkened(0.22) if far else SKIN, white)
	var lit := hot(SKIN if far else SKIN_LIT, white)
	var upper := (e[0][1] - line[1]).dot(Vector2(-0.55, -0.83)) > 0.0
	var a := PackedColorArray()
	var b := PackedColorArray()
	for i in line.size():
		a.append(lit if upper else col)
		b.append(col if upper else lit)
	if from.y < cut:
		c.draw_circle(from, 11.6, Ink.LINE)
	Ink.stroke_runs(c, e[0], Ink.LINE, 6.0, cut)
	Ink.stroke_runs(c, e[1], Ink.LINE, 6.0, cut)
	# a small fin on the forearm
	var fore := (to - elbow).normalized()
	var out := fore.orthogonal() * way
	var fin := PackedVector2Array([elbow.lerp(to, 0.05) + out * 5.0, elbow - fore * 9.0 + out * 17.0, elbow.lerp(to, 0.3) + out * 13.0, elbow.lerp(to, 0.36) + out * 17.5, elbow.lerp(to, 0.75) + out * 8.0, elbow.lerp(to, 0.82) + out * 3.0])
	Ink.shape(c, fin, hot(RED_DARK if far else RED, white), 2.6, cut)
	if from.y < cut:
		c.draw_circle(from, 9.8, col if far or not upper else lit.lerp(col, 0.5))
	Ink.strip(c, e[0], e[1], a, b, cut)
	_hand(c, to, fore, wrist, way, q, far)

static func _hand(c: CanvasItem, at: Vector2, fore: Vector2, wrist: Vector2, way: float, q: Dictionary, far: bool) -> void:
	var cut: float = q.cut
	if at.y > cut + 8.0:
		return
	var white: float = q.white
	var col := hot(SKIN.darkened(0.15) if far else SKIN_LIT.lerp(SKIN, 0.35), white)
	var dir := Vector2(cos(wrist.x) * way, -sin(wrist.x))
	var side := dir.orthogonal() * way
	var palm := at + dir * 7.0
	var tips := []
	for f in HAND:
		var a: float = f[0] * lerpf(0.35, 1.25, wrist.y) * way
		var ray := dir.rotated(a)
		var knuckle := palm + ray * 5.0
		var bend := dir.rotated(a * 0.4 + (0.5 - 0.5 * wrist.y) * way)
		tips.append(PackedVector2Array([palm, knuckle, knuckle + ray * f[1] * 0.45, knuckle + (ray * 0.55 + bend * 0.45) * f[1]]))
	for t: PackedVector2Array in tips:
		Ink.stroke(c, t, Ink.LINE, 7.6, cut)
		if t[3].y < cut:
			c.draw_circle(t[3], 3.6, Ink.LINE)
	if palm.y < cut:
		c.draw_circle(palm, 8.8, Ink.LINE)
	# the web between the fingers
	for i in 3:
		var web := PackedVector2Array([palm, tips[i][2], tips[i + 1][2]])
		Ink.shape(c, web, hot(Color("2f8f86"), white), 0.0, cut)
	for t: PackedVector2Array in tips:
		Ink.stroke(c, t, col, 4.6, cut)
		if t[3].y < cut:
			c.draw_circle(t[3], 2.2, col)
	if palm.y < cut:
		c.draw_circle(palm, 6.6, col)

# ---------------------------------------------------------------- head

static func _head(c: CanvasItem, p: PackedVector2Array, late: Array, q: Dictionary, x: Transform2D, base: Vector2, way: float) -> void:
	var cut: float = q.cut
	var white: float = q.white
	var bank: Dictionary = q.bank
	var skin := hot(SKIN, white)
	var dark := hot(SKIN_DARK, white)
	# neck
	var jaw := x * Vector2(-1, 14)
	var n := (jaw - base).orthogonal().normalized()
	var tube := PackedVector2Array([base + n * 8.5, jaw + n * 7.5, jaw - n * 7.5, base - n * 8.5])
	Ink.shape(c, tube, hot(SKIN.lerp(SKIN_DARK, 0.55), white), 0.0, cut)
	Ink.stroke_runs(c, PackedVector2Array([tube[0], tube[1]]), Ink.LINE, 3.0, cut)
	Ink.stroke_runs(c, PackedVector2Array([tube[3], tube[2]]), Ink.LINE, 3.0, cut)
	# necklace of river pearls
	for i in 6:
		var u := i / 5.0
		var at := (base + n * 9.5 * way).lerp(base - n * 9.5 * way, u) - (jaw - base).normalized() * (sin(u * PI) * 6.0 - 3.0)
		if at.y < cut:
			c.draw_circle(at, 3.4, Ink.LINE)
			c.draw_circle(at, 2.2, hot(PEARL, white))
	var face: PackedVector2Array = x * (bank.face as PackedVector2Array)
	Ink.shape(c, face, skin, 3.2, cut)
	Ink.shape(c, x * (bank.cheek as PackedVector2Array), hot(SKIN.lerp(SKIN_DARK, 0.42), white), 0.0, cut)
	Ink.shape(c, x * PackedVector2Array([Vector2(-12, -14), Vector2(0, -20), Vector2(9, -18), Vector2(12, -10), Vector2(9, 2), Vector2(10, 7), Vector2(2, 8), Vector2(-7, 7), Vector2(-12, 1)]), hot(SKIN_LIT, white), 0.0, cut)
	if head_shows(x.origin, cut):
		_face(c, p, q, x, dark)
	Ink.shape(c, x * (bank.cap as PackedVector2Array), hot(HAIR_ROOT, white), 3.0, cut)
	Ink.stroke(c, x * PackedVector2Array([Vector2(-16, -14), Vector2(-10, -24), Vector2(0, -29), Vector2(9, -28)]), hot(HAIR_TIP, white), 2.2, cut)
	Ink.stroke(c, x * PackedVector2Array([Vector2(4, -23), Vector2(12, -21), Vector2(18, -15)]), hot(HAIR_MID.lightened(0.2), white), 1.6, cut)
	_front_locks(c, p, late, q, x, way)
	_lily(c, x * Vector2(-13, -20), x, q, p)

static func head_shows(at: Vector2, cut: float) -> bool:
	return at.y + 16.0 < cut

static func _face(c: CanvasItem, p: PackedVector2Array, q: Dictionary, x: Transform2D, dark: Color) -> void:
	var white: float = q.white
	var open := clampf(p[EYE].x, 0.0, 1.2)
	var frown := p[EYE].y
	var sing := clampf(p[MOUTH].x, 0.0, 1.2)
	var scale := x.x.length()
	# eyes: near one, far one
	for i in 2:
		var at := Vector2(-0.5, -2.0) if i == 0 else Vector2(13.2, -2.4)
		var w := 7.0 if i == 0 else 4.9
		var lid := PackedVector2Array([at + Vector2(-w - 2.4, -3.0), at + Vector2(-w * 0.9, -1.2), at + Vector2(-w * 0.2, -5.6 * open + 1.6 * (1.0 - open)), at + Vector2(w * 0.55, -3.6 * open + 1.2 * (1.0 - open)), at + Vector2(w, 0.6)])
		if open > 0.15:
			var white_of := PackedVector2Array([lid[1], lid[2], lid[3], lid[4], at + Vector2(w * 0.2, 2.9), at + Vector2(-w * 0.55, 1.9)])
			Ink.shape(c, x * white_of, PEARL, 0.0)
			var pupil := x * (at + Vector2(1.0 if i == 0 else 0.6, -0.9))
			c.draw_circle(pupil, 3.3, Color("3b2a18") if q.phase < 3 else Color("0d5f63"))
			c.draw_circle(pupil, 2.4, Color("e0a52c") if q.phase < 3 else HAIR_GLOW)
			c.draw_circle(pupil, 1.3, Ink.LINE)
			c.draw_circle(pupil + Vector2(-1.0, -1.2), 0.8, Color.WHITE)
		c.draw_polyline(x * lid, Ink.LINE, 2.6, true)
		if open <= 0.3:
			for k in 3:
				var foot := lid[1 + k].lerp(lid[2 + k], 0.5)
				c.draw_line(x * foot, x * (foot + Vector2(-1.6 + k * 0.9, 2.8)), Ink.LINE, 1.2, true)
		var b := at + Vector2(0, -9.5 + 2.0 * frown)
		c.draw_polyline(x * PackedVector2Array([b + Vector2(-w - 1.0, 1.0 - 1.6 * frown), b + Vector2(-w * 0.2, -2.0), b + Vector2(w * 0.95, 0.4 + 2.4 * frown)] if i == 0 else [b + Vector2(-w * 0.8, 0.4 + 2.4 * frown), b + Vector2(0, -1.6), b + Vector2(w * 0.95, 0.8 - frown)]), Ink.LINE, 2.8, true)
	# nose
	c.draw_polyline(x * PackedVector2Array([Vector2(9.5, 1), Vector2(12.6, 7.4), Vector2(11.4, 9.4), Vector2(8.2, 9.2)]), dark, 1.7, true)
	# mouth
	var m := Vector2(7.6, 15.4)
	var h := 1.0 + 5.0 * sing
	var wide := 6.6 - 1.6 * sing
	Ink.shape(c, x * PackedVector2Array([m + Vector2(-wide, -0.4), m + Vector2(-1.8, -2.6 - 0.35 * h), m + Vector2(0.6, -1.8 - 0.3 * h), m + Vector2(2.6, -2.6 - 0.3 * h), m + Vector2(wide * 0.82, -0.4),
		m + Vector2(2.6, 2.4 + h), m + Vector2(-1.6, 2.7 + h)]), hot(LIPS, white), 1.2)
	if sing > 0.12:
		Ink.shape(c, x * PackedVector2Array([m + Vector2(-wide * 0.62, 0.1), m + Vector2(0, -0.32 * h - 0.6), m + Vector2(wide * 0.5, 0.1), m + Vector2(1.6, h), m + Vector2(-1.4, h)]), Color("3a0f22"), 0.0)
	else:
		c.draw_polyline(x * PackedVector2Array([m + Vector2(-wide, -0.4), m + Vector2(-1.5, 0.5), m + Vector2(0.6, 0.0), m + Vector2(2.4, 0.5), m + Vector2(wide * 0.82, -0.5)]), Ink.LINE, 1.3, true)
	# a few scales on the cheekbone
	for i in 4:
		var at := Vector2(-10.5 + i * 3.3, 7.4 + (i % 2) * 2.6 - i * 0.4)
		c.draw_arc(x * at, 1.9 * scale, 0.2, PI - 0.2, 5, hot(Color("7fe0c0"), white), 1.4, true)

static func _front_locks(c: CanvasItem, p: PackedVector2Array, late: Array, q: Dictionary, x: Transform2D, way: float) -> void:
	var cut: float = q.cut
	var white: float = q.white
	for i in 2:
		var line := lock(late, q, Vector2(-15, 2) if i == 0 else Vector2(20, -9), 262.0 if i == 0 else 292.0, 92.0 if i == 0 else 62.0, 2.0 + i * 2.6, x, way, 250.0 if i == 0 else 330.0)
		line = Ink.thread(line, 2)
		var n := line.size()
		var r := PackedFloat32Array()
		var cols := PackedColorArray()
		for j in n:
			var u := float(j) / (n - 1)
			r.append((6.4 if i == 0 else 4.6) * (0.7 + 0.8 * u) * pow(1.0 - u, 0.6) + 0.4)
			cols.append(hot(HAIR_ROOT.lerp(HAIR_MID, u).lerp(HAIR_TIP, maxf(u * 1.6 - 0.6, 0.0)), white))
		var e := Ink.edges(line, r)
		Ink.stroke(c, e[0], Ink.LINE, 4.4, cut)
		Ink.stroke(c, e[1], Ink.LINE, 4.4, cut)
		Ink.strip(c, e[0], e[1], cols, cols, cut)

const LILY := [[Color("fffaf2"), Color("ffd3df")], [Color("ffc0d4"), Color("f2799f")], [Color("f0507a"), Color("a81e50")]]

## The water lily of the great river: white on its first night, pink on the second, dark red at the end.
static func _lily(c: CanvasItem, at: Vector2, x: Transform2D, q: Dictionary, p: PackedVector2Array) -> void:
	if at.y > float(q.cut):
		return
	var white: float = q.white
	var pair: Array = LILY[clampi(q.phase - 1, 0, 2)]
	var open: float = q.get("lily", 1.0)
	var petal: PackedVector2Array = q.bank.petal
	var lean := x.x.angle() if x.x.x >= 0.0 else x.x.angle() + PI
	for ring in 2:
		var many := 8 if ring == 0 else 6
		var size := 1.0 if ring == 0 else 0.68
		for i in many:
			var a := TAU * (i + 0.5 * ring) / many
			var long := (0.62 + 0.38 * absf(sin(a * 0.5 + 0.8))) * size * lerpf(0.45, 1.0, open)
			var m := Transform2D(a + lean, Vector2(size * lerpf(0.6, 1.0, open), long), 0.0, at)
			Ink.shape(c, m * petal, hot(pair[1] if (i + ring) % 2 == 0 else pair[0], white), 1.7)
	c.draw_circle(at, 4.6, Ink.LINE)
	c.draw_circle(at, 3.6, hot(GOLD, white))
