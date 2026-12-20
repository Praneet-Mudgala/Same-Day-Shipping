extends Node2D

@export var chunk_width: float = 500.0
@export var generate_ahead: float = 3000.0
@export var remove_behind: float = 1000.0
@export var road_height: float = 260.0
@export var point_spacing: float = 10.0

@onready var generated_sections = get_parent().get_node("GeneratedSections")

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
	var noise_value = terrain_noise.get_noise_1d(x)
	
	var blend = clamp((x - 300.0) / 700.0, 0.0, 1.0)
	blend = blend * blend * (3.0 - 2.0 * blend)
	
	return road_height + noise_value * 30.0 * blend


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
