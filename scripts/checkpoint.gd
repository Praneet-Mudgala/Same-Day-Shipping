extends Node2D

signal checkpoint_reached


func _on_detection_area_body_entered(body: Node2D):
	print("checkpoint detected an ", body.name)
	if body.name == "Truck":
		print("detected, ", body.name)
		checkpoint_reached.emit()
		queue_free()
