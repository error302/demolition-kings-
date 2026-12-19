extends Node3D

# Lightweight menu diorama. It shows the real crawler crane, the shared street
# and one authored site backdrop, with a drifting camera, slow turret sway and a
# hanging ball. Nothing here runs physics, so the menu costs almost no CPU.

const Crane := preload("res://scripts/machines/crane.gd")
const Tracks := preload("res://scripts/machines/crawler_tracks.gd")
const Graybox := preload("res://scripts/gameplay/graybox.gd")
const Materials := preload("res://scripts/gameplay/site_materials.gd")
const SKY := preload("res://assets/environment/daylight_sky.tres")
const YARD := preload("res://assets/models/environment/sunworks.glb")
const VIEW_ANGLE := 1.05

var low := false
var coastal := false
var hazard := false
var reduced := false
var _yard_banner: Node3D
var _yard_sign: Node3D
var _yard_fleet: Node3D
var _mark_stones: Array[Node3D] = []


static func yard_tier(stars: int) -> int:
	if stars >= 90:
		return 3
	if stars >= 60:
		return 2
	if stars >= 30:
		return 1
	return 0


static func mark_steps(marks: int) -> int:
	return clampi(marks / 10, 0, 3)
var _camera: Camera3D
var _turret: Node3D
var _ball: Node3D
var _cable: MeshInstance3D
var _cable_mesh := CylinderMesh.new()
var _length := 3.48
var _clock := 0.0


func _ready() -> void:
	_build_environment()
	_build_ground()
	_build_yard()
	_build_crane()
	if hazard:
		Materials.hazard(_turret)
	elif coastal:
		Materials.coastal(_turret)
	if not low and not reduced:
		_build_dust()
	_build_camera()


func _build_environment() -> void:
	var world := WorldEnvironment.new()
	var environment := Environment.new()
	environment.background_mode = Environment.BG_SKY
	environment.sky = SKY
	environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	environment.ambient_light_color = Color("#d0e5ff")
	environment.ambient_light_energy = 0.62
	world.environment = environment
	add_child(world)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-46, 19, 0)
	sun.light_color = Color("#ffebd3")
	sun.light_energy = 0.78
	sun.shadow_enabled = not low
	sun.directional_shadow_max_distance = 24.0
	sun.shadow_bias = 0.04
	add_child(sun)


func _build_ground() -> void:
	var yard := YARD.instantiate() as Node3D
	yard.position.z = Crane.BASE.z
	yard.rotation.y = VIEW_ANGLE
	add_child(yard)
	var slab := Graybox.box(self, Vector3(0,-0.1,0), Vector3(45,0.2,45), Color.WHITE)
	var concrete := Materials.ground(Color("#ac804b"))
	concrete.albedo_color = Color("#c9a982")
	slab.material_override = concrete
	Materials.track_shade(self, 0.012)
	slab.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


func _build_yard() -> void:
	_yard_banner = Node3D.new()
	_yard_banner.name = "YardBanner"
	_yard_banner.position = Vector3(-4.2, 0, 4.6)
	_yard_banner.rotation.y = VIEW_ANGLE
	add_child(_yard_banner)
	_sign_text(_yard_banner, "SUNWORKS", 1.35, 0.08)
	for side in [-0.9, 0.9]:
		var post := Graybox.box(_yard_banner, Vector3(side, 0.75, 0), Vector3(0.12, 1.5, 0.12), Color("#394754"))
		post.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var board := Graybox.box(_yard_banner, Vector3(0, 1.35, 0), Vector3(2.0, 0.55, 0.08), Color("#1f6f7a"))
	board.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var trim := Graybox.box(_yard_banner, Vector3(0, 1.66, 0), Vector3(2.0, 0.08, 0.09), Color("#eab83f"))
	trim.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_yard_sign = Node3D.new()
	_yard_sign.name = "YardSign"
	_yard_sign.position = Vector3(-0.6, 0, -2.15)
	_yard_sign.rotation.y = VIEW_ANGLE
	_sign_text(_yard_sign, "BAY 02", 1.0, 0.08)
	add_child(_yard_sign)
	var sign_post := Graybox.box(_yard_sign, Vector3(0, 0.55, 0), Vector3(0.12, 1.1, 0.12), Color("#394754"))
	sign_post.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var sign := Graybox.box(_yard_sign, Vector3(0, 1.0, 0), Vector3(1.3, 0.7, 0.07), Color("#e97625"))
	sign.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_yard_fleet = Node3D.new()
	_yard_fleet.name = "YardFleet"
	_yard_fleet.position = Vector3(-4.7, 0, 1.3)
	_yard_fleet.rotation.y = 0.5
	add_child(_yard_fleet)
	# Reuse the real blade, body and tracks, without physics or gameplay scripts.
	_yard_fleet.scale = Vector3.ONE * 0.76
	var shell := Crane.CHASSIS.instantiate() as Node3D
	shell.position.z = -Crane.BASE.z
	_yard_fleet.add_child(shell)
	_yard_fleet.add_child(Tracks.new())
	_yard_fleet.add_child(Crane.Bulldozer.BODY.instantiate())
	var blade := Crane.Bulldozer.BLADE.instantiate() as Node3D
	blade.position.z = -Crane.Bulldozer.REACH
	_yard_fleet.add_child(blade)
	for index in range(3):
		var stone := Node3D.new()
		stone.name = "MarkStone%d" % index
		stone.position = Vector3(-1.7 + index * 0.55, 0, 1.55)
		add_child(stone)
		var pillar := Graybox.box(stone, Vector3(0, 0.35, 0), Vector3(0.18, 0.7, 0.18), Color("#394754"))
		pillar.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var cap := Graybox.box(stone, Vector3(0, 0.85, 0), Vector3(0.3, 0.3, 0.3), Color("#eab83f"))
		cap.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_mark_stones.append(stone)
	set_yard(0, 0)


