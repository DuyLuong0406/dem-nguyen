extends Node3D

# Ấn đồng: chiếc ấn rơi từ trời xuống chỗ đông quái nhất, đập choáng quái.

var player: Node3D
var weapon_name := "Ấn đồng"
var level := 1
var max_level := 6

var damage := 30.0
var count := 1
var radius := 2.0
var interval := 3.0
var stun := 0.8
var drop_time := 0.4
var evolved := false

var timer := 0.0
var falling: Array = []   # {node, pos, left}

func _physics_process(delta: float) -> void:
	timer += delta
	if timer >= player.cd(interval):
		timer = 0.0
		for i in count + int(player.amount_bonus):
			_drop(_densest_spot(i))
	for i in range(falling.size() - 1, -1, -1):
		var f: Dictionary = falling[i]
		f["left"] -= delta
		var node: MeshInstance3D = f["node"]
		node.global_position.y = 0.6 + 6.0 * maxf(f["left"], 0.0) / drop_time
		if f["left"] <= 0.0:
			_slam(f["pos"])
			node.queue_free()
			falling.remove_at(i)

# Chọn quái có nhiều quái khác đứng gần nhất (xét tối đa 40 con gần người chơi)
func _densest_spot(skip: int) -> Vector3:
	var list: Array = []
	for e: Node3D in get_tree().get_nodes_in_group("enemy"):
		if e.global_position.distance_to(player.global_position) < 12.0:
			list.append(e)
		if list.size() >= 40:
			break
	if list.is_empty():
		return player.global_position + Vector3(randf_range(-4, 4), 0, randf_range(-4, 4))
	var scored: Array = []
	for a: Node3D in list:
		var n := 0
		for b: Node3D in list:
			if a.global_position.distance_squared_to(b.global_position) < 9.0:
				n += 1
		scored.append([n, a.global_position])
	scored.sort_custom(func(x: Array, y: Array) -> bool: return x[0] > y[0])
	return scored[mini(skip * 3, scored.size() - 1)][1]

func _drop(pos: Vector3) -> void:
	var box := BoxMesh.new()
	box.size = Vector3(1.0, 0.7, 1.0) * player.area_mult
	var mi := MeshInstance3D.new()
	mi.mesh = box
	mi.material_override = Fx.glow_mat(Color(1.0, 0.7, 0.3) if evolved else Color(0.75, 0.5, 0.25), 0.6)
	mi.top_level = true
	add_child(mi)
	var ground := Vector3(pos.x, 0.0, pos.z)
	mi.global_position = ground + Vector3(0, 6.6, 0)
	Fx.ring(get_tree().current_scene, ground + Vector3(0, 0.05, 0), player.area(radius), Color(1.0, 0.3, 0.2), drop_time)
	falling.append({"node": mi, "pos": ground, "left": drop_time})

func _slam(pos: Vector3) -> void:
	var scene := get_tree().current_scene
	var r: float = player.area(radius)
	Fx.burst(scene, pos + Vector3(0, 0.3, 0), Color(0.8, 0.6, 0.35), 12, 0.2, 6.0, 0.4)
	Fx.shake(get_tree(), 0.15)
	Sound.play(get_tree(), "kill")
	var dmg: float = damage * player.damage_mult
	for e: Node3D in get_tree().get_nodes_in_group("enemy"):
		var off := e.global_position - pos
		off.y = 0.0
		if off.length() < r + 0.4:
			player.deal_damage(e, dmg, self)
			if is_instance_valid(e) and e.has_method("apply_slow"):
				e.apply_slow(0.0, stun)

# Tiến hóa: Ấn Ngọc Hoàng (cặp Máu tối đa)
func evolve() -> void:
	evolved = true
	weapon_name = "Ấn Ngọc Hoàng"
	count += 2
	damage *= 2.0
	stun = 1.5

func upgrade() -> void:
	level += 1
	if level == max_level:
		count += 1
		damage *= 1.5
		return
	match level:
		2: damage *= 1.3
		3: count += 1
		4: radius *= 1.25
		5: interval *= 0.85

func next_upgrade_desc() -> String:
	match level + 1:
		2: return "Sát thương +30%"
		3: return "Thả thêm 1 ấn"
		4: return "Vùng đập rộng thêm 25%"
		5: return "Thả nhanh hơn 15%"
	return "TỐI ĐA: thêm 1 ấn, sát thương +50%"

func get_stats() -> Array:
	return [
		["Sát thương mỗi ấn", "%.1f" % (damage * player.damage_mult)],
		["Số ấn", str(count + int(player.amount_bonus))],
		["Choáng", "%.1f giây" % stun],
	]
