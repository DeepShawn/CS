extends SceneTree
## Two independent Godot processes exercise the actual ENet/RPC implementation.
var app
var host := false
var received := false
var moved := false
var fired := false
var gone := false
var start := 0
var armed := false
var joined := false
var peer_slot := -1
var elapsed := 0.0

func _initialize() -> void:
	host = OS.get_cmdline_user_args().has("host")
	call_deferred("boot")

func boot() -> void:
	app = load("res://main.tscn").instantiate()
	root.add_child(app)
	app.ip = "127.0.0.1"
	await app.launch("host" if host else "client",0)
	if host:
		app.game.clock = 120
		print("HOST READY")
	armed = true
	start = Time.get_ticks_msec()

func _process(delta: float) -> bool:
	if not armed:
		return false
	if Time.get_ticks_msec() - start > 23000 or not app.game:
		printerr("Failed LAN: ",host," ",received," ",moved," ",fired)
		quit(1)
		return false
	var m = app.game
	if host:
		if not m.room_clients.is_empty():
			joined = true
			peer_slot = m.room_clients.values()[0]
			var remote = m.players[peer_slot]
			if remote.team != 1 or remote.bot:
				quit(2)
				return false
			if remote.primary == 1 and not received:
				received = true
				m.phase = m.Phase.LIVE
				m.clock = 115
				print("HOST remote team and shop ok")
			moved = moved or remote.position.z > -47
			fired = fired or remote.mags[1]<32
		elif joined:
			gone = m.players[peer_slot].bot
			print("HOST movement=",moved," fire=",fired," bot replacement=",gone)
			quit(0 if gone and moved and fired and received else 3)
	elif m.synced:
		if not joined:
			print("CLIENT assigned slot ",m.me)
			joined = true
			app.command(1)
		if m.local().primary==1 and m.phase == m.Phase.LIVE:
			received = true
			elapsed += delta
			app.ui.stick = Vector2.UP
			app.ui.held[1] = "shoot"
			moved = moved or m.local().position.z > -47
			fired = fired or m.local().mags[1]<32
			if elapsed > 1.15 and fired and moved:
				print("CLIENT synchronized position and ammo")
				app.leave()
				quit()
	return false
