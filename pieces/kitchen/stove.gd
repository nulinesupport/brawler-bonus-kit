extends RefCounted
## The mad stove: white enamel with blue tiles, an oven door for a mouth, gauges for eyes, a chimney for a hat, wish ribbons on its rail.
## It bends like rubber: every point goes through bend(). Points: x from its middle, y up is negative, feet at 0.
const Ink := preload("res://pieces/kitchen/ink.gd")
const Food := preload("res://pieces/kitchen/food.gd")
const LINE := Color("1b1020")
const ENAMEL := Color("fbf1dc")
const ENAMEL_DARK := Color("c9b7c9")
const IRON := Color("453c56")
const IRON_LIT := Color("7d7396")
const IRON_DARK := Color("2c2438")
const BLUE := Color("2f6fc4")
const BLUE_LIT := Color("7db4ea")
const BRASS := Color("ffc23c")
const RIBBONS := [Color("ff4d5e"), Color("ffd23c"), Color("3fc25a"), Color("3f8cff"), Color("ff7ad0"), Color("ffffff"), Color("ff8a2c")]

var _body := PackedVector2Array()   # constant shapes, made once

static func bend(p: Vector2, lean: float, sq: float) -> Vector2:
	var h := maxf(-p.y / 170.0, 0.0)
	var belly := 1.0 - 0.35 * absf(h - 0.45)
	return Vector2(p.x * (1.0 + sq * 0.8 * belly) + lean * 52.0 * h * sqrt(h), p.y * (1.0 - sq) + absf(lean) * 5.0 * h)

static func tilt(h: float, lean: float) -> float:
	return atan(lean * 0.44 * sqrt(maxf(h, 0.0)))

static func burner(d: float, lean: float, sq: float) -> Vector2:
	return bend(Vector2(82.0 * d, -182.0), lean, sq)

static func tongue(lean: float, sq: float) -> Vector2:
	return bend(Vector2(0, -44), lean, sq) + Vector2(0, 14)

func _b(o: Vector2, l: float, q: float, list: PackedVector2Array) -> PackedVector2Array:
	var out := PackedVector2Array()
	for p in list:
		out.append(o + bend(p, l, q))
	return out

