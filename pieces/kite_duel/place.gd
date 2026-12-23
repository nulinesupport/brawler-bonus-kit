extends RefCounted
## The place: a flat roof high on the hill, the old arches and the yellow tram far below, the bay and the Sugarloaf behind.
## Painted once from constants as rows two pixels high (like the streets of the game), kept in arrays, then drawn with few orders.
## Nothing here belongs to the state: the same numbers always paint the same picture.
const INK := Color("1b1020")
const ROW := 2.0
const WALL_TOP := 388.0
const FLOOR_TOP := 424.0

const LEAF := [Color("173851"), Color("22495a"), Color("4c6a40"), Color("86903f"), Color("bdb04a")]
const FAR_LEAF := [Color("235a7d"), Color("2c6f8b"), Color("3f8a92"), Color("6fa58f")]
const PINK := [Color("660b61"), Color("b2097d"), Color("eb0e93"), Color("f766b4")]
const WALLS := [[Color("fbd88f"), Color("c08f63")], [Color("f7c9a4"), Color("a8748a")], [Color("f3b0a4"), Color("9b6484")],
	[Color("e4e0ee"), Color("8f8ab4")], [Color("9fd8cf"), Color("5b8fa0")], [Color("f0a14f"), Color("a8584f")]]

var far := [PackedVector2Array(), PackedColorArray()]
var near := [PackedVector2Array(), PackedColorArray()]
var hills := [PackedVector2Array(), PackedColorArray()]
var clouds := []        # each: points, then one list of colours per step of the evening
var ready_now := false

# ---------------------------------------------------------------- the brush: rows

static func dice(n: int) -> float:
	var v := (n * 374761393 + 668265263) & 0x7fffffff
	v = ((v ^ (v >> 13)) * 1274126177) & 0x7fffffff
	return float((v ^ (v >> 16)) % 10007) / 10006.0

func _row(to: Array, x0: float, x1: float, y: float, col: Color) -> void:
	if x1 - x0 < 0.5:
		return
	to[0].append(Vector2(x0, y + 1.0))
	to[0].append(Vector2(x1, y + 1.0))
	to[1].append(col)

func _rect(to: Array, x: float, y: float, w: float, h: float, col: Color) -> void:
	var at := y
	while at < y + h - 0.5:
		_row(to, x, x + w, at, col)
		at += ROW

## Fills an outline, row by row. rough = how much the edge is eaten.
func _fill(to: Array, p: PackedVector2Array, col: Color, rough := 0.0, seed_n := 0) -> void:
	var low := INF
	var high := -INF
	for q in p:
		low = minf(low, q.y)
		high = maxf(high, q.y)
	var y := floorf(low / ROW) * ROW
	var n := p.size()
	while y < high:
		var cuts := PackedFloat32Array()
		var at := y + 1.0
		for i in n:
			var a := p[i]
			var b := p[(i + 1) % n]
			if (a.y <= at) != (b.y <= at):
				cuts.append(a.x + (b.x - a.x) * (at - a.y) / (b.y - a.y))
		cuts.sort()
		for i in cuts.size() / 2:
			var e0 := rough * dice(seed_n + int(y) * 7 + i)
			var e1 := rough * dice(seed_n + int(y) * 13 + i + 5)
			_row(to, cuts[i * 2] + e0, cuts[i * 2 + 1] - e1, y, col)
		y += ROW

