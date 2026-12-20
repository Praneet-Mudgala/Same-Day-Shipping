extends RigidBody2D

@onready var front_wheel: RigidBody2D = $FrontWheel
@onready var back_wheel: RigidBody2D = $BackWheel

@export var engine_force: float = 2000.0
@export var max_speed: float = 300.0
@export var wheel_radius: float = 9.0
@export var jump_strength: float = 250.0
@export var jump_tilt: float = 17000.0
@export var reverse_speed: float = 130.0

var jump_cooldown := 0.0


func _physics_process(delta: float) -> void:
	jump_cooldown = max(jump_cooldown - delta, 0.0)
	
	var direction := 0.0
	
	if Input.is_action_pressed("forward"):
		direction = 1.0
	elif Input.is_action_pressed("backward"):
		direction = -1.0
	
	if direction > 0 and linear_velocity.x < max_speed:
		apply_central_force(Vector2.RIGHT * engine_force)
	
	if direction < 0 and linear_velocity.x > -reverse_speed:
		apply_central_force(Vector2.LEFT * engine_force)
	
	var wheel_speed = linear_velocity.x / wheel_radius
	front_wheel.angular_velocity = wheel_speed
	back_wheel.angular_velocity = wheel_speed
	
	if Input.is_action_just_pressed("jump") and jump_cooldown <= 0.0:
		apply_central_impulse(Vector2.UP * jump_strength)
		apply_torque_impulse(jump_tilt)
		jump_cooldown = 0.8
