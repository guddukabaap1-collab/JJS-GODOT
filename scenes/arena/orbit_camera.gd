extends Node3D

@export var target_path: NodePath
@export var min_pitch := -0.95
@export var max_pitch := 0.28
@export var lock_shoulder_offset := 1.35

@onready var spring_arm: SpringArm3D = $SpringArm3D
@onready var camera: Camera3D = $SpringArm3D/Camera3D

var yaw := 0.0
var pitch := -0.22
var shift_lock := false
var target: Node3D
var drag_touch_idx := -1
var shake_trauma := 0.0
var fov_boost := 0.0

func _ready() -> void:
	target = get_node_or_null(target_path)
	if spring_arm:
		spring_arm.spring_length = 10.5

func add_shake(amount: float, fov_kick: float = 4.0) -> void:
	shake_trauma = min(1.0, shake_trauma + amount)
	fov_boost = max(fov_boost, fov_kick)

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
	var desired_pos := target.global_position + Vector3(0.0, 1.85, 0.0)
	global_position = global_position.lerp(desired_pos, min(1.0, delta * 14.0))

	shake_trauma = max(0.0, shake_trauma - delta * 2.6)
	fov_boost = max(0.0, fov_boost - delta * 18.0)
	var shake_mag := shake_trauma * shake_trauma * 0.14
	var jitter := Vector3(randf_range(-shake_mag, shake_mag), randf_range(-shake_mag, shake_mag), 0.0)
	rotation = Vector3(pitch, yaw, 0.0) + jitter

	if spring_arm:
		var target_len := 8.8 if shift_lock else 10.8
		spring_arm.spring_length = lerp(spring_arm.spring_length, target_len, min(1.0, delta * 10.0))

	var desired_x := lock_shoulder_offset if shift_lock else 0.0
	camera.position.x = lerp(camera.position.x, desired_x, min(1.0, delta * 12.0))
	camera.fov = lerp(camera.fov, 56.0 + fov_boost, min(1.0, delta * 14.0))
