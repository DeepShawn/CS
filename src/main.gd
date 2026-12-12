extends Node
const Match = preload("res://src/match.gd")
const Overlay = preload("res://src/overlay.gd")
const Sound = preload("res://src/sound.gd")
const PORT := 28747
var game: Match
var ui
var sound
var difficulty := 1
var shadows := true
var sensitivity := 1.0
var touch := false
var ip := ""
var address := ""
var attempt := 0
var connecting := 0.0
var peer: ENetMultiplayerPeer
var local_net := false

func _ready() -> void:
	get_tree().quit_on_go_back = false
	sound = Sound.new()
	add_child(sound)
	touch = OS.has_feature("mobile") or DisplayServer.is_touchscreen_available()
	load_options()
	var layer := CanvasLayer.new()
	add_child(layer)
	ui = Overlay.new()
	ui.app = self
	layer.add_child(ui)
	ui.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	multiplayer.peer_disconnected.connect(peer_left)
	multiplayer.connected_to_server.connect(connected)
	multiplayer.connection_failed.connect(connection_error)
	multiplayer.server_disconnected.connect(server_left)
	sound.theme(true)

func load_options() -> void:
	var config := ConfigFile.new()
	if config.load("user://options.cfg") == OK:
		difficulty = clampi(config.get_value("game","level",1),0,2)
		sensitivity = clampf(config.get_value("game","sens",1.0),.4,2.2)
		shadows = config.get_value("game","shadows",true)
		sound.enabled = config.get_value("game","sound",true)
		ip = config.get_value("game","ip","")

func save_options() -> void:
	var config := ConfigFile.new()
	config.set_value("game","level",difficulty)
	config.set_value("game","sens",sensitivity)
	config.set_value("game","shadows",shadows)
	config.set_value("game","sound",sound.enabled)
	config.set_value("game","ip",ip)
	config.save("user://options.cfg")

func lan_address() -> String:
	var addresses := PackedStringArray()
	for value in IP.get_local_addresses():
		if value.contains(":") or value.begins_with("127.") or value.begins_with("169.254."):
			continue
		if value.begins_with("192.168."):
			addresses.insert(0,value)
		else:
			addresses.append(value)
	return "  ·  ".join(addresses.slice(0,3)) if addresses.size() > 0 else "请连接 Wi-Fi"

func launch(mode: String, side: int) -> void:
	if game or ui.screen == "loading":
		return
	if mode == "client" and (not ip.is_valid_ip_address() or ip.contains(":")):
		ui.notice("请输入房主的局域网 IPv4 地址")
		return
	attempt += 1
	save_options()
	var token := attempt
	ui.change("loading")
	sound.theme(false)
	await get_tree().process_frame
	await get_tree().process_frame
	if token != attempt:
		return
	game = Match.new()
	game.name = "Session"
	add_child(game)
	game.setup(self,mode,side)
	local_net = mode == "client" or mode == "host"
	if local_net:
		peer = ENetMultiplayerPeer.new()
		address = lan_address()
		var err := peer.create_server(PORT,9) if mode == "host" else peer.create_client(ip,PORT)
		if err != OK:
			leave("无法打开局域网连接  ·  "+error_string(err))
			return
		multiplayer.multiplayer_peer = peer
		if mode == "client":
			connecting = 10.0
			ui.change("joining")
			return
	ui.change("play")

func leave(message := "") -> void:
	attempt += 1
	connecting = 0
	local_net = false
	if peer:
		multiplayer.multiplayer_peer = OfflineMultiplayerPeer.new()
		peer.close()
		peer = null
	if game:
		game.queue_free()
		game = null
	ui.change("menu")
	sound.theme(true)
	if message:
		ui.notice(message)

func _physics_process(delta: float) -> void:
	if connecting > 0:
		connecting -= delta
		if connecting <= 0:
			leave("连接超时，请检查房主地址与局域网")
			return
	if game:
		game.tick(delta)

func _notification(what: int) -> void:
	if not is_instance_valid(ui):
		return
	if what == NOTIFICATION_WM_GO_BACK_REQUEST:
		ui.back()
	elif what in [NOTIFICATION_APPLICATION_FOCUS_OUT,NOTIFICATION_APPLICATION_PAUSED]:
		ui.reset()
		if ui.screen == "play":
			ui.change("pause")

func command(action: int) -> void:
	if not game or not game.synced:
		return
	if game.mode == "client":
		order.rpc_id(1,action)
	else:
		game.choose(game.me,action)

func connected() -> void:
	if game and game.mode == "client":
		arrive.rpc_id(1)

func connection_error() -> void:
	if local_net:
		leave("未能连接房间，请确认双方在同一局域网")

func server_left() -> void:
	if local_net:
		leave("房主已离线")

func peer_left(id: int) -> void:
	if game and game.mode == "host" and game.room_clients.has(id):
		game.drop(id)
		ui.notice("队员离开，AI 已补位")

@rpc("any_peer","call_remote","reliable")
func arrive() -> void:
	if not game or game.mode != "host":
		return
	var id := multiplayer.get_remote_sender_id()
	if game.room_clients.has(id):
		return
	var slot := game.assign(id)
	if slot < 0:
		peer.disconnect_peer(id)
		return
	welcome.rpc_id(id,slot,game.pack())
	ui.notice("玩家加入  ·  %d / 10" % (game.room_clients.size()+1))

@rpc("authority","call_remote","reliable")
func welcome(slot: int, data: Array) -> void:
	if game and game.mode == "client":
		connecting = 0
		game.me = slot
		game.side = slot/5
		game.unpack(data)
		ui.change("play")

func send_input(data: PackedFloat32Array) -> void:
	controls.rpc_id(1,data)

@rpc("any_peer","call_remote","unreliable_ordered",1)
func controls(data: PackedFloat32Array) -> void:
	var id := multiplayer.get_remote_sender_id()
	if game and game.mode == "host" and game.room_clients.has(id):
		game.input_frame(game.room_clients[id],data)

@rpc("any_peer","call_remote","reliable")
func order(code: int) -> void:
	var id := multiplayer.get_remote_sender_id()
	if game and game.mode == "host" and game.room_clients.has(id):
		game.choose(game.room_clients[id],code)

func publish(data: Array) -> void:
	state.rpc(data)

@rpc("authority","call_remote","unreliable_ordered",2)
func state(data: Array) -> void:
	if game and game.synced and game.mode == "client":
		game.unpack(data)

func send_effect(id: int, end: Vector3, victim: int, killed: bool, crit: bool) -> void:
	flash.rpc(id,end,victim,killed,crit)

@rpc("authority","call_remote","unreliable",3)
func flash(id: int, end: Vector3, victim: int, killed: bool, crit: bool) -> void:
	if game and game.synced and game.mode == "client":
		game.effect(id,end,victim,killed,crit)
