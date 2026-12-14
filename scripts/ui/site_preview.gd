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
	environment.environment.ambient_light_color = Color(1, 0.94, 0.84)
	environment.environment.ambient_light_energy = 0.55
	_view.add_child(environment)
	var light := DirectionalLight3D.new()
	light.rotation_degrees = Vector3(-54, -30, 0)
	light.light_color = Color(1, 0.9, 0.74)
	light.light_energy = 0.83
	light.shadow_enabled = true
	light.directional_shadow_max_distance = 24.0
	light.shadow_bias = 0.04
	_view.add_child(light)
	_view.add_child(_camera)
	_view.size_changed.connect(_refresh_after_resize)
	_camera.fov = 39


func present(spec: Spec, bulldozer := false) -> void:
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
	var floor := Graybox.box(_world, Vector3(0, -0.095, 2.0), Vector3(24.0, 0.18, 24.0), Color("#46545a"))
	floor.material_override = Materials.ground(Color("#74838a"))
	# Raised display platform with gold edge strips on the camera side.
	Graybox.box(_world, Vector3(0, 0.06, 3.0), Vector3(6.4, 0.24, 6.4), Color("#2f3f49"))
	Graybox.box(_world, Vector3(-3.18, 0.20, 3.0), Vector3(0.08, 0.05, 6.4), Color("#ffd43b"))
	Graybox.box(_world, Vector3(0, 0.20, -0.16), Vector3(6.4, 0.05, 0.08), Color("#ffd43b"))
	# Corner walls behind the machine (camera looks toward +X/+Z).
	Graybox.box(_world, Vector3(6.0, 3.5, 0.0), Vector3(0.35, 7.0, 20.0), Color("#315264"))
	Graybox.box(_world, Vector3(1.2, 3.5, 6.9), Vector3(20.0, 7.0, 0.35), Color("#284757"))
	for z in [-6.0, -3.0, 0.5, 3.0, 5.5]:
		Graybox.box(_world, Vector3(5.80, 3.5, z), Vector3(0.06, 7.0, 0.12), Color("#1d3342"))
	for x in [-6.0, -3.5, -1.0, 1.5, 4.0, 6.5]:
		Graybox.box(_world, Vector3(x, 3.5, 6.70), Vector3(0.12, 7.0, 0.06), Color("#1d3342"))
	Graybox.box(_world, Vector3(5.79, 5.3, 0.0), Vector3(0.06, 0.35, 20.0), Color("#ffd43b"))
	Graybox.box(_world, Vector3(1.2, 5.3, 6.69), Vector3(20.0, 0.35, 0.06), Color("#ffd43b"))
	for x in [-2.4, 0.2, 2.8]:
		Graybox.box(_world, Vector3(x, 4.4, 6.70), Vector3(1.7, 0.8, 0.06), Color("#9fc9d8"))
	# Cabinets along the back wall.
	var cabinet_colors := [Color("#8f3b34"), Color("#205f6b"), Color("#39434c")]
	for i in range(cabinet_colors.size()):
		var x := -2.4 + float(i) * 1.35
		Graybox.box(_world, Vector3(x, 1.05, 6.25), Vector3(1.15, 2.1, 0.75), cabinet_colors[i])
		Graybox.box(_world, Vector3(x, 1.55, 5.84), Vector3(0.7, 0.08, 0.06), Color("#ffd43b"))
	# Crates and containers along the side wall.
	Graybox.box(_world, Vector3(5.35, 0.55, -0.6), Vector3(1.0, 1.1, 1.6), Color("#7a5a35"))
	Graybox.box(_world, Vector3(5.35, 1.65, -0.6), Vector3(1.0, 1.1, 1.6), Color("#33566b"))
	Graybox.box(_world, Vector3(5.35, 0.45, 1.5), Vector3(1.0, 0.9, 1.2), Color("#4c5e67"))
	# Gantry frame behind the platform.
	Graybox.box(_world, Vector3(-4.4, 2.5, 6.3), Vector3(0.35, 5.0, 0.35), Color("#e8a81c"))
	Graybox.box(_world, Vector3(4.4, 2.5, 6.3), Vector3(0.35, 5.0, 0.35), Color("#e8a81c"))
	Graybox.box(_world, Vector3(0, 5.05, 6.3), Vector3(9.2, 0.4, 0.4), Color("#2b3942"))
	Graybox.box(_world, Vector3(0, 4.5, 6.3), Vector3(0.16, 0.7, 0.16), Color("#182129"))
	# Floodlight masts in the far corners.
	for mast in [Vector3(-5.4, 0, -1.6), Vector3(5.3, 0, 6.1)]:
		Graybox.box(_world, mast + Vector3(0, 1.9, 0), Vector3(0.14, 3.8, 0.14), Color("#39434c"))
		Graybox.box(_world, mast + Vector3(0, 3.9, 0), Vector3(0.7, 0.3, 0.25), Color("#ffe9a8"))
	# Barrels.
	for barrel_at in [Vector3(-3.6, 0.45, 4.6), Vector3(-3.0, 0.45, 5.1), Vector3(4.8, 0.45, 3.4)]:
		var barrel := CylinderMesh.new()
		barrel.top_radius = 0.32
		barrel.bottom_radius = 0.32
		barrel.height = 0.9
		barrel.radial_segments = 14
		Graybox.solid(_world, barrel, barrel_at, Color("#8f3b34"))


