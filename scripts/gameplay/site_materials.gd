extends RefCounted

# Shared site materials. Large ground planes use a CC0 concrete set from
# ambientCG with world-space triplanar mapping, so a single texture fits the
# 12 x 14 site box at every district tint without per-site UV work.

const CONCRETE_COLOR := preload("res://assets/textures/concrete/concrete_color.jpg")
const CONCRETE_ROUGHNESS := preload("res://assets/textures/concrete/concrete_roughness.jpg")
const CONCRETE_NORMAL := preload("res://assets/textures/concrete/concrete_normal.jpg")


const VALLEY := preload("res://assets/models/environment/sun_valley.glb")
const COAST := preload("res://assets/ui/coastal.gdshader")


static func valley(parent: Node3D) -> void:
	var district := VALLEY.instantiate()
	parent.add_child(district)
	for mesh: MeshInstance3D in district.find_children("*", "MeshInstance3D", true, false):
		mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


static func coastal(model: Node3D) -> void:
	var paint := ShaderMaterial.new()
	paint.shader = COAST
	for mesh: MeshInstance3D in model.find_children("*", "MeshInstance3D", true, false):
		for index in range(mesh.mesh.get_surface_count()):
			var original := mesh.mesh.surface_get_material(index)
			if original and original.resource_name == "Painted construction yellow":
				mesh.set_surface_override_material(index, paint)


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
