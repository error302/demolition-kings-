extends Node3D

# Lightweight menu diorama. It shows the real crawler crane, the shared street
# and one authored site backdrop, with a drifting camera, slow turret sway and a
# hanging ball. Nothing here runs physics, so the menu costs almost no CPU.

const Crane := preload("res://scripts/machines/crane.gd")
const Tracks := preload("res://scripts/machines/crawler_tracks.gd")
const Graybox := preload("res://scripts/gameplay/graybox.gd")
const Materials := preload("res://scripts/gameplay/site_materials.gd")
const SKY := preload("res://assets/environment/daylight_sky.tres")
const BAY := preload("res://assets/models/environment/reclamation.glb")
const STREET := preload("res://assets/models/environment/worksite_street.glb")
const BACKDROP := preload("res://assets/models/environment/final_shift.glb")

var low := false
var coastal := false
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
	_build_site()
	_build_yard()
	_build_crane()
	if coastal:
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
	environment.ambient_light_color = Color("#cfe0ea")
	environment.ambient_light_energy = 0.61
	environment.reflected_light_source = Environment.REFLECTION_SOURCE_DISABLED
	world.environment = environment
	add_child(world)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-48, -34, 0)
	sun.light_color = Color("#fff0d8")
	sun.light_energy = 0.67
	sun.shadow_enabled = not low
	sun.directional_shadow_max_distance = 28.0
	sun.shadow_bias = 0.04
	add_child(sun)


func _build_ground() -> void:
	var ground := StaticBody3D.new()
	ground.collision_layer = 0
	ground.collision_mask = 0
	ground.position = Vector3(0, -0.18, 0)
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(14.0, 0.4, 16.0)
	shape.shape = box
	ground.add_child(shape)
	add_child(ground)
	var visual := Graybox.box(ground, Vector3.ZERO, box.size, Color.WHITE)
	visual.material_override = Materials.ground(Color("#c09262"))
	visual.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(STREET.instantiate())
	Materials.valley(self)
	add_child(BAY.instantiate())
	var backdrop := BACKDROP.instantiate()
	backdrop.position.z = -0.25
	add_child(backdrop)


func _build_site() -> void:
	# A small condemned frontage gives the crane something to stand beside.
	var wall := Node3D.new()
	add_child(wall)
	Graybox.box(wall, Vector3(-1.72, 0.92, -1.32), Vector3(1.10, 1.84, 0.52), Color("#c7a784"))
	Graybox.box(wall, Vector3(-0.60, 0.48, -1.32), Vector3(1.10, 0.96, 0.52), Color("#d7bf9d"))
	Graybox.box(wall, Vector3(0.52, 0.70, -1.32), Vector3(1.10, 1.40, 0.52), Color("#bf9c79"))
	Graybox.box(wall, Vector3(1.64, 0.31, -1.32), Vector3(1.10, 0.62, 0.52), Color("#cfb08d"))
	# Broken pieces and a settled rubble pile read as the aftermath.
	Graybox.box(wall, Vector3(0.20, 0.16, -0.66), Vector3(0.62, 0.30, 0.52), Color("#a58b6e"))
	Graybox.box(wall, Vector3(-0.52, 0.13, -0.44), Vector3(0.46, 0.24, 0.40), Color("#96795d"))
	Graybox.box(wall, Vector3(0.92, 0.10, -0.40), Vector3(0.34, 0.18, 0.30), Color("#b49a7c"))
	Graybox.box(wall, Vector3(-2.62, 0.24, -1.52), Vector3(0.52, 0.46, 0.46), Color("#8d9a94"))
	for index in range(6):
		var strip := Graybox.box(wall, Vector3(-2.36 + index * 0.94, 0.022, -0.02),
			Vector3(0.42, 0.03, 0.42), Color("#e7b64a"))
		strip.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


