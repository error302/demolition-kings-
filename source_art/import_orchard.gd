@tool
extends EditorScenePostImport

# These single-surface meshes carry all paint and contact shading in COLOR_0.
func _post_import(scene: Node) -> Object:
	for part: MeshInstance3D in scene.find_children("*", "MeshInstance3D", true, false):
		var finish := part.mesh.surface_get_material(0) as StandardMaterial3D
		finish.vertex_color_use_as_albedo = true
	return scene
