extends RefCounted
## The drawn things: bough, pine nut, cone, jay. Shapes are made once from constants; painting them changes nothing.
const LINE := Color("1b1020")
const BARK := Color("7c4636")
const BARK_LIT := Color("c98457")
const LEAF := Color("2c4438")
const LEAF_MID := Color("4f7140")
const LEAF_LIT := Color("d2bd52")
const SHELL := Color("a33d22")
const SHELL_LIT := Color("e2793c")
const TIP := Color("ffe0a3")
const HUSK := Color("6f5130")
const HUSK_LIT := Color("c39a55")
const BLUE := Color("2b62d6")
const BLUE_LIT := Color("62a8ff")
const BLUE_DARK := Color("1c3a8f")
const HOOD := Color("20203c")

## Where the tufts of the bough sit, from its tip, and their size.
const TUFTS := [[Vector2(232, 0), 0.9, 1], [Vector2(150, 2), 1.05, 2], [Vector2(172, 44), 0.6, 3], [Vector2(84, 14), 0.95, 4], [Vector2(28, -4), 0.8, 5], [Vector2(0, 30), 1.0, 6]]
const TWIGS := [[Vector2(258, 32), Vector2(240, 22), Vector2(232, 4)], [Vector2(190, 45), Vector2(162, 34), Vector2(150, 8)], [Vector2(120, 50), Vector2(94, 40), Vector2(84, 18)],
	[Vector2(70, 48), Vector2(40, 28), Vector2(28, 2)]]

var bough := PackedVector2Array()
var bough_lit := PackedVector2Array()
var needles: Array = []     # for each tuft: long dark, middle, lit ends
var nut := PackedVector2Array()
var nut_lit := PackedVector2Array()
var nut_tip := PackedVector2Array()
var cone := PackedVector2Array()
var cone_lit := PackedVector2Array()
var cone_cut := PackedVector2Array()
var cone_points := PackedVector2Array()

func _init() -> void:
	var way := PackedVector2Array([Vector2(420, -40), Vector2(330, 6), Vector2(258, 32), Vector2(190, 45), Vector2(120, 50), Vector2(70, 48), Vector2(30, 43), Vector2(2, 32)])
	bough = strip(way, [16.0, 13.0, 10.5, 9.0, 7.5, 6.0, 4.5, 3.0])
	for i in way.size():
		bough_lit.append(way[i] + Vector2(-1, -5.0 + 0.5 * i))
	for t in TUFTS:
		needles.append(_needles(t[2]))
	for i in 18:
		var a := TAU * i / 18.0
		var fat := 5.4 * (1.0 + 0.34 * cos(a)) if cos(a) < 0.0 else 5.4 * (1.0 + 0.1 * cos(a))
		nut.append(Vector2(cos(a) * 11.0 - (2.5 if cos(a) < -0.85 else 0.0), sin(a) * fat))
	for i in 12:
		var a := TAU * i / 12.0
		nut_lit.append(Vector2(1.0 + cos(a) * 7.0, -1.6 + sin(a) * 2.5))
	nut_tip = PackedVector2Array([Vector2(-13.5, 0), Vector2(-9, -3.4), Vector2(-6, -3.7), Vector2(-7.4, 0), Vector2(-6, 3.7), Vector2(-9, 3.4)])
	for i in 32:
		var a := TAU * i / 32.0
		var r := 18.5 if i % 2 == 0 else 21.0
		cone.append(Vector2(cos(a) * r, sin(a) * r * 0.96))
	for i in 20:
		var a := TAU * i / 20.0
		cone_lit.append(Vector2(-3.5 + cos(a) * 13.0, -4.0 + sin(a) * 12.0))
	for way_n in [-1.0, 1.0]:
		for i in 5:
			var off := (i - 2) * 8.0
			for k in 5:
				for e in [k, k + 1]:
					var v: float = (e / 5.0 - 0.5) * 34.0
					var bend: float = off * (1.0 - v * v / 520.0) + way_n * v * 0.55
					var p := Vector2(bend, v)
					cone_cut.append(p.limit_length(18.0))
	for row in 5:
		for i in 5:
			var p := Vector2((i - 2 + 0.5 * (row % 2)) * 7.4, (row - 2) * 7.0 - 1.5)
			if p.length() < 14.5:
				cone_points.append(p)
				cone_points.append(p + Vector2(-2.6, -2.8))

