extends "res://src/geometry.gd"
## A single textured surface per block. The same illustrated tile supplies
## the blossoms of both tree species, with the leaves recolored in the shader.
static var surface: ShaderMaterial
var tex := PackedVector2Array()

func panel(center: Vector3,rot: Basis,w: float,h: float,uv: Rect2) -> void:
	var n := vertices.size()
	var right := rot.x*w*.5
	var up := rot.y*h*.5
	vertices.append_array(PackedVector3Array([center-right+up,center+right+up,center+right-up,center-right-up]))
	tex.append_array(PackedVector2Array([uv.position,Vector2(uv.end.x,uv.position.y),uv.end,Vector2(uv.position.x,uv.end.y)]))
	indices.append_array(PackedInt32Array([n,n+1,n+2,n,n+2,n+3]))
	for i in 4:
		colors.append(Color.WHITE)
		normals.append(rot.z)

func elevation(wall: Vector3,rot: Basis,width: float,floors: int,store: bool,variant: int) -> void:
	var panels := maxi(2,roundi((width-.93)/3.38))
	var span := (width-.93)/panels
	for i in panels:
		var offset := (i-panels*.5+.5)*span
		var foot := wall+rot*Vector3(offset,0,.139)
		var style := variant%2
		if not store or absf(offset)>.9:
			panel(foot+Vector3.UP*1.677,rot,span-.046,2.48,Rect2(.51,.012+.5*style,.481,.475))
		for j in range(1,mini(5,floors)):
			var v := .012+.25*((j+variant)%2)
			var u := .004+.25*((i+variant)%2)
			panel(foot+Vector3.UP*(1.65+3.5*j),rot,span-.038,3.15,Rect2(u,v,.241,.229))

func cluster(at: Vector3,size: Vector3,tone: Color,id: int) -> void:
	var key := -9 if size.x>2. else -6
	var shape := primitive(key)
	var rot := Basis(Vector3.UP,id*2.53)*Basis(Vector3.BACK,.18*sin(id))
	stamp(key,at,size,tone,rot)
	var uv: PackedVector2Array = shape[Mesh.ARRAY_TEX_UV]
	var start := vertices.size()-uv.size()
	for i in uv.size():
		var t := uv[i]
		var n := normals[i+start]
		var jitter := 1.+.095*sin(n.x*10.+n.z*8.)*cos(n.y*11.+id)
		vertices[i+start] = at+(vertices[i+start]-at)*jitter
		tex.append(Vector2(.012+t.x*.474,.52+t.y*.459))

func crown(p: Vector3,k: float,pink: bool) -> void:
	var tint := Color.RED if pink else Color.GREEN
	for i in 7:
		var a := i*TAU/7.
		var d := Vector3(cos(a),0,sin(a))
		var pos := p+(d*1.22+Vector3.UP*(3.93+.29*cos(i*3.1)))*k
		cluster(pos,Vector3(3.41,2.31,3.02)*k,tint,i)
		cluster(pos+(d*1.03+Vector3.UP*(.62*sin(i*2.3)))*k,Vector3(1.68,1.36,1.64)*k,tint,i+6)
	cluster(p+Vector3.UP*5.*k,Vector3(4.34,2.85,4.27)*k,tint,2)

func upload(parent: Node3D,distance: float) -> void:
	if vertices.is_empty():
		return
	if not surface:
		surface = ShaderMaterial.new()
		surface.shader = preload("res://src/seaside.gdshader")
		surface.set_shader_parameter("town",preload("res://art/seaside.png"))
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = vertices
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_COLOR] = colors
	arrays[Mesh.ARRAY_TEX_UV] = tex
	arrays[Mesh.ARRAY_INDEX] = indices
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	mesh.surface_set_material(0,surface)
	var node := MeshInstance3D.new()
	node.mesh = mesh
	node.visibility_range_end = distance
	parent.add_child(node)
