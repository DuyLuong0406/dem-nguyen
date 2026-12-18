extends ActiveSkill

# Bẫy tre [G]: đặt vài cái bẫy quanh chỗ đứng, quái giẫm vào bị trói và mất máu.

var traps_per_use := 3
var damage := 30.0
var root_time := 2.0
var life := 12.0
var traps: Array = []   # {node, pos, left}

func _init() -> void:
	max_level = 4
	weapon_name = "Bẫy tre"
	action_name = "skill_trap"
	key_code = KEY_G
	key_label = "G"
	base_cooldown = 12.0

func _activate() -> void:
	var p: Vector3 = player.global_position
	for i in traps_per_use:
		var a := TAU * i / traps_per_use + randf() * 0.5
		var pos := p + Vector3(cos(a), 0, sin(a)) * 2.2
		pos.y = 0.0
		var c := CylinderMesh.new()
		c.top_radius = 0.55
		c.bottom_radius = 0.6
		c.height = 0.12
		c.radial_segments = 6
		var mi := MeshInstance3D.new()
		mi.mesh = c
		mi.material_override = Fx.glow_mat(Color(0.5, 0.7, 0.25), 0.5)
		mi.top_level = true
		add_child(mi)
		mi.global_position = pos + Vector3(0, 0.06, 0)
		var glow := Fx.area(Color(0.55, 0.9, 0.3), 0.7, 0.3)
		glow.scale = Vector3(1.1, 1, 1.1)
		glow.position.y = 0.07
		mi.add_child(glow)
		traps.append({"node": mi, "pos": pos, "left": life})

func _tick(delta: float) -> void:
	for i in range(traps.size() - 1, -1, -1):
		var trap: Dictionary = traps[i]
		trap["left"] -= delta
		var sprung := false
		for e: Node3D in get_tree().get_nodes_in_group("enemy"):
			var off: Vector3 = e.global_position - trap["pos"]
			off.y = 0.0
			if off.length() < 0.9 * e.size_mult:
				sprung = true
				break
		if sprung:
			_spring(trap["pos"])
		if sprung or trap["left"] <= 0.0:
			trap["node"].queue_free()
			traps.remove_at(i)

func _spring(pos: Vector3) -> void:
	var r: float = player.area(1.8)
	Fx.ring(get_tree().current_scene, Vector3(pos.x, 0.08, pos.z), r, Color(0.6, 0.85, 0.3), 0.35)
	for e: Node3D in get_tree().get_nodes_in_group("enemy"):
		if e.global_position.distance_to(pos) < r:
			e.apply_slow(0.0, player.dur(root_time))
			player.deal_damage(e, damage * player.damage_mult, self)

func upgrade() -> void:
	level += 1
	if level == max_level:
		traps_per_use += 2
		damage *= 2.0
		return
	match level:
		2: traps_per_use += 1
		3: root_time += 1.0

func next_upgrade_desc() -> String:
	match level + 1:
		2: return "Đặt thêm 1 bẫy"
		3: return "Trói lâu thêm 1 giây"
	return "TỐI ĐA: thêm 2 bẫy, sát thương x2"

func get_stats() -> Array:
	return get_base_stats() + [
		["Số bẫy mỗi lần", str(traps_per_use)],
		["Sát thương", "%.1f" % (damage * player.damage_mult)],
	]
