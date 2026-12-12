extends RefCounted
## The two couriers share a pose rig. Their geometry and palettes are built once.
const Kit = preload("res://src/sculpt.gd")
const P = preload("res://src/projectors.gd")
const INK = Color("12172f")
const DARK = Color("20335a")
const WHITE = Color("faf8ff")
const STEEL = Color("94acd6")
const SKIN = Color("ffdeca")
const TEAL = Color("00edf2")
const ORANGE = Color("ff6d1d")
static var couriers := {}
var mat := ShaderMaterial.new()
var portrait := ShaderMaterial.new()
var g: Kit
var team: int
var coat: Color
var suit: Color
var hair: Color
var shadow: Color
var highlight: Color
var ribbon: Color
var trim: Color

static func runner(parent: Node3D, side: int) -> Array:
	if not couriers.has(side):
		var artist = new()
		couriers[side] = artist.build(side)
	var parts := []
	for part in couriers[side]:
		var node := MeshInstance3D.new()
		node.mesh = part[0]
		node.position = part[1]
		node.visibility_range_end = 126
		if part[2] < 0:
			parent.add_child(node)
		else:
			parts[part[2]].add_child(node)
		parts.append(node)
	return parts

static func animate(parts: Array, phase: float, stride: float, pitch: float, recoil: float, slot: int) -> void:
	var sway := cos(phase)*stride
	parts[0].rotation = Vector3(-stride*.086,-sway*.107,0)
	for j in 2:
		var offset := phase+j*PI
		parts[j+1].rotation = Vector3(.125+stride*(sin(offset)*.69+.14),0,(2*j-1)*.093)
		parts[j+3].rotation.x = -.206-maxf(0.,cos(offset))*stride*1.02
	parts[5].rotation = Vector3(pitch*.77+recoil*.089+stride*.086,sway*.107,0)
	parts[6].rotation = Vector3(pitch*.69+stride*.086,sway*.085,-.023-.036*sway)
	parts[7].rotation.x = -.39*stride-sway*.15
	parts[8].rotation.x = recoil*.08
	parts[8].scale = Vector3.ONE*.625
	parts[8].mesh = P.model(slot,false)

func build(side: int) -> Array:
	team = side
	mat.shader = preload("res://src/cel.gdshader")
	portrait.shader = mat.shader
	portrait.set_shader_parameter("face",true)
	portrait.set_shader_parameter("crimson",side==1)
	portrait.set_shader_parameter("expression",preload("res://art/expression.svg"))
	coat = WHITE if team==0 else Color("da3148")
	suit = DARK if team==0 else Color("372340")
	hair = Color("e9efff") if team==0 else Color("663754")
	shadow = Color("97acd7") if team==0 else Color("331d47")
	highlight = WHITE if team==0 else Color("b65b70")
	ribbon = ORANGE if team==0 else Color("ffca38")
	trim = Color(TEAL if team==0 else Color("ffb218"),.28)
	return [
		[torso(),Vector3(0,.945,0),-1],
		[thigh(-1),Vector3(-.102,.944,0),-1],[thigh(1),Vector3(.102,.944,0),-1],
		[leg(-1),Vector3(0,-.427,0),1],[leg(1),Vector3(0,-.427,0),2],
		[arms(),Vector3(.0,.449,0),0],
		[head(),Vector3(0,.746,-.025),0],[streamer(),Vector3(.184,-.053,.056),6],
		[null,Vector3(.126,.006,-.312),5]
	]

# Sweep a tapered, faceted lock along a quadratic curve. Tangent and width
# vectors give each individual lock its own fall, bevel and contrasting tips.
func lock(a: Vector3,b: Vector3,c: Vector3,wide: Vector3,depth: float,tone: Color,tip: Color) -> void:
	var prior := PackedVector3Array()
	var last := a
	for j in 7:
		var t := j/6.
		var center := a*(1-t)*(1-t)+b*2*(1-t)*t+c*t*t
		var normal := wide.cross((b-a).lerp(c-b,t)).normalized()
		var w: float = [.32,.77,1.,.925,.75,.46,.012][j]
		var row := PackedVector3Array()
		for k in 6:
			var angle := k*TAU/6.
			row.append(center + wide*w*cos(angle)+normal*depth*w*sin(angle))
		if j>0:
			for k in 6:
				var mid := (row[k]+row[k-1]+prior[k-1]+prior[k])*.25
				var out := mid-(last+center)*.5
				var shade := tone.lerp(tip,[0.,0.,0.,0.,.14,.56,1.][j])
				if k%3==2:
					shade = shade.lerp(highlight,.33 if j==3 else .11)
				elif k%3==0:
					shade = shade.darkened(.09)
				g.face(prior[k-1],prior[k],row[k],row[k-1],shade,out)
		prior = row
		last = center