func draw(c: CanvasItem, o: Vector2, v: Dictionary) -> void:
	if _body.is_empty():
		_body = Ink.smooth(PackedVector2Array([Vector2(-80, -24), Vector2(-101, -52), Vector2(-107, -92), Vector2(-101, -146), Vector2(-92, -168),
			Vector2(92, -168), Vector2(101, -146), Vector2(107, -92), Vector2(101, -52), Vector2(80, -24)]), 3)
	var l: float = v.lean
	var q: float = v.sq
	var clock: float = v.clock
	var rage: float = v.rage
	var hop: float = v.hop
	var white: bool = v.white
	var hat: bool = v.hat
	_legs(c, o, l, q, hop, true)
	if not hat:
		_pipe(c, o, l, q, v)
	_ribbons(c, o, l, q, v)
	# top plate
	var plate := _b(o, l, q, PackedVector2Array([Vector2(-108, -188), Vector2(-40, -191), Vector2(40, -191), Vector2(108, -188), Vector2(120, -174), Vector2(118, -164), Vector2(-118, -164), Vector2(-120, -174)]))
	Food.ink(c, plate, IRON_DARK, 4.0)
	c.draw_colored_polygon(_b(o, l, q, PackedVector2Array([Vector2(-106, -186), Vector2(0, -189), Vector2(106, -186), Vector2(116, -175), Vector2(-116, -175)])), IRON)
	c.draw_polyline(_b(o, l, q, PackedVector2Array([Vector2(-116, -174), Vector2(-40, -174), Vector2(40, -174), Vector2(100, -174)])), IRON_LIT, 3.0)
	for d: float in [-1.0, 1.0]:
		var at := o + burner(d, l, q)
		var fire: float = v.fl if d < 0.0 else v.fr
		c.draw_set_transform(at + Vector2(0, 2), tilt(1.0, l), Vector2(1, 0.27))
		c.draw_circle(Vector2.ZERO, 31, LINE)
		c.draw_arc(Vector2.ZERO, 24, 0, TAU, 18, Color("ff7a2c") if fire > 0.05 else IRON_LIT, 6.0)
		c.draw_set_transform(Vector2.ZERO)
		if fire > 0.05:
			var long := 20.0 + 62.0 * fire
			for i in 3:
				var x := (i - 1) * 17.0
				Ink.flame(c, at + Vector2(x, 2), -PI * 0.5 + l * 0.3 + (i - 1) * 0.12, long * (1.0 if i == 1 else 0.68), 11.0 + 5.0 * fire, clock, Color("e8432d"), Color("ff9a2e"), Color("fff0a0"), i + int(d) * 4 + 5)
	# body
	var body := _b(o, l, q, _body)
	c.draw_colored_polygon(body, ENAMEL_DARK.lerp(Color("d8402c"), rage * 0.75))
	var warm := ENAMEL.lerp(Color("ff9a6a"), rage * 0.8)
	c.draw_colored_polygon(_b(o, l, q, PackedVector2Array([Vector2(-88, -160), Vector2(80, -160), Vector2(88, -120), Vector2(90, -80), Vector2(78, -44), Vector2(60, -32), Vector2(-74, -32), Vector2(-94, -54), Vector2(-101, -92), Vector2(-96, -140)])), warm)
	c.draw_polyline(_b(o, l, q, PackedVector2Array([Vector2(-93, -146), Vector2(-99, -110), Vector2(-97, -70)])), Color(1, 1, 1, 0.9), 4.0)
	_tiles(c, o, l, q, rage)
	# brass rail under the plate, and the knobs
	c.draw_polyline(_b(o, l, q, PackedVector2Array([Vector2(-92, -158), Vector2(0, -160), Vector2(92, -158)])), LINE, 9.0)
	c.draw_polyline(_b(o, l, q, PackedVector2Array([Vector2(-91, -158), Vector2(0, -160), Vector2(91, -158)])), BRASS, 4.0)
	body.append(body[0])
	c.draw_polyline(body, LINE, 4.5)
	_mouth(c, o, l, q, v)
	for i in 3:   # three knobs: freckles around a nose
		var k := o + bend(Vector2((i - 1) * 30.0, -131 if i != 1 else -128), l, q)
		var r := 7.0 if i != 1 else 12.0
		c.draw_circle(k, r + 3.0, LINE)
		c.draw_circle(k, r, Color("e2453a") if i == 1 else BRASS)
		c.draw_circle(k + Vector2(-0.3, -0.35) * r, r * 0.35, Color(1, 1, 1, 0.8))
		if i == 1:
			var a := clock * 0.05 + l * 4.0
			c.draw_line(k - Vector2(cos(a), sin(a)) * 8, k + Vector2(cos(a), sin(a)) * 8, Color("8f1f26"), 3.5)
	_damage(c, o, l, q, v)
	_legs(c, o, l, q, hop, false)
	_eyes(c, o, l, q, v)
	if white:
		c.draw_colored_polygon(body, Color(1, 1, 1, 0.75))

## Four bent iron legs. When it hops they hang and trail.
func _legs(c: CanvasItem, o: Vector2, l: float, q: float, hop: float, back: bool) -> void:
	var hang := minf(hop * 0.5, 12.0)
	for d: float in [-1.0, 1.0]:
		var x := 54.0 if back else 78.0
		var top := o + bend(Vector2(x * d, -34), l, q)
		var lift := -7.0 if back else 0.0
		var foot := o + Vector2((x + (10.0 if not back else 2.0) + q * 26.0 - hang * 0.5) * d, lift + hang)
		var knee := (top + foot) * 0.5 + Vector2((9.0 + q * 24.0) * d, -3)
		var line := PackedVector2Array([top, knee, foot + Vector2(0, -6)])
		var col := IRON_DARK if back else IRON
		c.draw_polyline(line, LINE, 25.0)
		c.draw_circle(knee, 12.5, LINE)
		c.draw_polyline(line, col, 17.0)
		c.draw_circle(knee, 8.5, col)
		if not back:
			c.draw_line(top + Vector2(-5, 2), knee + Vector2(-5, 0), IRON_LIT, 3.5)
		var paw := Food.oval(foot + Vector2(3 * d, -6), 16, 8, 12)
		Food.ink(c, paw, BRASS.darkened(0.35) if back else BRASS, 3.0)
		if not back:
			c.draw_line(foot + Vector2(3 * d - 8, -9), foot + Vector2(3 * d + 2, -11), Color("fff0b0"), 3.0)

