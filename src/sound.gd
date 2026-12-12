extends Node
var channels := []
var clips := {}
var cursor := 0
var music: AudioStreamPlayer
var enabled := true

func _ready() -> void:
	if DisplayServer.get_name() == "headless":
		return
	for clip in ["step0","step1","pulse0","pulse1","pulse2","pulse3","ui","buy","win","loss","go","frag","hurt","hit","upload","tick","load","breeze"]:
		clips[clip] = load("res://art/sound/"+clip+".wav")
	for i in 14:
		var player := AudioStreamPlayer.new()
		add_child(player)
		channels.append(player)
	music = AudioStreamPlayer.new()
	add_child(music)
	music.stream = clips.breeze
	music.stream.loop_mode = AudioStreamWAV.LOOP_FORWARD
	music.stream.loop_end = music.stream.get_length()*music.stream.mix_rate
	music.volume_db = -14

func theme(active: bool) -> void:
	if not music:
		return
	if active and enabled:
		if not music.playing:
			music.play()
	else:
		music.stop()

func play(clip: String, volume := 0.0) -> void:
	if not enabled or channels.is_empty():
		return
	var channel: AudioStreamPlayer = channels[cursor]
	cursor = (cursor+1)%channels.size()
	channel.stream = clips[clip]
	channel.volume_db = volume - 7
	channel.play()
