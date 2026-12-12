extends RefCounted
## Four original stylized pulse devices. The gallery and the field share meshes.
const Kit = preload("res://src/sculpt.gd")
const INK := Color("090f21")
const NIGHT := Color("1c2546")
const SLATE := Color("414d73")
const SILVER := Color("a7b9d7")
const WHITE := Color("fffaff")
const GOLD := Color("ff901f")
const SUN := Color("ffe07c")
const PALETTE := [Color("ff7130"),Color("43f2aa"),Color("13daff"),Color("ff4c98")]
const SECOND := [Color("3e9fe3"),Color("e5fd48"),Color("ff6815"),Color("c096ff")]
const BASE := [Color("fff7ea"),Color("162f48"),Color("f1f6ff"),Color("422b67")]
const END := [.56,.764,.966,1.12]
const LEVEL := [.106,.144,.166,.182]
const WRAPS := preload("res://art/signal.png")
const SHADER := preload("res://src/hand.gdshader")
static var cache := {}
static var materials := {}
var g: Kit
var kind: int
var coat: Color
var accent: Color
var second: Color
var bright: Color

static func material(slot: int, handheld: bool, layer: int) -> ShaderMaterial:
	var id := slot*10+layer+int(handheld)*100
	if not materials.has(id):
		var m := ShaderMaterial.new()
		m.shader = SHADER
		m.set_shader_parameter("layer",layer)
		m.set_shader_parameter("handheld",handheld)
		m.set_shader_parameter("art",WRAPS)
		m.set_shader_parameter("tint",PALETTE[slot])
		m.set_shader_parameter("rounds",float([14,32,24,6][slot]))
		materials[id] = m
	return materials[id]

static func model(slot: int, held: bool) -> ArrayMesh:
	var id := slot+int(held)*10
	if cache.has(id):
		return cache[id]
	var artist = new()
	var mesh: ArrayMesh = artist.build(slot,held)
	cache[id] = mesh
	return mesh

func build(slot: int, held: bool) -> ArrayMesh:
	g = Kit.new()
	kind = slot
	coat = BASE[kind]
	accent = PALETTE[kind]
	second = SECOND[kind]
	bright = Color(accent,.25)
	var panel_end: float = [.337,.368,.424,.45][kind]
	g.shell(-.026,panel_end+.08,.149,.159,-.006,NIGHT,.031,.009)
	g.shell(-.009,panel_end+.02,.161,.129,.003,INK,.019,.006)
	# Hand recess and lower silhouette for the full model.
	g.patch(0,.096,.055,-.263,.126,.226,INK,.021,.055,.011)
	g.patch(0,.111,.022,-.264,.136,.047,coat,.012,.013,.004)
	g.patch(0,.115,.049,-.237,.079,.011,accent,.004,.005)
	for i in 6:
		g.patch(0,.109,.064+i*.004,-.214+i*.017,.074,.009,SLATE,.003,.009)
	g.patch(0,.082,.115,-.146,.137,.021,SLATE,.008)
	g.patch(0,.079,.222,-.138,.039,.092,SLATE,.007,.031)
	if kind != 0:
		g.patch(0,.119,.295,-.207,.119,.166,INK,.019,-.043,.006)
		g.patch(0,.127,.296,-.195,.124,.122,SLATE,.009,-.032,.005)
		g.patch(0,.133,.29,-.211,.139,.034,coat,.008,-.011)
	if kind != 0 and not held:
		g.patch(0,.119,-.156,-.062,.188,.077,SLATE,.01,-.038)
		g.patch(0,.148,-.229,-.111,.134,.164,coat,.027,.014,.01)
		g.patch(0,.162,-.246,-.113,.054,.17,INK,.015,.013)
		g.patch(0,.156,-.195,-.044,.072,.033,accent,.008,.013)
	match kind:
		0: feather()
		1: breeze()
		2: tide()
		3: aurora()
	details(held)
	spine(panel_end)
	backplate()
	graphics(panel_end)
	return g.finish(material(kind,held,0),[material(kind,held,1),material(kind,held,2)])

func trim_line(x: float,u: float,v: float,width: float,col: Color) -> void:
	g.patch(x,.005,u,v,width,.006,col,.002,.005,.001)

