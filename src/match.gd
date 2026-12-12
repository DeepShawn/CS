extends Node3D
## One deterministic arena, simulated by the offline player or the LAN host.
const Fighter = preload("res://src/fighter.gd")
const Harbor = preload("res://src/harbor.gd")
const Models = preload("res://src/models.gd")
const Geo = preload("res://src/geometry.gd")
enum Phase { BUY, LIVE, SYNC, END, DONE, ROAM }
const BUY_SECONDS := 10.0
const ROUND_SECONDS := 115.0
const SYNC_SECONDS := 35.0
const REASONS := ["", "对方全员出局", "守住了两座信标", "信号上传完成", "防守方中断上传"]
const CODES := ["JUMP","RELOAD","SWAP"]
var app
var world: Harbor
var players: Array[Fighter] = []
var me := 0
var watched := 0
var mode := "solo"
var side := 0
var phase := Phase.BUY
var clock := 0.0
var score := [0,0]
var round_no := 0
var active := -1
var winner := -1
var reason := 0
var attack_site := 0
var camera: Camera3D
var hands: MeshInstance3D
var equipped := -1
var zoom := 0.0
var bob := 0.0
var elapsed := 0.0
var last_second := 0
var feed := []
var visits := {}
var beacon := ""
var synced := false
var next_packet := 0.0
var pending_fire := false
var bot_level := 1
var room_clients := {}
var cosmetics := true

func setup(controller, type: String, faction: int) -> void:
	app = controller
	mode = type
	side = faction
	bot_level = app.difficulty
	me = faction * 5
	watched = me
	cosmetics = DisplayServer.get_name() != "headless"
	world = Harbor.new()
	add_child(world)
	world.create(app.shadows)
	for id in (1 if mode == "roam" else 10):
		var pawn := Fighter.new()
		add_child(pawn)
		pawn.make(id)
		players.append(pawn)
		if cosmetics:
			pawn.steps = AudioStreamPlayer3D.new()
			pawn.steps.position = Vector3.UP*.2
			pawn.steps.max_distance = 22
			pawn.steps.unit_size = 4.5
			pawn.steps.volume_db = -13
			pawn.add_child(pawn.steps)
	if cosmetics:
		camera = Camera3D.new()
		camera.near = .035
		camera.far = 970
		camera.fov = 73
		camera.current = true
		add_child(camera)
		hands = MeshInstance3D.new()
		hands.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		camera.add_child(hands)
	if mode != "client":
		players[me].bot = false
		synced = true
		begin_round()
	elif cosmetics:
		camera.position = Vector3(0,8,53)

func local() -> Fighter:
	return players[me]

func my_view() -> Fighter:
	return players[watched]

func begin_round() -> void:
	round_no += 1
	phase = Phase.BUY
	clock = BUY_SECONDS
	winner = -1
	active = -1
	reason = 0
	attack_site = (round_no + randi_range(0,1))%2
	feed.clear()
	watched = me
	for actor in players:
		var i := actor.slot % 5
		var point := Vector3([0,-3,3,-6,6][i], .04, (50.0 + (i%2)*2.3) * (1-actor.team*2))
		actor.spawn(point)
	if mode == "roam":
		phase = Phase.ROAM
		clock = 0
		local().money = 9999
		local().primary = 2
		local().kind = 2
	app.ui.round_reset()

func at_site(actor: Fighter) -> int:
	for i in 2:
		if actor.position.distance_squared_to(Harbor.SITES[i]) < 25:
			return i
	return -1

func can_use(actor: Fighter) -> bool:
	if actor.hp <= 0:
		return false
	if phase == Phase.LIVE and actor.team == 0:
		return at_site(actor) >= 0
	return phase == Phase.SYNC and actor.team == 1 and at_site(actor) == active

func can_buy(actor: Fighter) -> bool:
	return actor.hp > 0 and (phase == Phase.BUY or phase == Phase.ROAM or
		(phase == Phase.LIVE and clock >= ROUND_SECONDS-15 and actor.position.distance_to(Vector3(0,0,50-actor.team*100)) < 14))

