extends RefCounted
## A pen for the sea. The city is one flat picture, so whatever is drawn on the water would lie IN FRONT of the palm trunks,
## the lamp post and the umbrellas. This pen cuts every shape along those silhouettes: a raft really sails behind the palm.
const LINE := Color("1b1020")

## What stands before the water, as convex outlines in px of the city picture (960 wide; the film shows its mirror image after it).
## If the street changes, change this table; an empty table means that nothing is cut.
const BEFORE := [
	# first palm: trunk from the crown to the pavement, then the low tips of its leaves
	[173, 84, 183, 84, 179, 118, 176, 131, 165.5, 131, 170, 108],
	[165.5, 131, 176, 131, 169, 163, 164.5, 181, 151, 181, 158, 158],
	[151, 181, 164.5, 181, 157.5, 214, 154.5, 238, 153, 263, 136, 263, 139, 238, 144, 214],
	[122, 110, 138, 92, 150, 95, 150, 112, 140, 123, 128, 136, 124, 129],
	[197, 118, 204, 96, 220, 100, 222, 128, 218, 137, 213, 148, 209, 146, 201, 131],
	[238, 119, 248, 102, 254, 119, 251, 135, 248.5, 135, 242, 126],
	# second palm
	[691, 98, 700.5, 98, 698, 134, 696, 158, 684, 158, 687.5, 134],
	[684, 158, 696, 158, 692.5, 194, 691, 222, 690, 263, 675.5, 263, 677.5, 222, 680.5, 192],
	[650, 121, 655, 103, 671, 104, 670, 122, 663, 132, 657, 141, 652, 130],
	[728, 117, 735, 103, 749, 109, 749, 125, 745, 142, 742, 142, 733, 129],
	# lamp post and its box
	[813, 0, 827, 0, 827, 252, 813, 252],
	# closed umbrellas
	[78.5, 206.5, 81.5, 206.5, 87.5, 222, 91, 256, 67.5, 256, 72.5, 222],
	[108.5, 210.5, 111.5, 210.5, 116.5, 224, 120.5, 256, 98.5, 256, 104.5, 224],
	[179.5, 211.5, 182.5, 211.5, 187.5, 224, 192, 262, 169, 262, 174.5, 224],
	[736, 206.5, 743, 206.5, 746, 217, 749, 250, 727, 250, 733, 217],
	# lifeguard tower: roof, cabin, balcony, the two rails of the stairs
	[0, 138, 30, 142, 30, 149, 0, 151], [0, 150, 9, 150, 5, 182, 0, 182], [0, 181.5, 25, 181.5, 25, 186, 22, 212, 0, 212],
	[22, 190, 26, 190, 66, 236, 62, 238], [22, 203.5, 26, 204, 60, 242, 57, 246], [38, 212, 41, 212, 41, 240, 38, 240],
	# the fisherman on the rocks
	[226, 204.5, 231, 201, 237, 200.5, 243, 204.5, 242, 207, 238, 210, 231, 210],
	[229, 209, 238, 209, 241, 215, 241, 255, 226, 255, 224, 222, 225, 214], [240, 216, 252, 217.5, 254, 221, 250, 223.5, 240, 224],
	# the painted raft: sail in two parts, hull, man
	[394, 135, 402, 141, 412, 149.5, 421, 157.5, 431.5, 171, 401.5, 171, 403, 154],
	[401.5, 171, 431.5, 171, 437, 183, 441.5, 201.5, 385, 207, 394, 195, 399, 183],
	[354, 209, 437, 209, 430, 217.5, 424, 219.5, 362, 219.5], [366.5, 184, 372, 178.5, 378, 180, 379.5, 185, 379, 210, 368, 210],
	[384, 206, 447, 201.5, 447, 204.5, 384, 209.5],
	# the two rafts on the beach
	[671, 182, 673.5, 183, 669.5, 192, 668.5, 215, 667, 256, 663, 256, 617, 249, 619, 244, 634, 222, 650, 202],
	[937, 171, 942, 172, 936, 184, 934.5, 215, 932, 249, 862, 250.5, 872, 238, 885, 221, 900, 203, 917, 187],
]

var c: CanvasItem                 # where it paints; given again at every draw
var at := Transform2D()           # from the shape to the screen
var cuts: Array = []              # the outlines that touch the thing being painted now, in screen px
var _outline: Array = []          # BEFORE and its mirror image
var _box: Array = []

func _init() -> void:
	for flat: Array in BEFORE:
		var one := PackedVector2Array()
		var two := PackedVector2Array()
		var n := flat.size() / 2
		for i in n:
			one.append(Vector2(flat[i * 2], flat[i * 2 + 1]))
			var k := n - 1 - i
			two.append(Vector2(1920.0 - flat[k * 2], flat[k * 2 + 1]))
		for p: PackedVector2Array in [one, two]:
			var low := p[0]
			var high := p[0]
			for q in p:
				low = low.min(q)
				high = high.max(q)
			_outline.append(p)
			_box.append(Rect2(low, high - low))

