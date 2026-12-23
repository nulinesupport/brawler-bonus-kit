extends RefCounted
## The tram: far away (a toy on the quay) and near (900 px of wood, iron and people). Green, red and yellow: the colours of the flag of the state.
const Ink := preload("res://pieces/tram/ink.gd")
const LINE := Color("1b1020")
const LONG := 900.0
const GREEN := Color("2c7a5c")
const GREEN_LIT := Color("45a077")
const GREEN_DARK := Color("174a41")
const CREAM := Color("fbeac2")
const CREAM_DARK := Color("d9b98c")
const RED := Color("d23b48")
const YELLOW := Color("ffcf4d")
const ROOF := Color("6d6a86")
const WARM := Color("ffd27a")
const BRASS := Color("e8b04a")
const SKINS := [Color("8a5638"), Color("e0a878"), Color("b87a50"), Color("f0c098")]
const COATS := [Color("7a4c8c"), Color("c9583e"), Color("3f7fa8"), Color("58804a"), Color("b8862f"), Color("8c3a58"), Color("4a5a94")]

var low := PackedVector2Array([Vector2(16, -56), Vector2(4, -84), Vector2(0, -130), Vector2(6, -180), Vector2(894, -180), Vector2(900, -130), Vector2(896, -84), Vector2(884, -56)])
var skirt := PackedVector2Array([Vector2(16, -56), Vector2(6, -80), Vector2(894, -80), Vector2(884, -56)])
var high := PackedVector2Array([Vector2(6, -180), Vector2(16, -294), Vector2(884, -294), Vector2(894, -180)])
var hat := PackedVector2Array([Vector2(-12, -290), Vector2(-6, -306), Vector2(30, -320), Vector2(90, -328), Vector2(810, -328), Vector2(870, -320), Vector2(906, -306), Vector2(912, -290)])
var deck := PackedVector2Array([Vector2(96, -326), Vector2(116, -346), Vector2(784, -346), Vector2(804, -326)])
var boards := PackedVector2Array()
var rivets := PackedVector2Array()

func _init() -> void:
	for i in 43:
		boards.append(Vector2(24 + i * 20, -168))
		boards.append(Vector2(24 + i * 20, -84))
	for i in 58:
		rivets.append(Vector2(22 + i * 15, -286))
		rivets.append(Vector2(25 + i * 15, -286))

## Nose to the right, wheels at y 0, about 98 long. size grows a little as it comes along the quay.
func far(c: CanvasItem, at: Vector2, size: float, clock: float, lamp: float) -> void:
	var bob := 0.5 * sin(clock * 0.5)
	c.draw_set_transform(at + Vector2(0, bob), 0.0, Vector2(size, size))
	for x in [-80.0, -68.0, -32.0, -20.0]:
		c.draw_circle(Vector2(x, -3), 3.6, LINE)
	c.draw_colored_polygon(PackedVector2Array([Vector2(-99, -6), Vector2(-100, -33), Vector2(-94, -38), Vector2(-6, -38), Vector2(0, -33), Vector2(-1, -6)]), LINE)
	c.draw_rect(Rect2(-97, -18, 94, 11), GREEN)
	c.draw_rect(Rect2(-97, -18, 94, 3), GREEN_LIT)
	c.draw_rect(Rect2(-97, -20, 94, 2), RED)
	c.draw_rect(Rect2(-97, -33, 94, 13), CREAM)
	for i in 9:
		c.draw_rect(Rect2(-94 + i * 10.2, -31, 7.5, 9), WARM if (i * 5) % 7 != 2 else Color("8c5a50"))
	c.draw_rect(Rect2(-98, -36, 96, 3), ROOF.lightened(0.2))
	c.draw_rect(Rect2(-84, -41, 68, 3), LINE)
	c.draw_line(Vector2(-50, -40), Vector2(-66, -52), LINE, 1.6)
	c.draw_circle(Vector2(1, -14), 3.4, Color("fffbe0"))
	for i in 3:
		c.draw_circle(Vector2(2, -14), 7.0 + 7.0 * i + 1.5 * sin(clock * 0.3), Color(1.0, 0.93, 0.6, lamp * (0.42 - 0.12 * i)))
	c.draw_colored_polygon(PackedVector2Array([Vector2(2, -16), Vector2(74, -22), Vector2(74, 2), Vector2(2, -11)]), Color(1.0, 0.93, 0.6, 0.24 * lamp))
	c.draw_set_transform(Vector2.ZERO)

