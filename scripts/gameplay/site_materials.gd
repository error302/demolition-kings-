extends RefCounted

# Shared site materials. Large ground planes use a CC0 concrete set from
# ambientCG with world-space triplanar mapping, so a single texture fits the
# 12 x 14 site box at every district tint without per-site UV work.

const CONCRETE_COLOR := preload("res://assets/textures/concrete/concrete_color.jpg")
const CONCRETE_ROUGHNESS := preload("res://assets/textures/concrete/concrete_roughness.jpg")
const CONCRETE_NORMAL := preload("res://assets/textures/concrete/concrete_normal.jpg")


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
