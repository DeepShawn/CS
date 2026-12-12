extends Node3D
## Inspect the same models displayed in matches, with a local presentation camera.
const P = preload("res://src/projectors.gd")
const Models = preload("res://src/models.gd")
var camera := Camera3D.new()
var backdrop := ShaderMaterial.new()
var pivot := Node3D.new()
var display: Node3D
var actors := []
var slot := 2
var spun := Vector2.ZERO
var closeup := false
var elapsed := 0.
var entry := 0.
var accent: Color

func _ready() -> void:
	camera.fov = 24.
	camera.near = .03
	add_child(camera)
	add_child(pivot)
	var sky := MeshInstance3D.new()
	var plane := QuadMesh.new()
	plane.size = Vector2(2,2)
	sky.mesh = plane
	backdrop.shader = preload("res://src/studio.gdshader")
	sky.material_override = backdrop
	sky.position.z = -9.
	camera.add_child(sky)
	select(slot)

func select(index: int) -> void:
	if display:
		display.queue_free()
	actors.clear()
	slot = index
	spun = Vector2.ZERO
	entry = .0
	closeup = false
	if slot < 4:
		var prop := MeshInstance3D.new()
		prop.mesh = P.model(slot,false)
		prop.position = -prop.mesh.get_aabb().get_center()
		accent = P.PALETTE[slot]
		display = prop
	else:
		display = Node3D.new()
		actors = Models.runner(display,slot-4)
		accent = Models.TEAL if slot==4 else Models.ORANGE
	backdrop.set_shader_parameter("accent",accent)
	pivot.add_child(display)
	_process(0.)

func turn(delta: Vector2) -> void:
	spun.x = wrapf(spun.x+delta.x*.008,-PI,PI)
	spun.y = clampf(spun.y+delta.y*.006,-1.18,1.18)

func _process(delta: float) -> void:
	elapsed += delta
	entry = minf(1.,entry+delta*3.9)
	var arrive := pow(1.-entry,3.)
	var ratio := get_viewport().get_visible_rect().size.aspect()
	var height := maxf(.827,1.65/ratio)
	var breath := sin(elapsed*1.65)
	var rot := Basis(Vector3.RIGHT,spun.y)
	var offset := 0.
	if slot >= 4:
		height = 1.52 if not closeup else 2.97
		display.position = Vector3(0,-1.35 if not closeup else -1.,0)
		rot *= Basis(Vector3.UP,PI+.48+spun.x-.42*arrive)
		Models.animate(actors,elapsed*2.,.0,-.32+breath*.012,.0,slot-2)
		actors[6].rotation = Vector3(-.023+breath*.018,-.215+.044*sin(elapsed),breath*.041-.02)
		actors[7].rotation.x = -.062*breath
		offset = .094
	else:
		height *= [1.,1.,1.03,1.116][slot]*(.71 if closeup else 1.)
		rot = Basis(Vector3.BACK,-.127+breath*.017) * rot * Basis(Vector3.UP,1.39+spun.x-.66*arrive)
	pivot.basis = rot
	pivot.position = Vector3(offset,((-.026 if slot>=4 else .025)+breath*.009)*height,0.)
	camera.position = Vector3(0,0,height*(1.+.086*arrive)/(2.*tan(deg_to_rad(camera.fov*.5))))
