extends SceneTree

const Wall := preload("res://scripts/destruction/target_wall.gd")
const DebrisBudget := preload("res://scripts/destruction/debris_budget.gd")
const Graybox := preload("res://scripts/gameplay/graybox.gd")
const BRIDGE := preload("res://scenes/contracts/loading_bay.tscn")
const TOWER := preload("res://scenes/contracts/stack_yard.tscn")
const Save := preload("res://scripts/gameplay/contract_save.gd")
var _failures := 0
var _checks := 0
var _save_path := ""


func _initialize() -> void:
	_save_path = Save.fixture_path("m2-sites")
	Save.override_path = _save_path
	_run.call_deferred()


func _run() -> void:
	change_scene_to_packed(BRIDGE)
	await scene_changed
	var bridge := current_scene.get_node("TargetWall") as Wall
	var right := bridge.get_node(^"RightSupport") as RigidBody3D
	bridge.receive_contact(right, Vector3.FORWARD * 0.6, Vector3.BACK, right.global_position)
	var skin := right.get_child(1) as MeshInstance3D
	var bounds := skin.get_aabb()
	var shape := (right.get_child(0) as CollisionShape3D).shape
	_check(skin.mesh is BoxMesh, "Resting contact leaves the surface intact")
	bridge.receive_contact(right, Vector3.FORWARD * 1.4, Vector3.BACK, right.to_global(bounds.end))
	_check(skin.mesh is ArrayMesh and right.freeze and bridge.detached_weight == 0,
		"Subthreshold impact dents the face without scoring or releasing it")
	_check(skin.get_aabb().is_equal_approx(bounds) and (right.get_child(0) as CollisionShape3D).shape == shape,
		"An edge strike preserves clearance bounds and the collider")
	_hit(bridge, ^"RightSupport")
	_hit(bridge, ^"RightSupport")
	await _ticks(32)
	_check(bridge.detached_count == 1 and bridge.get_node(^"Deck").freeze,
		"Alternate support holds the deck after one qualified strike and its duplicate")
	_hit(bridge, ^"LeftSupport")
	await _ticks(35)
	_check(bridge.detached_count == 13 and bridge.detached_weight == bridge.total_weight,
		"Second support releases the bridge with complete unique weighted progress")
	change_scene_to_packed(TOWER)
	await scene_changed
	var tower := current_scene.get_node("TargetWall") as Wall
	var ids: Dictionary[StringName, bool] = {}
	tower.piece_detached.connect(func(id: StringName, _direct: bool) -> void:
		_check(not ids.has(id), "Unique release for %s" % id, false)
		ids[id] = true)
	_hit(tower, ^"Plinth")
	await _ticks(410)
	_check(tower.debris.peak == DebrisBudget.CAP and tower.cap_wait_ticks > 0,
		"Tower saturated the body cap and queued excess pieces")
	_check(tower.peak_releases == Wall.RELEASES_PER_TICK, "Tower reached the per-tick release budget")
	_check(tower.pending_count() == 0 and tower.detached_count == 37 and ids.size() == 37,
		"All tower releases drained and scored once")
	for panel: Node3D in tower.get_children():
		_check(panel.position.is_finite() and panel.get("collision_layer") != Graybox.TARGET,
			"No non-finite rubble or leftover target collider", false)
	_check(tower.debris.retired > 0 and tower.debris.active_count() < DebrisBudget.CAP,
		"Settled debris retires from the dynamic budget")
	reload_current_scene()
	await scene_changed
	var fresh := current_scene.get_node("TargetWall") as Wall
	_check(fresh.piece_count() == 37 and fresh.detached_count == 0 and fresh.debris.peak == 0
		and fresh.pending_count() == 0, "Tower restart clears pieces, queues, and counters")
	_check((fresh.get_node("Plinth").get_child(1) as MeshInstance3D).mesh is BoxMesh,
		"Restart clears fracture geometry")
	change_scene_to_file("res://scenes/contracts/service_lane.tscn")
	await scene_changed
	await _ticks(5)
	var lane := current_scene.get_node("TargetWall") as Wall
	var marker := lane.find_child("ProtectedMarker", true, false) as Node3D
	_check(marker != null, "Protected props carry the non-color marker")
	_check(marker != null and marker.get_parent().has_meta(&"protected"),
		"Marker sits on a protected prop")
	Save.remove_files(_save_path)
	if _failures == 0:
		print("TEST PASS m2_sites_smoke checks=%d failures=0" % _checks)
	else:
		print("TEST FAIL m2_sites_smoke checks=%d failures=%d" % [_checks, _failures])
	quit(0 if _failures == 0 else 1)


func _hit(wall: Wall, path: NodePath) -> void:
	var panel := wall.get_node(path) as RigidBody3D
	wall.receive_contact(panel, Vector3.FORWARD * 4.1, Vector3.BACK, panel.global_position)


func _ticks(count: int) -> void:
	for step in range(count):
		await physics_frame


func _check(ok: bool, message: String, print_pass := true) -> void:
	_checks += 1
	if not ok:
		_failures += 1
		push_error(message)
	elif print_pass:
		print("PASS  ", message)
