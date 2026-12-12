extends SceneTree

# Real-time campaign checks for the two finale contracts: the golden route, a
# missed-mastery route, settlement idempotency and a timed failure.

const Catalog := preload("res://scripts/gameplay/contract_catalog.gd")
const Attempt := preload("res://scripts/gameplay/contract_attempt.gd")
const Save := preload("res://scripts/gameplay/contract_save.gd")
const Rules := preload("res://scripts/gameplay/contract_rules.gd")
const Graybox := preload("res://scripts/gameplay/graybox.gd")

var _failures := 0
var _checks := 0
var _save_path := ""


func _initialize() -> void:
	_save_path = Save.fixture_path("finale")
	Save.override_path = _save_path
	_run.call_deferred()


func _run() -> void:
	await _golden_route(28, "final_shift")
	await _braced_support()
	await _kings_contract()
	await _kings_contract_fouled()
	await _missed_mastery()
	await _timeout_failure()
	_settlement_rules()
	if _failures == 0:
		print("TEST PASS final_contracts_smoke checks=%d failures=0" % _checks)
	else:
		print("TEST FAIL final_contracts_smoke checks=%d failures=%d" % [_checks, _failures])
	Save.remove_files(_save_path)
	quit(0 if _failures == 0 else 1)


func _open(index: int) -> Node:
	paused = false
	change_scene_to_file(Catalog.SPECS[index].scene_path)
	await scene_changed
	var site = current_scene
	await _wait(36)
	site.crane.hoist_rate = 1.2
	return site


func _golden_route(index: int, id: String) -> void:
	var site = await _open(index)
	site.crane.swipe_swing(1.0, 0.065)
	await _wait(78)
	_check(site.wall.direct_hits.size() == 1, id + " releases its first support with one swing")
	if id == "final_shift":
		_check(site.wall.braced_until.is_empty() and site.wall.brace_blocks == 0,
			"dropping the forge foot frees the braced charging hanger")
	await _drive_left(site)
	site.crane.swipe_height(-0.25)
	await _wait(54)
	site.crane.swipe_swing(1.0, 0.065)
	await create_timer(10.0).timeout
	_report(id, site)
	_check(site._attempt.state == Attempt.State.RESULTS and site._attempt.stars == 3
		and site._result_saved, id + " earns three stars from the authored route")
	_check(site.wall.peak_cascade >= Catalog.SPECS[index].chain_goal if id == "final_shift" else true,
		id + " reaches its authored chain goal")
	_check(not site.wall.protected_damage, id + " keeps every protected prop intact")
	if id == "final_shift":
		_check(site.wall.detached_count == site.wall.piece_count(), id + " releases every module")
	paused = false
	unload_current_scene()
	await create_timer(0.75).timeout


func _braced_support() -> void:
	# The hanger is pinned by the concrete foot. Hitting it first must not work.
	var site = await _open(28)
	await _drive_left(site)
	site.crane.swipe_height(-0.25)
	await _wait(54)
	site.crane.swipe_swing(1.0, 0.065)
	await _wait(150)
	var hanger: Node = site.wall._pieces[&"ChargingHanger"]
	_check(site.wall.brace_blocks > 0, "final_shift braces the hanger until the forge foot is down")
	_check(site.wall.braced_until.has(&"ChargingHanger"), "the brace stays locked after a direct hit")
	_check(hanger.collision_layer == Graybox.TARGET and site.wall.detached_count == 0,
		"a braced hit releases nothing")
	_check(site._attempt.swings == 1, "a braced hit still spends the swing")
	_check(not site.wall.direct_hits.has(&"ChargingHanger"), "the braced hanger is not scored")
	paused = false
	unload_current_scene()
	await create_timer(0.75).timeout


