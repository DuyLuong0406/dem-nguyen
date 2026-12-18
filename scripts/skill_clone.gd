extends ActiveSkill

# Phân thân [V]: gọi bóng ma đồng minh đi theo bạn, liên tục bắn tia vào quái gần nhất.

var duration := 6.0
var clones_n := 1
var damage := 22.0
var fire_every := 0.4
var evolved := false
var clones: Array = []   # {node, life, cd, angle}

func _init() -> void:
	weapon_name = "Phân thân"
	action_name = "skill_clone"
	key_code = KEY_V
	key_label = "V"
	base_cooldown = 20.0
	max_level = 4

func _activate() -> void:
	for c: Dictionary in clones:
		(c["node"] as Node).queue_free()
	clones.clear()
	for i in clones_n:
		var capsule := CapsuleMesh.new()
		capsule.radius = 0.35
		capsule.height = 1.4
		var mi := MeshInstance3D.new()
		mi.mesh = capsule
		mi.material_override = Fx.glow_mat(Color(1.0, 0.8, 0.4) if evolved else Color(0.6, 0.8, 1.0), 1.5, 0.45, true)
		mi.top_level = true
		add_child(mi)
		clones.append({"node": mi, "life": player.dur(duration), "cd": 0.0, "angle": TAU * i / clones_n})
	Fx.ring(get_tree().current_scene, player.global_position + Vector3(0, 0.05, 0), 2.5, Color(0.6, 0.8, 1.0), 0.4)

func _tick(delta: float) -> void:
	for i in range(clones.size() - 1, -1, -1):
		var c: Dictionary = clones[i]
		c["life"] -= delta
		c["cd"] -= delta
		c["angle"] += delta * 1.2
		var node: MeshInstance3D = c["node"]
		var a: float = c["angle"]
		node.global_position = player.global_position + Vector3(cos(a) * 1.8, 0.9 + sin(Time.get_ticks_msec() * 0.004 + i) * 0.15, sin(a) * 1.8)
		if c["cd"] <= 0.0:
			c["cd"] = fire_every
			_shoot(node.global_position)
		if c["life"] <= 0.0:
			node.queue_free()
			clones.remove_at(i)

func _shoot(from: Vector3) -> void:
	var target: Node3D = null
	var best := 100.0
	for e: Node3D in get_tree().get_nodes_in_group("enemy"):
		var d := e.global_position.distance_squared_to(from)
		if d < best:
			best = d
			target = e
	if target == null:
		return
	var to := target.global_position + Vector3(0, 0.6, 0)
	var dir := to - from
	Fx.bolt(get_tree().current_scene, from, to, Color(0.6, 0.85, 1.0), 0.14, 0.15)
	player.deal_damage(target, damage * player.damage_mult, self)

# Tiến hóa: Bách Quỷ Hộ Thân (cặp Áo tơi)
func evolve() -> void:
	evolved = true
	weapon_name = "Bách Quỷ Hộ Thân"
	clones_n += 1
	duration += 4.0
	damage *= 1.5

func upgrade() -> void:
	level += 1
	if level == max_level:
		damage *= 1.8
		fire_every = 0.35
		return
	match level:
		2: duration += 2.0
		3: clones_n += 1

func next_upgrade_desc() -> String:
	match level + 1:
		2: return "Phân thân tồn tại lâu thêm 2 giây"
		3: return "Gọi thêm 1 phân thân"
	return "TỐI ĐA: sát thương +80%, bắn nhanh hơn"

func get_stats() -> Array:
	return get_base_stats() + [
		["Số phân thân", str(clones_n)],
		["Sát thương mỗi tia", "%.1f" % (damage * player.damage_mult)],
		["Thời gian", "%.1f giây" % player.dur(duration)],
	]
