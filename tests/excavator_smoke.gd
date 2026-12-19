extends SceneTree

const Save := preload("res://scripts/gameplay/contract_save.gd")
const Pref := preload("res://scripts/ui/reward_preferences.gd")
const Catalog := preload("res://scripts/gameplay/contract_catalog.gd")
var failures := 0
var checks := 0
var _len := 3.48


func _initialize() -> void:
	Save.override_path = Save.fixture_path("excavator")
	Pref.override_path = Save.override_path + ".cfg"
	_run.call_deferred()


func _open(id: String) -> Node:
	paused = false
	_len = 3.48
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
	scene = await _open("workshop_strip")
	_check(not scene.crane.arm and scene.crane._ball.continuous_cd, "Unsupported site retains CCD crane")
	# Single-stroke excavator routes: one aimed bucket stroke on the root piece.
	var singles := [
		["cedar_house", "TimberSill", false],
		["timber_shed", "TimberBrace", false],
		["keep_the_gate", "OrangePier", false],
		["old_garden_wall", "KeystonePier", false],
		["service_lane", "BarrierKey", false],
		["salvage_bay", "TimberCradle", true],
		["loading_dock", "LoadingCradle", true],
		["factory_gatehouse", "HingePedestal", false],
		["sorting_yard", "TippingStand", true],
		["stack_yard", "Plinth", false],
		["deadline_depot", "TransferPlinth", false],
	]
	for route in singles:
		var spec = _spec(route[0])
		scene = await _open(route[0])
		_check(scene.crane.arm != null, "%s equips the excavator" % route[0])
		await _stroke(scene, spec, route[1])
		_check(scene.wall.direct_hits == [StringName(route[1])], "%s bucket hits only %s" % [route[0], route[1]])
		await _await_saved(scene, 16)
		_check(scene._attempt.stars == 3 and scene._result_saved, "%s three-star receipt" % route[0])
		if route[2]:
			_check(not scene.wall.salvage_damaged, "%s salvage piece intact" % route[0])
	# Two-root routes: east root, drive left, west root at lowered height.
	var pairs := [
		["brick_duplex", "EastBay", "WestBay"],
		["corner_row", "CornerPier", "ReturnPier"],
		["courtyard_house", "PorchWing", "MainWing"],
		["warehouse_row", "EastColumn", "WestColumn"],
		["concrete_office", "EastPier", "WestPier"],
	]
	for route in pairs:
		var spec = _spec(route[0])
		scene = await _open(route[0])
		_check(scene.crane.arm != null, "%s equips the excavator" % route[0])
		await _stroke(scene, spec, route[1])
		_check(scene.wall.direct_hits == [StringName(route[1])], "%s first root %s" % [route[0], route[1]])
		await _set_len(scene, 3.65)
		await _drive(scene, Vector2.LEFT, 72)
		await _stroke(scene, spec, route[2])
		await _await_saved(scene, 12)
		_check(scene.wall.direct_hits == [StringName(route[1]), StringName(route[2])],
			"%s both roots hit" % route[0])
		_check(scene._attempt.stars == 3 and scene._result_saved, "%s three-star receipt" % route[0])
	# Three Swings: west foot, center foot, east foot inside the swing limit.
	var tspec = _spec("three_swings")
	scene = await _open("three_swings")
	_check(scene.crane.arm != null, "three_swings equips the excavator")
	await _set_len(scene, 3.65)
	await _drive(scene, Vector2.LEFT, 72)
	await _stroke(scene, tspec, "WestFoot")
	await _stroke(scene, tspec, "CenterFoot")
	await _drive(scene, Vector2.RIGHT, 100)
	await _set_len(scene, 3.48)
	await _stroke(scene, tspec, "EastFoot")
	await _await_saved(scene, 12)
	_check(scene.wall.direct_hits == [&"WestFoot", &"CenterFoot", &"EastFoot"], "Three Swings all feet hit")
	_check(scene._attempt.stars == 3 and scene._result_saved, "Three Swings three-star receipt")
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


func _spec(id: String):
	for spec in Catalog.SPECS:
		if spec.id == id:
			return spec
	return null


func _stroke(scene: Node, spec, pid: String) -> void:
	var piece := {}
	for entry in spec.pieces:
		if str(entry.get("id", "")) == pid:
			piece = entry
	var tp: Vector3 = scene.crane._turret.global_position
	var target: Vector3 = piece["position"]
	var desired := atan2(target.x - tp.x, maxf((tp.z - 0.53) - target.z, 0.4))
	scene.crane.swipe_swing(1.0, clampf(desired - scene.crane._yaw, -0.55, 0.55))
	var waited := 0
	while scene.crane.arm and scene.crane.arm.busy() and waited < 400:
		await _ticks(1)
		waited += 1
	await _ticks(8)


func _set_len(scene: Node, target: float) -> void:
	scene.crane.swipe_height(target - _len)
	_len = target
	await _ticks(80)


func _drive(scene: Node, dir: Vector2, ticks: int) -> void:
	var waited := 0
	while scene.crane.arm and scene.crane.arm.busy() and waited < 400:
		await _ticks(1)
		waited += 1
	scene.crane.touch_drive = dir
	await _ticks(ticks)
	scene.crane.touch_drive = Vector2.ZERO
	await _ticks(16)


func _await_saved(scene: Node, seconds: int) -> void:
	var waited := 0
	while not scene._result_saved and waited < seconds * 60:
		await _ticks(30)
		waited += 30