## Nose to the left at `at` (the rail under it), body to the right. lean: the body pitches on its springs. fast 0 to 1: blur and wind.
func near(c: CanvasItem, at: Vector2, lean: float, lift: float, spin: float, fast: float, clock: float, mood: String) -> void:
	# under the car: trucks and wheels stay on the rail
	c.draw_set_transform(at + Vector2(LONG * 0.5, 4), 0.0, Vector2(1.0, 0.05))
	c.draw_circle(Vector2.ZERO, 470.0, Color(0.08, 0.03, 0.12, 0.45))
	c.draw_set_transform(at)
	c.draw_rect(Rect2(70, -62, 760, 40), Color("2a1b34"))
	for x in [128.0, 236.0, 664.0, 772.0]:
		if at.x + x > 1000.0 or at.x + x < -40.0:
			continue
		_wheel(c, Vector2(x, -29), spin, fast)
	for x in [182.0, 718.0]:
		c.draw_rect(Rect2(x - 76, -50, 152, 15), LINE)
		c.draw_rect(Rect2(x - 73, -47, 146, 9), Color("574a68"))
		c.draw_rect(Rect2(x - 73, -47, 146, 3), Color("8c7f9c"))
		for k in 4:
			c.draw_line(Vector2(x - 15 + k * 10, -58), Vector2(x - 19 + k * 10, -36), LINE, 6.0)
			c.draw_line(Vector2(x - 15 + k * 10, -58), Vector2(x - 19 + k * 10, -36), Color("a89ab0"), 2.5)
		for w in [-54.0, 54.0]:
			c.draw_circle(Vector2(x + w, -36), 9.0, LINE)
			c.draw_circle(Vector2(x + w, -36), 6.0, Color("8c7f9c"))
	c.draw_rect(Rect2(330, -52, 240, 30), LINE)   # box of resistances
	c.draw_rect(Rect2(334, -49, 232, 22), Color("4a3d5c"))
	for k in 9:
		c.draw_line(Vector2(350 + k * 25, -47), Vector2(350 + k * 25, -29), LINE, 2.5)
	var mid := Vector2(LONG * 0.5, -60)
	var body := Transform2D(lean, at + mid + Vector2(0, lift)) * Transform2D(0.0, -mid)
	c.draw_set_transform_matrix(body)
	var from := -at.x - 80.0   # what is outside the screen is not painted
	var to := from + 1120.0
	# the wooden fender, ready to scoop up a dreamer
	c.draw_line(Vector2(20, -52), Vector2(-46, -12), LINE, 10.0)
	c.draw_line(Vector2(20, -52), Vector2(-46, -12), Color("c9854e"), 5.0)
	for k in 5:
		c.draw_line(Vector2(6 - k * 12, -50 + k * 8), Vector2(8 - k * 12, -22 + k * 3), LINE, 6.0)
		c.draw_line(Vector2(6 - k * 12, -50 + k * 8), Vector2(8 - k * 12, -22 + k * 3), Color("e8a765"), 2.6)
	c.draw_line(Vector2(24, -24), Vector2(-46, -9), LINE, 8.0)
	c.draw_line(Vector2(24, -24), Vector2(-46, -9), Color("c9854e"), 3.6)
	# body
	c.draw_colored_polygon(low, GREEN)
	c.draw_colored_polygon(skirt, GREEN_DARK)
	c.draw_multiline(boards, Color(GREEN_DARK, 0.75), 2.0)
	c.draw_line(Vector2(10, -164), Vector2(890, -164), GREEN_LIT, 7.0)
	c.draw_colored_polygon(high, CREAM)
	c.draw_line(Vector2(14, -276), Vector2(886, -276), CREAM_DARK, 6.0)
	c.draw_multiline(rivets, BRASS, 3.0)
	_windows(c, from, to, clock, fast, mood)
	c.draw_line(Vector2(4, -181), Vector2(896, -181), LINE, 11.0)
	c.draw_line(Vector2(5, -183), Vector2(895, -183), RED, 4.0)
	c.draw_line(Vector2(5, -179), Vector2(895, -179), YELLOW, 3.0)
	c.draw_line(Vector2(130, -92), Vector2(770, -92), YELLOW, 2.0)
	c.draw_line(Vector2(160, -154), Vector2(740, -154), YELLOW, 2.0)
	c.draw_polyline(low, LINE, 4.0)
	c.draw_line(low[7], low[0], LINE, 4.0)
	c.draw_line(Vector2(6, -180), Vector2(16, -294), LINE, 4.0)
	c.draw_line(Vector2(894, -180), Vector2(884, -294), LINE, 4.0)
	for x in [300.0, 600.0]:   # line 5
		c.draw_set_transform_matrix(body * Transform2D(0.0, Vector2(1.0, 0.86), 0.0, Vector2(x, -122)))
		c.draw_circle(Vector2.ZERO, 27.0, LINE)
		c.draw_circle(Vector2.ZERO, 24.0, YELLOW)
		c.draw_circle(Vector2(-1.5, -2), 20.0, CREAM)
		c.draw_polyline(PackedVector2Array([Vector2(8, -13), Vector2(-7, -13), Vector2(-8, -2), Vector2(2, -4), Vector2(9, 3), Vector2(5, 12), Vector2(-8, 12)]), Color("a02a3c"), 5.5)
		c.draw_set_transform_matrix(body)
	_door(c, 100.0)
	_door(c, 750.0)
	# roof
	c.draw_colored_polygon(deck, Color("4d4966"))
	c.draw_polyline(deck, LINE, 4.0)
	for k in 14:
		c.draw_rect(Rect2(130 + k * 46, -342, 32, 11), Color("ffe0a0") if k % 3 != 1 else Color("b06a6a"))
	c.draw_colored_polygon(hat, ROOF)
	c.draw_line(Vector2(8, -311), Vector2(870, -319), Color("b8a5b4"), 7.0)
	c.draw_line(Vector2(-10, -294), Vector2(910, -294), Color("3f3a58"), 7.0)
	c.draw_polyline(hat, LINE, 4.0)
	c.draw_line(hat[7], hat[0], LINE, 4.0)
	# the bell on the roof, and the pole up to the wire
	var ring := 0.35 * sin(clock * 1.1)
	c.draw_line(Vector2(52, -322), Vector2(52, -350), LINE, 6.0)
	c.draw_colored_polygon(PackedVector2Array([Vector2(46 + 9 * ring, -350), Vector2(58 + 9 * ring, -350), Vector2(66 + 22 * ring, -329), Vector2(38 + 22 * ring, -329)]), LINE)
	c.draw_colored_polygon(PackedVector2Array([Vector2(48 + 9 * ring, -348), Vector2(56 + 9 * ring, -348), Vector2(62 + 21 * ring, -332), Vector2(42 + 21 * ring, -332)]), BRASS)
	c.draw_line(Vector2(48 + 14 * ring, -345), Vector2(46 + 18 * ring, -335), Color("fff0b0"), 2.5)
	c.draw_rect(Rect2(425, -356, 50, 12), LINE)
	c.draw_line(Vector2(450, -352), Vector2(600, -386 - lift), LINE, 8.0)
	c.draw_line(Vector2(450, -352), Vector2(600, -386 - lift), Color("8c7f9c"), 3.5)
	c.draw_circle(Vector2(600, -386 - lift), 7.0, LINE)
	# the lamp, a brass drum on the nose
	c.draw_colored_polygon(PackedVector2Array([Vector2(8, -152), Vector2(-20, -157), Vector2(-20, -103), Vector2(8, -108)]), LINE)
	c.draw_colored_polygon(PackedVector2Array([Vector2(8, -148), Vector2(-17, -153), Vector2(-17, -107), Vector2(8, -112)]), BRASS)
	c.draw_line(Vector2(5, -143), Vector2(-15, -147), Color("fff0b0"), 5.0)
	c.draw_line(Vector2(5, -116), Vector2(-15, -112), Color("9a5f30"), 5.0)
	c.draw_set_transform_matrix(body * Transform2D(0.0, Vector2(0.36, 1.0), 0.0, Vector2(-20, -130)))
	c.draw_circle(Vector2.ZERO, 27.0, LINE)
	c.draw_circle(Vector2.ZERO, 23.0, Color("fff6c8"))
	c.draw_circle(Vector2(-6, -4), 14.0, Color.WHITE)
	c.draw_set_transform_matrix(body)
	c.draw_circle(Vector2(902, -118), 9.0, LINE)   # red lamp of the tail
	c.draw_circle(Vector2(903, -118), 6.0, Color("ff5a4a"))
	c.draw_set_transform(Vector2.ZERO)

