extends Control

# Illustrated district road: each stop is a framed render of its contract on
# a winding route, with its star row underneath. The invisible buttons keep
# the same positions, so tapping still opens the briefing.

const Catalog := preload("res://scripts/gameplay/contract_catalog.gd")
const EARNED := preload("res://assets/awards/star-earned.png")
const EMPTY := preload("res://assets/awards/star-locked.png")
var _next := -1
var _stars: Array[int] = []
var _ids: Array[int] = []
var _art: Array[Texture2D] = []
var _spots := PackedVector2Array()
var _panel: StyleBoxFlat


const STOP := 96.0
const GAP := 14.0


func build(sites: Array, save: RefCounted, inspect: Callable) -> void:
	custom_minimum_size.y = 284
	_panel = StyleBoxFlat.new()
	_panel.bg_color = Color("#103451")
	_panel.border_color = Color("#46879a")
	_panel.set_border_width_all(2)
	_panel.set_corner_radius_all(18)
	_next = save.next_uncleared_site()
	for id: int in sites:
		var spec := Catalog.SPECS[id]
		_ids.append(id)
		_stars.append(save.best(spec.id))
		var path := "res://assets/ui/thumbnails/%s.jpg" % spec.id
		_art.append(load(path) as Texture2D if ResourceLoader.exists(path) else null)
		var stop := Button.new()
		stop.flat = true
		stop.text = ""
		stop.tooltip_text = spec.title
		stop.set_meta("next", id == _next)
		stop.custom_minimum_size = Vector2(104, 104)
		stop.size = Vector2(104, 104)
		stop.pressed.connect(inspect.bind(id))
		add_child(stop)
	resized.connect(queue_redraw)
	queue_redraw()


func _draw() -> void:
	if _panel:
		draw_style_box(_panel, Rect2(Vector2.ZERO, size))
	_spots.clear()
	# Stops shrink to fit when a district is long, so thumbnails never pile up.
	var count := _stars.size()
	var usable := maxf(size.x - 132.0, 1.0)
	var step := usable / maxf(count - 1.0, 1.0) if count > 1 else 0.0
	var scale := clampf((step - GAP) / STOP, 0.0, 1.0) if count > 1 else 1.0
	scale = maxf(scale, 0.5)
	var radius := STOP * 0.5 * scale
	for i in count:
		var point := Vector2(66 + usable * i / maxf(count - 1.0, 1.0), 122 + 36 * sin(1.1 * i))
		_spots.append(point)
		get_child(i).position = point - Vector2(52, 52)
	if _spots.size() < 2:
		return
	draw_polyline(_spots, Color("#09263e"), 36 * scale, true)
	draw_polyline(_spots, Color("#57a7b8"), 25 * scale, true)
	draw_polyline(_spots, Color("#ffd43b"), 3, true)
	var font := get_theme_default_font()
	for i in count:
		var point := _spots[i]
		var is_next := bool(get_child(i).get_meta("next"))
		if is_next:
			draw_circle(point, radius + 12, Color("#ff8a32"), false, 6.0, true)
			draw_circle(point, radius + 6, Color("#ffeb94"), false, 2.5, true)
		var art: Texture2D = _art[i]
		if art:
			var image_size := art.get_size()
			var side := minf(image_size.x, image_size.y)
			var region := Rect2((image_size - Vector2(side, side)) * 0.5, Vector2(side, side))
			draw_texture_rect_region(art, Rect2(point - Vector2(radius, radius), Vector2(radius * 2, radius * 2)), region, Color.WHITE)
		else:
			draw_circle(point, radius - 2, Color("#175180"), true, -1, true)
		var ring := Color("#ffd43b") if _stars[i] > 0 else Color("#81c6dd")
		draw_circle(point, radius, ring, false, 5.0 * scale, true)
		draw_circle(point, radius - 7, Color("#00000033"), false, 2.0, true)
		# Number badge.
		var badge := point + Vector2(-radius + 10, -radius + 8)
		draw_circle(badge, 17 * scale, Color("#182129"), true, -1, true)
		draw_circle(badge, 17 * scale, Color("#ffd43b"), false, 2.5 * scale, true)
		var label := "%02d" % (Catalog.ORDER.find(_ids[i]) + 1)
		var text_size := font.get_string_size(label, HORIZONTAL_ALIGNMENT_LEFT, -1, roundi(18 * scale))
		draw_string(font, badge + Vector2(-text_size.x * 0.5, text_size.y * 0.35), label,
			HORIZONTAL_ALIGNMENT_LEFT, -1, roundi(18 * scale), Color("#fff5df"))
		# Star row.
		for j in 3:
			var star := 26.0 * scale
			var pos := point + Vector2(-39 * scale + 26 * scale * j, radius + 6 - (5 if j == 1 else 0))
			draw_texture_rect(EARNED if j < _stars[i] else EMPTY, Rect2(pos, Vector2(star, star)), false)
