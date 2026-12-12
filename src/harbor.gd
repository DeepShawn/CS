extends Node3D
## Static world. The same footprints drive collision, route planning and the map.
const Geo = preload("res://src/geometry.gd")
const Streets = preload("res://src/streets.gd")
var district := Streets.new()
const EXTENT := 320.0
const SITES := [Vector3(-30, 0, -15), Vector3(30, 0, -15)]
const LANDMARKS := {
	"星轮乐园": Vector3(44, 0, -87),
	"北岬灯塔": Vector3(-44, 0, -284),
	"落樱庭": Vector3(-211, 0, -152),
	"风车原": Vector3(-259, 0, 141),
	"南港码头": Vector3(86, 0, 284),
	"潮汐站": Vector3(224, 0, 56)
}
const BLUE = Color("2585cb")
const GLASS = Color("3275a6")
const INK = Color("203e61")
const LIGHT = Color("fffcf1")
const TEAL = Color("04d6da")
const CORAL = Color("ff6232")
const GOLD = Color("ffba32")
const WALLS = [Color("fffbef"), Color("e9f5fc"), Color("fff0cd"), Color("c5e4f3")]
const ACCENTS = [Color("00aeb7"), Color("1979be"), Color("ff7336"), Color("ffb134"), Color("df5771")]
const STORES = ["AOI   /   07", "SORA", "KAI • CAFE", "NAMI", "H O S H I", "PORT +"]
var nav := AStarGrid2D.new()
var solids: Array[Rect2] = []
var pads: Array[Vector3] = []
var rng := RandomNumberGenerator.new()
var sun: DirectionalLight3D
var geo = Geo.new()
var body: StaticBody3D
var wheels: Array[Node3D] = []
var daytime: float = 0
var visuals := true

func create(high_quality: bool) -> void:
	visuals = DisplayServer.get_name() != "headless"
	rng.seed = 47198
	nav.region = Rect2i(-112, -112, 225, 225)
	nav.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	nav.update()
	body = StaticBody3D.new()
	add_child(body)
	if visuals:
		weather(high_quality)
		petals()
	obstacle(Vector3(0, -.5, 0), Vector3(640, 1, 640), false)
	geo.box(Vector3(0, -.55, 0), Vector3(640, 1, 640), Color("8fd883"))
	geo.box(Vector3(0, -.242, 0), Vector3(182, .45, 182), Color("dae2eb"))
	for i in [-1, 1]:
		for a in [0, 1]:
			var rot := Basis(Vector3.UP, a * PI/2)
			var edge: Vector3 = rot * Vector3(0, .45, 319 * i)
			geo.box(edge, Vector3(638, .95, 1), LIGHT, rot)
			geo.box(edge + Vector3.UP * .51, Vector3(638, .12, 1.05), BLUE, rot)
			obstacle(edge, (rot * Vector3(638, 20, 1)).abs(), false)
			geo.box(rot * Vector3(0, -.1, 311*i), Vector3(622, .22, 15), Color("fce4b4"), rot)
	for i in range(-2, 3):
		road(30.0 * i, false, 600 if i == 0 else 179)
	for i in range(-3, 3):
		road(30.0 * i + 15, true, 600 if i == 1 else 179)
	flush("Roads", 0)
	for x in [-75, -45, -15, 15, 45, 75]:
		for z in [-60, -30, 0, 30, 60]:
			block(x, z)
			flush("Block", 210)
	center()
	promenade()
	outskirts()

func weather(high_quality: bool) -> void:
	var env := Environment.new()
	var sky := Sky.new()
	var sky_material := PanoramaSkyMaterial.new()
	sky_material.panorama = preload("res://art/sky.png")
	sky.sky_material = sky_material
	env.background_mode = Environment.BG_SKY
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("bccffb")
	env.ambient_light_energy = .48
	env.reflected_light_source = Environment.REFLECTION_SOURCE_DISABLED
	env.fog_enabled = true
	env.fog_light_color = Color("97d2ff")
	env.fog_sky_affect = 0
	env.fog_density = .0024
	var world := WorldEnvironment.new()
	world.environment = env
	add_child(world)
	sun = DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-51, -32, 0)
	sun.light_color = Color("fff5df")
	sun.light_energy = .49
	sun.shadow_enabled = high_quality
	sun.shadow_bias = .16
	sun.shadow_normal_bias = 1.3
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
	sun.directional_shadow_max_distance = 78
	add_child(sun)
	var ocean := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = Vector2(2500,2500)
	ocean.mesh = plane
	ocean.position.y = -2.1
	var sea := ShaderMaterial.new()
	sea.shader = preload("res://src/sea.gdshader")
	ocean.material_override = sea
	ocean.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(ocean)

