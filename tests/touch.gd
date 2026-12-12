extends SceneTree
## Uses the real canvas and input dispatch. No synthetic gameplay commands.
var app
var errors := 0

func _initialize() -> void:
	call_deferred("run")

func step() -> void:
	await process_frame
	await RenderingServer.frame_post_draw

func finger(index: int, position: Vector2, pressed: bool) -> void:
	var input := InputEventScreenTouch.new()
	input.index = index
	input.position = position
	input.pressed = pressed
	root.push_input(input,true)

func drag(index: int, position: Vector2, amount: Vector2) -> void:
	var input := InputEventScreenDrag.new()
	input.index = index
	input.position = position
	input.relative = amount
	root.push_input(input,true)

func expect(ok: bool, title: String) -> void:
	if ok:
		print("OK ",title)
	else:
		errors += 1
		push_error("Failed "+title)

func tap(key: String) -> void:
	for button in app.ui.buttons:
		if button[1] == key:
			var rect: Rect2 = button[0]
			expect(Rect2(Vector2.ZERO,app.ui.size).encloses(rect),"on-screen "+key)
			finger(0,rect.get_center(),true)
			finger(0,rect.get_center(),false)
			await step()
			return
	expect(false,"missing "+key)

func run() -> void:
	app = load("res://main.tscn").instantiate()
	root.add_child(app)
	app.touch = true
	await step()
	print("Logical size ",app.ui.size)
	await tap("gallery")
	var gallery = app.ui.gallery
	expect(gallery and gallery.slot==2,"gallery initial model")
	var center: Vector2 = app.ui.size*.5
	finger(0,center,true)
	drag(0,center+Vector2(200,75),Vector2(200,75))
	finger(0,center,false)
	await step()
	expect(gallery.spun.length()>1.,"rotate the gallery model")
	await tap("scale")
	expect(gallery.closeup,"zoom model")
	await tap("recenter")
	expect(gallery.spun==Vector2.ZERO and not gallery.closeup,"recenter gallery")
	for j in 6:
		await tap("view"+str(j))
		expect(gallery.slot==j and gallery.display.is_inside_tree(),"show model "+str(j))
	await tap("back")
	expect(app.ui.screen=="menu" and not app.ui.gallery,"close gallery")
	await tap("lan")
	await tap("ip")
	await tap("clear")
	for c in "1.2.3.4":
		await tap("num"+c)
	await tap("accept")
	expect(app.ip=="1.2.3.4","address entry")
	app.ip = ""
	await tap("back")
	await tap("solo")
	await tap("team1")
	await tap("level1")
	await tap("start")
	for i in 10:
		await step()
		if app.game and not app.ui.buttons.is_empty():
			break
	if not app.game:
		quit(1)
		return
	expect(app.game.me == 5,"select team")
	await tap("shop")
	await tap("buy2")
	await tap("back")
	expect(app.game.local().kind == 2,"buy gear")
	app.game.clock = .001
	await step()
	await step()
	var h: float = app.ui.size.y
	var w: float = app.ui.size.x
	var at := Vector2(165,h-183)
	var aim := Vector2(w-99,h-239)
	var p = app.game.local()
	var yaw: float = p.yaw
	await tap("inspect")
	await step()
	expect(app.game.hands.inspect_left>0,"touch inspection")
	finger(1,at,true)
	drag(1,at+Vector2.UP*70,Vector2.UP*70)
	finger(2,aim,true)
	drag(2,aim+Vector2(30,-2),Vector2(30,-2))
	await step()
	await step()
	expect(p.move.y < -.9 and p.position.z > -50,"move with one thumb")
	expect(p.yaw != yaw and p.mags[2] < 24,"drag fire with second thumb")
	expect(app.game.hands.inspect_left==0,"cancel inspection when firing")
	var display = app.game.hands.P.material(2,true,2)
	expect(display.get_shader_parameter("rounds")==float(p.mags[2]),"live display")
	finger(1,at,false)
	finger(2,aim,false)
	await step()
	expect(p.move == Vector2.ZERO and not p.fire,"release both")
	await tap("aim")
	await tap("reload")
	expect(p.loading>0,"reload gear")
	await tap("swap")
	expect(p.kind == 0,"switch gear")
	await tap("jump")
	await tap("pause")
	var t: float = app.game.clock
	await step()
	expect(app.game.clock == t,"offline pause")
	await tap("back")
	await tap("map")
	expect(app.ui.show_map,"full map")
	finger(0,Vector2(52,66),true)
	finger(0,Vector2(52,66),false)
	await step()
	expect(not app.ui.show_map,"close map")
	await tap("pause")
	await tap("exit")
	expect(app.game == null and app.ui.screen == "menu","leave")
	print("Touch errors ",errors)
	# A fixed-FPS script can finish before the audio driver has mixed the
	# menu track and exit click. Wait for a real mixer block before stopping.
	OS.delay_msec(150)
	await step()
	app.sound.theme(false)
	for player in app.sound.channels:
		player.stop()
	OS.delay_msec(150)
	app.queue_free()
	for i in 5:
		await step()
	quit(0 if errors==0 else 1)
