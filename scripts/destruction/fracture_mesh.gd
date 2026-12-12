extends RefCounted

# Replace the struck face with a recessed fan. Every vertex stays inside the
# original box. Collision, clearance AABB and support connections stay intact.
const AXES := [Vector3.RIGHT, Vector3.UP, Vector3.BACK]
var _mesh := SurfaceTool.new()


func _triangle(a: Vector3, b: Vector3, c: Vector3, shade: float) -> void:
	var normal := (b - a).cross(c - a).normalized()
	_mesh.set_normal(normal)
	_mesh.set_color(Color(shade, shade, shade))
	_mesh.add_vertex(a)
	_mesh.add_vertex(c)
	_mesh.add_vertex(b)


func build(size: Vector3, point: Vector3, normal: Vector3, surface: StringName, damage: float) -> ArrayMesh:
	_mesh.begin(Mesh.PRIMITIVE_TRIANGLES)
	var half := size * 0.5
	var axis := normal.abs().max_axis_index()
	var face: Vector3 = AXES[axis] * (-1.0 if normal[axis] < 0 else 1.0)
	for index in range(3):
		for sign_value: float in [-1.0, 1.0]:
			var n: Vector3 = AXES[index] * sign_value
			var center := n * half
			var u: Vector3 = AXES[(index + 1) % 3] * half
			var v := n.cross(u.normalized()) * half
			var corners := [center-u-v, center+u-v, center+u+v, center-u+v]
			if n != face:
				_triangle(corners[0], corners[1], corners[2], 1.0)
				_triangle(corners[0], corners[2], corners[3], 1.0)
				continue
			var origin := point.clamp(-half * 0.86, half * 0.86)
			origin[index] = center[index]
			_dent(corners, origin, n, size[index], surface, damage)
	return _mesh.commit()


func _dent(corners: Array, origin: Vector3, n: Vector3, thickness: float,
		surface: StringName, damage: float) -> void:
	var steel := surface == &"steel"
	var glass := surface == &"glass"
	var timber := surface == &"timber"
	var depth := minf(thickness * 0.42, 0.19) * damage
	var rim := PackedVector3Array()
	var core := PackedVector3Array()
	var steps := 5 if glass else 3
	for i in range(4):
		var a: Vector3 = corners[i]
		var b: Vector3 = corners[(i + 1) % 4]
		for j in range(steps):
			var edge := a.lerp(b, float(j) / steps)
			var fraction := 0.46 if steel else (0.11 if glass else 0.19 + 0.19 * absf(sin(rim.size() * 4.3)))
			var span := (edge - origin) * fraction * damage
			if timber:
				span *= Vector3(0.32, 1.7, 0.32)
			rim.append(edge)
			core.append(origin + span - n * depth * (0.56 if steel else 0.21))
	var pit := origin - n * depth
	for i in range(rim.size()):
		var j := (i + 1) % rim.size()
		var shade := 0.84 if steel else (0.34 + 0.16 * (i % 3))
		_triangle(pit, core[i], core[j], shade)
		var gap := 0.0 if steel or (i % 2 == 0 and not glass) else 0.32 * damage
		var lip := core[i].lerp(core[j], gap)
		if gap > 0.0:
			_triangle(core[i], rim[i], lip, 0.12 if not glass else 1.7)
		_triangle(lip, rim[i], rim[j], 1.0)
		_triangle(lip, rim[j], core[j], 0.98 if steel else 0.87)
