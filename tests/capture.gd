extends SceneTree
## Run in a graphical session with --script tests/capture.gd -- /output/directory
var app
var output_dir := "user://"
func _initialize() -> void:
	call_deferred("visit")

func save_frame(title: String) -> void:
	for i in 2:
		await process_frame
	await RenderingServer.frame_post_draw
	var err := root.get_texture().get_image().save_png(output_dir.path_join(title+".png"))
	print("Capture ",title,": ",err)

func visit() -> void:
	if not OS.get_cmdline_user_args().is_empty():
		output_dir = OS.get_cmdline_user_args()[0]
	app = load("res://main.tscn").instantiate()
	root.add_child(app)
	app.touch = true
	await save_frame("menu")
	app.ui.act("gallery")
	for j in [2,3,1,0,4,5]:
		app.ui.act("view"+str(j))
		app.ui.gallery.entry = 1.
		await save_frame("view"+str(j))
	app.ui.back()
	app.ui.act("solo")
	await save_frame("side")
	await app.launch("solo",0)
	app.set_physics_process(false)
	await save_frame("buy")
	app.ui.act("shop")
	await save_frame("shop")
	app.ui.act("buy2")
	app.ui.back()
	app.game.phase = app.game.Phase.LIVE
	app.game.clock = 114.0
	app.game.hands.pose(app.game.local(),.0,.0,.34)
	await save_frame("street")
	app.ui.act("inspect")
	app.game.hands.pose(app.game.local(),.0,.0,.41)
	await save_frame("inspect")
	app.ui.act("inspect")
	app.game.hands.pose(app.game.local(),.0,.0,.41)
	app.game.local().position = Vector3(-30,0,3)
	app.game.local().yaw = -.069
	app.game.players[1].position = Vector3(-31.7,0,.55)
	app.game.players[1].yaw = -1.05
	app.game.players[5].position = Vector3(-28.9,0,-7)
	await save_frame("site")
	app.touch = false
	app.game.local().position = Vector3(.6,.1,33)
	app.game.local().yaw = .11
	await save_frame("desktop")
	app.game.players[2].position = Vector3(-.6,0,30.7)
	app.game.players[2].yaw = -2.77
	await save_frame("courier")
	app.game.local().zoom = true
	app.game.zoom = 1.
	for slot in [0,1,2,3]:
		app.game.local().kind = slot
		app.game.hands.pose(app.game.local(),1.,.0,.31)
		await save_frame("aim"+str(slot))
	app.game.local().zoom = false
	app.game.zoom = .0
	app.ui.change("pause")
	await save_frame("pause")
	app.leave()
	await app.launch("roam",0)
	app.game.local().position = Vector3(32,0,-58)
	app.game.local().pitch = .35
	await save_frame("park")
	app.ui.show_map = true
	await save_frame("map")
	app.ui.show_map = false
	app.game.local().position = Vector3(18,10.4,-92)
	app.game.local().yaw = -1.04
	app.game.local().pitch = .11
	await save_frame("walkway")
	quit()
