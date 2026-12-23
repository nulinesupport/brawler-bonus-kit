extends RefCounted
## The junk and the dog. Shapes made of constants are built once in _init; every function only paints what it is told.
const Ink := preload("res://pieces/tram/ink.gd")
const LINE := Color("1b1020")
const WOOD := [Color("e8a765"), Color("d18d4f"), Color("b5733f"), Color("935a37"), Color("704432")]
const IRON := Color("5d5873")
const SUN := Color("ffe2a0")
const RED := Color("c23a4e")
const RED_LIT := Color("e2586a")
const RED_DARK := Color("8a2743")
const GOLD := Color("e9b44c")
const FUR := Color("df9a55")
const FUR_LIT := Color("f4c384")
const FUR_DARK := Color("b06d3c")
const FRUIT := Color("ff9a26")

var staves: Array = []
var barrel_line := PackedVector2Array()
var hoops: Array = []
var lid := PackedVector2Array()
var circle := PackedVector2Array()
var sofa_back := PackedVector2Array()
var sofa_back_lit := PackedVector2Array()
var arm := PackedVector2Array()
var arm_lit := PackedVector2Array()
var cushion := PackedVector2Array()
var cushion_lit := PackedVector2Array()
var awning: Array = []

func _init() -> void:
	for i in 24:
		circle.append(Vector2(cos(TAU * i / 24.0), sin(TAU * i / 24.0)))
	for i in 5:
		var strip := PackedVector2Array()
		for v in 9:
			strip.append(_side(-1.0 + 0.4 * i, v / 8.0))
		for v in 9:
			strip.append(_side(-0.6 + 0.4 * i, 1.0 - v / 8.0))
		staves.append(strip)
	for v in 9:
		barrel_line.append(_side(-1.0, v / 8.0))
	for v in 9:
		barrel_line.append(_side(-1.0 + v / 4.0, 1.0))
	for v in 9:
		barrel_line.append(_side(1.0, 1.0 - v / 8.0))
	for i in 12:
		var a := -PI * i / 12.0
		barrel_line.append(Vector2(cos(a) * 27.0, -90.0 + sin(a) * 7.0))
	for v in [0.06, 0.29, 0.71, 0.94]:
		var band := PackedVector2Array()
		for i in 9:
			band.append(_side(-1.0 + i / 4.0, v))
		hoops.append(band)
	for p in circle:
		lid.append(Vector2(p.x * 25.0, -90.0 + p.y * 6.5))
	sofa_back = Ink.smooth(PackedVector2Array([Vector2(-78, -20), Vector2(-80, -58), Vector2(-66, -80), Vector2(-34, -84), Vector2(0, -98),
		Vector2(34, -84), Vector2(66, -80), Vector2(80, -58), Vector2(78, -20)]), 5)
	for p in sofa_back:
		sofa_back_lit.append(Vector2(p.x * 0.93 - 2.0, (p.y + 50.0) * 0.86 - 53.0))
	arm = Ink.smooth(PackedVector2Array([Vector2(-17, -10), Vector2(-16, -44), Vector2(-21, -58), Vector2(-8, -72), Vector2(12, -68), Vector2(19, -54), Vector2(15, -40), Vector2(16, -10)]), 5)
	for p in arm:
		arm_lit.append(Vector2(p.x * 0.74 - 2.5, (p.y + 40.0) * 0.86 - 42.0))
	cushion = Ink.smooth(PackedVector2Array([Vector2(-31, -2), Vector2(-33, -14), Vector2(-24, -23), Vector2(0, -25), Vector2(24, -23), Vector2(33, -14), Vector2(31, -2), Vector2(0, 0)]), 4)
	for p in cushion:
		cushion_lit.append(Vector2(p.x * 0.88 - 1.5, (p.y + 12.0) * 0.62 - 15.5))
	for i in 7:
		var x := -84.0 + 24.0 * i
		awning.append(PackedVector2Array([Vector2(x * 0.72 + 0.0, -176), Vector2((x + 24.0) * 0.72, -176), Vector2(x + 24.0, -150), Vector2(x + 23.0, -141),
			Vector2(x + 12.0, -136), Vector2(x + 1.0, -141), Vector2(x, -150)]))

