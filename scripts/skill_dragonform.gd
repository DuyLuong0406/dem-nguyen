extends ActiveSkill

# Hóa rồng [Z]: vài giây chạy nhanh hơn, đánh mạnh hơn, quái chạm vào bị đốt.

var duration := 5.0
var speed_bonus := 0.4
var damage_bonus := 0.3
var touch_damage := 15.0
var active_left := 0.0
var _applied_speed := 0.0
var _applied_dmg := 0.0
var _burn_t := 0.0

func _init() -> void:
	max_level = 4
	weapon_name = "Hóa rồng"
	action_name = "skill_dragonform"
	key_code = KEY_Z
	key_label = "Z"
	base_cooldown = 30.0

func _activate() -> void:
	active_left = player.dur(duration)
	_applied_speed = player.speed * speed_bonus
	_applied_dmg = damage_bonus
	player.speed += _applied_speed
	player.damage_mult += _applied_dmg
	var p: Vector3 = player.global_position
	Fx.ring(get_tree().current_scene, Vector3(p.x, 0.08, p.z), 4.0, Color(1.0, 0.45, 0.15), 0.5)
	Fx.burst(get_tree().current_scene, p + Vector3(0, 1, 0), Color(1.0, 0.6, 0.2), 20, 0.25, 7.0, 0.6, true)
	get_tree().call_group("hud", "announce", "HÓA RỒNG!", Color(1.0, 0.55, 0.2))

func _tick(delta: float) -> void:
	if active_left <= 0.0:
		return
	active_left -= delta
	_burn_t += delta
	if _burn_t >= 0.25:
		_burn_t = 0.0
		var p: Vector3 = player.global_position
		Fx.burst(get_tree().current_scene, p + Vector3(0, 0.8, 0), Color(1.0, 0.5, 0.15), 4, 0.18, 3.0, 0.35)
		for e: Node3D in get_tree().get_nodes_in_group("enemy"):
			if e.global_position.distance_to(p) < player.area(2.2):
				player.deal_damage(e, touch_damage * player.damage_mult, self)
	if active_left <= 0.0:
		player.speed -= _applied_speed
		player.damage_mult -= _applied_dmg
		_applied_speed = 0.0
		_applied_dmg = 0.0

func _exit_tree() -> void:
	if _applied_speed != 0.0:
		player.speed -= _applied_speed
		player.damage_mult -= _applied_dmg

func upgrade() -> void:
	level += 1
	if level == max_level:
		duration += 2.0
		damage_bonus += 0.3
		touch_damage *= 2.0
		return
	match level:
		2: duration += 1.0
		3: touch_damage *= 1.6

func next_upgrade_desc() -> String:
	match level + 1:
		2: return "Hóa rồng lâu thêm 1 giây"
		3: return "Lửa rồng đốt mạnh hơn 60%"
	return "TỐI ĐA: lâu thêm 2 giây, sát thương +30% nữa, lửa x2"

func get_stats() -> Array:
	return get_base_stats() + [
		["Thời gian", "%.1f giây" % player.dur(duration)],
		["Tăng sát thương", "+%d%%" % roundi(damage_bonus * 100.0)],
	]