## The outline of a tapered tube.
static func strip(way: PackedVector2Array, half: Array) -> PackedVector2Array:
	var left := PackedVector2Array()
	var right := PackedVector2Array()
	for i in way.size():
		var side := (way[mini(i + 1, way.size() - 1)] - way[maxi(i - 1, 0)]).orthogonal().normalized()
		left.append(way[i] + side * float(half[i]))
		right.append(way[i] - side * float(half[i]))
	right.reverse()
	left.append_array(right)
	return left

func _dice(n: int) -> float:
	var v := (n * 374761393 + 668265263) & 0x7fffffff
	v = ((v ^ (v >> 13)) * 1274126177) & 0x7fffffff
	return float((v ^ (v >> 16)) % 10007) / 10006.0

## A tuft of araucaria: fingers of leaves from one point, long at the sides and up, short below.
func _needles(key: int) -> Array:
	var deep := PackedVector2Array()
	var middle := PackedVector2Array()
	var lit := PackedVector2Array()
	for i in 25:
		var a := -PI * 0.5 + (i - 12) / 12.0 * 2.5
		var dir := Vector2(cos(a), sin(a) * 0.86)
		var far := 26.0 + 9.0 * _dice(key * 50 + i) - 7.0 * maxf(sin(a), 0.0)
		var bent := dir * far + Vector2(0, 3)
		deep.append(dir * 5.0)
		deep.append(bent)
		if i % 2 == 0 or a < 0.0:
			middle.append(dir * 9.0 + Vector2(-0.6, -0.8))
			middle.append(dir * (far - 3.0) + Vector2(-0.6, 1.6))
		if sin(a) < 0.35 and i % 2 == 0:
			lit.append(dir * (far - 11.0) + Vector2(-0.8, 0.0))
			lit.append(dir * (far - 2.0) + Vector2(-0.8, 1.0))
	for i in 9:
		var a := -PI * 0.5 + (i - 4) / 4.0 * 1.5
		var dir := Vector2(cos(a), sin(a) * 0.8)
		lit.append(dir * 7.0 + Vector2(0, -3))
		lit.append(dir * (13.0 + 4.0 * _dice(key * 50 + i + 30)) + Vector2(0, -3))
	return [deep, middle, lit]

## The bough with its tip at `at`. turn: how far the wind has bent it; late: the same some ticks later, for the tufts.
func paint_bough(c: CanvasItem, at: Vector2, turn: float, late: float, cheap: bool) -> void:
	var root := at + Vector2(420, -40)
	c.draw_set_transform(root, turn, Vector2.ONE)
	c.draw_set_transform_matrix(Transform2D(turn, root) * Transform2D(0.0, Vector2(-420, 40)))
	for t in TWIGS:
		c.draw_polyline(PackedVector2Array(t), LINE, 10.0)
		c.draw_polyline(PackedVector2Array(t), BARK, 5.0)
	c.draw_polyline(_closed(bough), LINE, 6.0)
	c.draw_colored_polygon(bough, BARK)
	c.draw_polyline(bough_lit, BARK_LIT, 3.0)
	var place := Transform2D(turn, root) * Transform2D(0.0, Vector2(-420, 40))
	for i in TUFTS.size():
		var t: Array = TUFTS[i]
		var size: float = t[1]
		var set_n: Array = needles[i]
		c.draw_set_transform_matrix(place * Transform2D(late * (2.2 + 0.4 * i), Vector2(size, size), 0.0, t[0]))
		c.draw_multiline(set_n[0], LINE, 9.0)
		c.draw_multiline(set_n[0], LEAF, 5.2)
		if not cheap:
			c.draw_multiline(set_n[1], LEAF_MID, 3.4)
		c.draw_multiline(set_n[2], LEAF_LIT, 2.4)
	c.draw_set_transform(Vector2.ZERO)

