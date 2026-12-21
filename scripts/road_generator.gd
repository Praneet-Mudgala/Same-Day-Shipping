extends Node2D

@onready var generated_sections = get_parent().get_node("GeneratedSections")
@onready var package_manager = get_node_or_null("../../PackageManager")

@export var chunk_width: float = 500.0
@export var generate_ahead: float = 3000.0
@export var remove_behind: float = 1000.0
@export var road_height: float = 260.0
@export var point_spacing: float = 10.0
@export var checkpoint_scene: PackedScene
@export var checkpoint_interval: float = 2500.0

var next_checkpoint_x: float = 1500.0
var generated_chunks: Dictionary = {}
var terrain_noise = FastNoiseLite.new()
var truck: Node2D


func _ready():
	terrain_noise.seed = randi()
	terrain_noise.frequency = 0.0025
	terrain_noise.fractal_octaves = 3
	terrain_noise.fractal_gain = 0.4
	
	truck = get_node_or_null("../../Truck")
	
	update_chunks()


func _process (_delta):
	if truck == null:
		return
	
	update_chunks()


func get_road_height(x: float) -> float:
	var terrain_y = get_natural_road_height(x)
	
	var start_flat = 1.0 - smooth_blend(400.0, 1000.0, x)
	
	var checkpoint_index = max(0, int(round((x - 1500.0) / checkpoint_interval)))
	var checkpoint_x = 1500.0 + checkpoint_index * checkpoint_interval
	var distance = abs(x - checkpoint_x)
	
	var checkpoint_flat = 1.0 - smooth_blend(250.0, 450.0, distance)
	
	var checkpoint_height = get_natural_road_height(checkpoint_x)
	
	if checkpoint_flat > 0.0:
		terrain_y = lerp(terrain_y, checkpoint_height, checkpoint_flat)
	
	return lerp(terrain_y, road_height, start_flat)


func get_natural_road_height(x: float) -> float:
	var difficulty = clamp(x / 20000.0, 0.0, 1.0)
	difficulty = difficulty * difficulty * (3.0 - 2.0 * difficulty)
	
	var amplitude = lerp(20.0, 40.0, difficulty)
	var frequency_multiplier = lerp(0.8, 1.1, difficulty)
	
	var noise_value = terrain_noise.get_noise_1d(x * frequency_multiplier)
	
	return road_height + noise_value * amplitude


func smooth_blend(start: float, finish: float, value: float) -> float:
	var t = clamp((value - start) / (finish - start), 0.0, 1.0)
	return t * t * (3.0 - 2.0 * t)


func update_chunks():
	var truck_x: float = 0.0
	
	if truck != null:
		truck_x = truck.global_position.x
	
	var first_chunk = max(
		0,
		int((truck_x - remove_behind) / chunk_width)
	)
	var last_chunk = int(
		(truck_x + generate_ahead) / chunk_width
	)
	
	for chunk_index in range(first_chunk, last_chunk + 1):
		if not generated_chunks.has(chunk_index):
			generate_chunk(chunk_index)
	
	while next_checkpoint_x <= truck_x + generate_ahead:
		spawn_checkpoints(next_checkpoint_x)
		next_checkpoint_x += checkpoint_interval
	
	var old_chunks = []
	
	for chunk_index in generated_chunks.keys():
		if chunk_index < first_chunk:
			old_chunks.append(chunk_index)
	
	for chunk_index in old_chunks:
		generated_chunks[chunk_index].queue_free()
		generated_chunks.erase(chunk_index)


func generate_chunk(chunk_index: int):
	var start_x: float = chunk_index * chunk_width
	
	var chunk = Node2D.new()
	chunk.name = "RoadChunk_" + str(chunk_index)
	
	generated_sections.add_child(chunk)
	
	chunk.global_position = Vector2(start_x, 0)
	
	var points = PackedVector2Array()
	
	var point_count = int(chunk_width / point_spacing)
	
	for i in range(point_count + 1):
		var local_x = i * point_spacing
		var world_x = start_x + local_x
		var y = get_road_height(world_x)
		
		points.append(Vector2(local_x, y))
	
	var dirt_points = points.duplicate()
	dirt_points.append(Vector2(chunk_width, 500))
	dirt_points.append(Vector2(0, 500))
	
	var dirt = Polygon2D.new()
	dirt.polygon = dirt_points
	dirt.color = Color("8b5a36ff")
	chunk.add_child(dirt)
	
	var grass_points = points.duplicate()
	
	for i in range(points.size() -1, -1, -1):
		grass_points.append(points[i] + Vector2(0, 12))
	
	var grass = Polygon2D.new()
	grass.polygon = grass_points
	grass.color = Color("4fa245ff")
	grass.z_index = 1
	chunk.add_child(grass)
	
	var collision = CollisionPolygon2D.new()
	collision.polygon = grass_points
	
	var body = StaticBody2D.new()
	body.add_child(collision)
	chunk.add_child(body)
	
	generated_chunks[chunk_index] = chunk


func spawn_checkpoints(x: float):
	if checkpoint_scene == null:
		return
	
	var checkpoint = checkpoint_scene.instantiate()
	
	get_parent().add_child.call_deferred(checkpoint)
	
	var ground_y = get_road_height(x)
	
	checkpoint.global_position = Vector2(x + 250.0, ground_y - 32.0)
	
	checkpoint.add_to_group("checkpoints")
	
	checkpoint.checkpoint_reached.connect(_on_checkpoint_reached)


func _on_checkpoint_reached():
	if package_manager != null:
		package_manager.complete_delivery()
