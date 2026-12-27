extends Node3D

@export var fighter_scene: PackedScene

@onready var world_root: Node3D = $WorldRoot
@onready var fighters_root: Node3D = $FightersRoot
@onready var camera_rig: Node3D = $CameraRig
@onready var lobby_ui: CanvasLayer = $LobbyUI
@onready var battle_hud: CanvasLayer = $BattleHUD
@onready var spawner: MultiplayerSpawner = $MultiplayerSpawner

@onready var lbl_coins: Label = $LobbyUI/Root/TopBar/CoinsLabel
@onready var lbl_status: Label = $LobbyUI/Root/StatusLabel
@onready var inp_ip: LineEdit = $LobbyUI/Root/NetBar/IPInput
@onready var btn_host: Button = $LobbyUI/Root/NetBar/BtnHost
@onready var btn_join: Button = $LobbyUI/Root/NetBar/BtnJoin
@onready var btn_battle: Button = $LobbyUI/Root/BtnBattle
@onready var slider_sens: HSlider = $LobbyUI/Root/SensSlider

@onready var bar_hp: ProgressBar = $BattleHUD/Root/TopHUD/PlayerHP
@onready var bar_ult: ProgressBar = $BattleHUD/Root/TopHUD/PlayerUlt
@onready var lbl_combo: Label = $BattleHUD/Root/TopHUD/ComboLabel
@onready var btn_lobby: Button = $BattleHUD/Root/TopHUD/BtnLobby

var local_fighter: CharacterBody3D = null
var in_lobby := true
var combo_count := 0
var combo_timer := 0.0

func _ready() -> void:
	spawner.spawn_path = NodePath("../FightersRoot")
	NetworkManager.connection_status_changed.connect(_on_net_status)
	NetworkManager.peer_joined.connect(_on_peer_joined)

	for char_id in ["yuji", "sukuna", "gono"]:
		var b := lobby_ui.get_node("Root/CharBox/Btn_" + char_id) as Button
		b.pressed.connect(func(): _select_char(char_id))

	for mode_pair in [["1v1", GameState.Mode.DUEL_1V1], ["ffa", GameState.Mode.PUBLIC_FFA], ["cave", GameState.Mode.CURSED_CAVE]]:
		var b := lobby_ui.get_node("Root/ModeBox/Btn_" + mode_pair[0]) as Button
		b.pressed.connect(func(): _select_mode(mode_pair[1]))

	btn_host.pressed.connect(func(): NetworkManager.host_room())
	btn_join.pressed.connect(func(): NetworkManager.join_room(inp_ip.text if inp_ip.text != "" else "127.0.0.1"))
	btn_battle.pressed.connect(_enter_battle)
	btn_lobby.pressed.connect(_return_to_lobby)

	slider_sens.value = GameState.camera_sensitivity * 10000.0
	slider_sens.value_changed.connect(func(v): GameState.camera_sensitivity = v / 10000.0)

	_build_lobby_preview()
	_refresh_lobby_ui()

func _select_char(char_id: String) -> void:
	GameState.selected_character = char_id
	if local_fighter:
		local_fighter.apply_character(char_id)
	_refresh_lobby_ui()

func _select_mode(mode: GameState.Mode) -> void:
	GameState.selected_mode = mode
	_refresh_lobby_ui()

func _refresh_lobby_ui() -> void:
	lbl_coins.text = "COINS: %d" % GameState.coins
	var data := MovesetRegistry.get_data(GameState.selected_character)
	var labels: Array = data["labels"]
	for i in range(4):
		var slot_btn := battle_hud.get_node("Root/Hotbar/Skill%d" % (i + 1)) as Button
		slot_btn.text = "%d: %s" % [i + 1, labels[i]]

func _clear_children(node: Node) -> void:
	for c in node.get_children():
		c.queue_free()

func _build_lobby_preview() -> void:
	in_lobby = true
	lobby_ui.visible = true
	battle_hud.visible = false
	_clear_children(world_root)
	_clear_children(fighters_root)
	WorldBuilder.build_jjs_city(world_root)
	var preview := fighter_scene.instantiate() as CharacterBody3D
	preview.name = "LobbyAvatar"
	preview.char_id = GameState.selected_character
	preview.is_player = false
	fighters_root.add_child(preview)
	preview.global_position = Vector3(0.0, 0.2, 0.0)
	camera_rig.target = preview
	camera_rig.yaw = 0.35
	camera_rig.pitch = -0.15

