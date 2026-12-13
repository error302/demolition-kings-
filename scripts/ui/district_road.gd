extends Control

const Catalog := preload("res://scripts/gameplay/contract_catalog.gd")
const EARNED := preload("res://assets/awards/star-earned.png")
const EMPTY := preload("res://assets/awards/star-locked.png")
var _next := -1
var _stars: Array[int] = []
var _spots := PackedVector2Array()


func build(sites: Array, save: RefCounted, inspect: Callable) -> void:
	custom_minimum_size.y = 260
	_next = save.next_uncleared_site()
	for id: int in sites:
		var spec := Catalog.SPECS[id]
		_stars.append(save.best(spec.id))
		var stop := Button.new()
		stop.flat = true
		stop.text = "%02d" % (Catalog.ORDER.find(id) + 1)
		stop.tooltip_text = spec.title
		stop.set_meta("next", id == _next)
		stop.add_theme_font_size_override("font_size", 30)
		stop.custom_minimum_size = Vector2(100, 100)
		stop.size = Vector2(100, 100)
		stop.pressed.connect(inspect.bind(id))
		add_child(stop)
	resized.connect(queue_redraw)
	queue_redraw()


func _draw() -> void:
	_spots.clear()
	for i in _stars.size():
		var point := Vector2(56 + (size.x - 112) * i / (_stars.size()-1.0), 104 + 34*sin(1.1*i))
		_spots.append(point)
		get_child(i).position = point - Vector2(50,50)
	if _spots.size() < 2:
		return
	draw_polyline(_spots, Color("#09263e"), 34, true)
	draw_polyline(_spots, Color("#46879a"), 21, true)
	for i in _spots.size():
		var point := _spots[i]
		if get_child(i).get_meta("next"):
			draw_circle(point, 54, Color("#ff8a32"), true, -1, true)
			draw_circle(point, 49, Color("#ffeb94"), true, -1, true)
		draw_circle(point + Vector2(0,6), 46, Color("#082336"), true, -1, true)
		draw_circle(point, 45, Color("#ffcb3a") if _stars[i] else Color("#81c6dd"), true, -1, true)
		draw_circle(point, 38, Color("#087563") if _stars[i] else Color("#175180"), true, -1, true)
		for j in 3:
			var pos := point + Vector2(-42 + 29*j, 50 - (6 if j==1 else 0))
			draw_texture_rect(EARNED if j < _stars[i] else EMPTY, Rect2(pos, Vector2(29,29)), false)
