extends Node3D

const SoundLibrary := preload("res://scripts/gameplay/sound_library.gd")
const Preferences := preload("res://scripts/ui/reward_preferences.gd")
const DUST_SLOTS := 4
const FRAGMENT_SLOTS := 3
const DISTANCE_LIMIT_SQ := 22.0 * 22.0
const SHAKE_TIME := 0.21
const MATERIAL_DUST := {
	&"stone": Color("#c2ab90"),
	&"brick": Color("#c27554"),
	&"timber": Color("#d9ac70"),
}
const MATERIAL_FRAGMENT := {
	&"stone": Color("#c3b49d"),
	&"brick": Color("#ba6e4f"),
	&"timber": Color("#e0b267"),
	&"glass": Color("#a8e8f5"),
	&"steel": Color("#ffbe58"),
}

var preferences: Preferences
var camera: Camera3D
var _dust: Array[CPUParticles3D] = []
var _fragments: Array[CPUParticles3D] = []
var _fragment_meshes: Dictionary[StringName, Mesh] = {}
var _collapse: CPUParticles3D
var _sounds: SoundLibrary
var _dust_cursor := 0
var _fragment_cursor := 0
var _shake_left := 0.0
var _shake_scale := 0.0
var _next_pulse := 0
var _last_shake_ms := -1000


func _ready() -> void:
	set_process(false)
	if DisplayServer.get_name() == "headless":
		return
	var dust_mesh := _dust_mesh()
	var dust_fade := Gradient.new()
	dust_fade.offsets = PackedFloat32Array([0.0, 0.17, 0.45, 1.0])
	dust_fade.colors = PackedColorArray([Color(1, 1, 1, 0.08), Color(1, 1, 1, 0.77),
		Color(1, 1, 1, 0.38), Color(1, 1, 1, 0)])
	for slot in range(DUST_SLOTS):
		_dust.append(_emitter(dust_mesh, 10, 0.48, dust_fade))
	_collapse = _emitter(dust_mesh, 16, 0.72, dust_fade)
	for surface: StringName in MATERIAL_FRAGMENT:
		_fragment_meshes[surface] = _fragment_mesh(surface)
	for slot in range(FRAGMENT_SLOTS):
		_fragments.append(_emitter(_fragment_meshes[&"stone"], 7, 0.28))
	_sounds = SoundLibrary.new()
	add_child(_sounds)


func configure(low: bool) -> void:
	if not _collapse:
		return
	for puff in _dust:
		puff.amount = 5 if low else 10
	for shard in _fragments:
		shard.amount = 3 if low else 7
	_collapse.amount = 8 if low else 16


## Pure tier computation for one qualified impact. Kept static and free of
## scene state so headless fixtures can assert the feel boundaries.
static func tier_for(intensity: float, direct: bool) -> Dictionary:
	var strength := clampf(intensity / 12.0, 0.0, 1.0)
	var haptic_ms := 0
	if direct and strength >= 0.25:
		haptic_ms = roundi(lerpf(12.0, 31.0, strength))
	return {
		"strength": strength,
		"fragments": direct and strength >= 0.14,
		"haptic_ms": haptic_ms,
		"shake": direct and strength >= 0.55,
		"break_audio": direct and strength > 0.72,
	}


func play(point: Vector3, intensity: float, direct: bool, surface: StringName, direction: Vector3) -> void:
	if not _sounds:
		return
	var tier := tier_for(intensity, direct)
	var strength: float = tier.strength
	var spread_direction := (direction + Vector3.UP * 0.25).normalized()
	if _can_see(point):
		if MATERIAL_DUST.has(surface) and (direct or not preferences.low):
			var puff := _dust[_dust_cursor]
			_dust_cursor = (_dust_cursor + 1) % DUST_SLOTS
			var size := lerpf(0.42, 1.28, strength) * (1.0 if direct else 0.76)
			_burst(puff, point, spread_direction, MATERIAL_DUST[surface], size,
				lerpf(1.05, 3.25, strength), 64.0 if direct else 77.0)
		if tier.fragments:
			var shard := _fragments[_fragment_cursor]
			_fragment_cursor = (_fragment_cursor + 1) % FRAGMENT_SLOTS
			shard.mesh = _fragment_meshes.get(surface, _fragment_meshes[&"stone"])
			shard.lifetime = 0.19 if surface == &"steel" else 0.32
			shard.gravity = Vector3.DOWN * (7.0 if surface == &"glass" else 9.8)
			_burst(shard, point, spread_direction, MATERIAL_FRAGMENT.get(surface, MATERIAL_FRAGMENT[&"stone"]),
				lerpf(0.56, 1.15, strength), lerpf(2.1, 5.1, strength), 41.0)
	var group := "%s_hit" % surface
	if tier.break_audio:
		match surface:
			&"stone":
				group = "concrete_break"
			&"brick":
				group = "brick_break"
			&"timber":
				group = "timber_break"
			&"steel":
				group = "steel_bend"
			&"glass":
				group = "glass_shatter"
	elif not direct and surface == &"glass":
		group = "glass_land"
	_sounds.play_at(group, point, strength if direct else strength * 0.55)
	if tier.shake or int(tier.haptic_ms) > 0:
		_emphasize(point, strength, int(tier.haptic_ms), bool(tier.shake), false)