## The chimney follows late: v.late is the lean of some ticks ago.
func _pipe(c: CanvasItem, o: Vector2, l: float, q: float, v: Dictionary) -> void:
	var late: float = v.late
	var dmg: int = v.dmg
	var base := o + bend(Vector2(0, -184), l, q)
	var sway := (late - l) * 60.0 + late * 26.0
	var stretch := 1.0 - q * 0.9
	var kink := 9.0 * dmg
	var line := PackedVector2Array([base, base + Vector2(sway * 0.25, -26 * stretch), base + Vector2(sway * 0.7 + kink, -50 * stretch), base + Vector2(sway * 1.3 + kink * 0.6, -74 * stretch)])
	Ink.ribbon(c, line, 15, 13, IRON, 4.0, 0.0, 0.25)
	for i in [1, 2]:
		var dir := (line[i + 1] - line[i - 1]).normalized().orthogonal() * 18.0
		c.draw_line(line[i] - dir, line[i] + dir, LINE, 9.0)
		c.draw_line(line[i] - dir * 0.9, line[i] + dir * 0.9, IRON_LIT, 4.0)
	var top := line[3]
	c.draw_set_transform(top, (late * 2.0 - l) * 0.5 + 0.1 * dmg, Vector2.ONE)
	c.draw_line(Vector2(-9, 0), Vector2(-9, -10), LINE, 4.0)
	c.draw_line(Vector2(9, 0), Vector2(9, -10), LINE, 4.0)
	var lid := -8.0 - absf(v.puff) * 9.0
	Food.ink(c, PackedVector2Array([Vector2(-29, lid), Vector2(-15, lid - 13), Vector2(0, lid - 19), Vector2(15, lid - 13), Vector2(29, lid)]), IRON, 4.0)
	c.draw_line(Vector2(-19, lid - 5), Vector2(-5, lid - 14), IRON_LIT, 4.0)
	c.draw_set_transform(Vector2.ZERO)

## The colourful wish ribbons of the city, tied to the left side; a dish towel on the right side. Both come late.
func _ribbons(c: CanvasItem, o: Vector2, l: float, q: float, v: Dictionary) -> void:
	var late: float = v.late
	var clock: float = v.clock
	var hop: float = v.hop
	var a := o + bend(Vector2(-104, -140), l, q)
	var pull := (l - late) * 90.0
	c.draw_line(a, a + Vector2(-15, -2), LINE, 11.0)
	c.draw_line(a, a + Vector2(-14, -2), BRASS, 5.0)
	for i in 7:
		var from := a + Vector2(-5 - i * 1.6, 0)
		var wind := sin(clock * 0.09 + i * 0.8) * 5.0 - pull
		var long := 50.0 + 9.0 * ((i * 3) % 4)
		var p := PackedVector2Array([from, from + Vector2(-5 - i * 1.5 + wind * 0.3, long * 0.4 - hop * 0.4), from + Vector2(-8 - i * 4.0 + wind, long - hop * 1.3)])
		c.draw_polyline(p, LINE, 7.0)
		c.draw_polyline(p, RIBBONS[i], 4.0)
	var b := o + bend(Vector2(103, -140), l, q)
	c.draw_line(b, b + Vector2(17, -2), LINE, 11.0)
	c.draw_line(b, b + Vector2(16, -2), BRASS, 5.0)
	var w := sin(clock * 0.08) * 3.0 - pull
	var towel := PackedVector2Array([b + Vector2(0, -3), b + Vector2(20, -5), b + Vector2(25 + w * 0.5, 24 - hop * 0.4), b + Vector2(27 + w, 56 - hop), b + Vector2(5 + w, 60 - hop), b + Vector2(3 + w * 0.5, 26 - hop * 0.4)])
	Food.ink(c, towel, Color("fff6e4"), 3.0)
	for i in 3:
		var u := 0.25 + 0.27 * i
		c.draw_line(towel[0].lerp(towel[4], u) + Vector2(3, 0), towel[1].lerp(towel[3], u), Color("e2453a"), 4.0)

