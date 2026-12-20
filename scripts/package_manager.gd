extends Node

@export var package_bed: Area2D
@export var package_scenes: Array[PackedScene] = []
@export var max_packages: int = 6

var active_packages: Array[RigidBody2D] = []
var pending_packages: Dictionary = {}


func _ready():
	package_bed.body_exited.connect(_on_package_exited)
	package_bed.body_entered.connect(_on_package_entered)
	
	spawn_packages(6)


func _process(delta):
	for package in pending_packages.keys():
		if not is_instance_valid(package):
			pending_packages.erase(package)
			continue
		
		var data = pending_packages[package]
		
		data["time_left"] -= delta
		data ["blink_timer"] -= delta
		
		if data["blink_timer"] <= 0.0:
			data["is_red"] = not data["is_red"]
			data["blink_timer"] = 0.5
			
			if data["is_red"]:
				package.modulate = Color.WHITE
			else:
				package.modulate = Color.RED
		
		pending_packages[package] = data
		
		if data["time_left"] <= 0.0:
			pending_packages.erase(package)
			package.queue_free()
			
			print("Package ", package.name, " was lost! Remaining: ", active_packages.size())


func spawn_packages(amount: int = -1):
	if package_bed == null:
		push_error("PackageBed has not been assigned.")
		return
	if package_scenes.is_empty():
		push_error("No package scenes assigned.")
		return
	
	var collision = package_bed.get_node("CollisionShape2D")
	var shape = collision.shape
	
	if not shape is RectangleShape2D:
		push_error("PackageBed needs a rectangle shape.")
		return
	
	if amount == -1:
		amount = max_packages
	
	var size = shape.size
	
	var spacing_x = min(20.0, size.x / 4.0)
	var spacing_y = min(13.0, size.y / 3.0)
	
	for i in range(amount):
		var package_scene = package_scenes.pick_random()
		var package = package_scene.instantiate() as RigidBody2D
		
		if package == null:
			continue
		
		get_tree().current_scene.add_child.call_deferred(package)
		
		var column = i % 3
		@warning_ignore("integer_division")
		var row = int(i / 3)
		
		var local_offset = Vector2(
			(column - 1) * spacing_x,
			(row - 0.5) * spacing_y
		)
		
		package.global_position = collision.to_global(local_offset)
		package.global_rotation = package_bed.global_rotation


func replenish_packages():
	var missing = max_packages - active_packages.size()
	
	if missing > 0:
		spawn_packages(missing)
	
	print("Packages remaining: ", active_packages.size())
	print("New packages collected: ", missing)


func _on_package_exited(body: Node):
	if not body is Package:
		return
	if not body is RigidBody2D:
		return
	if not active_packages.has(body):
		return
	
	active_packages.erase(body)
	
	pending_packages[body] = {
		"time_left": 3.0,
		"blink_timer": 0.5,
		"is_red": false
	}
	
	print("Package ", body.name, "is pending.")


func _on_package_entered(body: Node):
	if not body is Package:
		return
	if not body is RigidBody2D:
		return
	if active_packages.has(body):
		return
	
	if pending_packages.has(body):
		pending_packages.erase(body)
		body.modulate = Color.WHITE
		
		print("Package ", body.name, " was recovered in time!")
	
	active_packages.append(body)
	
	print("Active packages: ", active_packages.size())
