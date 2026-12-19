extends Node3D

signal progress_changed(detached: int)
signal piece_detached(id: StringName, direct_hit: bool)
signal material_impact(point: Vector3, intensity: float, direct: bool, surface: StringName, direction: Vector3)
signal impact_feedback(point: Vector3, intensity: float, direct: bool)
signal brace_blocked(id: StringName)
signal brace_released(id: StringName)

const Fracture := preload("res://scripts/destruction/fracture_mesh.gd")
const DebrisPiece := preload("res://scripts/destruction/debris_piece.gd")
const Graybox := preload("res://scripts/gameplay/graybox.gd")
const StructureGraph := preload("res://scripts/destruction/structure_graph.gd")
const DebrisBudget := preload("res://scripts/destruction/debris_budget.gd")
const Catalog := preload("res://scripts/gameplay/contract_catalog.gd")
const PIECE_COUNT := 8
const RELEASES_PER_TICK := 4

class Strike:
	var impulse: Vector3
	var offset: Vector3
	var point: Vector3
	var direction: Vector3
	var intensity: float

var layout := 0
var detached_count := 0
var last_intensity := 0.0
var detached_weight := 0
var total_weight := 0
var peak_pending := 0
var peak_releases := 0
var cap_wait_ticks := 0
var peak_graph_usec := 0
var direct_hits: Array[StringName] = []
var peak_cascade := 0
var brace_blocks := 0
var braced_until: Dictionary[StringName, StringName] = {}
var protected_damage := false
var recovered := false
var clearance_ready := false
var collecting := false
var collected := 0
var _parked_time := 0.0
var loose_chunks: Array[RigidBody3D] = []
var _clearance_zone := Rect2()
var salvage_damaged := false
var _salvage_dwell := 0.0
var _cascade_releases := 0
var debris := DebrisBudget.new()

var _graph := StructureGraph.new()
var _pieces: Dictionary[StringName, DebrisPiece] = {}
var _weights: Dictionary[StringName, int] = {}
var _thresholds: Dictionary[StringName, float] = {}
var _materials: Dictionary[Color, StandardMaterial3D] = {}
var _strikes: Dictionary[StringName, Strike] = {}
var _pending: Array[StringName] = []
var _structure_dirty := false
var _cascade_delay := 0.0
var _landing_cooldown := 0.0
var _landings: Dictionary[StringName, Dictionary] = {}
var _fallen_meshes: Dictionary[Vector3, ArrayMesh] = {}
var _scar_cache: Dictionary[String, ArrayMesh] = {}
var _damage: Dictionary[StringName, float] = {}
var _braces: Dictionary[StringName, Node3D] = {}


func _ready() -> void:
	var spec := Catalog.SPECS[layout]
	_clearance_zone = spec.clearance_zone
	for piece in spec.pieces:
		add_panel(StringName(piece.id), piece.position, piece.size, Color(piece.tint),
			piece.supports, piece.weight, piece.resistance, StringName(piece.get("surface", "stone")))
		var body := _pieces[StringName(piece.id)]
		body.rotation.z = piece.roll
		Graybox.add_details(body, piece)
	for entry in spec.braced:
		var held := StringName(entry.get("id", ""))
		var pin := StringName(entry.get("requires", ""))
		if _pieces.has(held) and _pieces.has(pin) and held != pin:
			braced_until[held] = pin
			_add_brace(held, pin)
	for item in spec.loose_rubble:
		_add_loose_rubble(item)
	debris.reserved_slots = loose_chunks.size()
	for item in spec.protected_objects:
		_add_protected(item)
	_tint_structures(spec)


