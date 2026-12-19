extends Node3D

# A placeable TNT charge. The player aims the crane, drops the charge on the
# structure, and detonates it. The blast pushes intact modules through the
# same strike path as a ball hit, so physics and scoring stay honest.

signal detonated(point: Vector3)
signal placed(point: Vector3)

const Graybox := preload("res://scripts/gameplay/graybox.gd")
const SoundLibrary := preload("res://scripts/gameplay/sound_library.gd")

const RADIUS := 0.22
const FUSE_SECONDS := 1.1

var _sounds: SoundLibrary
var _armed := false
var _fuse := 0.0
var _placed := false
var _body: RigidBody3D
var _visual: MeshInstance3D
var _light: OmniLight3D
var _flash := 0.0
var _blink := 0.0
var _marker: MeshInstance3D
var _ring: MeshInstance3D


func _ready() -> void:
	set_physics_process(true)
	_sounds = SoundLibrary.new()
	add_child(_sounds)
	# A ghost charge that follows the crane's chosen column before placing.
	_marker = MeshInstance3D.new()
	var ghost := BoxMesh.new()
	ghost.size = Vector3(RADIUS * 2.0, RADIUS * 1.7, RADIUS * 2.0)
	_marker.mesh = ghost
	var ghost_material := StandardMaterial3D.new()
	ghost_material.albedo_color = Color("#ffd43b")
	ghost_material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	ghost_material.albedo_color.a = 0.75
	ghost_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_marker.material_override = ghost_material
	_marker.visible = false
	add_child(_marker)
	# A ring on the ground showing the blast radius.
	_ring = MeshInstance3D.new()
	var torus := TorusMesh.new()
	torus.inner_radius = 0.94
	torus.outer_radius = 1.0
	torus.rings = 32
	torus.ring_segments = 6
	_ring.mesh = torus
	var ring_material := StandardMaterial3D.new()
	ring_material.albedo_color = Color("#ffd43b")
	ring_material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	ring_material.albedo_color.a = 0.55
	ring_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_ring.material_override = ring_material
	_ring.visible = false
	add_child(_ring)


## Show where the charge would land, or hide the marker when there is none.
func aim_at(point: Variant, radius := 2.4) -> void:
	if _placed or point == null:
		_marker.visible = false
		_ring.visible = false
		return
	_marker.visible = true
	_marker.global_position = point
	_ring.visible = true
	_ring.global_position = Vector3(point.x, 0.06, point.z)
	_ring.scale = Vector3.ONE * radius


func arm() -> void:
	_armed = true
	_sounds.play_at("tnt_arm", global_position, 0.7)


func is_armed() -> bool:
	return _armed


## Drop the charge at `point`. It rests on whatever is there until detonated.
func place(point: Vector3) -> void:
	if _placed:
		return
	_placed = true
	_body = RigidBody3D.new()
	_body.mass = 1.2
	_body.collision_layer = Graybox.DEBRIS
	_body.collision_mask = Graybox.SITE | Graybox.TARGET | Graybox.DEBRIS
	_body.linear_damp = 0.6
	_body.angular_damp = 0.9
	_body.freeze = true
	Graybox.collider(_body, Vector3.ONE * RADIUS * 2.0)
	_visual = MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = Vector3(RADIUS * 2.0, RADIUS * 1.7, RADIUS * 2.0)
	_visual.mesh = mesh
	var material := StandardMaterial3D.new()
	material.albedo_color = Color("#c8342b")
	_visual.material_override = material
	_body.add_child(_visual)
	# A bright band so the charge reads at a glance against any wall.
	var band := MeshInstance3D.new()
	var band_mesh := BoxMesh.new()
	band_mesh.size = Vector3(RADIUS * 2.06, RADIUS * 0.42, RADIUS * 2.06)
	band.mesh = band_mesh
	var band_material := StandardMaterial3D.new()
	band_material.albedo_color = Color("#ffd43b")
	band.material_override = band_material
	_body.add_child(band)
	_light = OmniLight3D.new()
	_light.light_color = Color("#ff6a3d")
	_light.light_energy = 0.0
	_light.omni_range = 3.2
	_light.position = Vector3(0, 0.3, 0)
	_body.add_child(_light)
	add_child(_body)
	_body.global_position = point
	placed.emit(point)


func is_placed() -> bool:
	return _placed


func position_of() -> Vector3:
	return _body.global_position if is_instance_valid(_body) else global_position


## Start the fuse. Returns false when there is nothing to light.
func light_fuse() -> bool:
	if not _placed or _fuse > 0.0:
		return false
	_fuse = FUSE_SECONDS
	_sounds.play_at("tnt_fuse", position_of(), 0.8)
	return true


func _physics_process(delta: float) -> void:
	if _fuse > 0.0:
		_fuse = maxf(0.0, _fuse - delta)
		_blink += delta
		if is_instance_valid(_light):
			_light.light_energy = 1.6 + sin(_blink * 26.0) * 1.4
		if _fuse <= 0.0:
			_explode()
	elif _flash > 0.0:
		_flash = maxf(0.0, _flash - delta * 4.0)
		if is_instance_valid(_light):
			_light.light_energy = _flash * 6.0


func _explode() -> void:
	var point := position_of()
	_sounds.play_at("tnt_blast", point, 1.0)
	_flash = 1.0
	detonated.emit(point)
	if is_instance_valid(_body):
		_body.queue_free()
		_body = null
	_placed = false
	_armed = false
	_fuse = 0.0
