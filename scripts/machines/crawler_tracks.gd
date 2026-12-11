extends Node3D

const SHOES := 42
const STRAIGHT := 2.02
const RADIUS := 0.265
const TURN := PI * RADIUS
const LENGTH := 2.0 * (STRAIGHT + TURN)
const HALF_GAUGE := 0.97
var _belts: Array[MultiMesh] = []
var _phase := Vector2.ZERO
var _dust := CPUParticles3D.new()


func _ready() -> void:
	var shoe := BoxMesh.new()
	shoe.size = Vector3(0.56, 0.067, 0.123)
	var finish := StandardMaterial3D.new()
	finish.albedo_color = Color("#424b4c")
	finish.roughness = 0.65
	finish.metallic = 0.52
	shoe.material = finish
	for side in range(2):
		var belt := MultiMesh.new()
		belt.transform_format = MultiMesh.TRANSFORM_3D
		belt.mesh = shoe
		belt.instance_count = SHOES
		belt.custom_aabb = AABB(Vector3(-1.32, 0.0, -1.36), Vector3(2.64, 0.70, 2.72))
		var display := MultiMeshInstance3D.new()
		display.multimesh = belt
		add_child(display)
		_belts.append(belt)
	_make_dust()
	_update_shoes()


func advance(distance: float, turn: float) -> void:
	_dust.emitting = DisplayServer.get_name() != "headless" and absf(distance) > 0.012
	if absf(distance) + absf(turn) < 0.0001:
		return
	_phase.x = fposmod(_phase.x + distance - turn * HALF_GAUGE, LENGTH)
	_phase.y = fposmod(_phase.y + distance + turn * HALF_GAUGE, LENGTH)
	_update_shoes()


func _make_dust() -> void:
	var grit := SphereMesh.new()
	grit.radial_segments = 6
	grit.rings = 3
	grit.radius = 0.085
	grit.height = 0.17
	var chalk := StandardMaterial3D.new()
	chalk.vertex_color_use_as_albedo = true
	chalk.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	grit.material = chalk
	var fade := Gradient.new()
	fade.colors = PackedColorArray([Color("#b8a48055"), Color("#b8a48000")])
	_dust.mesh = grit
	_dust.emitting = false
	_dust.amount = 7
	_dust.lifetime = 0.5
	_dust.position = Vector3(0, 0.12, 1.00)
	_dust.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	_dust.emission_box_extents = Vector3(0.9, 0.06, 0.12)
	_dust.direction = Vector3(0, 0.42, 1)
	_dust.gravity = Vector3(0, 0.22, 0)
	_dust.initial_velocity_min = 0.26
	_dust.initial_velocity_max = 0.56
	_dust.color_ramp = fade
	_dust.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_dust)


func _update_shoes() -> void:
	for side in range(_belts.size()):
		var x := -HALF_GAUGE if side == 0 else HALF_GAUGE
		for index in range(SHOES):
			var span := fposmod(float(index) * LENGTH / SHOES + _phase[side], LENGTH)
			var angle := 0.0
			var y := 0.314 + RADIUS
			var z := -STRAIGHT * 0.5 + span
			if span >= 2.0 * STRAIGHT + TURN:
				angle = PI + (span - 2.0 * STRAIGHT - TURN) / RADIUS
				y = 0.314 + RADIUS * cos(angle)
				z = -STRAIGHT * 0.5 + RADIUS * sin(angle)
			elif span >= STRAIGHT + TURN:
				angle = PI
				y = 0.314 - RADIUS
				z = STRAIGHT * 0.5 - (span - STRAIGHT - TURN)
			elif span >= STRAIGHT:
				angle = (span - STRAIGHT) / RADIUS
				y = 0.314 + RADIUS * cos(angle)
				z = STRAIGHT * 0.5 + RADIUS * sin(angle)
			_belts[side].set_instance_transform(index, Transform3D(Basis(Vector3.RIGHT, angle), Vector3(x, y, z)))
