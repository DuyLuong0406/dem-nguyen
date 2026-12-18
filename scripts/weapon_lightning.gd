extends Node3D

var player: Node3D
var weapon_name := "Sấm sét"
var level := 1
var max_level := 6

var damage := 34.0
var strikes := 1
var interval := 1.6
var splash_radius := 1.8
var range_limit := 14.0

var timer := 0.0

func _physics_process(delta: float) -> void:
	timer += delta
	if timer < player.cd(interval):
		return
	timer = 0.0

	var candidates: Array[Node3D] = []
	var r2 := range_limit * range_limit
	for e: Node3D in get_tree().get_nodes_in_group("enemy"):
		if player.global_position.distance_squared_to(e.global_position) <= r2:
			candidates.append(e)
	if candidates.is_empty():
		return
	candidates.shuffle()
	for i in mini(strikes + int(player.amount_bonus), candidates.size()):
		_hit(candidates[i].global_position)

func _hit(pos: Vector3) -> void:
	Sound.play(get_tree(), "lightning", 0.15)
	var dmg: float = damage * player.damage_mult
	var sr: float = player.area(splash_radius)
	var r2 := sr * sr
	for e: Node3D in get_tree().get_nodes_in_group("enemy"):
		var dx := e.global_position.x - pos.x
		var dz := e.global_position.z - pos.z
		if dx * dx + dz * dz <= r2:
			player.deal_damage(e, dmg, self)
	_draw_bolt(pos)

func _draw_bolt(pos: Vector3) -> void:
	var scene := get_tree().current_scene
	var color := Color(1.0, 0.85, 0.3) if evolved else Color(0.7, 0.85, 1.0)
	# Tia sét gấp khúc: 5 đoạn nối từ trời xuống, mỗi điểm lệch ngẫu nhiên
	# Tia sét giáng chéo từ trời xuống (camera nhìn nghiêng nên tia hơi lệch mới thấy rõ)
	var sky := Vector3(pos.x + randf_range(-2.5, 2.5), 9.0, pos.z - 4.0)
	Fx.bolt(scene, sky, Vector3(pos.x, 0.2, pos.z), color, 0.25, 0.7)
	Fx.bolt(scene, sky, Vector3(pos.x, 0.2, pos.z), color, 0.18, 0.9)
	Fx.hit(scene, Vector3(pos.x, 0.4, pos.z), Color(0.9, 0.95, 1.0))

	var ground := Vector3(pos.x, 0.3, pos.z)
	Fx.burst(scene, ground, color, 10, 0.2, 7.0, 0.4)
	Fx.ring(scene, Vector3(pos.x, 0.05, pos.z), player.area(splash_radius), color, 0.3)

var evolved := false

# Tiến hóa: Lôi Thần
func evolve() -> void:
	evolved = true
	weapon_name = "Lôi Thần"
	strikes += 3
	damage *= 1.2   # tia sét chuyển sang màu vàng kim
	interval *= 0.7

func upgrade() -> void:
	level += 1
	if level == max_level:   # cấp tối đa: mạnh vọt lên
		strikes += 2
		damage *= 1.5
		return
	if level % 2 == 0:
		strikes += 1
	else:
		damage *= 1.3
		interval *= 0.88

func next_upgrade_desc() -> String:
	if level + 1 == max_level:
		return "TỐI ĐA: thêm 2 tia sét, sát thương +50%"
	if (level + 1) % 2 == 0:
		return "Thêm 1 tia sét mỗi lần"
	return "Sát thương +30%, sét nhanh hơn 12%"

func get_stats() -> Array:
	return [
		["Sát thương", "%.1f" % (damage * player.damage_mult)],
		["Số tia sét mỗi lần", str(strikes + int(player.amount_bonus))],
		["Chu kỳ", "%.2f giây" % player.cd(interval)],
		["Bán kính nổ", "%.1f" % player.area(splash_radius)],
	]