func rivet(p: Vector3, radius: float, normal: Vector3) -> void:
	var rot := Basis(Quaternion(Vector3.UP,normal))
	g.tube(p,radius,.0034,INK,8,rot)
	g.tube(p+normal*.002,radius*.69,.002,SILVER,6,rot)
	g.tube(p+normal*.003,radius*.35,.0015,SLATE,6,rot)

func backplate() -> void:
	# Multi-level porcelain housing and a live charge window.
	g.shell(-.037,.079,.165,.154,.006,INK,.024,.005)
	g.shell(-.041,.06,.181,.113,.011,coat,.012,.007)
	g.shell(-.048,.037,.155,.095,.016,SLATE,.012,.006)
	g.shell(-.053,.028,.139,.082,.02,INK,.012,.005)
	g.box(Vector3(0,.024,.054),Vector3(.11,.059,.005),NIGHT)
	for s in [-1,1]:
		g.box(Vector3(s*.069,.007,.054),Vector3(.012,.092,.006),coat,Basis(Vector3.BACK,-s*.08))
		g.box(Vector3(s*.059,.022,.057),Vector3(.004,.047,.006),bright)
		rivet(Vector3(s*.071,.055,.059),.009,Vector3.BACK)
		rivet(Vector3(s*.057,-.029,.057),.007,Vector3.BACK)
		g.patch(s*.091,.015,-.018,-.039,.048,.099,SLATE,.01,.012)
		g.patch(s*.099,.004,-.015,-.016,.026,.064,second,.004,.012)
	for i in 6:
		g.box(Vector3((i-2.5)*.016,-.027,.056),Vector3(.009,.012,.004),accent if i<4 else SLATE,Basis(Vector3.BACK,-.42))
	g.box(Vector3(0,.072,.039),Vector3(.114,.005,.031),INK)
	for i in range(-2,3):
		g.box(Vector3(.019*i,.075,.042),Vector3(.014,.002,.019),bright,Basis(Vector3.UP,-.29))
	g.box(Vector3(0,.076,.024),Vector3(.108,.013,.02),INK)

func graphics(end: float) -> void:
	var a := .034
	var b := end
	var span := b-a
	for s in [-1,1]:
		# Bevels, lacquer, graphics, inset pinstripes and corner clamps.
		g.patch(s*.083,.016,a-.017,-.077,span+.036,.152,INK,.016,.017,.004)
		g.patch(s*.093,.012,a-.012,-.073,span+.026,.144,coat,.013,.016,.004)
		g.patch(s*.099,.005,a-.003,-.059,span+.006,.117,accent,.011,.016,.001)
		trim_line(s*.102,a+.018,.061,span*.59,NIGHT)
		trim_line(s*.102,a+.021,-.068,span*.36,second)
		for i in 3:
			g.patch(s*.104,.004,b-.071+i*.016,.061,.009,.015,second,.002,.008,.0007)
		for i in 2:
			var side := Vector3(float(s),0,0)
			rivet(Vector3(.103*s,.053-i*.112,-a-.008+i*.014),.011,side)
			rivet(Vector3(.103*s,.053-i*.108,-b+.003+i*.014),.01,side)
		# UV coordinates taper towards the front of the decal to compensate for perspective.
		var x: float = s*.1021
		for j in 8:
			var t := j/8.0
			var n := (j+1)/8.0
			var top_l := Vector3(x,.055,-b-.007+span*t)
			var top_r := Vector3(x,.055,-b-.007+span*n)
			var bottom_l := Vector3(x,-.055,-b+.009+span*t)
			var bottom_r := Vector3(x,-.055,-b+.009+span*n)
			var u0 := lerpf(t,t*t,.37) if s<0 else 1.-t
			var u1 := lerpf(n,n*n,.37) if s<0 else 1.-n
			g.print_quad(top_l,top_r,bottom_r,bottom_l,Rect2(.174+.67*u0,kind*.25+.005,.67*(u1-u0),.24))
	g.print_mesh()
	g.print_quad(Vector3(-.053,.055,.057),Vector3(.053,.055,.057),Vector3(.053,-.008,.057),Vector3(-.053,-.008,.057),Rect2(0,0,1,1))

