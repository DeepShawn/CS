extends Control
## One logical canvas for desktop, wide phones and tablets.
const HERO = preload("res://art/tide.png")
const Fighter = preload("res://src/fighter.gd")
const Match = preload("res://src/match.gd")
const Harbor = preload("res://src/harbor.gd")
const INK = Color("071831")
const BG = Color("0a213dee")
const CYAN = Color("48f3ef")
const SKY = Color("74caff")
const PALE = Color("bdd9eb")
const ORANGE = Color("ff8542")
const GOLD = Color("ffce4f")
const WHITE = Color("ffffff")
const RED = Color("ff636d")
const TEAM = [Color("46f1ff"),Color("ff8651")]
const TEAMS = ["逐浪  /  进攻", "赤霞  /  防守"]
const LEVELS = ["休闲","标准","精英"]
const Gallery = preload("res://src/gallery.gd")
const P = preload("res://src/projectors.gd")
var gallery: Gallery
var app
var screen := "menu"
var side := 0
var now := 0.0
var buttons := []
var font := SystemFont.new()
var latin: Font
var toast := ""
var expiry := 0.0
var hover := Vector2(-1,-1)
var W := 1280.0
var H := 720.0
var held := {}
var origin := Vector2.ZERO
var stick := Vector2.ZERO
var zoom_lock := false
var scores := false
var show_map := false
var tap_fire := false
var ip_before := ""
var was_loading := false
var local_ip := ""

func _ready() -> void:
	font.font_names = PackedStringArray(["Noto Sans CJK SC","Noto Sans SC","Droid Sans Fallback","sans-serif"])
	font.font_weight = 700
	latin = ThemeDB.fallback_font
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_process(DisplayServer.get_name() != "headless")

func _process(delta: float) -> void:
	now += delta
	if app.game and app.game.synced:
		if app.game.phase == Match.Phase.DONE and screen != "results":
			change("results")
		if screen == "shop" and not app.game.can_buy(app.game.local()):
			change("play")
		var loading: bool = app.game.my_view().loading > 0
		if loading and not was_loading:
			app.sound.play("load")
		was_loading = loading
	queue_redraw()

func reset() -> void:
	held.clear()
	stick = Vector2.ZERO
	zoom_lock = false
	tap_fire = false
	scores = false
	show_map = false

func round_reset() -> void:
	reset()
	if screen in ["results","shop"]:
		change("play")

func close_shop() -> void:
	if screen == "shop":
		change("play")

func change(value: String) -> void:
	reset()
	buttons.clear()
	if gallery:
		gallery.queue_free()
		gallery = null
	if value == "gallery":
		gallery = Gallery.new()
		app.add_child(gallery)
	screen = value
	if screen == "lan":
		local_ip = app.lan_address()
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED if value=="play" and not app.touch else Input.MOUSE_MODE_VISIBLE
	queue_redraw()

func back() -> void:
	match screen:
		"play":
			if scores or show_map:
				change("play")
			else:
				change("pause")
		"pause", "shop": change("play")
		"loading","joining","results": app.leave()
		"ip":
			app.ip = ip_before
			change("lan")
		"menu": get_tree().quit()
		_: change("menu")

func notice(value: String) -> void:
	toast = value
	expiry = now + 3

func sample(p: Fighter) -> PackedFloat32Array:
	var axis := Vector2.ZERO
	var firing := false
	var aiming := false
	var using := false
	if screen == "play" and not scores and not show_map and p.hp > 0:
		axis = stick
		axis.x += float(Input.is_key_pressed(KEY_D))-float(Input.is_key_pressed(KEY_A))
		axis.y += float(Input.is_key_pressed(KEY_S))-float(Input.is_key_pressed(KEY_W))
		firing = held.values().has("shoot") or tap_fire or Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT) and not app.touch
		aiming = zoom_lock or Input.is_mouse_button_pressed(MOUSE_BUTTON_RIGHT)
		using = held.values().has("use") or Input.is_key_pressed(KEY_E)
	tap_fire = false
	return PackedFloat32Array([axis.x,axis.y,p.yaw,p.pitch,float(firing),float(aiming),float(using)])

func look(amount: Vector2, touch_input: bool) -> void:
	if not app.game or not app.game.synced or app.game.local().hp <= 0:
		return
	var actor: Fighter = app.game.local()
	var factor: float = app.sensitivity * (.0049 if touch_input else .00265)
	if actor.zoom:
		factor *= .49
	actor.yaw = wrapf(actor.yaw - amount.x*factor,-PI,PI)
	actor.pitch = clampf(actor.pitch-amount.y*factor,-1.47,1.47)

func _input(event: InputEvent) -> void:
	if event is InputEventKey:
		if event.echo:
			return
		if event.keycode == KEY_TAB and screen == "play":
			scores = event.pressed
		if not event.pressed:
			return
		if event.keycode == KEY_ESCAPE:
			back()
		elif screen == "ip":
			if event.keycode == KEY_BACKSPACE:
				act("delete")
			elif event.keycode in [KEY_ENTER,KEY_KP_ENTER]:
				act("accept")
			elif event.unicode > 0 and "0123456789.".contains(String.chr(event.unicode)):
				act("num"+String.chr(event.unicode))
		elif screen == "play":
			match event.keycode:
				KEY_B: act("shop")
				KEY_Q,KEY_1,KEY_2: act("swap")
				KEY_R: act("reload")
				KEY_F: act("inspect")
				KEY_SPACE: act("jump")
				KEY_M: act("map")
				KEY_ENTER: act("watch")
		elif screen == "shop":
			if event.keycode == KEY_B:
				change("play")
			elif event.keycode in [KEY_1,KEY_2,KEY_3,KEY_4]:
				act("buy"+str(event.keycode-KEY_0))
	elif event is InputEventScreenTouch:
		point(event.index,event.position,event.pressed)
	elif event is InputEventScreenDrag:
		drag(event.index,event.position,event.relative)
	elif event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		if screen == "play" and not app.touch and not show_map and not scores:
			if event.pressed:
				if app.game.local().hp <= 0:
					act("watch")
				else:
					tap_fire = true
		else:
			point(-2,event.position,event.pressed)
	elif event is InputEventMouseMotion:
		hover = event.position
		if screen == "play" and not app.touch and not show_map and not scores:
			look(event.relative,false)
		elif held.has(-2):
			drag(-2,event.position,event.relative)