func _kings_contract() -> void:
	var site = await _open(29)
	site.crane.swipe_swing(1.0, 0.065)
	await _wait(78)
	_check(site.wall.direct_hits.size() == 1, "kings_contract releases its right abutment")
	await _drive_left(site)
	await _wait(16)
	site.crane.swipe_swing(1.0, 0.065)
	await create_timer(12.0).timeout
	_report("kings_contract", site)
	_check(site._attempt.state == Attempt.State.RESULTS and site._attempt.stars == 3
		and site._result_saved, "kings_contract earns three stars from the authored route")
	_check(site.wall.clearance_ready, "kings_contract reopens the marked approach")
	var lane: Rect2 = Catalog.SPECS[29].clearance_zone
	var margin := 99.0
	for body in site.wall.get_children():
		if body is RigidBody3D and body.collision_layer == Graybox.DEBRIS and not body.name.begins_with("LooseRubble"):
			var mesh := body.get_child(1) as MeshInstance3D
			var bounds: AABB = mesh.global_transform * mesh.get_aabb()
			margin = minf(margin, _gap(Rect2(Vector2(bounds.position.x, bounds.position.z),
				Vector2(bounds.size.x, bounds.size.z)), lane))
	_check(margin >= 0.5, "kings_contract keeps settled debris %.2f m outside the approach" % margin)
	_check(site.wall.detached_count == site.wall.piece_count(), "kings_contract releases every module")
	_check(not site.wall.protected_damage, "kings_contract keeps the foundation stone intact")
	_check(site._attempt.elapsed <= Catalog.SPECS[29].mastery_seconds,
		"kings_contract meets the active-time mastery")
	_check("Campaign complete" in site._result._details.text,
		"the last contract reports the completed campaign")
	_check(site._result._primary.text == "First contract",
		"the final result returns the player to the first job")
	paused = false
	unload_current_scene()
	await create_timer(0.75).timeout


func _kings_contract_fouled() -> void:
	# A careless swing from the far-left drive can knock the loose pile into
	# the marked approach. The job must then stay open until the lane clears.
	var site = await _open(29)
	_check(not site.wall._loose_in_zone(), "kings_contract starts with the loose pile outside the approach")
	_check(site.wall.debris.available() + site.wall.loose_chunks.size() == site.wall.debris.CAP,
		"the loose pile shares the active debris budget")
	await _drive_to(site, -2.35)
	site.crane.swipe_height(0.8)
	await _wait(48)
	Input.action_press("swing")
	await _wait(45)
	Input.action_release("swing")
	await _wait(180)
	_check(site.wall._loose_in_zone(), "a careless low swing knocks the loose pile into the approach")
	paused = false
	unload_current_scene()
	await process_frame
	# Isolate the clearance gate from aiming after the deliberate misplay.
	# Use the golden demolition route with a settled chunk in the approach.
	site = await _open(29)
	var obstruction: RigidBody3D = site.wall.loose_chunks.back()
	var center: Vector2 = Catalog.SPECS[29].clearance_zone.get_center()
	obstruction.freeze = true
	obstruction.position = Vector3(center.x - site.wall.position.x, 0.21, center.y - site.wall.position.z)
	site.crane.swipe_swing(1.0, 0.065)
	await _wait(78)
	await _drive_left(site)
	await _wait(16)
	site.crane.swipe_swing(1.0, 0.065)
	await create_timer(8.0).timeout
	_report("kings_contract fouled lane", site)
	_check(site.wall.detached_count == site.wall.piece_count() and site.wall._loose_in_zone()
		and site._attempt.state == Attempt.State.ACTIVE and not site.wall.clearance_ready,
		"kings_contract stays open after full demolition while rubble blocks the approach")
	_check(site._attempt.stars == 0, "kings_contract pays no stars while the approach is blocked")
	paused = false
	unload_current_scene()
	await create_timer(1.5).timeout


func _missed_mastery() -> void:
	var site = await _open(28)
	site.crane.swipe_swing(1.0, 0.065)
	await _wait(78)
	site.crane.swipe_swing(1.0, 0.065)
	await _wait(60)
	await _drive_left(site)
	site.crane.swipe_height(-0.25)
	await _wait(54)
	site.crane.swipe_swing(1.0, 0.065)
	await create_timer(10.0).timeout
	_report("final_shift replay with three swings", site)
	_check(site._attempt.state == Attempt.State.RESULTS and site._attempt.stars == 2 and site._attempt.swings == 3,
		"final_shift pays two stars for a three-swing clear")
	paused = false
	unload_current_scene()
	await create_timer(0.75).timeout


func _timeout_failure() -> void:
	var spec := Catalog.SPECS[29]
	var limit := spec.time_limit
	spec.time_limit = 1.6
	var site = await _open(29)
	var coins: int = site._career.coins()
	await create_timer(2.4).timeout
	_check(site._attempt.state == Attempt.State.RESULTS and site._attempt.outcome == Attempt.Outcome.LIMIT
		and site._attempt.stars == 0, "kings_contract ends at its active-time limit")
	_check(site._career.coins() == coins, "an expired contract pays nothing")
	spec.time_limit = limit
	paused = false
	unload_current_scene()
	await create_timer(0.75).timeout


