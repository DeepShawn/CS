extends Node3D
## First-person presentation. All these transforms are cosmetic and local.
const Kit = preload("res://src/sculpt.gd")
const P = preload("res://src/projectors.gd")
const Fighter = preload("res://src/fighter.gd")
var item := MeshInstance3D.new()
var glove := MeshInstance3D.new()
var palm := MeshInstance3D.new()
var pendant := MeshInstance3D.new()
var equipped := -1
var inspect_left := 0.0
var inspect_weight := 0.0
var draw_time := 0.0
var time := 0.0
var swing := Vector2.ZERO
var last_view := Vector2.ZERO
static var accessories := {}

func _ready() -> void:
	for child in [item,glove,palm,pendant]:
		child.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(child)

func tip() -> Vector3:
	return to_global(Vector3(0,0,-P.END[equipped]))

func inspect() -> void:
	inspect_left = 0.0 if inspect_left > 0 else 2.45

func pose(p: Fighter,zoom: float,bob: float,delta: float) -> void:
	var k := p.kind
	var look := Vector2(p.yaw,p.pitch)
	if equipped != k:
		if equipped != -1:
			draw_time = .22
		equipped = k
		item.mesh = P.model(k,true)
		if not accessories.has(k):
			accessories[k] = [hand(k,true),hand(k,false),charm(k)]
		glove.mesh = accessories[k][0]
		palm.mesh = accessories[k][1]
		pendant.mesh = accessories[k][2]
		pendant.position = Vector3(-.107,-.056,-.157)
		last_view = look
		inspect_left = 0.0
	var display := P.material(k,true,2)
	display.set_shader_parameter("rounds",float(p.mags[k]))
	display.set_shader_parameter("reserve",float(p.mags[k])/Fighter.MAG[k])
	time += delta
	var active := p.fire or p.zoom or p.loading > 0 or p.recoil > .0 or p.hp <= 0
	inspect_left = 0.0 if active else maxf(0.,inspect_left-delta)
	inspect_weight = move_toward(inspect_weight,minf(1.,inspect_left*2.7),delta*(17. if active else 2.9))
	var inspect_mix := smoothstep(.0,1.,inspect_weight)
	draw_time = maxf(0.,draw_time-delta)
	var lower := pow(draw_time/.22,2.)
	var reset := sin(p.loading/Fighter.LOAD[k]*PI)
	var turn := (look-last_view).limit_length(.1)
	last_view = look
	swing = swing.lerp(turn*minf(1.,.015/maxf(.001,delta)),1.-exp(-delta*11.))
	var stride := Vector2(sin(p.step),cos(p.step*2))*bob
	var breath := sin(time*1.8)
	var shift := Vector2(.011*stride.x,.009*stride.y+.0025*breath)+swing*.32
	var base := Vector3(.308+shift.x,-.185+shift.y,-.446)
	var align_y: float = [.135,P.LEVEL[1],P.LEVEL[2],.286][k]
	base = base.lerp(Vector3(0,-align_y,-.302),zoom)
	var angle := Vector3(.045,.136,-.036+stride.x*.016+swing.x).lerp(Vector3.ZERO,zoom)
	base += Vector3(0.,-.20*lower-.088*reset,.042*p.recoil-.03*reset)
	angle += Vector3(.081*p.recoil+.29*reset-.33*lower,.48*reset,-reset*.81)
	position = base.lerp(Vector3(.326,-.105+breath*.014,-.52),inspect_mix)
	rotation = angle.lerp(Vector3(-.04,1.23+sin(time*2.)*.14,-.208+breath*.07),inspect_mix)
	glove.position = Vector3(-.19*reset,-.23*reset-.03*inspect_mix,-[.24,.49,.542,.582][k]+.092*reset)
	glove.rotation.z = reset*.89
	palm.position = Vector3(.0,0.,-.115)
	pendant.rotation = Vector3(-.38+sin(time*3.)*.19+stride.x*.43+p.recoil*.91,
		-.92+sin(time*2.)*.24+.72*inspect_mix,.05-.28*inspect_mix+.65*reset+swing.x*3.-.14*stride.x)

