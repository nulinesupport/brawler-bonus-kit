extends RefCounted
## The drawings of pine_nuts: araucaria boughs, cones, nuts, basket, jay, fighter with a basket.
## Nothing here remembers the game: the arrays below are shapes built once from constants.
const Ink := preload("res://pieces/pine_nuts/ink.gd")
const LINE := Color("1b1020")
const CLOTH := [Color("21b8a6"), Color("ff8a3c")]
const TRIM := [Color("ffe36b"), Color("fff1d6")]
const PANTS := [Color("2d3f7d"), Color("5b3568")]
const SKIN := [Color("c98a5c"), Color("eab088")]
const HAIR := [Color("2e1c26"), Color("9c3b22")]
const GOLDEN := 2.39996

var nut_ink: PackedVector2Array
var nut_body: PackedVector2Array
var nut_low: PackedVector2Array
var nut_tip: PackedVector2Array
var pile: Array = []            # [x, y, angle] of the n-th nut of a heap, y up from the rim
var cones := {}                 # how far open -> [scales, tones, edges]
var spikes: PackedVector2Array
var tuft_ink: PackedVector2Array
var tuft_mid: PackedVector2Array
var tuft_top: PackedVector2Array
var tuft_dark: PackedVector2Array
var tuft_lit: PackedVector2Array
var tuft_gold: PackedVector2Array
var basket_ink: PackedVector2Array
var basket_body: PackedVector2Array
var basket_shade: PackedVector2Array
var weave_dark: PackedVector2Array
var weave_lit: PackedVector2Array
var skull: PackedVector2Array
var hair: Array = []
var jay_body: PackedVector2Array
var jay_belly: PackedVector2Array
var jay_head: PackedVector2Array
var jay_wing: PackedVector2Array
var oval: PackedVector2Array
var husk: PackedVector2Array

func _init() -> void:
	nut_ink = Ink.smooth(PackedVector2Array([Vector2(-17, -3), Vector2(-4, -8), Vector2(9, -9.5), Vector2(17, -4), Vector2(18, 3), Vector2(9, 9), Vector2(-4, 7), Vector2(-17, 3)]), 2)
	nut_body = Ink.smooth(PackedVector2Array([Vector2(-14.5, -1.5), Vector2(-4, -5.6), Vector2(9, -7), Vector2(14.6, -2.5), Vector2(15, 2), Vector2(8, 6.6), Vector2(-4, 4.8), Vector2(-14.5, 1.5)]), 2)
	nut_low = PackedVector2Array([Vector2(-6, 1.5), Vector2(8, 2.2), Vector2(14.5, 0.5), Vector2(14, 3.2), Vector2(8, 6.4), Vector2(-4, 4.6)])
	nut_tip = PackedVector2Array([Vector2(-14.8, -1.6), Vector2(-7, -4.4), Vector2(-5, 0), Vector2(-7, 3.8), Vector2(-14.8, 1.6)])
	var rows := [5, 5, 5, 4, 4, 4, 3, 3, 3, 2, 2, 2, 1, 1, 1]
	for r in rows.size():
		for i in int(rows[r]):
			var n := pile.size()
			var way := (i - (int(rows[r]) - 1) * 0.5) if r % 2 == 0 else ((int(rows[r]) - 1) * 0.5 - i)
			pile.append([way * 12.0 + (dice(n) - 0.5) * 5.0, 5.0 + r * 8.2 + dice(n + 90) * 3.0, dice(n + 50) * 1.5 - 0.75 + (PI if dice(n + 70) > 0.5 else 0.0)])
	for i in 44:
		var a := TAU * i / 44.0
		var r := 1.13 if i % 2 == 0 else 0.97
		spikes.append(Vector2(cos(a + (0.05 if i % 2 == 0 else 0.0)), sin(a + (0.05 if i % 2 == 0 else 0.0))) * r)
	_tuft()
	basket_ink = Ink.smooth(PackedVector2Array([Vector2(-38, -2), Vector2(-34, 20), Vector2(-27, 41), Vector2(-12, 46), Vector2(12, 46), Vector2(27, 41), Vector2(34, 20), Vector2(38, -2)]), 3)
	basket_body = Ink.smooth(PackedVector2Array([Vector2(-34, 0), Vector2(-31, 19), Vector2(-24.5, 38.5), Vector2(-11, 43), Vector2(11, 43), Vector2(24.5, 38.5), Vector2(31, 19), Vector2(34, 0)]), 3)
	basket_shade = PackedVector2Array([Vector2(12, 4), Vector2(33, 4), Vector2(30, 20), Vector2(24, 37), Vector2(11, 42), Vector2(-10, 42), Vector2(6, 34), Vector2(13, 20)])
	for row in 5:
		var y := 8.0 + row * 7.6
		var half := 32.0 - row * 2.2 - (2.0 if row == 4 else 0.0)
		for i in 7:
			var x := -half + (i + (0.5 if row % 2 == 0 else 0.0)) * half * 2.0 / 7.0
			var to := minf(x + half * 0.2, half)
			weave_dark.append_array([Vector2(x, y + 2.6), Vector2(to, y + 2.6)])
			weave_lit.append_array([Vector2(x, y - 0.6), Vector2(to, y - 0.6)])
	skull = Ink.smooth(PackedVector2Array([Vector2(-15, -4), Vector2(-9, -15), Vector2(4, -17), Vector2(14, -10), Vector2(16, -2), Vector2(19.5, 3), Vector2(15.5, 6), Vector2(13, 14), Vector2(4, 17), Vector2(-7, 12)]), 3)
	hair = [
		Ink.smooth(PackedVector2Array([Vector2(-17, 5), Vector2(-20, -7), Vector2(-15, -18), Vector2(-7, -24), Vector2(3, -23), Vector2(11, -25), Vector2(17, -16), Vector2(12, -9), Vector2(-4, -9), Vector2(-9, 3)]), 3),
		Ink.smooth(PackedVector2Array([Vector2(-14, 9), Vector2(-19, -3), Vector2(-16, -15), Vector2(-6, -22), Vector2(7, -21), Vector2(16, -13), Vector2(13, -8), Vector2(2, -11), Vector2(-7, -5), Vector2(-9, 7)]), 3)]
	jay_body = Ink.smooth(PackedVector2Array([Vector2(16, -38), Vector2(20, -26), Vector2(12, -14), Vector2(-3, -11), Vector2(-20, -17), Vector2(-24, -24), Vector2(-12, -34), Vector2(3, -42)]), 3)
	jay_belly = Ink.smooth(PackedVector2Array([Vector2(17, -29), Vector2(11, -17), Vector2(-3, -14), Vector2(-17, -18), Vector2(-4, -22), Vector2(9, -27)]), 3)
	jay_head = Ink.smooth(PackedVector2Array([Vector2(-13, 3), Vector2(-12, -8), Vector2(-3, -14), Vector2(3, -20), Vector2(9, -19), Vector2(9, -12), Vector2(14, -4), Vector2(13, 6), Vector2(9, 17), Vector2(0, 21), Vector2(-9, 13)]), 3)
	jay_wing = Ink.smooth(PackedVector2Array([Vector2(8, -35), Vector2(9, -26), Vector2(-4, -20), Vector2(-27, -13), Vector2(-20, -23), Vector2(-6, -36)]), 3)
	for i in 14:
		oval.append(Vector2(cos(TAU * i / 14.0), sin(TAU * i / 14.0)))
	husk = PackedVector2Array([Vector2(-9, 0), Vector2(-3, -5), Vector2(6, -4), Vector2(13, 0), Vector2(5, 4.5), Vector2(-3, 5)])

