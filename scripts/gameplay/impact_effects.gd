extends Node3D

const CONTACTS := {
	&"stone": preload("res://assets/audio/stone_contact.wav"),
	&"timber": preload("res://assets/audio/timber_contact.wav"),
	&"steel": preload("res://assets/audio/steel_contact.wav"),
	&"glass": preload("res://assets/audio/glass_contact.wav"),
}
const BALL_IMPACT := preload("res://assets/audio/ball_impact.wav")
const POOL_SIZE := 3

var _dust: Array[CPUParticles3D] = []
var _voices: Array[AudioStreamPlayer3D] = []
var _cursor := 0


func _ready() -> void:
	var ramp := Gradient.new()
	ramp.offsets = PackedFloat32Array([0.0, 0.32, 1.0])
	ramp.colors = PackedColorArray([Color(0.97, 0.82, 0.66, 0.8),
		Color(0.82, 0.65, 0.47, 0.55), Color(0.68, 0.57, 0.47, 0.0)])
	var material := StandardMaterial3D.new()
	material.vertex_color_use_as_albedo = true
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	var mesh := SphereMesh.new()
	mesh.radius = 0.11
	mesh.height = 0.22
	mesh.radial_segments = 8
	mesh.rings = 4
	mesh.material = material
	for index in range(POOL_SIZE):
		var puff := CPUParticles3D.new()
		puff.emitting = false
		puff.one_shot = true
		puff.amount = 12
		puff.lifetime = 0.48
		puff.explosiveness = 0.94
		puff.direction = Vector3.BACK
		puff.spread = 70.0
		puff.gravity = Vector3(0.0, -2.0, 0.0)
		puff.color_ramp = ramp
		puff.mesh = mesh
		puff.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		# Render an invisible burst at entry to warm the particle mesh and shader.
		puff.position = Vector3.UP
		puff.color = Color(1.0, 1.0, 1.0, 0.0)
		puff.scale_amount_min = 0.001
		puff.scale_amount_max = 0.001
		add_child(puff)
		puff.emitting = DisplayServer.get_name() != "headless"
		_dust.append(puff)
		var voice := AudioStreamPlayer3D.new()
		voice.bus = &"Destruction"
		voice.unit_size = 8.0
		voice.max_distance = 35.0
		voice.max_db = 0.0
		add_child(voice)
		_voices.append(voice)


func play(point: Vector3, intensity: float, direct: bool, surface: StringName) -> void:
	var puff := _dust[_cursor]
	var voice := _voices[_cursor]
	_cursor = (_cursor + 1) % POOL_SIZE
	var strength := clampf(intensity / 12.0, 0.25, 1.0)
	puff.global_position = point
	puff.color = Color("#efc18f") if surface == &"timber" else Color.WHITE
	puff.scale_amount_min = 0.5
	puff.scale_amount_max = 1.75
	if surface == &"glass":
		puff.color = Color("#b4e5f7")
		puff.scale_amount_min = 0.21
		puff.scale_amount_max = 0.65
	puff.initial_velocity_min = 0.8 if direct else 0.45
	puff.initial_velocity_max = (4.1 if direct else 2.7) * strength + 0.5
	puff.restart()
	puff.emitting = surface != &"steel" or direct
	voice.global_position = point
	voice.stream = BALL_IMPACT if direct and surface == &"stone" else CONTACTS.get(surface, CONTACTS[&"stone"])
	voice.pitch_scale = lerpf(1.12, 0.86, strength)
	voice.volume_db = lerpf(-11.0, -3.0, strength) if direct else lerpf(-23.0, -13.0, strength)
	voice.play()