## A mass of round lumps (leaves, cloud, flowers): each tone is [shift, size, colour]. floor_y cuts it flat.
func _mass(to: Array, lumps: Array, tones: Array, rough: float, seed_n: int, floor_y := INF) -> void:
	for tone in tones:
		var low := INF
		var high := -INF
		for l in lumps:
			low = minf(low, l.y + tone[0].y * l.z - l.z * tone[1])
			high = maxf(high, l.y + tone[0].y * l.z + l.z * tone[1])
		var y := floorf(low / ROW) * ROW
		high = minf(high, floor_y)
		while y < high:
			var parts := []
			for l in lumps:
				var r: float = l.z * tone[1]
				var dy: float = y + 1.0 - (l.y + tone[0].y * l.z)
				if absf(dy) < r:
					var half := sqrt(r * r - dy * dy)
					var x: float = l.x + tone[0].x * l.z
					var k := seed_n + int(y) * 11 + int(l.x)
					parts.append(Vector2(x - half + rough * dice(k), x + half - rough * dice(k + 3)))
			parts.sort_custom(func(a, b): return a.x < b.x)
			var open := Vector2.ZERO
			var has := false
			for part in parts:
				if part.y <= part.x:
					continue
				if not has:
					open = part
					has = true
				elif part.x <= open.y:
					open.y = maxf(open.y, part.y)
				else:
					_row(to, open.x, open.y, y, tone[2])
					open = part
			if has:
				_row(to, open.x, open.y, y, tone[2])
			y += ROW

# ---------------------------------------------------------------- the painting

func paint() -> void:
	if ready_now:
		return
	ready_now = true
	_paint_clouds()
	_paint_far()
	_paint_hills()
	_paint_roof()

func _paint_clouds() -> void:
	var tones := [[Vector2(0, 0), 1.0, Color("7fb6fb")], [Vector2(-0.06, -0.12), 0.92, Color("a9c8f6")], [Vector2(-0.16, -0.3), 0.7, Color("f3dfe2")], [Vector2(-0.22, -0.42), 0.46, Color("fff1e6")]]
	for k in 5:
		var to := [PackedVector2Array(), PackedColorArray()]
		var lumps := []
		var wide: float = [190.0, 150.0, 100.0, 230.0, 80.0][k]
		var many: int = [9, 8, 5, 11, 4][k]
		for i in many:
			var u := (i + 0.5) / many
			var tall := sin(u * PI)
			lumps.append(Vector3(wide * (u - 0.5) + 10.0 * dice(k * 50 + i), -wide * 0.13 * tall * (0.5 + dice(k * 31 + i)), wide * (0.07 + 0.09 * tall * (0.5 + 0.5 * dice(k * 17 + i)))))
		_mass(to, lumps, tones, 3.0, k * 100, wide * 0.05)
		for i in 4:   # torn wisps under it
			var x := wide * (dice(k * 9 + i) - 0.5) * 1.2
			_row(to, x - 14.0 - 22.0 * dice(k + i), x + 22.0, wide * 0.05 + 2.0 + i * 2.0, Color("7fb6fb"))
		var steps := [to[1]]
		for e in range(1, 9):
			var other := PackedColorArray()
			for col in to[1]:
				other.append(col.lerp(Color(1.0, 0.42 + 0.5 * col.r, 0.34 + 0.44 * col.r), e / 8.0 * 0.85))
			steps.append(other)
		clouds.append([to[0], steps])