static func dice(n: int) -> float:
	return Ink._dice(n)

func _tuft() -> void:
	for i in 52:
		var a := TAU * i / 52.0
		var out := 1.0 if i % 2 == 0 else 0.8
		out *= 0.9 + 0.16 * dice(i)
		var at := Vector2(cos(a), sin(a) * 0.86 - 0.02) * out
		tuft_ink.append(at)
	for i in 52:
		tuft_mid.append(tuft_ink[i] * 0.93)
	for i in 40:
		var a := TAU * i / 40.0
		tuft_top.append(Vector2(-0.05, -0.2) + Vector2(cos(a) * 0.8, sin(a) * 0.56) * (1.0 if i % 2 == 0 else 0.74) * (0.9 + 0.16 * dice(i + 60)))
	for i in 17:   # the fingers of the leaves run out from the heart of the tuft
		var a := PI * 0.05 + PI * 0.9 * i / 16.0
		tuft_dark.append_array([Vector2(cos(a), sin(a)) * 0.22 + Vector2(0, 0.08), Vector2(cos(a) * 0.8, sin(a) * 0.68) * (0.85 + 0.2 * dice(i))])
	for i in 19:
		var a := -PI * 1.04 + PI * 1.08 * i / 18.0
		tuft_lit.append_array([Vector2(cos(a), sin(a)) * 0.26 + Vector2(0, 0.05), Vector2(cos(a) * 0.86, sin(a) * 0.74) * (0.82 + 0.22 * dice(i + 9))])
	for i in 15:
		var a := -PI * 0.98 + PI * 0.94 * i / 14.0
		tuft_gold.append_array([Vector2(cos(a) * 0.55, sin(a) * 0.48), Vector2(cos(a) * 0.86, sin(a) * 0.76) * (0.84 + 0.2 * dice(i + 29))])

# ---------------------------------------------------------------- the tree

## A tuft of araucaria leaves, r px wide to each side.
func tuft(c: CanvasItem, at: Vector2, r: float, turn: float) -> void:
	c.draw_set_transform(at, turn, Vector2(r, r))
	c.draw_colored_polygon(tuft_ink, LINE)
	c.draw_colored_polygon(tuft_mid, Color("21452b"))
	c.draw_multiline(tuft_dark, Color("142a22"), 0.075)
	c.draw_colored_polygon(tuft_top, Color("3f6c2a"))
	c.draw_multiline(tuft_lit, Color("6f8c2b"), 0.085)
	c.draw_multiline(tuft_gold, Color("c9ab35"), 0.06)
	c.draw_set_transform(Vector2.ZERO)

