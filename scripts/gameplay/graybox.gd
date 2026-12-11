extends RefCounted

const SITE := 1
const TARGET := 2
const TOOL := 4
const DEBRIS := 8
const PENDING := 16


static func box(parent: Node3D, at: Vector3, size: Vector3, color: Color) -> void:
	var mesh := BoxMesh.new()
	mesh.size = size
	solid(parent, mesh, at, color)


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
	for detail: Dictionary in module.get("details", []):
		box(parent, detail.position, detail.size, Color(detail.tint))


static func mark_clearance(parent: Node3D, rect: Rect2) -> void:
	if not rect.has_area():
		return
	var center := rect.get_center()
	box(parent, Vector3(center.x, 0.012, center.y), Vector3(rect.size.x, 0.017, rect.size.y), Color("#a18a52"))
	for x: float in [rect.position.x, rect.end.x]:
		box(parent, Vector3(x, 0.027, center.y), Vector3(0.045, 0.017, rect.size.y), Color("#ffda74"))


static func mark_restricted(parent: Node3D, rect: Rect2, spawn_z: float) -> void:
	if not rect.has_area():
		return
	var start := Vector3(rect.position.x, 0.012, rect.position.y + spawn_z)
	box(parent, start + Vector3(rect.size.x * 0.5, 0, rect.size.y * 0.5),
		Vector3(rect.size.x, 0.018, rect.size.y), Color("#30383a"))
	for index in range(6):
		box(parent, start + Vector3(rect.size.x * 0.5, 0.016, (index + 0.5) * rect.size.y / 6.0),
			Vector3(rect.size.x, 0.016, 0.10), Color("#e4b94b"))