func _door(c: CanvasItem, x: float) -> void:
	c.draw_rect(Rect2(x, -282, 52, 230), LINE)
	c.draw_rect(Rect2(x + 4, -278, 21, 214), Color("b5623c"))
	c.draw_rect(Rect2(x + 27, -278, 21, 214), Color("9a4f35"))
	for k in [x + 7, x + 30]:
		c.draw_rect(Rect2(k, -268, 15, 96), LINE)
		c.draw_rect(Rect2(k + 2, -266, 11, 92), WARM)
		c.draw_line(Vector2(k + 3, -200), Vector2(k + 11, -236), Color(1, 1, 1, 0.55), 4.0)
		c.draw_rect(Rect2(k, -160, 15, 80), Color("7a3a30"))
	c.draw_line(Vector2(x + 25, -190), Vector2(x + 25, -150), BRASS, 4.0)
	c.draw_rect(Rect2(x - 4, -64, 60, 9), LINE)
	c.draw_rect(Rect2(x - 1, -62, 54, 4), Color("a89ab0"))
	c.draw_rect(Rect2(x + 4, -44, 44, 9), LINE)
	c.draw_rect(Rect2(x + 7, -42, 38, 4), Color("a89ab0"))

func _wheel(c: CanvasItem, at: Vector2, spin: float, fast: float) -> void:
	c.draw_circle(at, 31.0, LINE)
	c.draw_arc(at, 26.0, 0.0, TAU, 26, Color("a89ab0"), 5.0)
	c.draw_circle(at, 21.0, Color("4a3d5c"))
	for i in 3:
		var u := Vector2(cos(spin + PI * i / 3.0), sin(spin + PI * i / 3.0)) * 20.0
		c.draw_line(at - u, at + u, Color(Color("8c7f9c"), 1.0 - 0.6 * fast), 5.0)
	c.draw_circle(at, 7.0, LINE)
	c.draw_circle(at, 4.0, BRASS)