## A bough: line of joints, thick at the first.
func bough(c: CanvasItem, line: PackedVector2Array, a: float, b: float) -> void:
	Ink.ribbon(c, line, a, b, Color("7a3f26"), 2.8, 0.0, 0.0)
	var lit := PackedVector2Array()
	var low := PackedVector2Array()
	var n := line.size()
	for i in n:
		var r := lerpf(a, b, float(i) / (n - 1))
		lit.append(line[i] + Vector2(0, -r * 0.5))
		low.append(line[i] + Vector2(0, r * 0.62))
	c.draw_polyline(low, Color("4b2526"), b * 0.8)
	c.draw_polyline(lit, Color("d9843c"), b * 0.6)
	for i in range(1, n - 1):   # rings of the bark
		var r := lerpf(a, b, float(i) / (n - 1))
		c.draw_line(line[i] + Vector2(-2, -r), line[i] + Vector2(2, r * 0.5), Color("4b2526"), 1.6)

func _cone_shapes(step: int) -> Array:
	if cones.has(step):
		return cones[step]
	var open := step / 6.0
	var scales := []
	var tones := []
	var edges := PackedVector2Array()
	var many := 30
	for k in many:
		var i := many - 1 - k            # the outer ones first, the middle on top
		var a := i * GOLDEN
		var far := sqrt((i + 0.35) / many)
		var dir := Vector2(cos(a), sin(a))
		var side := dir.orthogonal()
		var mid := dir * far * (0.86 + 0.2 * open) + Vector2(0, 0.06) * (1.0 - far)
		var long := (0.24 + 0.05 * far) * (1.0 - 0.12 * open)
		var wide := (0.2 + 0.06 * far) * (1.0 - 0.34 * open)
		var tip := mid + dir * long * (1.05 + 0.55 * open)
		var p := PackedVector2Array([mid - dir * long * 0.8, mid + side * wide, mid + side * wide * 0.35 + dir * long * 0.62, tip, mid - side * wide * 0.35 + dir * long * 0.62, mid - side * wide])
		scales.append(p)
		var lit := -mid.x * 0.5 - mid.y * 0.95
		tones.append(2 if lit > 0.36 else 1 if lit > -0.22 else 0)
		edges.append_array([p[1], p[2], p[2], p[3], p[3], p[4], p[4], p[5]])
	cones[step] = [scales, tones, edges]
	return cones[step]

## A cone of r px. heat 0 = green and shut, 1 = golden, open, about to go.
func cone(c: CanvasItem, at: Vector2, r: float, heat: float, squash: Vector2, turn: float, white: float) -> void:
	var made := _cone_shapes(clampi(int(round(heat * 6.0)), 0, 6))
	c.draw_set_transform(at, turn, squash * (r + 3.2))
	c.draw_colored_polygon(spikes, LINE)
	c.draw_set_transform(at, turn, squash * r)
	c.draw_colored_polygon(spikes, Color("39331f").lerp(Color("ffd84a"), heat * heat))
	if heat > 0.5:
		c.draw_circle(Vector2(0, 0.03), 0.62, Color("fff3b0"))
	var dark := Color("4a5228").lerp(Color("b4481f"), heat)
	var tone := [dark, Color("7d8434").lerp(Color("e27a2a"), heat), Color("b9ae4c").lerp(Color("ffc04a"), heat)]
	var scales: Array = made[0]
	var tones: Array = made[1]
	for i in scales.size():
		c.draw_colored_polygon(scales[i], tone[tones[i]])
	c.draw_multiline(made[2], Color(LINE, 0.85), 1.9 / r)
	if white > 0.0:
		c.draw_colored_polygon(spikes, Color(1, 1, 0.9, white))
	c.draw_set_transform(Vector2.ZERO)

# ---------------------------------------------------------------- nut and basket

func nut(c: CanvasItem, at: Transform2D) -> void:
	c.draw_set_transform_matrix(at)
	c.draw_colored_polygon(nut_ink, LINE)
	c.draw_colored_polygon(nut_body, Color("b94a24"))
	c.draw_colored_polygon(nut_low, Color("7e2a1c"))
	c.draw_colored_polygon(nut_tip, Color("f6dba0"))
	c.draw_line(Vector2(-3, -3), Vector2(9, -4), Color("f59a58"), 2.0)

## One nut inside a heap: a little cheaper.
func _heap_nut(c: CanvasItem, at: Transform2D, tone: Color) -> void:
	c.draw_set_transform_matrix(at)
	c.draw_colored_polygon(nut_ink, LINE)
	c.draw_colored_polygon(nut_body, tone)
	c.draw_colored_polygon(nut_tip, Color("f6dba0"))
	c.draw_line(Vector2(-2, -2.6), Vector2(9, -3.6), tone.lightened(0.35), 2.2)

## How high the heap of n nuts stands above the rim.
func heap_high(n: int) -> float:
	return 0.0 if n <= 0 else float(pile[mini(n, pile.size()) - 1][1]) + 5.0

