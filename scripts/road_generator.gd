extends Node2D

@export var road_width: float = 1800.0
@export var road_height: float = 260.0
@export var point_spacing: float = 8.0

var road_points: Array[Vector2] = []


func _ready():
	generate_road()


func generate_road():
	road_points.clear()
	
	var x = 0.0
	
	while x <= road_width:
		var y = road_height
		
		if x > 300:
			y += sin(x * 0.01) * 35.0
			y += sin(x * 0.025) * 12.0
		
		road_points.append(Vector2(x, y))
		x += point_spacing
	
	create_road_visual()
	create_road_collision()


func create_road_visual():
	var dirt_points = PackedVector2Array()
	
	for point in road_points:
		dirt_points.append(point)
	
	dirt_points.append(Vector2(road_width, 500))
	dirt_points.append(Vector2(0, 500))
	
	var dirt = Polygon2D.new()
	dirt.polygon = dirt_points
	dirt.color = Color("8b5a36ff")
	dirt.z_index = 0
	add_child(dirt)
	
	var grass_points = PackedVector2Array()
	
	for point in road_points:
		grass_points.append(point)
	
	for i in range(road_points.size() -1, -1, -1):
		var point = road_points[i]
		grass_points.append(Vector2(point.x, point.y + 10))
	
	var grass = Polygon2D.new()
	grass.polygon = grass_points
	grass.color = Color("4fa245ff")
	grass.z_index = 1
	add_child(grass)


func create_road_collision():
	var collision = CollisionPolygon2D.new()
	collision.polygon = PackedVector2Array(road_points)
	
	var collision_points = PackedVector2Array(road_points)
	collision_points.append(Vector2(road_width, 500))
	collision_points.append(Vector2(0, 500))
	
	collision.polygon = collision_points
	
	var body = StaticBody2D.new()
	body.add_child(collision)
	add_child(body)