func spine(end: float) -> void:
	g.shell(-.019,end+.043,.114,.035,.079,coat,.009,.004)
	g.shell(-.01,end+.034,.075,.025,.089,INK,.007,.004)
	var repeat := 6 if kind==0 else 9
	for i in repeat:
		var u := .038+i*.026
		g.box(Vector3(0,.104,-u),Vector3(.066,.01,.017),SLATE)
		g.box(Vector3(0,.11,-u),Vector3(.038,.003,.008),accent if i%3==0 else NIGHT)
	for s in [-1,1]:
		g.box(Vector3(s*.046,.098,-end*.49),Vector3(.009,.006,end*.78),bright)
		for i in 3:
			g.box(Vector3(s*.074,.079,-.086-.032*i),Vector3(.023,.009,.014),second,Basis(Vector3.UP,-.49*s))

func lens(at: float, height: float, diameter: float, oval: bool) -> void:
	# Open optical halo with facet highlights.
	var count := 24 if oval else 8
	var c := Vector3(0,height,-at)
	g.patch(0,.13,at-.064,.09,.133,.04,NIGHT,.009,0,.005)
	for j in 3:
		var d: float = diameter + [.009,.0,-.009][j]
		var dz: float = [-.008,.01,.022][j]
		var color: Color = [coat,INK,bright][j]
		for i in count:
			var angle := TAU*(i+.5)/count
			var next := angle + TAU/count
			var a := Vector3(cos(angle),.86*sin(angle),0)
			var b := Vector3(cos(next),.86*sin(next),0)
			var start := c+a*d+Vector3.BACK*dz
			var finish := c+b*d+Vector3.BACK*dz
			g.beam(start,finish,[.026,.018,.005][j],color,6)
	for s in [-1,1]:
		g.patch(s*diameter,.025,at-.042,height-.039,.086,.052,INK,.009,.009)
		g.patch(s*(diameter+.013),.012,at-.026,height-.029,.052,.034,second,.006,.003)
		rivet(Vector3(s*(diameter+.022),height-.012,-at),.019,Vector3(s,0,0))
		g.box(c+Vector3(s*.033,.001,.025),Vector3(.011,.003,.007),bright)

func band(u: float, radius: float, length: float, paint: Color, facets := 10, y := 0.0) -> void:
	g.tube(Vector3(0,y,-u),radius*2,length,paint,facets,Basis(Vector3.RIGHT,PI/2))

func feather() -> void:
	g.shell(.327,.524,.14,.158,.002,coat,.033,.007)
	g.shell(.491,.565,.123,.132,.007,NIGHT,.014,.005)
	band(.56,.061,.04,INK,8)
	band(.582,.049,.018,bright,8)
	band(.596,.04,.01,NIGHT,8)
	for s in [-1,1]:
		g.patch(s*.076,.015,.363,-.049,.145,.105,INK,.012,.052)
		for i in 3:
			g.patch(s*.085,.006,.38+i*.033,-.039,.024,.082,bright,.004,.042)
		g.patch(s*.063,.026,.418,.052,.086,.046,second,.007,.028)
		rivet(Vector3(.085*s,-.023,-.496),.009,Vector3(s,0,0))
	g.shell(.41,.516,.066,.032,.085,INK,.009)
	g.box(Vector3(0,.106,-.483),Vector3(.021,.021,.024),bright)
	for s in [-1,1]:
		g.patch(s*.045,.019,.045,.097,.067,.032,NIGHT,.008,.016)
		g.box(Vector3(.045*s,.117,-.047),Vector3(.01,.009,.012),bright)

func breeze() -> void:
	# Two floating jade vanes and a circular induction chamber.
	g.shell(.36,.675,.153,.139,0,INK,.018)
	band(.721,.061,.162,NIGHT,12)
	for i in 4:
		band(.669+i*.034,.074,.017,bright if i%2==0 else SLATE,12)
	for s in [-1,1]:
		g.patch(s*.085,.036,.42,-.044,.227,.121,coat,.021,.043,.006)
		g.patch(s*.094,.021,.48,.039,.219,.066,accent,.014,.057)
		g.patch(s*.093,.021,.463,-.091,.202,.04,second,.009,-.028)
		for j in 3:
			trim_line(s*.109,.529,-.025+j*.015,.082,bright)
		for j in 5:
			var v := Vector3(s*(.10+j*.006),.013,-.396)
			g.tube(v,[.189,.158,.136,.121,.078][j],.008,[INK,accent,NIGHT,SLATE,bright][j],20,Basis(Vector3.BACK,PI*.5))
		rivet(Vector3(s*.13,.013,-.396),.039,Vector3(s,0,0))
		for i in 12:
			var a := i*PI/6.
			var rot := Basis(Vector3.RIGHT,a)
			g.box(Vector3(s*.134,.013,-.396)+rot*Vector3(0,.069,0),Vector3(.006,.012,.007),second if i%3==0 else SILVER,rot)
		g.patch(.108*s,.01,.517,.079,.126,.016,NIGHT,.005,.024)
		g.patch(.108*s,.01,.53,-.086,.111,.013,INK,.005,-.025)
	lens(.235,LEVEL[1],.055,true)

