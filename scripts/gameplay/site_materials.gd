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


## Perimeter dressing shared by live sites and briefing previews. Everything
## sits outside the work area and has no collider, so routes are unchanged.
static func dress(parent: Node3D) -> void:
	var greens := [Color("#4da34e"), Color("#67b856"), Color("#3d8b4f")]
	var tree_spots: Array[Vector3] = [Vector3(-10, 0, -7), Vector3(-8, 0, -9.5), Vector3(9, 0, -8), Vector3(11.5, 0, -5),
		Vector3(-11.5, 0, 2), Vector3(12.5, 0, 3), Vector3(-9.5, 0, 8.5), Vector3(10.5, 0, 9.5)]
	for i in range(8):
		var at: Vector3 = tree_spots[i]
		var trunk := CylinderMesh.new()
		trunk.top_radius = 0.13
		trunk.bottom_radius = 0.18
		trunk.height = 1.3
		trunk.radial_segments = 8
		_mesh(parent, trunk, at + Vector3(0, 0.65, 0), Color("#7a5230"))
		var crown := SphereMesh.new()
		crown.radius = 1.15
		crown.height = 2.3
		crown.radial_segments = 12
		crown.rings = 8
		var leaves := _mesh(parent, crown, at + Vector3(0, 2.2, 0), greens[i % greens.size()])
		leaves.scale = Vector3(1.15, 1.35, 1.15)
	var house_spots: Array[Vector3] = [Vector3(-14, 0, -12), Vector3(0, 0, -15), Vector3(13, 0, -11.5),
		Vector3(-15.5, 0, 5), Vector3(15.5, 0, 6)]
	for i in range(5):
		var at: Vector3 = house_spots[i]
		var tints := [Color("#e8b4a0"), Color("#f2d8a7"), Color("#bcd3e8"), Color("#d9c8e8"), Color("#b7ddb0")]
		_mesh(parent, _box(Vector3(3.2, 2.2, 2.6)), at + Vector3(0, 1.1, 0), tints[i])
		var roof_left := _mesh(parent, _box(Vector3(2.1, 0.18, 3.0)), at + Vector3(-0.88, 2.78, 0), Color("#b35a44"))
		roof_left.rotation.z = 0.72
		var roof_right := _mesh(parent, _box(Vector3(2.1, 0.18, 3.0)), at + Vector3(0.88, 2.78, 0), Color("#b35a44"))
		roof_right.rotation.z = -0.72
		_mesh(parent, _box(Vector3(0.7, 1.2, 0.1)), at + Vector3(-0.6, 0.6, -1.32), Color("#5b4636"))
	var rock_spots: Array[Vector3] = [Vector3(-7.5, 0.35, -6.5), Vector3(8, 0.3, -6), Vector3(-8, 0.3, 7), Vector3(8.5, 0.4, 7.5)]
	for at: Vector3 in rock_spots:
		var rock := SphereMesh.new()
		rock.radius = 0.8
		rock.height = 1.6
		rock.radial_segments = 10
		rock.rings = 6
		var stone := _mesh(parent, rock, at, Color("#8d979c"))
		stone.scale = Vector3(1.2, 0.7, 1.0)
		stone.rotation.y = at.x
	for x in range(-8, 9, 2):
		_mesh(parent, _box(Vector3(0.18, 1.1, 0.18)), Vector3(x, 0.55, -7.4), Color("#6e4a2f"))
	_mesh(parent, _box(Vector3(17.0, 0.14, 0.12)), Vector3(0, 0.95, -7.4), Color("#8a623f"))
	for i in range(6):
		var at := Vector3(-6.5 if i % 2 == 0 else 6.5, 0.3, -5.0 + float(i) * 2.4)
		var cone := CylinderMesh.new()
		cone.top_radius = 0.06
		cone.bottom_radius = 0.24
		cone.height = 0.6
		cone.radial_segments = 10
		_mesh(parent, cone, at, Color("#ff7a3c"))


static func _box(size: Vector3) -> BoxMesh:
	var mesh := BoxMesh.new()
	mesh.size = size
	return mesh


static func _mesh(parent: Node3D, mesh: Mesh, at: Vector3, color: Color) -> MeshInstance3D:
	var visual := MeshInstance3D.new()
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.roughness = 0.9
	visual.material_override = material
	visual.mesh = mesh
	visual.position = at
	visual.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(visual)
	return visual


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
