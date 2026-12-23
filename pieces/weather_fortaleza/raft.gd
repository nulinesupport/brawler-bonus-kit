extends RefCounted
## The jangada, the sailing raft of Ceara: six logs, a mast that bends, one sail, and men who hang from ropes on the windward side.
## Everything is a formula of `blow` (0 = no wind, 0.2 = the steady breeze, 1 = a gust), so the raft answers to the wind and to nothing else.
const LINE := Color("1b1020")
const STRAW := Color("ffcf55")
const SKIN := Color("8f4a2b")
const ROWS := 7

## Its size in its own px, for aim(): the water line is y = 0, the bow points right (to where the wind goes).
const SIZE := Rect2(-104, -132, 214, 150)

static func _curve(a: Vector2, b: Vector2, c: Vector2, d: Vector2, many: int) -> PackedVector2Array:
	var out := PackedVector2Array()
	for i in many + 1:
		var u := float(i) / many
		var v := 1.0 - u
		out.append(a * (v * v * v) + b * (3.0 * v * v * u) + c * (3.0 * v * u * u) + d * (u * u * u))
	return out

static func _grow(p: PackedVector2Array, by: Vector2) -> PackedVector2Array:
	return Transform2D(0.0, by) * p

## pen: aimed already. scale: only for the thickness of the lines. foot: colour of the band of the sail.
static func paint(pen, blow: float, clock: float, scale: float, foot: Color, rich: bool, hat := true) -> void:
	var ink := maxf(1.1, 1.7 * scale)
	var flap := sin(clock * 0.62) * 1.6 * clampf(blow, 0.0, 1.2)
	# the mast bends, the top goes with the wind, the boom lifts
	var tack := Vector2(-6, -17)
	var top := Vector2(3.0 + 40.0 * blow, -108.0 + 13.0 * blow * blow)
	var clew := Vector2(56.0 - 2.0 * blow + flap * 0.5, -23.0 - 11.0 * blow)
	var luff := _curve(top, top + Vector2(7.0 - 4.0 * blow, 26), tack + Vector2(11.0 + 9.0 * blow, -34), tack, ROWS)
	var leech := _curve(top, top + Vector2(22.0 + 6.0 * blow, 13.0 + 3.0 * blow + flap), clew + Vector2(5.0 + 15.0 * blow, -36.0 - flap), clew, ROWS)

	# ---- the man on the rope, behind everything: the harder it blows, the further he hangs out
	if rich:
		_sailor(pen, luff[2], blow, clock, ink, hat)
	# ---- mast, a little longer than the sail
	var tip := top + (luff[0] - luff[1]).normalized() * 9.0
	var mast := PackedVector2Array([tip])
	mast.append_array(luff)
	mast.append(Vector2(-7, -10))
	pen.line(mast, LINE, 5.4 * scale)
	pen.line(mast, Color("7a3f2c"), 2.6 * scale)
	# ---- the boom
	var boom := PackedVector2Array([tack + Vector2(-3, 1), clew + Vector2(8, -1)])
	pen.line(boom, LINE, 4.6 * scale)
	pen.line(boom, Color("b06a2c"), 2.2 * scale)

	# ---- the sail: rows from the top to the foot, each one warmer; a shaded strip along the mast, a lit one along the belly
	var rim := PackedVector2Array()
	rim.append_array(luff)
	var low := _curve(clew, clew + Vector2(-16, -7.0 - 5.0 * blow), tack + Vector2(20, -9.0 - 4.0 * blow), tack, 6)
	var warm := [Color("fff3c2"), Color("ffecab"), Color("ffe597"), Color("ffdb85"), Color("ffcd76"), Color("ffbb68"), Color("ffa65c")]
	var shade := PackedVector2Array()
	var glow_a := PackedVector2Array()
	var glow_b := PackedVector2Array()
	for i in ROWS + 1:
		shade.append(luff[i].lerp(leech[i], 0.16 + 0.1 * sin(i * 0.9)))
		glow_a.append(luff[i].lerp(leech[i], 0.70 - 0.06 * blow))
		glow_b.append(luff[i].lerp(leech[i], 0.90))
	for i in ROWS:
		pen.fill(PackedVector2Array([luff[i], leech[i], leech[i + 1], luff[i + 1]]), warm[i])
	# below the last row the foot is a hollow curve: it is painted from the straight line up to the curve by the sea behind, so close it here
	pen.strip(luff, shade, Color(0.62, 0.32, 0.45, 0.42))
	pen.strip(glow_a.slice(1, ROWS), glow_b.slice(1, ROWS), Color(1.0, 0.98, 0.84, 0.55))
	if foot.a > 0.0:
		pen.fill(PackedVector2Array([luff[5], leech[5], leech[6], luff[6]]), foot)
	if rich:
		for k in 3:
			var seam := PackedVector2Array()
			for j in 5:
				var v := j / 4.0
				var i := 1 + k * 2
				seam.append(luff[i].lerp(leech[i], v) + Vector2(0, 5.0 * sin(v * PI) * (0.4 + blow)))
			pen.line(seam, Color(0.78, 0.44, 0.28, 0.55), maxf(1.0, 1.1 * scale))
	var edge := luff.duplicate()
	edge.reverse()
	edge.append_array(leech)
	edge.append(tack)
	pen.line(edge, LINE, ink)

	# ---- hull: logs seen from the side, lit on top
	var deck := PackedVector2Array([Vector2(-55, -13), Vector2(-30, -12), Vector2(0, -11.5), Vector2(30, -12.5), Vector2(50, -15), Vector2(62, -20)])
	var keel := PackedVector2Array([Vector2(-47, 1), Vector2(-28, 2), Vector2(0, 2), Vector2(26, 2), Vector2(42, 1), Vector2(56, -12)])
	pen.strip(_grow(deck, Vector2(0, -2.0)), _grow(keel, Vector2(0, 2.0)), LINE)
	pen.strip(deck, keel, Color("a9531f"))
	var mid := PackedVector2Array()
	var under := PackedVector2Array()
	for i in deck.size():
		mid.append(deck[i].lerp(keel[i], 0.32))
		under.append(deck[i].lerp(keel[i], 0.68))
	pen.strip(deck, mid, Color("f2a53a"))
	pen.strip(under, keel, Color("6e2c1c"))
	if rich:
		pen.line(mid, Color("5a2418"), 1.0)
		for x in [-34.0, -8.0, 20.0]:
			pen.line(PackedVector2Array([Vector2(x, -12), Vector2(x + 1.5, 1)]), Color("4a1c18"), 1.6 * scale)
		# the bench of the mast and the basket for the fish
		pen.fill(PackedVector2Array([Vector2(-14, -17), Vector2(2, -17), Vector2(1, -12), Vector2(-13, -12)]), Color("7a3a20"))
		pen.fill(PackedVector2Array([Vector2(26, -24), Vector2(39, -24), Vector2(37, -13), Vector2(28, -13)]), LINE)
		pen.fill(PackedVector2Array([Vector2(27.5, -22.5), Vector2(37.5, -22.5), Vector2(36, -14), Vector2(29, -14)]), Color("d99a3c"))
	# the steering oar
	pen.line(PackedVector2Array([Vector2(-42, -19), Vector2(-70, 3)]), LINE, 3.6 * scale)
	pen.line(PackedVector2Array([Vector2(-42, -19), Vector2(-68, 2)]), Color("c98038"), 1.6 * scale)
	if rich:
		_helm(pen, clew, blow, ink)

