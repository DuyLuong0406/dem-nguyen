extends Node3D

# Trống đồng: cứ vài giây đánh một nhịp, sóng âm lan ra gây sát thương và đẩy lùi quái xung quanh.

var player: Node3D
var weapon_name := "Trống đồng"
var level := 1
var max_level := 5

var damage := 14.0
var radius := 4.0
var interval := 2.6
var push := 9.0

var timer := 0.0

func _physics_process(delta: float) -> void:
	timer += delta
	if timer < player.cd(interval):
		return
	timer = 0.0

	var dmg: float = damage * player.damage_mult
	var center: Vector3 = player.global_position
	var r: float = player.area(radius)
	var r2 := (r + 0.5) * (r + 0.5)
	for e: Node3D in get_tree().get_nodes_in_group("enemy"):
		var d := e.global_position - center
		d.y = 0.0
		if d.length_squared() <= r2:
			player.deal_damage(e, dmg, self)
			if is_instance_valid(e) and e.has_method("knockback"):
				e.knockback(d.normalized() * push)
	var scene := get_tree().current_scene
	var bronze := Color(1.0, 0.45, 0.2) if evolved else Color(0.85, 0.6, 0.25)
	Fx.ring(scene, Vector3(center.x, 0.05, center.z), r, bronze, 0.35)
	Fx.ring(scene, Vector3(center.x, 0.08, center.z), r * 0.6, bronze.lightened(0.3), 0.25)
	# Mặt trống đồng (đĩa có ngôi sao giữa) nảy lên trên đầu nhân vật
	var face := CylinderMesh.new()
	face.top_radius = 0.7
	face.bottom_radius = 0.75
	face.height = 0.18
	Fx.pop_mesh(scene, face, center + Vector3(0, 1.6, 0), bronze, 0.4, Vector3.ONE * 0.6, Vector3.ONE * 1.3)
	var star := CylinderMesh.new()
	star.top_radius = 0.25
	star.bottom_radius = 0.25
	star.height = 0.2
	Fx.pop_mesh(scene, star, center + Vector3(0, 1.65, 0), Color(1.0, 0.9, 0.5), 0.4, Vector3.ONE * 0.6, Vector3.ONE * 1.3)

var evolved := false

# Tiến hóa: Trống Sấm Đông Sơn
func evolve() -> void:
	evolved = true
	weapon_name = "Trống Sấm Đông Sơn"
	damage *= 2.0
	push *= 1.5
	interval *= 0.7
	radius *= 1.2

func upgrade() -> void:
	level += 1
	if level == max_level:   # cấp tối đa: mạnh vọt lên
		damage *= 1.6
		radius *= 1.25
		interval *= 0.85
		return
	match level % 3:
		0:
			radius *= 1.2
		1:
			interval *= 0.88
		_:
			damage *= 1.3

func next_upgrade_desc() -> String:
	if level + 1 == max_level:
		return "TỐI ĐA: sát thương +60%, sóng rộng thêm 25%, đánh nhanh hơn 15%"
	match (level + 1) % 3:
		0:
			return "Sóng âm rộng thêm 20%"
		1:
			return "Đánh trống nhanh hơn 12%"
	return "Sát thương +30%"

func get_stats() -> Array:
	var dmg: float = damage * player.damage_mult
	return [
		["Sát thương mỗi nhịp", "%.1f" % dmg],
		["Bán kính", "%.1f" % player.area(radius)],
		["Giây giữa các nhịp", "%.2f" % player.cd(interval)],
	]
