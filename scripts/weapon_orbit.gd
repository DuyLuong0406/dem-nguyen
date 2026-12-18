extends Node3D

var player: Node3D
var weapon_name := "Đèn lồng ma"
var level := 1
var max_level := 7

var damage := 12.0
var orb_count := 2
var radius := 2.6
var spin_speed := 3.0       # radian/giây
var hit_radius := 1.1
var hit_cooldown := 0.6     # mỗi kẻ địch bị cùng một đèn đốt tối đa 1 lần / 0.6s

var clock := 0.0
var last_hit: Dictionary = {}   # id kẻ địch -> thời điểm bị đánh gần nhất
var built_count := -1
var built_area := -1.0

func _ready() -> void:
	position = Vector3(0, -0.3, 0)
	_rebuild()

func _rebuild() -> void:
	for child in get_children():
		remove_child(child)
		child.queue_free()

	# Đèn lồng giấy đỏ (tiến hóa: xanh ma trơi), nắp và đáy vàng đồng
	var body_color := Color(0.3, 0.9, 1.0) if evolved else Color(1.0, 0.25, 0.12)
	var mat := Fx.glow_mat(body_color, 1.6)
	var cap_mat := Fx.glow_mat(Color(1.0, 0.78, 0.3), 0.4)

	var n := orb_count + int(player.amount_bonus)
	var a_mult: float = player.area_mult
	built_count = n
	built_area = a_mult
	for i in n:
		var sphere := SphereMesh.new()
		sphere.radius = 0.32 * a_mult
		sphere.height = 0.8 * a_mult
		var orb := MeshInstance3D.new()
		orb.mesh = sphere
		orb.material_override = mat
		orb.add_child(Fx.glow_sprite(body_color, 1.6 * a_mult, 0.9))   # quầng sáng đèn lồng
		for y_sign in [-1.0, 1.0]:
			var cap := CylinderMesh.new()
			cap.top_radius = 0.16 * a_mult
			cap.bottom_radius = 0.16 * a_mult
			cap.height = 0.1 * a_mult
			var cap_mi := MeshInstance3D.new()
			cap_mi.mesh = cap
			cap_mi.material_override = cap_mat
			cap_mi.position.y = y_sign * 0.4 * a_mult
			orb.add_child(cap_mi)
		var tassel := BoxMesh.new()
		tassel.size = Vector3(0.04, 0.3, 0.04) * a_mult
		var t_mi := MeshInstance3D.new()
		t_mi.mesh = tassel
		t_mi.material_override = cap_mat
		t_mi.position.y = -0.6 * a_mult
		orb.add_child(t_mi)
		var a := TAU * i / n
		orb.position = Vector3(cos(a), 0.0, sin(a)) * radius * a_mult
		add_child(orb)

func _physics_process(delta: float) -> void:
	clock += delta
	if built_count != orb_count + int(player.amount_bonus) or built_area != player.area_mult:
		_rebuild()   # Số lượng / Phạm vi vừa đổi
	rotation.y += player.pspeed(spin_speed) * delta
	for orb: Node3D in get_children():
		orb.rotation.z = sin(clock * 5.0 + orb.position.x) * 0.25   # đung đưa
	if last_hit.size() > 400:
		_prune()

	var dmg: float = damage * player.damage_mult
	var hr: float = player.area(hit_radius)
	var r2 := hr * hr

	var orb_positions: Array[Vector3] = []   # lấy vị trí thân đèn
	for orb: Node3D in get_children():
		orb_positions.append(orb.global_position)

	for enemy: Node3D in get_tree().get_nodes_in_group("enemy"):
		var id := enemy.get_instance_id()
		var last: float = last_hit.get(id, -100.0)
		if clock - last < hit_cooldown:
			continue
		var ep := enemy.global_position
		for p in orb_positions:
			var dx := ep.x - p.x
			var dz := ep.z - p.z
			if dx * dx + dz * dz <= r2:
				player.deal_damage(enemy, dmg, self)
				last_hit[id] = clock
				break

func _prune() -> void:
	for id in last_hit.keys():
		if clock - last_hit[id] > hit_cooldown:
			last_hit.erase(id)

var evolved := false

# Tiến hóa: Hồn Đăng
func evolve() -> void:
	evolved = true
	weapon_name = "Hồn Đăng"
	orb_count += 2
	damage *= 2.0
	radius *= 1.3
	_rebuild()

func upgrade() -> void:
	level += 1
	if level == max_level:   # cấp tối đa: mạnh vọt lên
		orb_count += 2
		damage *= 1.4
		_rebuild()
		return
	if level % 2 == 0:
		orb_count += 1
		_rebuild()
	else:
		damage *= 1.3
		spin_speed *= 1.1

func next_upgrade_desc() -> String:
	if level + 1 == max_level:
		return "TỐI ĐA: thêm 2 đèn lồng, sát thương +40%"
	if (level + 1) % 2 == 0:
		return "Thêm 1 đèn lồng"
	return "Sát thương +30%, xoay nhanh hơn 10%"

func get_stats() -> Array:
	return [
		["Sát thương mỗi lần chạm", "%.1f" % (damage * player.damage_mult)],
		["Số đèn lồng", str(orb_count + int(player.amount_bonus))],
		["Bán kính quỹ đạo", "%.1f" % player.area(radius)],
		["Tốc độ xoay", "%.2f vòng/giây" % (player.pspeed(spin_speed) / TAU)],
	]
