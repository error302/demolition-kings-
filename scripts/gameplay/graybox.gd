extends RefCounted

const SITE := 1
const TARGET := 2
const TOOL := 4
const DEBRIS := 8
const PENDING := 16


static func box(parent: Node3D, at: Vector3, size: Vector3, color: Color) -> MeshInstance3D:
	var mesh := BoxMesh.new()
	mesh.size = size
	return solid(parent, mesh, at, color)


static func solid(parent: Node3D, mesh: PrimitiveMesh, at: Vector3, color: Color) -> MeshInstance3D:
	var visual := MeshInstance3D.new()
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	visual.material_override = material
	visual.mesh = mesh
	visual.position = at
	parent.add_child(visual)
	return visual


static func collider(parent: CollisionObject3D, size: Vector3) -> void:
	var box_shape := BoxShape3D.new()
	box_shape.size = size
	var shape := CollisionShape3D.new()
	shape.shape = box_shape
	parent.add_child(shape)


static func add_details(parent: Node3D, module: Dictionary) -> void:
	var facade := module.get("facade") as PackedScene
	if facade:
		var skin := facade.instantiate() as Node3D
		var dimensions: Vector3 = module.size
		skin.name = "FacadeSkin"
		parent.add_child(skin)
		skin.position.z = dimensions.z * 0.5
		skin.scale = Vector3(dimensions.x, dimensions.y, minf(dimensions.z, 0.5))
	for detail: Dictionary in module.get("details", []):
		box(parent, detail.position, detail.size, Color(detail.tint))


## Universal non-color marker for protected props: dark cap plus two white
## diagonal bands on the front face, identical on every protected object.
static func mark_protected(prop: Node3D, size: Vector3) -> void:
	var marker := Node3D.new()
	marker.name = "ProtectedMarker"
	prop.add_child(marker)
	var cap := box(marker, Vector3(0, size.y * 0.5 + 0.035, 0), Vector3(size.x * 1.08, 0.07, size.z * 1.08), Color("#182129"))
	cap.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var band_length := maxf(size.x, size.y) * 1.05
	for turn: float in [-0.65, 0.65]:
		var band := box(marker, Vector3(0, 0, size.z * 0.5 + 0.015), Vector3(band_length, 0.1, 0.025), Color("#f5f7fa"))
		band.rotation.z = turn
		band.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


static func mark_recovery(parent: Node3D, rect: Rect2) -> void:
	if not rect.has_area():
		return
	var center := rect.get_center()
	box(parent, Vector3(center.x, 0.014, center.y), Vector3(rect.size.x, 0.025, rect.size.y), Color("#438e7e"))
	var paint := Color("#eaffcc")
	var y := 0.032
	box(parent, Vector3(center.x, y, rect.position.y), Vector3(rect.size.x, 0.02, 0.09), paint)
	box(parent, Vector3(center.x, y, rect.end.y), Vector3(rect.size.x, 0.02, 0.09), paint)
	box(parent, Vector3(rect.position.x, y, center.y), Vector3(0.09, 0.02, rect.size.y), paint)
	box(parent, Vector3(rect.end.x, y, center.y), Vector3(0.09, 0.02, rect.size.y), paint)


static func mark_clearance(parent: Node3D, rect: Rect2) -> void:
	if not rect.has_area():
		return
	var center := rect.get_center()
	box(parent, Vector3(center.x, 0.012, center.y), Vector3(rect.size.x, 0.017, rect.size.y), Color("#a18a52"))
	for x: float in [rect.position.x, rect.end.x]:
		box(parent, Vector3(x, 0.027, center.y), Vector3(0.045, 0.017, rect.size.y), Color("#ffda74"))


static func mark_bay(parent: Node3D, rect: Rect2) -> void:
	var center := Vector3(rect.get_center().x, 0.013, rect.get_center().y)
	var paint := Color("#eaffcc")
	box(parent, center, Vector3(rect.size.x, 0.02, rect.size.y), Color("#298964"))
	for side: float in [-1.0, 1.0]:
		box(parent, center + Vector3(side * rect.size.x * 0.5, 0.016, 0), Vector3(0.09, 0.02, rect.size.y), paint)
		for x in [-1.35, 0.0, 1.35]:
			box(parent, center + Vector3(x + side * 0.28, 0.016, 0),
				Vector3(0.7, 0.02, 0.14), paint).rotation.y = -side * 0.57


static func mark_restricted(parent: Node3D, rect: Rect2, spawn_z: float) -> void:
	if not rect.has_area():
		return
	var start := Vector3(rect.position.x, 0.012, rect.position.y + spawn_z)
	box(parent, start + Vector3(rect.size.x * 0.5, 0, rect.size.y * 0.5),
		Vector3(rect.size.x, 0.018, rect.size.y), Color("#30383a"))
	for index in range(6):
		box(parent, start + Vector3(rect.size.x * 0.5, 0.016, (index + 0.5) * rect.size.y / 6.0),
			Vector3(rect.size.x, 0.016, 0.10), Color("#e4b94b"))