func point(index: int, pos: Vector2, down: bool) -> void:
	if not down:
		if held.get(index,"") == "move":
			stick = Vector2.ZERO
		held.erase(index)
		return
	if screen == "play" and (scores or show_map):
		if show_map and app.game.phase == Match.Phase.ROAM:
			for place in Harbor.LANDMARKS:
				var obj: Vector3 = Harbor.LANDMARKS[place]
				var q := Vector2(obj.x,obj.z) * (H*.41/333) + Vector2(W*.5,H*.49)
				if Rect2(q-Vector2(45,32),Vector2(90,54)).has_point(pos):
					if not app.game.travel(place):
						notice("先靠近地标点亮它，即可传送")
					break
		change("play")
		return
	for i in range(buttons.size()-1,-1,-1):
		if buttons[i][0].has_point(pos):
			var key: String = buttons[i][1]
			if key in ["shoot","use"]:
				held[index] = key
				tap_fire = key == "shoot"
			else:
				act(key)
			return
	if screen == "gallery":
		held[index] = "rotate"
	if screen != "play":
		return
	if app.game.local().hp <= 0:
		app.game.spectate()
	elif pos.x < W*.42 and pos.y > H*.34 and not held.values().has("move"):
		origin = pos
		held[index] = "move"
	elif pos.x >= W*.34:
		held[index] = "look"

func drag(index: int, pos: Vector2, relative: Vector2) -> void:
	if gallery and held.get(index,"") == "rotate":
		gallery.turn(relative)
		return
	if screen != "play":
		return
	match held.get(index,""):
		"move": stick = ((pos-origin)/61).limit_length()
		"look","shoot": look(relative,true)

func act(key: String) -> void:
	if screen != "play" or key in ["shop","pause"]:
		app.sound.play("ui")
	if key.begins_with("num"):
		if app.ip.length() < 15:
			app.ip += key.substr(3)
		return
	if key.begins_with("buy"):
		var item := int(key.substr(3))
		var p: Fighter = app.game.local()
		if p.money < Fighter.COST[item]:
			notice("点数不足")
		elif item == p.primary or item == 4 and p.shield == 50:
			notice("已装备")
		else:
			app.command(item)
		return
	if key.begins_with("view"):
		gallery.select(int(key.right(1)))
		return
	match key:
		"solo","lan","settings","pause","gallery": change(key)
		"recenter": gallery.select(gallery.slot)
		"scale": gallery.closeup = not gallery.closeup
		"inspect":
			if app.game.hands and app.game.local().hp>0:
				zoom_lock = false
				app.game.hands.inspect()
		"start": app.launch("solo",side)
		"host": app.launch("host",side)
		"join": app.launch("client",0)
		"roam": app.launch("roam",0)
		"ip":
			ip_before = app.ip
			change("ip")
		"delete": app.ip = app.ip.left(maxi(0,app.ip.length()-1))
		"clear": app.ip = ""
		"accept": change("lan")
		"exit": app.leave()
		"again":
			if app.game.mode != "client":
				app.game.score = [0,0]
				app.game.round_no = 0
				for pawn in app.game.players:
					pawn.money = 2600
					pawn.kills = 0
					pawn.deaths = 0
					pawn.hp = 0
				app.game.begin_round()
				change("play")
		"back": back()
		"team0": side = 0
		"team1": side = 1
		"level0","level1","level2": app.difficulty = int(key.right(1))
		"sound":
			app.sound.enabled = not app.sound.enabled
			app.sound.theme(not app.game)
		"quality":
			app.shadows = not app.shadows
			if app.game and app.game.world.sun:
				app.game.world.sun.shadow_enabled = app.shadows
		"minus","plus":
			app.sensitivity = clampf(app.sensitivity + (-.2 if key == "minus" else .2),.4,2.2)
		"touch": app.touch = not app.touch
		"shop":
			if app.game.can_buy(app.game.local()):
				change("shop")
			else:
				notice("仅可在准备期或开局 15 秒内于出生区补给")
		"map":
			show_map = not show_map
			Input.mouse_mode = Input.MOUSE_MODE_VISIBLE if show_map or app.touch else Input.MOUSE_MODE_CAPTURED
			stick = Vector2.ZERO
			held.clear()
		"board": scores = true
		"watch":
			if app.game.local().hp <= 0:
				app.game.spectate()
		"aim": zoom_lock = not zoom_lock
		"jump": app.command(5)
		"reload": app.command(6)
		"swap": app.command(7)
	if key in ["quality","sound","minus","plus"]:
		app.save_options()

func box(x: float,y: float,w: float,h: float,col: Color) -> void:
	draw_rect(Rect2(x,y,w,h),col)

func poly(points: Array, col: Color) -> void:
	draw_colored_polygon(PackedVector2Array(points),col)

func cut(x: float,y: float,w: float,h: float,col: Color,angle := 12.0) -> void:
	poly([Vector2(x+angle,y),Vector2(x+w,y),Vector2(x+w-angle,y+h),Vector2(x,y+h)], col)

func text_at(value: String, x: float,y: float, px := 23, paint := WHITE, align := 0, outline := 0, en := false) -> void:
	var typeface: Font = latin if en else font
	var length := typeface.get_string_size(value,HORIZONTAL_ALIGNMENT_LEFT,-1,px).x
	var start := Vector2(roundf(x-length*align*.5),roundf(y))
	if outline > 0:
		draw_string_outline(typeface,start,value,HORIZONTAL_ALIGNMENT_LEFT,-1,px,outline,Color("071831c0"))
	draw_string(typeface,start,value,HORIZONTAL_ALIGNMENT_LEFT,-1,px,paint)

