extends RefCounted
## Original low-poly couriers and four fictional pulse projectors.
const Geo = preload("res://src/geometry.gd")
const INK = Color("111b34")
const DARK = Color("24365b")
const WHITE = Color("f7faff")
const STEEL = Color("8098c1")
const SKIN = Color("ffd4ba")
const TEAL = Color("00edf2")
const ORANGE = Color("ff6d1d")
const TRIM = [ORANGE, Color("4ae8af"), TEAL, Color("ff507c")]
static var couriers := {}
static var gear := {}

static func runner(parent: Node3D, team: int) -> Array:
	var parts := []
	if not couriers.has(team):
		couriers[team] = avatar(team)
	for mesh in couriers[team]:
		var node := MeshInstance3D.new()
		node.mesh = mesh
		node.visibility_range_end = 167
		parent.add_child(node)
		parts.append(node)
	parts[1].position = Vector3(-.124,.875,0)
	parts[2].position = Vector3(.124,.875,0)
	parts[3].position = Vector3(0,1.36,0)
	return parts

static func avatar(team: int) -> Array:
	var jacket := WHITE if team == 0 else Color("e14c36")
	var trim := TEAL if team == 0 else Color("ffb22a")
	var hair := Color("deeaff") if team == 0 else Color("553959")
	var suit := DARK if team == 0 else Color("322344")
	var g = Geo.new()
	g.oval(Vector3(0,1.155,0),Vector3(.52,.73,.359),suit)
	g.oval(Vector3(0,1.28,0),Vector3(.599,.51,.421),jacket)
	g.box(Vector3(0,1.185,-.186),Vector3(.083,.405,.065),INK)
	g.oval(Vector3(0,.93,0),Vector3(.56,.29,.396),jacket)
	g.tube(Vector3(0,1.048,0),.498,.091,INK)
	g.box(Vector3(0,1.04,-.231),Vector3(.135,.091,.051),trim)
	g.tube(Vector3(0,1.497,0),.24,.22,SKIN)
	g.oval(Vector3(0,1.46,.047),Vector3(.59,.194,.51),trim)
	# Comms pack with high contrast team stripe.
	g.box(Vector3(0,1.22,.222),Vector3(.355,.449,.197),INK)
	g.box(Vector3(0,1.224,.318),Vector3(.29,.319,.05),suit)
	for i in 3:
		g.box(Vector3(0,1.166+i*.057,.348),Vector3(.212-i*.043,.03,.01),trim)
	g.oval(Vector3(0,1.727,0),Vector3(.481,.503,.451),SKIN, Basis.IDENTITY, 12)
	g.oval(Vector3(0,1.796,.061),Vector3(.574,.571,.536),hair, Basis.IDENTITY, 12)
	g.oval(Vector3(0,1.941,-.05),Vector3(.554,.292,.424),hair)
	for s in [-1,1]:
		g.oval(Vector3(.249*s,1.712,0),Vector3(.134,.476,.453),hair)
		g.oval(Vector3(.103*s,1.719,-.207),Vector3(.097,.135,.042),WHITE)
		g.oval(Vector3(.101*s,1.719,-.23),Vector3(.065,.117,.02),INK)
		g.oval(Vector3(.101*s,1.702,-.241),Vector3(.051,.064,.012),trim)
		g.oval(Vector3(.092*s,1.75,-.243),Vector3(.019,.028,.009),WHITE)
		g.box(Vector3(.11*s,1.777,-.224),Vector3(.106,.022,.027),INK,Basis(Vector3.BACK,.15*s))
		g.tube(Vector3(.294*s,1.749,.044),.293,.088,INK,10,Basis(Vector3.BACK,PI*.5))
		g.tube(Vector3(.344*s,1.749,.044),.209,.026,trim,10,Basis(Vector3.BACK,PI*.5))
		g.tube(Vector3(.36*s,1.749,.044),.146,.015,suit,10,Basis(Vector3.BACK,PI*.5))
		for j in 3:
			var v := Vector3(s*(.19-j*.069),1.865,-.211+.013*j)
			var tilt := Basis(Vector3.BACK,PI-.35*s)
			g.cone(v,.147,.363-.048*j,hair,5,tilt)
			g.cone(Vector3(s*(.256-j*.056),1.57,.165),.171,.391, hair, 6, Basis(Vector3.BACK,PI+.24*s))
		g.box(Vector3(.199,1.838+.043*s,-.242),Vector3(.118,.034,.034),ORANGE,Basis(Vector3.BACK,.5))
	g.box(Vector3(0,1.59,-.195),Vector3(.048,.012,.014),Color("b45854"))
	g.beam(Vector3(-.24,1.41,.19),Vector3(-.47,1.213,.52),.086,ORANGE)
	g.beam(Vector3(-.47,1.213,.52),Vector3(-.46,1.226,.82),.064,ORANGE)
	var torso: ArrayMesh = g.bake()
	g = Geo.new()
	g.beam(Vector3.ZERO,Vector3(0,-.442,-.043),.186,suit)
	g.tube(Vector3(0,-.218,-.022),.198,.052,trim)
	g.beam(Vector3(0,-.442,-.043),Vector3(0,-.817,.032),.154,INK)
	g.oval(Vector3(0,-.425,-.079),Vector3(.183,.231,.154),suit)
	g.box(Vector3(0,-.791,-.028),Vector3(.179,.146,.308),jacket)
	g.box(Vector3(0,-.851,-.033),Vector3(.193,.042,.321),INK)
	var leg: ArrayMesh = g.bake()
	g = Geo.new()
	for s in [-1,1]:
		var elbow := Vector3(.356*s,-.25,-.174)
		var wrist := Vector3(.105+s*.038,-.109,-.398 if s == 1 else -.655)
		g.beam(Vector3(.241*s,0,0),elbow,.21,jacket)
		g.oval(Vector3(.257*s,-.056,0),Vector3(.238,.273,.289), jacket)
		g.beam(elbow,wrist,.159,suit)
		g.oval(wrist,Vector3.ONE*.175,INK)
	g.box(Vector3(.121,0,-.468),Vector3(.16,.149,.683),INK)
	g.box(Vector3(.121,.026,-.49),Vector3(.186,.1,.516),jacket)
	g.box(Vector3(.121,.013,-.672),Vector3(.189,.036,.223),trim)
	g.tube(Vector3(.121,.022,-.841),.128,.169,trim,8,Basis(Vector3.RIGHT,PI/2))
	return [torso,leg,leg,g.bake()]

