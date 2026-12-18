extends Node3D

# Quạt ba tiêu: quạt một luồng gió hình nón về hướng đang đi, đẩy lùi và làm chậm quái.

var player: Node3D
var weapon_name := "Quạt ba tiêu"
var level := 1
var max_level := 5

var damage := 22.0
var interval := 2.0
var reach := 5.5
var half_angle := 0.55   # radian
var push := 12.0
var evolved := false

var timer := 0.0

func _physics_process(delta: float) -> void:
	timer += delta
	if timer >= player.cd(interval):
		timer = 0.0
		_gust()

func _gust() -> void:
	var p: Vector3 = player.global_position
	var dir: Vector3 = player.last_move_dir
	var r: float = player.area(reach)
	var dmg: float = damage * player.damage_mult
	var scene := get_tree().current_scene
	for e: Node3D in get_tree().get_nodes_in_group("enemy"):
		var off := e.global_position - p
		off.y = 0.0
		var d := off.length()
		if d > r or d < 0.01:
			continue
		if not evolved and dir.angle_to(off) > half_angle:
			continue
		player.deal_damage(e, dmg, self)
		if is_instance_valid(e):
			e.knockback(off.normalized() * push)
			e.apply_slow(0.6, 1.5)
	# Hình: chiếc quạt ba tiêu phẩy một cái về hướng đang đi
	var fan_mi: MeshInstance3D = Models.make("fan", 1.6, Color(1.0, 0.9, 0.6) if evolved else Color.WHITE, 0.2)
	if fan_mi != null:
		var yaw := atan2(-dir.x, -dir.z)
		scene.add_child(fan_mi)
		fan_mi.global_position = p + dir * 0.6 + Vector3(0, 1.2, 0)
		fan_mi.rotation = Vector3(0.35, yaw + 0.7, 0)
		var tw := fan_mi.create_tween()
		tw.tween_property(fan_mi, "rotation:y", yaw - 0.7, 0.22).set_ease(Tween.EASE_OUT)
		tw.tween_property(fan_mi, "scale", Vector3.ONE * 0.01, 0.12)
		tw.tween_callback(fan_mi.queue_free)
	if evolved:
		Fx.ring(scene, Vector3(p.x, 0.1, p.z), r, Color(0.7, 1.0, 0.85), 0.35)
	else:
		for i in 3:
			var at := p + dir.rotated(Vector3.UP, (i - 1) * half_angle * 0.7) * r * 0.6
			Fx.burst(scene, at + Vector3(0, 0.6, 0), Color(0.75, 1.0, 0.85), 5, 0.16, 5.0, 0.3)
	Sound.play(get_tree(), "dodge", 0.2)

# Tiến hóa: Quạt Tiên
func evolve() -> void:
	evolved = true
	weapon_name = "Quạt Tiên"
	damage *= 2.0
	push *= 1.3

func upgrade() -> void:
	level += 1
	if level == max_level:
		damage *= 1.8
		half_angle *= 1.4
		return
	match level:
		2: damage *= 1.35
		3: reach *= 1.2
		4: interval *= 0.8

func next_upgrade_desc() -> String:
	match level + 1:
		2: return "Sát thương +35%"
		3: return "Gió thổi xa thêm 20%"
		4: return "Quạt nhanh hơn 20%"
	return "TỐI ĐA: sát thương +80%, luồng gió rộng hơn"

func get_stats() -> Array:
	return [
		["Sát thương", "%.1f" % (damage * player.damage_mult)],
		["Tầm gió", "%.1f m" % player.area(reach)],
		["Hồi chiêu", "%.2f giây" % player.cd(interval)],
	]
