# Render transparent catalogue art from the same machine meshes used in play.
extends SceneTree

const Preview := preload("res://scripts/ui/site_preview.gd")


func _initialize() -> void:
	_render.call_deferred()


func _render() -> void:
	for kind in ["crane", "excavator", "bulldozer"]:
		var stage := Preview.new()
		root.add_child(stage)
		stage.size = Vector2(384, 256)
		stage.present_machine(false, kind == "excavator", kind == "bulldozer")
		stage._view.transparent_bg = true
		stage._view.msaa_3d = Viewport.MSAA_4X
		for node in stage._world.get_children():
			if node is MeshInstance3D and node.mesh is PlaneMesh:
				node.hide()
			if node.scene_file_path.ends_with("motor_hall.glb") or node.scene_file_path.ends_with("sunworks.glb"):
				node.hide()
		await process_frame
		await process_frame
		stage._frame()
		await RenderingServer.frame_post_draw
		var picture := stage._view.get_texture().get_image()
		var error := picture.save_png("res://assets/ui/foundry/%s.png" % kind)
		if error != OK:
			quit(1)
			return
		stage.queue_free()
		await process_frame
	quit()