func button(key: String, rect: Rect2, title: String, highlight := false, px := 22) -> void:
	var over: bool = rect.has_point(hover) and not app.touch
	var col := GOLD if highlight else Color("193956")
	if over:
		col = col.lightened(.15)
	cut(rect.position.x,rect.position.y,rect.size.x,rect.size.y,col,8)
	text_at(title,rect.get_center().x,rect.get_center().y+px*.35,px,INK if highlight else WHITE,1)
	buttons.append([rect,key])

func gradient(rect: Rect2, c1: Color, c2: Color, across := true) -> void:
	var p := rect.position
	var q := rect.end
	var points := PackedVector2Array([p,Vector2(q.x,p.y),q,Vector2(p.x,q.y)])
	draw_polygon(points,PackedColorArray([c1,c2 if across else c1,c2,c1 if across else c2]))

func emblem(p: Vector2,k: float) -> void:
	poly([p+Vector2(0,34)*k,p+Vector2(26,0)*k,p+Vector2(72,0)*k,p+Vector2(64,10)*k,p+Vector2(31,10)*k,p+Vector2(13,34)*k], WHITE)
	poly([p+Vector2(4,44)*k,p+Vector2(30,31)*k,p+Vector2(42,14)*k,p+Vector2(55,14)*k,p+Vector2(37,37)*k], CYAN)
	poly([p+Vector2(32,48)*k,p+Vector2(60,34)*k,p+Vector2(73,16)*k,p+Vector2(58,21)*k,p+Vector2(47,35)*k], ORANGE)

func _draw() -> void:
	W = size.x
	H = size.y
	buttons.clear()
	if screen in ["menu","solo","lan","settings","ip","loading","joining"]:
		background()
		if screen == "menu":
			menu()
		else:
			setup_panel()
	elif screen == "gallery":
		show_collection()
	elif app.game and app.game.synced:
		match screen:
			"play": hud(app.game)
			"pause": setup_panel()
			"shop": shop(app.game)
			"results": board(app.game,true)
	if toast and expiry > now:
		var length := font.get_string_size(toast,HORIZONTAL_ALIGNMENT_LEFT,-1,21).x+66
		cut((W-length)/2,H*.74,length,51,BG)
		text_at(toast,W/2,H*.74+34,21,WHITE,1)

func background() -> void:
	var dims := Vector2(HERO.get_size())
	var scaled := dims*maxf(W/dims.x,H/dims.y)*1.012
	var pos := Vector2((W-scaled.x)*.68,(H-scaled.y)*.26)
	draw_texture_rect(HERO,Rect2(pos,scaled),false)
	gradient(Rect2(0,0,W*.65,H), Color("051933e8"),Color("06244200"))
	gradient(Rect2(0,H*.65,W,H*.35),Color("081c3400"),Color("07182baf"),false)
	for i in 18:
		var at := Vector2(fposmod(i*119+now*(21+i%4*7),W),fposmod(i*173+now*(18+i%6*4),H))
		draw_set_transform(at,now*1.15+i,Vector2(1,.43+sin(now+i)*.15))
		draw_circle(Vector2.ZERO,3.8+(i%3)*1.3,Color("ffd7e5be"))
	draw_set_transform(Vector2.ZERO)
	emblem(Vector2(53,37),.64)
	text_at("T I D E   /   S H I F T",115,59,16,WHITE,0,0,true)
	if screen != "menu":
		box(0,0,W,H,Color("04132983"))

func menu() -> void:
	var x := maxf(W*.063,62)
	var y := H*.5-227
	var r := Rect2(W-111,29,61,56)
	cut(r.position.x,29,61,56,Color("071a34cf"),7)
	var center := r.get_center()
	draw_arc(center,11,0,TAU,24,WHITE,4,true)
	draw_circle(center,3,WHITE)
	for i in 8:
		var v := Vector2.from_angle(PI*i/4)
		draw_line(center+v*10,center+v*15,WHITE,4,true)
	buttons.append([r,"settings"])
	cut(W-321,29,198,56,Color("071a34e6"),8)
	emblem(Vector2(W-303,44),.56)
	text_at("装备图鉴",W-244,65,21,WHITE)
	buttons.append([Rect2(W-321,29,198,56),"gallery"])
	cut(x+8,y+8,33,5,CYAN,3)
	text_at("晴汐港    /    第七海区",x+52,y+17,17,WHITE)
	draw_set_transform_matrix(Transform2D(Vector2(1,0),Vector2(-.18,1),Vector2(x-7,y+124)))
	draw_string_outline(font,Vector2(1,3),"晴汐前线",HORIZONTAL_ALIGNMENT_LEFT,-1,95,5,Color("153c65"))
	draw_string_outline(font,Vector2.ZERO,"晴汐前线",HORIZONTAL_ALIGNMENT_LEFT,-1,95,3,WHITE)
	text_at("晴汐前线",0,0,95)
	cut(327,8,53,7,GOLD,4)
	cut(384,8,15,7,CYAN,4)
	draw_set_transform(Vector2.ZERO)
	text_at("T  I  D  E     S  H  I  F  T",x+6,y+166,20,CYAN,0,0,true)
	x -= 2
	y += 211
	for i in 3:
		var rect := Rect2(x-i*4,y+i*78,368,66)
		var active := i == 0
		var col := GOLD if active else Color("071c37dc")
		if rect.has_point(hover):
			col = col.lightened(.12)
		var ink := INK if active else WHITE
		cut(rect.position.x+3,rect.position.y+5,rect.size.x,rect.size.y,Color("04182c4f"))
		cut(rect.position.x,rect.position.y,rect.size.x,rect.size.y,col)
		var p := rect.position
		cut(p.x+1,p.y,16,66,ORANGE if active else CYAN,12)
		var c := p + Vector2(47,33)
		if i == 0:
			poly([c+Vector2(-7,-13),c+Vector2(13,0),c+Vector2(-7,13)],ink)
		elif i == 1:
			for j in [9,16,23]:
				draw_arc(c+Vector2(0,9),j,-2.32,-.82,21,ink,3,true)
			draw_circle(c+Vector2(0,9),3.2,ink)
		else:
			draw_arc(c,15,0,TAU,32,ink,2,true)
			poly([c+Vector2(-8,9),c+Vector2(-3,-3),c+Vector2(9,-9),c+Vector2(4,3)],ink)
		text_at(["单人作战","局域网联机","自由探索"][i],p.x+86,p.y+43,26,ink)
		text_at(["5 V 5","LAN","OPEN"][i],p.x+305,p.y+39,15,ink if active else PALE,2,0,true)
		draw_polyline(PackedVector2Array([p+Vector2(324,26),p+Vector2(331,33),p+Vector2(324,40)]),ink,2.5,true)
		buttons.append([rect,["solo","lan","roam"][i]])
	draw_circle(Vector2(61,H-37),4,CYAN)
	text_at("本地就绪",75,H-31,15,WHITE)
	text_at("V 0.2.0",164,H-32,14,PALE,0,0,true)
	draw_line(Vector2(W-329,H-39),Vector2(W-196,H-39),Color("ffffff8f"),1)
	text_at("07    /    汐   SHIO",W-54,H-32,17,WHITE,2,1)

