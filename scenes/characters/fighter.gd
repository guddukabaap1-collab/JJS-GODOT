extends CharacterBody3D

signal hp_changed(current: float, maximum: float)
signal ult_changed(current: float, awakened: bool)
signal cooldown_changed(slot: int, remaining: float)
signal hit_landed(dmg: float, is_finisher: bool, label: String)

@export var char_id := "yuji"
@export var is_player := true
@export var is_enemy_ai := false
@export var grade_level := 0
@export var ai_damage := 10.0
@export var coin_reward := 25

@onready var visual: Node3D = $Visual
@onready var right_arm: MeshInstance3D = $Visual/RightArm
@onready var left_arm: MeshInstance3D = $Visual/LeftArm
@onready var hitbox: Area3D = $Visual/Hitbox
@onready var sync_node: MultiplayerSynchronizer = $MultiplayerSynchronizer

var camera_rig: Node3D
var touch_move := Vector2.ZERO
var touch_block := false
var move_data := {}
var max_hp := 100.0
var hp := 100.0
var ult := 0.0
var awakened := false
var awaken_timer := 0.0

var combo_step := 0
var combo_window := 0.0
var attack_timer := 0.0
var dash_timer := 0.0
var dash_cooldown := 0.0
var evasive_cooldown := 0.0
var stun_timer := 0.0
var knockdown_timer := 0.0
var blocking := false
var block_start_time := 0.0
var hitstop_timer := 0.0
var skill_cooldowns := {1: 0.0, 2: 0.0, 3: 0.0, 4: 0.0}
var hit_targets: Array = []
var ai_timer := 0.0
var spawn_pos := Vector3.ZERO
var respawn_timer := 0.0

const GRAVITY := 26.0

func _ready() -> void:
	spawn_pos = global_position
	apply_character(char_id)
	hitbox.monitoring = false
	hitbox.body_entered.connect(_on_hitbox_body_entered)
	if sync_node:
		sync_node.set_multiplayer_authority(get_multiplayer_authority())

func apply_character(new_id: String) -> void:
	char_id = new_id
	move_data = MovesetRegistry.get_data(char_id)
	max_hp = move_data["max_hp"] if not is_enemy_ai else max_hp
	hp = max_hp
	R6CharacterBuilder.apply_character_style(visual, char_id)
	hp_changed.emit(hp, max_hp)

func set_touch_block(active: bool) -> void:
	touch_block = active
	if active and not blocking:
		block_start_time = Time.get_ticks_msec() / 1000.0
	blocking = active

func is_stunned() -> bool:
	return stun_timer > 0.0 or knockdown_timer > 0.0

func is_invincible() -> bool:
	return knockdown_timer > 0.0

func trigger_dash() -> void:
	if hp <= 0.0:
		return
	if is_stunned() and evasive_cooldown <= 0.0:
		stun_timer = 0.0
		knockdown_timer = 0.0
		evasive_cooldown = 5.5
		dash_timer = 0.24
		var back := visual.global_transform.basis.z.normalized()
		velocity.x = back.x * 25.0
		velocity.z = back.z * 25.0
		VFXSpawner.spawn_shockwave(get_tree().current_scene, global_position + Vector3(0, 1.0, 0), Color(0.0, 0.9, 1.0), 3.0, 0.28)
		return
	if is_stunned() or dash_cooldown > 0.0 or dash_timer > 0.0:
		return
	dash_timer = 0.22
	dash_cooldown = 1.0
	var fwd := -visual.global_transform.basis.z.normalized()
	velocity.x = fwd.x * 22.0
	velocity.z = fwd.z * 22.0
	VFXSpawner.spawn_shockwave(get_tree().current_scene, global_position + Vector3(0, 1.0, 0), move_data["aura_color"], 2.4, 0.24)
	if multiplayer.has_multiplayer_peer():
		rpc("rpc_vfx", "DASH", global_position, fwd)

