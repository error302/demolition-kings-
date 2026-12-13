extends SceneTree

const Catalog := preload("res://scripts/gameplay/contract_catalog.gd")
const Attempt := preload("res://scripts/gameplay/contract_attempt.gd")
const Save := preload("res://scripts/gameplay/contract_save.gd")
var failed := 0
var three_star := 0
var landings: Dictionary[StringName, int] = {}
var _save_path := ""


func _initialize() -> void:
	_save_path = Save.fixture_path("campaign")
	Save.override_path = _save_path
	_run.call_deferred()


func _run() -> void:
	for index in Catalog.ORDER:
		var spec := Catalog.SPECS[index]
		paused = false
		change_scene_to_file(spec.scene_path)
		await scene_changed
		var site = current_scene
		site.wall.material_impact.connect(_record_landing)
		await _wait_ticks(36 if spec.id == "narrow_service_lane" else 32)
		site.crane.hoist_rate = 1.2
		if spec.id in ["small_storefront", "glass_annex", "workshop_strip"]:
			site.crane.swipe_height(-0.25)
			await _wait_ticks(52)
		var sway := 27.0 / 420.0 if spec.id in ["narrow_service_lane", "clear_access"] else 0.065
		site.crane.swipe_swing(0.76 if spec.id == "timber_shed" else 1.0, sway)
		await _wait_ticks(75 if spec.id in ["narrow_service_lane", "clear_access"] else 78)
		if spec.id in ["loading_bay", "brick_duplex", "corner_row", "courtyard_house", "warehouse_row",
			"concrete_office", "three_swings", "narrow_service_lane", "split_level_store", "machinery_annex",
			"twin_towers", "clear_access", "final_shift", "kings_contract"]:
			if index == 1 and site.wall.detached_count != 1:
				failed += 1
			if spec.id in ["concrete_office", "three_swings", "narrow_service_lane", "split_level_store", "machinery_annex",
					"twin_towers", "clear_access", "final_shift", "kings_contract"]:
				site.crane.touch_drive = Vector2.LEFT
				await _wait_ticks(72)
				site.crane.touch_drive = Vector2.ZERO
				if spec.id in ["split_level_store", "machinery_annex", "final_shift"]:
					site.crane.swipe_height(-0.25)
					await _wait_ticks(54)
				else:
					await _wait_ticks(16)
			else:
				site.crane.swipe_drive(Vector2(-0.98, 0))
				await _wait_ticks(87)
			site.crane.swipe_swing(1.0, sway)
		if spec.id == "three_swings":
			await _wait_ticks(75)
			site.crane.touch_drive = Vector2.RIGHT
			await _wait_ticks(108)
			site.crane.touch_drive = Vector2.ZERO
			await _wait_ticks(16)
			site.crane.swipe_swing(1.0, 0.065)
		await create_timer(12.0 if spec.id == "kings_contract" else
			10.0 if spec.id in ["narrow_service_lane", "sorting_yard", "twin_towers", "clear_access", "final_shift"] else 6.0).timeout
		var attempt = site._attempt
		print(spec.title, ": ", site.wall.detached_count, "/", site.wall.piece_count(),
			" | ", attempt.progress, "% | ", attempt.swings, " swings | ", attempt.stars, " stars | hits ",
			site.wall.direct_hits, " | chain ", site.wall.peak_cascade, " | protected ", not site.wall.protected_damage)
		if not spec.salvage_piece.is_empty():
			var salvage := site.wall.get_node_or_null(NodePath(spec.salvage_piece)) as RigidBody3D
			if salvage:
				print("Crate final position ", salvage.position, " | recovered ", site.wall.recovered)
		if attempt.stars == 3:
			three_star += 1
		if attempt.state != Attempt.State.RESULTS or attempt.stars != 3 or not site._result_saved:
			push_error("Three-star baseline solution failed: " + spec.title)
			failed += 1
		var profile: Dictionary = site._career.career()
		if not bool(profile.records.get(spec.id, {}).get("mark", false)):
			push_error("Baseline route misses the King's Mark: " + spec.title)
			failed += 1
	paused = false
	unload_current_scene()
	await create_timer(0.75).timeout
	print("Physical debris contacts by material: ", landings)
	if not [&"stone", &"brick", &"timber", &"steel", &"glass"].all(func(surface: StringName) -> bool: return landings.has(surface)):
		push_error("The campaign must report consequential contacts for each authored surface")
		failed += 1
	Save.remove_files(_save_path)
	if failed == 0:
		print("TEST PASS contract_campaign_smoke checks=%d failures=0 contracts=%d three_star=%d" % [Catalog.ORDER.size(), Catalog.ORDER.size(), three_star])
	else:
		print("TEST FAIL contract_campaign_smoke checks=%d failures=%d contracts=%d three_star=%d" % [Catalog.ORDER.size(), failed, Catalog.ORDER.size(), three_star])
	quit(0 if failed == 0 else 1)


func _record_landing(_point: Vector3, _energy: float, direct: bool, surface: StringName, _direction: Vector3) -> void:
	if not direct:
		landings[surface] = landings.get(surface, 0) + 1


func _wait_ticks(count: int) -> void:
	for i in range(count):
		await physics_frame
