extends SceneTree

const TouchControls := preload("res://scripts/ui/touch_controls.gd")
const CameraGestures := preload("res://scripts/gameplay/camera_gestures.gd")
const Crane := preload("res://scripts/machines/crane.gd")
const SITE := preload("res://scenes/contracts/first_swing.tscn")
const Save := preload("res://scripts/gameplay/contract_save.gd")

var _failures := 0
var _checks := 0
var _save_path := ""
var _swings: Array[Vector2] = []
var _height: Array[float] = []
var _drive := Vector2.ZERO
var _resets := 0


func _initialize() -> void:
	_save_path = Save.fixture_path("landscape")
	Save.override_path = _save_path
	_run.call_deferred()


func _run() -> void:
	var gesture := TouchControls.new()
	root.add_child(gesture)
	gesture.layout(Rect2(36, 108, 1008, 2205))
	var camera := CameraGestures.new()
	gesture.swung.connect(func(power: float, bias: float) -> void: _swings.append(Vector2(power, bias)))
	gesture.lifted.connect(func(amount: float) -> void: _height.append(amount))
	gesture.driven.connect(func(amount: Vector2) -> void: _drive = amount)
	gesture.camera_moved.connect(camera.move)
	gesture.reset_requested.connect(func(_point: Vector2) -> void: _resets += 1)

	var left := gesture.drive_area.get_center()
	var pull := gesture.swing_area.get_center()
	var hoist := gesture.hoist_area.get_center()
	gesture.touch(0, left, true, false, false, 100)
	# Full throw: the joystick radius is 96 px, so pull past it.
	gesture.drag(0, left + Vector2(-105, 0))
	_check(_drive == Vector2.LEFT, "Floating joystick drives before release")
	gesture.touch(1, Vector2(455, 985), true, false, false, 150)
	gesture.drag(1, Vector2(510, 985))
	_check(camera.yaw < 0.0 and _drive == Vector2.LEFT, "Camera drag keeps its own finger and drive stays held")
	gesture.touch(1, Vector2(510, 985), false, false, false, 600)
	gesture.touch(0, pull, false, false, false, 610)
	_check(_drive.is_zero_approx() and _swings.is_empty(), "Drive release stops and cannot trigger a swing")

	_gesture(gesture, pull, pull + Vector2(0, 65), 800)
	_gesture(gesture, pull, pull + Vector2(25, 180), 1000)
	_check(_swings.size() == 2 and _swings[0].x < _swings[1].x and _swings[1].y > 0.0,
		"Swing power uses pull distance and lateral drag changes the aim")
	_gesture(gesture, hoist, hoist + Vector2(0, -110), 1200)
	_check(_height.size() == 1 and is_equal_approx(_height[0], -0.25) and _swings.size() == 2,
		"The separate hoist responds while dragged without adding swings")
	gesture.touch(0, pull, true, false, false, 1300)
	gesture.drag(0, pull + Vector2(0, 170))
	gesture.touch(0, pull + Vector2(0, 170), false, true, false, 1350)
	_check(_swings.size() == 2, "Canceled swing never fires")
	gesture.touch(0, pull, true, false, false, 1410)
	gesture.drag(0, pull + Vector2(0, 85))
	gesture.touch(1, pull + Vector2(128, 0), true, false, false, 1420)
	gesture.drag(1, pull + Vector2(214, 0))
	gesture.touch(1, pull + Vector2(214, 0), false, false, false, 1480)
	gesture.touch(0, pull + Vector2(0, 85), false, false, false, 1490)
	_check(_swings.size() == 2, "Pinch starting over the swing area cancels the pending swing")

	var inspect := Vector2(505, 801)
	camera.reset()
	gesture.touch(0, inspect, true, false, false, 1700)
	gesture.touch(1, inspect + Vector2(110, 0), true, false, false, 1710)
	gesture.drag(1, inspect + Vector2(200, 0))
	gesture.touch(1, inspect + Vector2(200, 0), false, false, false, 1760)
	gesture.touch(0, inspect, false, false, false, 1780)
	_check(camera.zoom < 1.0 and _swings.size() == 2, "Two camera fingers pinch without crane input")
	for now in [1800, 1950]:
		gesture.touch(0, inspect, true, false, false, now)
		gesture.touch(0, inspect, false, false, false, now + 35)
	_check(_resets == 1, "Double-tap still resets the camera")
	camera.reset()
	for safe in [Rect2(36, 108, 1008, 2205), Rect2(120, 27, 1940, 1026)]:
		gesture.layout(safe, true)
		_check(gesture.drive_area.get_center().x > safe.get_center().x
			and gesture.hoist_area.get_center().x < safe.get_center().x
			and gesture.swing_area.end.x == safe.get_center().x,
			"Left-handed controls mirror all input zones within the safe area")
		var mirrored_swing := gesture.swing_area.get_center()
		var previous_swings := _swings.size()
		_gesture(gesture, mirrored_swing, mirrored_swing + Vector2(30, 110), 2000)
		_gesture(gesture, gesture.hoist_area.get_center(), gesture.hoist_area.get_center() + Vector2(0, -110), 2200)
		_check(_swings.size() == previous_swings + 1 and _swings.back().y > 0.0
			and is_equal_approx(_height.back(), -0.25),
			"Left-handed swing and hoist preserve their input direction")
		gesture.touch(0, mirrored_swing, true, false, false, 2400)
		gesture.touch(1, mirrored_swing + Vector2(100, 0), true, false, false, 2450)
		var previous_zoom := camera.zoom
		gesture.drag(1, mirrored_swing + Vector2(170, 0))
		gesture.touch(1, mirrored_swing + Vector2(170, 0), false, false, false, 2550)
		gesture.touch(0, mirrored_swing, false, false, false, 2600)
		_check(_swings.size() == previous_swings + 1 and camera.zoom < previous_zoom,
			"A mirrored pinch still zooms without releasing a swing")
		camera.reset()
	gesture.queue_free()

	change_scene_to_packed(SITE)
	await scene_changed
	var crane := current_scene.get_node("Crane") as Crane
	var input := TouchControls.new()
	root.add_child(input)
	input.layout(Rect2(36, 108, 1008, 2205))
	input.driven.connect(func(drive: Vector2) -> void: crane.touch_drive = drive)
	input.swung.connect(crane.swipe_swing)
	var origin := input.drive_area.get_center()
	input.touch(0, origin, true, false, false, 100)
	input.drag(0, origin + Vector2(-95, 0))
	for frame in range(72):
		await physics_frame
	input.touch(0, origin - Vector2(95, 0), false, false, false, 1300)
	var travel := crane.travel_offset()
	for frame in range(10):
		await physics_frame
	_check(travel.x < -1.0 and absf(travel.z) < 0.35 and crane.travel_offset().distance_to(travel) < 0.04,
		"The live crane moves left while held and stops on release")
	input.queue_free()
	unload_current_scene()
	await create_timer(0.35).timeout
	Save.remove_files(_save_path)
	if _failures == 0:
		print("TEST PASS landscape_gesture_smoke checks=%d failures=0" % _checks)
	else:
		print("TEST FAIL landscape_gesture_smoke checks=%d failures=%d" % [_checks, _failures])
	quit(0 if _failures == 0 else 1)


func _gesture(controls: TouchControls, start: Vector2, end: Vector2, now: int) -> void:
	controls.touch(0, start, true, false, false, now)
	controls.drag(0, end)
	controls.touch(0, end, false, false, false, now + 100)


func _check(valid: bool, message: String) -> void:
	_checks += 1
	if valid:
		print("PASS  ", message)
	else:
		_failures += 1
		push_error(message)