func _side(f: float, v: float) -> Vector2:
	var half := 27.0 + 9.0 * sin(v * PI)
	return Vector2(f * half, -90.0 + 88.0 * v + 7.0 * (1.0 - f * f))

func _w(col: Color, white: float) -> Color:
	return col.lerp(Color(1, 1, 0.94), white)

func _outline(c: CanvasItem, p: PackedVector2Array, wide := 3.0) -> void:
	c.draw_polyline(p, LINE, wide, true)
	c.draw_line(p[p.size() - 1], p[0], LINE, wide)

# ---------------------------------------------------------------- the barrel

## Standing on its foot at (0, 0), 98 high. glow = strength of the head light, which comes from the right.
func barrel(c: CanvasItem, white: float, glow: float, grain: int) -> void:
	for i in 5:
		c.draw_colored_polygon(staves[i], _w(WOOD[i], white))
	for i in 4:
		c.draw_polyline(staves[i].slice(9), Color(LINE, 0.55), 1.6)
	for i in 5:   # grain: short strokes, different on each barrel
		var f := -0.8 + 0.4 * i + 0.16 * Ink._dice(grain + i)
		var v := 0.36 + 0.2 * Ink._dice(grain + i * 3)
		c.draw_line(_side(f, v), _side(f, v + 0.16), Color(WOOD[4], 0.7), 1.5)
	c.draw_colored_polygon(lid, _w(WOOD[1], white))
	c.draw_line(Vector2(-17, -94), Vector2(-17, -86), Color(LINE, 0.6), 1.5)
	c.draw_line(Vector2(0, -96), Vector2(0, -84), Color(LINE, 0.6), 1.5)
	c.draw_line(Vector2(15, -95), Vector2(15, -86), Color(LINE, 0.6), 1.5)
	c.draw_polyline(lid, LINE, 2.0)
	for band in hoops:
		c.draw_polyline(band, LINE, 10.0)
		c.draw_polyline(band, _w(IRON, white), 6.5)
		c.draw_line(band[1] + Vector2(0, -1), band[3] + Vector2(0, -1), _w(IRON.lightened(0.5), white), 2.5)
	_outline(c, barrel_line, 3.2)
	c.draw_circle(Vector2(-3, -44), 5.0, LINE)
	c.draw_circle(Vector2(-4, -45), 2.8, WOOD[3])
	if glow > 0.05:
		c.draw_polyline(PackedVector2Array([_side(0.93, 0.12), _side(0.93, 0.35), _side(0.94, 0.6), _side(0.93, 0.9)]), Color(SUN, glow), 3.5)

## Lying down, seen from its lid, turned by `a`. The centre is 38 above the floor.
func barrel_round(c: CanvasItem, a: float, white: float, glow: float) -> void:
	var m := Vector2(0, -38)
	c.draw_circle(m + Vector2(3, -5), 40.0, LINE)
	c.draw_circle(m + Vector2(3, -5), 37.0, _w(WOOD[3], white))
	c.draw_circle(m, 38.5, LINE)
	c.draw_circle(m, 35.5, _w(IRON, white))
	c.draw_circle(m, 30.5, LINE)
	c.draw_circle(m, 28.5, _w(WOOD[1], white))
	var u := Vector2(cos(a), sin(a))
	var n := u.orthogonal()
	c.draw_line(m + n * 14.0 - u * 24.0, m + n * 14.0 + u * 24.0, _w(WOOD[0], white), 11.0)
	c.draw_line(m - n * 15.0 - u * 23.0, m - n * 15.0 + u * 23.0, _w(WOOD[2], white), 11.0)
	for k in [-20.0, -8.0, 7.0, 20.0]:
		var half := sqrt(28.0 * 28.0 - k * k)
		c.draw_line(m + n * k - u * half, m + n * k + u * half, Color(LINE, 0.7), 1.8)
	c.draw_line(m - n * 27.0, m + n * 27.0, LINE, 11.0)
	c.draw_line(m - n * 26.0, m + n * 26.0, _w(WOOD[2], white), 7.0)
	c.draw_circle(m + u * 15.0, 4.0, LINE)
	c.draw_arc(m, 33.0, PI * 1.02, PI * 1.42, 8, _w(IRON.lightened(0.55), white), 3.0)
	if glow > 0.05:
		c.draw_arc(m, 34.0, -0.9, 0.7, 8, Color(SUN, glow), 3.5)

