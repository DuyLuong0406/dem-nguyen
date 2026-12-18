class_name DamageNumber
extends Label3D

const MAX_ACTIVE := 45   # trần số chữ cùng lúc, tránh lag khi vòng lửa đốt cả đám quái

static var enabled: bool = true
static var active: int = 0

# Gọi từ bất kỳ đâu: DamageNumber.spawn(get_tree().current_scene, vị_trí, số, màu)
static func spawn(parent: Node, pos: Vector3, amount: float, color: Color, size_mult: float = 1.0) -> void:
	if not enabled or active >= MAX_ACTIVE or parent == null:
		return
	var n := DamageNumber.new()
	n.text = str(maxi(1, roundi(amount)))
	n.modulate = color
	n.font_size = int(40 * size_mult)
	n.position = pos   # parent là scene chính, nằm ở gốc tọa độ nên vị trí cục bộ = vị trí thế giới
	active += 1
	parent.add_child(n)

func _ready() -> void:
	billboard = BaseMaterial3D.BILLBOARD_ENABLED   # luôn quay mặt về camera
	no_depth_test = true                           # không bị vật thể che
	pixel_size = 0.01
	outline_size = 10
	outline_modulate = Color(0, 0, 0, 1)
	render_priority = 10
	outline_render_priority = 9
	tree_exiting.connect(_on_exit)

	var drift := randf_range(-0.5, 0.5)
	scale = Vector3.ONE * 0.3   # bật to ra rồi thu lại cho có lực
	var pop := create_tween()
	pop.tween_property(self, "scale", Vector3.ONE * 1.35, 0.08).set_ease(Tween.EASE_OUT)
	pop.tween_property(self, "scale", Vector3.ONE, 0.12).set_ease(Tween.EASE_IN_OUT)
	pop.tween_property(self, "scale", Vector3.ONE * 0.6, 0.3).set_delay(0.3)
	var tw := create_tween().set_parallel(true)
	tw.tween_property(self, "position:y", position.y + 1.5, 0.8).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
	tw.tween_property(self, "position:x", position.x + drift, 0.8)
	tw.tween_property(self, "modulate:a", 0.0, 0.3).set_delay(0.5)
	tw.chain().tween_callback(queue_free)

func _on_exit() -> void:
	active -= 1
