extends Node

@export var package_bed: Area2D
@export var package_scenes: Array[PackedScene] = []
@export var max_packages: int = 6

var active_packaged: Array[RigidBody2D] = []


func _ready():
	spawn_packages()


func spawn_packages():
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
	
	var size = shape.size
	
	var spacing_x = min(20.0, size.x / 4.0)
	var spacing_y = min(13.0, size.y / 3.0)
	
	for i in range(max_packages):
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
