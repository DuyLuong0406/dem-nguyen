extends ActiveSkill

var heal_pct := 0.0

func _init() -> void:
	max_level = 3
	weapon_name = "Thu hồn"
	action_name = "skill_soul"
	key_code = KEY_R
	key_label = "R"
	base_cooldown = 25.0

func _activate() -> void:
	for g: Node in get_tree().get_nodes_in_group("gem"):
		g.pull = true
	if heal_pct > 0.0:
		player.heal(player.max_health * heal_pct)
	var p: Vector3 = player.global_position
	Fx.ring(get_tree().current_scene, Vector3(p.x, 0.05, p.z), 10.0, Color(0.4, 1.0, 0.6), 0.6)

func upgrade() -> void:
	level += 1
	if level == max_level:   # cấp tối đa: mạnh vọt lên
		base_cooldown *= 0.7
		heal_pct += 0.15
		return
	if level % 2 == 0:
		base_cooldown *= 0.8
	else:
		heal_pct += 0.08

func next_upgrade_desc() -> String:
	if level + 1 == max_level:
		return "TỐI ĐA: hồi chiêu -30%, hồi thêm 15% máu"
	if (level + 1) % 2 == 0:
		return "Hồi chiêu -20%"
	return "Hồi thêm 8% máu tối đa khi dùng"

func get_stats() -> Array:
	return get_base_stats() + [["Hồi máu khi dùng", "%d%% máu tối đa" % roundi(heal_pct * 100.0)]]