func trigger_m1() -> void:
	if is_stunned() or attack_timer > 0.0 or hitstop_timer > 0.0:
		return
	combo_step = (combo_step % 4) + 1
	combo_window = 0.95
	var is_finisher := combo_step == 4
	attack_timer = 0.38 if is_finisher else 0.24
	hit_targets.clear()
	hitbox.monitoring = true
	var fwd := -visual.global_transform.basis.z.normalized()
	var lunge: float = move_data["m1_lunge"]
	velocity.x = fwd.x * (lunge * (1.45 if is_finisher else 1.0))
	velocity.z = fwd.z * (lunge * (1.45 if is_finisher else 1.0))
	if is_finisher:
		velocity.y = 7.5
	var aura: Color = move_data["aura_color"]
	VFXSpawner.spawn_shockwave(get_tree().current_scene, global_position + Vector3(0, 1.2, 0) + fwd * 1.4, aura, 2.8 if is_finisher else 1.5, 0.24)
	if multiplayer.has_multiplayer_peer():
		rpc("rpc_vfx", "M1", global_position, fwd)

func trigger_skill(slot: int) -> void:
	if is_stunned() or attack_timer > 0.0:
		return
	if skill_cooldowns.get(slot, 0.0) > 0.0:
		return
	var cds: Array = move_data["skill_cd"]
	skill_cooldowns[slot] = cds[slot - 1]
	attack_timer = 0.44
	combo_step = 4 if slot == 2 else 3
	hit_targets.clear()
	hitbox.monitoring = true
	var fwd := -visual.global_transform.basis.z.normalized()
	velocity.x = fwd.x * 16.0
	velocity.z = fwd.z * 16.0

	var center := global_position + Vector3(0, 1.2, 0) + fwd * 2.0
	var aura: Color = move_data["aura_color"]
	match char_id:
		"sukuna":
			if slot == 2:
				VFXSpawner.spawn_sky_beam(get_tree().current_scene, center, Color(1.0, 0.35, 0.0), 34.0, 2.0, 0.52)
				VFXSpawner.spawn_rune_circle(get_tree().current_scene, center, Color(1.0, 0.4, 0.0), 5.8, 0.72)
			else:
				VFXSpawner.spawn_shockwave(get_tree().current_scene, center, Color(1.0, 0.05, 0.25), 5.2, 0.35)
				VFXSpawner.spawn_sparks(get_tree().current_scene, center, Color(1.0, 0.05, 0.25), 22)
		"gono":
			VFXSpawner.spawn_rune_circle(get_tree().current_scene, center, Color(0.66, 0.33, 0.97), 5.4, 0.68)
			VFXSpawner.spawn_sky_beam(get_tree().current_scene, center, Color(0.22, 0.74, 0.97), 30.0, 1.5, 0.45)
			VFXSpawner.spawn_shockwave(get_tree().current_scene, center, Color(0.22, 0.74, 0.97), 5.6, 0.42)
		_:
			VFXSpawner.spawn_shockwave(get_tree().current_scene, center, aura, 4.8, 0.38)
			VFXSpawner.spawn_sparks(get_tree().current_scene, center, aura, 18)

	if is_player and camera_rig and camera_rig.has_method("add_shake"):
		camera_rig.add_shake(0.32, 4.8)

	if multiplayer.has_multiplayer_peer():
		rpc("rpc_vfx", "SKILL_%d" % slot, global_position, fwd)

func trigger_awaken() -> void:
	if awakened or ult < 100.0 or hp <= 0.0:
		return
	awakened = true
	awaken_timer = 14.0
	ult = 0.0
	hp = min(max_hp, hp + 25.0)
	var aura: Color = move_data["aura_color"]
	VFXSpawner.spawn_sky_beam(get_tree().current_scene, global_position, aura, 42.0, 2.2, 0.75)
	VFXSpawner.spawn_rune_circle(get_tree().current_scene, global_position, aura, 6.8, 0.95)
	if is_player and camera_rig and camera_rig.has_method("add_shake"):
		camera_rig.add_shake(0.55, 8.0)
	ult_changed.emit(ult, awakened)
	hp_changed.emit(hp, max_hp)