static func equipment(kind: int) -> ArrayMesh:
	if gear.has(kind):
		return gear[kind]
	var g = Geo.new()
	var edge: Color = TRIM[kind]
	var length: float = [.485, .72, .91, 1.09][kind]
	var body := length * .83
	var vertical := Basis(Vector3.RIGHT,PI*.5)
	g.profile(0,.142,[Vector2(.025,-.066),Vector2(body-.05,-.069),Vector2(body,.012),Vector2(body-.06,.057),Vector2(.055,.067),Vector2(.008,.021)], INK)
	g.box(Vector3(0,-.062,-body*.52),Vector3(.146,.052,body*.81),DARK)
	for s in [-1,1]:
		g.profile(.076*s,.019,[Vector2(.036,-.04),Vector2(body*.46,-.044),Vector2(body*.59,.043),Vector2(.061,.059),Vector2(.015,.017)], WHITE)
		g.profile(.076*s,.02,[Vector2(body*.52,-.05),Vector2(body*.86,-.05),Vector2(body,.02),Vector2(body-.04,.058),Vector2(body*.65,.053)],WHITE)
		g.profile(.088*s,.008,[Vector2(body*.365,-.046),Vector2(body*.46,-.046),Vector2(body*.58,.035),Vector2(body*.48,.035)],edge)
		g.box(Vector3(.09*s,.023,-body*.25),Vector3(.008,.012,.107),STEEL)
		for i in 3:
			g.box(Vector3(.088*s,-.007,-body*(.71+.055*i)),Vector3(.009,.056,.016),INK,Basis(Vector3.RIGHT,-.38))
		g.box(Vector3(.078*s,-.065,-body*.72),Vector3(.014,.018,body*.41),edge)
	g.box(Vector3(0,.058,-body*.43), Vector3(.109,.018,body*.659),STEEL)
	g.box(Vector3(0,.07,-body*.43), Vector3(.052,.011,body*.62),INK)
	for i in (5 if kind else 3):
		g.box(Vector3(0,.08,-body*.14-i*.035),Vector3(.091,.012,.017),DARK)
	g.tube(Vector3(0,0,-(length+body)*.5),.09,length-body+.081,INK,8,vertical)
	g.tube(Vector3(0,0,-length+.026),.123,.082,DARK,8,vertical)
	g.tube(Vector3(0,0,-length+.004),.126,.026,edge,8,vertical)
	g.tube(Vector3(0,0,-length-.028),.081,.026,INK,8,vertical)
	if kind in [1,2]:
		for s in [-1,1]:
			g.box(Vector3(.054*s,.12,-.279),Vector3(.016,.098,.047),DARK,Basis(Vector3.BACK,.15*s))
			g.box(Vector3(.055*s,.125,-.251),Vector3(.009,.055,.006),edge)
		g.box(Vector3(0,.17,-.279), Vector3(.103,.016,.052),INK)
		g.box(Vector3(0,.093,-.28), Vector3(.119,.038,.07),WHITE)
	elif kind == 3:
		g.box(Vector3(0,.086,-.31),Vector3(.083,.047,.18),INK)
		g.tube(Vector3(0,.155,-.32),.152,.373,DARK,12,vertical)
		g.tube(Vector3(0,.155,-.18),.159,.035,edge,12,vertical)
		g.tube(Vector3(0,.155,-.131),.133,.028,INK,12,vertical)
		g.tube(Vector3(0,.155,-.114),.099,.012,Color("3d809c"),12,vertical)
	else:
		g.box(Vector3(0,.09,-.353),Vector3(.023,.052,.041),edge)
	# Arm segments, cuff and articulated glove silhouette.
	var hand_z := -body*.71
	var wrist := Vector3(-.125,-.185,hand_z+.07)
	var forearm := Vector3(-.42,-.387,-.031)
	if kind != 0:
		g.beam(forearm,wrist,.212,WHITE,9)
		g.beam(wrist.lerp(forearm,.23),wrist,.221,INK,9)
		g.beam(wrist.lerp(forearm,.25),wrist.lerp(forearm,.2),.228,edge,9)
		g.oval(Vector3(-.07,-.129,hand_z),Vector3(.158,.143,.186),INK)
		for i in 4:
			g.oval(Vector3(-.088,-.081,hand_z+.039*i-.057),Vector3(.051,.104,.043),DARK)
		g.beam(Vector3(-.117,-.109,hand_z+.078),Vector3(-.108,-.049,hand_z-.01),.052,INK)
	g.beam(Vector3(.091,-.292,.014),Vector3(0,-.158,-.131),.166,DARK)
	g.oval(Vector3(0,-.139,-.128),Vector3(.175,.187,.158),INK)
	var mesh: ArrayMesh = g.bake()
	var material := ShaderMaterial.new()
	material.shader = preload("res://src/hand.gdshader")
	mesh.surface_set_material(0,material)
	gear[kind] = mesh
	return mesh
