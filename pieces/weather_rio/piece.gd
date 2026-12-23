extends "res://kit/piece.gd"
## WORKED EXAMPLE: fireflies. A weather is painted over the city: draw() behind the fighters, draw_front() before them.
## It needs almost no state: a motion that is a formula of the clock can live in draw. Things that happen (a gust, a bolt)
## are decided in tick, so that every player sees them at the same moment.
const MANY := 46
const FEW := 16

func info() -> Dictionary:
	return {"kind": "weather", "title": "Fireflies", "city": "curitiba", "seconds": 20}

func start() -> void:
	s.gust = -400       # the tick in which the last gust began
	s.next = 180

func tick(_inputs: Array) -> void:
	if s.t == s.next:
		s.gust = s.t
		s.next = s.t + rand_int(300, 480)
		play("gust")

func _fly(c: CanvasItem, i: int, depth: float) -> void:
	var clock: float = s.t + Kit.noise(i) * 900.0
	var blow := Kit.swell(Kit.span(s.t - s.gust, i % 20, 110 + i % 20)) * 130.0
	# far things scroll slowly with the camera, near things fast
	var x := fposmod(Kit.noise(i + 100) * 1100.0 + sin(clock * 0.013) * 60.0 + clock * 0.12 + blow - view_x * depth, 1040.0) - 40.0
	var y := 150.0 + Kit.noise(i + 200) * 290.0 * depth + sin(clock * 0.021 + i) * 26.0 - blow * 0.25
	var glow := pow(0.5 + 0.5 * sin(clock * 0.05 + i * 1.7), 3.0)
	var r := 2.0 + 2.2 * depth
	if not light:
		c.draw_circle(Vector2(x, y), r * (3.0 + 4.0 * glow), Color(0.85, 1.0, 0.35, 0.07 + 0.12 * glow))
		c.draw_circle(Vector2(x, y), r * 2.0, Color(0.9, 1.0, 0.4, 0.3 * glow))
	c.draw_circle(Vector2(x, y), r, Color(0.35, 0.3, 0.1).lerp(Color(1.0, 1.0, 0.7), glow))

func draw(c: CanvasItem) -> void:
	c.draw_rect(Rect2(0, 0, Kit.W, Kit.H), Color(0.08, 0.04, 0.3, 0.3))   # dusk
	for i in (FEW if light else MANY):
		_fly(c, i, 0.4 + 0.4 * Kit.noise(i + 300))

func draw_front(c: CanvasItem) -> void:
	for i in (3 if light else 9):
		_fly(c, 500 + i, 1.15)

func make_sounds() -> Dictionary:
	return {"gust": Synth.hiss(1.4, 0.18, 0.93)}