func _paint_far() -> void:
	# the bay
	_rect(far, 300, 316, 380, 34, Color("4a9be6"))
	for i in 34:
		var y := 318.0 + 2.0 * int(dice(i) * 14)
		var x := 310.0 + 340.0 * dice(i + 60)
		_row(far, x, x + 8.0 + 22.0 * dice(i + 90), y, Color("9ad4fb") if i % 3 else Color("e6f3f6"))
	# mountains on the other side, blue with distance
	_fill(far, PackedVector2Array([Vector2(290, 326), Vector2(330, 304), Vector2(372, 312), Vector2(410, 296), Vector2(450, 306), Vector2(640, 300), Vector2(700, 312), Vector2(740, 326)]), Color("6aa3dc"), 3.0, 1)
	# Sugarloaf and its small brother
	var loaf := PackedVector2Array([Vector2(486, 324), Vector2(490, 296), Vector2(498, 264), Vector2(508, 240), Vector2(520, 226), Vector2(534, 221), Vector2(549, 227), Vector2(562, 243), Vector2(574, 266), Vector2(586, 290), Vector2(604, 312), Vector2(612, 324)])
	_fill(far, loaf, Color("6f6f9f"), 2.0, 5)
	_fill(far, PackedVector2Array([Vector2(490, 320), Vector2(495, 290), Vector2(503, 262), Vector2(512, 242), Vector2(522, 230), Vector2(534, 224), Vector2(538, 236), Vector2(530, 258), Vector2(534, 284), Vector2(526, 304), Vector2(530, 320)]), Color("a58aa5"), 6.0, 6)
	_fill(far, PackedVector2Array([Vector2(494, 308), Vector2(500, 276), Vector2(510, 248), Vector2(519, 238), Vector2(516, 262), Vector2(511, 288), Vector2(508, 310)]), Color("d0a894"), 5.0, 7)
	for i in 6:   # cracks of the rock
		var x := 520.0 + i * 11.0
		_fill(far, PackedVector2Array([Vector2(x, 244 + i * 7), Vector2(x + 3, 243 + i * 7), Vector2(x + 7, 290 + i * 4), Vector2(x + 4, 292 + i * 4)]), Color("565c8c"), 1.0, i)
	_fill(far, PackedVector2Array([Vector2(516, 230), Vector2(526, 222), Vector2(540, 220), Vector2(552, 228), Vector2(546, 233), Vector2(530, 229)]), FAR_LEAF[2], 3.0, 9)
	_fill(far, PackedVector2Array([Vector2(404, 326), Vector2(414, 306), Vector2(430, 294), Vector2(448, 291), Vector2(466, 299), Vector2(480, 312), Vector2(496, 326)]), Color("5f7ba6"), 3.0, 8)
	_fill(far, PackedVector2Array([Vector2(408, 325), Vector2(418, 306), Vector2(432, 297), Vector2(446, 295), Vector2(440, 308), Vector2(430, 325)]), FAR_LEAF[3], 6.0, 8)
	var line := []
	for i in 16:
		line.append(Vector3(396 + i * 15, 326 - 3.0 * dice(i + 5), 5 + 4 * dice(i)))
	_mass(far, line, [[Vector2.ZERO, 1.0, FAR_LEAF[1]], [Vector2(-0.2, -0.3), 0.6, FAR_LEAF[2]]], 2.0, 3, 332.0)
	# the peak on the left, with the white statue, as in the street below
	_fill(far, PackedVector2Array([Vector2(120, 330), Vector2(150, 284), Vector2(176, 252), Vector2(196, 232), Vector2(214, 226), Vector2(232, 231), Vector2(250, 250), Vector2(276, 274), Vector2(310, 292), Vector2(350, 312), Vector2(376, 328)]), Color("4d7ba0"), 3.0, 12)
	_fill(far, PackedVector2Array([Vector2(176, 292), Vector2(188, 254), Vector2(200, 238), Vector2(216, 234), Vector2(230, 240), Vector2(238, 268), Vector2(234, 292)]), Color("a07b96"), 5.0, 14)
	for i in 5:
		_fill(far, PackedVector2Array([Vector2(190 + i * 9, 246 + 4 * dice(i)), Vector2(195 + i * 9, 243), Vector2(193 + i * 9, 288), Vector2(188 + i * 9, 284)]), Color("d0a08e") if i % 2 == 0 else Color("77618c"), 2.0, 20 + i)
	for y in 9:
		_row(far, 212.0 if y != 2 else 206.0, 216.0 if y != 2 else 222.0, 208.0 + y * 2.0, Color("fdf6ee"))