func finish(team: int, why: int) -> void:
	winner = team
	reason = why
	score[winner] += 1
	for actor in players:
		actor.money = mini(9900, actor.money + (2700 if actor.team == team else 1950))
		actor.clear_controls()
		actor.charge = 0
	phase = Phase.END
	clock = 4.0
	app.sound.play("win" if local().team == team else "loss")

func objective(delta: float) -> void:
	var living := [0,0]
	for actor in players:
		if actor.hp <= 0:
			continue
		living[actor.team] += 1
		if actor.action and can_use(actor) and not actor.fire and actor.velocity.length_squared() < .5:
			actor.charge += delta / (2.35 if actor.team == 0 else 3.25)
			if actor.charge >= 1:
				actor.charge = 0.0
				if actor.team == 0:
					active = at_site(actor)
					phase = Phase.SYNC
					clock = SYNC_SECONDS
					app.sound.play("upload")
					for pawn in players:
						pawn.rethink = 0
						pawn.think = 0
						pawn.charge = 0
				else:
					finish(1,4)
				return
		else:
			actor.charge = 0
	if living[1] == 0:
		finish(0,1)
	elif living[0] == 0 and phase == Phase.LIVE:
		finish(1,1)
	elif clock <= 0:
		if phase == Phase.SYNC:
			finish(0,3)
		else:
			finish(1,2)

func choose(which: int, command: int) -> void:
	if which < 0 or which >= players.size():
		return
	var p := players[which]
	if p.hp <= 0 or phase in [Phase.END,Phase.DONE]:
		return
	if command > 0 and command <= 4 and can_buy(p):
		if p.purchase(command):
			if phase == Phase.ROAM:
				p.money = 9999
			if me == which:
				app.sound.play("buy")
	elif command == 5:
		p.jump = true
	elif command == 6:
		p.reload_item()
	elif command == 7:
		p.cycle()

func input_frame(which: int, values: PackedFloat32Array) -> void:
	if values.size() != 7:
		return
	for n in values:
		if not is_finite(n):
			return
	var p := players[which]
	if p.hp <= 0 or phase in [Phase.END,Phase.DONE]:
		return
	p.last_input = elapsed
	p.move = Vector2(values[0],values[1]).limit_length(1)
	p.yaw = wrapf(values[2], -PI, PI)
	p.pitch = clampf(values[3],-1.47,1.47)
	p.fire = values[4] > 0
	p.zoom = values[5] > 0
	p.action = values[6] > 0

func tick(delta: float) -> void:
	if not synced:
		return
	elapsed += delta
	next_packet -= delta
	var input: PackedFloat32Array = app.ui.sample(local())
	input_frame(me,input)
	if mode == "client":
		# A tap can fit between two network updates on a high refresh display.
		pending_fire = pending_fire or input[4] > 0
		if next_packet <= 0:
			input[4] = float(pending_fire)
			app.send_input(input)
			pending_fire = false
			next_packet = .0333
		for actor in players:
			actor.velocity = actor.net_vel
			actor.position = actor.position.lerp(actor.net_at + actor.net_vel*.019, minf(1,delta*23))
	elif not (app.ui.screen == "pause" and mode != "host"):
		simulate(delta)
		if mode == "host" and next_packet <= 0:
			next_packet = .05
			if not room_clients.is_empty():
				app.publish(pack())
	if local().hp > 0:
		watched = me
	elif my_view().hp <= 0:
		spectate()
	if phase == Phase.SYNC and ceili(clock) != last_second:
		last_second = ceili(clock)
		app.sound.play("tick")
	if not feed.is_empty() and feed.front()[0] <= elapsed:
		feed.pop_front()