## The heap: sway leans it (more at the top), hop lifts it, fresh = ticks since the last nut fell in.
func heap(c: CanvasItem, base: Transform2D, n: int, sway: float, hop: float, fresh: float, seed_n: int) -> void:
	var many := mini(n, pile.size())
	c.draw_set_transform_matrix(base)
	if many > 0:
		c.draw_colored_polygon(PackedVector2Array([Vector2(-30, 2), Vector2(-24, -9), Vector2(24, -9), Vector2(30, 2)]), Color("4a1a18"))
	for i in many:
		var one: Array = pile[i]
		var up: float = one[1]
		var u := up / 100.0
		var lift := hop * (0.25 + u) + (6.0 * (1.0 - fresh / 8.0) if fresh < 8.0 and i > many - 4 else 0.0)
		var x: float = one[0] + sway * u * u * 34.0
		var tone := Color("b94a24") if dice(i + seed_n) > 0.45 else Color("9c381f")
		_heap_nut(c, base * Transform2D(float(one[2]) + sway * u * 0.5, Vector2(0.92, 0.92), 0.0, Vector2(x, -up - lift)), tone)

func basket_back(c: CanvasItem, base: Transform2D) -> void:
	c.draw_set_transform_matrix(base * Transform2D(0.0, Vector2(36, 9), 0.0, Vector2.ZERO))
	c.draw_colored_polygon(oval, LINE)
	c.draw_set_transform_matrix(base * Transform2D(0.0, Vector2(32, 6.5), 0.0, Vector2(0, 0.5)))
	c.draw_colored_polygon(oval, Color("5b2f25"))

func basket(c: CanvasItem, base: Transform2D, who: int) -> void:
	c.draw_set_transform_matrix(base)
	c.draw_colored_polygon(basket_ink, LINE)
	c.draw_colored_polygon(basket_body, Color("d99a4e"))
	c.draw_colored_polygon(basket_shade, Color("b06f35"))
	c.draw_multiline(weave_dark, Color("8a4d28"), 2.4)
	c.draw_multiline(weave_lit, Color("f3c873"), 2.6)
	# the ribbon of the player, tied in front
	var cloth: Color = CLOTH[who]
	c.draw_colored_polygon(PackedVector2Array([Vector2(-32, 13), Vector2(0, 17), Vector2(32, 13), Vector2(30, 24), Vector2(0, 28), Vector2(-30, 24)]), LINE)
	c.draw_colored_polygon(PackedVector2Array([Vector2(-31, 15), Vector2(0, 19), Vector2(31, 15), Vector2(29.5, 22), Vector2(0, 26), Vector2(-29.5, 22)]), cloth)
	c.draw_line(Vector2(-29, 16.5), Vector2(-3, 19.6), cloth.lightened(0.4), 1.8)
	for side in [-1.0, 1.0]:
		c.draw_colored_polygon(PackedVector2Array([Vector2(0, 21), Vector2(side * 13, 13), Vector2(side * 14, 28)]), LINE)
		c.draw_colored_polygon(PackedVector2Array([Vector2(side * 1.5, 21), Vector2(side * 11, 15.5), Vector2(side * 11.6, 25.5)]), cloth.lightened(0.12))
	c.draw_circle(Vector2(0, 21), 4.2, LINE)
	c.draw_circle(Vector2(0, 21), 2.6, cloth.lightened(0.3))
	# the plaited rim
	var rim := PackedVector2Array()
	for i in 9:
		var u := i / 8.0
		rim.append(Vector2(-35 + 70 * u, 6.5 * sin(PI * u)))
	c.draw_polyline(rim, LINE, 12.0)
	c.draw_circle(rim[0], 6.0, LINE)
	c.draw_circle(rim[8], 6.0, LINE)
	c.draw_polyline(rim, Color("d99a4e"), 7.0)
	c.draw_circle(rim[0], 3.5, Color("e8b05c"))
	c.draw_circle(rim[8], 3.5, Color("b97a3a"))
	var twist := PackedVector2Array()
	for i in 8:
		twist.append_array([rim[i] + Vector2(1, 3), rim[i] + Vector2(6, -3)])
	c.draw_multiline(twist, Color("8a4d28"), 1.8)

# ---------------------------------------------------------------- the jay