func _enter_battle() -> void:
	in_lobby = false
	lobby_ui.visible = false
	battle_hud.visible = true
	_clear_children(world_root)
	_clear_children(fighters_root)

	var is_cave := GameState.selected_mode == GameState.Mode.CURSED_CAVE
	if is_cave:
		var zones := WorldBuilder.build_cursed_cave(world_root)
		for z in zones:
			var curse := fighter_scene.instantiate() as CharacterBody3D
			curse.name = "Curse_G%d" % z["grade"]
			curse.char_id = "sukuna" if z["grade"] >= 4 else "yuji"
			curse.is_player = false
			curse.is_enemy_ai = true
			curse.grade_level = z["grade"]
			curse.max_hp = z["hp"]
			curse.hp = z["hp"]
			curse.ai_damage = z["dmg"]
			curse.coin_reward = z["coins"]
			fighters_root.add_child(curse)
			curse.global_position = Vector3(0.0, 0.2, z["z"])
	else:
		WorldBuilder.build_jjs_city(world_root)
		if GameState.selected_mode == GameState.Mode.DUEL_1V1:
			var rival := fighter_scene.instantiate() as CharacterBody3D
			rival.name = "RivalAI"
			rival.char_id = "sukuna" if GameState.selected_character != "sukuna" else "yuji"
			rival.is_player = false
			rival.is_enemy_ai = true
			rival.grade_level = 2
			rival.max_hp = 120.0
			rival.hp = 120.0
			fighters_root.add_child(rival)
			rival.global_position = Vector3(0.0, 0.2, -9.0)

	var peer_id := multiplayer.get_unique_id() if multiplayer.has_multiplayer_peer() else 1
	local_fighter = _spawn_player_fighter(peer_id, GameState.selected_character, Vector3(0.0, 0.2, 6.0))
	camera_rig.target = local_fighter
	_refresh_lobby_ui()

func _spawn_player_fighter(peer_id: int, char_id: String, pos: Vector3) -> CharacterBody3D:
	var f := fighter_scene.instantiate() as CharacterBody3D
	f.name = "Player_%d" % peer_id
	f.char_id = char_id
	f.is_player = true
	f.is_enemy_ai = false
	f.camera_rig = camera_rig
	f.add_to_group("local_player")
	if multiplayer.has_multiplayer_peer():
		f.set_multiplayer_authority(peer_id)
	fighters_root.add_child(f)
	f.global_position = pos
	f.hp_changed.connect(_on_player_hp_changed)
	f.ult_changed.connect(_on_player_ult_changed)
	f.hit_landed.connect(_on_hit_landed)
	_wire_hud_buttons(f)
	return f

func _wire_hud_buttons(f: CharacterBody3D) -> void:
	var hud_ctrl := battle_hud.get_node("Root")
	hud_ctrl.get_node("ActionPad/BtnM1").pressed.connect(f.trigger_m1)
	hud_ctrl.get_node("ActionPad/BtnDash").pressed.connect(f.trigger_dash)
	hud_ctrl.get_node("ActionPad/BtnLock").pressed.connect(camera_rig.toggle_shift_lock)
	hud_ctrl.get_node("Hotbar/Skill1").pressed.connect(func(): f.trigger_skill(1))
	hud_ctrl.get_node("Hotbar/Skill2").pressed.connect(func(): f.trigger_skill(2))
	hud_ctrl.get_node("Hotbar/Skill3").pressed.connect(func(): f.trigger_skill(3))
	hud_ctrl.get_node("Hotbar/Skill4").pressed.connect(func(): f.trigger_skill(4))
	hud_ctrl.get_node("Hotbar/BtnAwaken").pressed.connect(f.trigger_awaken)

func _on_peer_joined(id: int) -> void:
	if not in_lobby and multiplayer.is_server():
		_spawn_player_fighter(id, "gono", Vector3(3.0, 0.2, 6.0))

func _return_to_lobby() -> void:
	local_fighter = null
	_build_lobby_preview()
	_refresh_lobby_ui()

func _on_net_status(text: String, color: Color) -> void:
	lbl_status.text = text
	lbl_status.modulate = color

func _on_player_hp_changed(cur: float, max_v: float) -> void:
	bar_hp.max_value = max_v
	bar_hp.value = cur

func _on_player_ult_changed(cur: float, awak: bool) -> void:
	bar_ult.value = cur
	bar_ult.modulate = Color(1.0, 0.15, 0.35) if awak else Color(0.65, 0.2, 1.0)

func _on_hit_landed(_dmg: float, _fin: bool, _lbl: String) -> void:
	combo_count += 1
	combo_timer = 2.4
	lbl_combo.text = "%d HITS" % combo_count

func _process(delta: float) -> void:
	if combo_timer > 0.0:
		combo_timer -= delta
		if combo_timer <= 0.0:
			combo_count = 0
			lbl_combo.text = ""
	if not in_lobby and local_fighter:
		var joy_bg := battle_hud.get_node("Root/JoyBG") as Control
		var joy_knob := joy_bg.get_node("JoyKnob") as Control
		var rect := joy_bg.get_global_rect()
		var center := rect.position + rect.size * 0.5
		if Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT):
			var mp := get_viewport().get_mouse_position()
			if rect.grow(24.0).has_point(mp):
				var d := mp - center
				var max_r := rect.size.x * 0.42
				if d.length() > max_r:
					d = d.normalized() * max_r
				joy_knob.position = (joy_bg.size - joy_knob.size) * 0.5 + d
				local_fighter.touch_move = d / max_r
				return
		joy_knob.position = (joy_bg.size - joy_knob.size) * 0.5
		local_fighter.touch_move = Vector2.ZERO