func plank(c: CanvasItem, long: float, tone: int, fade: float) -> void:
	c.draw_colored_polygon(PackedVector2Array([Vector2(-long * 0.5 - 2, -5), Vector2(long * 0.5, -8), Vector2(long * 0.5 + 3, 5), Vector2(-long * 0.5, 7)]), Color(LINE, fade))
	c.draw_colored_polygon(PackedVector2Array([Vector2(-long * 0.5, -3), Vector2(long * 0.5 - 2, -5.5), Vector2(long * 0.5, 3), Vector2(-long * 0.5 + 2, 4.5)]), Color(WOOD[tone % 4], fade))

# ---------------------------------------------------------------- the sofa

## Feet at (0, 0), 176 wide, 98 high. cush = height of the loose cushion above its place. The dog is painted between back and front.
func sofa_behind(c: CanvasItem, white: float) -> void:
	for x in [-70.0, 70.0]:
		c.draw_colored_polygon(PackedVector2Array([Vector2(x - 9, -14), Vector2(x + 9, -14), Vector2(x + 6, -4), Vector2(x + 9, 0), Vector2(x - 9, 0), Vector2(x - 5, -5)]), LINE)
		c.draw_line(Vector2(x - 2, -12), Vector2(x - 2, -3), GOLD, 5.0)
	c.draw_colored_polygon(sofa_back, _w(RED_DARK, white))
	c.draw_colored_polygon(sofa_back_lit, _w(RED, white))
	c.draw_polyline(PackedVector2Array([Vector2(-66, -72), Vector2(-34, -78), Vector2(-8, -88), Vector2(8, -88)]), _w(RED_LIT, white), 5.0, true)
	for p in [Vector2(-44, -62), Vector2(-15, -66), Vector2(15, -66), Vector2(44, -62), Vector2(-30, -48), Vector2(0, -50), Vector2(30, -48)]:
		c.draw_line(p + Vector2(-8, -8), p, Color(RED_DARK, 0.9), 2.5)
		c.draw_line(p + Vector2(8, -8), p, Color(RED_DARK, 0.9), 2.5)
		c.draw_circle(p, 3.6, LINE)
		c.draw_circle(p + Vector2(-0.6, -0.8), 2.2, GOLD)
	_outline(c, sofa_back, 3.4)
	# a spring that gave up long ago
	var coil := PackedVector2Array()
	for i in 13:
		coil.append(Vector2(48.0 + 5.0 * sin(i * 1.9) + i * 0.7, -84.0 - i * 2.0))
	c.draw_polyline(coil, LINE, 5.0)
	c.draw_polyline(coil, Color("cfd2dc"), 2.2)

