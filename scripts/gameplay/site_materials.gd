extends RefCounted

# Shared site materials. Large ground planes use a CC0 concrete set from
# ambientCG with world-space triplanar mapping, so a single texture fits the
# 12 x 14 site box at every district tint without per-site UV work.

const CONCRETE_COLOR := preload("res://assets/textures/concrete/concrete_color.jpg")
const CONCRETE_ROUGHNESS := preload("res://assets/textures/concrete/concrete_roughness.jpg")
const CONCRETE_NORMAL := preload("res://assets/textures/concrete/concrete_normal.jpg")


const VALLEY := preload("res://assets/models/environment/sun_valley.glb")
const COAST := preload("res://assets/ui/coastal.gdshader")
const HAZARD := preload("res://assets/ui/hazard.gdshader")


static func valley(parent: Node3D) -> void:
	var district := VALLEY.instantiate()
	parent.add_child(district)
	for mesh: MeshInstance3D in district.find_children("*", "MeshInstance3D", true, false):
		mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


## Perimeter dressing shared by live sites and briefing previews. Everything
## sits outside the work area and has no collider, so routes are unchanged.
static func dress(parent: Node3D) -> void:
	var trim := preload("res://assets/models/environment/valley_trim.glb").instantiate()
	parent.add_child(trim)
	for mesh: MeshInstance3D in trim.find_children("*", "MeshInstance3D", true, false):
		mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


# A soft footprint under the stationary showroom machines. No light or collider.
static func track_shade(parent: Node3D, height: float) -> void:
	var mask := GradientTexture2D.new()
	mask.fill = GradientTexture2D.FILL_RADIAL
	mask.fill_from = Vector2(0.5, 0.5)
	mask.fill_to = Vector2(1, 0.5)
	mask.gradient = Gradient.new()
	mask.gradient.offsets = PackedFloat32Array([0, 0.54, 1])
	mask.gradient.colors = PackedColorArray([Color("#201529d9"), Color("#23153291"), Color("#23153200")])
	var shade := StandardMaterial3D.new()
	shade.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	shade.albedo_texture = mask
	shade.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	var shape := PlaneMesh.new()
	shape.size = Vector2(4.3, 5.4)
	var decal := MeshInstance3D.new()
	decal.mesh = shape
	decal.material_override = shade
	decal.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	decal.position = Vector3(0, height, 3.16)
	parent.add_child(decal)


static func coastal(model: Node3D) -> void:
	_apply_finish(model, COAST)


static func hazard(model: Node3D) -> void:
	_apply_finish(model, HAZARD)


static func _apply_finish(model: Node3D, shader: Shader) -> void:
	var paint := ShaderMaterial.new()
	paint.shader = shader
	for mesh: MeshInstance3D in model.find_children("*", "MeshInstance3D", true, false):
		for index in range(mesh.mesh.get_surface_count()):
			var original := mesh.mesh.surface_get_material(index)
			if original and original.resource_name == "Painted construction yellow":
				mesh.set_surface_override_material(index, paint)


# Only fade distant houses. The wall, crane and flight path stay in clear air.
static func orchard_light(sun: DirectionalLight3D, sky: Environment, preview := false) -> void:
	sun.light_energy = 0.62
	sun.rotation_degrees = Vector3(-48, -39, 0)
	sky.ambient_light_energy = 0.49
	sky.fog_enabled = true
	sky.fog_mode = Environment.FOG_MODE_DEPTH
	sky.fog_light_color = Color("#aedcef")
	sky.fog_light_energy = 0.72
	sky.fog_density = 0.48
	sky.fog_depth_begin = 10.0 if preview else 16.0
	sky.fog_depth_end = 30.0 if preview else 36.0


static func ground(tint: Color) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_texture = CONCRETE_COLOR
	material.albedo_color = tint.lightened(0.58)
	material.roughness_texture = CONCRETE_ROUGHNESS
	material.roughness = 0.96
	material.normal_enabled = true
	material.normal_texture = CONCRETE_NORMAL
	material.normal_scale = 0.65
	material.uv1_triplanar = true
	material.uv1_world_triplanar = true
	material.uv1_scale = Vector3(0.42, 0.42, 0.42)
	material.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	return material
