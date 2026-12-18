extends ActiveSkill

# Chiêng đồng [X]: đánh một tiếng chiêng vang dội, mọi quái quanh mình đứng sững (choáng) và mất máu.

var radius := 10.0
var stun := 1.5
var damage := 30.0
var evolved := false

func _init() -> void:
	max_level = 4
	weapon_name = "Chiêng đồng"
	action_name = "skill_gong"
	key_code = KEY_X
	key_label = "X"
	base_cooldown = 22.0

func _activate() -> void:
	var p: Vector3 = player.global_position
	var r: float = player.area(radius)
	var scene := get_tree().current_scene
	Sound.play(get_tree(), "boss", 0.0)
	Fx.shake(get_tree(), 0.45)
	for k in 3:
		Fx.ring(scene, Vector3(p.x, 0.06 + k * 0.02, p.z), r * (0.5 + 0.25 * k), Color(1.0, 0.75, 0.3), 0.4 + 0.15 * k)
	var disc := CylinderMesh.new()
	disc.top_radius = 0.8
	disc.bottom_radius = 0.8
	disc.height = 0.12
	Fx.pop_mesh(scene, disc, p + Vector3(0, 2.6, 0), Color(1.0, 0.7, 0.25), 0.7, Vector3.ONE, Vector3(1.8, 1, 1.8))
	for e: Node3D in get_tree().get_nodes_in_group("enemy"):
		var off := e.global_position - p
		off.y = 0.0
		if off.length() <= r:
			if e.has_method("apply_slow"):
				e.apply_slow(0.0, player.dur(stun))
			player.deal_damage(e, damage * player.damage_mult, self)
			if evolved and is_instance_valid(e) and e.has_method("knockback"):
				e.knockback(off.normalized() * 10.0)

# Tiến hóa: Chiêng Thần Đông Sơn (cặp Hạt sen)
func evolve() -> void:
	evolved = true
	weapon_name = "Chiêng Thần Đông Sơn"
	damage *= 2.0
	radius += 3.0

func upgrade() -> void:
	level += 1
	if level == max_level:
		stun += 1.0
		damage *= 2.0
		return
	if level % 2 == 0:
		radius += 2.0
	else:
		damage *= 1.5
		stun += 0.5

func next_upgrade_desc() -> String:
	if level + 1 == max_level:
		return "TỐI ĐA: choáng lâu thêm 1 giây, sát thương x2"
	if (level + 1) % 2 == 0:
		return "Phạm vi +2m"
	return "Sát thương +50%, choáng lâu thêm 0.5 giây"

func get_stats() -> Array:
	return get_base_stats() + [
		["Phạm vi", "%.1f m" % player.area(radius)],
		["Choáng", "%.1f giây" % player.dur(stun)],
		["Sát thương", "%.1f" % (damage * player.damage_mult)],
	]
