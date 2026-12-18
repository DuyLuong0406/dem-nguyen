extends ActiveSkill

# Âm binh [Y]: gọi một hàng âm binh cầm giáo, càn quét thẳng theo hướng bạn đang chạy, đâm và hất văng quái trên đường.

var soldiers := 5
var damage := 30.0
var march := 16.0      # quãng đường càn quét (m)
var march_time := 2.0
var evolved := false
var lines: Array = []  # {nodes, dir, t, hit}

func _init() -> void:
	max_level = 4
	weapon_name = "Âm binh"
	action_name = "skill_ghostarmy"
	key_code = KEY_Y
	key_label = "Y"
	base_cooldown = 18.0

func _activate() -> void:
	var dir: Vector3 = player.last_move_dir
	if dir.length() < 0.1:
		dir = Vector3.FORWARD
	dir.y = 0.0
	dir = dir.normalized()
	var side := Vector3(-dir.z, 0, dir.x)
	var n := soldiers + int(player.summon_bonus)
	var nodes: Array = []
	var col := Color(1.0, 0.75, 0.35) if evolved else Color(0.55, 0.75, 1.0)
	for i in n:
		var s := Node3D.new()
		s.top_level = true
		add_child(s)
		var model := Models.make("ghost_soldier", 1.1, col, 0.9)
		if model != null:
			model.transparency = 0.25
			s.add_child(model)
			s.global_position = player.global_position - dir * 1.5 + side * (i - (n - 1) * 0.5) * 1.1
			s.global_position.y = 0.0
			s.look_at(s.global_position + dir, Vector3.UP)
			nodes.append(s)
			continue
		var body := MeshInstance3D.new()
		var cap := CapsuleMesh.new()
		cap.radius = 0.28
		cap.height = 1.3
		body.mesh = cap
		body.material_override = Fx.glow_mat(col, 1.0, 0.75, true)
		body.position.y = 0.7
		s.add_child(body)
		var spear := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = Vector3(0.05, 0.05, 1.6)
		spear.mesh = bm
		spear.material_override = Fx.glow_mat(Color(0.9, 0.9, 1.0), 1.2, 0.9, true)
		spear.position = Vector3(0.3, 0.9, 0.5)
		s.add_child(spear)
		s.global_position = player.global_position - dir * 1.5 + side * (i - (n - 1) * 0.5) * 1.1
		s.global_position.y = 0.0
		s.look_at(s.global_position + dir, Vector3.UP)
		nodes.append(s)
	lines.append({"nodes": nodes, "dir": dir, "t": 0.0, "hit": {}})
	Sound.play(get_tree(), "drum", 0.0)

func _tick(delta: float) -> void:
	for li in range(lines.size() - 1, -1, -1):
		var l: Dictionary = lines[li]
		l["t"] += delta
		var spd: float = march / march_time
		var hit: Dictionary = l["hit"]
		for s: Node3D in l["nodes"]:
			s.global_position += (l["dir"] as Vector3) * spd * delta
			for e: Node3D in get_tree().get_nodes_in_group("enemy"):
				if hit.has(e):
					continue
				var off := e.global_position - s.global_position
				off.y = 0.0
				if off.length() < player.area(1.1):
					hit[e] = true
					player.deal_damage(e, damage * player.damage_mult * player.summon_mult, self)
					if is_instance_valid(e) and e.has_method("knockback"):
						e.knockback((l["dir"] as Vector3) * (12.0 if evolved else 7.0))
		if l["t"] >= march_time:
			for s: Node3D in l["nodes"]:
				Fx.burst(get_tree().current_scene, s.global_position + Vector3(0, 0.7, 0), Color(0.55, 0.75, 1.0), 4, 0.15, 2.5, 0.35)
				s.queue_free()
			lines.remove_at(li)

# Tiến hóa: Thiên Lôi Âm Binh (cặp Hiệu lực)
func evolve() -> void:
	evolved = true
	weapon_name = "Âm Binh Thiên Lôi"
	damage *= 2.0
	soldiers += 3
	march += 6.0

func upgrade() -> void:
	level += 1
	if level == max_level:
		damage *= 2.0
		soldiers += 2
		return
	if level % 2 == 0:
		soldiers += 2
	else:
		damage *= 1.5

func next_upgrade_desc() -> String:
	if level + 1 == max_level:
		return "TỐI ĐA: sát thương x2, thêm 2 âm binh"
	if (level + 1) % 2 == 0:
		return "Thêm 2 âm binh"
	return "Sát thương +50%"

func get_stats() -> Array:
	return get_base_stats() + [
		["Số âm binh", str(soldiers + int(player.summon_bonus))],
		["Sát thương", "%.1f" % (damage * player.damage_mult * player.summon_mult)],
		["Quãng càn quét", "%.0f m" % march],
	]