func flush(title: String, distance: float) -> MeshInstance3D:
	var mesh: MeshInstance3D
	if visuals and not district.vertices.is_empty():
		district.upload(self,distance)
		district = Streets.new()
	if visuals and geo.vertices.size() > 0:
		mesh = geo.attach(self, title)
		mesh.visibility_range_end = distance
	geo = Geo.new()
	return mesh

func obstacle(pos: Vector3, size: Vector3, mark := true) -> void:
	var shape := BoxShape3D.new()
	shape.size = size
	var collider := CollisionShape3D.new()
	collider.shape = shape
	collider.position = pos
	body.add_child(collider)
	if mark:
		var half := Vector2(size.x, size.z) / 2.0
		var bounds := Rect2(Vector2(pos.x, pos.z) - half, half * 2)
		solids.append(bounds)
		var buffer := bounds.grow(.62)
		var lo := Vector2i(buffer.position.ceil())
		var hi := Vector2i(buffer.end.floor())
		if nav.region.intersects(Rect2i(lo, hi-lo+Vector2i.ONE)):
			nav.fill_solid_region(Rect2i(lo, hi-lo+Vector2i.ONE).intersection(nav.region))

func solid(pos: Vector3, size: Vector3, paint: Color) -> void:
	geo.box(pos, size, paint)
	obstacle(pos, size)

func nearest_free(point: Vector3) -> Vector2i:
	var cell := Vector2i(roundi(point.x), roundi(point.z)).clamp(nav.region.position, nav.region.end - Vector2i.ONE)
	if not nav.is_point_solid(cell):
		return cell
	for r in range(1, 18):
		for x in range(-r, r + 1):
			for signum in [1, -1]:
				for d in [Vector2i(x, signum*r), Vector2i(signum*r, x)]:
					var next: Vector2i = cell + d
					if nav.is_in_boundsv(next) and not nav.is_point_solid(next):
						return next
	return Vector2i(0, 45)

func route(start: Vector3, goal: Vector3) -> PackedVector2Array:
	return nav.get_point_path(nearest_free(start), nearest_free(goal))

func label(at: Vector3, title: String, size: float, yaw := 0.0, paint := LIGHT) -> void:
	if not visuals:
		return
	var text := Label3D.new()
	text.position = at
	text.rotation.y = yaw
	text.text = title
	text.font_size = 56
	text.outline_size = 0
	text.pixel_size = size/54.0
	text.modulate = paint
	text.visibility_range_end = 93
	add_child(text)

func road(offset: float, across: bool, length: int) -> void:
	var r := Basis(Vector3.UP, PI/2 if across else 0.0)
	var c := Vector3(0, 0, offset) if across else Vector3(offset, 0, 0)
	c.y = .002 if across else .023
	geo.box(c, Vector3(10, .006, length), Color("72869f"), r)
	for i in [-1,1]:
		geo.box(c + r * Vector3(5.8*i, -.012, 0), Vector3(1.6, .015, length), Color("eee9d9"), r)
		geo.box(c + r * Vector3(4.6*i, .006, 0), Vector3(.16, .006, length), LIGHT, r)
	for z in range(-length/2 + 2, length/2, 6):
		geo.box(c + r * Vector3(0, .011, z), Vector3(.14, .009, 3.2), GOLD, r)
	# Raised curb and regularly spaced catch basins break up the road edge.
	for side in [-1,1]:
		geo.box(c+r*Vector3(5.08*side,-.012,0),Vector3(.14,.061,length),Color("abbfd2"),r)
		for z in range(-65,66,30):
			geo.box(c+r*Vector3(4.9*side,.012,z),Vector3(.19,.009,.8),INK,r)
			for j in 5:
				geo.box(c+r*Vector3(4.9*side,.019,z-.29+.144*j),Vector3(.2,.004,.045),Color("96afc0"),r)
	if not across:
		for crossing in [-51,-21,9,39]:
			for x in range(-4, 5):
				geo.box(Vector3(offset + x, .055, crossing), Vector3(.52, .009, 1.95), LIGHT)