func present_machine(gold: bool, excavator := false, bulldozer := false) -> void:
	_garage = true
	_yaw = -1.96
	_elevation = 0.24
	_site_target = Vector3(0, 1.9, 3.0) if excavator else Vector3(0, 2.2, 3.0)
	_site_distance = 6.4 if excavator else 7.2
	_refresh_garage.call_deferred()
	_workshop()
	var chassis := Crane.CHASSIS.instantiate()
	_world.add_child(chassis)
	var tracks := Crane.CrawlerTracks.new()
	tracks.position.z = Crane.BASE.z
	_world.add_child(tracks)
	if bulldozer:
		var dozer := Crane.Bulldozer.new()
		dozer.preview = true
		_machine = dozer
		_machine.position.z = Crane.BASE.z
		_world.add_child(_machine)
		_site_target = Vector3(0, 1.4, 3.0)
		_yaw = -2.30
		_site_distance = 6.8
		set_finish(gold)
		return
	if excavator:
		_machine = Crane.ExcavatorArm.new()
		_world.add_child(_machine)
		_machine.position = Crane.BASE
		set_finish(gold)
		return
	_machine = Crane.TURRET.instantiate()
	_world.add_child(_machine)
	_machine.position = Crane.BASE
	var ball := Crane.BALL_VISUAL.instantiate()
	_world.add_child(ball)
	ball.position = Crane.BASE + Crane.BOOM_TIP + Vector3.DOWN * 3.48
	var cable := CylinderMesh.new()
	cable.top_radius = 0.025
	cable.bottom_radius = 0.025
	cable.height = 2.95
	cable.radial_segments = 8
	Graybox.solid(_world, cable, ball.position + Vector3.UP * 1.75, Color("#52595c"))
	set_finish(gold)


func _refresh_garage() -> void:
	# A newly rebuilt garage can first draw at the placeholder viewport size.
	if not is_inside_tree():
		return
	await get_tree().process_frame
	if is_inside_tree():
		_refresh_after_resize()
		_frame()


func set_finish(gold: bool, coastal := false) -> void:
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
	if coastal:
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
	_yaw += delta.x * 0.009
	_elevation = clampf(_elevation - delta.y * 0.005, 0.10, 0.90)
	_frame()


func _frame() -> void:
	var focus := _site_target
	var ray := Vector3(sin(_yaw), 0, cos(_yaw)) * cos(_elevation) + Vector3.UP * sin(_elevation)
	_camera.position = focus + ray * _site_distance
	_camera.look_at(focus)
	_view.render_target_update_mode = SubViewport.UPDATE_ONCE
