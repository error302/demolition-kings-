extends Control

signal swung(strength: float, sideways: float)
signal lifted(relative: float)
signal driven(offset: Vector2)
signal camera_moved(pan: Vector2, zoom: float)
signal camera_finished
signal reset_requested(point: Vector2)

enum Action { DRIVE, SWING, HOIST, CAMERA }

const RADIUS := 78.0
const SWING_RANGE := 164.0
const SWING_DEADZONE := 22.0
const GOLD := Color("#f9c566")
const INK := Color("#16212de6")

var sensitivity := 1.0
var drive_area := Rect2()
var swing_area := Rect2()
var hoist_area := Rect2()
var hud_buttons: Array[Control] = []
var _owners: Dictionary[int, Action] = {}
var _points: Dictionary[int, Vector2] = {}
var _origins: Dictionary[int, Vector2] = {}
var _began: Dictionary[int, int] = {}
var _cameras: Array[int] = []
var _camera_moved := false
var _last_tap_time := -1000
var _last_tap := Vector2.ZERO
var _height := 0.15


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_PAUSABLE
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func layout(rect: Rect2) -> void:
	var end := rect.end
	var bottom := end.y - 18.0
	drive_area = Rect2(rect.position.x, bottom - 240.0, 295.0, 240.0)
	swing_area = Rect2(end.x - 435.0, bottom - 255.0, 265.0, 255.0)
	hoist_area = Rect2(end.x - 137.0, bottom - 249.0, 128.0, 249.0)
	queue_redraw()


func set_height(value: float) -> void:
	if not is_equal_approx(_height, value):
		_height = value
		queue_redraw()


func _input(event: InputEvent) -> void:
	var handled := false
	if event is InputEventScreenTouch:
		var blocked := hud_buttons.any(func(button: Control) -> bool:
			return button.visible and button.get_global_rect().has_point(event.position))
		handled = touch(event.index, event.position, event.pressed, event.canceled, blocked, Time.get_ticks_msec())
	elif event is InputEventScreenDrag:
		handled = drag(event.index, event.position)
	if handled:
		get_viewport().set_input_as_handled()


func touch(index: int, point: Vector2, pressed: bool, cancelled: bool, blocked: bool, now: int) -> bool:
	if pressed and not cancelled:
		if blocked or _owners.has(index):
			return false
		var action := _area_at(point)
		if action != Action.CAMERA and action in _owners.values():
			return true
		_owners[index] = action
		_points[index] = point
		_origins[index] = point
		_began[index] = now
		if action == Action.CAMERA:
			_cameras.append(index)
			if _cameras.size() > 1:
				_camera_moved = true
		queue_redraw()
		return true
	if not _owners.has(index):
		return false
	var action := _owners[index]
	var delta := point - _origins[index]
	match action:
		Action.DRIVE:
			driven.emit(Vector2.ZERO)
		Action.SWING:
			if not cancelled and delta.length() >= SWING_DEADZONE:
				swung.emit(_power(delta), clampf(delta.x / 420.0, -0.20, 0.20))
		Action.CAMERA:
			_cameras.erase(index)
			if _cameras.is_empty():
				if not cancelled and not _camera_moved and delta.length() < 22.0 and now - _began[index] <= 300:
					if now - _last_tap_time <= 350 and point.distance_to(_last_tap) < 60.0:
						reset_requested.emit(point)
						_last_tap_time = -1000
					else:
						_last_tap_time = now
						_last_tap = point
				if _camera_moved:
					camera_finished.emit()
				_camera_moved = false
	_owners.erase(index)
	_points.erase(index)
	_origins.erase(index)
	_began.erase(index)
	queue_redraw()
	return true


