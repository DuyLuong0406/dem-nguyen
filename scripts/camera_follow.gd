extends Camera3D

@export var target: Node3D
@export var offset := Vector3(0, 14, 9)
@export var smoothing: float = 8.0

var shake_power := 0.0

func _ready() -> void:
	add_to_group("camera")

func shake(amount: float) -> void:
	shake_power = minf(maxf(shake_power, amount), 1.2)

func _process(delta: float) -> void:
	if target:
		global_position = global_position.lerp(target.global_position + offset, smoothing * delta)
	shake_power = move_toward(shake_power, 0.0, delta * 2.5)
	h_offset = randf_range(-1.0, 1.0) * shake_power
	v_offset = randf_range(-1.0, 1.0) * shake_power
