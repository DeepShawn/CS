extends "res://src/geometry.gd"
## Build hard-surface panels, sculpted volumes and layered printed surfaces.
## All dimensions are in the model's local coordinate system.
var skins := {}
var paper := PackedVector3Array()
var coords := PackedVector2Array()

func face(a: Vector3,b: Vector3,c: Vector3,d: Vector3,paint: Color, out: Vector3) -> void:
	if (c-a).cross(b-a).dot(out) >= 0.0:
		triangle(a,b,c,paint)
		triangle(a,c,d,paint)
	else:
		triangle(a,d,c,paint)
		triangle(a,c,b,paint)

func join(a: PackedVector3Array,b: PackedVector3Array, paint: Color, center: Vector3, close := true) -> void:
	for i in range(a.size() if close else a.size()-1):
		var j := (i+1)%a.size()
		face(a[i],a[j],b[j],b[i],paint,(a[i]+a[j]+b[j]+b[i])*.25-center)

# Chamfer a panel extruded normal to X. Input coordinates are forward and up.
func plate(x: float,depth: float,points: PackedVector2Array,col: Color, bevel := .003,edge := Color.TRANSPARENT) -> void:
	var center := Vector2.ZERO
	for p in points:
		center += p
	center /= points.size()
	var rim := minf(depth*.48,bevel)
	var sides := PackedVector3Array()
	var inner := PackedVector3Array()
	var lid := PackedVector2Array()
	var lo := x-depth*.5
	var hi := x+depth*.5
	for i in points.size():
		var p := points[i]
		var l := (points[i-1]-p).normalized()
		var r := (points[(i+1)%points.size()]-p).normalized()
		var corner := (l+r).normalized()
		var nudge := rim / maxf(.37,absf(l.cross(corner)))
		var inside := p + corner*nudge
		sides.append(Vector3(lo+rim,p.y,-p.x))
		inner.append(Vector3(lo,inside.y,-inside.x))
		lid.append(inside)
	var reflected := sides.duplicate()
	var back := inner.duplicate()
	for i in sides.size():
		reflected[i].x = hi-rim
		back[i].x = hi
	var center3 := Vector3(x,center.y,-center.x)
	join(sides,reflected,col.darkened(.18),center3)
	var highlight := edge if edge.a>0.0 else col.lightened(.23)
	join(sides,inner,highlight,center3)
	join(reflected,back,highlight,center3)
	var tris := Geometry2D.triangulate_polygon(lid)
	for i in range(0,tris.size(),3):
		var a := tris[i]
		var b := tris[i+1]
		var c := tris[i+2]
		triangle(inner[a],inner[b],inner[c],col)
		triangle(back[a],back[c],back[b],col)

# A chamfered rectangle in local forward/up space, optionally swept sideways.
func patch(x: float, thick: float, u: float, v: float, w: float, h: float, tint: Color, corner := .006, skew := 0.0, bevel := .002) -> void:
	var s := minf(corner,minf(w,h)*.42)
	var pts := PackedVector2Array([
		Vector2(s,0),Vector2(w-s,0),Vector2(w,s),Vector2(w,h-s),
		Vector2(w-s,h),Vector2(s,h),Vector2(0,h-s),Vector2(0,s)])
	for i in pts.size():
		pts[i].x += u + (pts[i].y/h-.5)*skew
		pts[i].y += v
	plate(x,thick,pts,tint,minf(bevel,s*.65))

func shell(a: float,b: float,w: float,h: float,y: float,tint: Color,corner := .018,bevel := .005) -> void:
	patch(0,w,a,y-h*.5,b-a,h,tint,corner,0,bevel)

# A series of elliptical loops about the Y axis. (center_y, radius_x, radius_z, z)
func loft(rows: Array, col: Color, sides := 14, dx := 0.0, spin := 0.0) -> void:
	var prev := PackedVector3Array()
	var last := Vector3.ZERO
	for i in rows.size():
		var r: Array = rows[i]
		var center := Vector3(dx,r[0],r[3])
		var ring_points := PackedVector3Array()
		for j in sides:
			var angle := j * TAU / sides + spin
			ring_points.append(center+Vector3(r[1]*sin(angle),0,-r[2]*cos(angle)))
		if i > 0:
			join(prev,ring_points,col,(center+last)*.5)
		if i == 0 or i == rows.size()-1:
			var up: bool = (i==0)==(rows[1][0]<rows[0][0])
			for j in sides:
				if up:
					triangle(center,ring_points[j-1],ring_points[j],col)
				else:
					triangle(center,ring_points[j],ring_points[j-1],col)
		last = center
		prev = ring_points

# Flat or curved artwork with explicit UVs. One material per atlas.
func print_quad(a: Vector3,b: Vector3,c: Vector3,d: Vector3,uv: Rect2) -> void:
	paper.append_array(PackedVector3Array([a,b,c,a,c,d]))
	var h := Vector2(uv.size.x,0)
	var v := Vector2(0,uv.size.y)
	coords.append_array(PackedVector2Array([uv.position,uv.position+h,uv.end,uv.position,uv.end,uv.position+v]))

func print_mesh() -> void:
	if paper.is_empty():
		return
	var data := []
	data.resize(Mesh.ARRAY_MAX)
	data[Mesh.ARRAY_VERTEX] = paper
	data[Mesh.ARRAY_TEX_UV] = coords
	var normals_uv := PackedVector3Array()
	normals_uv.resize(paper.size())
	normals_uv.fill(Vector3.LEFT)
	data[Mesh.ARRAY_NORMAL] = normals_uv
	skins[skins.size()] = data
	paper = PackedVector3Array()
	coords = PackedVector2Array()

func finish(material: Material, art: Array = []) -> ArrayMesh:
	var mesh := bake()
	mesh.surface_set_material(0,material)
	print_mesh()
	for i in skins:
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,skins[i])
		mesh.surface_set_material(i+1,art[i])
	return mesh