## Career yard dressing, revealed by stars (banner/sign/fleet) and King's
## Marks (gold capstones). Pure decor: plain boxes, no shadows on small parts.
func _build_yard() -> void:
	_yard_banner = Node3D.new()
	_yard_banner.name = "YardBanner"
	_yard_banner.position = Vector3(-3.1, 0, -2.0)
	add_child(_yard_banner)
	for side in [-0.9, 0.9]:
		var post := Graybox.box(_yard_banner, Vector3(side, 0.75, 0), Vector3(0.12, 1.5, 0.12), Color("#394754"))
		post.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var board := Graybox.box(_yard_banner, Vector3(0, 1.35, 0), Vector3(2.0, 0.55, 0.08), Color("#1f6f7a"))
	board.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var trim := Graybox.box(_yard_banner, Vector3(0, 1.66, 0), Vector3(2.0, 0.08, 0.09), Color("#eab83f"))
	trim.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_yard_sign = Node3D.new()
	_yard_sign.name = "YardSign"
	_yard_sign.position = Vector3(2.9, 0, -0.6)
	_yard_sign.rotation.y = -0.4
	add_child(_yard_sign)
	var sign_post := Graybox.box(_yard_sign, Vector3(0, 0.55, 0), Vector3(0.12, 1.1, 0.12), Color("#394754"))
	sign_post.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var sign := Graybox.box(_yard_sign, Vector3(0, 1.0, 0), Vector3(1.3, 0.7, 0.07), Color("#e97625"))
	sign.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for index in range(3):
		var cone := Graybox.box(_yard_sign, Vector3(-0.8 + index * 0.45, 0.25, 0.55), Vector3(0.22, 0.5, 0.22), Color("#e97625"))
		cone.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var barrel := Graybox.box(_yard_sign, Vector3(0.85, 0.3, 0.5), Vector3(0.34, 0.6, 0.34), Color("#28618f"))
	barrel.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_yard_fleet = Node3D.new()
	_yard_fleet.name = "YardFleet"
	_yard_fleet.position = Vector3(3.0, 0, 1.9)
	_yard_fleet.rotation.y = 0.5
	add_child(_yard_fleet)
	# Parked dozer silhouette beside the crane.
	var dozer := Node3D.new()
	_yard_fleet.add_child(dozer)
	var dozer_body := Graybox.box(dozer, Vector3(0, 0.45, 0), Vector3(1.5, 0.5, 0.8), Color("#e8a51c"))
	dozer_body.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var dozer_cab := Graybox.box(dozer, Vector3(-0.2, 0.95, 0), Vector3(0.6, 0.55, 0.6), Color("#394754"))
	dozer_cab.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var blade := Graybox.box(dozer, Vector3(0, 0.35, -0.85), Vector3(0.15, 0.55, 1.1), Color("#9aa7ad"))
	blade.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# Parked excavator silhouette with a raised arm.
	var digger := Node3D.new()
	digger.position = Vector3(-1.9, 0, 0.7)
	digger.rotation.y = -0.7
	_yard_fleet.add_child(digger)
	var digger_base := Graybox.box(digger, Vector3(0, 0.35, 0), Vector3(1.4, 0.4, 0.9), Color("#394754"))
	digger_base.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var digger_cab := Graybox.box(digger, Vector3(0, 0.8, 0.1), Vector3(0.7, 0.6, 0.7), Color("#e8a51c"))
	digger_cab.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var boom := Graybox.box(digger, Vector3(0, 1.35, -0.55), Vector3(0.22, 1.3, 0.22), Color("#e8a51c"))
	boom.rotation.x = 0.7
	boom.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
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
	var angle := 0.26 + 0.20 * sin(time * 0.62)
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
	var focus := Vector3(0.40, 1.60, 0.15)
	var angle := 0.42 + 0.075 * sin(time * 0.11)
	var distance := 10.6
	var height := 3.60 + 0.28 * sin(time * 0.17)
	_camera.position = focus + Vector3(sin(angle) * distance, height, cos(angle) * distance)
	_camera.look_at(focus + Vector3(0, 0.15, 0), Vector3.UP)


func compose(portrait: bool) -> void:
	_camera.keep_aspect = Camera3D.KEEP_WIDTH if portrait else Camera3D.KEEP_HEIGHT
	var viewport := get_viewport().get_visible_rect().size
	var aspect := viewport.x / maxf(1.0, viewport.y)
	var compact := clampf((aspect - 0.51) / 0.24, 0.0, 1.0) if portrait else 0.0
	_camera.fov = 42.0 + compact * 22.0
	_camera.v_offset = -2.65 - compact * 1.8 if portrait else -0.12
	_camera.h_offset = -1.42 if portrait else -clampf(aspect * 2.15, 2.6, 4.15)