func sofa_front(c: CanvasItem, white: float, cush: float, glow: float, clock: float) -> void:
	c.draw_rect(Rect2(-68, -30, 136, 22), LINE)
	c.draw_rect(Rect2(-65, -28, 130, 17), _w(RED_DARK, white))
	c.draw_rect(Rect2(-65, -28, 130, 6), _w(RED, white))
	for i in 17:   # the fringe swings
		var x := -64.0 + i * 8.0
		c.draw_line(Vector2(x, -11), Vector2(x + 1.8 * sin(clock * 0.3 + i), -4), GOLD if i % 2 == 0 else GOLD.darkened(0.25), 4.0)
	_cushion(c, Vector2(-32, -26), white)
	if cush < 1.0:
		_cushion(c, Vector2(32, -26), white)
	for side in [-1.0, 1.0]:
		var at := Vector2(74.0 * side, 0)
		var lit := PackedVector2Array()
		var all := PackedVector2Array()
		for p in arm:
			all.append(at + Vector2(p.x * -side, p.y))
		for p in arm_lit:
			lit.append(at + Vector2(p.x * -side - 1.5, p.y))
		c.draw_colored_polygon(all, _w(RED_DARK, white))
		c.draw_colored_polygon(lit, _w(RED if side > 0.0 else RED_LIT.lerp(RED, 0.4), white))
		_outline(c, all, 3.2)
		c.draw_arc(at + Vector2(0, -56), 8.0, 0.4, 5.2, 12, LINE, 2.2)
		c.draw_circle(at + Vector2(0, -56), 2.4, GOLD)
	c.draw_rect(Rect2(60, -36, 17, 16), LINE)   # a patch, sewn by somebody's grandmother
	c.draw_rect(Rect2(62, -34, 13, 12), Color("5f8f86"))
	c.draw_line(Vector2(62, -28), Vector2(75, -28), Color("f2e2b8"), 1.6)
	c.draw_line(Vector2(68, -34), Vector2(68, -22), Color("f2e2b8"), 1.6)
	if glow > 0.05:
		c.draw_polyline(PackedVector2Array([Vector2(89, -14), Vector2(88, -40), Vector2(92, -54), Vector2(84, -68)]), Color(SUN, glow), 3.5)

func _cushion(c: CanvasItem, at: Vector2, white: float) -> void:
	c.draw_set_transform_matrix(base * Transform2D(0.0, at))
	c.draw_colored_polygon(cushion, _w(RED, white))
	c.draw_colored_polygon(cushion_lit, _w(RED_LIT, white))
	_outline(c, cushion, 2.8)
	c.draw_line(Vector2(-24, -5), Vector2(25, -5), Color(RED_DARK, 0.8), 2.0)
	c.draw_set_transform_matrix(base)

var base := Transform2D()   # where the last thing was placed: only a help inside one drawing

func place(c: CanvasItem, at: Vector2, a := 0.0, size := Vector2.ONE, pivot := Vector2.ZERO) -> void:
	base = Transform2D(a, size, 0.0, at + pivot) * Transform2D(0.0, -pivot)
	c.draw_set_transform_matrix(base)

## The loose cushion alone, flying after its sofa.
func cushion_alone(c: CanvasItem) -> void:
	_cushion(c, Vector2.ZERO, 0.0)

# ---------------------------------------------------------------- the cart

const PAINT := Color("3f74b8")
const HEAP := [Vector2(-44, -82), Vector2(-22, -84), Vector2(0, -85), Vector2(22, -84), Vector2(43, -82), Vector2(-33, -98), Vector2(-11, -101), Vector2(12, -101), Vector2(33, -97), Vector2(-20, -115), Vector2(2, -118), Vector2(22, -114)]