func _sign_text(parent: Node3D, title: String, y: float, z: float) -> void:
	var label := Label3D.new()
	label.text = title
	label.font = preload("res://assets/fonts/BarlowCondensed-Bold.ttf")
	label.font_size = 68
	label.pixel_size = 0.005
	label.position = Vector3(0, y, z)
	parent.add_child(label)


func set_yard(stars: int, marks: int) -> void:
	var tier := yard_tier(stars)
	if is_instance_valid(_yard_banner):
		_yard_banner.visible = tier >= 1
	if is_instance_valid(_yard_sign):
		_yard_sign.visible = tier >= 2
	if is_instance_valid(_yard_fleet):
		_yard_fleet.visible = tier >= 3
	var steps := mark_steps(marks)
	for index in range(_mark_stones.size()):
		_mark_stones[index].visible = index < steps


func _build_crane() -> void:
	var chassis := Node3D.new()
	chassis.position.z = Crane.BASE.z
	add_child(chassis)
	var shell := Crane.CHASSIS.instantiate() as Node3D
	shell.position.z = -Crane.BASE.z
	chassis.add_child(shell)
	chassis.add_child(Tracks.new())
	_turret = Node3D.new()
	_turret.position = Crane.BASE
	add_child(_turret)
	_turret.add_child(Crane.TURRET.instantiate())
	_ball = Crane.BALL_VISUAL.instantiate() as Node3D
	add_child(_ball)
	_cable_mesh.top_radius = 0.023
	_cable_mesh.bottom_radius = 0.023
	_cable_mesh.radial_segments = 8
	var steel := StandardMaterial3D.new()
	steel.albedo_color = Color("#536269")
	steel.metallic = 0.4
	steel.roughness = 0.5
	_cable_mesh.material = steel
	_cable = MeshInstance3D.new()
	_cable.mesh = _cable_mesh
	_cable.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_cable)
	_swing(0.0)


func _build_dust() -> void:
	var puff := CPUParticles3D.new()
	var grit := SphereMesh.new()
	grit.radial_segments = 6
	grit.rings = 3
	grit.radius = 0.075
	grit.height = 0.15
	var chalk := StandardMaterial3D.new()
	chalk.vertex_color_use_as_albedo = true
	chalk.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	grit.material = chalk
	var ramp := Gradient.new()
	ramp.colors = PackedColorArray([Color("#d8c5a880"), Color("#cdb59700")])
	puff.mesh = grit
	puff.amount = 28
	puff.lifetime = 7.0
	puff.preprocess = 6.0
	puff.position = Vector3(0.4, 0.55, -1.1)
	puff.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	puff.emission_box_extents = Vector3(2.4, 0.5, 0.7)
	puff.direction = Vector3(0.1, 1.0, 0.15)
	puff.spread = 32.0
	puff.gravity = Vector3(0.06, 0.02, 0.0)
	puff.initial_velocity_min = 0.06
	puff.initial_velocity_max = 0.26
	puff.scale_amount_min = 0.5
	puff.scale_amount_max = 1.6
	puff.color_ramp = ramp
	puff.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(puff)


func _build_camera() -> void:
	_camera = Camera3D.new()
	_camera.fov = 42.0
	_camera.far = 60.0
	add_child(_camera)
	_camera.current = true
	_frame_camera(0.0)


func _process(delta: float) -> void:
	if reduced:
		return
	_clock += delta
	_swing(_clock)
	_frame_camera(_clock)


func _swing(time: float) -> void:
	var angle := 0.16 + 0.12 * sin(time * 0.62)
	_turret.rotation.y = -0.14 * sin(time * 0.19 + 0.6)
	var pivot := _turret.transform * Crane.BOOM_TIP
	var direction := Vector3(sin(angle), -cos(angle), 0.12 * sin(angle)).normalized()
	var endpoint := pivot + direction * _length
	_ball.position = endpoint
	_ball.quaternion = Quaternion(Vector3.UP, -direction)
	var span := endpoint - pivot
	_cable_mesh.height = maxf(span.length() - 0.42, 0.2)
	_cable.position = pivot + direction * (_cable_mesh.height * 0.5)
	_cable.quaternion = _ball.quaternion


func _frame_camera(time: float) -> void:
	var focus := Vector3(0, 2.15, 2.63)
	var angle := VIEW_ANGLE + 0.045 * sin(time * 0.11)
	var distance := 10.0
	var height := 1.86 + 0.14 * sin(time * 0.17)
	_camera.position = focus + Vector3(sin(angle) * distance, height, cos(angle) * distance)
	_camera.look_at(focus + Vector3(0, 0.15, 0), Vector3.UP)


func compose(portrait: bool) -> void:
	_camera.keep_aspect = Camera3D.KEEP_WIDTH if portrait else Camera3D.KEEP_HEIGHT
	var viewport := get_viewport().get_visible_rect().size
	var aspect := viewport.x / maxf(1.0, viewport.y)
	var compact := clampf((aspect - 0.51) / 0.24, 0.0, 1.0) if portrait else 0.0
	_camera.fov = 42.0 + compact * 26.0 if portrait else 38.0
	_camera.v_offset = -1.95 - compact * 2.1 if portrait else 0.05
	_camera.h_offset = 0.0 if portrait else -3.05