func simulate(delta: float) -> void:
	if phase == Phase.DONE:
		return
	if phase != Phase.ROAM:
		clock = maxf(0,clock - delta)
	if phase == Phase.END:
		if clock == 0.0:
			if score.max() >= 3:
				phase = Phase.DONE
			else:
				begin_round()
		return
	if phase == Phase.BUY:
		if clock == 0:
			for actor in players:
				actor.equip_bot()
			phase = Phase.LIVE
			clock = ROUND_SECONDS
			app.sound.play("go")
			app.ui.close_shop()
		else:
			return
	for actor in players:
		if actor.hp <= 0:
			continue
		actor.tick(delta)
		if actor.bot:
			decide(actor,delta)
		elif actor.slot != me and elapsed - actor.last_input > .45:
			actor.clear_controls()
		actor.walk(delta,world.pads,phase == Phase.ROAM)
		if actor.position.y < -6:
			actor.position = Vector3(0,1,45-actor.team*90)
		if actor.fire and actor.loading <= 0 and actor.cooldown <= 0 and actor.mags[actor.kind] > 0:
			shoot(actor)
	if phase == Phase.ROAM:
		explore()
	else:
		objective(delta)

func explore() -> void:
	var actor := local()
	actor.reserves[actor.kind] = 99
	for place in Harbor.LANDMARKS:
		if actor.position.distance_to(Harbor.LANDMARKS[place]) < 4 and not visits.has(place):
			visits[place] = true
			beacon = place
			app.sound.play("upload")
			app.ui.notice("已点亮  " + place + "   %d / 6" % visits.size())
			break

func travel(place: String) -> bool:
	if phase != Phase.ROAM or not visits.has(place):
		return false
	var p := local()
	p.position = Harbor.LANDMARKS[place] + Vector3(0,.6,3.1)
	p.velocity = Vector3.ZERO
	p.pitch = 0
	p.yaw = 0
	app.sound.play("upload")
	app.ui.notice("已抵达  " + place)
	return true

func spectate() -> void:
	for i in players.size():
		var k := (watched+i+1)%players.size()
		if players[k].hp > 0 and players[k].team == local().team:
			watched = k
			return

func wall(from: Vector3, to: Vector3) -> Dictionary:
	var ray := PhysicsRayQueryParameters3D.create(from,to,1)
	return get_world_3d().direct_space_state.intersect_ray(ray)

func shoot(actor: Fighter) -> void:
	var kind := actor.kind
	actor.cooldown = Fighter.GAP[kind]
	actor.mags[kind] -= 1
	var start := actor.eye()
	var direction := actor.forward()
	var spread: float = [.005, .011, .004, .002][kind]
	if actor.bot:
		spread = [.053, .032, .018][bot_level]
	elif actor.zoom:
		spread *= .21
	elif actor.move.length() > .5:
		spread *= 2
	direction = (direction + Vector3(randf_range(-spread,spread),randf_range(-spread,spread),randf_range(-spread,spread))).normalized()
	var end := start + direction*160
	var hit_world := wall(start,end)
	if hit_world:
		end = hit_world.position
	var best := start.distance_to(end)
	var victim := -1
	var crit := false
	# Resolve the nearest hurt volume along the ray, stopping at level geometry.
	for other in players:
		if other.team == actor.team or other.hp <= 0:
			continue
		var along := (other.eye()-start).dot(direction)
		if along < 0 or along > best + 1.9:
			continue
		var delta := Geometry3D.get_closest_points_between_segments(start,end,
			other.position+Vector3.UP*.34,other.position+Vector3.UP*1.72)
		var dist := start.distance_to(delta[0])
		var high: bool = delta[0].y - other.position.y > 1.55
		if delta[0].distance_squared_to(delta[1]) < (.116 if high else .167) and dist < best:
			best = dist
			victim = other.slot
			crit = high
	if victim >= 0:
		var target := players[victim]
		var amount: int = Fighter.POWER[kind] * (2 if crit else 1)
		var absorbed := mini(amount, target.shield)
		target.shield -= absorbed
		target.hp = maxi(0,target.hp-amount+absorbed)
		end = start + direction*best
		if target.hp == 0:
			target.deaths += 1
			target.charge = 0
			actor.kills += 1
			actor.money = mini(9900,actor.money + 300)
			target.clear_controls()
	var killed := victim >= 0 and players[victim].hp == 0
	effect(actor.slot,end,victim,killed,crit)
	if mode == "host" and not room_clients.is_empty():
		app.send_effect(actor.slot,end,victim,killed,crit)