func cart(c: CanvasItem, spin: float, full: float, white: float, glow: float, clock: float) -> void:
	for x in [-56.0, 56.0]:   # far posts of the roof
		c.draw_line(Vector2(x * 0.86, -76), Vector2(x * 0.86, -150), LINE, 8.0)
		c.draw_line(Vector2(x * 0.86, -76), Vector2(x * 0.86, -150), Color("d9c9a4").darkened(0.35), 4.0)
	c.draw_line(Vector2(50, -52), Vector2(100, -66), LINE, 11.0)   # handle and leg
	c.draw_line(Vector2(50, -52), Vector2(99, -66), WOOD[2], 6.0)
	c.draw_line(Vector2(58, -50), Vector2(64, -6), LINE, 11.0)
	c.draw_line(Vector2(58, -50), Vector2(64, -7), WOOD[3], 6.0)
	if full > 0.0:
		c.draw_colored_polygon(PackedVector2Array([Vector2(-58, -70), Vector2(-50, -88), Vector2(-24, -112), Vector2(4, -122), Vector2(30, -110), Vector2(52, -88), Vector2(58, -70)]), Color("a3491f"))
		for i in HEAP.size():
			var p: Vector2 = HEAP[i]
			orange(c, p + Vector2(0.8 * sin(clock * 0.9 + i * 2.0), 0.0), 11.5, i * 1.3, 0.0, i % 3 == 0)
	else:
		c.draw_rect(Rect2(-58, -80, 116, 12), Color("2b1a30"))
	var tray := PackedVector2Array([Vector2(-68, -80), Vector2(68, -80), Vector2(58, -42), Vector2(-58, -42)])
	c.draw_colored_polygon(tray, _w(PAINT, white))
	c.draw_colored_polygon(PackedVector2Array([Vector2(-61, -56), Vector2(62, -56), Vector2(58, -42), Vector2(-58, -42)]), _w(PAINT.darkened(0.3), white))
	c.draw_line(Vector2(-62, -68), Vector2(63, -68), Color(LINE, 0.55), 1.8)
	c.draw_line(Vector2(-60, -56), Vector2(61, -56), Color(LINE, 0.55), 1.8)
	c.draw_line(Vector2(-65, -76), Vector2(20, -76), _w(PAINT.lightened(0.45), white), 3.0)
	for x in [-38.0, 0.0, 38.0]:   # painted diamonds, like on old fair carts
		c.draw_colored_polygon(PackedVector2Array([Vector2(x - 11, -62), Vector2(x, -70), Vector2(x + 11, -62), Vector2(x, -54)]), GOLD)
		c.draw_colored_polygon(PackedVector2Array([Vector2(x - 5, -62), Vector2(x, -66), Vector2(x + 5, -62), Vector2(x, -58)]), RED)
	_outline(c, tray, 3.4)
	for x in [-62.0, 62.0]:
		c.draw_line(Vector2(x, -78), Vector2(x, -150), LINE, 8.0)
		c.draw_line(Vector2(x, -78), Vector2(x, -150), Color("d9c9a4"), 4.0)
	roof(c, white, clock)
	wheel(c, Vector2(-8, -31), spin)
	if glow > 0.05:
		c.draw_line(Vector2(66, -76), Vector2(58, -46), Color(SUN, glow), 3.5)
		c.draw_line(Vector2(65, -84), Vector2(65, -146), Color(SUN, glow), 2.0)

func roof(c: CanvasItem, white: float, clock: float) -> void:
	for i in 7:
		var p: PackedVector2Array = awning[i].duplicate()
		for k in [3, 4, 5]:
			p[k].y += 2.0 * sin(clock * 0.25 + i * 0.9)
		c.draw_colored_polygon(p, _w(Color("fff0d2") if i % 2 == 1 else Color("d9414b"), white))
		c.draw_colored_polygon(PackedVector2Array([p[6], p[2], p[3], p[4], p[5]]), Color(LINE, 0.2))
		c.draw_polyline(p, LINE, 2.4)
		c.draw_line(p[6], p[0], LINE, 2.4)

func wheel(c: CanvasItem, at: Vector2, spin: float, r := 31.0) -> void:
	c.draw_arc(at, r - 3.0, 0.0, TAU, 28, LINE, 11.0)
	c.draw_arc(at, r - 3.0, 0.0, TAU, 28, GOLD.darkened(0.1), 6.0)
	c.draw_arc(at, r - 3.0, PI * 1.05, PI * 1.6, 10, GOLD.lightened(0.45), 2.5)
	for i in 5:
		var u := Vector2(cos(spin + PI * i / 5.0), sin(spin + PI * i / 5.0)) * (r - 6.0)
		c.draw_line(at - u, at + u, LINE, 6.0)
		c.draw_line(at - u, at + u, GOLD, 3.0)
	c.draw_circle(at, 7.5, LINE)
	c.draw_circle(at, 5.0, RED)