func setup_panel() -> void:
	var pause := screen == "pause"
	if pause:
		box(0,0,W,H,Color("041329a9"))
	var x := W*.5-327
	var y := H*.5-278
	if screen in ["joining","loading"]:
		text_at("正在连接  "+app.ip if screen == "joining" else "正在进入晴汐港",W*.5,H*.51,32,WHITE,1,4)
		cut(W*.5-156,H*.51+33,312,5,INK,2)
		cut(W*.5-156,H*.51+33,130+113*sin(now*4),5,CYAN,2)
		if screen == "joining":
			button("back",Rect2(W*.5-91,H*.51+81,182,60),"取消")
		return
	cut(x-9,y-7,681,578,Color("05142780"),26)
	cut(x,y,666,556,Color("081d36f9"),26)
	cut(x+26,y,142,5,CYAN,4)
	var heading: String = {"pause":"对局设置","settings":"系统设置","solo":"单人作战","lan":"局域网联机","ip":"输入房主地址"}.get(screen,"")
	text_at(heading,x+57,y+69,34)
	button("back",Rect2(x+522,y+26,102,55),"返回",false,20)
	x += 48
	y += 107
	if screen in ["solo","lan"]:
		text_at("选择阵营" if screen == "solo" else "房主阵营    /    加入时自动分队",x+5,y+10,18,PALE)
		for i in 2:
			button("team"+str(i),Rect2(x+290*i,y+26,275,59),TEAMS[i],side==i)
		if screen == "solo":
			text_at("AI 难度",x+5,y+130,18,PALE)
			for i in 3:
				button("level"+str(i),Rect2(x+i*191,y+146,182,52),LEVELS[i],i==app.difficulty)
			text_at("信标争夺    /    5 对 5    ·    先赢 3 回合",x+6,y+251,21,CYAN)
			var tip := "前往 A 或 B，停下并长按交互启动上传。" if side == 0 else "守住 A 和 B，上传开始后到该点长按交互中断。"
			text_at(tip,x+6,y+293,20)
			text_at("每回合一条生命，准备期可购买装备。",x+6,y+324,18,PALE)
			button("start",Rect2(x,y+350,559,65),"开始对局",true,25)
		else:
			text_at("本机    "+local_ip,x+4,y+121,18,CYAN)
			button("host",Rect2(x,y+141,561,61),"创建房间",true)
			text_at("同一 Wi-Fi 下，输入房主显示的 IPv4 地址",x+5,y+254,19,PALE)
			button("ip",Rect2(x,y+274,339,63),app.ip if app.ip else "点击输入地址")
			button("join",Rect2(x+349,y+274,211,63),"加入房间",true)
			text_at("房主直接开局，最多 10 人，空位由 AI 接管。",x+3,y+397,18,PALE)
	elif screen == "ip":
		text_at(app.ip+"_",x+277,y+23,29,CYAN,1,0,true)
		for i in 12:
			var digit: String = ["1","2","3","4","5","6","7","8","9",".","0","退格"][i]
			button("num"+digit if i < 11 else "delete",Rect2(x+i%3*191,y+49+i/3*73,181,63),digit)
		button("clear",Rect2(x,y+348,181,63),"清空")
		button("accept",Rect2(x+191,y+348,372,63),"完成",true)
	else:
		text_at("视角灵敏度",x+6,y+32)
		button("minus",Rect2(x+261,y-8,74,58),"−")
		text_at("%d%%" % roundi(app.sensitivity*100),x+411,y+32,22,CYAN,1)
		button("plus",Rect2(x+491,y-8,74,58),"+")
		for i in 3:
			text_at(["音乐与音效","动态阴影","触屏按键"][i],x+6,y+106+i*69)
			button(["sound","quality","touch"][i],Rect2(x+326,y+68+i*69,237,56),"开启" if [app.sound.enabled,app.shadows,app.touch][i] else "关闭")
		if pause and app.local_net:
			text_at("联机对局继续中  ·  "+(app.address if app.game.mode=="host" else app.ip),x+3,y+319,17,CYAN)
		else:
			text_at("左侧移动  ·  右侧滑动瞄准  ·  按住开火键可拖动",x+6,y+319,18,PALE)
		if pause:
			button("exit",Rect2(x,y+354,229,62),"退出房间" if app.local_net else "退出对局")
			button("back",Rect2(x+244,y+354,315,62),"继续游戏",true)
		else:
			button("back",Rect2(x,y+354,559,62),"完成",true)
			text_at("Godot Engine   /   godotengine.org/license",W*.5,H*.5+326,16,PALE,1,2,true)

