extends ActiveSkill

# Nén hương [B]: cắm nén hương tại chỗ, khói thiêng tỏa vòng tròn vài giây:
# bạn đứng trong khói được hồi máu, quái trong khói bị làm chậm và mất máu dần.

var radius := 4.5
var duration := 8.0
var damage := 7.0
var heal_ps := 1.5
var evolved := false

var zones: Array = []   # {pos, left, tick, node}

func _init() -> void:
	max_level = 4
	weapon_name = "Nén hương"
	action_name = "skill_incense"
	key_code = KEY_B
	key_label = "B"
	base_cooldown = 24.0

func _activate() -> void:
	var p: Vector3 = player.global_position
	var scene := get_tree().current_scene
	var r: float = player.area(radius)
	var a := Fx.area(Color(0.85, 0.7, 1.0) if not evolved else Color(1.0, 0.85, 0.4), 0.7, 0.15)
	scene.add_child(a)
	a.global_position = Vector3(p.x, 0.07, p.z)
	a.scale = Vector3(r, 1, r)
	var stick := MeshInstance3D.new()   # nén hương đỏ cắm giữa vòng
	var c := CylinderMesh.new()
	c.top_radius = 0.04
	c.bottom_radius = 0.04
	c.height = 1.2
	stick.mesh = c
	stick.material_override = Fx.glow_mat(Color(0.8, 0.2, 0.1), 0.3)
	a.add_child(stick)
	stick.position.y = 0.6
	stick.scale = Vector3.ONE / r
	stick.scale.y = 1.0
	zones.append({"pos": p, "left": player.dur(duration), "tick": 0.0, "node": a, "r": r})

func _tick(delta: float) -> void:
	for i in range(zones.size() - 1, -1, -1):
		var z: Dictionary = zones[i]
		z["left"] -= delta
		z["tick"] -= delta
		var pos: Vector3 = z["pos"]
		var r: float = z["r"]
		if z["tick"] <= 0.0:
			z["tick"] = 0.5
			Fx.burst(get_tree().current_scene, pos + Vector3(randf_range(-r, r) * 0.5, 0.8, randf_range(-r, r) * 0.5), Color(0.85, 0.8, 0.95), 3, 0.3, 1.0, 1.0)
			for e: Node3D in get_tree().get_nodes_in_group("enemy"):
				var off := e.global_position - pos
				off.y = 0.0
				if off.length() < r:
					player.deal_damage(e, damage * player.damage_mult, self)
					if is_instance_valid(e) and e.has_method("apply_slow"):
						e.apply_slow(0.6, 0.6)
			var po: Vector3 = player.global_position - pos
			po.y = 0.0
			if po.length() < r:
				player.heal(heal_ps * 0.5 * (2.0 if evolved else 1.0))
		if z["left"] <= 0.0:
			if is_instance_valid(z["node"]):
				z["node"].queue_free()
			zones.remove_at(i)

# Tiến hóa: Hương Trầm Ngũ Phúc (cặp Vòng bạc)
func evolve() -> void:
	evolved = true
	weapon_name = "Hương Trầm Ngũ Phúc"
	radius += 2.0
	damage *= 2.0

func upgrade() -> void:
	level += 1
	if level == max_level:
		damage *= 2.0
		duration += 3.0
		return
	if level % 2 == 0:
		radius += 1.0
		heal_ps += 0.5
	else:
		damage *= 1.5

func next_upgrade_desc() -> String:
	if level + 1 == max_level:
		return "TỐI ĐA: sát thương x2, khói lâu thêm 3 giây"
	if (level + 1) % 2 == 0:
		return "Vòng khói rộng thêm 1m, hồi máu nhiều hơn"
	return "Sát thương +50%"

func get_stats() -> Array:
	return get_base_stats() + [
		["Phạm vi", "%.1f m" % player.area(radius)],
		["Thời gian", "%.1f giây" % player.dur(duration)],
		["Sát thương mỗi nhịp", "%.1f" % (damage * player.damage_mult)],
	]
