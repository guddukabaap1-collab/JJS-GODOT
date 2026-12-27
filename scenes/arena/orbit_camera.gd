extends Node3D

@export var target_path: NodePath
@export var min_pitch := -1.15
@export var max_pitch := 0.45
@export var lock_shoulder_offset := 1.15

@onready var camera: Camera3D = $SpringArm3D/Camera3D

var yaw := 0.0
var pitch := -0.25
var shift_lock := false
var target: Node3D
var drag_touch_idx := -1

func _ready() -> void:
	target = get_node_or_null(target_path)

func _unhandled_input(event: InputEvent) -> void:
	var sens: float = GameState.camera_sensitivity
	if event is InputEventScreenTouch:
		var vp_w := get_viewport().get_visible_rect().size.x
		if event.pressed:
			if drag_touch_idx == -1 and event.position.x > vp_w * 0.28 and event.position.x < vp_w * 0.80:
				drag_touch_idx = event.index
		elif event.index == drag_touch_idx:
			drag_touch_idx = -1
	elif event is InputEventScreenDrag and event.index == drag_touch_idx:
		yaw -= event.relative.x * sens
		pitch = clamp(pitch - event.relative.y * sens, min_pitch, max_pitch)
	elif event is InputEventMouseMotion and Input.is_mouse_button_pressed(MOUSE_BUTTON_RIGHT):
		yaw -= event.relative.x * sens
		pitch = clamp(pitch - event.relative.y * sens, min_pitch, max_pitch)
	elif event.is_action_pressed("toggle_lock"):
		toggle_shift_lock()

func toggle_shift_lock() -> void:
	shift_lock = !shift_lock
	GameState.shift_lock = shift_lock

func _process(delta: float) -> void:
	if not target:
		return
	global_position = global_position.lerp(target.global_position + Vector3(0.0, 1.55, 0.0), min(1.0, delta * 14.0))
	rotation = Vector3(pitch, yaw, 0.0)
	var desired_x := lock_shoulder_offset if shift_lock else 0.0
	camera.position.x = lerp(camera.position.x, desired_x, min(1.0, delta * 12.0))
