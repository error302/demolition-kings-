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
const GOLD := Color("#eab83f")
const INK := Color("#182129df")

var mouse_play := false
var sensitivity := 1.0
var drive_area := Rect2()
var strong := false
var bulldozer := false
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
var _rail := _hoist_rail()


var _guiding := false
var _phase := 0.0


func guide(enabled: bool, reduced := false) -> void:
	_guiding = enabled
	_phase = 0.30 if reduced else 0.0
	set_process(enabled and not reduced)
	queue_redraw()


func _process(delta: float) -> void:
	_phase = fmod(_phase + delta * 0.65, 1.0)
	queue_redraw()


func _draw_guide() -> void:
	var origin := swing_area.get_center() + Vector2(0, 118)
	var tip := origin + Vector2(27, -maxf(196.0, SWING_RANGE / maxf(0.5, sensitivity)))
	var arrow := PackedVector2Array([tip + Vector2(-26, 24), tip, tip + Vector2(20, 31)])
	for outline in [true, false]:
		var color := INK if outline else Color("#ffcf36")
		var width := 18.0 if outline else 9.0
		draw_line(origin, tip, color, width, true)
		draw_polyline(arrow, color, width, true)
	var thumb := origin.lerp(tip, smoothstep(0.1, 0.82, _phase))
	draw_circle(thumb, 31, INK, true, -1, true)
	draw_circle(thumb, 24, Color.WHITE, false, 5, true)
	draw_circle(thumb, 14, GOLD, true, -1, true)


func _ready() -> void:
	set_process(false)
	process_mode = Node.PROCESS_MODE_PAUSABLE
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func layout(rect: Rect2, left_handed := false) -> void:
	var end := rect.end
	var bottom := end.y - 18.0
	drive_area = Rect2(rect.position.x, bottom - 240.0, 295.0, 240.0)
	swing_area = Rect2(rect.position + rect.size * Vector2(0.50, 0.23),
		rect.size * Vector2(0.50, 0.77))
	hoist_area = Rect2(end.x - 137.0, bottom - 249.0, 128.0, 249.0)
	if left_handed:
		var mirror := rect.position.x + end.x
		drive_area.position.x = mirror - drive_area.end.x
		swing_area.position.x = mirror - swing_area.end.x
		hoist_area.position.x = mirror - hoist_area.end.x
	queue_redraw()


func set_height(value: float) -> void:
	if not is_equal_approx(_height, value):
		_height = value
		queue_redraw()


func _input(event: InputEvent) -> void:
	var handled := false
	if mouse_play and event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		var blocked := hud_buttons.any(func(button: Control) -> bool:
			return button.is_visible_in_tree() and button.get_global_rect().has_point(event.position))
		handled = touch(-1, event.position, event.pressed, event.canceled, blocked, Time.get_ticks_msec())
	elif mouse_play and event is InputEventMouseMotion:
		handled = drag(-1, event.position)
	elif event is InputEventScreenTouch:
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
		if action in [Action.SWING, Action.CAMERA]:
			var had_world_touch := not _cameras.is_empty()
			for finger in _owners:
				if _owners[finger] == Action.SWING:
					_owners[finger] = Action.CAMERA
					_cameras.append(finger)
					had_world_touch = true
			if had_world_touch:
				action = Action.CAMERA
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
	if hoist_area.has_point(point):
		return Action.HOIST
	if not bulldozer and swing_area.has_point(point):
		return Action.SWING
	return Action.CAMERA


func _power(delta: Vector2) -> float:
	return clampf(delta.length() * sensitivity / SWING_RANGE, 0.0, 1.0)


func _draw() -> void:
	if not drive_area.has_area():
		return
	if _guiding and _owners.is_empty() and not bulldozer:
		_draw_guide()
	var stick_origin := drive_area.get_center() - Vector2(0, 14)
	var stick_tip := stick_origin
	for index in _owners:
		if _owners[index] == Action.DRIVE:
			stick_origin = _origins[index]
			stick_tip = stick_origin + (_points[index] - stick_origin).limit_length(RADIUS)
	draw_circle(stick_origin, RADIUS, INK, true, -1.0, true)
	draw_circle(stick_origin, RADIUS, Color.WHITE if strong else Color("#eab83f88"), false, 5.0 if strong else 2.0, true)
	draw_circle(stick_origin, RADIUS * 0.72, Color("#c4b69460"), false, 1.0, true)
	for step in range(4):
		var tick := Vector2.RIGHT.rotated(PI * 0.5 * step)
		draw_line(stick_origin + tick * 61.0, stick_origin + tick * 72.0, GOLD, 2.0, true)
	draw_circle(stick_tip, 38.0 if strong else 29.0, GOLD, true, -1.0, true)
	for index in _owners:
		if _owners[index] == Action.SWING:
			var origin := _origins[index]
			var tip := _points[index]
			var charge := _power(tip - origin)
			var direction := (tip - origin).normalized()
			draw_line(origin, tip, GOLD.lerp(Color("#e97625"), charge), 5.0, true)
			draw_circle(origin, 26.0, INK, true, -1.0, true)
			draw_arc(origin, 25.0, -PI * 0.5, -PI * 0.5 + TAU * charge, 32, GOLD, 4.0, true)
			if not direction.is_zero_approx():
				draw_polyline(PackedVector2Array([tip - direction.rotated(0.55) * 22.0, tip,
					tip - direction.rotated(-0.55) * 22.0]), GOLD, 4.0, true)
	var lift_center := hoist_area.get_center() - Vector2(0, 12)
	draw_style_box(_rail, Rect2(lift_center - Vector2(24, 75), Vector2(48, 150)))
	draw_line(lift_center - Vector2(0, 53), lift_center + Vector2(0, 53), GOLD.darkened(0.45), 3.0, true)
	draw_circle(lift_center + Vector2(0, lerpf(53.0, -53.0, _height)), 21.0 if strong else 15.0, GOLD, true, -1.0, true)
	var hook := lift_center + Vector2(0, 96)
	if bulldozer:
		draw_polyline(PackedVector2Array([hook + Vector2(-16, -10), hook + Vector2(-12, 0), hook + Vector2(12, 0), hook + Vector2(16, -10)]), GOLD, 4.0, true)
		return
	draw_line(hook - Vector2(0, 12), hook, GOLD, 3.0, true)
	draw_arc(hook + Vector2(-4, 1), 5.0, 0.0, PI * 1.25, 12, GOLD, 3.0, true)


func _hoist_rail() -> StyleBoxFlat:
	var rail := StyleBoxFlat.new()
	rail.bg_color = INK
	rail.set_corner_radius_all(24)
	return rail
