extends CanvasLayer

@onready var speed_label = $HUD/SpeedLabel
@onready var package_label = $HUD/PackageLabel
@onready var distance_label = $HUD/DistanceLabel
@onready var checkpoint_label = $HUD/CheckpointLabel
@onready var rating_label = $HUD/RatingLabel
@onready var status_label = $HUD/StatusLabel

@onready var game_over_panel = $HUD/GameOverPanel
@onready var restart_button = $HUD/GameOverPanel/RestartButton

@onready var truck = get_parent().get_node("Truck")
@onready var package_manager = get_parent().get_node("PackageManager")
@onready var road_generator = get_parent().get_node("Road/RoadGenerator")

var status_timer := 0.0
var starting_x := 0.0


func _ready():
	starting_x = truck.global_position.x
	game_over_panel.visible = false
	restart_button.pressed.connect(_on_restart_pressed)


func _process(delta):
	var speed = truck.linear_velocity.length() * 2.237
	update_speed(roundi(speed))
	
	update_packages(package_manager.active_packages.size(), package_manager.max_packages)
	
	var distance = truck.global_position.x - starting_x
	update_distance(roundi(max(0.0, distance)))
	
	var interval = road_generator.checkpoint_interval
	var next_checkpoint = 1500.0
	if truck.global_position.x >= 1500.0:
		var checkpoint_index = floori((truck.global_position.x - 1500.0) / interval) + 1
		next_checkpoint += checkpoint_index * interval
	var remaining = max(0.0, next_checkpoint - truck.global_position.x)
	update_checkpoint(roundi(remaining))
	
	update_rating(package_manager.average_rating)
	
	if status_timer > 0.0:
		status_timer -= delta
		
		if status_timer <= 0.0:
			status_label.text = ""


func update_speed(speed: float):
	speed_label.text = "Speed: %dmph" % roundi(speed)


func update_packages(current: int, maximum: int):
	package_label.text = "Packages: %d/%d" % [current, maximum]


func update_distance(distance: float):
	distance_label.text = "Distance: %dm" % roundi(distance)


func update_checkpoint(distance: float):
	checkpoint_label.text = "Checkpoint: %dm" % roundi(distance)


func update_rating(rating: float):
	rating_label.text = "Rating: %.1f ⭐" % rating


func update_status(message: String, duration: float):
	status_label.text = message
	status_timer = duration


func show_game_over():
	game_over_panel.visible = true


func _on_restart_pressed():
	get_tree().reload_current_scene()
