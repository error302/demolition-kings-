extends SceneTree

const SITE := preload("res://scenes/contracts/first_swing.tscn")
const Crane := preload("res://scripts/machines/crane.gd")
const Graybox := preload("res://scripts/gameplay/graybox.gd")
const TargetWall := preload("res://scripts/destruction/target_wall.gd")
const Save := preload("res://scripts/gameplay/contract_save.gd")

var _failures := 0
var _checks := 0
var _save_path := ""


func _initialize() -> void:
	_save_path = Save.fixture_path("first-swing")
	Save.override_path = _save_path
	_run.call_deferred()


func _run() -> void:
	change_scene_to_packed(SITE)
	await scene_changed
	var wall := current_scene.get_node("TargetWall") as TargetWall
	var crane := current_scene.get_node("Crane")
	var direct_pieces: Array[StringName] = []
	var unsupported_pieces: Array[StringName] = []
	wall.piece_detached.connect(func(id: StringName, direct: bool) -> void:
		if direct:
			direct_pieces.append(id)
		else:
			unsupported_pieces.append(id))
	await _ticks(40)
	_check(wall.detached_count == 0, "Idle ball leaves target intact")
	Input.action_press("swing")
	await _ticks(45)
	_check(wall.detached_count == 0, "Charging alone leaves target intact")
	Input.action_release("swing")
	crane.clear_input()
	await _ticks(65)
	_check(wall.detached_count == 0, "Input cancellation returns the ball without a strike")
	Input.action_press("swing")
	await _ticks(45)
	Input.action_release("swing")

	var remaining := 120
	while wall.detached_count == 0 and remaining > 0:
		await _ticks(1)
		remaining -= 1
	_check(wall.detached_count == 1 and wall.last_intensity > 0.0, "Released swing physically detaches a panel")
	var debris: RigidBody3D
	for child in wall.get_children():
		var body := child as RigidBody3D
		if not body.freeze:
			debris = body
			break
	_check(is_instance_valid(debris), "A dynamic debris body exists")
	if is_instance_valid(debris):
		var impact_position := debris.position
		_check(debris.collision_layer == Graybox.DEBRIS, "Detached panel leaves the intact collision layer")
		await _ticks(15)
		_check(debris.position.is_finite() and debris.position.distance_to(impact_position) > 0.1, "Debris moves after impact")
	_check(direct_pieces.size() == 1 and unsupported_pieces.size() == 1, "One strike causes one dependent panel to fall")
	if direct_pieces.size() == 1 and unsupported_pieces.size() == 1:
		_check(direct_pieces[0] != unsupported_pieces[0] and wall.detached_count == 2, "Each released panel counts once")
		var cap := wall.get_node(NodePath(unsupported_pieces[0])) as RigidBody3D
		await _ticks(20)
		_check(not cap.freeze and cap.position.y < 2.28, "Unsupported panel falls under physics")
	await create_timer(2.7).timeout

	var reset := InputEventAction.new()
	reset.action = "restart_site"
	reset.pressed = true
	Input.parse_input_event(reset)
	await create_timer(0.25).timeout
	var restored := current_scene.get_node("TargetWall") as TargetWall
	_check(not is_instance_valid(wall) and restored.detached_count == 0 and restored.get_child_count() == TargetWall.PIECE_COUNT, "Reset replaces the site and restores every panel")
	var restored_crane := current_scene.get_node("Crane") as Crane
	restored_crane.set_touch_pull(1.0)
	await _ticks(24)
	restored_crane.set_touch_pull(0.0)
	await _ticks(110)
	_check(restored.detached_count == 0, "Dragging back to neutral while held does not strike")
	restored_crane.set_touch_pull(1.0)
	restored_crane.release_touch_pull()
	await _ticks(150)
	_check(restored.detached_count == 2, "A quick pull and release builds a physical swing and collapse")
	unload_current_scene()
	await create_timer(1.0).timeout
	Save.remove_files(_save_path)
	if _failures == 0:
		print("TEST PASS first_swing_smoke checks=%d failures=0" % _checks)
	else:
		print("TEST FAIL first_swing_smoke checks=%d failures=%d" % [_checks, _failures])
	quit(0 if _failures == 0 else 1)


func _ticks(count: int) -> void:
	for index in range(count):
		await physics_frame


func _check(condition: bool, description: String) -> void:
	_checks += 1
	if condition:
		print("PASS  ", description)
	else:
		_failures += 1
		push_error(description)
