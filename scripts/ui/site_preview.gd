extends SubViewportContainer

const Crane := preload("res://scripts/machines/crane.gd")
const Spec := preload("res://scripts/gameplay/contract_spec.gd")
const Graybox := preload("res://scripts/gameplay/graybox.gd")

var _world := Node3D.new()
var _view := SubViewport.new()
var _camera := Camera3D.new()
var _yaw := 0.45
var _elevation := 0.41
var _finger := -1
var _mouse_drag := false


func _ready() -> void:
	custom_minimum_size = Vector2.ZERO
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
	environment.environment.background_mode = Environment.BG_COLOR
	environment.environment.background_color = Color("#273b44")
	environment.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	environment.environment.ambient_light_color = Color("#dce4e5")
	environment.environment.ambient_light_energy = 0.65
	_view.add_child(environment)
	var light := DirectionalLight3D.new()
	light.rotation_degrees = Vector3(-43, -34, 0)
	light.light_energy = 1.4
	_view.add_child(light)
	_view.add_child(_camera)
	_view.size_changed.connect(_refresh_after_resize)
	_camera.fov = 39


func present(spec: Spec) -> void:
	Graybox.box(_world, Vector3(0, -0.15, 0.0), Vector3(12.0, 0.25, 14.0), spec.ground)
	if spec.scenery:
		_world.add_child(spec.scenery.instantiate())
	Graybox.mark_restricted(_world, spec.restricted, Crane.BASE.z)
	Graybox.mark_clearance(_world, spec.clearance_zone)
	if spec.recovery_zone.has_area():
		var zone := spec.recovery_zone
		Graybox.box(_world, Vector3(zone.get_center().x, 0.015, zone.get_center().y),
			Vector3(zone.size.x, 0.025, zone.size.y), Color("#438e7e"))
	for item in spec.pieces + spec.protected_objects:
		var box := BoxMesh.new()
		box.size = item.size
		var visual := Graybox.solid(_world, box, item.position, Color(item.tint))
		visual.rotation.z = item.get("roll", 0.0)
		Graybox.add_details(visual, item)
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
	_view.set_deferred("render_target_update_mode", SubViewport.UPDATE_ONCE)


func _rotate(delta: Vector2) -> void:
	_yaw += delta.x * 0.009
	_elevation = clampf(_elevation - delta.y * 0.005, 0.10, 0.90)
	_frame()


func _frame() -> void:
	var focus := Vector3(0, 1.3, -1.05)
	var ray := Vector3(sin(_yaw), 0, cos(_yaw)) * cos(_elevation) + Vector3.UP * sin(_elevation)
	_camera.position = focus + ray * 8.3
	_camera.look_at(focus)
	_view.render_target_update_mode = SubViewport.UPDATE_ONCE