func block(x: int, z: int) -> void:
	var c := Vector3(x, 0, z)
	var sx := signi(x)
	var accent: Color = ACCENTS[rng.randi_range(0, 4)]
	var floors := rng.randi_range(2, 4) if abs(x) < 60 else rng.randi_range(4, 8)
	if abs(x) == 15 and z == 60:
		floors = 2
	var wide := rng.randf_range(13, 16)
	var deep := rng.randf_range(12, 16)
	if z == 0 or (z == -30 and abs(x) == 45):
		# Arcade, with a walkable passage through the middle of the building.
		for side in [-1, 1]:
			building(c+Vector3(side*5.4,0,0), 6.4, deep, 2, accent, side == sx)
		var span := c + Vector3.UP*6
		geo.box(span, Vector3(4.4, 3, deep), LIGHT)
		obstacle(span, Vector3(4.4, 3, deep), false)
		geo.box(span+Vector3.UP*1.45, Vector3(4.4, .3, deep+.4), accent)
	else:
		building(c, wide, deep, floors, accent, true)
	if abs(x) != 75:
		for dir in [-1,1]:
			var p: Vector3 = c + Vector3(-sx*8.9, 0, dir*8.9)
			if dir == 1:
				tree(p, (x + z) % 3 == 0 or z == 30, .9)
			else:
				lamp(p)
	if z in [0, 30, -30] and abs(x) == 45:
		pad(c + Vector3(-sx*10, 0, 0))

func building(base: Vector3, w: float, d: float, floors: int, accent: Color, shop: bool) -> void:
	var height := floors * 3.5 + .25
	var color: Color = WALLS[rng.randi_range(0,3)]
	solid(base+Vector3.UP*height*.5, Vector3(w, height, d), color)
	geo.box(base+Vector3.UP*(height-.3), Vector3(w+.38, .46, d+.38), accent)
	geo.box(base+Vector3.UP*(height+.03), Vector3(w+.54, .22, d+.54), LIGHT)
	for side in 4:
		var r := Basis(Vector3.UP, side*PI/2.0)
		var width := w if side%2 == 0 else d
		var depth := d if side%2 == 0 else w
		var wall := base + r * Vector3(0, 0, depth*.5)
		var storefront := shop and (side % 2 == 0 or side == (3 if base.x > 0 else 1))
		if visuals:
			district.elevation(wall,r,width,floors,storefront,absi(roundi(base.x/30.+base.z/30.)+side))
		geo.box(wall + Vector3.UP*.24, Vector3(width, .44, .21), INK, r)
		for level in floors:
			var band := wall + Vector3.UP*(1.76+level*3.5)
			var glass: Color = Color("215181") if level == 0 else GLASS
			geo.box(band, Vector3(width-1, 2.13, .09), glass, r)
			geo.box(band + r*Vector3(0, .53, .051), Vector3(width-1, .96, .02), Color("61bde4"), r)
			geo.box(band + r*Vector3(0, -.98, .09), Vector3(width-.8, .15, .23), LIGHT, r)
			if level > 3:
				continue
			if level>0:
				geo.box(band+r*Vector3(0,-1.64,.18),Vector3(width-.25,.152,.43),color,r)
				geo.box(band+r*Vector3(0,-1.73,.31),Vector3(width-.25,.046,.16),accent,r)
			var count := maxi(2,roundi((width-.93)/3.38))
			for v in range(1, count):
				geo.box(band + r*Vector3((float(v)/count-.5)*(width-.93), 0, .147), Vector3(.081, 2.56, .072), color, r)
		if not shop:
			continue
		if storefront:
			var awning := wall + r * Vector3(0, 3.2, .65)
			geo.box(awning, Vector3(width-.6, .25, 1.45), accent, r * Basis(Vector3.RIGHT,.2))
			geo.box(awning+r*Vector3(0,-.25,.69), Vector3(width-.6, .25, .13), accent, r)
			for t in range(0, int(width)-1, 2):
				geo.box(awning+r*Vector3(t-width*.5+1.05,-.25,.70), Vector3(.56,.26,.15), LIGHT, r)
			var sign_center := wall + r * Vector3(0, 3.93, .2)
			geo.box(sign_center, Vector3(minf(6.0, width-.3), 1.25, .36), INK, r)
			label(sign_center+r*Vector3(0,0,.2), STORES[rng.randi_range(0,5)], .71, side*PI/2.0)
			geo.box(wall+r*Vector3(0, 1.34, .09), Vector3(2.1, 2.68, .15), INK, r)
			for k in [-1,1]:
				geo.box(wall+r*Vector3(.48*k, 1.36, .18), Vector3(.86, 2.42, .04), Color("459ac1"), r)
				geo.box(wall+r*Vector3(.48*k, 1.32, .211),Vector3(.86,.17,.021),LIGHT,r)
				geo.box(wall+r*Vector3(.148*k, 1.18, .24),Vector3(.061,.48,.055),INK,r)
				geo.tube(wall+r*Vector3(.346*width*k,2.88,.58),.19,.25,GOLD,8)
				geo.oval(wall+r*Vector3(.346*width*k,2.74,.58),Vector3(.28,.22,.28),Color("ffe385"))
	if w >= 8:
		geo.box(base+Vector3(1,height+.72,1), Vector3(4, 1.4, 3), Color("b4cce0"))
		obstacle(base+Vector3(1,height+.72,1), Vector3(4,1.4,3), false)
		geo.tube(base+Vector3(-3,height+1.52,-2), .13, 3.2, INK)
		geo.box(base+Vector3(-2.32,height+2.5,-2), Vector3(1.35,.92,.1), accent)