## Give each separate structure its own facade colour so a level with two
## houses reads as two houses instead of one long wall. Anchors whose boxes
## touch or nearly touch (First Swing's four panels) stay one structure.
func _tint_structures(spec: Resource) -> void:
	var anchors: Array[Dictionary] = []
	for piece in spec.pieces:
		if not piece.supports.is_empty():
			continue
		var at: Vector3 = piece.position
		var size: Vector3 = piece.size
		anchors.append({"id": StringName(piece.id), "left": at.x - size.x * 0.5, "right": at.x + size.x * 0.5})
	if anchors.size() < 2:
		return
	anchors.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a.left < b.left)
	# Cluster anchors whose boxes overlap or sit within 0.35 m of each other.
	var cluster_of: Dictionary[StringName, int] = {}
	var cluster := 0
	var reach: float = anchors[0].right
	cluster_of[anchors[0].id] = 0
	for index in range(1, anchors.size()):
		var entry: Dictionary = anchors[index]
		if float(entry.left) - reach > 0.35:
			cluster += 1
			reach = float(entry.right)
		else:
			reach = maxf(reach, float(entry.right))
		cluster_of[entry.id] = cluster
	if cluster == 0:
		return
	# Structure 0 keeps its authored look; the rest get a cool, warm or green
	# wash. Multipliers only, so the painted brickwork stays readable.
	var washes: Array[Color] = [Color.WHITE, Color("#cfe2ff"), Color("#ffe6c2"), Color("#d4f2d8"), Color("#f0d8ff")]
	var supports_of: Dictionary[StringName, Array] = {}
	for piece in spec.pieces:
		supports_of[StringName(piece.id)] = piece.supports
	var root_of: Dictionary[StringName, StringName] = {}
	for piece in spec.pieces:
		var id := StringName(piece.id)
		var cursor := id
		var guard := 0
		while not supports_of.get(cursor, []).is_empty() and guard < 64:
			cursor = StringName(supports_of[cursor][0])
			guard += 1
		root_of[id] = cursor
	for piece in spec.pieces:
		var id := StringName(piece.id)
		var root: StringName = root_of.get(id, id)
		var index: int = cluster_of.get(root, 0)
		if index == 0:
			continue
		var wash: Color = washes[index % washes.size()]
		var body := _pieces.get(id) as Node3D
		if body == null:
			continue
		# The box body carries the piece tint; the facade skin carries its own
		# painted vertex colours. Wash both so the whole structure shifts.
		var box_visual := body.get_child(1) as MeshInstance3D if body.get_child_count() > 1 else null
		if box_visual and box_visual.material_override is StandardMaterial3D:
			var box_material := (box_visual.material_override as StandardMaterial3D).duplicate() as StandardMaterial3D
			box_material.albedo_color = (box_material.albedo_color * wash).clamp()
			box_visual.material_override = box_material
		var skin := body.get_node_or_null(^"FacadeSkin") as Node3D
		if skin == null:
			continue
		for child in skin.find_children("*", "MeshInstance3D", true, false):
			var visual := child as MeshInstance3D
			if visual.mesh == null:
				continue
			for surface in visual.mesh.get_surface_count():
				var material := visual.mesh.surface_get_material(surface)
				if material is StandardMaterial3D:
					var tinted := (material as StandardMaterial3D).duplicate() as StandardMaterial3D
					tinted.albedo_color = wash
					visual.set_surface_override_material(surface, tinted)


func _add_brace(held: StringName, pin: StringName) -> void:
	# A visible steel strut shows which module is pinned by which support.
	var from := _pieces[pin].position
	var to := _pieces[held].position
	var span := to - from
	var strut := MeshInstance3D.new()
	var mesh := CylinderMesh.new()
	mesh.top_radius = 0.055
	mesh.bottom_radius = 0.055
	mesh.height = maxf(span.length(), 0.12)
	mesh.radial_segments = 6
	strut.mesh = mesh
	var steel := StandardMaterial3D.new()
	steel.albedo_color = Color("#d1842c")
	steel.metallic = 0.55
	steel.roughness = 0.32
	strut.material_override = steel
	strut.position = (from + to) * 0.5
	if span.length() > 0.01:
		strut.quaternion = Quaternion(Vector3.UP, span.normalized())
	strut.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(strut)
	_braces[held] = strut


func _release_braces(pin: StringName) -> void:
	for held in braced_until.keys():
		if braced_until[held] != pin:
			continue
		braced_until.erase(held)
		if _braces.has(held):
			_braces[held].queue_free()
			_braces.erase(held)
		brace_released.emit(held)


