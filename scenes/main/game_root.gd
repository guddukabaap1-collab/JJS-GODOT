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
var _skill_btns: Array[Button] = []
var _btn_block: Button = null

func _ready() -> void:
	spawner.spawn_path = NodePath("../FightersRoot")
	NetworkManager.connection_status_changed.connect(_on_net_status)
	NetworkManager.peer_joined.connect(_on_peer_joined)

	for char_id in ["yuji", "sukuna", "gono"]:
		var b := lobby_ui.get_node("Root/CharBox/Btn_" + char_id) as Button
		b.pressed.connect(func(): _select_char(char_id))
		JJSTheme.style_button(b, Color(0.08, 0.10, 0.18, 0.9), Color(0.0, 0.9, 1.0, 0.85))

	for mode_pair in [["1v1", GameState.Mode.DUEL_1V1], ["ffa", GameState.Mode.PUBLIC_FFA], ["cave", GameState.Mode.CURSED_CAVE]]:
		var b := lobby_ui.get_node("Root/ModeBox/Btn_" + mode_pair[0]) as Button
		b.pressed.connect(func(): _select_mode(mode_pair[1]))
		JJSTheme.style_button(b, Color(0.10, 0.08, 0.18, 0.9), Color(0.75, 0.35, 1.0, 0.85))

	btn_host.pressed.connect(func(): NetworkManager.host_room())
	btn_join.pressed.connect(func(): NetworkManager.join_room(inp_ip.text if inp_ip.text != "" else "127.0.0.1"))
	btn_battle.pressed.connect(_enter_battle)
	btn_lobby.pressed.connect(_return_to_lobby)

	JJSTheme.style_button(btn_battle, Color(0.85, 0.12, 0.28, 0.95), Color(1.0, 0.55, 0.65, 1.0))
	JJSTheme.style_button(btn_host, Color(0.06, 0.48, 0.36, 0.92), Color(0.22, 0.95, 0.62, 0.95))
	JJSTheme.style_button(btn_join, Color(0.08, 0.26, 0.56, 0.92), Color(0.25, 0.78, 1.0, 0.95))
	JJSTheme.style_button(btn_lobby, Color(0.10, 0.12, 0.20, 0.92), Color(0.95, 0.78, 0.20, 0.95))

	JJSTheme.style_bar(bar_hp, Color(0.16, 0.92, 0.48))
	JJSTheme.style_bar(bar_ult, Color(0.66, 0.24, 1.0))

	_setup_extra_hud_controls()
	slider_sens.value = GameState.camera_sensitivity * 10000.0
	slider_sens.value_changed.connect(func(v): GameState.camera_sensitivity = v / 10000.0)

	_build_lobby_preview()
	_refresh_lobby_ui()

func _setup_extra_hud_controls() -> void:
	var hud_root := battle_hud.get_node("Root") as Control
	var action_pad := hud_root.get_node("ActionPad") as Control
	_btn_block = Button.new()
	_btn_block.name = "BtnBlock"
	_btn_block.text = "BLOCK"
	_btn_block.position = Vector2(135, 35)
	_btn_block.size = Vector2(100, 80)
	action_pad.add_child(_btn_block)

	JJSTheme.style_button(action_pad.get_node("BtnM1") as Button, Color(0.68, 0.10, 0.22, 0.94), Color(1.0, 0.35, 0.5, 1.0))
	JJSTheme.style_button(action_pad.get_node("BtnDash") as Button, Color(0.06, 0.38, 0.62, 0.94), Color(0.0, 0.92, 1.0, 1.0))
	JJSTheme.style_button(action_pad.get_node("BtnLock") as Button, Color(0.16, 0.14, 0.28, 0.94), Color(0.85, 0.72, 1.0, 0.95))
	JJSTheme.style_button(_btn_block, Color(0.55, 0.40, 0.05, 0.94), Color(1.0, 0.85, 0.20, 1.0))

	_skill_btns.clear()
	for i in range(1, 5):
		var sb := hud_root.get_node("Hotbar/Skill%d" % i) as Button
		_skill_btns.append(sb)
		JJSTheme.style_button(sb, Color(0.08, 0.11, 0.20, 0.92), Color(0.25, 0.82, 1.0, 0.9))
	JJSTheme.style_button(hud_root.get_node("Hotbar/BtnAwaken") as Button, Color(0.45, 0.06, 0.24, 0.95), Color(1.0, 0.18, 0.45, 1.0))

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
	camera_rig.yaw = 0.25
	camera_rig.pitch = -0.18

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
			rival.global_position = Vector3(0.0, 0.2, -11.5)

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
	f.cooldown_changed.connect(_on_cooldown_changed)
	f.hit_landed.connect(_on_hit_landed)
	_wire_hud_buttons(f)
	return f

func _wire_hud_buttons(f: CharacterBody3D) -> void:
	var hud_ctrl := battle_hud.get_node("Root")
	hud_ctrl.get_node("ActionPad/BtnM1").pressed.connect(f.trigger_m1)
	hud_ctrl.get_node("ActionPad/BtnDash").pressed.connect(f.trigger_dash)
	hud_ctrl.get_node("ActionPad/BtnLock").pressed.connect(camera_rig.toggle_shift_lock)
	if _btn_block:
		_btn_block.button_down.connect(func(): f.set_touch_block(true))
		_btn_block.button_up.connect(func(): f.set_touch_block(false))
	hud_ctrl.get_node("Hotbar/Skill1").pressed.connect(func(): f.trigger_skill(1))
	hud_ctrl.get_node("Hotbar/Skill2").pressed.connect(func(): f.trigger_skill(2))
	hud_ctrl.get_node("Hotbar/Skill3").pressed.connect(func(): f.trigger_skill(3))
	hud_ctrl.get_node("Hotbar/Skill4").pressed.connect(func(): f.trigger_skill(4))
	hud_ctrl.get_node("Hotbar/BtnAwaken").pressed.connect(f.trigger_awaken)

func _on_cooldown_changed(slot: int, rem: float) -> void:
	if slot < 1 or slot > _skill_btns.size():
		return
	var btn := _skill_btns[slot - 1]
	var labels: Array = MovesetRegistry.get_data(GameState.selected_character)["labels"]
	if rem > 0.05:
		btn.text = "%.1fs" % rem
		btn.modulate = Color(0.65, 0.65, 0.72, 0.85)
	else:
		btn.text = "%d: %s" % [slot, labels[slot - 1]]
		btn.modulate = Color(1.0, 1.0, 1.0, 1.0)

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
	JJSTheme.style_bar(bar_ult, Color(1.0, 0.15, 0.35) if awak else Color(0.66, 0.24, 1.0))

func _on_hit_landed(_dmg: float, is_finisher: bool, _lbl: String) -> void:
	combo_count += 1
	combo_timer = 2.4
	lbl_combo.text = "%d HITS" % combo_count
	if camera_rig and camera_rig.has_method("add_shake"):
		camera_rig.add_shake(0.35 if is_finisher else 0.14, 5.5 if is_finisher else 2.0)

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
