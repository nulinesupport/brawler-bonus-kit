extends RefCounted
## Wish ribbons: narrow cloth tied to a rope. A joint does not know what the wind is now: it reads what the wind was a few ticks ago,
## the knot first and the tip last. That one rule makes the wave run down the ribbon, the whip of the tip and the late fall.
## `air` holds three tables with one number for each tick of delay: how far the wind bends, how much it shakes, the beat of the shaking.
const LINE := Color("1b1020")
const LAG := 13.0            # ticks from the knot to the tip

## light, middle and dark tone of each colour
const DYES := [
	[Color("fff0a0"), Color("fbc62a"), Color("b8740f")],
	[Color("ffb0dc"), Color("ea3f95"), Color("8f1d63")],
	[Color("ffffff"), Color("f4ead8"), Color("a99fc0")],
	[Color("8df0b0"), Color("1faa62"), Color("0d5c4a")],
	[Color("ff9a86"), Color("e23a35"), Color("8a1a35")],
	[Color("a9c4ff"), Color("2f5fd0"), Color("1c2f80")],
	[Color("ffc98a"), Color("f57f22"), Color("a23f17")],
	[Color("dcb6ff"), Color("8c4bc8"), Color("4b2382")],
	[Color("a8fff0"), Color("20b9ab"), Color("0e6273")]]

## One loose end. `k` says what it is made of (see ties() in piece.gd), sun 0 to 1.2 how much light it gets. Returns the middle line, for the shadow.
static func tail(c: CanvasItem, at: Vector2, delay: int, k: PackedFloat32Array, air: Array, n: int, sun: float, size := 1.0) -> PackedVector2Array:
	var bend: PackedFloat32Array = air[0]
	var shake: PackedFloat32Array = air[1]
	var beat: PackedFloat32Array = air[2]
	var dye: Array = DYES[int(k[2])]
	var light: Color = dye[0]
	var plain: Color = dye[1]
	var dark: Color = dye[2]
	if sun < 1.0:
		light = light.lerp(plain, (1.0 - sun) * 0.7)
	else:
		plain = plain.lerp(light, minf((sun - 1.0) * 1.6, 0.6))
	var m := n * 2 + 2
	var skin := PackedVector2Array()
	var tint := PackedColorArray()
	var mid := PackedVector2Array()
	skin.resize(m)
	tint.resize(m)
	mid.resize(n + 1)
	var step := k[0] * size / n
	var wide := k[1] * size * 0.5
	var p := at
	for j in n + 1:
		var u := float(j) / n
		var i := delay + int(u * LAG + k[9])
		var q := beat[i] * k[3]
		var a := bend[i] * k[8] + k[6] * u * u + shake[i] * (0.15 + u) * (sin(q - 3.1 * u + k[4]) + 0.42 * sin(q * 1.63 - 5.7 * u + k[5]))
		var way := Vector2(sin(a), cos(a))
		var face := cos(k[7] + k[10] * u + (0.35 + 1.5 * shake[i]) * sin(q * 0.71 - 2.6 * u + k[5]))
		var side := Vector2(way.y, -way.x) * wide * sqrt(0.06 + 0.94 * face * face)
		var tone := clampf(0.5 + 1.1 * face, 0.0, 1.0)
		var col := dark.lerp(plain, tone * 2.0) if tone < 0.5 else plain.lerp(light, (tone - 0.5) * 1.5 * way.x * way.x + (tone - 0.5) * 0.5)
		skin[j] = p - side
		skin[m - 1 - j] = p + side
		tint[j] = col
		tint[m - 1 - j] = col
		mid[j] = p
		if j == n:
			skin[n + 1] += way * wide * 1.1       # cut at a slant
		p += way * step
	c.draw_polygon(skin, tint)
	skin.append(skin[0])
	c.draw_polyline(skin, LINE, 1.6 + 0.5 * size, true)
	return mid

## The knots: a wish ribbon is tied three times, one wish for each.
static func knot(c: CanvasItem, at: Vector2, dye: int, lean: float, size := 1.0) -> void:
	var col: Color = DYES[dye][1]
	var way := Vector2(sin(lean * 0.4), cos(lean * 0.4))
	c.draw_line(at - way * 3.5 * size, at + way * 6.5 * size, LINE, 8.5 * size)
	c.draw_line(at - way * 2.0 * size, at + way * 5.0 * size, col, 5.0 * size)
	c.draw_line(at + way * 1.6 * size - Vector2(2.8, 0) * size, at + way * 1.6 * size + Vector2(2.8, 0) * size, LINE, 1.2 * size)