func _add_loose_rubble(item: Dictionary) -> void:
	# Untouched rubble the player can knock, but nothing is scored for it.
	var chunk := RigidBody3D.new()
	chunk.name = item.id
	chunk.position = item.position
	chunk.mass = float(item.get("mass", 2.5))
	chunk.collision_layer = Graybox.DEBRIS
	chunk.collision_mask = Graybox.SITE | Graybox.DEBRIS | Graybox.TOOL
	chunk.linear_damp = 0.45
	chunk.angular_damp = 0.85
	chunk.max_contacts_reported = 2
	Graybox.collider(chunk, item.size)
	var visual := MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = item.size
	visual.mesh = mesh
	var material := StandardMaterial3D.new()
	material.albedo_color = Color(item.get("tint", "#8a7a5c"))
	visual.material_override = material
	chunk.add_child(visual)
	add_child(chunk)
	loose_chunks.append(chunk)


func _add_protected(item: Dictionary) -> void:
	var prop := StaticBody3D.new()
	prop.name = item.id
	prop.position = item.position
	prop.collision_layer = Graybox.SITE
	prop.collision_mask = 0
	prop.set_meta(&"protected", true)
	Graybox.collider(prop, item.size)
	Graybox.box(prop, Vector3.ZERO, item.size, Color(item.tint))
	Graybox.mark_protected(prop, item.size)
	Graybox.add_details(prop, item)
	add_child(prop)
	var sensor := Area3D.new()
	sensor.collision_layer = 0
	sensor.collision_mask = Graybox.DEBRIS
	Graybox.collider(sensor, item.size + Vector3.ONE * 0.16)
	prop.add_child(sensor)
	sensor.body_entered.connect(func(body: Node3D) -> void:
		if body is RigidBody3D and body.linear_velocity.length() >= 1.0:
			protected_damage = true)



func add_panel(id: StringName, at: Vector3, size: Vector3, tint: Color,
		supports: Array, weight: int, threshold := 2.45, surface := &"stone") -> void:
	var block := DebrisPiece.new()
	block.surface = surface
	block.landed.connect(_queue_landing)
	block.name = id
	block.position = at
	block.mass = 1.5 + weight * 0.9
	block.freeze = true
	block.collision_layer = Graybox.TARGET
	block.collision_mask = 0
	block.linear_damp = 0.45
	block.angular_damp = 0.85
	Graybox.collider(block, size)
	var visual := MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = size
	visual.mesh = mesh
	if not _materials.has(tint):
		var material := StandardMaterial3D.new()
		material.albedo_color = tint
		material.vertex_color_use_as_albedo = true
		_materials[tint] = material
	visual.material_override = _materials[tint]
	block.add_child(visual)
	add_child(block)
	_pieces[id] = block
	_weights[id] = weight
	_thresholds[id] = threshold
	total_weight += weight
	var stable_supports: Array[StringName] = []
	stable_supports.assign(supports)
	_graph.add_piece(id, stable_supports.is_empty(), stable_supports)


func piece_count() -> int:
	return _pieces.size()


func pending_count() -> int:
	return _pending.size() + _strikes.size()