func receive_hit(dmg: float, knockback: Vector3, is_finisher: bool, attacker: Node = null) -> void:
	if hp <= 0.0 or is_invincible():
		return
	if blocking:
		var now := Time.get_ticks_msec() / 1000.0
		if now - block_start_time < 0.22 and attacker and attacker.has_method("apply_stun"):
			attacker.apply_stun(1.0)
			VFXSpawner.spawn_shockwave(get_tree().current_scene, global_position + Vector3(0, 1.3, 0), Color(1.0, 0.85, 0.1), 3.6, 0.3)
			return
		hp = max(0.0, hp - dmg * 0.2)
		velocity += knockback * 0.35
		hp_changed.emit(hp, max_hp)
		return

	hp = max(0.0, hp - dmg)
	velocity = knockback
	R6CharacterBuilder.flash_hit(visual, Color(1.0, 0.18, 0.30) if is_finisher else Color(1.0, 0.88, 0.75))
	if is_finisher:
		knockdown_timer = 1.25
		velocity.y = 8.5
	else:
		stun_timer = 0.45
	VFXSpawner.spawn_sparks(get_tree().current_scene, global_position + Vector3(0, 1.2, 0), Color(1.0, 0.1, 0.3) if is_finisher else Color(0.0, 0.9, 1.0), 18 if is_finisher else 9)
	hp_changed.emit(hp, max_hp)

	if hp <= 0.0 and is_enemy_ai:
		GameState.coins += coin_reward
		respawn_timer = 7.0

func apply_stun(duration: float) -> void:
	stun_timer = max(stun_timer, duration)
	attack_timer = 0.0
	hitbox.monitoring = false

@rpc("any_peer", "call_remote", "unreliable")
func rpc_vfx(kind: String, pos: Vector3, fwd: Vector3) -> void:
	var aura: Color = move_data.get("aura_color", Color(0.0, 0.9, 1.0))
	if kind == "DASH":
		VFXSpawner.spawn_shockwave(get_tree().current_scene, pos + Vector3(0, 1.0, 0), aura, 2.4, 0.24)
	elif kind == "M1":
		VFXSpawner.spawn_shockwave(get_tree().current_scene, pos + Vector3(0, 1.2, 0) + fwd * 1.4, aura, 2.0, 0.22)
	else:
		VFXSpawner.spawn_sky_beam(get_tree().current_scene, pos + fwd * 2.0, aura, 26.0, 1.4, 0.4)

func _physics_process(delta: float) -> void:
	if hp <= 0.0 and is_enemy_ai and respawn_timer > 0.0:
		respawn_timer -= delta
		if respawn_timer <= 0.0:
			hp = max_hp
			global_position = spawn_pos
			knockdown_timer = 0.0
			stun_timer = 0.0
			hp_changed.emit(hp, max_hp)
		return

	if hitstop_timer > 0.0:
		hitstop_timer = max(0.0, hitstop_timer - delta)
		return

	dash_cooldown = max(0.0, dash_cooldown - delta)
	evasive_cooldown = max(0.0, evasive_cooldown - delta)
	stun_timer = max(0.0, stun_timer - delta)
	knockdown_timer = max(0.0, knockdown_timer - delta)
	combo_window = max(0.0, combo_window - delta)
	if combo_window <= 0.0:
		combo_step = 0

	if awakened:
		awaken_timer -= delta
		if awaken_timer <= 0.0:
			awakened = false
		ult_changed.emit(awaken_timer * 7.1, awakened)

	for slot in [1, 2, 3, 4]:
		if skill_cooldowns[slot] > 0.0:
			skill_cooldowns[slot] = max(0.0, skill_cooldowns[slot] - delta)
		cooldown_changed.emit(slot, skill_cooldowns[slot])

	var wish_dir := Vector3.ZERO
	if is_player and (not multiplayer.has_multiplayer_peer() or is_multiplayer_authority()):
		var key_dir := Input.get_vector("move_left", "move_right", "move_forward", "move_back")
		var input_dir := touch_move if touch_move.length() > 0.05 else key_dir
		var cam_yaw: float = camera_rig.yaw if camera_rig else 0.0
		var forward := Vector3(-sin(cam_yaw), 0.0, -cos(cam_yaw))
		var right := Vector3(cos(cam_yaw), 0.0, -sin(cam_yaw))
		wish_dir = (right * input_dir.x - forward * input_dir.y)
		if wish_dir.length() > 1.0:
			wish_dir = wish_dir.normalized()

		if Input.is_action_just_pressed("jump") and is_on_floor() and not is_stunned():
			velocity.y = 12.2
		if Input.is_action_just_pressed("dash"):
			trigger_dash()
		if Input.is_action_just_pressed("attack"):
			trigger_m1()
		if Input.is_action_just_pressed("skill_1"):
			trigger_skill(1)
		if Input.is_action_just_pressed("skill_2"):
			trigger_skill(2)
		if Input.is_action_just_pressed("skill_3"):
			trigger_skill(3)
		if Input.is_action_just_pressed("skill_4"):
			trigger_skill(4)
		if Input.is_action_just_pressed("awaken"):
			trigger_awaken()
		var wants_block := Input.is_action_pressed("block") or touch_block
		if wants_block and not blocking:
			block_start_time = Time.get_ticks_msec() / 1000.0
		blocking = wants_block
	elif is_enemy_ai:
		wish_dir = _compute_ai_step(delta)

	var aura := visual.get_node_or_null("AuraRing") as MeshInstance3D
	if aura:
		aura.rotation.y += delta * (4.2 if awakened else 1.4)
		var s := 1.45 if awakened else 1.0
		aura.scale = aura.scale.lerp(Vector3(s, 1.0, s), min(1.0, delta * 8.0))

	if attack_timer > 0.0:
		attack_timer = max(0.0, attack_timer - delta)
		var swing := sin(attack_timer * 15.0) * 1.3
		right_arm.rotation.x = -swing
		left_arm.rotation.x = swing * 0.6
		if attack_timer <= 0.10:
			hitbox.monitoring = false
		velocity.x = move_toward(velocity.x, 0.0, delta * 26.0)
		velocity.z = move_toward(velocity.z, 0.0, delta * 26.0)
	elif dash_timer > 0.0:
		dash_timer = max(0.0, dash_timer - delta)
	elif not is_stunned() and not blocking:
		var spd: float = move_data["move_speed"] * (1.22 if awakened else 1.0)
		var target_vel := wish_dir * spd
		velocity.x = lerp(velocity.x, target_vel.x, min(1.0, delta * 14.0))
		velocity.z = lerp(velocity.z, target_vel.z, min(1.0, delta * 14.0))
		if wish_dir.length() > 0.05:
			var target_angle := atan2(-wish_dir.x, -wish_dir.z)
			visual.rotation.y = lerp_angle(visual.rotation.y, target_angle, min(1.0, delta * 15.0))
		right_arm.rotation.x = lerp(right_arm.rotation.x, 0.0, delta * 12.0)
		left_arm.rotation.x = lerp(left_arm.rotation.x, 0.0, delta * 12.0)
	else:
		velocity.x = move_toward(velocity.x, 0.0, delta * 14.0)
		velocity.z = move_toward(velocity.z, 0.0, delta * 14.0)

	if is_player and camera_rig and camera_rig.shift_lock and not is_stunned():
		visual.rotation.y = camera_rig.yaw

	visual.rotation.x = lerp(visual.rotation.x, -PI * 0.46 if knockdown_timer > 0.0 else 0.0, min(1.0, delta * 10.0))

	if not is_on_floor():
		velocity.y -= GRAVITY * delta
	elif velocity.y < 0.0:
		velocity.y = 0.0

	move_and_slide()

