extends SceneTree

const Save := preload("res://scripts/gameplay/contract_save.gd")
const Pref := preload("res://scripts/ui/reward_preferences.gd")
var failures := 0
var checks := 0


func _initialize() -> void:
	Save.override_path = Save.fixture_path("excavator")
	Pref.override_path = Save.override_path + ".cfg"
	_run.call_deferred()


func _open(id: String) -> Node:
	paused = false
	change_scene_to_file("res://scenes/contracts/" + id + ".tscn")
	await scene_changed
	await _ticks(30)
	return current_scene


func _run() -> void:
	var preferences := Pref.new()
	preferences.excavator = true
	preferences.save_settings()
	var scene = await _open("first_swing")
	_check(not scene.crane.arm, "Unearned selection keeps the crane")
	var save := Save.new()
	save.open()
	var grant := save.settle(save.begin("first_swing"), "first_swing", 2, {"progress":25, "swings":2})
	_check("Excavator" in grant.receipt.equipment, "Unlock is included in settlement")
	scene = await _open("first_swing")
	_check(scene.crane.arm != null and scene.crane._ball.collision_layer == 0, "Only bucket is active")
	scene.crane.swipe_swing(1.0, 0.065)
	scene.crane.swipe_swing(1.0, 0.0)
	_check(scene._attempt.swings == 1, "Second swipe during extension is ignored")
	await _ticks(42)
	_check(scene.wall.direct_hits.size() == 1, "Single bucket contact")
	await create_timer(6.0).timeout
	_check(scene._attempt.stars == 3 and scene._result_saved, "First Swing three-star receipt")
	scene = await _open("loading_bay")
	scene.crane.swipe_swing(1.0, 0.065)
	await _ticks(82)
	_check(scene.wall.direct_hits == [&"RightSupport"] and scene.wall.get_node("Deck").freeze, "One support remains")
	scene.crane.touch_drive = Vector2.LEFT
	await _ticks(72)
	scene.crane.touch_drive = Vector2.ZERO
	await _ticks(16)
	scene.crane.swipe_swing(1.0, 0.0)
	await create_timer(8.0).timeout
	_check(scene.wall.direct_hits == [&"RightSupport", &"LeftSupport"], "Reposition hits the second support")
	_check(scene._attempt.stars == 3 and scene._result_saved, "Loading Bay three-star receipt")
	scene = await _open("stack_yard")
	_check(not scene.crane.arm and scene.crane._ball.continuous_cd, "Unsupported site retains CCD crane")
	Save.remove_files(Save.override_path)
	DirAccess.remove_absolute(Pref.override_path)
	print("TEST %s excavator_smoke checks=%d failures=%d" % ["PASS" if not failures else "FAIL", checks, failures])
	quit(1 if failures else 0)


func _ticks(count: int) -> void:
	for frame in count:
		await physics_frame


func _check(ok: bool, message: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		push_error(message)