func effect(id: int, end: Vector3, victim: int, killed: bool, crit: bool) -> void:
	var actor := players[id]
	actor.recoil = 1.0
	actor.marked = .83
	if victim >= 0:
		players[victim].hurt = 1.0
		actor.hit = 1.0
		if killed:
			actor.frag = 1.0
			feed.append([elapsed+4, actor.slot, victim,crit])
			if feed.size()>4:
				feed.pop_front()
	if not cosmetics:
		return
	if killed and id == watched:
		app.sound.play("frag")
	elif victim == watched:
		app.sound.play("hurt")
	elif victim >= 0 and id == watched:
		app.sound.play("hit")
	var distance := my_view().position.distance_to(actor.position)
	if distance < 67:
		app.sound.play("pulse"+str(actor.kind), -minf(distance*.65, 33))
	if distance > 92 and victim != watched:
		return
	var g = Geo.new()
	var color := Models.TEAL if actor.team == 0 else Models.ORANGE
	var basis := Basis(Vector3.UP,actor.yaw) * Basis(Vector3.RIGHT,actor.pitch)
	var start := actor.eye()+basis*Vector3(.23,-.19,-.81)
	g.beam(start,end,.018,color,4)
	g.oval(start,Vector3.ONE*.125,Color("ffdf80"), Basis.IDENTITY,6)
	for i in (11 if killed else 4):
		var offset := Vector3(randf_range(-1,1),randf_range(-.5,1),randf_range(-1,1))
		g.box(end + offset * (.61 if killed else .19),Vector3.ONE*(.117 if killed else .043),color)
	var burst := g.attach(self,"Pulse",true)
	get_tree().create_timer(.095 if killed else .055).timeout.connect(burst.queue_free)

func decide(actor: Fighter, delta: float) -> void:
	actor.think -= delta
	actor.rethink -= delta
	actor.reaction -= delta
	actor.fire = false
	actor.action = can_use(actor)
	var i := actor.slot%5
	if actor.think <= 0:
		actor.think = randf_range(.14,.23)
		var closest := 48.0
		var enemy := -1
		for other in players:
			if other.hp <= 0 or other.team == actor.team:
				continue
			var dist := actor.position.distance_to(other.position)
			if dist >= closest or not wall(actor.eye(),other.eye()-Vector3.UP*.29).is_empty():
				continue
			closest = dist
			enemy = other.slot
		if actor.target != enemy and enemy != -1:
			actor.reaction = [.85,.49,.28][bot_level]+randf_range(0,.28)
		actor.target = enemy
		if actor.rethink <= 0:
			var site := attack_site if actor.team == 0 else i%2
			if phase == Phase.SYNC:
				site = active
			elif i == 4 and actor.team == 0:
				site = 1-attack_site
			var goal: Vector3 = Harbor.SITES[site]
			if actor.team == 1 and phase == Phase.LIVE:
				goal += Vector3((i-2)*1.25,0, -5 if i < 2 else 4)
				if i == 2 and clock > 96:
					goal = Vector3(4,0,5)
			elif actor.team == 0 and phase == Phase.SYNC:
				goal += Vector3(-6 if i%2 == 0 else 6, 0, 3 if i < 3 else -4)
			elif actor.team == 0 and i == 3 and clock > 107:
				goal = Vector3(-4,0,4)
			else:
				goal += Vector3(i%3-1,0,i%2)
			actor.path = world.route(actor.position,goal)
			actor.next = 1
			actor.rethink = randf_range(1.35,2.3)
	var way := Vector3.ZERO
	while actor.next < actor.path.size():
		var coord := actor.path[actor.next]
		way = Vector3(coord.x-actor.position.x,0,coord.y-actor.position.z)
		if way.length_squared() > .43:
			break
		actor.next += 1
		way = Vector3.ZERO
	var aim := way
	if actor.target >= 0 and players[actor.target].hp > 0:
		var enemy := players[actor.target]
		aim = enemy.eye() - actor.eye() - Vector3.UP*.33
		if actor.reaction <= 0 and not actor.action:
			actor.fire = actor.forward().dot(aim.normalized()) > .995
			if phase != Phase.SYNC or actor.team == 0:
				way = Vector3.ZERO
	if aim.length_squared() > .01:
		actor.yaw = lerp_angle(actor.yaw,atan2(-aim.x,-aim.z), minf(1,delta*11))
		actor.pitch = lerpf(actor.pitch, asin(clampf(aim.normalized().y,-1,1)),minf(1,delta*11))
	var direction := way.rotated(Vector3.UP,-actor.yaw).normalized()
	actor.move = Vector2.ZERO if actor.action else Vector2(direction.x,direction.z)*.88
	if actor.reserves[actor.kind] <= 0 and actor.mags[actor.kind] <= 0:
		actor.cycle()

