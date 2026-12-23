extends "res://kit/boss.gd"
const Ink := preload("res://pieces/mula/ink.gd")
const Beast := preload("res://pieces/mula/beast.gd")

func info() -> Dictionary:
	return {"kind": "boss", "title": "Mula sem cabeca", "city": "salvador", "seconds": 99, "intro": 140, "outro": 270}

func start() -> void:
	s.boss = {"x": 700.0, "y": 420.0, "half": 80.0, "tall": 200.0, "hp": 640 if s.players == 1 else 1400, "z": 0.0}

func moves() -> Dictionary:
	return {"gallop": {"warn": 44, "live": 90, "wide": 130, "deep": 52, "damage": 16, "guard": false, "jump": false}}

func draw(c: CanvasItem) -> void:
	var b: Dictionary = s.boss
	var p: Dictionary = Beast.STAND.duplicate()
	var bones := Beast.bones(p)
	c.draw_set_transform_matrix(Transform2D(Vector2(b.dir, 0), Vector2(0, 1), Vector2(b.x, b.y)))
	var look := {"white": 0.0, "fire": s.get("fire", 1.0), "clock": float(s.t + b.t), "lean": s.get("lean", Vector2(0, 0)), "jaw": s.get("jaw", 0.0), "face": s.get("face", "calm"),
		"gaze": Vector2(1, 0), "tones": [Color("e2342c"), Color("ff8a24"), Color("ffdc4a")]}
	Beast.hide(c, bones, look)
	Beast.fire_head(c, bones, look)
	c.draw_set_transform(Vector2.ZERO)