func tree(p: Vector3, pink: bool, scale_factor: float) -> void:
	var k := scale_factor
	geo.tube(p+Vector3.UP*.22, 2.1*k, .44, LIGHT, 8)
	geo.tube(p+Vector3.UP*.42, 1.8*k, .09, Color("75bc79"), 8)
	obstacle(p+Vector3.UP*1.6, Vector3(1.36*k, 3.2, 1.36*k))
	var wood := Color("754c53")
	geo.tube(p+Vector3.UP*1.9*k, .49*k, 3.8*k, wood, 7)
	if visuals:
		district.crown(p,k,pink)
	for i in 6:
		var a := i * TAU / 6
		var to := Vector3(cos(a)*1.25, 3.85 + .39 * (i%2), sin(a)*1.25)
		geo.beam(p+Vector3.UP*1.8*k, p+to*k, .2*k, wood)
		geo.beam(p+to*k*.74,p+Vector3(to.x*1.74,3.42,to.z*1.74)*k,.093*k,wood)

func lamp(p: Vector3) -> void:
	geo.tube(p+Vector3.UP*2.8,.14,5.6,INK,6)
	geo.box(p+Vector3(0,5.5,0), Vector3(1.6,.17,.53), INK)
	geo.box(p+Vector3(0,5.4,0), Vector3(1.44,.12,.41), LIGHT)
	geo.box(p+Vector3(.48,3.8,0), Vector3(.82,2,.08), CORAL)
	geo.box(p+Vector3(.48,3.58,0), Vector3(.55,.2,.1), LIGHT,Basis(Vector3.BACK,.5))

func pad(p: Vector3) -> void:
	pads.append(p)
	geo.tube(p+Vector3.UP*.09, 2.5, .15, INK)
	geo.tube(p+Vector3.UP*.17, 2.3, .05, TEAL)
	geo.tube(p+Vector3.UP*.2, 2, .05, BLUE)
	for i in [-1,1]:
		geo.box(p+Vector3(.27*i,.25,0),Vector3(.22,.06,.88),LIGHT,Basis(Vector3.UP, .8*i))

func crate(p: Vector3, paint: Color, tall := false) -> void:
	var h := 2.45 if tall else 1.23
	solid(p+Vector3.UP*h*.5, Vector3(2.45,h,2.45), INK)
	for i in 4:
		var r := Basis(Vector3.UP, i*PI/2)
		geo.box(p+r*Vector3(0,h*.5,1.23),Vector3(2.17,h-.23,.04),paint,r)
		geo.box(p+r*Vector3(.64,h*.66,1.26),Vector3(.55,.17,.055),LIGHT,r)
		for s in [-1,1]:
			geo.box(p+r*Vector3(.85*s,h*.5,1.27),Vector3(.08,h,.07),INK,r)
	geo.box(p+Vector3.UP*h,Vector3(2.26,.08,2.26),paint)