func drag(index: int, point: Vector2) -> bool:
	if not _owners.has(index):
		return false
	var prior := _points[index]
	var delta := point - prior
	_points[index] = point
	match _owners[index]:
		Action.DRIVE:
			var stick := (point - _origins[index]) / RADIUS
			var speed := clampf((stick.length() - 0.12) / 0.88 * sensitivity, 0.0, 1.0)
			driven.emit(stick.normalized() * speed)
		Action.HOIST:
			lifted.emit(clampf(delta.y / 440.0 * sensitivity, -0.65, 0.65))
		Action.CAMERA:
			if _cameras.size() == 1:
				if _camera_moved or point.distance_to(_origins[index]) >= 12.0:
					camera_moved.emit(delta, 0.0)
					_camera_moved = true
			elif _cameras.size() == 2:
				var other := _points[_cameras[1] if _cameras[0] == index else _cameras[0]]
				var old_gap := maxf(12.0, prior.distance_to(other))
				var new_gap := maxf(12.0, point.distance_to(other))
				camera_moved.emit(delta * 0.5, log(new_gap / old_gap))
	queue_redraw()
	return true


func clear_touches() -> void:
	if Action.DRIVE in _owners.values():
		driven.emit(Vector2.ZERO)
	_owners.clear()
	_points.clear()
	_origins.clear()
	_began.clear()
	_cameras.clear()
	_camera_moved = false
	_last_tap_time = -1000
	queue_redraw()


func _area_at(point: Vector2) -> Action:
	if drive_area.has_point(point):
		return Action.DRIVE
	if swing_area.has_point(point):
		return Action.SWING
	if hoist_area.has_point(point):
		return Action.HOIST
	return Action.CAMERA


func _power(delta: Vector2) -> float:
	return clampf(delta.length() * sensitivity / SWING_RANGE, 0.0, 1.0)


func _draw() -> void:
	if not drive_area.has_area():
		return
	var stick_origin := drive_area.get_center() - Vector2(0, 14)
	var stick_tip := stick_origin
	for index in _owners:
		if _owners[index] == Action.DRIVE:
			stick_origin = _origins[index]
			stick_tip = stick_origin + (_points[index] - stick_origin).limit_length(RADIUS)
	draw_circle(stick_origin, RADIUS, INK, true, -1.0, true)
	draw_circle(stick_origin, RADIUS, GOLD.darkened(0.25), false, 2.0, true)
	draw_circle(stick_tip, 35.0, GOLD, true, -1.0, true)
	_caption("DRIVE", drive_area.get_center().x, drive_area.end.y - 6)
	var swing_center := swing_area.get_center() - Vector2(0, 24)
	draw_circle(swing_center, 64.0, INK, true, -1.0, true)
	draw_circle(swing_center, 64.0, GOLD, false, 3.0, true)
	draw_line(swing_center - Vector2(0, 21), swing_center + Vector2(0, 17), GOLD, 4.0, true)
	draw_polyline(PackedVector2Array([swing_center + Vector2(-11, 7), swing_center + Vector2(0, 20), swing_center + Vector2(11, 7)]), GOLD, 3.5, true)
	_caption("PULL TO SWING", swing_center.x, swing_area.end.y - 6)
	for index in _owners:
		if _owners[index] == Action.SWING:
			var origin := _origins[index]
			var tip := _points[index]
			var charge := _power(tip - origin)
			draw_line(origin, tip, GOLD, 6.0, true)
			draw_arc(swing_center, 78.0, -PI * 0.5, -PI * 0.5 + TAU * charge, 48, GOLD, 8.0, true)
	var lift_center := hoist_area.get_center() - Vector2(0, 12)
	draw_rect(Rect2(lift_center - Vector2(30, 77), Vector2(60, 154)), INK)
	draw_line(lift_center - Vector2(0, 53), lift_center + Vector2(0, 53), GOLD.darkened(0.45), 3.0, true)
	draw_circle(lift_center + Vector2(0, lerpf(53.0, -53.0, _height)), 15.0, GOLD, true, -1.0, true)
	_caption("HOIST", lift_center.x, hoist_area.end.y - 6)


func _caption(message: String, x: float, y: float) -> void:
	var font := ThemeDB.fallback_font
	var width := font.get_string_size(message, HORIZONTAL_ALIGNMENT_LEFT, -1, 25).x
	var at := Vector2(x - width * 0.5, y)
	draw_string(font, at + Vector2(1, 2), message, HORIZONTAL_ALIGNMENT_LEFT, -1.0, 25, INK)
	draw_string(font, at, message, HORIZONTAL_ALIGNMENT_LEFT, -1.0, 25, Color.WHITE)