func tide() -> void:
	# Paired swept fins and vented ceramic panels.
	g.shell(.407,.877,.136,.139,.004,NIGHT,.018,.006)
	g.shell(.444,.767,.173,.173,-.004,INK,.024,.011)
	band(.879,.057,.204,SLATE)
	band(.935,.081,.108,INK,8)
	band(.952,.083,.014,second,8)
	band(.99,.064,.021,bright,8)
	for s in [-1,1]:
		g.patch(s*.089,.03,.431,-.046,.341,.117,coat,.019,.078,.006)
		g.patch(s*.105,.011,.486,-.029,.21,.079,NIGHT,.01,.047)
		for j in 5:
			g.patch(s*.114,.008,.502+.037*j,-.021,.026,.061,bright if j<3 else SLATE,.005,.035,.002)
		g.patch(s*.082,.023,.397,-.093,.409,.037,accent,.008,.029)
		g.patch(s*.075,.043,.67,.008,.211,.106,coat,.018,.107,.008)
		g.patch(s*.098,.009,.713,.054,.14,.028,second,.006,.032)
		g.patch(s*.083,.027,.803,-.061,.144,.071,INK,.009,.053)
		trim_line(.102*s,.811,-.042,.087,bright)
		for u in [.468,.732,.844]:
			rivet(Vector3(.109*s,.036,-u),.013,Vector3(s,0,0))
		for i in 3:
			g.patch(.117*s,.005,.468+.019*i,-.078,.009,.02,NIGHT,.003,.009)
			g.patch(.116*s,.006,.711+.036*i,.014,.027,.008,INK,.002,.013)
		g.patch(.114*s,.008,.518,.064,.188,.009,SLATE,.004,.012)
	g.shell(.517,.79,.091,.038,.084,coat,.01)
	g.shell(.492,.77,.043,.019,.104,bright,.005)
	lens(.267,LEVEL[2],.071,false)

func aurora() -> void:
	g.shell(.389,.717,.143,.144,0,NIGHT,.02)
	band(.876,.053,.52,INK,12)
	for i in 8:
		band(.7+i*.046,.061,.016,bright if i%2==0 else SILVER,12)
	band(1.088,.081,.118,coat,10)
	band(1.124,.085,.013,GOLD,10)
	for s in [-1,1]:
		for j in 2:
			var k := 1 if j==0 else -1
			g.patch(s*.069,.041,.528,.061*k-.027,.452,.061,coat,.011,.081*k,.008)
			g.patch(s*.092,.01,.594,.061*k-.012,.284,.024,bright,.006,.043*k)
			g.patch(s*.081,.018,.898,.083*k-.02,.145,.042,second,.01,.079*k)
		g.patch(s*.084,.034,.431,-.091,.137,.175,second,.023,.037)
		g.patch(s*.104,.012,.452,-.077,.104,.139,INK,.012,.031)
		for i in 4:
			g.patch(s*.111,.006,.457+.008*i,-.06+.032*i,.075,.02,accent,.004,.01)
	for j in [.245,.425]:
		g.patch(0,.103,j-.046,.07,.082,.1,SLATE,.009)
	band(.326,.058,.379,INK,24,LEVEL[3])
	for s in [-1,1]:
		g.patch(s*.064,.03,.162,.157,.073,.059,NIGHT,.008,.0,.004)
		rivet(Vector3(.08*s,.186,-.201),.034,Vector3(s,0,0))
		for i in 3:
			g.patch(s*.096,.006,.449+i*.016,.146,.009,.066,second,.003,.026)
		g.patch(.085*s,.009,.489,.206,.072,.021,INK,.005,.014)
		g.patch(.085*s,.009,.489,.212,.056,.006,bright,.002,.008)
	band(.156,.083,.074,coat,20,LEVEL[3])
	band(.155,.084,.021,GOLD,20,LEVEL[3])
	band(.122,.077,.024,NIGHT,20,LEVEL[3])
	band(.107,.066,.009,bright,24,LEVEL[3])
	band(.096,.059,.017,Color("32215b"),24,LEVEL[3])
	for i in 4:
		band(.265+.035*i,.064,.013,SLATE,16,LEVEL[3])
	band(.48,.091,.122,coat,20,LEVEL[3])
	band(.51,.093,.028,bright,20,LEVEL[3])
	g.oval(Vector3(0,LEVEL[3],-.088),Vector3(.105,.105,.031),Color("674aba"),Basis.IDENTITY,16)
	g.ring(Vector3(0,LEVEL[3],-.082),.051,.004,accent,20,Basis(Vector3.RIGHT,PI*.5))
	g.ring(Vector3(0,LEVEL[3],-.071),.033,.002,second,18,Basis(Vector3.RIGHT,PI*.5))
	g.oval(Vector3(.012,LEVEL[3]-.015,-.07),Vector3(.041,.026,.01),Color("ac52db"))
	g.oval(Vector3(-.016,LEVEL[3]+.024,-.072),Vector3(.04,.01,.005),Color("e3dafa"),Basis(Vector3.BACK,.57))