func hud(game: Match) -> void:
	var p := game.my_view()
	var roam := game.phase == Match.Phase.ROAM
	var mid := Vector2(W*.5,H*.5)
	if p.kind == 3 and game.zoom > .63 and p.hp>0:
		aurora_view(mid,game.zoom,p.mags[3])
	if show_map:
		full_map(game)
		return
	if scores and not roam:
		board(game,false)
		return
	if p.hurt > 0:
		for side_x in [0,1]:
			var red := Color(1,.1,.14,p.hurt*.6)
			gradient(Rect2(side_x*(W-237),0,237,H),red if side_x == 0 else Color.TRANSPARENT,Color.TRANSPARENT if side_x==0 else red)
	gradient(Rect2(0,0,W,119),Color("06193776"),Color("07153100"),false)
	gradient(Rect2(0,H-96,W,96),Color("07153100"),Color("0619378c"),false)
	markers(game)
	map_draw(game,Vector2(131,124),94,82 if not roam else 132,false)
	buttons.append([Rect2(34,28,194,194),"map"])
	cut(W-101,27,64,54,BG,8)
	for i in [0,1]:
		box(W-80+14*i,42,7,24,WHITE)
	buttons.append([Rect2(W-111,14,89,85),"pause"])
	if roam:
		cut(W*.5-163,23,326,53,BG)
		text_at("晴汐港   /   地标    %d  ·  6" % game.visits.size(),W*.5,58,22,CYAN,1)
		text_at("全岛探索完成" if game.visits.size()==6 else ("点击地图查看全岛" if app.touch else "按 M 查看全岛地图"),W*.5,107,18,WHITE,1,4)
	else:
		status(game)
		for i in game.feed.size():
			var entry: Array = game.feed[i]
			var killer: Fighter = game.players[entry[1]]
			var victim: Fighter = game.players[entry[2]]
			var line_y := 114+i*35
			cut(W-317,line_y-22,278,31,Color("071933c9"),6)
			text_at(killer.title(),W-206,line_y,16,TEAM[killer.team],2)
			text_at("◆" if entry[3] else "››",W-183,line_y,17,WHITE,1)
			text_at(victim.title(),W-160,line_y,16,TEAM[victim.team])
	if game.mode == "host":
		text_at("房主   "+app.address,43,247,17,WHITE,0,4)
		text_at("在线   %d / 10" % (1+game.room_clients.size()),43,273,17,CYAN,0,4)
	elif game.mode == "client":
		text_at("已连接   "+app.ip,43,247,17,CYAN,0,4)
	if p.hp > 0 and (not game.hands or game.hands.inspect_weight < .2):
		var cross := 6+p.recoil*7
		for v in [Vector2.UP,Vector2.RIGHT,Vector2.DOWN,Vector2.LEFT]:
			draw_line(mid+v*cross,mid+v*(cross+8),INK,5)
			draw_line(mid+v*cross,mid+v*(cross+8),WHITE,2)
			if p.hit > 0:
				var axis: Vector2 = v.rotated(PI/4)
				draw_line(mid+axis*11,mid+axis*21,GOLD if p.frag > 0 else RED,4,true)
		draw_circle(mid,2,INK)
		draw_circle(mid,1,CYAN)
		if p.frag>0:
			text_at("击 破   + 300",mid.x,mid.y+88,24,GOLD,1,5)
		if p.loading > 0:
			draw_arc(mid+Vector2(0,62),14,-PI/2,TAU*(1-p.loading/Fighter.LOAD[p.kind])-PI/2,32,WHITE,3,true)
		if game.can_use(p) and p.slot == game.me:
			var line: String = "长按交互" if app.touch else "按住 E"
			line += "  ·  启动上传" if p.team == 0 else "  ·  中断上传"
			cut(mid.x-150,mid.y+98,300,49,BG)
			text_at(line,mid.x,mid.y+130,20,WHITE,1)
			box(mid.x-140,mid.y+147,276,6,INK)
			if p.charge>0:
				box(mid.x-140,mid.y+147,p.charge*276,6,GOLD)
	vitals(p,game)
	if game.local().hp <= 0 and game.phase != Match.Phase.END:
		cut(mid.x-190,H-144,380,61,BG)
		text_at("观战   "+p.title()+"    /    点击切换",mid.x,H-105,21,TEAM[p.team],1)
	elif game.phase == Match.Phase.END:
		gradient(Rect2(0,mid.y-82,W*.5,161),Color("07183100"),BG)
		gradient(Rect2(W*.5,mid.y-82,W*.5,161),BG,Color("07183100"))
		var won := game.winner == game.local().team
		text_at("回合胜利" if won else "回合失利",mid.x,mid.y-5,46,GOLD if won else WHITE,1)
		text_at(Match.REASONS[game.reason],mid.x,mid.y+43,23,CYAN,1)
	else:
		if game.can_buy(p):
			var left := 283 if game.mode == "host" else 262
			button("shop",Rect2(35,left,191,56),("补给" if app.touch else "B  补给")+"    %d" % p.money,true,20)
		if app.touch:
			touch_panel(game)
		elif game.phase == Match.Phase.BUY:
			text_at("WASD 移动    空格 跳跃    左键 开火    右键 瞄准    R 换能    Q 切换    E 交互    TAB 战绩",mid.x,H-93,17,WHITE,1,4)

func status(game: Match) -> void:
	var x := W*.5
	cut(x-167,20,334,61,Color("061a34ec"))
	var alive := [0,0]
	for other in game.players:
		if other.hp>0:
			alive[other.team]+=1
	for i in 2:
		var p := x-164+i*251
		cut(p,20,83,61,TEAM[i])
		text_at(str(game.score[i]),p+42,63,35,INK,1,0,true)
		for j in 5:
			var dx := x-243+j*13 if i==0 else x+176+j*13
			cut(dx,36,12,26,TEAM[i] if j<alive[i] else Color("173458b0"),4)
	var sec := ceili(game.clock)
	text_at("%02d:%02d" % [sec/60,sec%60],x+2,62,32,RED if sec <= 8 else WHITE,1,0,true)
	buttons.append([Rect2(x-226,12,454,82),"board"])
	var line: String = "第 %d 回合    /    " % game.round_no + TEAMS[game.local().team]
	var tint := WHITE
	match game.phase:
		Match.Phase.BUY:
			line = "准备购买    /    "+TEAMS[game.local().team]
			tint = GOLD
		Match.Phase.SYNC:
			line = "信标 %s    /    上传中" % "AB"[game.active]
			tint = GOLD
	cut(x-138,87,276,37,Color("071933de"),7)
	text_at(line,x,113,18,tint,1)
	if game.phase == Match.Phase.BUY:
		var tip := "在 A 或 B 停下，长按交互启动上传" if game.local().team==0 else "守住 A 和 B，长按交互中断上传"
		cut(x-189,131,378,38,Color("061a34e9"),7)
		text_at(tip,x,157,18,WHITE,1)