func center() -> void:
	for i in 2:
		var site: Vector3 = SITES[i]
		var accent: Color = GOLD if i == 0 else TEAL
		geo.tube(site+Vector3.UP*.052,10,.02,accent,36)
		geo.tube(site+Vector3.UP*.064,9.65,.012,INK,36)
		geo.tube(site+Vector3.UP*.076,9.25,.012,Color("627589"),36)
		geo.tube(site+Vector3.UP*.09,2.2,.018,LIGHT,12)
		geo.tube(site+Vector3.UP*.105,1.9,.018,accent,12)
		for side in [-1,1]:
			var column := site+Vector3(4.9*side, 0, 2.9*side)
			solid(column+Vector3.UP*2.2,Vector3(1.74,4.4,1.74),INK)
			geo.box(column+Vector3.UP*4.33,Vector3(1.81,.25,1.81),accent)
			for j in 4:
				var r := Basis(Vector3.UP, j*PI/2)
				label(column+r*Vector3(0,3.12,.89), "AB"[i], 1.83, j*PI/2, accent)
			crate(site+Vector3(3.5*side,0,-2.6*side),accent,side == 1)
	for side in [-1,1]:
		for z in [8, 33, -33]:
			crate(Vector3(side*32,0,z), CORAL if z > 0 else TEAL, true)
			crate(Vector3(side*29.2,0,z+1), LIGHT)
		crate(Vector3(side*13,0,15), BLUE, true)
		crate(Vector3(side*17,0,-15), CORAL)
		crate(Vector3(3*side,0,23*side),TEAL,true)
		crate(Vector3(3*side,0,20*side),LIGHT)
		for z in [-36, 36]:
			var p := Vector3(side*5.65,0,z)
			geo.box(p+Vector3.UP*3.8,Vector3(.65,7.6,.69),INK)
			obstacle(p+Vector3.UP*3.8,Vector3(.65,7.6,.69))
			geo.box(p+Vector3.UP*2,Vector3(.69,2.8,.72),CORAL)
	for z in [-36,36]:
		geo.box(Vector3(0,7.5,z),Vector3(12.65,2.3,.83),LIGHT)
		geo.box(Vector3(0,7.45,z),Vector3(12.45,1.94,.91),INK)
		obstacle(Vector3(0,7.5,z),Vector3(12.65,2.3,.91),false)
		for angle in [0.0, PI]:
			label(Vector3(0,7.57,z+.48*cos(angle)), "◀  A     /     PORT  07     /     B  ▶" if angle == 0 else "◀  B     /     PORT  07     /     A  ▶", .83, angle)
		for side in [-1,1]:
			geo.box(Vector3(side*5.5,7.45,z),Vector3(1,1.94,.95),CORAL if side == -1 else TEAL)
	geo.tube(Vector3(0,.58,0), 6.5, 1.17, LIGHT, 12)
	geo.tube(Vector3(0,1.1,0), 6.7, .24, BLUE, 12)
	geo.tube(Vector3(0,1.22,0), 6.14, .1, TEAL, 12)
	obstacle(Vector3(0,.6,0),Vector3(5.85,1.25,5.85))
	geo.tube(Vector3(0,2,0), 1.65, 2.4, INK, 8)
	obstacle(Vector3(0,2.6,0),Vector3(1.55,3,1.55))
	for i in [0,1]:
		geo.ring(Vector3(0,4.93,0),2.5,.25,TEAL if i else GOLD,24,Basis(Vector3.BACK,1.15)*Basis(Vector3.RIGHT,1.6*i))
	geo.oval(Vector3(0,4.93,0),Vector3.ONE*2.2,CORAL)
	flush("Concourse", 245)

