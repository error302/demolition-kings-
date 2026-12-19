extends SubViewportContainer

const Crane := preload("res://scripts/machines/crane.gd")
const Spec := preload("res://scripts/gameplay/contract_spec.gd")
const Graybox := preload("res://scripts/gameplay/graybox.gd")
const Materials := preload("res://scripts/gameplay/site_materials.gd")
const BAY := preload("res://assets/models/environment/reclamation.glb")
const STREET := preload("res://assets/models/environment/worksite_street.glb")
const SKY := preload("res://assets/environment/daylight_sky.tres")

var _world := Node3D.new()
var _view := SubViewport.new()
var _camera := Camera3D.new()
var _yaw := 0.45
var _elevation := 0.41
var _finger := -1
var _mouse_drag := false
var _garage := false
var _turntable: Node3D
var _machine: Node3D
var _gold := false
var _site_target := Vector3(0, 1.3, -1.05)
var _site_distance := 8.3


func _ready() -> void:
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	size_flags_vertical = Control.SIZE_EXPAND_FILL
	stretch = true
	stretch_shrink = 2
	_view.own_world_3d = true
	_view.gui_disable_input = true
	_view.render_target_update_mode = SubViewport.UPDATE_ONCE
	add_child(_view)
	_view.add_child(_world)
	var environment := WorldEnvironment.new()
	environment.environment = Environment.new()
	environment.environment.background_mode = Environment.BG_SKY
	environment.environment.sky = SKY
	environment.environment.background_color = Color("#344c56")
	environment.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	environment.environment.ambient_light_color = Color(0.81, 0.89, 1)
	environment.environment.ambient_light_energy = 0.55
	environment.name = "Day"
	_view.add_child(environment)
	var light := DirectionalLight3D.new()
	light.rotation_degrees = Vector3(-54, -30, 0)
	light.light_color = Color(1, 0.9, 0.74)
	light.light_energy = 0.72
	light.shadow_enabled = true
	light.directional_shadow_max_distance = 24.0
	light.shadow_bias = 0.04
	light.name = "Sun"
	_view.add_child(light)
	_view.add_child(_camera)
	_view.size_changed.connect(_refresh_after_resize)
	_camera.fov = 39


func present(spec: Spec, bulldozer := false) -> void:
	if spec.id == "first_swing":
		if OS.has_feature("pc"):
			stretch_shrink = 1
			_view.msaa_3d = Viewport.MSAA_2X
		Materials.orchard_light(_view.get_node("Sun"), _view.get_node("Day").environment, true)
	_world.add_child(STREET.instantiate())
	Materials.valley(_world)
	Materials.dress(_world)
	_world.add_child(BAY.instantiate())
	var ground := Graybox.box(_world, Vector3(0, -0.125, 0), Vector3(12, 0.25, 14), spec.ground)
	ground.material_override = Materials.ground(spec.ground)
	if spec.scenery:
		var scenery := spec.scenery.instantiate() as Node3D
		if bulldozer:
			scenery.position.z -= 1.9
		_world.add_child(scenery)
	Graybox.mark_restricted(_world, spec.restricted, Crane.BASE.z)
	Graybox.mark_clearance(_world, spec.clearance_zone)
	if bulldozer:
		Graybox.mark_bay(_world, spec.collection_bay)
	for item in spec.loose_rubble:
		Graybox.box(_world, item.position, item.size, Color(item.tint))
	if spec.recovery_zone.has_area():
		Graybox.mark_recovery(_world, spec.recovery_zone)
	var protected_ids := {}
	for item in spec.protected_objects:
		protected_ids[str(item.get("id", ""))] = true
	var top := 0.0
	for item in spec.pieces + spec.protected_objects:
		var box := BoxMesh.new()
		box.size = item.size
		var visual := Graybox.solid(_world, box, item.position, Color(item.tint))
		if bulldozer:
			visual.position.x += Crane.Bulldozer.START.x
		visual.rotation.z = item.get("roll", 0.0)
		Graybox.add_details(visual, item)
		if protected_ids.has(str(item.get("id", ""))):
			Graybox.mark_protected(visual, item.size)
		top = maxf(top, item.position.y + item.size.y * 0.5)
	var tall_offset := maxf(0.0, top - 3.25)
	_site_target.y = 1.3 + tall_offset * 0.73
	_site_distance = 8.3 + tall_offset * 1.55
	_frame()


## Indoor workshop dressing for machine previews: a raised platform, paneled
## walls, cabinets, crates and a gantry. Meshes only, no colliders.
func _workshop() -> void:
	stretch_shrink = 1
	if OS.has_feature("pc"):
		_view.msaa_3d = Viewport.MSAA_2X
	Materials.track_shade(_world, 0.024)
	var hall := preload("res://assets/models/environment/motor_hall.glb").instantiate() as Node3D
	hall.position.z = Crane.BASE.z
	hall.rotation.y = _yaw
	_world.add_child(hall)
	var outside := preload("res://assets/models/environment/sunworks.glb").instantiate() as Node3D
	outside.rotation.y = _yaw
	outside.position = hall.position + Vector3(0, 0, -8).rotated(Vector3.UP, _yaw)
	_world.add_child(outside)
	var key := DirectionalLight3D.new()
	key.rotation_degrees = Vector3(-35, -110, 0)
	key.light_energy = 0.37
	key.light_color = Color("#ffecd2")
	_view.add_child(key)


