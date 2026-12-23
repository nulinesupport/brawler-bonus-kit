extends "res://kit/piece.gd"
const Place := preload("res://pieces/kite_duel/place.gd")
var place := Place.new()
func info() -> Dictionary:
	return {"kind": "bonus", "title": "Kite duel", "city": "rio", "seconds": 26}
func draw(c: CanvasItem) -> void:
	place.draw(c, s.t, clampf((s.t - 20.0) / 40.0, 0.0, 1.0), s.t)
	for h in s.heroes:
		Hero.draw(c, h, s.t)
func finished() -> bool:
	return s.t > 1600