func vitals(p: Fighter,game: Match) -> void:
	var y := H-66
	cut(40,y,271,48,BG,8)
	box(69,y+12,7,24,TEAM[p.team])
	box(60,y+21,25,6,TEAM[p.team])
	text_at(str(p.hp),98,y+35,28,WHITE,0,0,true)
	box(164,y+22,123,10,Color("456078"))
	if p.hp > 0:
		box(164,y+22,p.hp*1.23,10,TEAM[p.team] if p.hp > 30 else RED)
	for i in 5:
		box(164+i*25,y+12,23,6,SKY if p.shield>i*10 else Color("2f4b69"))
	if p.hp > 0 and game.local().hp>0:
		cut(W-389,y,89,48,Color("092340d2"),8)
		text_at("检视" if app.touch else "F  检视",W-343,y+31,17,WHITE,1)
		buttons.append([Rect2(W-395,y-4,350,58),"inspect"])
	cut(W-295,y,252,48,BG,8)
	text_at(Fighter.ITEMS[p.kind],W-271,y+32,21,CYAN)
	text_at("%02d" % p.mags[p.kind],W-150,y+35,33,WHITE if p.mags[p.kind] > 3 else ORANGE,2,0,true)
	text_at("/  %d" % p.reserves[p.kind],W-133,y+32,21,PALE,0,0,true)
	if game.phase == Match.Phase.LIVE and not game.can_buy(p):
		text_at("%d  点" % p.money,52,y-12,17,GOLD,0,4)

func touch_panel(game: Match) -> void:
	var at := origin if held.values().has("move") else Vector2(168,H-182)
	draw_circle(at,81,Color("081e395f"))
	draw_arc(at,78,0,TAU,64,Color("ffffff8e"),2.5,true)
	draw_circle(at+stick*56,33,Color("ffffff80"))
	if game.phase == Match.Phase.BUY:
		text_at("移动",at.x,at.y+7,19,WHITE,1,2)
		text_at("滑动转向",W*.62,H*.38,20,WHITE,1,4)
	radial("shoot",Vector2(W-99,H-239),64,"开火",true)
	radial("jump",Vector2(W-70,H-368),44,"跳跃")
	radial("aim",Vector2(W-194,H-366),43,"瞄准",zoom_lock)
	radial("swap",Vector2(W-323,H-380),41,"切换")
	radial("reload",Vector2(W-85,H-119),40,"换能")
	if game.can_use(game.local()):
		radial("use",Vector2(W-431,H-320),50,"交互",true)

func radial(key: String,p: Vector2,r: float,title: String,bright := false) -> void:
	draw_circle(p,r,Color("0a203e80") if bright else Color("061a345f"))
	draw_arc(p,r-4,0,TAU,48,GOLD if bright else Color("ffffffb0"),2,true)
	if held.values().has(key):
		draw_circle(p,r-8,Color("ffffff76"))
	var c := GOLD if bright else WHITE
	var q := p+Vector2(0,-8)
	if key in ["shoot","aim"]:
		var radius := 19 if key=="shoot" else 11
		draw_arc(q,radius,0,TAU,36,c,2.6,true)
		for d in [Vector2.UP,Vector2.DOWN,Vector2.LEFT,Vector2.RIGHT]:
			draw_line(q+d*(radius-5),q+d*(radius+4),c,2.4,true)
		draw_circle(q,5 if bright else 2,c)
	elif key=="reload":
		draw_arc(q,12,-.9,4.39,24,c,2.6,true)
		poly([q+Vector2(5,-14),q+Vector2(14,-14),q+Vector2(12,-4)],c)
	elif key=="jump":
		for j in 2:
			draw_polyline(PackedVector2Array([q+Vector2(-12,1),q+Vector2(0,-9),q+Vector2(12,1)]),c,3.,true)
			q.y += 9
	elif key=="swap":
		for d in [-1,1]:
			draw_polyline(PackedVector2Array([q+Vector2(-13*d,-5*d),q+Vector2(14*d,-5*d),q+Vector2(7*d,-12*d)]),c,3.,true)
	else:
		emblem(q+Vector2(-18,-13),.5)
	text_at(title,p.x,p.y+r*.59,17 if r>48 else 14,WHITE,1,2)
	buttons.append([Rect2(p-Vector2.ONE*r,Vector2.ONE*2*r),key])

func markers(game: Match) -> void:
	if not game.camera:
		return
	var cam := game.camera
	var p := game.my_view()
	var roaming := game.phase == Match.Phase.ROAM
	var points := Harbor.LANDMARKS.values() if roaming else Harbor.SITES
	for i in points.size():
		if not roaming and game.active != -1 and game.active != i:
			continue
		var title: String = Harbor.LANDMARKS.keys()[i] if roaming else "AB"[i]
		if roaming and game.visits.has(title):
			continue
		var at: Vector3 = points[i]+Vector3.UP*4.6
		if cam.is_position_behind(at):
			continue
		var distance := p.position.distance_to(points[i])
		var q := cam.unproject_position(at)
		if q.x<48 or q.x>W-48 or q.y>H*.73:
			continue
		q.y = maxf(q.y,190)
		var color := GOLD if i==0 or roaming else CYAN
		if roaming:
			text_at(title,q.x,q.y,17,color,1,4)
		else:
			cut(q.x-19,q.y-32,38,38,color,5)
			text_at(title,q.x,q.y-4,23,INK,1,0,true)
		text_at("%dm" % int(distance),q.x,q.y+27,16,WHITE,1,4,true)
	for other in game.players:
		if other == p or other.hp <= 0 or cam.is_position_behind(other.eye()):
			continue
		var dist := p.position.distance_to(other.position)
		var pos := other.position + Vector3.UP*2.24
		if dist > 60 or not cam.is_position_in_frustum(pos):
			continue
		var q := cam.unproject_position(pos)
		if p.team == other.team:
			poly([q-Vector2(6,7),q+Vector2(6,-7),q],TEAM[p.team])
			if dist<20:
				text_at(Fighter.NAMES[other.slot],q.x,q.y-13,16,WHITE,1,3)
		elif game.wall(p.eye(),other.eye()).is_empty():
			poly([q-Vector2(7,10),q+Vector2(7,-10),q],RED)