## He stands on the last log and holds the rope of the mast: straight in the breeze, far out over the water in a gust.
static func _sailor(pen, knot: Vector2, blow: float, clock: float, ink: float, hat: bool) -> void:
	var lean := -(0.16 + 0.78 * clampf(blow, 0.0, 1.35)) + 0.02 * sin(clock * 0.21)
	var up := Vector2(0, -1).rotated(lean)
	var side := up.orthogonal() * -1.0        # to his front, to the right
	var feet := Vector2(-46, -13)
	var hip := feet + up * 19.0 - side * (3.0 + 4.0 * blow)
	var neck := hip + up * 15.0 + side * 1.0
	var head := neck + up * 5.5 + side * 1.0
	var hand := neck + side * 13.0 + up * (2.0 + 3.0 * blow)
	pen.line(PackedVector2Array([knot, hand, hip + side * 3.0]), Color("4a2a38"), 1.2)
	for k in 2:      # legs
		var foot := feet + Vector2(6.0 - 9.0 * k, 0)
		var knee := foot.lerp(hip, 0.5) + side * (2.5 - 1.5 * blow)
		pen.line(PackedVector2Array([foot, knee, hip]), LINE, 5.0 + ink)
		pen.line(PackedVector2Array([foot, knee, hip]), Color("3a3560") if k == 0 else Color("2c2748"), 5.0)
		pen.line(PackedVector2Array([foot, foot.lerp(knee, 0.7)]), SKIN, 3.2)
	pen.strip(PackedVector2Array([hip - side * 5.6, neck - side * 6.6]), PackedVector2Array([hip + side * 5.6, neck + side * 6.0]), LINE)
	pen.strip(PackedVector2Array([hip - side * 4.2, neck - side * 5.2]), PackedVector2Array([hip + side * 4.2, neck + side * 4.6]), Color("c9bcd8"))
	pen.strip(PackedVector2Array([hip, neck]), PackedVector2Array([hip + side * 4.2, neck + side * 4.6]), Color("f6ead8"))
	pen.line(PackedVector2Array([neck, hand]), LINE, 3.6 + ink)
	pen.line(PackedVector2Array([neck, hand]), SKIN, 3.2)
	pen.dot(head, 5.4, 5.6, LINE, lean)
	pen.dot(head, 4.0, 4.3, SKIN, lean)
	if hat:
		_hat(pen, head + up * 3.2, lean, ink)
	else:
		pen.dot(head + up * 2.4 - side * 0.8, 4.4, 2.6, Color("2a1a22"), lean)