func head() -> ArrayMesh:
	g = Kit.new()
	# Eye, cheek and chin contours, from brow to chin.
	var rows := [[.119,.154,.14,.004],[.059,.155,.143,-.001],
		[.01,.153,.142,-.002],[-.035,.149,.142,-.006],[-.061,.141,.138,-.006],
		[-.089,.125,.121,-.016],[-.117,.086,.096,-.032],[-.14,.039,.067,-.05],[-.146,.012,.043,-.061]]
	g.loft(rows,Color(SKIN,.25),32)
	var prev := PackedVector3Array()
	var v := .0
	for i in rows.size():
		var r: Array = rows[i]
		var next_v: float = (.085-r[0])/.229
		var ring := PackedVector3Array()
		for j in 25:
			var u := float(j)/24.
			var a := (u-.5)*2.12
			ring.append(Vector3(-sin(a)*r[1],r[0],r[3]-cos(a)*r[2]-.0018))
			if i>0 and j>0:
				g.print_quad(prev[j-1],prev[j],ring[j],ring[j-1],Rect2(u-1./24.,v,1./24.,next_v-v))
		prev = ring
		v = next_v
	g.loft([[.211,.009,.012,.028],[.199,.076,.088,.024],[.173,.132,.135,.028],
		[.114,.168,.17,.028],[.079,.179,.172,.031]],hair,24)
	g.loft([[.14,.125,.114,.068],[.093,.173,.126,.066],[.009,.179,.132,.071],
		[-.09,.164,.098,.085],[-.134,.114,.07,.082]],shadow,18)
	# Fan of layered locks around the nape.
	for i in 17:
		var a := (i-8)*.22
		var out := Vector3(sin(a),0,cos(a))
		var tangent := Vector3(cos(a),0,-sin(a))
		var origin := Vector3(0,.0,.022)
		lock(origin+out*.046+Vector3.UP*.206,origin+out*.275+Vector3.UP*.072,
			origin+out*(.138+.023*cos(i*2.7))+Vector3.DOWN*(.157+.049*sin(i*2.)),
			tangent*(.042+.014*absf(cos(i*1.3))),.029,hair,shadow if i%4!=0 else trim)
	for s in [-1,1]:
		for j in 3:
			var z := -.062 + .044*j
			lock(Vector3(.058*s,.196,.009),Vector3(.196*s,.105,z-.046),
				Vector3((.141+.029*j)*s,-.17-.037*j,z+.049),Vector3(.016*s,0,.042),.024,hair,trim if j==1 else shadow)
		# Long cheek locks give the bob a sharp silhouette.
		lock(Vector3(.057*s,.168,-.067),Vector3(.158*s,.088,-.135),Vector3(.106*s,-.12,-.104),
			Vector3(.029,0,.016*s),.016,hair,shadow)
		lock(Vector3(.076*s,.165,-.052),Vector3(.164*s,.006,-.104),Vector3(.158*s,-.192,-.044),
			Vector3(.023,0,.024*s),.021,hair,trim)
		earpiece(s)
	# Stagger the bangs so that the expression reads at game distances.
	for row in [[-.084,-.134,-.115,-.054,.039],[-.062,-.089,-.081,.051,.043],
			[-.036,-.059,-.032,.028,.032],[-.012,-.015,.024,-.008,.031],
			[.014,.057,.112,.056,.057],[.041,.087,.133,-.025,.037],[.065,.128,.159,.006,.036]]:
		var offset: float = absf(row[1])*.26
		lock(Vector3(row[0],.192,-.039),Vector3(row[1],.13,-.204+offset),
			Vector3(row[2],row[3],-.164+offset),Vector3(row[4],0,row[4]*signf(row[1])*.32),.017,hair,shadow)
	for i in 2:
		var start := Vector3(.132,.053+i*.025,-.132)
		var end := Vector3(.067,.087+i*.025,-.17)
		g.beam(start,end,.016,INK)
		g.beam(start+Vector3.FORWARD*.005,end+Vector3.FORWARD*.005,.014,ribbon)
		g.oval(end+Vector3.FORWARD*.011,Vector3.ONE*.009,WHITE)
	lock(Vector3(.027,.196,0),Vector3(-.054,.31,.01),Vector3(-.111,.244,.046),
		Vector3(0,0,.017),.009,hair,highlight)
	return g.finish(mat,[portrait])