## p: a tilt, sq scale, head (offset), nod (turn of the head), beak 0..1, lid 0 wide .. 1 shut, cross (angry brow), wing "fold" "fly" "hip",
## w -1 down .. 1 up, tail angle, leg "stand" "tuck" "reach", puff, took. White = the flash of a fright.
func jay(c: CanvasItem, at: Vector2, dir: float, p: Dictionary) -> void:
	var sq: Vector2 = p.get("sq", Vector2.ONE)
	var tilt: float = p.get("a", 0.0)
	var foot := Transform2D(0.0, Vector2(dir * 1.12, 1.12), 0.0, at)
	var body := foot * Transform2D(tilt, sq, 0.0, Vector2.ZERO).translated(Vector2(0, -26)) * Transform2D(0.0, Vector2(0, 26))
	var wing: String = p.get("wing", "fold")
	var w: float = p.get("w", 0.0)
	var blue := Color("2f7be8")
	var deep := Color("1f4bb0")
	var pale := Color("7cc0ff")
	var leg: String = p.get("leg", "stand")
	c.draw_set_transform_matrix(body)
	if wing == "fly":
		_jay_wing(c, Vector2(3, -34), w, deep.darkened(0.15), 0.86, -5.0)
	elif wing == "hip":
		_elbow(c, Vector2(9, -34), Vector2(24, -26), Vector2(12, -19), deep)
	# legs
	if leg == "tuck":
		c.draw_polyline(PackedVector2Array([Vector2(-6, -13), Vector2(-13, -8), Vector2(-19, -9)]), LINE, 4.0)
	else:
		var stamp: float = p.get("stamp", 0.0)
		c.draw_set_transform_matrix(foot)
		for k in 2:
			var from := foot.affine_inverse() * body * Vector2(-4 + k * 9, -14)
			var to := Vector2(-5 + k * 11, 0) if leg == "stand" else from + Vector2(6, 15)
			if k == 1:
				to.y -= stamp * 11.0
				to.x += stamp * 4.0
			var knee := (from + to) * 0.5 + Vector2(-4, 0)
			c.draw_polyline(PackedVector2Array([from, knee, to]), LINE, 4.6)
			c.draw_multiline(PackedVector2Array([to, to + Vector2(9, 1), to, to + Vector2(6, 3), to, to + Vector2(-6, 1)]), LINE, 3.2)
		c.draw_set_transform_matrix(body)
	# tail: three long feathers, they spread
	var tail: float = p.get("tail", 0.0)
	var fan: float = p.get("fan", 0.0)
	for k in 3:
		var a := PI - tail - 0.32 + (k - 1) * (0.07 + 0.3 * fan)
		var d := Vector2(cos(a), sin(a))
		var s := d.orthogonal()
		var root := Vector2(-17, -21)
		var end := root + d * (42.0 - absf(k - 1) * 4.0)
		c.draw_colored_polygon(PackedVector2Array([root + s * 6.5, end + s * 8.0 - d * 6, end + d * 3.0, end - s * 8.0 - d * 6, root - s * 6.5]), LINE)
		c.draw_colored_polygon(PackedVector2Array([root + s * 4, end + s * 5.0 - d * 6, end, end - s * 5.0 - d * 6, root - s * 4]), [deep, blue, blue.lightened(0.12)][k])
		c.draw_line(root + d * 6, end - d * 5, Color("16296b"), 1.6)
	# body
	var puff: float = p.get("puff", 0.0)
	if puff > 0.05:
		var fluff := PackedVector2Array()
		for i in 24:
			var a := TAU * i / 24.0
			fluff.append(Vector2(-2, -27) + Vector2(cos(a) * 24, sin(a) * 19) * (1.0 + puff * (0.32 if i % 2 == 0 else 0.05)))
		c.draw_colored_polygon(fluff, LINE)
		var inside := PackedVector2Array()
		for q in fluff:
			inside.append(Vector2(-2, -27) + (q - Vector2(-2, -27)) * 0.89)
		c.draw_colored_polygon(inside, blue)
	c.draw_polyline(_shut(jay_body), LINE, 6.0)
	c.draw_colored_polygon(jay_body, blue)
	c.draw_colored_polygon(jay_belly, deep)
	c.draw_line(Vector2(-13, -30), Vector2(1, -38), pale, 2.6)
	# head
	var head: Vector2 = p.get("head", Vector2.ZERO)
	var nod: float = p.get("nod", 0.0)
	var frame := body * Transform2D(nod, Vector2(13, -44) + head)
	c.draw_set_transform_matrix(frame)
	_jay_head(c, p, frame)
	c.draw_set_transform_matrix(body)
	if wing == "fly":
		_jay_wing(c, Vector2(1, -33), w, blue, 1.0, 0.0)
	elif wing == "hip":
		_elbow(c, Vector2(0, -36), Vector2(-18, -31), Vector2(-3, -20), blue)
	else:
		c.draw_polyline(_shut(jay_wing), LINE, 4.4)
		c.draw_colored_polygon(jay_wing, Color("2460cf"))
		c.draw_multiline(PackedVector2Array([Vector2(4, -30), Vector2(-14, -21), Vector2(2, -25), Vector2(-18, -16), Vector2(-4, -33), Vector2(-15, -26)]), Color("16296b"), 1.8)
		c.draw_line(Vector2(-5, -34), Vector2(6, -33), pale, 2.4)
	var white: float = p.get("white", 0.0)
	if white > 0.0:
		c.draw_colored_polygon(jay_body, Color(1, 1, 1, white))
	c.draw_set_transform(Vector2.ZERO)

func _shut(line: PackedVector2Array) -> PackedVector2Array:
	var out := line.duplicate()
	out.append(line[0])
	out.append(line[1])
	return out

