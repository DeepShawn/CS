extends SceneTree
## Record the gallery and first-person inspect animation directly in Godot.
## godot --fixed-fps 24 --write-movie ../preview.avi --script tests/showcase.gd
var app

func _initialize() -> void:
	call_deferred("visit")

func visit() -> void:
	app = load("res://main.tscn").instantiate()
	root.add_child(app)
	app.touch = true
	app.ui.change("gallery")
	var gallery = app.ui.gallery
	for slot in [2,1,0,3,4,5]:
		gallery.select(slot)
		var frames := 55 if slot==2 else 41
		for i in frames:
			var t := float(i)/frames
			var spin := lerpf(-.69,.565,smoothstep(-.19,1.18,t))
			gallery.spun = Vector2(spin,-.17+.23*sin(PI*t)) if slot<4 else Vector2(-.19-spin,.0)
			await process_frame
	app.ui.back()
	await app.launch("solo",0)
	app.set_physics_process(false)
	app.game.local().purchase(2)
	app.game.phase = app.game.Phase.LIVE
	app.game.clock = 111.
	app.game.local().position = Vector3(.6,.1,33)
	app.game.players[2].position = Vector3(-.6,0,30.7)
	app.game.players[2].yaw = -2.77
	for i in 92:
		app.game.local().yaw = .106+.087*sin(i*.056)
		app.game.clock -= 1./24.
		if i==15:
			app.ui.act("inspect")
		await process_frame
	quit()