## An orange, a tangerine really: "bergamota" is what people eat in the winter sun here.
func orange(c: CanvasItem, at: Vector2, r: float, a: float, glow: float, leaf := true) -> void:
	c.draw_circle(at, r + 2.2, LINE)
	c.draw_circle(at, r, FRUIT.darkened(0.2))
	c.draw_circle(at + Vector2(-1.2, -1.4), r * 0.82, FRUIT)
	c.draw_circle(at + Vector2(-0.34, -0.38) * r, r * 0.26, Color("ffe0a0"))
	var top := at + Vector2(sin(a), -cos(a)) * r * 0.72
	c.draw_circle(top, 1.8, Color("4c3a1c"))
	if leaf:
		var u := Vector2(cos(a - 0.5), sin(a - 0.5)) * r
		c.draw_line(top, top + u, LINE, 7.0)
		c.draw_line(top, top + u * 0.9, Color("5fa04a"), 3.6)
	if glow > 0.1:
		c.draw_arc(at, r - 1.0, -0.8, 0.8, 5, Color(SUN, glow), 2.0)

# ---------------------------------------------------------------- the dog: caramel, of every street in Brazil

## y down, nose toward +x, feet at 0. wind 0 to 1 blows the ears and the tail; from = the side the wind goes to, in his own direction.
func dog_pose(st: String, t: float, ear: float) -> Dictionary:
	var p := {"hip": Vector2(-24, -34), "chest": Vector2(14, -38), "head": Vector2(30, -62), "tilt": 0.0, "mouth": 0.0, "eye": 1.0, "lick": 0.0,
		"paws": [Vector2(18, 0), Vector2(10, 0), Vector2(-20, 0), Vector2(-30, 0)], "tail": 0.6 + 0.25 * sin(t * 0.35), "ear": ear}
	match st:
		"run", "leap":
			var a := t * 0.55
			p.hip = Vector2(-24, -36 - 6.0 * sin(a))
			p.chest = Vector2(16, -38 - 6.0 * sin(a + 1.0))
			p.head = Vector2(36, -58 - 6.0 * sin(a + 0.7))
			var reach := cos(a) * 22.0
			p.paws = [Vector2(20 + reach, minf(0.0, -12.0 * sin(a))), Vector2(14 + reach * 0.8, minf(0.0, -12.0 * sin(a + 0.5))),
				Vector2(-26 - reach, minf(0.0, -12.0 * sin(a + PI))), Vector2(-32 - reach * 0.8, minf(0.0, -12.0 * sin(a + PI + 0.5)))]
			p.mouth = 0.6
			p.tail = 0.2 + 0.3 * sin(a)
		"sit":
			p.hip = Vector2(-20, -16)
			p.chest = Vector2(6, -40)
			p.head = Vector2(18, -66 + sin(t * 0.08))
			p.paws = [Vector2(16, 0), Vector2(8, 0), Vector2(-4, 0), Vector2(-14, 0)]
			p.mouth = 0.35 + 0.15 * sin(t * 0.3)
			p.tail = -0.55 + 0.3 * sin(t * 0.3)
		"bark":
			var b := maxf(sin(t * 0.42), 0.0)
			p.hip = Vector2(-26, -34)
			p.chest = Vector2(10 + 5.0 * b, -36 - 3.0 * b)
			p.head = Vector2(28 + 7.0 * b, -62 - 5.0 * b)
			p.tilt = -0.35 * b
			p.mouth = b
			p.tail = 1.1
		"lick":
			p.chest = Vector2(15, -40)
			p.head = Vector2(33, -65)
			p.tilt = -0.2
			p.lick = maxf(sin(t * 0.3), 0.0)
			p.mouth = 0.4
			p.eye = 0.0
		"hop":
			var h := absf(sin(t * 0.17))
			p.hip = Vector2(-20, -26 - 10.0 * h)
			p.chest = Vector2(12, -46 - 16.0 * h)
			p.head = Vector2(24, -72 - 16.0 * h)
			p.tilt = -0.25
			p.paws = [Vector2(28, -20 - 26.0 * h), Vector2(20, -16 - 24.0 * h), Vector2(-14, 0), Vector2(-24, 0)]
			p.mouth = 0.9
			p.tail = 0.9 + 0.5 * sin(t * 0.8)
		"brace":
			p.hip = Vector2(-26, -30)
			p.chest = Vector2(10, -28)
			p.head = Vector2(28, -46)
			p.paws = [Vector2(28, 0), Vector2(20, 0), Vector2(-26, 0), Vector2(-36, 0)]
			p.eye = 0.4
			p.tail = -0.1
	return p

