extends Camera3D

func _ready() -> void:
	look_at_from_position(Vector3(0, 13, 10), Vector3(0, 0, 0), Vector3.UP)
