extends Node2D

@onready var background = $BGSprite
@onready var camera = get_viewport().get_camera_2d()

var time := 0.0

func _process(delta):
	time += delta
	
	if camera == null:
		camera = get_viewport().get_camera_2d()
		return
	
	background.global_position = camera.get_screen_center_position() + Vector2(
		sin(time * 0.3) * 8.0,
		sin(time * 0.3) * 5.0
	)
	