func _physics_process(delta: float) -> void:
	_track_salvage(delta)
	debris.step(delta, _keep_for_collection if collecting else (_blocks_clearance if _clearance_zone.has_area() else Callable()))
	if collecting:
		_check_bay(delta)
	elif _clearance_zone.has_area() and not clearance_ready and detached_weight == total_weight \
			and debris.active_count() == 0 and not _loose_in_zone(true):
		clearance_ready = true
		progress_changed.emit(detached_count)
	_landing_cooldown = maxf(0.0, _landing_cooldown - delta)
	if _landing_cooldown <= 0.0 and not _landings.is_empty():
		# Emit the strongest pending landing; the rest keep their material
		# voice for later windows instead of being overwritten.
		var best_surface: StringName = _landings.keys()[0]
		var best_strength := -1.0
		for surface in _landings:
			if float(_landings[surface].strength) > best_strength:
				best_strength = float(_landings[surface].strength)
				best_surface = surface
		var entry: Dictionary = _landings[best_surface]
		_landings.erase(best_surface)
		material_impact.emit(entry.point, best_strength * 1.8, false, best_surface, Vector3.UP)
		_landing_cooldown = 0.085
	_cascade_delay = maxf(0.0, _cascade_delay - delta)
	var released := 0
	for id in _strikes.keys():
		if released >= RELEASES_PER_TICK or debris.available() <= 0:
			break
		var strike := _strikes[id]
		_strikes.erase(id)
		var block := _pieces[id]
		if block.collision_layer != Graybox.TARGET:
			continue
		_scar(block, strike.point, strike.direction, 1.0)
		last_intensity = strike.intensity
		_detach(block, strike.impulse, strike.offset, true)
		_structure_dirty = true
		_cascade_delay = 0.075
		impact_feedback.emit(strike.point, strike.intensity, true)
		material_impact.emit(strike.point, strike.intensity, true, block.surface, strike.direction)
		released += 1
	if _structure_dirty:
		var before := Time.get_ticks_usec()
		_pending = _graph.unsupported()
		_pending.sort_custom(_lower_first)
		for id in _pending:
			# Keep visible queued modules solid to the ball while allowing rubble below to fall.
			_pieces[id].collision_layer = Graybox.PENDING
			_strikes.erase(id)
		_cascade_releases = 0
		peak_graph_usec = maxi(peak_graph_usec, Time.get_ticks_usec() - before)
		_structure_dirty = false
	peak_pending = maxi(peak_pending, pending_count())
	if debris.available() <= 0 and pending_count() > 0:
		cap_wait_ticks += 1
	if _cascade_delay <= 0.0:
		while released < RELEASES_PER_TICK and debris.available() > 0 and not _pending.is_empty():
			var id: StringName = _pending.pop_front()
			var block := _pieces[id]
			var direction := -1.0 if (roundi(block.position.y * 10) + roundi(block.position.x * 10)) % 2 == 0 else 1.0
			var lateral := clampf(block.position.x * 0.68, -1.35, 1.35)
			var drift := Vector3(lateral, 0.0, direction * 1.82)
			if collecting:
				drift = Vector3.FORWARD * 0.35
			_detach(block, drift * block.mass, Vector3.UP * 0.23, false)
			released += 1
	peak_releases = maxi(peak_releases, released)


func _queue_landing(point: Vector3, strength: float, surface: StringName) -> void:
	var current: Dictionary = _landings.get(surface, {})
	if strength > float(current.get("strength", 0.0)):
		_landings[surface] = {"point": point, "strength": strength}


## The intact module closest to `point`, or null when nothing is left standing.
func nearest_piece(point: Vector3) -> Node3D:
	var best: Node3D = null
	var best_distance := INF
	for id in _pieces.keys():
		var block := _pieces[id]
		if not is_instance_valid(block) or block.collision_layer != Graybox.TARGET:
			continue
		var distance := block.global_position.distance_squared_to(point)
		if distance < best_distance:
			best_distance = distance
			best = block
	return best


## The intact module the crane is lined up with: same lateral position, and
## the lowest one at that column. Driving left or right therefore chooses
## where a TNT charge lands.
func piece_under(point: Vector3) -> Node3D:
	var best: Node3D = null
	var best_score := INF
	for id in _pieces.keys():
		var block := _pieces[id]
		if not is_instance_valid(block) or block.collision_layer != Graybox.TARGET:
			continue
		var lateral := absf(block.global_position.x - point.x)
		# Prefer the lowest module in the column so the blast starts at the base.
		var score := lateral * 4.0 + block.global_position.y * 0.6
		if score < best_score:
			best_score = score
			best = block
	return best


## A TNT blast at `point`. Every intact module inside `radius` takes a radial
## impulse scaled by distance; modules outside it are untouched. Uses the same
## strike path as a ball hit, so physics, scoring and the structure graph all
## behave exactly as they do for a normal blow.
func blast(point: Vector3, radius: float, power: float) -> int:
	var hit := 0
	for id in _pieces.keys():
		var block := _pieces[id]
		if not is_instance_valid(block) or block.collision_layer != Graybox.TARGET:
			continue
		if braced_until.has(id):
			brace_blocks += 1
			brace_blocked.emit(id)
			continue
		var span := block.global_position - point
		var distance := span.length()
		if distance > radius:
			continue
		var falloff := 1.0 - distance / radius
		var direction := span.normalized() if distance > 0.01 else Vector3.UP
		# Bias upward so the blast lifts the stack instead of just shoving it.
		var push := (direction + Vector3.UP * 0.45).normalized()
		var strike := Strike.new()
		strike.impulse = push * block.mass * power * (0.45 + 0.55 * falloff)
		strike.offset = (point - block.global_position).limit_length(0.5)
		strike.point = point
		strike.direction = -direction
		strike.intensity = minf(24.0, 12.0 * (0.5 + 0.5 * falloff))
		_strikes[id] = strike
		hit += 1
	if hit > 0:
		_structure_dirty = true
		_cascade_delay = 0.075
	return hit