func _process(delta: float) -> void:
	if not synced or (app.ui.screen == "pause" and mode in ["roam","solo"]):
		return
	for actor in players:
		var foot := floori(actor.step/PI)
		actor.animate(delta,actor.slot == watched)
		if cosmetics and app.sound.enabled and actor.hp > 0 and floori(actor.step/PI) != foot:
			if absf(actor.velocity.y) < .18 and phase in [Phase.LIVE, Phase.SYNC, Phase.ROAM]:
				actor.steps.stream = app.sound.clips["step"+str(foot%2)]
				actor.steps.play()
	if not cosmetics:
		return
	var p := my_view()
	var aim := p.zoom and p.loading <= 0 and p.hp > 0
	zoom = lerpf(zoom,1 if aim else 0,minf(1,delta*14))
	bob = lerpf(bob,clampf(Vector2(p.velocity.x,p.velocity.z).length()/7,0,1), minf(1,delta*12))
	camera.position = p.eye()+Vector3.UP*(sin(p.step*2)*bob*.027 if p.hp > 0 else -.64)
	camera.rotation = Vector3(p.pitch+p.recoil*.017,p.yaw,0)
	camera.fov = lerpf(73,29 if p.kind == 3 else 54,zoom)
	hands.visible = p.hp > 0
	if equipped != p.kind:
		hands.mesh = Models.equipment(p.kind)
		equipped = p.kind
	var reload_motion := sin(p.loading/Fighter.LOAD[p.kind]*PI)
	hands.position = Vector3(.267-.139*zoom+sin(p.step)*bob*.014,-.233+.047*zoom-.143*reload_motion+cos(p.step*2)*bob*.009,-.296+p.recoil*.079)
	hands.rotation = Vector3(.065+p.recoil*.122+reload_motion*.59,.108+.28*reload_motion,-.029-reload_motion*.91)

func pack() -> Array:
	var packet := [phase,clock,score[0],score[1],round_no,active,winner,reason]
	for p in players:
		packet.append(p.snapshot())
	return packet

func unpack(data: Array) -> void:
	var snap: bool = not synced or round_no != data[4]
	if synced and phase != data[0]:
		match data[0]:
			Phase.LIVE:
				app.sound.play("go")
				app.ui.close_shop()
			Phase.SYNC: app.sound.play("upload")
			Phase.END: app.sound.play("win" if data[6] == local().team else "loss")
	phase = data[0]
	clock = data[1]
	score = [data[2],data[3]]
	round_no = data[4]
	active = data[5]
	winner = data[6]
	reason = data[7]
	for actor in players:
		if actor.slot == me and not snap and actor.money > data[actor.slot+8][10]:
			app.sound.play("buy")
		actor.receive(data[actor.slot+8],actor.slot==me,snap)
	if snap:
		feed.clear()
		watched = me
		app.ui.round_reset()
	synced = true

func assign(id: int) -> int:
	if room_clients.has(id):
		return room_clients[id]
	var count := [0,0]
	for actor in players:
		if not actor.bot:
			count[actor.team] += 1
	var prefer := 0 if count[0] <= count[1] else 1
	for alive in [true,false]:
		for actor in players:
			if actor.bot and actor.team == prefer and (actor.hp>0 or not alive):
				actor.bot = false
				actor.clear_controls()
				actor.last_input = elapsed
				room_clients[id] = actor.slot
				return actor.slot
	return -1

func drop(id: int) -> void:
	if not room_clients.has(id):
		return
	var actor := players[room_clients[id]]
	actor.clear_controls()
	actor.bot = true
	actor.rethink = 0
	actor.think = 0
	room_clients.erase(id)