func dog(c: CanvasItem, p: Dictionary, glow: float) -> void:
	var hip: Vector2 = p.hip
	var chest: Vector2 = p.chest
	var head: Vector2 = p.head
	var paws: Array = p.paws
	_leg(c, chest + Vector2(1, 4), paws[1], FUR_DARK, 1.0)
	_leg(c, hip + Vector2(-1, 4), paws[3], FUR_DARK, -1.0)
	var up: float = p.tail
	var ta := PI + up
	var tip := hip + Vector2(-9, -4)
	var tail := PackedVector2Array([tip, tip + Vector2(cos(ta), sin(ta)) * 11.0, tip + Vector2(cos(ta + 0.35), sin(ta + 0.35)) * 22.0, tip + Vector2(cos(ta + 0.7), sin(ta + 0.7)) * 30.0])
	if absf(p.ear) > 0.7 and p.tail < 0.5 and p.tail > -0.3:
		tail[3] = tip + Vector2(-signf(p.ear) * -30.0, -2.0 + 4.0 * sin(up * 9.0))
	Ink.ribbon(c, tail, 5.0, 3.0, FUR, 2.6, 1.0)
	Ink.ribbon(c, PackedVector2Array([hip, hip.lerp(chest, 0.5) + Vector2(0, 2), chest]), 13.0, 15.0, FUR, 3.0)
	c.draw_line(chest + Vector2(6, 6), chest + Vector2(-4, 12), FUR_LIT, 7.0)
	_leg(c, hip + Vector2(2, 4), paws[2], FUR, -1.0)
	_leg(c, chest + Vector2(5, 5), paws[0], FUR, 1.0)
	Ink.ribbon(c, PackedVector2Array([chest + Vector2(3, -4), head + Vector2(-5, 6)]), 11.0, 9.0, FUR, 3.0)
	c.draw_line(chest.lerp(head, 0.5) + Vector2(-9, -3), chest.lerp(head, 0.5) + Vector2(9, 5), LINE, 9.0)   # the collar
	c.draw_line(chest.lerp(head, 0.5) + Vector2(-8, -3), chest.lerp(head, 0.5) + Vector2(8, 5), RED, 5.0)
	# head
	var u := Vector2(cos(p.tilt), sin(p.tilt))
	var n := u.orthogonal() * -1.0   # down for the head
	n = Vector2(-u.y, u.x)
	var open: float = p.mouth
	var nose := head + u * 25.0 + n * 3.0
	_ear(c, head - u * 6.0 - n * 9.0, p.ear * 0.9, u, n, FUR_DARK.darkened(0.15))
	if open > 0.05 or p.lick > 0.0:
		var jaw := head + u * (19.0 - 4.0 * open) + n * (8.0 + 9.0 * open)
		Ink.ribbon(c, PackedVector2Array([head + u * 3.0 + n * 6.0, jaw]), 6.0, 4.0, FUR_LIT, 2.6, 0.0, 0.0)
		c.draw_line(head + u * 7.0 + n * 6.0, head + u * 18.0 + n * (5.0 + 5.0 * open), Color("7a2338"), 4.0 + 3.0 * open)
		var long: float = 5.0 + 9.0 * p.lick
		var tongue := jaw + n * (1.0 - 8.0 * p.lick) + u * long * 0.6
		c.draw_line(jaw - u * 5.0 - n * 1.0, tongue, LINE, 9.0)
		c.draw_line(jaw - u * 5.0 - n * 1.0, tongue, Color("f0788a"), 5.5)
	Ink.ribbon(c, PackedVector2Array([head, head + u * 12.0 + n * 2.0, head + u * 21.0 + n * 3.5]), 13.0, 6.5, FUR, 3.0)
	c.draw_line(head + u * 12.0 + n * 5.0, head + u * 21.0 + n * 5.5, FUR_LIT, 6.0)
	c.draw_circle(nose, 4.6, LINE)
	c.draw_circle(nose + Vector2(-1.2, -1.6), 1.3, Color("a898b8"))
	var eye := head + u * 6.0 - n * 4.0
	if p.eye < 0.2:
		c.draw_arc(eye, 3.6, 0.2, PI - 0.2, 6, LINE, 2.2)
	else:
		c.draw_circle(eye, 4.6 if p.eye > 1.5 else 3.0, Color.WHITE if p.eye > 1.5 else LINE)
		c.draw_circle(eye + u, 2.0 if p.eye > 1.5 else 2.2, LINE)
		c.draw_circle(eye - Vector2(0.6, 1.0), 1.0, Color.WHITE)
	c.draw_line(eye + Vector2(-4, -6), eye + Vector2(3, -7), FUR_DARK, 2.5)
	_ear(c, head - u * 3.0 - n * 9.0, p.ear, u, n, FUR_DARK)
	if glow > 0.05:
		c.draw_line(head + u * 14.0 - n * 4.0, head + u * 22.0 - n * 2.0, Color(SUN, glow), 2.5)

