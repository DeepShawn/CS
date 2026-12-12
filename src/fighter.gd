extends CharacterBody3D
## The host owns each slot. A peer can take over a bot without resetting its state.
const Models = preload("res://src/models.gd")
const NAMES = ["汐", "千夏", "海音", "星野", "悠", "琉璃", "茜", "桐", "雨生", "凛"]
const ITEMS = ["白羽", "风铃", "星潮", "极光", "护盾"]
const COST = [0, 1250, 2300, 3300, 650]
const MAG = [14, 32, 24, 6]
const POWER = [26, 18, 33, 89]
const GAP = [.218, .082, .127, .94]
const LOAD = [1.35, 1.51, 1.86, 2.05]
const EYE := 1.69
const SPEED := 7.5
var slot := 0
var team := 0
var bot := true
var hp := 100
var shield := 0
var money := 2600
var kills := 0
var deaths := 0
var kind := 0
var primary := 0
var mags := [14,32,24,6]
var reserves := [56,96,96,24]
var yaw := 0.0
var pitch := 0.0
var move := Vector2.ZERO
var fire := false
var zoom := false
var action := false
var jump := false
var cooldown := 0.0
var loading := 0.0
var charge := 0.0
var recoil := 0.0
var hurt := 0.0
var marked := 0.0
var hit := 0.0
var frag := 0.0
var step := 0.0
var steps: AudioStreamPlayer3D
var parts: Array
var root: Node3D
var net_at: Vector3
var net_vel: Vector3
var path := PackedVector2Array()
var next := 0
var target := -1
var think := 0.0
var rethink := 0.0
var reaction := 0.0
var last_input := 0.0

func make(id: int) -> void:
	slot = id
	team = id / 5
	collision_layer = 2
	collision_mask = 1
	floor_snap_length = .23
	var collider := CollisionShape3D.new()
	var capsule := CapsuleShape3D.new()
	capsule.radius = .36
	capsule.height = 1.99
	collider.position.y = 1.0
	collider.shape = capsule
	add_child(collider)
	root = Node3D.new()
	add_child(root)
	if DisplayServer.get_name() != "headless":
		parts = Models.runner(root, team)

func spawn(at: Vector3) -> void:
	if hp <= 0:
		primary = 0
		shield = 0
	hp = 100
	kind = primary
	mags = MAG.duplicate()
	reserves = [56,96,96,24]
	position = at
	net_at = at
	velocity = Vector3.ZERO
	yaw = PI * team
	pitch = 0.0
	cooldown = 0.0
	loading = 0.0
	charge = 0.0
	recoil = 0.0
	hurt = 0.0
	marked = 0.0
	hit = 0.0
	frag = 0.0
	think = slot*.019
	rethink = 0.0
	step = 0
	target = -1
	path.clear()
	clear_controls()

func equip_bot() -> void:
	# Leave the slot's credits intact for any human joining during preparation.
	if bot:
		if primary == 0 and money >= 1250:
			purchase(2 if money >= 2300 and slot%3 != 1 else 1)
		if money >= 650:
			purchase(4)

func clear_controls() -> void:
	fire = false
	zoom = false
	action = false
	jump = false
	move = Vector2.ZERO

func eye() -> Vector3:
	return position + Vector3.UP * EYE

func forward() -> Vector3:
	return Basis(Vector3.UP,yaw) * Basis(Vector3.RIGHT,pitch) * Vector3.FORWARD

func title() -> String:
	return ("AI · " if bot else "P%d · " % (slot+1)) + NAMES[slot]

func purchase(item: int) -> bool:
	if item < 1 or item > 4 or money < COST[item] or hp <= 0:
		return false
	if item == 4:
		if shield >= 50:
			return false
		shield = 50
	else:
		if primary == item:
			return false
		primary = item
		kind = item
		loading = 0.0
		mags[item] = MAG[item]
	money -= COST[item]
	return true

func reload_item() -> void:
	if loading <= 0 and mags[kind] < MAG[kind] and reserves[kind] > 0:
		loading = LOAD[kind]

func cycle() -> void:
	if primary != 0:
		kind = primary if kind == 0 else 0
		loading = 0
		cooldown = maxf(cooldown, .23)

func tick(delta: float) -> void:
	cooldown = maxf(cooldown-delta,0)
	if loading > 0:
		loading = maxf(loading-delta,0)
		if loading == 0:
			var add := mini(MAG[kind] - mags[kind],reserves[kind])
			mags[kind] += add
			reserves[kind] -= add
	if mags[kind] == 0 and cooldown <= .01:
		if reserves[kind] > 0:
			reload_item()
		elif kind != 0:
			cycle()

func walk(delta: float, pads: Array[Vector3], roam: bool) -> void:
	var direction := Basis(Vector3.UP,yaw) * Vector3(move.x,0,move.y).limit_length(1)
	var speed := (14.8 if roam else SPEED) * (.64 if zoom else 1.0)
	velocity.x = move_toward(velocity.x, direction.x * speed, delta * 58)
	velocity.z = move_toward(velocity.z, direction.z * speed, delta * 58)
	if is_on_floor():
		velocity.y = 7.7 if jump else 0.0
		if not bot:
			for pad in pads:
				if position.distance_squared_to(pad) < 1.38:
					velocity.y = 24.7
	else:
		velocity.y -= delta * 19.7
	jump = false
	move_and_slide()

func animate(delta: float, watched: bool) -> void:
	recoil = maxf(0,recoil-delta*6.8)
	hurt = maxf(0,hurt-delta*2.8)
	hit = maxf(0,hit-delta*4.2)
	frag = maxf(0,frag-delta*1.3)
	marked = maxf(0,marked-delta)
	root.visible = not watched and hp > 0
	var speed := Vector2(velocity.x,velocity.z).length()
	step += speed*delta*1.79
	if not root.visible or parts.is_empty():
		return
	root.rotation.y = yaw
	var stride := minf(speed/7,1)
	var swing := sin(step)*stride*.67
	parts[1].rotation.x = swing
	parts[2].rotation.x = -swing
	parts[3].rotation.x = pitch + recoil*.17
	root.position.y = absf(cos(step))*.046*stride

# All fields are numeric, bounded in size. Slot identity is assigned separately.
func snapshot() -> PackedFloat32Array:
	return PackedFloat32Array([position.x,position.y,position.z,velocity.x,velocity.y,velocity.z,
		yaw,pitch,hp,shield,money,kills,deaths,kind,primary,mags[kind],reserves[kind],
		loading,charge,1 if zoom else 0,1 if bot else 0])

func receive(data: PackedFloat32Array, local: bool, snap: bool) -> void:
	net_at = Vector3(data[0],data[1],data[2])
	net_vel = Vector3(data[3],data[4],data[5])
	if snap or position.distance_squared_to(net_at) > 16.0:
		position = net_at
	if not local or snap:
		yaw = data[6]
		pitch = data[7]
		zoom = data[19] > 0
	hp = int(data[8])
	shield = int(data[9])
	money = int(data[10])
	kills = int(data[11])
	deaths = int(data[12])
	kind = int(data[13])
	primary = int(data[14])
	mags[kind] = int(data[15])
	reserves[kind] = int(data[16])
	loading = data[17]
	charge = data[18]
	bot = data[20] > 0
