extends Control

signal swung(strength: float, sideways: float)
signal lifted(relative: float)
signal driven(offset: Vector2)
signal camera_moved(pan: Vector2, zoom: float)
signal camera_finished
signal reset_requested(point: Vector2)

@export_range(10.0, 60.0) var deadzone := 34.0
@export_range(0.6, 1.6) var sensitivity := 1.0
const TAP_TIME_MS := 300
const DOUBLE_TAP_TIME_MS := 350
const DOUBLE_TAP_RADIUS := 60.0

var drive_area := Rect2()
var hud_buttons: Array[Control] = []
var _positions: Dictionary[int, Vector2] = {}
var _first := -1
var _second := -1
var _multitouch := false
var _blocked := false
var _dragged := false
var _origin := Vector2.ZERO
var _latest := Vector2.ZERO
var _started := 0
var _last_tap_time := -1000
var _last_tap := Vector2.ZERO


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_PAUSABLE
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _input(event: InputEvent) -> void:
	var handled := false
	if event is InputEventScreenTouch:
		var blocked := false
		for button in hud_buttons:
			if button.visible and button.get_global_rect().has_point(event.position):
				blocked = true
				break
		handled = touch(event.index, event.position, event.pressed, event.canceled, blocked, Time.get_ticks_msec())
	elif event is InputEventScreenDrag:
		handled = drag(event.index, event.position)
	if handled:
		get_viewport().set_input_as_handled()


func touch(index: int, point: Vector2, pressed: bool, cancelled: bool, blocked: bool, now: int) -> bool:
	if pressed and not cancelled:
		if _positions.has(index):
			return not _blocked
		if _positions.is_empty():
			_first = index
			_origin = point
			_latest = point
			_started = now
			_dragged = false
			_blocked = blocked
		elif _positions.size() == 1 and not _multitouch:
			_second = index
			_multitouch = true
			_blocked = _blocked or blocked
			_last_tap_time = -1000
		else:
			_multitouch = true
		_positions[index] = point
		queue_redraw()
		return not _blocked
	if not _positions.has(index):
		return false
	var handled := not _blocked
	if not _multitouch and not _blocked and not cancelled:
		_commit_single(point, now)
	if _multitouch and not _blocked and not cancelled and _positions.size() == 2 \
			and _positions.has(_first) and _positions.has(_second):
		camera_finished.emit()
	if cancelled:
		_blocked = true
		_last_tap_time = -1000
	_positions.erase(index)
	if _positions.is_empty():
		_reset_sequence()
	queue_redraw()
	return handled


func drag(index: int, point: Vector2) -> bool:
	if not _positions.has(index):
		return false
	var prior: Vector2 = _positions[index]
	_positions[index] = point
	if _blocked:
		return false
	if _multitouch:
		if _positions.size() == 2 and _positions.has(_first) and _positions.has(_second):
			var other: Vector2 = _positions[_second if index == _first else _first]
			var old_gap := maxf(12.0, prior.distance_to(other))
			var new_gap := maxf(12.0, point.distance_to(other))
			camera_moved.emit((point - prior) * 0.5, log(new_gap / old_gap))
	else:
		_latest = point
		_dragged = _dragged or _origin.distance_to(point) >= deadzone
		queue_redraw()
	return true


func _commit_single(point: Vector2, now: int) -> void:
	var offset := point - _origin
	var elapsed := now - _started
	if offset.length() < deadzone:
		if not _dragged and elapsed <= TAP_TIME_MS and not drive_area.has_point(_origin):
			if now - _last_tap_time <= DOUBLE_TAP_TIME_MS and _last_tap.distance_to(point) <= DOUBLE_TAP_RADIUS:
				reset_requested.emit(point)
				_last_tap_time = -1000
			else:
				_last_tap = point
				_last_tap_time = now
		return
	_last_tap_time = -1000
	if drive_area.has_point(_origin):
		driven.emit((offset / 180.0 * sensitivity).limit_length())
	elif absf(offset.y) >= absf(offset.x) * 1.35:
		lifted.emit(clampf(offset.y / 560.0 * sensitivity, -0.65, 0.65))
	else:
		var speed := offset.length() / maxf(0.075, elapsed / 1000.0)
		var strength := clampf((speed / 1250.0 * 0.86 + offset.length() / 470.0 * 0.14) * sensitivity, 0.12, 1.0)
		var diagonal := clampf(absf(offset.y) / maxf(absf(offset.x), 1.0), 0.0, 1.0)
		swung.emit(strength, signf(offset.x) * lerpf(0.065, 0.22, diagonal))


func _draw() -> void:
	if _positions.is_empty() or _multitouch or _blocked or not _dragged or drive_area.has_point(_origin):
		return
	var line_start := _latest.lerp(_origin, 0.48)
	draw_line(line_start, _latest, Color(1, 0.76, 0.29, 0.27), 12.0, true)
	draw_line(line_start, _latest, Color(1, 0.85, 0.46, 0.85), 3.0, true)
	draw_circle(_latest, 7.0, Color(1, 0.85, 0.46, 0.92), true, -1.0, true)


func clear_touches() -> void:
	_positions.clear()
	_last_tap_time = -1000
	_reset_sequence()
	queue_redraw()


func _reset_sequence() -> void:
	_first = -1
	_second = -1
	_multitouch = false
	_blocked = false
	_dragged = false
