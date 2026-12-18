extends ActiveSkill

# Nước phép [C]: mưa nước phép một vùng quanh chỗ đứng, đốt quái liên tục.
# Cấp tối đa: vùng mưa đi theo người chơi.

var radius := 4.5
var duration := 4.0
var damage := 8.0       # mỗi nhịp 0.4 giây
var follow := false
var evolved := false
var zones: Array = []   # {pos, life, tick, disc}

func _init() -> void:
	weapon_name = "Nước phép"
	action_name = "skill_holywater"
	key_code = KEY_C
	key_label = "C"
	base_cooldown = 14.0
	max_level = 5

func _activate() -> void:
	var disc := Fx.area(Color(0.35, 0.7, 1.0), 1.0, 0.12)
	disc.top_level = true
	add_child(disc)
	var p: Vector3 = player.global_position
	disc.global_position = Vector3(p.x, 0.06, p.z)
	zones.append({"pos": Vector3(p.x, 0, p.z), "life": player.dur(duration), "tick": 0.0, "disc": disc})

func _tick(delta: float) -> void:
	var r: float = player.area(radius)
	for i in range(zones.size() - 1, -1, -1):
		var z: Dictionary = zones[i]
		z["life"] -= delta
		z["tick"] -= delta
		if follow:
			var p: Vector3 = player.global_position
			z["pos"] = Vector3(p.x, 0, p.z)
		var disc: MeshInstance3D = z["disc"]
		disc.global_position = z["pos"] + Vector3(0, 0.06, 0)
		disc.scale = Vector3(r, 1, r)
		if z["tick"] <= 0.0:
			z["tick"] = 0.4
			# giọt mưa rơi
			var drop: Vector3 = z["pos"] + Vector3(randf_range(-r, r) * 0.7, 2.5, randf_range(-r, r) * 0.7)
			Fx.burst(get_tree().current_scene, drop, Color(0.55, 0.85, 1.0), 4, 0.12, 3.0, 0.3)
			var dmg: float = damage * player.damage_mult
			for e: Node3D in get_tree().get_nodes_in_group("enemy"):
				var off: Vector3 = e.global_position - z["pos"]
				off.y = 0.0
				if off.length() < r:
					player.deal_damage(e, dmg, self)
			if evolved and (player.global_position - z["pos"]).length() < r:
				player.heal(0.25)
		if z["life"] <= 0.0:
			disc.queue_free()
			zones.remove_at(i)

# Tiến hóa: Mưa Cam Lộ (cặp Da đồng): hồi máu khi đứng trong mưa
func evolve() -> void:
	evolved = true
	weapon_name = "Mưa Cam Lộ"
	radius *= 1.3
	damage *= 1.5

func upgrade() -> void:
	level += 1
	if level == max_level:
		follow = true
		damage *= 1.5
		return
	match level:
		2: radius *= 1.2
		3: damage *= 1.4
		4: duration += 1.5

func next_upgrade_desc() -> String:
	match level + 1:
		2: return "Vùng mưa rộng thêm 20%"
		3: return "Sát thương +40%"
		4: return "Mưa lâu thêm 1.5 giây"
	return "TỐI ĐA: vùng mưa đi theo bạn, sát thương +50%"

func get_stats() -> Array:
	return get_base_stats() + [
		["Sát thương mỗi 0.4 giây", "%.1f" % (damage * player.damage_mult)],
		["Bán kính", "%.1f m" % player.area(radius)],
		["Thời gian mưa", "%.1f giây" % player.dur(duration)],
	]