func _compute_ai_step(delta: float) -> Vector3:
	var players := get_tree().get_nodes_in_group("local_player")
	if players.is_empty():
		return Vector3.ZERO
	var p: Node3D = players[0]
	var to_p := p.global_position - global_position
	to_p.y = 0.0
	var dist := to_p.length()
	if dist > 26.0:
		return Vector3.ZERO
	var dir := to_p.normalized() if dist > 0.01 else Vector3.FORWARD
	visual.rotation.y = atan2(-dir.x, -dir.z)

	ai_timer -= delta
	if dist > 3.6:
		return dir
	if ai_timer <= 0.0:
		ai_timer = max(0.45, 1.2 - grade_level * 0.14)
		if grade_level >= 4 and randf() < 0.35:
			trigger_skill(2)
		else:
			trigger_m1()
	return Vector3.ZERO

func _on_hitbox_body_entered(body: Node3D) -> void:
	if body == self or body in hit_targets:
		return
	if not body.has_method("receive_hit"):
		return
	hit_targets.append(body)
	var is_finisher := combo_step == 4
	var dmg: float = move_data["m1_damage"][max(0, combo_step - 1)] * (1.35 if awakened else 1.0)
	var dir := (body.global_position - global_position)
	dir.y = 0.32 if is_finisher else 0.1
	var kb := dir.normalized() * (17.0 if is_finisher else 5.5)
	body.receive_hit(dmg, kb, is_finisher, self)
	hitstop_timer = 0.09 if is_finisher else 0.035
	if not awakened:
		ult = min(100.0, ult + (14.0 if is_finisher else 7.0))
		ult_changed.emit(ult, awakened)
	hit_landed.emit(dmg, is_finisher, move_data["labels"][0])