func _windows(c: CanvasItem, from: float, to: float, clock: float, fast: float, mood: String) -> void:
	# the driver's window
	if from < 100.0:
		_glass(c, 26.0, 62.0)
		_person(c, Vector2(62, -190), 3, Color("3a4468"), 0.0, -4.0 if mood == "stop" else 0.0)
		c.draw_line(Vector2(46, -242), Vector2(78, -242), LINE, 7.0)   # his cap and moustache
		c.draw_line(Vector2(52, -249), Vector2(74, -249), Color("3a4468"), 11.0)
		c.draw_line(Vector2(43, -242), Vector2(54, -242), BRASS, 3.0)
		c.draw_line(Vector2(51, -224), Vector2(62, -224), Color("5a3424"), 5.0)
		var pull := 5.0 * sin(clock * 1.1)
		c.draw_line(Vector2(38, -264), Vector2(38, -222 + pull), LINE, 3.0)
		c.draw_line(Vector2(66, -196), Vector2(38, -218 + pull), LINE, 11.0)
		c.draw_line(Vector2(66, -196), Vector2(38, -218 + pull), Color("3a4468"), 7.0)
		c.draw_circle(Vector2(38, -220 + pull), 6.0, SKINS[3])
		_shine(c, 26.0, 62.0)
	for i in 8:
		var x := 164.0 + i * 73.0
		if x > to or x + 62.0 < from:
			continue
		_glass(c, x, 60.0)
		var hop := 1.6 * sin(clock * 0.6 + i) - (5.0 * fast if i % 2 == 0 else 0.0)
		var slide := -9.0 if mood == "brake" else 0.0
		var p := Vector2(x + 31 + slide, -188 + hop)
		match i:
			0:   # a child with both hands on the glass
				_person(c, p + Vector2(0, 16), 1, COATS[1], 0.0, 0.0)
				for h in [-15.0, 15.0]:
					c.draw_circle(p + Vector2(h, -12 + 2.0 * sin(clock * 0.8)), 5.0, SKINS[1])
			1, 5:   # waves a hat
				_person(c, p + Vector2(6, 0), i % 4, COATS[i], 1.0, 0.0)
				var w := 6.0 * sin(clock * 0.5 + i)
				c.draw_line(p + Vector2(-6, -8), p + Vector2(-17 + w, -44), COATS[i].darkened(0.2), 8.0)
				c.draw_line(p + Vector2(-27 + w, -50), p + Vector2(-7 + w, -56), LINE, 9.0)
				c.draw_line(p + Vector2(-26 + w, -50), p + Vector2(-8 + w, -56), Color("8c5a34"), 5.0)
			2:   # grandmother with a bun and her gourd of mate
				_person(c, p, 3, COATS[0], 2.0, 0.0)
				c.draw_circle(p + Vector2(-15, -10), 7.0, LINE)
				c.draw_circle(p + Vector2(-15, -10), 5.0, Color("9a5f30"))
				c.draw_line(p + Vector2(-13, -15), p + Vector2(-5, -30), Color("e8e0f0"), 2.5)
			3:   # reads, sees nothing of all this
				_person(c, p, 2, COATS[6], 0.0, 0.0)
				c.draw_rect(Rect2(p.x - 25, p.y - 34, 50, 33), LINE)
				c.draw_rect(Rect2(p.x - 23, p.y - 32, 46, 29), Color("f4ecdc"))
				for k in 4:
					c.draw_line(p + Vector2(-19, -26 + k * 6), p + Vector2(-3, -26 + k * 6), Color("9a90a4"), 2.0)
					c.draw_line(p + Vector2(3, -26 + k * 6), p + Vector2(19, -26 + k * 6), Color("9a90a4"), 2.0)
			4:   # two friends
				_person(c, p + Vector2(12, 0), 0, COATS[4], 1.0, 0.0)
				_person(c, p + Vector2(-13, 4), 1, COATS[2], 2.0, 0.0)
			6:   # a dog of good family
				c.draw_line(p + Vector2(4, 0), p + Vector2(0, -26), LINE, 24.0)
				c.draw_line(p + Vector2(4, 0), p + Vector2(0, -26), Color("f2ece4"), 18.0)
				c.draw_line(p + Vector2(0, -28), p + Vector2(-16, -24), Color("f2ece4"), 10.0)
				c.draw_circle(p + Vector2(-21, -25), 3.5, LINE)
				c.draw_circle(p + Vector2(-4, -31), 2.2, LINE)
				c.draw_line(p + Vector2(8, -36), p + Vector2(18, -26), Color("6a4a3c"), 9.0)
			7:
				_person(c, p, 2, COATS[3], 0.0, 0.0)
		_shine(c, x, 60.0)
	if to > 820.0:
		_glass(c, 814.0, 62.0)
		_person(c, Vector2(846, -188), 1, COATS[5], 2.0, 0.0)
		_shine(c, 814.0, 62.0)