func _closed(p: PackedVector2Array) -> PackedVector2Array:
	var q := p.duplicate()
	q.append(p[0])
	return q

func paint_nut(c: CanvasItem, at: Vector2, angle: float, size: Vector2, white: bool, fade: float) -> void:
	c.draw_set_transform_matrix(Transform2D(0.0, size, 0.0, at) * Transform2D(angle, Vector2.ZERO))
	c.draw_polyline(_closed(nut), Color(LINE, fade), 4.6, true)
	c.draw_colored_polygon(nut, Color(Color.WHITE if white else SHELL, fade))
	if not white:
		c.draw_colored_polygon(nut_lit, Color(SHELL_LIT, fade))
		c.draw_colored_polygon(nut_tip, Color(TIP, fade))
		c.draw_line(Vector2(1, -2.9), Vector2(5, -2.5), Color(1, 0.95, 0.85, fade), 1.6)
	c.draw_set_transform(Vector2.ZERO)

func paint_cone(c: CanvasItem, at: Vector2, angle: float, size: Vector2, white: bool) -> void:
	c.draw_set_transform(at, angle, size)
	c.draw_polyline(_closed(cone), LINE, 6.0, true)
	c.draw_colored_polygon(cone, Color.WHITE if white else HUSK)
	if not white:
		c.draw_colored_polygon(cone_lit, Color("93703c"))
		c.draw_multiline(cone_cut, Color("3a2726"), 1.8)
		c.draw_multiline(cone_points, HUSK_LIT, 2.8)
	c.draw_set_transform(Vector2.ZERO)

# ---------------------------------------------------------------- the jay: faces right, feet at 0, 0

func _part(c: CanvasItem, p: PackedVector2Array, col: Color) -> void:
	c.draw_polyline(_closed(p), LINE, 4.4, true)
	c.draw_colored_polygon(p, col)

func _wing(c: CanvasItem, at: Vector2, lift: float, col: Color, tips: Color) -> void:
	# lift 1 = up, -1 = down; the hand of the wing bends later than the arm
	var arm := Vector2(-10, -26.0 * lift)
	var hand := arm + Vector2(-16, -20.0 * lift + 8.0 * absf(lift) - 3.0)
	var p := PackedVector2Array([at + Vector2(9, 0), at + arm + Vector2(9, 0), at + hand, at + hand + Vector2(-6, 7), at + arm + Vector2(-16, 6), at + Vector2(-13, 3)])
	if absf(lift) < 0.12:
		p = PackedVector2Array([at + Vector2(9, 0), at + Vector2(-8, -6), at + Vector2(-30, -5), at + Vector2(-32, 1), at + Vector2(-13, 5)])
	_part(c, p, col)
	c.draw_line(at + arm * 0.8 + Vector2(-2, 3 * lift), at + hand + Vector2(1, 3), tips, 3.0)

