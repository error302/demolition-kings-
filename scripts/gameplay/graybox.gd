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