func outskirts() -> void:
	ferris()
	var tower: Vector3 = LANDMARKS["北岬灯塔"] + Vector3(0,0,-9)
	for level in 6:
		geo.tube(tower + Vector3.UP*(2.5+level*5),9-level*.64,5,LIGHT if level%2==0 else CORAL,16)
	geo.tube(tower+Vector3.UP*30,8.5,.9,INK,16)
	geo.tube(tower+Vector3.UP*32,5,3.7,GOLD,16)
	geo.cone(tower+Vector3.UP*35.4,8,4,CORAL,16)
	obstacle(tower+Vector3.UP*16,Vector3(8,32,8))
	flush("Cape", 0)
	for i in 4:
		var base: Vector3 = LANDMARKS["风车原"] + Vector3((i-2)*24,0,-16 + (i%2)*44)
		geo.tube(base+Vector3.UP*12,1.5,24,LIGHT)
		obstacle(base+Vector3.UP*12,Vector3(1.5,24,1.5))
		flush("WindTower", 0)
		var rot := Basis(Vector3.BACK,i*.93)
		geo.oval(Vector3.ZERO,Vector3(2.3,2.3,3.3),BLUE)
		for j in 3:
			geo.box(rot*Vector3.UP*6,Vector3(1,12,.5), LIGHT, rot)
			geo.box(rot*Vector3.UP*11,Vector3(1.1,1.9,.55),CORAL,rot)
			rot = rot.rotated(Vector3.BACK,TAU/3)
		var fan := flush("WindFan", 355)
		if fan:
			fan.position = base+Vector3(0,24,1.4)
			wheels.append(fan)
	for i in 3:
		var p: Vector3 = LANDMARKS["落樱庭"]+Vector3(0,0,13*(i-1))
		for s in [-1,1]:
			geo.tube(p+Vector3(4*s,4,0),.6,8,CORAL)
			obstacle(p+Vector3(4*s,4,0),Vector3(.7,8,.7))
		geo.box(p+Vector3.UP*7.5,Vector3(13,.6,.82),INK)
		geo.box(p+Vector3.UP*6,Vector3(10,.4,.6),CORAL)
	for i in range(-4,5):
		for s in [-1,1]:
			tree(LANDMARKS["落樱庭"]+Vector3(9*s,0,i*7),true,1.65)
	flush("Sakura", 310)
	for i in 7:
		var p: Vector3 = LANDMARKS["南港码头"]+Vector3(-75+i*23,0,12)
		geo.box(p+Vector3.UP*8,Vector3(1.45,16,2),GOLD)
		obstacle(p+Vector3.UP*8,Vector3(1.45,16,2))
		geo.box(p+Vector3(0,16,8),Vector3(2.5,1.25,28),GOLD)
		geo.beam(p+Vector3.UP*14,p+Vector3(0,16,16),.35,INK)
		for j in 5:
			solid(p+Vector3(-6,1.35,-j*6),Vector3(8,2.7,3.45),ACCENTS[(i+j)%5])
	flush("Docks", 320)
	for i in range(-10,11):
		var p := Vector3(215,0,i*26)
		geo.box(p+Vector3.UP*9,Vector3(6,.96,26),LIGHT)
		geo.box(p+Vector3.UP*9.42,Vector3(6.25,.3,26),TEAL)
		solid(p+Vector3.UP*4.3,Vector3(1.95,8.6,2.1),LIGHT)
		obstacle(p+Vector3.UP*9,Vector3(6,1,26),false)
		if i in [-5,-4,-3,1,2,3]:
			geo.box(p+Vector3.UP*11.48,Vector3(4.2,3.74,25),LIGHT)
			geo.box(p+Vector3.UP*11,Vector3(4.38,.47,24.7),CORAL)
			for j in range(-4,5):
				geo.box(p+Vector3(0,12,j*2.5),Vector3(4.32,1.4,2.25),INK)
			obstacle(p+Vector3.UP*11.48,Vector3(4.2,3.74,25),false)
	pad(Vector3(220,0,51))
	flush("SkyLine", 0)
	for x in range(-4,5):
		for z in range(-4,5):
			if abs(x)<2 and abs(z)<2:
				continue
			var p := Vector3(x*60,0,z*60)
			var near := false
			for goal in LANDMARKS.values():
				near = near or p.distance_to(goal)<80
			if near or z==4 and x in [0,1,2,3]:
				continue
			if (abs(x) in [2,3] and abs(z) < 3 or abs(z) == 2 and abs(x) <= 2) and x != 0 and z != 1:
				for k in [-1,1]:
					var h := rng.randf_range(13,49)
					var b := p+Vector3(k*12,0,0)
					solid(b+Vector3.UP*h*.5,Vector3(19,h,29),WALLS[rng.randi_range(0,3)])
					for f in range(1, int(h/4)):
						geo.box(b+Vector3.UP*f*4,Vector3(19.1,2.3,29.1),Color("5aa4ce"))
					geo.box(b+Vector3.UP*h,Vector3(19.35,1.1,29.35),BLUE)
				flush("Midtown", 380)
			else:
				for i in 6:
					var t := p+Vector3(rng.randf_range(-23,23),0,rng.randf_range(-22,22))
					if absf(t.x)>7 and absf(t.z-45)>8 and absf(t.x-215)>6:
						tree(t,i%3==0,rng.randf_range(.85,1.5))
				flush("Grove", 198)
	for i in 23:
		var ang := i*TAU/23
		var c := Vector3(cos(ang),0,sin(ang))*rng.randf_range(486,600)
		geo.oval(c+Vector3.DOWN*10,Vector3(180,rng.randf_range(90,230),170),Color("569c92"))
	flush("Islets", 0)
	for goal in LANDMARKS.values():
		geo.tube(goal+Vector3.UP*.16,5,.25,INK)
		geo.tube(goal+Vector3.UP*.3,4.5,.09,TEAL)
		geo.oval(goal+Vector3.UP*2.45,Vector3(1.5,2.7,1.5),GOLD,Basis.IDENTITY,4)
		geo.ring(goal+Vector3.UP*2.4,1.65,.1,LIGHT,16,Basis(Vector3.RIGHT,1.3))
	flush("Beacons", 0)

