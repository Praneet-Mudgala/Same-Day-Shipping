extends RigidBody2D

@onready var front_wheel: RigidBody2D = $FrontWheel
@onready var back_wheel: RigidBody2D = $BackWheel
@onready var package_manager = get_node_or_null("../PackageManager")
@onready var ui = get_tree().current_scene.get_node("UI")

@export var engine_force: float = 2000.0
@export var max_speed: float = 300.0
@export var wheel_radius: float = 9.0
@export var jump_strength: float = 250.0
@export var jump_tilt: float = 17000.0
@export var reverse_speed: float = 130.0

var jump_cooldown := 0.0
var movement_locked := false


func _ready():
	package_manager.packages_settled.connect(_on_packages_settled)


func _physics_process(delta: float) -> void:
	jump_cooldown = max(jump_cooldown - delta, 0.0)
	
	if movement_locked:
		linear_velocity.x = 0.0
		front_wheel.angular_velocity = 0.0
		back_wheel.angular_velocity = 0.0
		return
	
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
		var package_count = 0
		var max_package_count = 6
		
		if package_manager != null:
			package_count = package_manager.active_packages.size()
			max_package_count = package_manager.max_packages
		
		var load_ratio = float(package_count) / float (max_package_count)
		var current_jump_tilt = jump_tilt * load_ratio
		
		apply_central_impulse(Vector2.UP * jump_strength)
		apply_torque_impulse(current_jump_tilt)
		jump_cooldown = 0.8


func _on_checkpoint_detector_area_entered(area: Area2D):
	if not area.get_parent().is_in_group("checkpoints"):
		return
	
	print("Reached a checkpoint!")
	ui.update_status("You reached a checkpoint! Hold still while we restock your packages and update your rating...", 2.5)
	
	if package_manager != null:
		movement_locked = true
		
		linear_velocity = Vector2.ZERO
		angular_velocity = 0.0
		
		front_wheel.linear_velocity = Vector2.ZERO
		front_wheel.angular_velocity = 0.0
		
		back_wheel.linear_velocity = Vector2.ZERO
		back_wheel.angular_velocity = 0.0
		
		package_manager.complete_delivery()
	
	area.get_parent().queue_free()


func _on_packages_settled():
	movement_locked = false
	print("Packages secure!")
	ui.update_status("You're ready to move on!", 2)
