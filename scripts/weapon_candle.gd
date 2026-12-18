extends Node3D

# Nến hồn: thả những đốm lửa ma tự bay đuổi theo quái, chạm là nổ.

var player: Node3D
var weapon_name := "Nến hồn"
var level := 1
var max_level := 6

var damage := 24.0
var count := 2
var interval := 2.5
var fly_speed := 7.0
var blast := 1.1
var evolved := false

var timer := 0.0
var flames: Array = []   # {node, target, left}

func _physics_process(delta: float) -> void:
	timer += delta
	if timer >= player.cd(interval):
		timer = 0.0
		_light()
	for i in range(flames.size() - 1, -1, -1):
		var f: Dictionary = flames[i]
		var node: MeshInstance3D = f["node"]
		f["left"] -= delta
		var t = f["target"]
		if not is_instance_valid(t) or t.health <= 0.0:
			t = _nearest(node.global_position)
			f["target"] = t
		if t != null:
			var to: Vector3 = t.global_position + Vector3(0, 0.6, 0) - node.global_position
			node.global_position += to.normalized() * minf(player.pspeed(fly_speed) * delta, to.length())
			if player.is_blocked(node.global_position):
				player.projectile_hit_wall(node.global_position)
				f["left"] = 0.0
			if to.length() < 0.5:
				_boom(node.global_position)
				f["left"] = 0.0
		if f["left"] <= 0.0:
			node.queue_free()
			flames.remove_at(i)

func _nearest(from: Vector3) -> Node3D:
	var best: Node3D = null
	var bd := 12.0
	for e: Node3D in get_tree().get_nodes_in_group("enemy"):
		var d := e.global_position.distance_to(from)
		if d < bd:
			bd = d
			best = e
	return best

func _light() -> void:
	var n: int = count + int(player.amount_bonus)
	for i in n:
		var s := SphereMesh.new()
		s.radius = 0.16
		s.height = 0.32
		var mi := MeshInstance3D.new()
		mi.mesh = s
		mi.material_override = Fx.glow_mat(Color(0.75, 0.95, 1.0), 3.0, 1.0, true)
		mi.top_level = true
		add_child(mi)
		mi.add_child(Fx.glow_sprite(Color(0.45, 0.8, 1.0), 1.1, 1.3))   # quầng ma trơi
		Fx.trail(mi, Color(0.45, 0.8, 1.0), 0.35, 14)
		mi.global_position = player.global_position + Vector3(randf_range(-0.6, 0.6), 1.4, randf_range(-0.6, 0.6))
		flames.append({"node": mi, "target": null, "left": player.dur(4.0)})

func _boom(pos: Vector3) -> void:
	Sound.play(get_tree(), "candle", 0.12)
	var r: float = player.area(blast)
	var dmg: float = damage * player.damage_mult
	Fx.burst(get_tree().current_scene, pos, Color(0.55, 0.85, 1.0), 6, 0.14, 4.0, 0.3)
	for e: Node3D in get_tree().get_nodes_in_group("enemy"):
		if e.global_position.distance_to(pos) < r + 0.5:
			player.deal_damage(e, dmg, self)

# Tiến hóa: Nến Vạn Hồn
func evolve() -> void:
	evolved = true
	weapon_name = "Nến Vạn Hồn"
	count += 3
	damage *= 1.5

func upgrade() -> void:
	level += 1
	if level == max_level:
		count += 2
		damage *= 1.5
		return
	match level:
		2: count += 1
		3: damage *= 1.3
		4: blast *= 1.3
		5: interval *= 0.85

func next_upgrade_desc() -> String:
	match level + 1:
		2: return "Thêm 1 đốm lửa"
		3: return "Sát thương +30%"
		4: return "Vụ nổ rộng thêm 30%"
		5: return "Thắp nhanh hơn 15%"
	return "TỐI ĐA: thêm 2 đốm lửa, sát thương +50%"

func get_stats() -> Array:
	return [
		["Sát thương mỗi đốm", "%.1f" % (damage * player.damage_mult)],
		["Số đốm lửa", str(count + int(player.amount_bonus))],
		["Hồi chiêu", "%.2f giây" % player.cd(interval)],
	]