func push_barrier(target: Object, forward: Vector3, point: Vector3) -> void:
	var body := target as DebrisPiece
	if not collecting or not body or body.get_parent() != self or body.collision_layer != Graybox.TARGET:
		return
	if body.name not in Catalog.SPECS[layout].push_targets or _strikes.has(body.name):
		return
	# Only designated light barriers can yield to sustained blade pressure.
	var strike := Strike.new()
	strike.impulse = forward * body.mass * 1.45
	strike.offset = (point - body.global_position).limit_length(0.4)
	strike.direction = -forward
	strike.point = point
	strike.intensity = 3.0
	_strikes[body.name] = strike


func _keep_for_collection(_body: RigidBody3D) -> bool:
	# Do not freeze rubble before the player can correct a misplaced piece.
	return true


func _check_bay(delta: float) -> void:
	if clearance_ready or debris.escaped > 0 or detached_count == 0:
		return
	var parked := 0
	var bay := Catalog.SPECS[layout].collection_bay
	for block: DebrisPiece in _pieces.values():
		if not is_instance_valid(block) or block.freeze:
			continue
		if block.linear_velocity.length_squared() > 9.0:
			block.linear_velocity = block.linear_velocity.limit_length(3.0)
		if block.angular_velocity.length_squared() > 16.0:
			block.angular_velocity = block.angular_velocity.limit_length(4.0)
		var p := block.global_position
		if bay.has_point(Vector2(p.x, p.z)) and not _blocks_clearance(block) and p.y < 1.8 \
				and Vector2(block.linear_velocity.x, block.linear_velocity.z).length_squared() < 0.025 \
				and absf(block.linear_velocity.y) < 0.45 and block.angular_velocity.length_squared() < 0.12:
			parked += 1
	_parked_time = _parked_time + delta if parked == piece_count() else 0.0
	clearance_ready = _parked_time >= 0.6
	if clearance_ready:
		debris.retire_collection()
	if parked != collected or clearance_ready:
		collected = parked
		progress_changed.emit(detached_count)


func _blocks_clearance(body: RigidBody3D) -> bool:
	var mesh := body.get_child(1) as MeshInstance3D
	var bounds := mesh.global_transform * mesh.get_aabb()
	return Rect2(Vector2(bounds.position.x, bounds.position.z), Vector2(bounds.size.x, bounds.size.z)).intersects(_clearance_zone)


func _loose_in_zone(require_settled := false) -> bool:
	for chunk in loose_chunks:
		if (require_settled and not chunk.sleeping) or _blocks_clearance(chunk):
			return true
	return false


func _track_salvage(delta: float) -> void:
	var spec := Catalog.SPECS[layout]
	if spec.salvage_piece.is_empty() or recovered or salvage_damaged:
		return
	var piece := _pieces.get(spec.salvage_piece) as RigidBody3D
	if not is_instance_valid(piece) or piece.collision_layer != Graybox.DEBRIS:
		return
	var point := Vector2(piece.position.x, piece.position.z)
	if spec.recovery_zone.has_point(point) and piece.linear_velocity.length() < 0.42 and piece.position.y < 1.0:
		_salvage_dwell += delta
		if _salvage_dwell >= 0.25:
			recovered = true
			progress_changed.emit(detached_count)
	else:
		_salvage_dwell = 0.0


func _lower_first(left: StringName, right: StringName) -> bool:
	var left_y := _pieces[left].position.y
	var right_y := _pieces[right].position.y
	return String(left) < String(right) if is_equal_approx(left_y, right_y) else left_y < right_y