func earpiece(s: int) -> void:
	var axis := Basis(Vector3.BACK,PI*.5)
	var center := Vector3(s*.183,-.003,.006)
	for row in [[0,.173,.049,INK],[.024,.159,.021,suit],[.038,.143,.012,trim],
		[.047,.117,.014,INK],[.054,.092,.006,STEEL],[.059,.084,.008,suit]]:
		g.tube(center+Vector3.RIGHT*s*row[0],row[1],row[2],row[3],24,axis)
	for j in 3:
		g.patch(.249*s,.004,-.03+j*.016,-.016+j*.004,.01,.034-j*.004,trim,.002,.012,.0006)
	g.beam(center+Vector3(0,.064,.022),Vector3(.131*s,.164,.049),.03,INK)
	g.beam(Vector3(.131*s,.164,.049),Vector3(.022*s,.213,.043),.029,suit)
	if s>0:
		g.beam(center+Vector3(.028,-.029,-.04),Vector3(.161,-.096,-.125),.012,INK)
		g.beam(Vector3(.161,-.096,-.125),Vector3(.089,-.102,-.161),.012,INK)
		g.oval(Vector3(.089,-.102,-.161),Vector3(.045,.021,.022),suit)
		g.oval(Vector3(.078,-.102,-.169),Vector3(.013,.014,.012),trim)

func torso() -> ArrayMesh:
	g = Kit.new()
	# Fitted underlayer, hem, utility belt and high collar.
	g.loft([[-.082,.196,.121,0],[.051,.196,.13,0],[.204,.139,.098,0],
			[.355,.211,.137,-.019],[.463,.191,.106,0],[.521,.088,.076,0]],suit,18)
	g.loft([[-.057,.232,.159,.018],[.041,.21,.147,0],[.11,.163,.113,.004]],INK,16)
	g.loft([[-.06,.234,.163,.018],[-.034,.23,.163,.018]],trim,16)
	g.loft([[.025,.219,.146,0],[.081,.2,.142,0]],suit,18)
	g.loft([[.253,.174,.135,0],[.317,.198,.154,-.009],[.39,.225,.151,-.01],
			[.456,.232,.129,.0],[.503,.168,.098,.0],[.524,.112,.083,0]],coat,16)
	g.loft([[.238,.175,.131,.0],[.26,.18,.139,0]],INK)
	g.loft([[.256,.18,.141,0],[.273,.182,.143,0]],trim)
	g.loft([[.316,.202,.157,-.009],[.332,.208,.16,-.009]],suit,16)
	g.loft([[.468,.085,.066,0],[.663,.068,.061,-.013]],SKIN)
	g.loft([[.466,.142,.124,0],[.54,.134,.139,0],[.583,.153,.139,0]],suit,18)
	g.loft([[.557,.144,.142,0],[.578,.153,.145,0]],trim,18)
	g.box(Vector3(0,.053,-.146),Vector3(.103,.064,.019),STEEL)
	g.box(Vector3(0,.053,-.158),Vector3(.089,.052,.018),INK)
	g.box(Vector3(0,.053,-.17),Vector3(.048,.022,.006),trim)
	g.box(Vector3(0,.353,-.161),Vector3(.038,.212,.022),suit)
	g.box(Vector3(0,.336,-.174),Vector3(.005,.17,.006),STEEL)
	g.box(Vector3(0,.42,-.176),Vector3(.018,.037,.01),ribbon)
	for s in [-1,1]:
		var tilt := Basis(Vector3.BACK,-s*.48)
		g.box(Vector3(.067*s,.46,-.139),Vector3(.061,.172,.029),coat,tilt)
		g.box(Vector3(.067*s,.46,-.156),Vector3(.015,.172,.012),trim,tilt)
		g.box(Vector3(.149*s,.386,-.113),Vector3(.039,.206,.032),suit,tilt)
		g.box(Vector3(.149*s,.391,-.132),Vector3(.025,.053,.023),ribbon,tilt)
		g.box(Vector3(.191*s,.024,0),Vector3(.083,.143,.139),suit,tilt)
		g.box(Vector3(.203*s,.04,-.067),Vector3(.084,.034,.021),trim,tilt)
		g.patch(.17*s,.059,-.15,.184,.19,.284,coat,.023,-.052,.012)
		g.patch(.2*s,.025,-.119,.24,.108,.091,trim,.012,.031)
	g.patch(0,.253,-.21,.152,.139,.34,INK,.033,.034,.022)
	g.patch(0,.22,-.241,.181,.091,.304,suit,.026,.028,.016)
	g.box(Vector3(0,.328,.236),Vector3(.165,.226,.043),coat)
	g.box(Vector3(0,.316,.264),Vector3(.127,.149,.019),suit)
	for i in 3:
		g.box(Vector3(.035*(i-1),.322,.275),Vector3(.023,.093,.011),trim,Basis(Vector3.BACK,-.27))
	return g.finish(mat)