func map_draw(game: Match, center: Vector2, radius: float, meters: float, large: bool) -> void:
	var area := Rect2(center-Vector2.ONE*radius, Vector2.ONE*radius*2)
	var pawn := game.my_view()
	var from := Vector2.ZERO if large else Vector2(pawn.position.x,pawn.position.z)
	var scale_map := radius/meters
	box(area.position.x-3,area.position.y-3,area.size.x+6,area.size.y+6,Color("e0ffffa4"))
	draw_rect(area,Color("09233fea"))
	for i in range(1,8):
		draw_line(area.position+Vector2(0,i*radius/4),area.position+Vector2(radius*2,i*radius/4),Color("7bcbda21"))
		draw_line(area.position+Vector2(i*radius/4,0),area.position+Vector2(i*radius/4,radius*2),Color("7bcbda21"))
	for footprint in game.world.solids:
		var shape := Rect2((footprint.position-from)*scale_map+center,footprint.size*scale_map)
		if shape.intersects(area):
			draw_rect(shape.intersection(area),Color("45617b"))
	if game.phase == Match.Phase.ROAM or large:
		for place in Harbor.LANDMARKS:
			var obj: Vector3 = Harbor.LANDMARKS[place]
			var q := (Vector2(obj.x,obj.z)-from)*scale_map+center
			if area.has_point(q):
				var color := CYAN if game.visits.has(place) else GOLD
				draw_circle(q,5,color)
				if large:
					text_at(place,q.x,q.y-9,17,color,1,3)
	if game.phase != Match.Phase.ROAM:
		for i in 2:
			var p3: Vector3 = Harbor.SITES[i]
			var q := (Vector2(p3.x,p3.z)-from)*scale_map+center
			if area.has_point(q):
				draw_circle(q,11,GOLD if i==0 else CYAN)
				text_at("AB"[i],q.x,q.y+6,15,INK,1,0,true)
	for p in game.players:
		var q := (Vector2(p.position.x,p.position.z)-from)*scale_map+center
		if p.hp<=0 or not area.has_point(q):
			continue
		if p == pawn:
			var v := Vector2(-sin(p.yaw),-cos(p.yaw))
			poly([q+v*12,q-v*6+v.orthogonal()*7,q-v*6-v.orthogonal()*7],WHITE)
			draw_circle(q,3,INK)
		elif p.team == pawn.team or p.marked > 0:
			draw_circle(q,4,TEAM[p.team] if p.team==pawn.team else RED)
	text_at("N",area.end.x-12,area.position.y+18,13,WHITE,1,2,true)

func full_map(game: Match) -> void:
	box(0,0,W,H,Color("071831db"))
	map_draw(game,Vector2(W*.5,H*.49),H*.41,333,true)
	text_at("晴汐港    /    640 m",W*.5,H*.053,21,CYAN,1)
	var hint: String = "点击已点亮的地标传送    /    点击空白处关闭" if game.phase == Match.Phase.ROAM else "点击空白处关闭   /   M"
	text_at(hint,W*.5,H*.96,19,WHITE,1)

func shop(game: Match) -> void:
	box(0,0,W,H,Color("071628bb"))
	var x := W*.5-430
	var y := H*.5-269
	cut(x-27,y-23,921,584,Color("061b34f7"),30)
	text_at("回合补给",x+27,y+43,35)
	var p := game.local()
	text_at("余额   %d" % p.money,x+822,y+42,26,GOLD,2)
	var desc := ["", "连发迅速   /   32 发", "均衡输出   /   24 发", "高倍率瞄准   /   6 发", "额外吸收 50 点伤害"]
	var names := ["","速射型","脉冲型","聚能型","防御型"]
	for k in range(1,5):
		var pos := Vector2(x+18+(k-1)%2*420,y+82+(k-1)/2*170)
		var owned := p.primary == k or (k == 4 and p.shield == 50)
		var c := CYAN if owned else GOLD if p.money >= Fighter.COST[k] else PALE
		var rect := Rect2(pos,Vector2(404,152))
		cut(pos.x,pos.y,404,152,Color("21486a") if rect.has_point(hover) else Color("163451"))
		if k<4:
			artwork(k,Rect2(pos+Vector2(184,0),Vector2(210,101)),.78)
			gradient(Rect2(pos+Vector2(183,0),Vector2(149,102)),Color("163451"),Color("16345100"))
			gradient(Rect2(pos+Vector2(183,64),Vector2(212,37)),Color("16345100"),Color("163451"),false)
		else:
			emblem(pos+Vector2(281,23),1.)
		cut(pos.x+7,pos.y,11,152,c,8)
		text_at("%02d" % k,pos.x+39,pos.y+39,18,c,0,0,true)
		text_at(Fighter.ITEMS[k],pos.x+82,pos.y+46,29)
		text_at(names[k],pos.x+166,pos.y+44,18,PALE)
		text_at(desc[k],pos.x+39,pos.y+86,19,PALE)
		text_at("已装备" if owned else "%d 点" % Fighter.COST[k],pos.x+362,pos.y+127,23,c,2)
		buttons.append([rect,"buy"+str(k)])
	text_at("淘汰后下回合重购    /    仅保留一件主装备",x+22,y+490,18,PALE)
	button("back",Rect2(x+574,y+446,258,67),"返回战场",true)

