extends RefCounted
## Batch solid shapes into one indexed mesh per city block or animated part.
## Reuse primitive vertex arrays and keep colors in vertex data.

static var shapes := {}
static var paints := {}
var vertices := PackedVector3Array()
var normals := PackedVector3Array()
var colors := PackedColorArray()
var indices := PackedInt32Array()

static func primitive(key: int) -> Array:
	if shapes.has(key):
		return shapes[key]
	var mesh: PrimitiveMesh
	if key == 0:
		mesh = BoxMesh.new()
	elif key < 0:
		var globe := SphereMesh.new()
		globe.radial_segments = -key
		globe.rings = maxi(3, -key / 2)
		mesh = globe
	else:
		var tube := CylinderMesh.new()
		tube.radial_segments = key % 100
		tube.rings = 0
		tube.top_radius = 0.0 if key >= 100 else 0.5
		mesh = tube
	shapes[key] = mesh.get_mesh_arrays()
	return shapes[key]

func stamp(key: int, p: Vector3, size: Vector3, paint: Color, rot: Basis) -> void:
	var data := primitive(key)
	var offset := vertices.size()
	var points: PackedVector3Array = Transform3D(rot.scaled_local(size), p) * data[Mesh.ARRAY_VERTEX]
	vertices.append_array(points)
	normals.append_array(Transform3D(rot, Vector3.ZERO) * data[Mesh.ARRAY_NORMAL])
	var tints := PackedColorArray()
	tints.resize(points.size())
	tints.fill(paint)
	colors.append_array(tints)
	var elements: PackedInt32Array = data[Mesh.ARRAY_INDEX].duplicate()
	for i in elements.size():
		elements[i] += offset
	indices.append_array(elements)

func box(p: Vector3, size: Vector3, paint: Color, rot := Basis.IDENTITY) -> void:
	stamp(0, p, size, paint, rot)

func oval(p: Vector3, size: Vector3, paint: Color, rot := Basis.IDENTITY, sides := 8) -> void:
	stamp(-sides, p, size, paint, rot)

func tube(p: Vector3, diameter: float, height: float, paint: Color, sides := 10, rot := Basis.IDENTITY) -> void:
	stamp(sides, p, Vector3(diameter, height * 0.5, diameter), paint, rot)

func cone(p: Vector3, diameter: float, height: float, paint: Color, sides := 8, rot := Basis.IDENTITY) -> void:
	stamp(100 + sides, p, Vector3(diameter, height * 0.5, diameter), paint, rot)

func beam(a: Vector3, b: Vector3, width: float, paint: Color, sides := 6) -> void:
	var angle := Basis(Quaternion(Vector3.UP, (b - a).normalized()))
	tube((a + b) / 2, width, a.distance_to(b), paint, sides, angle)

func ring(center: Vector3, radius: float, width: float, paint: Color, sides := 24, rot := Basis.IDENTITY) -> void:
	for i in sides:
		var a := TAU * i / sides
		var b := a + TAU / sides
		beam(center + rot * Vector3(cos(a), 0, sin(a)) * radius,
			center + rot * Vector3(cos(b), 0, sin(b)) * radius, width, paint)

# Extrude a convex silhouette given in forward/up space, for the first person model.
func profile(x: float, thickness: float, points: PackedVector2Array, paint: Color) -> void:
	var left := PackedVector3Array()
	var right := PackedVector3Array()
	for p in points:
		left.append(Vector3(x - thickness * .5, p.y, -p.x))
		right.append(Vector3(x + thickness * .5, p.y, -p.x))
	for i in range(1, points.size() - 1):
		triangle(left[0], left[i], left[i + 1], paint)
		triangle(right[0], right[i + 1], right[i], paint)
	for i in points.size():
		var j := (i + 1) % points.size()
		triangle(left[i], right[i], right[j], paint)
		triangle(left[i], right[j], left[j], paint)

func triangle(a: Vector3, b: Vector3, c: Vector3, paint: Color) -> void:
	var start := vertices.size()
	var normal := (c - a).cross(b - a).normalized()
	vertices.append_array(PackedVector3Array([a, b, c]))
	for i in 3:
		normals.append(normal)
		colors.append(paint)
		indices.append(start + i)

func bake(unlit := false) -> ArrayMesh:
	var result := ArrayMesh.new()
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = vertices
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_COLOR] = colors
	arrays[Mesh.ARRAY_INDEX] = indices
	result.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	if not paints.has(unlit):
		var material := StandardMaterial3D.new()
		material.vertex_color_use_as_albedo = true
		material.vertex_color_is_srgb = true
		material.roughness = 1.0
		material.specular_mode = BaseMaterial3D.SPECULAR_DISABLED
		if unlit:
			material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		paints[unlit] = material
	result.surface_set_material(0, paints[unlit])
	return result

func attach(parent: Node3D, title: String, unlit := false) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	node.name = title
	node.mesh = bake(unlit)
	parent.add_child(node)
	if unlit:
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return node
