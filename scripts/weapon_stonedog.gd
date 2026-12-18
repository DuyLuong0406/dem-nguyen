extends "res://scripts/summon_base.gd"

# Chó đá giữ cổng: chó đá xám lao vào cắn, mỗi cú cắn làm quái choáng.

var stun := 0.6
var bite_area := 0.0   # tiến hóa: cắn lan ra xung quanh

func _init() -> void:
	weapon_name = "Chó đá giữ cổng"
	damage = 24.0
	count = 1
	interval = 8.0
	life = 14.0
	speed_move = 7.5
	reach = 1.3
	hit_cd = 1.1
	color = Color(0.7, 0.7, 0.72)

func _make_body(h: Node3D) -> void:
	h.set_meta("base_scale", 1.3 if evolved else 1.0)
	h.scale = Vector3.ONE * h.get_meta("base_scale")
	if _model(h, "stone_dog", 1.0, Color(1.0, 0.85, 0.55) if evolved else Color.WHITE, 0.3 if evolved else 0.0):
		return
	var stone := Color(0.9, 0.75, 0.45) if evolved else Color(0.62, 0.62, 0.65)
	_box(h, Vector3(0.5, 0.45, 0.9), Vector3(0, 0.4, 0), stone, 0.15)          # thân
	_box(h, Vector3(0.45, 0.45, 0.4), Vector3(0, 0.75, 0.45), stone, 0.15)     # đầu
	_box(h, Vector3(0.3, 0.12, 0.2), Vector3(0, 0.62, 0.7), stone.darkened(0.3), 0.1)   # mõm
	for x in [-0.12, 0.12]:
		_box(h, Vector3(0.08, 0.08, 0.05), Vector3(x, 0.85, 0.66), Color(1.0, 0.3, 0.2), 1.5)   # mắt đỏ
	_box(h, Vector3(0.12, 0.12, 0.35), Vector3(0, 0.6, -0.55), stone, 0.15)    # đuôi
	h.set_meta("base_scale", 1.3 if evolved else 1.0)
	h.scale = Vector3.ONE * h.get_meta("base_scale")

func _strike(m: Dictionary, tg: Node3D) -> void:
	var targets: Array = [tg]
	if bite_area > 0.0:
		for e: Node3D in get_tree().get_nodes_in_group("enemy"):
			if e != tg and "is_elite" in e and e.global_position.distance_to(tg.global_position) < bite_area:
				targets.append(e)
		Fx.ring(get_tree().current_scene, tg.global_position + Vector3(0, 0.05, 0), bite_area, Color(1.0, 0.8, 0.4), 0.3)
	for e: Node3D in targets:
		if is_instance_valid(e) and e.has_method("apply_slow"):
			e.apply_slow(0.0, player.dur(stun))
	for e: Node3D in targets:
		if is_instance_valid(e):
			player.deal_damage(e, summon_damage(), self)
	Sound.play(get_tree(), "hit", 0.1)
	var node: Node3D = m["node"]   # nhảy chồm tới khi cắn
	node.position.y = 0.35

# Tiến hóa: Nghê Đá Thần (cặp Nhang triệu hồi)
func evolve() -> void:
	evolved = true
	weapon_name = "Nghê Đá Thần"
	damage *= 1.6
	stun += 0.6
	bite_area = 2.2
	count += 1

func upgrade() -> void:
	level += 1
	if level == max_level:
		count += 1
		damage *= 1.6
		return
	match level:
		2: damage *= 1.3
		3: stun += 0.3
		4: count += 1
		5: hit_cd *= 0.75

func next_upgrade_desc() -> String:
	match level + 1:
		2: return "Sát thương +30%"
		3: return "Choáng lâu thêm 0.3 giây"
		4: return "Thêm 1 chó đá"
		5: return "Cắn nhanh hơn 25%"
	return "TỐI ĐA: thêm 1 chó đá, sát thương +60%"

func get_stats() -> Array:
	return [
		["Sát thương mỗi cú cắn", "%.1f" % summon_damage()],
		["Số chó đá", str(want_count())],
		["Choáng", "%.1f giây" % player.dur(stun)],
	]