func _tiles(c: CanvasItem, o: Vector2, l: float, q: float, rage: float) -> void:
	var paint := BLUE.lerp(Color("8f2440"), rage * 0.8)
	var pale := BLUE_LIT.lerp(Color("ff8a5a"), rage * 0.8)
	for d: float in [-1.0, 1.0]:
		for i in 3:
			var y0 := -116.0 + i * 25.0
			var x0 := 73.0 * d if d > 0 else -97.0
			var k := PackedVector2Array([Vector2(x0, y0), Vector2(x0 + 24, y0), Vector2(x0 + 24, y0 + 24), Vector2(x0, y0 + 24)])
			var t := _b(o, l, q, k)
			var mid := (t[0] + t[1] + t[2] + t[3]) * 0.25
			c.draw_colored_polygon(t, Color("ffffff").lerp(Color("ffb08a"), rage * 0.8))
			for n in 4:   # a quarter of a flower in each corner, a diamond in the middle
				var one := t[n]
				c.draw_colored_polygon(PackedVector2Array([one, one.lerp(t[(n + 1) % 4], 0.42), one.lerp(mid, 0.62), one.lerp(t[(n + 3) % 4], 0.42)]), paint)
			c.draw_colored_polygon(PackedVector2Array([mid + Vector2(0, -5), mid + Vector2(5, 0), mid + Vector2(0, 5), mid + Vector2(-5, 0)]), pale)
			t.append(t[0])
			c.draw_polyline(t, Color(LINE, 0.8), 1.5)

## The oven: closed it grits its teeth (the slots of the door), open the door falls like a jaw and the fire is the tongue.
func _mouth(c: CanvasItem, o: Vector2, l: float, q: float, v: Dictionary) -> void:
	var open: float = v.mouth
	var clock: float = v.clock
	var rage: float = v.rage
	var glow := 0.6 + 0.4 * sin(clock * 0.21)
	var frame := _b(o, l, q, PackedVector2Array([Vector2(-66, -36), Vector2(-69, -74), Vector2(-62, -104), Vector2(-40, -115), Vector2(40, -115), Vector2(62, -104), Vector2(69, -74), Vector2(66, -36)]))
	Food.ink(c, frame, IRON, 4.0)
	var hole := _b(o, l, q, PackedVector2Array([Vector2(-58, -41), Vector2(-60, -74), Vector2(-54, -99), Vector2(-36, -108), Vector2(36, -108), Vector2(54, -99), Vector2(60, -74), Vector2(58, -41)]))
	c.draw_colored_polygon(hole, Color("5c1420"))
	if open > 0.03:
		c.draw_colored_polygon(_b(o, l, q, PackedVector2Array([Vector2(-50, -42), Vector2(-46, -76), Vector2(-20, -92), Vector2(20, -92), Vector2(46, -76), Vector2(50, -42)])), Color("c2321f"))
		c.draw_colored_polygon(_b(o, l, q, PackedVector2Array([Vector2(-40, -42), Vector2(-30, -68), Vector2(0, -78), Vector2(30, -68), Vector2(40, -42)])), Color("ff8a2c").lerp(Color("ffd24a"), glow * 0.6))
		for i in 4:   # teeth
			var x := -34.0 + i * 23.0
			Food.ink(c, _b(o, l, q, PackedVector2Array([Vector2(x - 10, -110), Vector2(x + 10, -110), Vector2(x + 8, -94 + 3 * (i % 2)), Vector2(x - 8, -94 + 3 * (i % 2))])), Color("fff6e0"), 2.5)
	var a := open * 1.75    # the angle of the door
	var y := -39.0 - 68.0 * cos(a) + 24.0 * sin(a)
	var wide := 58.0 + 12.0 * sin(a)
	var up := y < -45.0
	if absf(y + 39.0) < 5.0:
		y = -44.0 if up else -33.0
	var door := _b(o, l, q, PackedVector2Array([Vector2(-59, -39), Vector2(-wide, y + 6 if up else y - 5), Vector2(-wide + 14, y), Vector2(wide - 14, y), Vector2(wide, y + 6 if up else y - 5), Vector2(59, -39)]))
	Food.ink(c, door, IRON if up else Color("a8391f"), 4.0)
	if up:
		var hot := Color("ff7a2c").lerp(Color("fff0a0"), glow * 0.5 + rage * 0.5)
		var k := (-39.0 - y) / 68.0
		if k > 0.35:
			for i in 6:   # the slots: clenched teeth with the fire behind
				var x := -40.0 + i * 16.0
				var bite := 3.0 * sin(clock * (0.3 + rage) + i * 2.0) * (0.35 + rage)
				var t := _b(o, l, q, PackedVector2Array([Vector2(x, -39 - 44 * k + bite), Vector2(x, -39 - 14 * k + bite)]))
				c.draw_line(t[0], t[1], LINE, 13.0)
				c.draw_line(t[0], t[1], hot, 7.0)
	else:
		c.draw_polyline(_b(o, l, q, PackedVector2Array([Vector2(-48, -34), Vector2(0, -33), Vector2(48, -34)])), Color("ff9a4a"), 3.0)
	var bar := _b(o, l, q, PackedVector2Array([Vector2(-34, y + (8 if up else 0)), Vector2(0, y + (5 if up else 3)), Vector2(34, y + (8 if up else 0))]))
	c.draw_polyline(bar, LINE, 12.0)
	c.draw_polyline(bar, BRASS, 6.0)