func receive_contact(target: Object, velocity: Vector3, normal: Vector3, point: Vector3) -> void:
	if is_instance_valid(target) and target.has_meta(&"protected") and -velocity.dot(normal) >= 1.25:
		protected_damage = true
	var block := target as DebrisPiece
	if not block or block.get_parent() != self or block.collision_layer != Graybox.TARGET:
		return
	var speed := -velocity.dot(normal)
	if not is_finite(speed) or not point.is_finite() or speed < 1.25 or _strikes.has(block.name):
		return
	if braced_until.has(block.name):
		# A braced module cannot be knocked out before its pin falls.
		brace_blocks += 1
		brace_blocked.emit(block.name)
		impact_feedback.emit(point, 2.2, true)
		material_impact.emit(point, 2.2, true, block.surface, normal)
		return
	if block.name == Catalog.SPECS[layout].salvage_piece:
		salvage_damaged = true
	var energy := 0.5 * speed * speed
	var threshold: float = _thresholds[block.name]
	var accumulated := float(_damage.get(block.name, 0.0)) + energy
	if accumulated < 0.5 * threshold * threshold:
		_damage[block.name] = accumulated
		_scar(block, point, normal, sqrt(accumulated * 2.0) / threshold)
		impact_feedback.emit(point, energy, true)
		material_impact.emit(point, energy, true, block.surface, normal)
		return
	var strike := Strike.new()
	strike.intensity = minf(0.5 * speed * speed, 24.0)
	strike.impulse = (velocity.normalized() + Vector3.UP * 0.11) * minf(speed * block.mass * 0.95, 48.0)
	strike.offset = (point - block.global_position).limit_length(0.65)
	strike.point = point
	strike.direction = normal
	_strikes[block.name] = strike


func _scar(block: DebrisPiece, point: Vector3, direction: Vector3, amount: float) -> void:
	var visual := block.get_child(1) as MeshInstance3D
	var size := visual.get_aabb().size
	var local_normal := block.global_basis.inverse() * direction
	# Strip front trim so it cannot float across a recessed impact.
	var trim := block.get_node_or_null(^"FacadeSkin") as Node3D
	if trim and local_normal.z > 0.0 and local_normal.abs().max_axis_index() == Vector3.AXIS_Z:
		trim.hide()
	var local_point := block.to_local(point)
	var axis := local_normal.abs().max_axis_index()
	var dominant: float = [local_normal.x, local_normal.y, local_normal.z][axis]
	var key := "%s|%s|%.2f,%.2f,%.2f|%d|%d|%.2f" % [size, block.surface,
		snappedf(local_point.x, 0.25), snappedf(local_point.y, 0.25), snappedf(local_point.z, 0.25),
		axis, signi(roundi(dominant)), snappedf(amount, 0.25)]
	if not _scar_cache.has(key):
		if _scar_cache.size() >= 256:
			_scar_cache.clear()
		_scar_cache[key] = Fracture.new().build(size, local_point, local_normal, block.surface, amount)
	visual.mesh = _scar_cache[key]


func _detach(block: RigidBody3D, impulse: Vector3, offset: Vector3, direct_hit: bool) -> void:
	if not direct_hit and block.surface in [&"stone", &"brick"] and not _damage.has(block.name):
		# Share a chipped underside among equal-size modules in a cascade.
		var visual := block.get_child(1) as MeshInstance3D
		var size := visual.get_aabb().size
		if not _fallen_meshes.has(size):
			_fallen_meshes[size] = Fracture.new().build(size, size * Vector3(0.26, -0.5, 0.21),
				Vector3.DOWN, block.surface, 0.85)
		visual.mesh = _fallen_meshes[size]
	block.collision_layer = Graybox.DEBRIS
	block.collision_mask = Graybox.SITE | Graybox.DEBRIS | Graybox.TARGET | Graybox.TOOL
	block.max_contacts_reported = 2
	block.freeze = false
	block.apply_impulse(impulse, offset)
	# Released modules tip into their travel instead of sliding upright like a stack.
	var roll := signf(impulse.z) * block.mass * (0.54 if direct_hit else 0.31)
	if collecting:
		roll *= 0.18
	block.apply_torque_impulse(Vector3(roll, 0.0, roll * 0.22))
	debris.track(block)
	_graph.detach(block.name)
	detached_count += 1
	detached_weight += _weights[block.name]
	if direct_hit:
		direct_hits.append(block.name)
	else:
		_cascade_releases += 1
		peak_cascade = maxi(peak_cascade, _cascade_releases)
	piece_detached.emit(block.name, direct_hit)
	progress_changed.emit(detached_count)
	_release_braces(block.name)
