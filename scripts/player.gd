extends CharacterBody3D
## Third-person platformer controller with an orbiting spring-arm camera.

@export var speed := 7.0
@export var ground_acceleration := 45.0
@export var air_acceleration := 15.0
@export var jump_velocity := 10.0
@export var gravity := 24.0
## Falling uses stronger gravity so jumps feel snappy instead of floaty.
@export var fall_gravity_multiplier := 1.6
## Releasing jump early multiplies upward speed by this, for short hops.
@export var jump_cut_multiplier := 0.5
## Grace period after walking off a ledge during which a jump still works.
@export var coyote_time := 0.12
## A jump pressed this long before landing still fires on landing.
@export var jump_buffer_time := 0.12
@export var mouse_sensitivity := 0.003
@export var camera_key_speed := 2.5
@export var fall_limit := -15.0

var spawn_point: Vector3
var _coyote_timer := 0.0
var _jump_buffer_timer := 0.0

@onready var _model: Node3D = $Model
@onready var _pivot: Node3D = $CameraPivot
@onready var _spring_arm: SpringArm3D = $CameraPivot/SpringArm3D


func _ready() -> void:
	spawn_point = global_position
	_spring_arm.add_excluded_object(get_rid())
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		_rotate_camera(-event.relative.x * mouse_sensitivity, -event.relative.y * mouse_sensitivity)
	elif event.is_action_pressed("ui_cancel"):
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	elif event is InputEventMouseButton and event.pressed:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


func _physics_process(delta: float) -> void:
	_rotate_camera(-Input.get_axis("camera_left", "camera_right") * camera_key_speed * delta, 0.0)

	if is_on_floor():
		_coyote_timer = coyote_time
	else:
		_coyote_timer -= delta
	if Input.is_action_just_pressed("jump"):
		_jump_buffer_timer = jump_buffer_time
	else:
		_jump_buffer_timer -= delta

	if not is_on_floor():
		var g := gravity * (fall_gravity_multiplier if velocity.y < 0.0 else 1.0)
		velocity.y -= g * delta

	if _jump_buffer_timer > 0.0 and _coyote_timer > 0.0:
		velocity.y = jump_velocity
		_jump_buffer_timer = 0.0
		_coyote_timer = 0.0
	if Input.is_action_just_released("jump") and velocity.y > 0.0:
		velocity.y *= jump_cut_multiplier

	var input := Input.get_vector("move_left", "move_right", "move_forward", "move_back")
	# Movement is relative to where the camera looks (yaw only).
	var direction := Basis(Vector3.UP, _pivot.rotation.y) * Vector3(input.x, 0.0, input.y)
	var accel := ground_acceleration if is_on_floor() else air_acceleration
	var horizontal := Vector2(velocity.x, velocity.z).move_toward(
			Vector2(direction.x, direction.z) * speed, accel * delta)
	velocity.x = horizontal.x
	velocity.z = horizontal.y

	move_and_slide()

	if direction.length_squared() > 0.01:
		var facing := atan2(-direction.x, -direction.z)
		_model.rotation.y = lerp_angle(_model.rotation.y, facing, 12.0 * delta)

	if global_position.y < fall_limit:
		respawn()


func respawn() -> void:
	global_position = spawn_point
	velocity = Vector3.ZERO


func _rotate_camera(yaw: float, pitch: float) -> void:
	_pivot.rotate_y(yaw)
	_spring_arm.rotation.x = clampf(_spring_arm.rotation.x + pitch, deg_to_rad(-70.0), deg_to_rad(15.0))