## ear 0 hangs down in front, 1 flies back, -1 flies forward
func _ear(c: CanvasItem, root: Vector2, ear: float, u: Vector2, n: Vector2, col: Color) -> void:
	var a := 1.75 + ear * 1.45
	var way := u * cos(a) + n * sin(a)
	var mid := root + way * 10.0 - n * 2.0
	Ink.ribbon(c, PackedVector2Array([root, mid, root + way * 19.0 + n * 3.0]), 6.0, 3.6, col, 2.6, 1.0, 0.0)

func _leg(c: CanvasItem, from: Vector2, paw: Vector2, col: Color, bend: float) -> void:
	var d := paw - from
	var dist := clampf(d.length(), 3.0, 35.8)
	var u := d.normalized()
	var knee := from + u * dist * 0.5 + u.orthogonal() * sqrt(maxf(18.0 * 18.0 - dist * dist * 0.25, 0.0)) * bend * 0.8
	paw = from + u * dist
	Ink.ribbon(c, PackedVector2Array([from, knee, paw + Vector2(0, -4)]), 7.5, 4.6, col, 2.6, 0.0, 0.0)
	c.draw_line(paw + Vector2(-2, -4), paw + Vector2(6, -4), LINE, 10.0)
	c.draw_line(paw + Vector2(-1, -4), paw + Vector2(5, -4), FUR_LIT, 5.5)

## Curled up on the seat; breath from the clock. wake 1 = one eye open.
func dog_asleep(c: CanvasItem, clock: float, wake: float) -> void:
	var b := 1.6 * sin(clock * 0.07)
	Ink.blob(c, PackedVector2Array([Vector2(-34, -4), Vector2(-33, -20), Vector2(-16, -31 - b), Vector2(8, -30 - b), Vector2(26, -18), Vector2(28, -4), Vector2(0, -1)]), FUR, 3.0, 4)
	Ink.ribbon(c, PackedVector2Array([Vector2(-30, -8), Vector2(-14, -4), Vector2(6, -4)]), 5.0, 3.0, FUR_DARK, 2.6)
	Ink.ribbon(c, PackedVector2Array([Vector2(18, -15), Vector2(32, -10), Vector2(42, -8)]), 13.0, 6.5, FUR, 3.0)
	c.draw_line(Vector2(32, -7), Vector2(42, -6), FUR_LIT, 6.0)
	c.draw_circle(Vector2(47, -10), 4.4, LINE)
	if wake < 0.5:
		c.draw_arc(Vector2(28, -15), 3.6, 0.2, PI - 0.2, 6, LINE, 2.2)
	else:
		c.draw_circle(Vector2(28, -15), 5.0, LINE)
		c.draw_circle(Vector2(28, -15), 3.8, Color.WHITE)
		c.draw_circle(Vector2(29, -15), 1.9, LINE)
	Ink.ribbon(c, PackedVector2Array([Vector2(16, -24), Vector2(12, -14), Vector2(14, -6)]), 5.5, 3.8, FUR_DARK, 2.6, 1.0, 0.0)