func details(held: bool) -> void:
	# Inlaid enamel, split stripes, small badges and stamped lines.
	for s in [-1,1]:
		var normal := Vector3(s,0,0)
		var x: float = s*.104
		for i in 3:
			g.patch(x,.006,-.011+i*.002,-.009+i*.013,.018,.006,INK,.002,.003,.0008)
		rivet(Vector3(s*.105,.038,.0),.009,normal)
		if not held:
			g.patch(.05*s,.011,.039,-.229,.041,.16,SLATE,.011,.036)
			g.patch(.057*s,.005,.052,-.212,.015,.122,second,.004,.027)
			rivet(Vector3(.061*s,-.108,-.09),.021,normal)
			g.patch(.053*s,.012,.101,-.128,.056,.041,NIGHT,.009,.012)
			g.patch(.046*s,.008,.174,-.147,.065,.01,accent,.003)
			for j in 4:
				g.patch(.06*s,.004,.038+j*.007,-.254,.003,.021,INK,.001,.004,.0004)
		if kind!=0:
			g.patch(.068*s,.009,.298,-.186,.114,.105,NIGHT,.012,-.025)
			g.patch(.075*s,.007,.303,-.18,.103,.091,INK,.008,-.022)
			for i in 3:
				g.patch(.08*s,.005,.326-i*.005,-.163+i*.022,.071,.008,bright,.002,-.004)
			g.patch(.066*s,.01,.299,-.207,.108,.012,accent,.004,-.01)
			rivet(Vector3(.081*s,-.113,-.393),.013,normal)
			if not held:
				g.patch(.081*s,.011,-.236,-.102,.043,.158,NIGHT,.009,.007)
				g.patch(.08*s,.009,-.193,-.094,.077,.139,coat,.012,.023)
				g.patch(.088*s,.005,-.192,-.05,.056,.075,INK,.009,.014)
				for i in 4:
					g.patch(.091*s,.004,-.186+i*.002,-.043+i*.014,.038,.005,second if i==3 else accent,.002,.006)
					g.patch(.088*s,.004,-.239,-.088+i*.032,.038,.012,SLATE,.003,.006)
				rivet(Vector3(.087*s,-.071,.159),.017,normal)
				g.patch(.064*s,.008,-.121,-.039,.078,.039,NIGHT,.007,-.014)
				g.patch(.069*s,.004,-.106,-.025,.055,.008,bright,.002,-.006)
	# The front face is a glowing concentric star projector.
	var end: float = [.604,.806,1.002,1.149][kind]
	band(end,.043,.013,INK,16)
	band(end+.007,.034,.008,bright,16)
	band(end+.011,.025,.005,NIGHT,16)
	band(end+.014,.017,.004,bright,12)
	g.oval(Vector3(0,0,-end-.016),Vector3(.019,.019,.009),Color(WHITE,.19))