func _hill(top: Array, seed_n: int, from_x: float, to_x: float) -> void:
	# lumps of trees from far to near: each row nearer, larger and warmer
	var bottom := 392.0
	for band in 7:
		var v := band / 6.0
		var i := 0
		var x := from_x
		while x < to_x:
			var y0 := _height(top, x)
			var y := lerpf(y0, bottom, v * 0.95) + 7.0 * dice(seed_n + band * 40 + i)
			var r := lerpf(9.0, 15.0, v) * (0.8 + 0.5 * dice(seed_n + band * 77 + i))
			var d := dice(seed_n + band * 13 + i * 3)
			var lumps := [Vector3(x, y, r), Vector3(x - r * 0.8, y + r * 0.35, r * 0.7), Vector3(x + r * 0.8, y + r * 0.3, r * 0.75)]
			_mass(hills, lumps, [[Vector2(0, 0.25), 1.05, LEAF[0]], [Vector2(-0.05, 0.0), 0.95, LEAF[1]], [Vector2(-0.18, -0.2), 0.74, LEAF[2]],
				[Vector2(-0.3, -0.42), 0.36 + 0.14 * d, LEAF[3] if d < 0.72 else LEAF[4]]], 3.0, seed_n + i * 7)
			x += r * 2.1
			i += 1
		for h in HOUSES:
			if h[4] == band and h[0] >= from_x - 20.0 and h[0] <= to_x:
				_house(h[0], h[1], h[2], h[3], h[5])

static func _height(top: Array, x: float) -> float:
	for i in top.size() - 1:
		if x <= top[i + 1].x:
			return lerpf(top[i].y, top[i + 1].y, clampf((x - top[i].x) / (top[i + 1].x - top[i].x), 0.0, 1.0))
	return top[-1].y

## x, y of the ground, wide, tall, band, colours
const HOUSES := [[38.0, 304.0, 34.0, 20.0, 1, 1], [150.0, 326.0, 32.0, 18.0, 1, 0], [96.0, 322.0, 40.0, 24.0, 2, 3], [206.0, 338.0, 36.0, 20.0, 2, 2],
	[20.0, 346.0, 40.0, 24.0, 3, 5], [168.0, 354.0, 44.0, 24.0, 4, 1], [252.0, 360.0, 36.0, 20.0, 3, 0], [70.0, 366.0, 46.0, 26.0, 4, 2], [216.0, 384.0, 44.0, 26.0, 5, 4], [120.0, 390.0, 44.0, 26.0, 5, 0],
	[884.0, 300.0, 36.0, 20.0, 1, 0], [806.0, 314.0, 34.0, 20.0, 1, 2], [752.0, 334.0, 36.0, 20.0, 2, 1], [848.0, 332.0, 42.0, 24.0, 2, 3], [918.0, 342.0, 40.0, 26.0, 3, 1],
	[706.0, 356.0, 38.0, 20.0, 3, 0], [796.0, 358.0, 44.0, 24.0, 4, 5], [736.0, 384.0, 44.0, 26.0, 5, 2], [866.0, 376.0, 46.0, 28.0, 5, 0]]

func _house(x: float, y: float, w: float, h: float, tone: int) -> void:
	var lit: Color = WALLS[tone][0]
	var dark: Color = WALLS[tone][1]
	var turn := floorf(w * 0.58)
	_rect(hills, x - 2, y - h - 2, w + 4, h + 2, Color("4a3355"))
	_rect(hills, x, y - h, turn, h, lit)
	_rect(hills, x + turn, y - h, w - turn, h, dark)
	_rect(hills, x, y - 4, turn, 4, lit.lerp(dark, 0.45))
	var roof := h * 0.42
	_fill(hills, PackedVector2Array([Vector2(x - 5, y - h + 2), Vector2(x + 5, y - h - roof - 2), Vector2(x + w - 7, y - h - roof - 2), Vector2(x + w + 5, y - h + 2)]), Color("6d2f4a"))
	_fill(hills, PackedVector2Array([Vector2(x - 3, y - h), Vector2(x + 6, y - h - roof), Vector2(x + turn - 2, y - h - roof), Vector2(x + turn + 3, y - h)]), Color("ef6b4a"))
	_fill(hills, PackedVector2Array([Vector2(x + turn + 3, y - h), Vector2(x + turn - 1, y - h - roof), Vector2(x + w - 8, y - h - roof), Vector2(x + w + 3, y - h)]), Color("b8444f"))
	_row(hills, x + 6, x + turn - 3, y - h - roof, Color("ffa06a"))
	for i in int(turn / 9.0):
		_rect(hills, x + 4 + i * 9, y - h + 6, 4, 6, Color("1c3c5a"))
		_row(hills, x + 4 + i * 9, x + 8 + i * 9, y - h + 4, Color("fff0d8"))
		if h > 22.0 and i % 2 == 0:
			_rect(hills, x + 4 + i * 9, y - h + 16, 4, 4, Color("1c3c5a"))
	_rect(hills, x + turn + 5, y - h + 6, 4, 6, Color("152a47"))
	if tone % 2 == 0:   # the blue tank on the roof
		_rect(hills, x + 9, y - h - roof - 8, 10, 8, Color("2a62b8"))
		_rect(hills, x + 9, y - h - roof - 8, 4, 8, Color("5b9be8"))
		_row(hills, x + 8, x + 20, y - h - roof - 10, Color("1d3f80"))