func _settlement_rules() -> void:
	var path := Save.fixture_path("finale-settlement")
	var save := Save.new(path)
	_check(save.open(), "finale settlement fixture opens a fresh career")
	var first := save.begin("final_shift")
	var paid := save.settle(first, "final_shift", 3, {"progress": 100, "swings": 2, "cascade": 16})
	_check(paid.get("status") == Save.Status.APPLIED and paid.receipt.earned == 220,
		"a first finale mastery pays 220 coins")
	var again := save.settle(first, "final_shift", 3, {"progress": 100, "swings": 2, "cascade": 16})
	_check(again.get("status") == Save.Status.DUPLICATE and save.coins() == 220,
		"retrying the same settlement cannot pay twice")
	var replay := save.begin("final_shift")
	var replay_paid := save.settle(replay, "final_shift", 2, {"progress": 100, "swings": 3})
	_check(replay != first and replay_paid.get("status") == Save.Status.APPLIED
		and replay_paid.receipt.earned == roundi(Rules.reward(2, 3)),
		"a distinct replay pays the reduced replay reward")
	_check(Rules.reward(3, 3) == 64 and Rules.reward(3, 0) == 220,
		"mastery rewards follow the authored first-clear and replay values")
	for index in Catalog.ORDER:
		if not ResourceLoader.exists(Catalog.SPECS[index].scene_path, "PackedScene"):
			_check(false, "every catalog scene exists")
	_check(Catalog.next(28) == 29 and Catalog.next(29) == Catalog.ORDER[0],
		"the campaign advances from Final Shift to King's Contract and wraps to the first job")
	Save.remove_files(path)


func _gap(a: Rect2, b: Rect2) -> float:
	var dx := maxf(maxf(b.position.x - a.end.x, a.position.x - b.end.x), 0.0)
	var dz := maxf(maxf(b.position.y - a.end.y, a.position.y - b.end.y), 0.0)
	return sqrt(dx * dx + dz * dz)


func _drive_left(site: Node) -> void:
	site.crane.touch_drive = Vector2.LEFT
	await _wait(72)
	site.crane.touch_drive = Vector2.ZERO


func _drive_to(site: Node, target_x: float) -> void:
	var ticks := 0
	while ticks < 600:
		ticks += 1
		var offset_x: float = site.crane.travel_offset().x
		var error := target_x - offset_x
		if absf(error) < 0.08:
			break
		site.crane.touch_drive = Vector2.LEFT if error < 0.0 else Vector2.RIGHT
		await physics_frame
	site.crane.touch_drive = Vector2.ZERO


func _report(label: String, site: Node) -> void:
	print(label, ": ", site.wall.detached_count, "/", site.wall.piece_count(), " | ",
		site._attempt.progress, "% | ", site._attempt.swings, " swings | ", site._attempt.stars,
		" stars | hits ", site.wall.direct_hits, " | chain ", site.wall.peak_cascade,
		" | elapsed ", snappedf(site._attempt.elapsed, 0.01), " | protected ", not site.wall.protected_damage,
		" | recovered ", site.wall.recovered, " | cleared ", site.wall.clearance_ready)
	if Catalog.SPECS[site.site].clearance_zone.has_area() and not site.wall.clearance_ready:
		for body in site.wall.get_children():
			if body is RigidBody3D:
				var mesh := body.get_child(1) as MeshInstance3D
				var bounds := mesh.global_transform * mesh.get_aabb()
				print("   ", body.name, " | ", body.position, " | frozen ", body.freeze,
					" | v ", snappedf(body.linear_velocity.length(), 0.01), " w ", snappedf(body.angular_velocity.length(), 0.01),
					" | x ", snappedf(bounds.position.x, 0.01), "..", snappedf(bounds.end.x, 0.01),
					" z ", snappedf(bounds.position.z, 0.01), "..", snappedf(bounds.end.z, 0.01),
					" | in lane ", site.wall._blocks_clearance(body))


func _wait(count: int) -> void:
	for index in range(count):
		await physics_frame


func _check(ok: bool, description: String) -> void:
	_checks += 1
	if ok:
		print("PASS ", description)
	else:
		push_error(description)
		_failures += 1
