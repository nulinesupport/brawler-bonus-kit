extends RefCounted
## A jacaranda flower: a trumpet with five lobes, built once in three dimensions and seen from FACES x ROLLS sides.
## Everything here is a formula of constants, so the pictures may be kept: they are never part of the state.
## Local space: the calyx is down, the mouth is up, about 22 px long. The piece turns and scales it.
const INK := Color("22123a")
const FACES := [-1.0, -0.42, 0.34, 0.78, 1.25]   # how much the mouth looks at us, in radians
const ROLLS := 6
const LEVELS := 6                                # 0 = dusk, 5 = under the lamp
const RAYS := 26

## The lobe from the throat to its round, ruffled end: distance from the axis, side angle, height along the axis.
const LOBE := [[3.6, -0.40, 5.0], [7.6, -0.60, 6.2], [10.6, -0.42, 5.2], [11.6, -0.16, 4.2], [11.0, 0.02, 4.6], [11.7, 0.2, 4.0], [10.3, 0.45, 5.4], [7.4, 0.60, 6.2], [3.6, 0.40, 5.0]]
const TUBE := [[-10.5, 1.5], [-8.0, 2.4], [-4.0, 3.3], [1.0, 4.3], [5.0, 4.6]]

static func tones(level: int) -> Dictionary:
	var u := level / float(LEVELS - 1)
	return {
		"ink": Color("1d1034").lerp(Color("34164a"), u),
		"dark": Color("4b3596").lerp(Color("9a55c0"), u),
		"mid": Color("7d63cf").lerp(Color("cf92f2"), u),
		"lit": Color("ab93ee").lerp(Color("ffe0f2"), u),
		"throat": Color("cfc4f2").lerp(Color("fff6d8"), u)}

static func build() -> Dictionary:
	var out := {"shapes": [], "tones": [], "paint": []}
	for face in FACES:
		for r in ROLLS:
			out.shapes.append(_shape(face, TAU / 5.0 * r / ROLLS))
	for level in LEVELS:
		var c := tones(level)
		out.tones.append(c)
		var row := []
		for one: Dictionary in out.shapes:
			var crown := PackedColorArray()
			for p: Vector2 in one.crown:
				# light comes from above left: the lobes there are pale, the ones below right are deep
				var k := clampf(0.5 + (-(p.x) * 0.6 - (p.y - one.mouth.y)) / 17.0, 0.0, 1.0)
				crown.append(c.dark.lerp(c.mid, minf(k * 2.0, 1.0)) if k < 0.5 else c.mid.lerp(c.lit, k * 2.0 - 1.0))
			var tube := PackedColorArray()
			for p: Vector2 in one.tube:
				tube.append(c.mid if p.x < 0.0 else c.dark)
			row.append([crown, tube])
		out.paint.append(row)
	return out

static func _see(u: float, d: float, h: float, face: float) -> Vector2:
	return Vector2(u, -h * cos(face) + d * sin(face))

static func _shape(face: float, roll: float) -> Dictionary:
	var lobes := []
	var veins := PackedVector2Array()
	for k in 5:
		var a := roll + TAU * k / 5.0 + 0.3
		var big := 1.08 if k < 3 else 0.92      # two smaller lobes, three larger ones
		var line := PackedVector2Array()
		for q in LOBE:
			var r: float = q[0] * (big if q[0] > 5.0 else 1.0)
			line.append(_see(cos(a + q[1]) * r, sin(a + q[1]) * r, q[2], face))
		lobes.append(line)
		var gap := a + PI / 5.0
		veins.append(_see(cos(gap) * 3.8, sin(gap) * 3.8, 5.0, face))
		veins.append(_see(cos(gap) * 8.4, sin(gap) * 8.4, 5.9, face))
	var left := PackedVector2Array()
	var right := PackedVector2Array()
	for q in TUBE:
		var bend: float = 0.9 * sin((q[0] + 10.5) * 0.2)
		var at := _see(0.0, 0.0, q[0], face)
		left.append(at + Vector2(-q[1] + bend, 0))
		right.append(at + Vector2(q[1] + bend, 0))
	right.reverse()
	var tube := left.duplicate()
	tube.append_array(right)
	var mouth := _see(0.0, 0.0, 5.0, face)
	var middle := _see(0.0, 0.0, 1.0, face)
	var all := lobes.duplicate()
	all.append(tube)
	return {"mouth": mouth, "tube": tube, "veins": veins, "crown": _around(mouth, lobes, 0.0, 1.6), "ink": _around(middle, all, 1.7, 2.6),
		"open": sin(face), "front": face > 0.0}

## The outline of many small shapes together, as seen from one point inside them.
static func _around(from: Vector2, parts: Array, grow: float, least: float) -> PackedVector2Array:
	var out := PackedVector2Array()
	for i in RAYS:
		var dir := Vector2.from_angle(TAU * i / RAYS)
		var far := least
		for part: PackedVector2Array in parts:
			var a := part[part.size() - 1] - from
			for p in part:
				var b := p - from
				var ca := dir.cross(a)
				var cb := dir.cross(b)
				if ca * cb <= 0.0 and absf(ca - cb) > 0.0001:
					far = maxf(far, a.lerp(b, ca / (ca - cb)).dot(dir))
				a = b
		out.append(from + dir * (far + grow))
	return out

## Which picture shows this side. face from -1 (we see its back) to 1 (we look into the mouth); roll in radians.
static func side(face: float, roll: float) -> int:
	var f := 0 if face < -0.6 else 1 if face < -0.05 else 2 if face < 0.45 else 3 if face < 0.8 else 4
	return f * ROLLS + int(fposmod(roll, TAU / 5.0) / (TAU / 5.0) * ROLLS) % ROLLS

## The caller has already moved the brush (draw_set_transform).
static func draw(c: CanvasItem, book: Dictionary, n: int, level: int, plain := false) -> void:
	var one: Dictionary = book.shapes[n]
	var paint: Array = book.paint[level][n]
	var tone: Dictionary = book.tones[level]
	if plain:
		c.draw_colored_polygon(one.ink, tone.dark)
		c.draw_polygon(one.crown, paint[0])
		return
	c.draw_colored_polygon(one.ink, tone.ink)
	if one.front:
		c.draw_polygon(one.tube, paint[1])
		c.draw_polygon(one.crown, paint[0])
		c.draw_multiline(one.veins, tone.dark, 1.0)
		c.draw_ellipse(one.mouth, 3.7, maxf(3.7 * one.open, 0.8), tone.throat)
		c.draw_ellipse(one.mouth + Vector2(0.4, 0.5 * one.open), 2.0, maxf(2.0 * one.open, 0.4), tone.dark)
	else:
		c.draw_polygon(one.crown, paint[0])
		c.draw_multiline(one.veins, tone.dark, 1.0)
		c.draw_polygon(one.tube, paint[1])