const ARCH_TOP := 342.0

func _paint_hills() -> void:
	# the valley: tree tops, then the white arches with the rail for the tram
	var low := []
	for i in 26:
		low.append(Vector3(290 + i * 16, 347 + 5 * dice(i + 2), 9 + 5 * dice(i + 7)))
	_mass(far, low, [[Vector2(0, 0.2), 1.05, LEAF[0]], [Vector2.ZERO, 0.95, LEAF[1]], [Vector2(-0.2, -0.3), 0.6, LEAF[2]], [Vector2(-0.3, -0.5), 0.3, LEAF[3]]], 3.0, 40)
	_rect(far, 280, 352, 420, 40, LEAF[1])
	_rect(far, 280, ARCH_TOP - 2, 420, 2, Color("684b76"))
	_rect(far, 280, ARCH_TOP, 420, 4, Color("fff0d8"))
	_rect(far, 280, ARCH_TOP + 4, 420, 2, Color("ba96b6"))
	var y := ARCH_TOP + 6.0
	while y < 392.0:
		for i in 13:
			var x := 282.0 + i * 34.0
			var gap := 11.0 if y > ARCH_TOP + 20.0 else sqrt(maxf(121.0 - pow(ARCH_TOP + 20.0 - y, 2.0), 0.0))
			_row(far, x - 17.0 + gap, x + 17.0 - gap + 1.0, y, Color("fcd3b7") if dice(i * 9 + int(y)) > 0.12 else Color("e0a490"))
			_row(far, x + 13.0 - gap, x + 17.0 - gap + 1.0, y, Color("a47e99"))
		y += ROW
	_hill([Vector2(-20, 262), Vector2(60, 272), Vector2(140, 296), Vector2(220, 316), Vector2(290, 340), Vector2(330, 366)], 100, -12.0, 316.0)
	_hill([Vector2(650, 366), Vector2(690, 336), Vector2(770, 306), Vector2(850, 284), Vector2(980, 258)], 300, 664.0, 972.0)

