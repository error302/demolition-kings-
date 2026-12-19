extends SceneTree

const Save := preload("res://scripts/gameplay/contract_save.gd")
const Pref := preload("res://scripts/ui/reward_preferences.gd")
var failures := 0
var checks := 0


func _initialize() -> void:
	Save.override_path = Save.fixture_path("bulldozer")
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
	preferences.bulldozer = true
	preferences.save_settings()
	var scene = await _open("clear_the_drive")
	_check(not scene.crane.dozer and not scene.wall.collecting, "Locked preference retains crane")
	var save := Save.new()
	save.open()
	var grants := 0
	for id in ["first_swing", "loading_bay", "stack_yard", "cedar_house", "service_lane"]:
		var grant := save.settle(save.begin(id), id, 3, {"progress":100, "swings":1})
		if "Bulldozer" in grant.receipt.equipment:
			grants += 1
			_check(id == "cedar_house", "Unlock crosses 650 XP")
	_check(grants == 1, "One unlock only")
	scene = await _open("first_swing")
	_check(not scene.crane.dozer, "Other contracts keep their equipment")
	scene = await _open("clear_the_drive")
	scene._swipe_height(-0.5)
	await _ticks(55)
	scene._swipe_drive(Vector2.UP)
	await _ticks(135)
	_check(scene.crane.dozer.height > 0.95 and scene.wall.detached_count == 0, "Raised blade cannot break supports")
	scene._swipe_drive(Vector2.DOWN)
	await _ticks(30)
	_check(scene._attempt.swings == 1, "Reverse is free")
	for id in ["clear_the_drive", "clear_access"]:
		scene = await _open(id)
		_check(scene.crane.dozer != null and scene.crane._ball.collision_layer == 0, "Blade replaces ball")
		scene.crane.swipe_swing(1.0, 0.0)
		_check(scene._attempt.swings == 0 and not scene.wall.clearance_ready, "No swing or idle credit")
		if id == "clear_access":
			scene._swipe_drive(Vector2.LEFT)
			await _ticks(24)
			_check(absf(scene.crane.dozer.rotation.y) < 0.02 and scene._attempt.swings == 0, "Pivot before pushing")
		scene._swipe_drive(Vector2.UP)
		await _ticks(119)
		_check(scene.wall.detached_count == scene.wall.piece_count() and not scene.wall.clearance_ready,
			"Detaching alone cannot score")
		await _ticks(100)
		scene._swipe_drive(Vector2.ZERO)
		await create_timer(6.0).timeout
		_check(scene.wall.clearance_ready and scene.wall.collected == scene.wall.piece_count(), "Entire pile parked")
		_check(scene.wall.debris.active_count() == 0 and scene.wall.debris.escaped == 0, "All pieces retired safely")
		_check(scene._attempt.stars == 3 and scene._attempt.swings == 1 and scene._result_saved, id + " one pass")
		save = Save.new()
		save.open()
		var coins := save.coins()
		var xp := int(save.career().xp)
		var receipt := save.settle(scene._attempt.id, id, 3)
		_check(receipt.status == Save.Status.DUPLICATE and coins == save.coins() and xp == int(save.career().xp),
			"Reload cannot pay twice")
	preferences.bulldozer = false
	preferences.save_settings()
	scene = await _open("clear_access")
	_check(not scene.crane.dozer and scene.crane._ball.continuous_cd, "Player can return to crane")
	Save.remove_files(Save.override_path)
	DirAccess.remove_absolute(Pref.override_path)
	print("TEST %s bulldozer_smoke checks=%d failures=%d" % ["PASS" if not failures else "FAIL", checks, failures])
	quit(1 if failures else 0)


func _ticks(count: int) -> void:
	for frame in count:
		await physics_frame


func _check(ok: bool, message: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		push_error(message)