## He sits by the mast and holds the boom.
static func _helm(pen, clew: Vector2, blow: float, ink: float) -> void:
	var hip := Vector2(-27, -15)
	var neck := hip + Vector2(-3.0 - 7.0 * blow, -14.0 + 2.0 * blow)
	var hand := neck + Vector2(12, 4)
	pen.line(PackedVector2Array([hand, clew]), Color("4a2a38"), 1.0)
	for pair in [[5.0 + ink, LINE], [4.8, Color("5a3a30")]]:
		pen.line(PackedVector2Array([hip, hip + Vector2(9, -8), hip + Vector2(14, 2)]), pair[1], pair[0])
	pen.strip(PackedVector2Array([hip + Vector2(-5.8, 1), neck + Vector2(-6, 0)]), PackedVector2Array([hip + Vector2(5.6, 1), neck + Vector2(5.8, 0)]), LINE)
	pen.strip(PackedVector2Array([hip + Vector2(-4.4, 0), neck + Vector2(-4.6, 0.6)]), PackedVector2Array([hip + Vector2(4.2, 0), neck + Vector2(4.4, 0.6)]), Color("d8432e"))
	pen.strip(PackedVector2Array([hip + Vector2(0.4, 0), neck + Vector2(0.6, 0.6)]), PackedVector2Array([hip + Vector2(4.2, 0), neck + Vector2(4.4, 0.6)]), Color("ff7a45"))
	pen.line(PackedVector2Array([neck + Vector2(1, 2), hand]), LINE, 3.4 + ink)
	pen.line(PackedVector2Array([neck + Vector2(1, 2), hand]), SKIN, 3.0)
	var head := neck + Vector2(1, -5)
	pen.dot(head, 5.2, 5.4, LINE)
	pen.dot(head, 3.9, 4.1, SKIN)
	_hat(pen, head + Vector2(0, -3), 0.0, ink)

static func _hat(pen, at: Vector2, turn: float, ink: float) -> void:
	pen.dot(at, 9.4 + ink * 0.5, 2.9 + ink * 0.5, LINE, turn)
	pen.dot(at + Vector2(0, -2.6).rotated(turn), 4.6 + ink * 0.5, 3.6 + ink * 0.5, LINE, turn)
	pen.dot(at, 9.0, 2.4, STRAW, turn)
	pen.dot(at + Vector2(0, -2.6).rotated(turn), 4.3, 3.2, Color("ffe08a"), turn)
