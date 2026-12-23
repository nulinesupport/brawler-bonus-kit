extends "res://kit/piece.gd"
## SEA BREEZE
const Pen := preload("res://pieces/weather_fortaleza/pen.gd")
const Raft := preload("res://pieces/weather_fortaleza/raft.gd")
const Sand := preload("res://pieces/weather_fortaleza/sand.gd")

const BREEZE := 0.2       # the wind between two gusts
const LAG := 112.0        # ticks from the first sign at the horizon to the road
const CROSS := 0.09       # ticks per px: the gust needs 86 ticks from the left side to the right side

var pen := Pen.new()

func info() -> Dictionary:
	return {"kind": "weather", "title": "Sea breeze", "city": "fortaleza", "seconds": 20}

func start() -> void:
	s.gust = -900
	s.next = 110
	s.power = 0.0
	s.n = 0
	s.seed = 1
	s.run = 0.0
	s.sail = 330.0

func tick(_inputs: Array) -> void:
	if s.t == s.next:
		s.n += 1
		s.gust = s.t
		s.power = 1.25 if int(s.n) % 3 == 2 else rand_float(0.8, 0.95)
		s.next = s.t + rand_int(385, 420)
		s.seed = rand_int(1, 9999)
	s.run += 1.5 + 5.5 * _puff(s.t - s.gust - LAG * 0.85 - 43.0)
	s.sail += 0.22 + 0.5 * _puff(s.t - s.gust - 60.0)

## How hard the gust blows `age` ticks after it reached a place.
func _puff(age: float) -> float:
	if age <= 0.0 or age >= 190.0:
		return 0.0
	return s.power * Kit.ease_out(minf(age / 18.0, 1.0)) * (1.0 - Kit.ease_io(Kit.span(age, 80.0, 190.0)))

func _age(depth: float, x: float) -> float:
	return s.t - s.gust - depth * LAG - clampf(x, -100.0, 1060.0) * CROSS

## A thing that bends in the wind and comes back: it goes too far first, then settles.
func _bend(age: float) -> float:
	return BREEZE + s.power * (_spring(age) - _spring(age - 95.0))

func _spring(age: float) -> float:
	if age <= 0.0:
		return 0.0
	return 1.0 - exp(-0.045 * age) * (cos(0.105 * age) + 0.43 * sin(0.105 * age))

func draw(c: CanvasItem) -> void:
	_rafts(c)
	for i in (6 if light else 20):
		_sand(c, i, i / 20.0)

func draw_front(c: CanvasItem) -> void:
	for i in 3:
		_sand(c, 40 + i, 1.05 + 0.07 * i)

func _rafts(c: CanvasItem) -> void:
	var x: float = fposmod(s.sail - view_x * 0.55, 1500.0) - 200.0
	var blow := _bend(_age(0.28, x))
	var clock: float = s.t
	var place := Transform2D(0.03 * sin(clock * 0.045) + 0.05 * (blow - BREEZE), Vector2(1, 1), 0.0, Vector2(x, 221.0 + 1.6 * sin(clock * 0.05)))
	pen.aim(c, place, Raft.SIZE, view_x)
	Raft.paint(pen, blow, clock, 1.0, Color("2d8fb0", 0.0), not light)

func _sand(c: CanvasItem, i: int, lane: float) -> void:
	var big := lerpf(0.5, 1.3, lane)
	var pos: float = Kit.noise(i) * 1500.0 + s.run * lerpf(0.75, 1.2, lane) - view_x
	var turn := floorf(pos / 1500.0)
	var seed_n := i * 53 + int(turn) * 17
	var long := (150.0 + 200.0 * Kit.noise(seed_n)) * big
	var x := pos - turn * 1500.0 - 450.0
	var y := lerpf(330.0, 486.0, lane) + 14.0 * (Kit.noise(seed_n + 1) - 0.5)
	if x > 960.0 or x + long < 0.0:
		return
	var wind := _puff(_age(0.7 + 0.35 * lane, x + long * 0.6))
	var alpha := clampf((0.35 if i % 4 == 0 else 0.0) + wind, 0.0, 1.0)
	if alpha < 0.04:
		return
	var line := PackedVector2Array()
	for k in 15:
		var px := x + long * k / 14.0
		var gx := px + view_x
		line.append(Vector2(px, y + big * (4.5 * sin(gx * 0.0125 + y * 0.035 + s.t * 0.006) + 3.0 * sin(gx * 0.027 - y * 0.05 - s.t * 0.011))))
	Sand.ribbon(c, line, big * (3.0 + 4.0 * Kit.noise(seed_n + 2)), alpha, seed_n, s.t, not light)

func make_sounds() -> Dictionary:
	return {"gust": Synth.hiss(1.4, 0.18, 0.93)}