func scrape(point: Vector3) -> void:
	if not _sounds:
		return
	_sounds.play_at("blade_scrape", point, 0.42)
	if _can_see(point):
		_burst(_dust[_dust_cursor], point, Vector3.UP, Color("#cdb287"), 0.34, 0.8, 72.0)
		_dust_cursor = (_dust_cursor + 1) % DUST_SLOTS


func major_collapse(point: Vector3, surface: StringName = &"stone") -> void:
	if not _sounds:
		return
	if _can_see(point):
		var outward := (camera.global_position - point).slide(Vector3.UP).normalized() if camera else Vector3.BACK
		_burst(_collapse, point + outward * 0.72, Vector3.UP, Color("#beaa92"), 1.78, 2.65, 82.0)
	_sounds.play_at("rubble", point, 0.96)
	var break_group := "concrete_break"
	match surface:
		&"brick":
			break_group = "brick_break"
		&"timber":
			break_group = "timber_break"
		&"steel":
			break_group = "steel_bend"
		&"glass":
			break_group = "glass_shatter"
	_sounds.play_at(break_group, point, 0.9)
	_sounds.play_at("collapse_rumble", point, 1.0)
	_emphasize(point, 1.0, 40, true, true)


func rumble(point: Vector3, strength: float) -> void:
	if not _sounds:
		return
	_sounds.play_at("collapse_rumble", point, strength)


func engine_start(point: Vector3) -> void:
	if _sounds:
		_sounds.play_at("engine_start", point, 0.8)


func engine_shutdown(point: Vector3) -> void:
	if _sounds:
		_sounds.play_at("engine_shutdown", point, 0.7)


func clear_motion() -> void:
	if camera:
		camera.h_offset = 0.0
	_shake_left = 0.0
	set_process(false)


func _process(delta: float) -> void:
	_shake_left = maxf(0.0, _shake_left - delta)
	if _shake_left <= 0.0 or not preferences or preferences.reduced or not preferences.camera_shake:
		clear_motion()
		return
	var fraction := _shake_left / SHAKE_TIME
	camera.h_offset = sin((1.0 - fraction) * TAU * 1.6) * fraction * fraction * _shake_scale


func _emphasize(point: Vector3, strength: float, duration: int, want_shake: bool, force_pulse: bool) -> void:
	if not preferences:
		return
	var now := Time.get_ticks_msec()
	if want_shake and camera and not preferences.reduced and preferences.camera_shake \
			and _can_see(point) and now - _last_shake_ms >= 250:
		_shake_left = SHAKE_TIME
		_shake_scale = 0.09 * strength
		_last_shake_ms = now
		set_process(true)
	if duration > 0 and (force_pulse or now >= _next_pulse):
		preferences.pulse(duration)
		_next_pulse = now + 125


func _can_see(point: Vector3) -> bool:
	return not camera or camera.global_position.distance_squared_to(point) <= DISTANCE_LIMIT_SQ


func _burst(puff: CPUParticles3D, point: Vector3, direction: Vector3, tint: Color,
		size: float, speed: float, spread: float) -> void:
	var motion_scale := 0.65 if preferences and preferences.reduced else 1.0
	puff.global_position = point + direction * 0.09
	puff.direction = direction
	puff.spread = spread
	puff.color = tint
	puff.scale_amount_min = size * 0.45 * motion_scale
	puff.scale_amount_max = size * motion_scale
	puff.initial_velocity_min = speed * 0.3 * motion_scale
	puff.initial_velocity_max = speed * motion_scale
	puff.restart()
	puff.emitting = true


func _emitter(mesh: Mesh, amount: int, lifetime: float, fade: Gradient = null) -> CPUParticles3D:
	var puff := CPUParticles3D.new()
	puff.emitting = false
	puff.one_shot = true
	puff.amount = amount
	puff.lifetime = lifetime
	puff.explosiveness = 0.96
	puff.randomness = 0.30
	puff.gravity = Vector3.DOWN * 1.1
	puff.color_ramp = fade
	puff.mesh = mesh
	puff.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(puff)
	return puff


func _dust_mesh() -> Mesh:
	var falloff := Gradient.new()
	falloff.offsets = PackedFloat32Array([0.0, 0.33, 0.74, 1.0])
	falloff.colors = PackedColorArray([Color.WHITE, Color(1, 1, 1, 0.67),
		Color(1, 1, 1, 0.10), Color(1, 1, 1, 0.0)])
	var texture := GradientTexture2D.new()
	texture.gradient = falloff
	texture.fill = GradientTexture2D.FILL_RADIAL
	texture.fill_from = Vector2(0.5, 0.5)
	texture.fill_to = Vector2(1.0, 0.5)
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.vertex_color_use_as_albedo = true
	material.albedo_texture = texture
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	var mesh := QuadMesh.new()
	mesh.size = Vector2(0.85, 0.85)
	mesh.material = material
	return mesh


func _fragment_mesh(surface: StringName) -> Mesh:
	var mesh := BoxMesh.new()
	match surface:
		&"timber":
			mesh.size = Vector3(0.025, 0.19, 0.032)
		&"glass":
			mesh.size = Vector3(0.065, 0.12, 0.012)
		&"steel":
			mesh.size = Vector3(0.021, 0.15, 0.021)
		&"brick":
			mesh.size = Vector3(0.087, 0.058, 0.048)
		_:
			mesh.size = Vector3(0.08, 0.10, 0.06)
	var material := StandardMaterial3D.new()
	material.vertex_color_use_as_albedo = true
	if surface == &"steel" or surface == &"glass":
		material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mesh.material = material
	return mesh