func arms() -> ArrayMesh:
	g = Kit.new()
	for s in [-1,1]:
		var joint := Vector3(.211*s,.008,0)
		var elbow := Vector3(.31*s,-.149,-.116)
		var end := Vector3(.126+.057*s,-.092,-(.582 if s<0 else .382))
		var axis := (end-elbow).normalized()
		var rot := Basis(Quaternion(Vector3.UP,axis))
		g.oval(joint,Vector3(.191,.182,.176),coat,Basis.IDENTITY,12)
		g.beam(joint,elbow,.161,coat,12)
		g.oval(elbow,Vector3.ONE*.157,suit)
		for row in [[.41,.168,.054,suit],[.5,.173,.014,trim],[.74,.164,.033,ribbon]]:
			g.tube(joint.lerp(elbow,row[0]),row[1],row[2],row[3],12,Basis(Quaternion(Vector3.UP,(elbow-joint).normalized())))
		g.beam(elbow,end,.109,INK,10)
		g.beam(elbow,elbow.lerp(end,.53),.131,coat,10)
		for row in [[.15,.139,.046,suit],[.44,.135,.031,trim],[.75,.13,.068,suit],[.82,.127,.012,ribbon]]:
			g.tube(elbow.lerp(end,row[0]),row[1],row[2],row[3],12,rot)
		g.oval(end,Vector3(.117,.125,.136),INK)
		for j in 4:
			g.oval(end+Vector3(-s*.041,.022-j*.019,-.023),Vector3(.066,.026,.093),suit)
		g.oval(end+Vector3(.012,.044,-.005),Vector3(.084,.053,.104),suit)
	return g.finish(mat)

func thigh(s: int) -> ArrayMesh:
	g = Kit.new()
	g.loft([[.032,.082,.104,0],[-.059,.111,.11,0],[-.21,.09,.096,.0],
		[-.375,.069,.071,-.004],[-.437,.064,.062,-.006]],suit)
	g.loft([[-.114,.112,.113,0],[-.17,.104,.108,0]],INK)
	g.loft([[-.146,.11,.112,0],[-.166,.108,.11,0]],trim)
	g.patch(s*.091,.063,-.047,-.228,.117,.161,INK,.018,.016,.009)
	g.patch(s*.125,.011,-.032,-.191,.092,.114,coat,.01,.016)
	g.patch(s*.132,.01,-.026,-.161,.069,.029,trim)
	g.oval(Vector3(0,-.419,-.009),Vector3(.137,.139,.133),INK)
	return g.finish(mat)

func leg(s: int) -> ArrayMesh:
	g = Kit.new()
	g.loft([[.008,.064,.061,0],[-.119,.079,.079,.013],[-.298,.058,.059,.018],[-.41,.049,.051,.006]],INK)
	g.oval(Vector3(0,-.023,-.056),Vector3(.117,.152,.066),suit)
	g.box(Vector3(0,-.011,-.086),Vector3(.067,.014,.009),trim)
	g.loft([[-.158,.082,.079,.016],[-.186,.08,.078,.017]],trim)
	g.loft([[-.236,.073,.079,.009],[-.388,.077,.081,.0],[-.449,.084,.125,-.04]],coat)
	g.loft([[-.228,.076,.08,.009],[-.266,.077,.081,.009]],suit)
	g.loft([[-.354,.083,.082,.0],[-.384,.083,.091,.0]],ribbon)
	g.loft([[-.363,.059,.061,.008],[-.414,.086,.144,-.061],[-.462,.091,.165,-.071]],suit)
	g.loft([[-.45,.095,.165,-.071],[-.481,.095,.17,-.071]],coat)
	g.loft([[-.478,.095,.17,-.071],[-.499,.094,.17,-.071]],INK)
	g.patch(s*.075,.022,-.053,-.428,.218,.043,trim,.009,-.045)
	for i in 3:
		g.box(Vector3(0,-.373-i*.021,-.066-i*.041),Vector3(.096,.021,.037),STEEL,Basis(Vector3.RIGHT,-.49))
	return g.finish(mat)

func streamer() -> ArrayMesh:
	g = Kit.new()
	g.oval(Vector3.ZERO,Vector3(.096,.111,.098),ribbon)
	for s in [-1,1]:
		lock(Vector3(0,0,.0),Vector3(s*.183,.0,.146),Vector3(s*.062,.078,.133),Vector3(0,.059,.023),.014,ribbon,ribbon)
		lock(Vector3(0,0,.0),Vector3(.061*s+.062,-.357,.218),Vector3(.111*s+.065,-.241*s-.256,.537),
			Vector3(.047,.018,.002),.008,ribbon,trim)
	return g.finish(mat)
