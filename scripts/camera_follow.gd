extends Camera3D

@export var target: Node3D
@export var offset := Vector3(0, 14, 9)
@export var smoothing: float = 8.0
@export var look_ahead: float = 0.35   # camera nhìn trước theo hướng chạy (giây vận tốc)
var _ahead := Vector3.ZERO
var _t := 0.0

var shake_power := 0.0

func _ready() -> void:
	add_to_group("camera")

func shake(amount: float) -> void:
	shake_power = minf(maxf(shake_power, amount), 1.2)

func _process(delta: float) -> void:
	_t += delta
	if target:
		var vel: Vector3 = target.velocity if "velocity" in target else Vector3.ZERO
		vel.y = 0.0
		_ahead = _ahead.lerp(vel * look_ahead, 1.0 - exp(-3.0 * delta))
		# lerp kiểu mũ: mượt như nhau ở mọi FPS
		global_position = global_position.lerp(target.global_position + offset + _ahead, 1.0 - exp(-smoothing * delta))
	shake_power = move_toward(shake_power, 0.0, delta * 2.5)
	# rung bằng sóng sin lệch pha thay vì ngẫu nhiên mỗi khung: rung "mềm" hơn, đỡ chóng mặt
	h_offset = (sin(_t * 47.0) + sin(_t * 31.0) * 0.5) * 0.67 * shake_power
	v_offset = (sin(_t * 41.0 + 1.3) + sin(_t * 27.0) * 0.5) * 0.67 * shake_power
