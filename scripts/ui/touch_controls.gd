extends Control

signal swung(strength: float, sideways: float)
signal lifted(relative: float)
signal driven(offset: Vector2)
signal camera_moved(pan: Vector2, zoom: float)
signal camera_finished
signal reset_requested(point: Vector2)

enum Action { DRIVE, SWING, HOIST, CAMERA }

const RADIUS := 112.0
const DRIVE_RANGE := 96.0
const SWING_RANGE := 190.0
const SWING_DEADZONE := 22.0
const GOLD := Color("#ffd43b")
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
var _reduced := false
var _after_origin := Vector2.ZERO
var _after_tip := Vector2.ZERO
var _after_born := -1000
var _after_power := 0.0


func guide(enabled: bool, reduced := false) -> void:
	_guiding = enabled
	_reduced = reduced
	_phase = 0.30 if reduced else 0.0
	set_process(enabled and not reduced)
	queue_redraw()


func _process(delta: float) -> void:
	_phase = fmod(_phase + delta * 0.65, 1.0)
	if _after_born >= 0 and Time.get_ticks_msec() - _after_born > (120 if _reduced else 180):
		_after_born = -1000
		if not _guiding:
			set_process(false)
	queue_redraw()


func _draw_guide() -> void:
	var origin := swing_area.get_center() + Vector2(0, 150)
	var tip := origin + Vector2(34, -maxf(220.0, SWING_RANGE / maxf(0.5, sensitivity)))
	var arrow := PackedVector2Array([tip + Vector2(-32, 30), tip, tip + Vector2(26, 39)])
	for outline in [true, false]:
		var color := INK if outline else Color("#ffcf36")
		var width := 20.0 if outline else 10.0
		draw_line(origin, tip, color, width, true)
		draw_polyline(arrow, color, width, true)
	var thumb := origin.lerp(tip, smoothstep(0.1, 0.82, _phase))
	draw_circle(thumb, 42, INK, true, -1, true)
	draw_circle(thumb, 34, Color.WHITE, false, 5, true)
	draw_circle(thumb, 20, GOLD, true, -1, true)


func _ready() -> void:
	set_process(false)
	process_mode = Node.PROCESS_MODE_PAUSABLE
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func layout(rect: Rect2, left_handed := false) -> void:
	var end := rect.end
	# Keep the controls clear of the screen edge and large enough for a
	# thumb: the bottom strip is the most comfortable reach zone.
	var bottom := end.y - 54.0
	drive_area = Rect2(rect.position.x, bottom - 300.0, 340.0, 300.0)
	swing_area = Rect2(rect.position + rect.size * Vector2(0.50, 0.23),
		rect.size * Vector2(0.50, 0.77))
	hoist_area = Rect2(end.x - 158.0, bottom - 312.0, 148.0, 312.0)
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
				_after_origin = _origins[index]
				_after_tip = point
				_after_born = now
				_after_power = _power(delta)
				set_process(true)
				swung.emit(_after_power, clampf(delta.x / 420.0, -0.20, 0.20))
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
			var stick := (point - _origins[index]) / DRIVE_RANGE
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
	_after_born = -1000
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
	draw_circle(stick_origin, RADIUS, Color.WHITE if strong else Color("#ffd43b88"), false, 5.0 if strong else 2.0, true)
	draw_circle(stick_origin, RADIUS * 0.72, Color("#c4b69460"), false, 1.0, true)
	for step in range(4):
		var tick := Vector2.RIGHT.rotated(PI * 0.5 * step)
		draw_line(stick_origin + tick * 94.0, stick_origin + tick * 106.0, GOLD, 2.5, true)
	draw_circle(stick_tip, 72.0 if strong else 62.0, GOLD, true, -1.0, true)
	var font := get_theme_default_font()
	var label_color := Color("#f2efe6", 0.92)
	var drive_pos := stick_origin + Vector2(-55, RADIUS + 44)
	drive_pos.x = clampf(drive_pos.x, drive_area.position.x, maxf(drive_area.position.x, drive_area.end.x - 110.0))
	drive_pos.y = minf(drive_pos.y, drive_area.end.y - 8.0)
	draw_string_outline(font, drive_pos, "DRIVE", HORIZONTAL_ALIGNMENT_CENTER, 110.0, 32, 7, Color("#182129", 0.85))
	draw_string(font, drive_pos, "DRIVE", HORIZONTAL_ALIGNMENT_CENTER, 110.0, 32, label_color)
	if not bulldozer:
		var swing_pos := swing_area.position + Vector2(14, 44)
		draw_string_outline(font, swing_pos, "SWING", HORIZONTAL_ALIGNMENT_LEFT, -1.0, 32, 7, Color("#182129", 0.8))
		draw_string(font, swing_pos, "SWING", HORIZONTAL_ALIGNMENT_LEFT, -1.0, 32, Color("#f2efe6", 0.8))
	for index in _owners:
		if _owners[index] == Action.SWING:
			var origin := _origins[index]
			var tip := _points[index]
			var charge := _power(tip - origin)
			var direction := (tip - origin).normalized()
			draw_line(origin, tip, GOLD.lerp(Color("#e97625"), charge), 5.0, true)
			draw_circle(origin, 30.0, INK, true, -1.0, true)
			draw_arc(origin, 29.0, -PI * 0.5, -PI * 0.5 + TAU * charge, 32, GOLD, 4.0, true)
			if not direction.is_zero_approx():
				draw_polyline(PackedVector2Array([tip - direction.rotated(0.55) * 26.0, tip,
					tip - direction.rotated(-0.55) * 26.0]), GOLD, 4.0, true)
	if _after_born >= 0:
		var age := Time.get_ticks_msec() - _after_born
		var life := 120 if _reduced else 180
		var fade := 0.45 if _reduced else clampf(1.0 - float(age) / float(life), 0.0, 1.0)
		var after_color := GOLD.lerp(Color("#e97625"), _after_power)
		after_color.a = fade
		var after_direction := (_after_tip - _after_origin).normalized()
		draw_line(_after_origin, _after_tip, after_color, 5.0, true)
		draw_arc(_after_origin, 29.0, -PI * 0.5, -PI * 0.5 + TAU * _after_power, 32, after_color, 4.0, true)
		if not after_direction.is_zero_approx():
			draw_polyline(PackedVector2Array([_after_tip - after_direction.rotated(0.55) * 26.0, _after_tip,
				_after_tip - after_direction.rotated(-0.55) * 26.0]), after_color, 4.0, true)
	var lift_center := hoist_area.get_center() - Vector2(0, 20)
	draw_style_box(_rail, Rect2(lift_center - Vector2(32, 98), Vector2(64, 196)))
	draw_line(lift_center - Vector2(0, 70), lift_center + Vector2(0, 70), GOLD.darkened(0.45), 3.5, true)
	draw_circle(lift_center + Vector2(0, lerpf(70.0, -70.0, _height)), 46.0 if strong else 38.0, GOLD, true, -1.0, true)
	var height_pos := lift_center + Vector2(-55, 164)
	draw_string_outline(font, height_pos, "HEIGHT", HORIZONTAL_ALIGNMENT_CENTER, 110.0, 32, 7, Color("#182129", 0.85))
	draw_string(font, height_pos, "HEIGHT", HORIZONTAL_ALIGNMENT_CENTER, 110.0, 32, label_color)
	var hook := lift_center + Vector2(0, 124)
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