static func hand(k: int,left: bool) -> ArrayMesh:
	var g := Kit.new()
	var sign_x := -1.0 if left else 1.0
	var color: Color = P.PALETTE[k]
	var wrist := Vector3(sign_x*.13,-.162,.094)
	var elbow := Vector3(sign_x*.56,-.393,.44)
	var axis := (elbow-wrist).normalized()
	var rot := Basis(Quaternion(Vector3.UP,axis))
	g.beam(wrist,elbow,.149,P.NIGHT,14)
	for row in [[.042,.163,.062,P.INK],[.065,.17,.012,color],[.108,.183,.063,P.WHITE],
			[.13,.192,.018,P.INK],[.154,.202,.028,P.SLATE],[.154,.204,.008,P.GOLD],
			[.292,.222,.256,P.WHITE],[.22,.23,.026,P.SILVER],[.253,.232,.012,color]]:
		g.tube(wrist+axis*row[0],row[1],row[2],row[3],14,rot)
	g.oval(Vector3(.081*sign_x,-.116,.029),Vector3(.131,.151,.222),P.NIGHT,Basis(Vector3.RIGHT,.31),12)
	var angle := Basis(Vector3.BACK,sign_x*.39)
	g.oval(Vector3(.128*sign_x,-.107,.042),Vector3(.052,.137,.135),P.INK,angle,10)
	g.oval(Vector3(.139*sign_x,-.111,.039),Vector3(.041,.111,.114),P.SLATE,angle,10)
	for j in 3:
		g.patch(.159*sign_x,.009,-.069+j*.024,-.132,.015,.052,color if j<2 else P.WHITE,.004,.015)
	for i in 4:
		var t := float(i)
		var point := Vector3(.06*sign_x,-.117-t*.004,-.079+t*.041)
		if not left:
			point = Vector3(.022,-.102-t*.035,-.063+t*.012)
		var edge := point+Vector3(-sign_x*.074,.025,-.022)
		g.beam(point,edge,.043,P.INK,10)
		g.oval(point,Vector3.ONE*.049,P.SLATE)
		g.oval(edge,Vector3.ONE*.044,P.NIGHT)
	var start := Vector3(.106*sign_x,-.068,.068)
	var end := Vector3(.117*sign_x,.012,-.038)
	g.beam(start,end,.067,P.INK,12)
	g.oval(start,Vector3(.083,.077,.1),P.INK)
	g.oval(end,Vector3(.063,.063,.082),P.NIGHT)
	g.tube(start.lerp(end,.68),.07,.019,color,12,Basis(Quaternion(Vector3.UP,(end-start).normalized())))
	g.patch(sign_x*.148,.008,.013,-.011,.036,.026,P.SLATE,.006,.01)
	return g.finish(P.material(k,true,0))

static func charm(k: int) -> ArrayMesh:
	var g := Kit.new()
	var axis := Basis(Vector3.BACK,PI*.5)
	g.ring(Vector3.ZERO,.014,.003,P.SUN,12,axis)
	g.beam(Vector3(0,-.012,0),Vector3(-.02,-.057,0),.004,P.INK)
	g.oval(Vector3(-.017,-.049,0),Vector3.ONE*.016,P.GOLD)
	for j in 3:
		var points := PackedVector2Array()
		for i in 8:
			var a := i*PI*.25
			var size: float = [.046,.04,.023][j]*(1. if i%2==0 else .37)
			points.append(Vector2(cos(a)*size,sin(a)*size*1.15-.097))
		g.plate(-.018-j*.006,.007,points,[P.INK,P.SUN,P.PALETTE[k]][j],.002)
	g.oval(Vector3(-.035,-.097,0),Vector3.ONE*.013,P.WHITE)
	return g.finish(P.material(k,true,0))