func _paint_roof() -> void:
	# the wall of hollow bricks at the edge of the roof
	_rect(near, 0, WALL_TOP - 8, 960, 2, INK)
	_rect(near, 0, WALL_TOP - 6, 960, 4, Color("fcd9c0"))
	_rect(near, 0, WALL_TOP - 2, 960, 4, Color("d7a9a6"))
	_rect(near, 0, WALL_TOP + 2, 960, FLOOR_TOP - WALL_TOP - 2, Color("6b3f5c"))
	for line in 3:
		var y := WALL_TOP + 4.0 + line * 10.0
		for i in 50:
			var x := i * 21.0 - (10.0 if line % 2 else 0.0)
			var d := dice(line * 70 + i)
			var col := Color("c06a5c").lerp(Color("a5546a"), d)
			_rect(near, x, y, 19, 8, col)
			_row(near, x, x + 19, y, col.lightened(0.24))
			_row(near, x, x + 19, y + 4, col.darkened(0.2))
	for i in 9:   # old plaster still holds in places
		var x := 40.0 + i * 108.0 + 40.0 * dice(i)
		_fill(near, PackedVector2Array([Vector2(x, WALL_TOP + 2), Vector2(x + 50, WALL_TOP + 2), Vector2(x + 44, WALL_TOP + 14), Vector2(x + 26, WALL_TOP + 18 + 8 * dice(i + 3)), Vector2(x + 8, WALL_TOP + 12)]), Color("dcb0b4"), 5.0, i * 9)
	_rect(near, 0, FLOOR_TOP - 4, 960, 4, Color("4a2f50"))
	# the floor: warm grey violet slab, brushed, with joints that go to the horizon
	_rect(near, 0, FLOOR_TOP, 960, 8, Color("7d5583"))
	for i in 7:
		_rect(near, 0, FLOOR_TOP + 8 + i * 16, 960, 16, Color("8a5c86").lerp(Color("a56c8c"), i / 6.0))
	for i in 150:
		var y := FLOOR_TOP + 8.0 + 2.0 * int(54 * dice(i + 400))
		var x := 960.0 * dice(i + 700)
		_row(near, x, x + 12.0 + 46.0 * dice(i + 900), y, Color("b57a96") if i % 2 else Color("7f5681"))
	for k in 2:
		var y: float = [448.0, 496.0][k]
		_rect(near, 0, y, 960, 2, Color("6d4875"))
		_rect(near, 0, y + 2, 960, 2, Color("c08aa0"))
	for i in 7:
		var top := 480.0 + (i - 3) * 150.0
		var foot := 480.0 + (i - 3) * 204.0
		_fill(near, PackedVector2Array([Vector2(top, FLOOR_TOP), Vector2(top + 2, FLOOR_TOP), Vector2(foot + 3, 540), Vector2(foot, 540)]), Color("6d4875"))
	for i in 3:   # cracks
		var x: float = [250.0, 610.0, 760.0][i]
		var y: float = [470.0, 512.0, 460.0][i]
		_fill(near, PackedVector2Array([Vector2(x, y), Vector2(x + 14, y + 6), Vector2(x + 34, y + 4), Vector2(x + 52, y + 12), Vector2(x + 34, y + 7), Vector2(x + 13, y + 9)]), Color("5a3a66"))
	# flowers climb over the wall in the two corners
	for side in 2:
		for i in 24:
			var u := dice(side * 100 + i)
			var x := (150.0 * u * u - 12.0) if side == 0 else 972.0 - 130.0 * u * u
			var y := WALL_TOP - 14.0 + 40.0 * dice(side * 60 + i + 9) * (1.0 - 0.6 * u)
			var r := 9.0 + 7.0 * dice(i + side * 41)
			var leaf := i % 5 == 0
			var tone: Array = [[Vector2(0.1, 0.2), 1.05, LEAF[0] if leaf else PINK[0]], [Vector2.ZERO, 0.88, LEAF[2] if leaf else PINK[1]], [Vector2(-0.2, -0.2), 0.62, LEAF[3] if leaf else PINK[2]], [Vector2(-0.4, -0.4), 0.26, LEAF[4] if leaf else PINK[3]]]
			_mass(near, [Vector3(x, y, r), Vector3(x + r * 0.8, y + r * 0.5, r * 0.7), Vector3(x - r * 0.7, y + r * 0.6, r * 0.6)], tone, 4.0, i * 3)

# ---------------------------------------------------------------- drawing

