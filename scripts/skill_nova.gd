extends ActiveSkill

var damage := 40.0
var radius := 7.0
var knock := 16.0

func _init() -> void:
	max_level = 5
	weapon_name = "Chuông thiêng"
	action_name = "skill_nova"
	key_code = KEY_Q
	key_label = "Q"
	base_cooldown = 12.0

func _activate() -> void:
	var dmg: float = damage * player.damage_mult
	var center: Vector3 = player.global_position
	var r: float = player.area(radius)
	var r2 := r * r
	for e: Node3D in get_tree().get_nodes_in_group("enemy"):
		var away := e.global_position - center
		away.y = 0.0
		if away.length_squared() <= r2:
			e.knockback(away.normalized() * knock)
			player.deal_damage(e, dmg, self)
	var scene := get_tree().current_scene
	Fx.ring(scene, Vector3(center.x, 0.05, center.z), r, Color(1.0, 0.85, 0.4), 0.5)
	Fx.ring(scene, Vector3(center.x, 0.08, center.z), r * 0.66, Color(1.0, 0.95, 0.7), 0.4)
	Fx.ring(scene, Vector3(center.x, 0.11, center.z), r * 0.33, Color(1.0, 1.0, 0.9), 0.3)
	var bell := CylinderMesh.new()
	bell.top_radius = 0.35
	bell.bottom_radius = 0.75
	bell.height = 1.0
	Fx.pop_mesh(scene, bell, center + Vector3(0, 2.2, 0), Color(1.0, 0.8, 0.3), 0.6, Vector3.ONE * 0.5, Vector3.ONE * 1.4)
	Fx.shake(get_tree(), 0.3)

func upgrade() -> void:
	level += 1
	if level == max_level:   # cấp tối đa: mạnh vọt lên
		radius *= 1.25
		damage *= 1.6
		base_cooldown *= 0.85
		return
	match level:
		2: radius *= 1.2
		3: damage *= 1.35
		4: base_cooldown *= 0.85
		_:
			radius *= 1.2
			damage *= 1.2

func next_upgrade_desc() -> String:
	if level + 1 == max_level:
		return "TỐI ĐA: bán kính +25%, sát thương +60%, hồi chiêu -15%"
	match level + 1:
		2: return "Bán kính +20%"
		3: return "Sát thương +35%"
		4: return "Hồi chiêu -15%"
		_: return "Bán kính +20%, sát thương +20%"

func get_stats() -> Array:
	return get_base_stats() + [
		["Sát thương", "%.1f" % (damage * player.damage_mult)],
		["Bán kính", "%.1f" % player.area(radius)],
	]