func board(game: Match, results: bool) -> void:
	box(0,0,W,H,Color("041429ec"))
	var x := W*.5
	var y := H*.5-260
	var title := "对局战绩"
	if results:
		title = "本场胜利" if game.score[game.local().team] == 3 else "本场失利"
	text_at(title,x,y+33,36,GOLD,1)
	for i in 2:
		var left := x-507+i*520
		cut(left,y+64,496,66,TEAM[i])
		text_at(TEAMS[i],left+30,y+107,24,INK)
		text_at(str(game.score[i]),left+451,y+108,31,INK,2,0,true)
		text_at("队员",left+28,y+169,18,PALE)
		text_at("击破       出局       点数",left+450,y+169,18,PALE,2)
		for j in 5:
			var actor := game.players[5*i+j]
			var top := y+183+49*j
			cut(left,top,490,44,Color("1c4e69") if actor.slot==game.me else Color("112c49"),6)
			var c := WHITE if actor.hp>0 or results else Color("8197ac")
			text_at(actor.title(),left+28,top+30,19,c)
			text_at(str(actor.kills),left+270,top+30,20,c,1,0,true)
			text_at(str(actor.deaths),left+342,top+30,20,c,1,0,true)
			text_at(str(actor.money),left+451,top+30,20,c,2,0,true)
	if results:
		button("exit",Rect2(x-303,y+466,287,64),"返回主界面")
		if game.mode != "client":
			button("again",Rect2(x+16,y+466,287,64),"再来一场",true)
		else:
			text_at("等待房主开始下一场",x+36,y+508,22,CYAN)
	else:
		text_at("点击关闭   /   TAB",x,y+503,19,PALE,1)

func artwork(k: int,rect: Rect2,alpha: float) -> void:
	var full := P.WRAPS.get_size()
	var h := full.y*.234
	var w := minf(full.x,h*rect.size.aspect())
	draw_texture_rect_region(P.WRAPS,rect,Rect2((full.x-w)*.5,full.y*(k*.25+.008),w,h),Color(1,1,1,alpha))

func show_collection() -> void:
	var k := gallery.slot
	var color := gallery.accent
	var names := ["白羽","风铃","星潮","极光","汐","琉璃"]
	var serial := ["FEATHER","BREEZE","TIDAL","AURORA","SHIO","RURI"]
	var details := ["轻型  /  14","速射  /  32","脉冲  /  24","聚能  /  06","逐浪  /  进攻","赤霞  /  防守"]
	gradient(Rect2(0,0,W,151),Color("041127ce"),Color("04112700"),false)
	gradient(Rect2(0,H-182,W,182),Color("04112700"),Color("041127fd"),false)
	button("back",Rect2(47,33,123,54),"‹   返回",false,20)
	emblem(Vector2(198,43),.72)
	text_at("晴汐档案",272,69,24,WHITE)
	text_at("COLLECTION     /     %02d    —    06" % (k+1),W-52,62,16,PALE,2,0,true)
	cut(60,132,33,5,color,3)
	text_at(serial[k],108,141,19,color,0,0,true)
	text_at(names[k],55,211,61,WHITE,0,2)
	text_at(details[k],63,251,21,PALE,0,2)
	text_at("拖动旋转模型",66,H-148,18,PALE,0,1)
	var zoom_title := ("还原" if gallery.closeup else "放大") if k<4 else ("半身" if gallery.closeup else "全身")
	button("scale",Rect2(W-352,H-182,137,51),zoom_title,false,19)
	button("recenter",Rect2(W-204,H-182,140,51),"复位",false,19)
	var thumb := minf((W-124)/6.-10.,230.)
	var start := (W-(thumb+10)*6+10)*.5
	for j in 6:
		var at := Vector2(start+j*(thumb+10),H-111)
		var rect := Rect2(at,Vector2(thumb,79))
		var active := j==k
		var tint: Color = P.PALETTE[j] if j<4 else TEAM[j-4]
		box(at.x,at.y,thumb,79,INK)
		if j<4:
			artwork(j,rect,1. if active else .67)
		else:
			gradient(rect,Color("102443"),Color(tint,.55))
			emblem(at+Vector2(thumb-78,16),.91)
		gradient(Rect2(at,Vector2(thumb*.74,79)),Color("071127ff"),Color("07112700"))
		text_at("%02d" % (j+1),at.x+14,at.y+25,15,tint,0,2,true)
		text_at(names[j] if j<4 else ["逐浪","赤霞"][j-4],at.x+14,at.y+59,23,WHITE,0,2)
		if active:
			draw_rect(rect.grow(2),WHITE,false,2.)
			box(at.x-3,at.y+80,thumb+6,5,tint)
		buttons.append([rect,"view"+str(j)])

func aurora_view(center: Vector2,zoom: float,count: int) -> void:
	# The purple lens expands into a full-screen visor, keeping the HUD readable.
	var f := smoothstep(.63,.95,zoom)
	var radius := H*(.52-.112*f)
	var violet := Color("ff68c3",f)
	var night := Color("080e28",f*.85)
	var start := Vector2.RIGHT
	for i in 72:
		var end := Vector2.from_angle(TAU*(i+1)/72.)
		poly([center+start*radius,center+end*radius,center+end*W,center+start*W],night)
		if i%3 == 0:
			draw_line(center+start*(radius-5),center+start*(radius-16),Color(WHITE,.72*f),2,true)
		start = end
	draw_arc(center,radius,0,TAU,100,Color("31193e",f),10.,true)
	draw_arc(center,radius,0,TAU,100,violet,2.,true)
	for s in [-1,1]:
		draw_arc(center,radius+14,PI*(.5+.5*s)-.46,PI*(.5+.5*s)+.46,40,violet,4.,true)
		for t in [-1,1]:
			var point := center+Vector2(s*.36,t*.36)*radius
			draw_polyline(PackedVector2Array([point-Vector2(15*s,0),point,point-Vector2(0,15*t)]),Color(violet,.82*f),2.5,true)
		draw_line(center+Vector2(s*radius,0),center+Vector2(s*68,0),Color("150f38",.55*f),1.8,true)
	for i in 6:
		cut(center.x+(i-3)*19,center.y+radius*.69,16,7,violet if i<count else Color("271638",f),3)
