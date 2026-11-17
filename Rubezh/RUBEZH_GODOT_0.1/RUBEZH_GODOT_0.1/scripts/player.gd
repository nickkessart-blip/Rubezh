extends CharacterBody3D

@export var walk_speed: float = 4.0
@export var run_speed: float = 7.0
@export var acceleration: float = 18.0
@export var air_acceleration: float = 6.0
@export var jump_velocity: float = 4.5
@export var mouse_sensitivity: float = 0.0025
@export var gravity: float = 16.0

@onready var camera_pivot: Node3D = $CameraPivot
@onready var spring_arm: SpringArm3D = $CameraPivot/SpringArm3D

var _pitch := -0.18

func _ready() -> void:
    Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
    camera_pivot.rotation.x = _pitch

func _unhandled_input(event: InputEvent) -> void:
    if event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
        rotate_y(-event.relative.x * mouse_sensitivity)
        _pitch = clamp(_pitch - event.relative.y * mouse_sensitivity, deg_to_rad(-70.0), deg_to_rad(55.0))
        camera_pivot.rotation.x = _pitch
        get_viewport().set_input_as_handled()
    elif event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
        if Input.mouse_mode != Input.MOUSE_MODE_CAPTURED:
            Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
            get_viewport().set_input_as_handled()
    elif event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_ESCAPE:
        Input.mouse_mode = Input.MOUSE_MODE_VISIBLE if Input.mouse_mode == Input.MOUSE_MODE_CAPTURED else Input.MOUSE_MODE_CAPTURED
        get_viewport().set_input_as_handled()

func _physics_process(delta: float) -> void:
    var input_vec := Vector2.ZERO
    if Input.is_key_pressed(KEY_A): input_vec.x -= 1.0
    if Input.is_key_pressed(KEY_D): input_vec.x += 1.0
    if Input.is_key_pressed(KEY_W): input_vec.y += 1.0
    if Input.is_key_pressed(KEY_S): input_vec.y -= 1.0
    input_vec = input_vec.normalized()

    var forward := -global_transform.basis.z
    var right := global_transform.basis.x
    forward.y = 0.0
    right.y = 0.0
    forward = forward.normalized()
    right = right.normalized()

    var desired_dir := (right * input_vec.x + forward * input_vec.y).normalized()
    var running := Input.is_key_pressed(KEY_SHIFT)
    var target_speed := run_speed if running else walk_speed
    var accel := acceleration if is_on_floor() else air_acceleration

    velocity.x = move_toward(velocity.x, desired_dir.x * target_speed, accel * delta)
    velocity.z = move_toward(velocity.z, desired_dir.z * target_speed, accel * delta)

    if not is_on_floor():
        velocity.y -= gravity * delta
    else:
        if Input.is_key_pressed(KEY_SPACE):
            velocity.y = jump_velocity
        elif velocity.y < 0.0:
            velocity.y = -0.5

    move_and_slide()
