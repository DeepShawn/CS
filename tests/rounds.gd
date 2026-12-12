extends SceneTree
## godot --headless --fixed-fps 60 --script tests/rounds.gd
const Match = preload("res://src/match.gd")
const Harbor = preload("res://src/harbor.gd")
var app
var errors := 0

func _initialize() -> void:
	call_deferred("run")

func check(ok: bool, label: String) -> void:
	if not ok:
		push_error("FAIL: "+label)
		errors += 1
	else:
		print("OK ", label)

func run() -> void:
	seed(93171)
	app = load("res://main.tscn").instantiate()
	root.add_child(app)
	await app.launch("solo",0)
	var m: Match = app.game
	await physics_frame
	app.set_physics_process(false)
	check(m.players.size() == 10 and not m.players[0].bot and m.players[9].bot,"5v5 with nine bots")
	for actor in m.players:
		for site in Harbor.SITES:
			if m.world.route(actor.position,site).is_empty():
				check(false,"routes to both sites")
	check(m.can_buy(m.local()),"supply area")
	m.choose(0,2)
	check(m.local().kind == 2 and m.local().money == 300,"buy and balance")
	m.choose(0,4)
	check(m.local().shield == 0,"reject insufficient balance")
	m.phase = Match.Phase.LIVE
	m.clock = 80
	m.local().position = Vector3(0,0,48)
	m.players[5].position = Vector3(0,0,44)
	m.players[5].shield = 0
	m.shoot(m.local())
	check(m.players[5].hp == 34,"projectile hit")
	m.local().reload_item()
	m.local().tick(2)
	check(m.local().mags[2] == 24 and m.local().reserves[2] == 95,"reload")
	m.players[5].position = Vector3(0,0,-24)
	m.shoot(m.local())
	check(m.players[5].hp == 34,"occlusion")
	m.local().position = Harbor.SITES[0]
	m.local().action = true
	m.objective(1.0)
	check(m.local().charge > 0,"start interaction")
	m.local().velocity = Vector3.RIGHT*2
	m.objective(.1)
	check(m.local().charge == 0,"movement cancels progress")
	m.local().velocity = Vector3.ZERO
	m.objective(2.4)
	check(m.phase == Match.Phase.SYNC and m.active == 0,"upload")
	for i in 5:
		m.players[i].hp = 0
	m.objective(.1)
	check(m.phase == Match.Phase.SYNC,"upload continues after elimination")
	m.players[5].position = Harbor.SITES[0]
	m.players[5].action = true
	m.objective(3.3)
	check(m.phase == Match.Phase.END and m.winner == 1 and m.reason == 4,"counter upload")
	m.begin_round()
	m.clock = .001
	m.phase = Match.Phase.SYNC
	m.active = 1
	m.simulate(.1)
	check(m.winner == 0 and m.reason == 3,"upload timer")
	m.begin_round()
	m.clock = .001
	m.phase = Match.Phase.LIVE
	m.simulate(.1)
	check(m.winner == 1 and m.reason == 2,"round timeout")
	app.leave()
	await app.launch("roam",0)
	m = app.game
	for goal in Harbor.LANDMARKS.values():
		m.local().position = goal
		m.explore()
	check(m.visits.size() == 6,"exploration landmarks")
	check(m.travel("北岬灯塔") and m.local().position.z < -270, "beacon travel")
	app.leave()
	await app.launch("solo",0)
	m = app.game
	m.local().bot = true
	for pawn in m.players:
		pawn.money = 2600
		pawn.hp = 0
	m.round_no = 0
	m.begin_round()
	app.set_physics_process(true)
	var old := -1
	var kills := 0
	var ends := 0
	for i in 50000:
		await physics_frame
		if m.phase != old:
			print("round=",m.round_no," phase=",m.phase," clock=",int(m.clock)," winner=",m.winner," by=",m.reason," score=",m.score)
			old = m.phase
			if m.phase == Match.Phase.END:
				ends += 1
		if m.phase == Match.Phase.DONE:
			break
		if i % 1800 == 1200:
			var status := []
			for p in m.players:
				if p.hp > 0:
					status.append([p.slot,Vector2i(p.position.x,p.position.z),p.hp])
			print("survivors ",status)
	for actor in m.players:
		kills += actor.kills
	check(m.phase == Match.Phase.DONE and m.score.max()==3 and ends in [3,4,5],"first to three")
	check(kills >= 10,"bot combat")
	print("Errors ",errors,". Kills ",kills)
	quit(1 if errors>0 else 0)