func present_machine(gold: bool, excavator := false, bulldozer := false) -> void:
	_garage = true
	_yaw = -2.14
	_elevation = 0.18
	_site_target = Vector3(0, 1.63, 2.63) if excavator else Vector3(0, 2.32, 2.64)
	_site_distance = 7.65 if excavator else 8.94
	_refresh_garage.call_deferred()
	_workshop()
	_turntable = Node3D.new()
	_turntable.position.z = Crane.BASE.z
	_world.add_child(_turntable)
	var rig := Node3D.new()
	rig.position.z = -Crane.BASE.z
	_turntable.add_child(rig)
	var chassis := Crane.CHASSIS.instantiate()
	rig.add_child(chassis)
	var tracks := Crane.CrawlerTracks.new()
	tracks.position.z = Crane.BASE.z
	rig.add_child(tracks)
	if bulldozer:
		var dozer := Crane.Bulldozer.new()
		dozer.preview = true
		_machine = dozer
		_machine.position.z = Crane.BASE.z
		rig.add_child(_machine)
		_site_target = Vector3(0, 1.16, 2.75)
		_yaw = -2.30
		_site_distance = 7.25
		set_finish(gold)
		return
	if excavator:
		_machine = Crane.ExcavatorArm.new()
		rig.add_child(_machine)
		_machine.position = Crane.BASE
		set_finish(gold)
		return
	_machine = Crane.TURRET.instantiate()
	rig.add_child(_machine)
	_machine.position = Crane.BASE
	var ball := Crane.BALL_VISUAL.instantiate()
	rig.add_child(ball)
	ball.position = Crane.BASE + Crane.BOOM_TIP + Vector3.DOWN * 3.48
	var cable := CylinderMesh.new()
	cable.top_radius = 0.025
	cable.bottom_radius = 0.025
	cable.height = 2.95
	cable.radial_segments = 8
	Graybox.solid(rig, cable, ball.position + Vector3.UP * 1.75, Color("#52595c"))
	set_finish(gold)


func _refresh_garage() -> void:
	# A newly rebuilt garage can first draw at the placeholder viewport size.
	if not is_inside_tree():
		return
	await get_tree().process_frame
	if is_inside_tree():
		_refresh_after_resize()
		_frame()


func set_finish(gold: bool, coastal := false, hazard := false) -> void:
	_gold = gold
	for mesh: MeshInstance3D in _machine.find_children("*", "MeshInstance3D", true, false):
		for index in range(mesh.mesh.get_surface_count()):
			var original := mesh.mesh.surface_get_material(index) as StandardMaterial3D
			if original and original.resource_name == "Painted construction yellow":
				var finish: StandardMaterial3D
				if _gold:
					finish = original.duplicate() as StandardMaterial3D
					finish.albedo_color = Color("#eab83f")
					finish.metallic = 0.60
					finish.roughness = 0.26
				mesh.set_surface_override_material(index, finish)
	if hazard:
		Materials.hazard(_machine)
	elif coastal:
		Materials.coastal(_machine)
	_frame()


func compose(portrait: bool) -> void:
	_camera.v_offset = -1.35 if portrait else -0.45
	_camera.h_offset = 0.0 if portrait else 1.2
	_camera.keep_aspect = Camera3D.KEEP_WIDTH if portrait else Camera3D.KEEP_HEIGHT
	_view.set_deferred("render_target_update_mode", SubViewport.UPDATE_ONCE)


func _gui_input(event: InputEvent) -> void:
	if event is InputEventScreenTouch:
		if event.pressed and _finger == -1:
			_finger = event.index
		elif not event.pressed and event.index == _finger:
			_finger = -1
		accept_event()
	elif event is InputEventScreenDrag and event.index == _finger:
		_rotate(event.relative)
		accept_event()
	elif event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		_mouse_drag = event.pressed
		accept_event()
	elif event is InputEventMouseMotion and _mouse_drag:
		_rotate(event.relative)
		accept_event()


func _refresh_after_resize() -> void:
	_finger = -1
	_mouse_drag = false
	if _garage:
		_camera.keep_aspect = Camera3D.KEEP_WIDTH if size.y > size.x else Camera3D.KEEP_HEIGHT
	_view.set_deferred("render_target_update_mode", SubViewport.UPDATE_ONCE)


func _rotate(delta: Vector2) -> void:
	if _garage:
		# Inspect every side without moving the camera through the workshop walls.
		_turntable.rotate_y(-delta.x * 0.009)
		_elevation = clampf(_elevation - delta.y * 0.005, 0.13, 0.52)
		_frame()
		return
	_yaw += delta.x * 0.009
	_elevation = clampf(_elevation - delta.y * 0.005, 0.10, 0.90)
	_frame()


func _frame() -> void:
	var focus := _site_target
	var ray := Vector3(sin(_yaw), 0, cos(_yaw)) * cos(_elevation) + Vector3.UP * sin(_elevation)
	_camera.position = focus + ray * _site_distance
	_camera.look_at(focus)
	_view.render_target_update_mode = SubViewport.UPDATE_ONCE