func ferris() -> void:
	var p := Vector3(44, 29, -102)
	for s in [-1,1]:
		for j in [-1,1]:
			geo.beam(p+Vector3(0,0,s*2.5),p+Vector3(12*j,-29,5*s),1.55,LIGHT)
	geo.tube(p,5,8,CORAL,16,Basis(Vector3.RIGHT,PI/2))
	flush("Piers", 0)
	geo.ring(Vector3.ZERO,24,.65,LIGHT,36,Basis(Vector3.RIGHT,PI/2))
	geo.ring(Vector3.ZERO,22,.28,GOLD,36,Basis(Vector3.RIGHT,PI/2))
	for i in 24:
		var angle := i*TAU/24
		var v := Vector3(cos(angle), sin(angle), 0)
		geo.beam(Vector3.ZERO,v*24,.2,LIGHT)
		geo.oval(v*24, Vector3(3.25,3.25,4),ACCENTS[i%5])
		geo.oval(v*24, Vector3(3.33,2.83,4.13),INK)
	var rim := flush("StarWheel",0)
	if rim:
		rim.position = p
		wheels.append(rim)

func _process(delta: float) -> void:
	for wheel in wheels:
		wheel.rotate_z(delta * (.042 if wheel == wheels[0] else .53))

func walkway(start: Vector3, end: Vector3, width: float) -> void:
	var direction := (end-start).normalized()
	var r := Basis.looking_at(direction,Vector3.UP)
	var dist := start.distance_to(end)
	var middle := (end+start)*.5
	var plank := middle-r.y*.26
	var size := Vector3(width,.52,dist+.05)
	geo.box(plank,size,Color("fbe7bb"),r)
	obstacle(plank,size,false)
	body.get_child(-1).basis = r
	for side in [-1,1]:
		var rail: Vector3 = middle+r.x*side*width*.5
		geo.box(rail+r.y*.12,Vector3(.22,.3,dist),CORAL,r)
		geo.box(rail+r.y*1.1,Vector3(.13,.13,dist),LIGHT,r)
		obstacle(rail+r.y*.54,Vector3(.2,1.16,dist),false)
		body.get_child(-1).basis = r
		for i in range(1, int(dist), 3):
			geo.box(rail+r.y*.6+r.z*(i-dist*.5),Vector3(.11,1.1,.11),INK,r)
	for j in range(1,int(dist),2):
		geo.box(middle+r.y*.013+r.z*(j-dist*.5),Vector3(width-.18,.02,.045),Color("d6b286"),r)