func _jay_head(c: CanvasItem, p: Dictionary, keep: Transform2D) -> void:
	var beak: float = p.get("beak", 0.0)
	var took: int = p.get("took", 0)
	var up := Vector2(28, -3 - 9 * beak)
	var low := Vector2(24, 4 + 11 * beak)
	if beak > 0.15:
		c.draw_colored_polygon(PackedVector2Array([Vector2(8, 0), up, low]), Color("c93f4b"))
	c.draw_colored_polygon(PackedVector2Array([Vector2(8, 0), low + Vector2(4, 0), low + Vector2(-4, 5), Vector2(6, 9)]), LINE)
	c.draw_colored_polygon(PackedVector2Array([Vector2(9, 2.5), low + Vector2(0, 0.8), low + Vector2(-5, 2.6), Vector2(8, 6.5)]), Color("4d4660"))
	if took > 0:
		nut(c, keep * Transform2D(1.25, Vector2(0.86, 0.86), 0.0, (up + low) * 0.5 + Vector2(1, 1)))
		c.draw_set_transform_matrix(keep)
	c.draw_colored_polygon(PackedVector2Array([Vector2(7, -10), up + Vector2(-8, -4), up + Vector2(5, 3), up + Vector2(-5, 4), Vector2(8, 3)]), LINE)
	c.draw_colored_polygon(PackedVector2Array([Vector2(9, -7), up + Vector2(-9, -1.5), up + Vector2(0, 1.6), Vector2(10, 0)]), Color("6d6684"))
	c.draw_colored_polygon(jay_head, Color("1d1730"))
	c.draw_polyline(PackedVector2Array([Vector2(-9, -7), Vector2(-2, -12), Vector2(4, -16)]), Color("5a5b9c"), 2.6)
	# the eye says what it thinks
	var lid: float = p.get("lid", 0.35)
	var look: Vector2 = p.get("look", Vector2(1.6, 0.4))
	c.draw_circle(Vector2(3.5, -3), 6.6, Color("fff7e0"))
	c.draw_circle(Vector2(3.5, -3) + look, 3.1, LINE)
	c.draw_circle(Vector2(3.0, -4) + look, 1.1, Color.WHITE)
	var cross: float = p.get("cross", 0.0)
	if lid > 0.02 or cross > 0.0:
		var y := -10.5 + 13.0 * lid
		c.draw_colored_polygon(PackedVector2Array([Vector2(-4.5, -11), Vector2(11.5, -11), Vector2(11.5, y + 4.0 * cross), Vector2(-4.5, y - 3.0 * cross + 0.6)]), Color("3a3a78"))
		c.draw_line(Vector2(-4, y - 3.0 * cross + 0.6), Vector2(11, y + 4.0 * cross), LINE, 2.0)

## An open wing seen from the side: arm, then a hand of feathers that bends late.
func _jay_wing(c: CanvasItem, root: Vector2, w: float, col: Color, size: float, shift: float) -> void:
	var a := lerpf(0.75, -1.35, w * 0.5 + 0.5)
	var b := lerpf(1.25, -1.0, w * 0.5 + 0.5) + 0.35 * w
	var arm := root + Vector2(shift - 10, 0) + Vector2(-cos(a) * 0.55, sin(a)) * 24.0 * size
	var tip := arm + Vector2(-cos(b) * 0.9, sin(b)) * 34.0 * size
	var rear := root + Vector2(-20, 7)
	var line := PackedVector2Array([root + Vector2(8, 0), arm + Vector2(5, 0), tip])
	var notch := [0.78, 0.55, 0.3]
	for k in 3:
		var on := tip.lerp(rear, 1.0 - float(notch[k]))
		line.append(on + Vector2(-7, 3) * size)
		line.append(on + Vector2(1, 1))
	line.append(rear)
	var area := 0.0
	for i in line.size():
		var q := line[(i + 1) % line.size()]
		area += line[i].x * q.y - q.x * line[i].y
	if absf(area) < 60.0:
		return
	c.draw_polyline(_shut(line), LINE, 5.0)
	for i in range(1, line.size() - 1):   # a fan of triangles: it can never cross itself
		var t := PackedVector2Array([line[0], line[i], line[i + 1]])
		if absf((t[1] - t[0]).cross(t[2] - t[0])) > 1.0:
			c.draw_colored_polygon(t, col if i < 3 else col.darkened(0.16))
	c.draw_polyline(PackedVector2Array([root + Vector2(5, 0), arm + Vector2(2, 1), tip.lerp(arm, 0.2)]), col.lightened(0.42), 2.6)

func _elbow(c: CanvasItem, from: Vector2, mid: Vector2, to: Vector2, col: Color) -> void:
	Ink.ribbon(c, PackedVector2Array([from, mid, to]), 5.5, 4.0, col, 2.4, 0.0, 0.3)

# ---------------------------------------------------------------- the fighter with a basket

