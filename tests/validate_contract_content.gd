extends SceneTree

const Catalog := preload("res://scripts/gameplay/contract_catalog.gd")
const Spec := preload("res://scripts/gameplay/contract_spec.gd")
const Graph := preload("res://scripts/destruction/structure_graph.gd")

var errors := 0
var _checks := 0


func _initialize() -> void:
	var ids: Dictionary = {}
	for spec in Catalog.SPECS:
		_check(not spec.id.is_empty() and not ids.has(spec.id), spec, "stable, unique ID")
		ids[spec.id] = true
		_check(ResourceLoader.exists(spec.scene_path, "PackedScene"), spec, "valid gameplay scene")
		_check(spec.machine == "Crawler crane", spec, "available base machinery")
		_check(not spec.primary.is_empty() and not spec.efficiency.is_empty()
			and not spec.mastery_label.is_empty() and not spec.tutorial.is_empty(), spec, "complete briefing")
		_check(spec.target_percent in range(1, 101) and spec.mastery_par in range(1, spec.par + 1)
			and spec.mark_percent in range(1, 101) and spec.mark_percent >= spec.target_percent
			and (spec.swing_limit == 0 or spec.swing_limit >= spec.par), spec, "ordered, reachable limits")
		var pieces: Dictionary = {}
		var total := 0
		var graph := Graph.new()
		for piece in spec.pieces:
			_check(not pieces.has(piece.id) and not String(piece.id).is_empty(), spec, "unique module")
			pieces[piece.id] = true
			_check(piece.position.is_finite() and piece.size.is_finite() and piece.size.x >= 0.04
				and piece.size.y >= 0.04 and piece.size.z >= 0.04 and piece.resistance >= 1.25
				and piece.weight > 0, spec, "valid collision dimensions, resistance and weight")
			_check(piece.get("surface", "stone") in ["stone", "brick", "timber", "steel", "glass"], spec, "known contact surface")
			if piece.has("facade"):
				_check(_is_visual_skin(piece.facade as PackedScene), spec, "facade uses meshes without collision")
			total += int(piece.weight)
			var edges: Array[StringName] = []
			edges.assign(piece.supports)
			graph.add_piece(StringName(piece.id), edges.is_empty(), edges)
		for piece in spec.pieces:
			for support in piece.supports:
				_check(support != piece.id and pieces.has(support), spec, "support exists")
		for id in spec.required_hits:
			_check(pieces.has(String(id)), spec, "mastery target exists")
		for entry in spec.braced:
			_check(pieces.has(String(entry.get("id", ""))) and pieces.has(String(entry.get("requires", "")))
				and entry.get("id", "") != entry.get("requires", ""),
				spec, "brace holds a scored module until its scored pin is released")
		for item in spec.protected_objects:
			_check(not pieces.has(item.id) and item.size.is_finite() and item.position.is_finite()
				and item.size.x > 0.0 and item.size.y > 0.0 and item.size.z > 0.0,
				spec, "protected props are valid and excluded from score")
		if spec.require_preservation:
			_check(not spec.protected_objects.is_empty() or spec.restricted.has_area(), spec, "authored preservation target")
		_check(graph.unsupported().is_empty(), spec, "all modules start grounded")
		_check(total > 0 and pieces.size() <= 64, spec, "scoring denominator and authored body budget")
		if spec.collection_bay.has_area() or not spec.push_targets.is_empty() or not spec.dozer_hint.is_empty():
			_check(spec.collection_bay.has_area() and spec.clearance_zone.has_area()
				and not spec.collection_bay.intersects(spec.clearance_zone)
				and not spec.dozer_hint.is_empty() and not spec.push_targets.is_empty()
				and not spec.allows_excavator and spec.loose_rubble.is_empty()
				and spec.mastery == Spec.Mastery.PRESERVE, spec, "valid dozer route")
			for id in spec.push_targets:
				_check(pieces.has(String(id)), spec, "blade contact target exists")
		if spec.clearance_zone.has_area():
			_check(spec.category == Spec.Category.CLEARANCE and spec.target_percent == 100,
				spec, "physical clearance requires every target to detach")
		_check(spec.loose_rubble.size() <= 12, spec, "loose rubble stays within the body budget")
		for item in spec.loose_rubble:
			var rubble_size: Vector3 = item.size
			var rubble_rect := Rect2(Vector2(item.position.x, item.position.z) - Vector2(rubble_size.x, rubble_size.z) * 0.5,
				Vector2(rubble_size.x, rubble_size.z))
			_check(item.position.is_finite() and item.size.x >= 0.1 and item.size.y >= 0.1
				and item.size.z >= 0.1, spec, "loose rubble placement is valid")
			_check(not spec.clearance_zone.has_area() or not rubble_rect.intersects(spec.clearance_zone),
				spec, "loose rubble starts outside the clearance zone")
		if spec.category == Spec.Category.SALVAGE:
			_check(pieces.has(String(spec.salvage_piece)) and spec.recovery_zone.has_area(), spec, "authored salvage and recovery zone")
		if spec.category == Spec.Category.TIMED:
			_check(spec.time_limit > 0.0, spec, "active time limit")
		if spec.mastery == Spec.Mastery.CHAIN:
			_check(spec.chain_goal > 0 and spec.chain_goal < pieces.size(), spec, "possible chain length")
		if spec.mastery == Spec.Mastery.DIRECT_PATTERN:
			_check(not spec.required_hits.is_empty(), spec, "explicit precision targets")
		print("Validated ", spec.title, " · ", pieces.size(), " scored modules")
	var order: Dictionary = {}
	for index in Catalog.ORDER:
		if index < 0 or index >= Catalog.SPECS.size() or order.has(index):
			errors += 1
			push_error("Contract order is not a permutation")
		order[index] = true
	if errors == 0 and order.size() == Catalog.SPECS.size():
		print("TEST PASS validate_contract_content checks=%d failures=0 contracts=%d" % [_checks, Catalog.SPECS.size()])
	else:
		print("TEST FAIL validate_contract_content checks=%d failures=%d contracts=%d" % [_checks, errors, Catalog.SPECS.size()])
	quit(0 if errors == 0 and order.size() == Catalog.SPECS.size() else 1)


func _is_visual_skin(scene: PackedScene) -> bool:
	if not scene:
		return false
	var visual := scene.instantiate()
	var valid := visual is Node3D and not visual is CollisionObject3D and not visual is CollisionShape3D \
		and visual.find_children("*", "CollisionObject3D", true, false).is_empty() \
		and visual.find_children("*", "CollisionShape3D", true, false).is_empty()
	visual.free()
	return valid


func _check(valid: bool, spec: Spec, assertion: String) -> void:
	_checks += 1
	if not valid:
		errors += 1
		push_error("%s: %s" % [spec.id, assertion])