## t = ticks, wind = -1..1 (what the air does now), evening = 0..1
func draw(c: CanvasItem, t: float, evening: float, drift: float) -> void:
	paint()
	var top := Color("1a83f2").lerp(Color("4a3f9e"), evening)
	var mid := Color("3aa4fb").lerp(Color("e0709a"), evening)
	var low := Color("86d0fb").lerp(Color("ffc070"), evening)
	c.draw_polygon(PackedVector2Array([Vector2(0, 0), Vector2(960, 0), Vector2(960, 190), Vector2(0, 190)]), PackedColorArray([top, top, mid, mid]))
	c.draw_polygon(PackedVector2Array([Vector2(0, 190), Vector2(960, 190), Vector2(960, 345), Vector2(0, 345)]), PackedColorArray([mid, mid, low, low]))
	if evening > 0.0:   # the sun goes down behind the Sugarloaf
		var sun := Vector2(660, 190.0 + 90.0 * evening)
		for i in 4:
			c.draw_circle(sun, 150.0 - i * 32.0, Color(1.0, 0.85, 0.5, 0.10 * evening))
		c.draw_circle(sun, 40.0, Color(1.0, 0.95, 0.72, evening))
	for i in clouds.size():
		var at: Vector2 = [Vector2(170, 128), Vector2(700, 96), Vector2(420, 196), Vector2(910, 214), Vector2(560, 60)][i]
		var x := fposmod(at.x + drift * [0.5, 0.42, 0.25, 0.2, 0.6][i] + 200.0, 1360.0) - 200.0
		c.draw_set_transform(Vector2(roundf(x), at.y))
		c.draw_multiline_colors(clouds[i][0], clouds[i][1][int(evening * 8.0)], ROW)
	c.draw_set_transform(Vector2.ZERO)
	c.draw_multiline_colors(far[0], far[1], ROW)
	_cable_car(c, t)
	_tram(c, t)
	c.draw_multiline_colors(hills[0], hills[1], ROW)
	if evening > 0.0:
		var warm := Color(1.0, 0.45, 0.35, 0.30 * evening)
		var cool := Color(0.35, 0.12, 0.45, 0.34 * evening)
		c.draw_polygon(PackedVector2Array([Vector2(0, 205), Vector2(960, 205), Vector2(960, 392), Vector2(0, 392)]), PackedColorArray([Color(warm, 0.0), Color(warm, 0.0), cool, cool]))
	c.draw_multiline_colors(near[0], near[1], ROW)
	if evening > 0.0:
		c.draw_rect(Rect2(0, FLOOR_TOP, 960, 116), Color(1.0, 0.5, 0.3, 0.13 * evening))

func _cable_car(c: CanvasItem, t: float) -> void:
	var a := Vector2(446, 292)
	var b := Vector2(530, 221)
	c.draw_line(a, b, Color("3f4a7a"), 1.0)
	var u := 0.5 - 0.5 * cos(t * 0.004)
	var p := a.lerp(b, u)
	c.draw_rect(Rect2(p.x - 3, p.y + 1, 7, 5), Color("2f2b43"))
	c.draw_rect(Rect2(p.x - 2, p.y + 2, 5, 2), Color("ffe08a"))

func _tram(c: CanvasItem, t: float) -> void:
	var x := roundf(720.0 - fposmod(t * 0.55, 560.0))
	var y := ARCH_TOP - 2.0 - (1.0 if int(t * 0.25) % 9 == 0 else 0.0)
	c.draw_rect(Rect2(x - 1, y - 17, 48, 15), INK)
	c.draw_rect(Rect2(x, y - 14, 46, 11), Color("feb204"))
	c.draw_rect(Rect2(x, y - 6, 46, 3), Color("e7732a"))
	c.draw_rect(Rect2(x - 3, y - 18, 52, 3), Color("c75828"))
	for i in 6:
		c.draw_rect(Rect2(x + 3 + i * 7, y - 13, 5, 6), Color("2a3e75"))
	for i in 2:
		c.draw_circle(Vector2(x + 9 + i * 28, y - 1), 3.0, INK)
	c.draw_line(Vector2(x + 22, y - 18), Vector2(x + 30, y - 25), INK, 1.5)
