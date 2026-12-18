extends ActiveSkill

# Bùa phong ấn [F]: làm chậm mạnh mọi quái quanh mình trong vài giây và gây chút sát thương.

var radius := 7.0
var slow := 0.6          # giảm 60% tốc chạy
var duration := 3.0
var damage := 10.0

func _init() -> void:
	max_level = 4
	weapon_name = "Bùa phong ấn"
	action_name = "skill_seal"
	key_code = KEY_F
	key_label = "F"
	base_cooldown = 16.0

func _activate() -> void:
	var p: Vector3 = player.global_position
	var r: float = player.area(radius)
	var scene := get_tree().current_scene
	Fx.ring(scene, Vector3(p.x, 0.05, p.z), r, Color(0.45, 0.9, 1.0), 0.5)
	var seal_area := Fx.area(Color(0.3, 0.7, 0.9), 0.55, 0.6)
	seal_area.scale = Vector3(r, 1, r)
	Fx.pop_node(scene, seal_area, Vector3(p.x, 0.06, p.z), 0.8)
	# Lá bùa vàng xoay trên đầu
	var quad := BoxMesh.new()
	quad.size = Vector3(0.6, 0.9, 0.04)
	Fx.pop_mesh(scene, quad, p + Vector3(0, 2.4, 0), Color(1.0, 0.85, 0.3), 0.6, Vector3.ONE, Vector3.ONE * 1.6)
	for e: Node3D in get_tree().get_nodes_in_group("enemy"):
		var off := e.global_position - p
		off.y = 0.0
		if off.length() <= r:
			e.apply_slow(1.0 - slow, player.dur(duration))
			player.deal_damage(e, damage * player.damage_mult, self)

func upgrade() -> void:
	level += 1
	if level == max_level:   # cấp tối đa: mạnh vọt lên
		radius += 2.0
		duration += 1.5
		damage *= 2.0
		return
	if level % 2 == 0:
		duration += 1.0
	else:
		radius += 1.5
		damage *= 1.5

func next_upgrade_desc() -> String:
	if level + 1 == max_level:
		return "TỐI ĐA: phạm vi +2m, lâu thêm 1.5 giây, sát thương x2"
	if (level + 1) % 2 == 0:
		return "Phong ấn lâu thêm 1 giây"
	return "Phạm vi +1.5m, sát thương +50%"

func get_stats() -> Array:
	return get_base_stats() + [
		["Phạm vi", "%.1f m" % player.area(radius)],
		["Làm chậm", "%d%% trong %.1f giây" % [roundi(slow * 100.0), player.dur(duration)]],
	]
