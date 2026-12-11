extends SceneTree

const TouchControls := preload("res://scripts/ui/touch_controls.gd")
const CameraGestures := preload("res://scripts/gameplay/camera_gestures.gd")
const Crane := preload("res://scripts/machines/crane.gd")
const TargetWall := preload("res://scripts/destruction/target_wall.gd")
const SITE := preload("res://scenes/contracts/first_swing.tscn")

var _failures := 0
var _swings: Array[Vector2] = []
var _height: Array[float] = []
var _drives: Array[Vector2] = []
var _camera_ends := 0
var _resets := 0


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var gestures := TouchControls.new()
	var camera := CameraGestures.new()
	root.add_child(gestures)
	gestures.drive_area = Rect2(50, 800, 300, 140)
	gestures.swung.connect(func(power: float, bias: float) -> void: _swings.append(Vector2(power, bias)))
	gestures.lifted.connect(func(amount: float) -> void: _height.append(amount))
	gestures.driven.connect(func(amount: Vector2) -> void: _drives.append(amount))
	gestures.camera_moved.connect(camera.move)
	gestures.camera_finished.connect(func() -> void: _camera_ends += 1)
	gestures.reset_requested.connect(func(_point: Vector2) -> void: _resets += 1)
	_swipe(gestures, Vector2(900, 550), Vector2(1240, 550), 700)
	_swipe(gestures, Vector2(900, 550), Vector2(1240, 550), 225)
	_swipe(gestures, Vector2(900, 550), Vector2(570, 315), 250)
	_check(_swings.size() == 3 and _swings[0].x < _swings[1].x
		and _swings[1].y > 0.0 and _swings[2].y < -_swings[1].y,
		"Swipe speed changes power and diagonal direction increases signed bias")
	_swipe(gestures, Vector2(900, 550), Vector2(900, 345), 260)
	_swipe(gestures, Vector2(900, 550), Vector2(900, 750), 260)
	_check(_height.size() == 2 and _height[0] < 0.0 and _height[1] > 0.0,
		"Vertical swipes raise and lower without adding swings")
	_swipe(gestures, Vector2(210, 850), Vector2(390, 830), 350)
	_check(_drives.size() == 1 and _swings.size() == 3 and _height.size() == 2,
		"Drive region dispatches only a track command")

	gestures.touch(0, Vector2(210, 850), true, false, false, 2000)
	gestures.drag(0, Vector2(315, 850))
	gestures.touch(1, Vector2(560, 760), true, false, false, 2030)
	gestures.drag(0, Vector2(350, 890))
	gestures.drag(1, Vector2(715, 820))
	gestures.touch(1, Vector2(715, 820), false, false, false, 2160)
	gestures.drag(0, Vector2(860, 850))
	gestures.touch(0, Vector2(860, 850), false, false, false, 2290)
	_check(_camera_ends == 1 and absf(camera.yaw) > 0.05 and camera.zoom < 1.0
		and _drives.size() == 1 and _swings.size() == 3 and _height.size() == 2,
		"Two-finger takeover from Drive isolates pinch and orbit through the last finger")

	gestures.touch(0, Vector2(900, 550), true, false, false, 2600)
	gestures.drag(0, Vector2(1220, 550))
	gestures.touch(0, Vector2(1220, 550), false, true, false, 2800)
	_check(_swings.size() == 3, "Canceled single-finger swipe has no effect")
	for now in [3100, 3290]:
		gestures.touch(0, Vector2(900, 440), true, false, false, now)
		gestures.touch(0, Vector2(900, 440), false, false, false, now + 35)
	_check(_resets == 1 and _swings.size() == 3, "Double-tap requests one camera reset, without crane input")
	camera.reset()
	_check(camera.zoom == 1.0 and camera.yaw == 0.0 and camera.tilt == 0.0, "Reset restores the default camera targets")
	gestures.queue_free()

	for direction in [-1.0, 1.0]:
		change_scene_to_packed(SITE)
		await scene_changed
		var crane := current_scene.get_node("Crane") as Crane
		var wall := current_scene.get_node("TargetWall") as TargetWall
		crane.swipe_swing(1.0, direction * 0.065)
		for tick in range(100):
			await physics_frame
			if wall.detached_count > 0:
				break
		_check(wall.detached_count > 0, "Horizontal swipe %s produces a physical target hit" % direction)
		await create_timer(0.65).timeout
	unload_current_scene()
	await create_timer(0.75).timeout
	quit(0 if _failures == 0 else 1)


func _swipe(gestures: TouchControls, start: Vector2, end: Vector2, duration: int) -> void:
	gestures.touch(0, start, true, false, false, 1000)
	gestures.drag(0, end)
	gestures.touch(0, end, false, false, false, 1000 + duration)


func _check(ok: bool, message: String) -> void:
	if ok:
		print("PASS  ", message)
	else:
		_failures += 1
		push_error(message)