func promenade() -> void:
	# A coastal running track and a catwalk with two sloped approaches.
	for k in [-1,1]:
		for axis in [0,1]:
			var rot := Basis(Vector3.UP,axis*PI/2)
			var center := rot*Vector3(303*k,.018+axis*.007,0)
			geo.box(center,Vector3(11,.012,608),Color("d5866a"),rot)
			for stripe in [-1,0,1]:
				geo.box(center+rot*Vector3(4.5*stripe,.014,0),Vector3(.18,.008,608),LIGHT,rot)
			for j in range(-292,295,22):
				var p := rot*Vector3(k*313,0,j)
				lamp(p)
				var cloth: Color = ACCENTS[absi(j/22)%5]
				geo.box(p+rot*Vector3(0,.37,3),Vector3(.82,.25,2.9),cloth,rot)
				for s in [-1,1]:
					geo.box(p+rot*Vector3(0,.19,3+s),Vector3(.42,.38,.19),INK,rot)
				obstacle(p+rot*Vector3(0,.22,3),(rot*Vector3(.8,.48,2.8)).abs())
		flush("Seafront",0)
	walkway(Vector3(-119,-.1,-92),Vector3(-77,10,-92),6)
	walkway(Vector3(-77,10,-92),Vector3(65,10,-92),6)
	walkway(Vector3(65,10,-92),Vector3(107,-.1,-92),6)
	for x in range(-75,66,20):
		solid(Vector3(x,4.5,-94),Vector3(1.4,9,1.4),LIGHT)
		geo.box(Vector3(x,8.6,-92),Vector3(1.8,1.77,5.5),BLUE)
		for s in [-1,1]:
			geo.box(Vector3(x+s*4,9.41,-92),Vector3(7,.19,5.45),INK)
	for x in [-60,0,60]:
		pad(Vector3(x,0,-86))
	flush("Overlook",380)
	for x in [-1,1]:
		for i in range(-3,4):
			var boat := Vector3(x*randf_range(342,410),-1.75,i*93+12)
			geo.oval(boat,Vector3(15,5,37),LIGHT)
			geo.oval(boat-Vector3.UP,Vector3(15.3,4.85,37.3),BLUE)
			geo.tube(boat+Vector3.UP*14,.33,28,INK)
			geo.profile(boat.x,.17,[Vector2(-boat.z-14,2),Vector2(-boat.z-1,2),Vector2(-boat.z-1,23)],LIGHT)
			geo.profile(boat.x,.18,[Vector2(-boat.z+1,3),Vector2(-boat.z+11,3),Vector2(-boat.z+1,19)],ACCENTS[(i+3)%5])
	flush("Regatta",0)
	for i in range(-2,3):
		for k in [1,-1]:
			var band := float(i*60)
			var r := Basis(Vector3.UP,PI*.5 if k==1 else 0.)
			if k==1 and (i==1 or i==-2) or k==-1 and i==0:
				continue
			for s in [1,-1]:
				var c := r*Vector3(band+30,.012 if k==1 else .018,s*190)
				geo.box(c,Vector3(7,.006,200),Color("94b7ba"),r)
				for j in range(-97,98,7):
					geo.box(c+r*Vector3(0,.015,j),Vector3(.21,.012,3.6),LIGHT,r)
	flush("Cycleways",0)
	for s in [-1,1]:
		# Open seaside kiosks with striped roofs.
		for i in range(-4,5):
			var p := Vector3(280*s,0,60*i)
			var shade: Color = ACCENTS[(i+4)%5]
			for sign_x in [-1,1]:
				for sign_z in [-1,1]:
					var leg := p+Vector3(3.6*sign_x,2,6*sign_z)
					solid(leg,Vector3(.21,4,.21),INK)
			for j in range(-6,7):
				geo.box(p+Vector3(0,4,j),Vector3(8.7,.28,1),shade if j%2==0 else LIGHT)
			obstacle(p+Vector3.UP*4,Vector3(8.7,.28,13),false)
			solid(p+Vector3(1.6,.63,0),Vector3(1.1,1.26,8),shade)
			geo.box(p+Vector3(1.6,1.29,0),Vector3(1.3,.15,8.3),LIGHT)
			flush("BeachPavilion",200)

func petals() -> void:
	var particles := CPUParticles3D.new()
	var petal := QuadMesh.new()
	petal.size = Vector2(.11,.065)
	var surface := StandardMaterial3D.new()
	surface.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	surface.albedo_color = Color("ffb6ce")
	surface.cull_mode = BaseMaterial3D.CULL_DISABLED
	petal.material = surface
	particles.mesh = petal
	particles.amount = 230
	particles.lifetime = 7.5
	particles.preprocess = 4
	particles.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	particles.emission_box_extents = Vector3(44,1.7,47)
	particles.position = Vector3(-5,7,0)
	particles.gravity = Vector3(0,-.365,0)
	particles.direction = Vector3(1,0,0)
	particles.spread = 31
	particles.initial_velocity_min = .64
	particles.initial_velocity_max = 1.73
	particles.angular_velocity_min = 50
	particles.angular_velocity_max = 205
	particles.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(particles)