## p holds the joints (x forward, y down, feet at 0). base: feet, already mirrored. The heap and the basket are drawn between the two arms.
func fighter(c: CanvasItem, base: Transform2D, who: int, p: Dictionary, m: Dictionary, clock: int) -> void:
	var cloth: Color = CLOTH[who]
	var trim: Color = TRIM[who]
	var skin: Color = SKIN[who]
	var pants: Color = PANTS[who]
	c.draw_set_transform_matrix(base)
	var hip: Vector2 = p.hip
	var chest: Vector2 = p.chest
	var head: Vector2 = p.head
	var hand_a: Vector2 = p.hand_a
	var hand_b: Vector2 = p.hand_b
	var foot_a: Vector2 = p.foot_a
	var foot_b: Vector2 = p.foot_b
	# far arm, far leg
	var sh_b := chest + Vector2(4, -4)
	_arm(c, sh_b, _joint(sh_b, hand_b, 34, 34, 1), hand_b, skin.darkened(0.22), cloth.darkened(0.3), trim.darkened(0.2))
	_leg(c, hip + Vector2(-5, 0), foot_b, pants.darkened(0.28), trim.darkened(0.3), skin.darkened(0.2), float(p.toe_b))
	_leg(c, hip + Vector2(5, 0), foot_a, pants, trim, skin, float(p.toe_a))
	# trunk: a shirt with a belt
	var lean := (chest - hip).normalized()
	var side := lean.orthogonal()
	if side.x < 0.0:
		side = -side
	var trunk := PackedVector2Array([hip - side * 15 - lean * 8, hip - side * 15 + lean * 10, chest - side * 21 + lean * 2, chest - side * 13 + lean * 16,
		chest + side * 10 + lean * 17, chest + side * 20 + lean * 3, hip + side * 16 + lean * 12, hip + side * 15 - lean * 8])
	Ink.blob(c, trunk, cloth, 3.2, 3, 0.84)
	c.draw_line(chest + side * 2 + lean * 8, hip + side * 4 + lean * 8, cloth.darkened(0.28), 2.0)
	c.draw_line(hip - side * 15 + lean * 1, hip + side * 16 + lean * 1, LINE, 9.0)
	c.draw_line(hip - side * 14 + lean * 1, hip + side * 15 + lean * 1, trim, 5.0)
	# neck and head
	Ink.ribbon(c, PackedVector2Array([chest + Vector2(1, -12), head + Vector2(-2, 8)]), 7, 6.5, skin.darkened(0.15), 2.6, 0.0, 0.0)
	c.draw_set_transform_matrix(base * Transform2D(float(p.nod), Vector2(float(p.face), 1.0), 0.0, head))
	_head(c, who, p, m, clock, skin, trim)
	# basket and heap
	var hold := base * Transform2D(float(p.tilt), Vector2(float(p.sqx), float(p.sqy)), 0.0, p.basket)
	basket_back(c, hold)
	heap(c, hold, m.n, m.sway * signf(base.x.x), m.hop, m.fresh, who * 40)
	basket(c, hold, who)
	c.draw_set_transform_matrix(base)
	# near arm over the basket
	var sh_a := chest + Vector2(-4, -3)
	_arm(c, sh_a, _joint(sh_a, hand_a, 34, 34, float(p.bend)), hand_a, skin, cloth, trim)
	c.draw_set_transform(Vector2.ZERO)

func _joint(a: Vector2, b: Vector2, len1: float, len2: float, bend: float) -> Vector2:
	var d := b - a
	var dist := clampf(d.length(), 1.0, len1 + len2 - 0.01)
	var along := (len1 * len1 - len2 * len2 + dist * dist) / (2.0 * dist)
	var out := sqrt(maxf(len1 * len1 - along * along, 0.0))
	var u := d.normalized() if d.length_squared() > 0.01 else Vector2(1, 0)
	return a + u * along + u.orthogonal() * out * bend

func _arm(c: CanvasItem, from: Vector2, elbow: Vector2, hand: Vector2, skin: Color, cloth: Color, glove: Color) -> void:
	Ink.ribbon(c, PackedVector2Array([from, elbow, hand]), 9, 6.5, skin, 2.8)
	Ink.ribbon(c, PackedVector2Array([from, from.lerp(elbow, 0.62)]), 11, 10, cloth, 2.8)
	var d := (hand - elbow).normalized()
	var s := d.orthogonal()
	c.draw_circle(hand, 11.5, LINE)
	c.draw_circle(hand + d * 6 + s * 3, 8.2, LINE)
	c.draw_circle(hand + d * 6 + s * 3, 5.6, glove)
	c.draw_circle(hand, 8.8, glove)
	c.draw_circle(hand + Vector2(-2.5, -3), 3.6, glove.lightened(0.4))
	c.draw_multiline(PackedVector2Array([hand + d * 10 + s * 1, hand + d * 4 + s * 0, hand + d * 9 + s * 6, hand + d * 3 + s * 5, hand - d * 8 - s * 7, hand - d * 8 + s * 7]), LINE, 1.8)

func _leg(c: CanvasItem, from: Vector2, foot: Vector2, cloth: Color, shoe: Color, skin: Color, toe: float) -> void:
	var ankle := foot + Vector2(-2, -6)
	var knee := _joint(from, ankle, 42, 42, -1)
	Ink.ribbon(c, PackedVector2Array([knee, ankle]), 9, 6.5, skin, 2.8)
	Ink.ribbon(c, PackedVector2Array([from, knee, knee.lerp(ankle, 0.28)]), 14.5, 12.5, cloth, 3.0)
	var d := Vector2(cos(toe), sin(toe))
	var u := Vector2(d.y, -d.x)
	var sole := PackedVector2Array([foot - d * 11 + u * 9, foot + d * 1 + u * 11, foot + d * 12 + u * 6, foot + d * 19 + u * 1, foot + d * 18 - u * 4, foot - d * 11 - u * 4])
	c.draw_colored_polygon(sole, LINE)
	c.draw_colored_polygon(PackedVector2Array([foot - d * 8.5 + u * 7, foot + d * 1 + u * 8.4, foot + d * 11 + u * 3.6, foot + d * 16 + u * 0.4, foot - d * 8.5 + u * 0.4]), shoe)
	c.draw_line(foot - d * 9 - u * 1.8, foot + d * 16.5 - u * 1.8, Color("f4e8d8"), 2.6)