## air: 0 stands, 1 flies. flap -1..1. dip: 0..1 the head goes to the floor. look: 0 profile, 1 at us. lean: rotation of the body.
func paint_jay(c: CanvasItem, at: Vector2, dir: float, size: Vector2, air: float, flap: float, dip: float, look: float, lean: float, holds: bool) -> void:
	var base := Transform2D(0.0, Vector2(dir * size.x, size.y), 0.0, at)
	var hub := Vector2(0, -21)
	var turn := lean + dip * 0.75
	c.draw_set_transform_matrix(base)
	if air < 0.6:
		for x in [-3.0, 5.0]:
			c.draw_line(Vector2(x, -14), Vector2(x + 1, -1), LINE, 4.0)
			c.draw_line(Vector2(x - 4, -1), Vector2(x + 7, -1), LINE, 3.0)
	c.draw_set_transform_matrix(base * Transform2D(turn, hub))
	if air > 0.3:
		_wing(c, Vector2(4, -7), flap, BLUE_DARK, BLUE)
	var drop := 5.0 * (1.0 - air)
	_part(c, PackedVector2Array([Vector2(-14, -6), Vector2(-44, -3 + drop), Vector2(-50, 3 + drop), Vector2(-42, 7 + drop), Vector2(-14, 6)]), BLUE_DARK)
	c.draw_line(Vector2(-16, -3), Vector2(-44, 1 + drop), BLUE, 3.4)
	_part(c, PackedVector2Array([Vector2(-19, -1), Vector2(-11, -10), Vector2(2, -14), Vector2(14, -12), Vector2(19, -4), Vector2(15, 6), Vector2(3, 11), Vector2(-11, 8)]), BLUE)
	c.draw_colored_polygon(PackedVector2Array([Vector2(-14, -4), Vector2(-8, -9), Vector2(3, -12), Vector2(10, -10), Vector2(3, -6), Vector2(-8, -3)]), BLUE_LIT)
	# the black bib and the head, which nods against the body
	c.draw_colored_polygon(PackedVector2Array([Vector2(7, -13), Vector2(19, -10), Vector2(19, -2), Vector2(14, 6), Vector2(9, 0)]), HOOD)
	c.draw_set_transform_matrix(base * Transform2D(turn, hub) * Transform2D(-turn * 0.35, Vector2(17, -17)))
	var nose := lerpf(1.0, 0.25, look)
	if holds:
		c.draw_colored_polygon(PackedVector2Array([Vector2(16, 0), Vector2(20, -5), Vector2(26, -4), Vector2(29, 2), Vector2(26, 7), Vector2(19, 6)]), LINE)
		c.draw_colored_polygon(PackedVector2Array([Vector2(18, 0), Vector2(21, -3), Vector2(25, -2), Vector2(27, 2), Vector2(25, 5), Vector2(20, 4)]), SHELL_LIT)
	_part(c, PackedVector2Array([Vector2(6, -4), Vector2(6 + 16 * nose, -1 + 4 * look), Vector2(6, 5)]), Color("4a4660"))
	_part(c, PackedVector2Array([Vector2(-9, 5), Vector2(-11, -3), Vector2(-7, -10), Vector2(-1, -12), Vector2(7, -18), Vector2(8, -10), Vector2(11, -4), Vector2(10, 4), Vector2(3, 9), Vector2(-4, 9)]), HOOD)
	c.draw_line(Vector2(-7, -6), Vector2(1, -10), Color("4b5690"), 3.0)
	if look > 0.5:
		c.draw_circle(Vector2(-3.5, -2), 3.4, Color("ffd24a"))
		c.draw_circle(Vector2(-3.2, -2), 1.8, LINE)
	c.draw_circle(Vector2(5, -2), 3.4, Color("ffd24a"))
	c.draw_circle(Vector2(5.4, -2), 1.8, LINE)
	c.draw_circle(Vector2(4.4, -3.2), 0.9, Color.WHITE)
	c.draw_set_transform_matrix(base * Transform2D(turn, hub))
	if air > 0.3:
		_wing(c, Vector2(2, -4), flap, BLUE, BLUE_LIT)
	else:
		_part(c, PackedVector2Array([Vector2(8, -7), Vector2(-8, -9), Vector2(-30, 0), Vector2(-28, 5), Vector2(-8, 5), Vector2(5, 2)]), BLUE_DARK.lerp(BLUE, 0.45))
		c.draw_line(Vector2(5, -5), Vector2(-10, -6), BLUE_LIT, 2.6)
		c.draw_line(Vector2(-2, 0), Vector2(-26, 2), LINE, 1.8)
	c.draw_set_transform(Vector2.ZERO)