## Before painting a thing: its place on the screen, its size in its own px, how far the city has scrolled.
func aim(canvas: CanvasItem, place: Transform2D, size: Rect2, view: float) -> void:
	c = canvas
	at = place
	cuts.clear()
	var here: Rect2 = place * size
	var turn := floorf((view + here.position.x) / 1920.0) * 1920.0
	for wrap in 2:
		var slide := turn + wrap * 1920.0 - view
		if here.end.x < slide:
			continue
		var asked := Rect2(here.position.x - slide, here.position.y, here.size.x, here.size.y)
		for i in _box.size():
			if asked.intersects(_box[i]):
				cuts.append(Transform2D(0.0, Vector2(slide, 0.0)) * (_outline[i] as PackedVector2Array))

## A convex shape, points in order.
func fill(points: PackedVector2Array, col: Color) -> void:
	var p: PackedVector2Array = at * points
	if cuts.is_empty():
		c.draw_colored_polygon(p, col)
		return
	for rest: PackedVector2Array in _cut(p):
		c.draw_colored_polygon(rest, col)

## The surface between two lines with the same number of points: a hull, a mast, a sail, an arm.
func strip(a: PackedVector2Array, b: PackedVector2Array, col: Color) -> void:
	if cuts.is_empty():
		var all: PackedVector2Array = at * a
		var back: PackedVector2Array = at * b
		back.reverse()
		all.append_array(back)
		c.draw_colored_polygon(all, col)
		return
	for i in a.size() - 1:
		fill(PackedVector2Array([a[i], a[i + 1], b[i + 1], b[i]]), col)

## A line through points, thick in px of the screen.
func line(points: PackedVector2Array, col: Color, thick: float) -> void:
	var p: PackedVector2Array = at * points
	if cuts.is_empty():
		c.draw_polyline(p, col, thick)
		return
	for i in p.size() - 1:
		var parts := [[p[i], p[i + 1]]]
		for shape: PackedVector2Array in cuts:
			var next := []
			for part: Array in parts:
				_cut_line(part[0], part[1], shape, next)
			parts = next
		for part: Array in parts:
			c.draw_line(part[0], part[1], col, thick)

## A round thing (a head, a knot): eight corners are enough at this size.
func dot(centre: Vector2, wide: float, high: float, col: Color, turn := 0.0) -> void:
	var p := PackedVector2Array()
	for i in 10:
		var a := TAU * i / 10.0
		p.append(centre + Vector2(cos(a) * wide, sin(a) * high).rotated(turn))
	fill(p, col)

# ---------------------------------------------------------------- cutting

func _cut(whole: PackedVector2Array) -> Array:
	var parts := [whole]
	for shape: PackedVector2Array in cuts:
		var next := []
		for part: PackedVector2Array in parts:
			var inside := part
			for i in shape.size():
				var a := shape[i]
				var n := (shape[(i + 1) % shape.size()] - a).orthogonal()   # points out of the shape
				var out := _side(inside, a, n)
				if out.size() > 2:
					next.append(out)
				inside = _side(inside, a, -n)
				if inside.size() < 3:
					break
		parts = next
	return parts

## The part of a convex shape on the side of the line where n points. Slivers are dropped: nothing to paint there.
static func _side(p: PackedVector2Array, a: Vector2, n: Vector2) -> PackedVector2Array:
	var out := PackedVector2Array()
	var size := p.size()
	if size < 3:
		return out
	var before := p[size - 1]
	var before_d := (before - a).dot(n)
	for q in p:
		var d := (q - a).dot(n)
		if (d > 0.0) != (before_d > 0.0):
			out.append(before.lerp(q, before_d / (before_d - d)))
		if d > 0.0:
			out.append(q)
		before = q
		before_d = d
	var area := 0.0
	for i in range(2, out.size()):
		area += (out[i - 1] - out[0]).cross(out[i] - out[0])
	if absf(area) < 0.6:
		out.clear()
	return out

static func _cut_line(a: Vector2, b: Vector2, shape: PackedVector2Array, into: Array) -> void:
	var from := 0.0
	var to := 1.0
	for i in shape.size():
		var n := (shape[(i + 1) % shape.size()] - shape[i]).orthogonal()
		var da := (a - shape[i]).dot(n)
		var db := (b - shape[i]).dot(n)
		if da > 0.0 and db > 0.0:
			into.append([a, b])
			return
		if da > 0.0:
			from = maxf(from, da / (da - db))
		elif db > 0.0:
			to = minf(to, da / (da - db))
	if from >= to:
		into.append([a, b])
		return
	if from > 0.01:
		into.append([a, a.lerp(b, from)])
	if to < 0.99:
		into.append([a.lerp(b, to), b])