func _damage(c: CanvasItem, o: Vector2, l: float, q: float, v: Dictionary) -> void:
	var dmg: int = v.dmg
	if dmg >= 1:   # a crack in the enamel
		c.draw_polyline(_b(o, l, q, PackedVector2Array([Vector2(88, -146), Vector2(76, -138), Vector2(82, -128), Vector2(70, -118)])), LINE, 3.0)
		var m := o + bend(Vector2(-72, -138), l, q)    # and a plaster
		for a: float in [0.5, 2.1]:
			var d := Vector2(cos(a), sin(a)) * 11.0
			c.draw_line(m - d * 1.15, m + d * 1.15, LINE, 11.0)
			c.draw_line(m - d, m + d, Color("ffb98a"), 7.0)
	if dmg >= 2:
		c.draw_polyline(_b(o, l, q, PackedVector2Array([Vector2(-99, -40), Vector2(-86, -47), Vector2(-88, -36), Vector2(-76, -34)])), LINE, 3.0)
		c.draw_colored_polygon(Food.oval(o + bend(Vector2(84, -40), l, q), 9, 7, 10), ENAMEL_DARK.darkened(0.3))

## Two gauges that stand on the plate like the eyes of a frog.
func _eyes(c: CanvasItem, o: Vector2, l: float, q: float, v: Dictionary) -> void:
	var look: Vector2 = v.look
	var hurt: float = v.hurt      # 1 just struck .. 0
	var rage: float = v.rage
	var calm: bool = v.hat
	var clock: float = v.clock
	var lean := tilt(1.0, l)
	var blink: float = v.blink
	for d: float in [-1.0, 1.0]:
		var at := o + bend(Vector2(27.0 * d, -186), l, q)
		var r := 25.0 + 4.0 * rage + 3.0 * hurt
		c.draw_set_transform(at, lean, Vector2(1.0 + q * 0.5, 1.0 - q * 0.5))
		c.draw_circle(Vector2.ZERO, r + 4.5, LINE)
		c.draw_circle(Vector2.ZERO, r + 1.0, BRASS.darkened(0.12))
		c.draw_circle(Vector2.ZERO, r - 3.0, LINE)
		c.draw_circle(Vector2.ZERO, r - 4.5, Color("fffbe9").lerp(Color("ffd08a"), rage * 0.7))
		if hurt > 0.15:   # crossed out
			for s1: float in [-1.0, 1.0]:
				c.draw_line(Vector2(-9, -9 * s1), Vector2(9, 9 * s1), LINE, 6.0)
			continue
		if calm:          # giddy: the needle of the gauge goes round
			var spiral := PackedVector2Array()
			for i in 16:
				var a := i * 0.75 + clock * 0.16 * d
				spiral.append(Vector2(cos(a), sin(a)) * i * 1.15)
			c.draw_polyline(spiral, LINE, 3.5)
			continue
		var p := look * 8.0 + Vector2(-3.0 * d, 2)
		c.draw_circle(p, 10.5, Color("e2532a"))
		c.draw_circle(p, 6.5 - 2.5 * rage, LINE)
		c.draw_circle(p + Vector2(-3.5, -4), 2.8, Color.WHITE)
		# the lid: an iron half moon, low on the inner side when it is angry
		var angry := (0.42 + 0.2 * rage) * d
		var drop := lerpf(-0.16, 0.95, blink)
		var lid := PackedVector2Array()
		var a0 := asin(clampf(drop, -0.98, 0.98))
		for i in 11:
			var a := lerpf(-PI - a0, a0, i / 10.0) - angry * (1.0 - blink)
			lid.append(Vector2(cos(a), sin(a)) * (r - 1.0))
		Food.ink(c, lid, IRON, 3.5)
		c.draw_line(lid[0] * 1.12, lid[10] * 1.12, LINE, 9.0)
		c.draw_line(lid[0] * 1.08, lid[10] * 1.08, IRON_LIT, 3.5)
	c.draw_set_transform(Vector2.ZERO)