func _glass(c: CanvasItem, x: float, wide: float) -> void:
	c.draw_rect(Rect2(x - 3, -271, wide + 6, 87), LINE)
	c.draw_rect(Rect2(x, -268, wide, 81), WARM)
	c.draw_rect(Rect2(x, -268, wide, 34), Color("ffe9b0"))

func _shine(c: CanvasItem, x: float, wide: float) -> void:
	c.draw_colored_polygon(PackedVector2Array([Vector2(x + 6, -187), Vector2(x + 34, -268), Vector2(x + 44, -268), Vector2(x + 16, -187)]), Color(1, 1, 1, 0.26))
	c.draw_rect(Rect2(x, -268, wide, 10), Color("c98a58"))
	c.draw_line(Vector2(x, -258), Vector2(x + wide, -258), LINE, 2.0)
	c.draw_line(Vector2(x - 4, -184), Vector2(x + wide + 4, -184), LINE, 4.0)

## A bust behind the glass. hair: 0 short, 1 full, 2 with a bun.
func _person(c: CanvasItem, at: Vector2, skin: int, coat: Color, hair: float, push: float) -> void:
	c.draw_colored_polygon(PackedVector2Array([at + Vector2(-20, 4), at + Vector2(-17, -13), at + Vector2(-8, -20), at + Vector2(8, -20), at + Vector2(17, -13), at + Vector2(20, 4)]), coat)
	c.draw_line(at + Vector2(-14, -12), at + Vector2(-8, -17), coat.lightened(0.3), 3.0)
	var head := at + Vector2(push, -34)
	var dark := Color("5a3424") if hair < 1.5 else Color("d9d0dc")
	c.draw_circle(head + Vector2(1, -2), 14.5, dark)
	if hair > 1.5:
		c.draw_circle(head + Vector2(12, -12), 7.0, dark)
	c.draw_circle(head + Vector2(-2, 2), 11.5, SKINS[skin])
	c.draw_circle(head + Vector2(-7, 0), 1.6, LINE)
	c.draw_circle(head + Vector2(1, 0), 1.6, LINE)
	c.draw_line(head + Vector2(-7, 7), head + Vector2(0, 7), Color("8a3040"), 2.0)
