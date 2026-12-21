extends Node

signal packages_settled

@onready var truck_scene = get_tree().current_scene.get_node("Truck")
@onready var ui = get_tree().current_scene.get_node("UI")

@export var package_bed: Area2D
@export var package_scenes: Array[PackedScene] = []
@export var max_packages: int = 6
@export var settle_speed := 12.0
@export var settle_duration := 0.75

var active_packages: Array[RigidBody2D] = []
var pending_packages: Dictionary = {}
var total_rating: int = 0
var deliveries_completed: int = 0
var average_rating: float = 0.0
var waiting_for_packages := false
var settle_timer := 0.0


func _ready():
	package_bed.body_exited.connect(_on_package_exited)
	package_bed.body_entered.connect(_on_package_entered)
	
	truck_scene.movement_locked = false
	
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
			ui.update_status("The package was lost!", 2)
	
	if not waiting_for_packages:
		return
	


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
	
	var spacing_x = min(20.0, shape.size.x / 4.0)
	var spacing_y = min(13.0, shape.size.y / 3.0)
	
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
		
		package.freeze = true
		
		_add_spawned_package.call_deferred(
			package,
			collision,
			local_offset
		)


func _add_spawned_package(package: RigidBody2D, collision: CollisionShape2D, offset: Vector2):
	if package.get_parent() == null:
		get_tree().current_scene.add_child(package)
	
	package.global_position = collision.to_global(offset)
	@warning_ignore("standalone_expression")
	package.global_rotation - package_bed.global_rotation
	
	if not active_packages.has(package):
		active_packages.append(package)
	
	package.freeze = false


func replenish_packages():
	var missing = max_packages - active_packages.size()
	
	if missing > 0:
		spawn_packages(missing)
	
	print("Packages remaining: ", active_packages.size())
	print("New packages collected: ", missing)


func release_packages():
	await get_tree().create_timer(1.0).timeout
	
	for package in active_packages:
		if is_instance_valid(package):
			package.freeze = false
	
	waiting_for_packages = false
	packages_settled.emit()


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
	ui.update_status("A package was dropped! If you can, retrieve it in 3 seconds!", 2)


func _on_package_entered(body: Node):
	if not body is Package:
		return
	
	var package := body as Package
	
	if active_packages.has(package):
		return
	
	if pending_packages.has(body):
		pending_packages.erase(body)
		body.modulate = Color.WHITE
		
		print("Package ", body.name, " was recovered in time!")
	
	active_packages.append(body)
	
	print("Active packages: ", active_packages.size())


func complete_delivery():
	var remaining = active_packages.size()
	var stars = floori(float(remaining) / float(max_packages) * 5.0)
	
	total_rating += stars
	deliveries_completed += 1
	average_rating = float(total_rating) / float(deliveries_completed)
	
	if average_rating <= 1.0:
		var truck = get_tree().current_scene.get_node("Truck")
		truck.movement_locked = true
		
		var ui_scene = get_tree().current_scene.get_node("UI")
		ui_scene.show_game_over()
		
		return
	
	print("Delivery completed!")
	print("Packages delivered: ", remaining)
	print("Stars earned: ", stars)
	print("Average rating: ", average_rating)
	
	for package in pending_packages.keys():
		if is_instance_valid(package):
			package.queue_free()
	
	for package in get_tree().current_scene.get_children():
		if package is Package:
			package.queue_free()
	
	active_packages.clear()
	pending_packages.clear()
	
	await get_tree().process_frame
	
	spawn_packages(max_packages)
	
	waiting_for_packages = true
	release_packages()