func _head(c: CanvasItem, who: int, p: Dictionary, m: Dictionary, clock: int, skin: Color, trim: Color) -> void:
	var drag: float = clampf(float(m.vx) * signf(float(p.face)) * float(m.turn), -4.0, 4.0)
	var wave := sin(clock * 0.17 + who) * 3.0
	if who == 1:   # a pony tail that comes late
		Ink.ribbon(c, PackedVector2Array([Vector2(-14, -11), Vector2(-25 - drag * 1.5, -13 + wave * 0.4), Vector2(-33 - drag * 3.0, 0 + wave), Vector2(-33 - drag * 4.5, 14 + wave - absf(drag) * 2.5)]), 6, 2.5, HAIR[1], 2.6, 2.5)
	for i in 2:
		var tail := PackedVector2Array([Vector2(-15, -5), Vector2(-26 - drag * 2.0, 1 + i * 6 + wave * 0.4 - absf(drag)), Vector2(-36 - drag * 4.0, 8 + i * 8 + wave - absf(drag) * 2.6)])
		c.draw_polyline(tail, LINE, 8)
		c.draw_polyline(tail, trim, 4)
	c.draw_polyline(_shut(skull), LINE, 6.0)
	c.draw_colored_polygon(skull, skin)
	c.draw_colored_polygon(PackedVector2Array([Vector2(-7, 11), Vector2(1, 8), Vector2(12, 11), Vector2(11, 14.5), Vector2(4, 16.4), Vector2(-5, 13)]), skin.darkened(0.2))
	c.draw_polyline(_shut(hair[who]), LINE, 4.6)
	c.draw_colored_polygon(hair[who], HAIR[who])
	c.draw_line(Vector2(-11, -16), Vector2(2, -20), HAIR[who].lightened(0.3), 3.0)
	c.draw_line(Vector2(-17, -4), Vector2(16, -8), LINE, 10.0)
	c.draw_line(Vector2(-16, -4), Vector2(15, -8), trim, 6.0)
	c.draw_circle(Vector2(-5, 3), 5.2, LINE)
	c.draw_circle(Vector2(-5, 3), 3.4, skin.lightened(0.08))
	# eyes, brow, mouth
	var wide: float = p.eye
	var look: Vector2 = p.look
	for k in 2:
		var at := Vector2(14.5 - k * 8.5, 0.5)
		var r := (3.0 if k == 0 else 4.2)
		if wide < 0.25:
			c.draw_arc(at + Vector2(0, 1), r, PI * 1.1, PI * 1.9, 6, LINE, 2.0)
		else:
			c.draw_circle(at, r + 1.2, LINE)
			c.draw_circle(at, r, Color.WHITE)
			c.draw_circle(at + look * (r - 1.6), 2.0 / maxf(wide, 0.9), LINE)
	var brow: float = p.brow
	c.draw_line(Vector2(1, -5 - 2.0 * wide + brow * 2.0), Vector2(10, -5 - 2.0 * wide - brow * 1.2), HAIR[who], 2.6)
	var gape: float = p.mouth
	if gape > 0.25:
		c.draw_circle(Vector2(11, 9.5), 2.0 + 3.0 * gape, LINE)
		c.draw_circle(Vector2(11, 10.3), 1.0 + 2.0 * gape, Color("d8495a"))
	else:
		var smile: float = p.smile
		c.draw_polyline(PackedVector2Array([Vector2(6, 9.5 - smile * 1.6), Vector2(10, 10 + smile), Vector2(14.5, 9 - smile * 1.6)]), LINE, 2.0)

# ---------------------------------------------------------------- what grows on the verge

## A young araucaria that a jay planted: age in ticks.
func sapling(c: CanvasItem, at: Vector2, age: float, clock: int) -> void:
	c.draw_set_transform(at, 0.0, Vector2(1.0, 0.45))
	c.draw_circle(Vector2.ZERO, 14.0, LINE)
	c.draw_circle(Vector2(-1, -1), 11.0, Color("8a4b2e"))
	c.draw_circle(Vector2(-4, -4), 5.0, Color("b56a3c"))
	c.draw_set_transform(Vector2.ZERO)
	var u := clampf((age - 34.0) / 26.0, 0.0, 1.0)
	if u <= 0.0:
		return
	var up := maxf(Ink.ease_by(u, "over"), 0.05)
	var lean := sin(clock * 0.05 + at.x) * 1.5
	var top := at + Vector2(lean, -44.0 * up)
	Ink.ribbon(c, PackedVector2Array([at, at.lerp(top, 0.5) + Vector2(1, 0), top]), 3.6, 2.2, Color("9a5a33"), 2.0, 0.0, 0.0)
	for k in 2:
		var s := -1.0 if k == 0 else 1.0
		var root := at.lerp(top, 0.62)
		var end := root + Vector2(s * 17, -5) * up
		c.draw_polyline(PackedVector2Array([root, root + Vector2(s * 9, 1) * up, end]), LINE, 4.6)
		c.draw_polyline(PackedVector2Array([root, root + Vector2(s * 9, 1) * up, end]), Color("9a5a33"), 2.0)
		tuft(c, end, 8.5 * up, s * 0.3)
	tuft(c, top, 13.0 * up, 0.0)
