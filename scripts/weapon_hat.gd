extends Node3D

# Nón lá: ném nón xoay bay ra phía quái gần nhất rồi quay về tay, trúng quái cả lượt đi lẫn lượt về.

var player: Node3D
var weapon_name := "Nón lá"
var level := 1
var max_level := 6

var damage := 20.0
var count := 1
var interval := 1.8
var speed := 13.0
var reach := 7.0         # bay xa bao nhiêu mét rồi quay lại
var evolved := false

var timer := 0.0
var hats: Array = []     # {node, dir, out (đang bay ra), dist, hits}

func _physics_process(delta: float) -> void:
	timer += delta
	if timer >= player.cd(interval):
		timer = 0.0
		_throw()
	_move(delta)

func _throw() -> void:
	var target: Node3D = player._find_nearest_enemy()
	var base_dir: Vector3 = player.last_move_dir
	if target != null:
		base_dir = target.global_position - player.global_position
		base_dir.y = 0.0
		base_dir = base_dir.normalized()
	var n := count + int(player.amount_bonus)
	for i in n:
		var dir := base_dir.rotated(Vector3.UP, TAU * i / n)
		var cone := CylinderMesh.new()
		cone.top_radius = 0.02
		cone.bottom_radius = 0.55
		cone.height = 0.28
		var mi := MeshInstance3D.new()
		mi.mesh = cone
		mi.material_override = Fx.glow_mat(Color(1.0, 0.75, 0.3) if evolved else Color(0.9, 0.82, 0.5), 0.4)
		var rim := MeshInstance3D.new()
		var torus := TorusMesh.new()
		torus.inner_radius = 0.5
		torus.outer_radius = 0.58
		rim.mesh = torus
		rim.position.y = -0.12
		rim.material_override = Fx.glow_mat(Color(0.55, 0.4, 0.2), 0.0)
		mi.add_child(rim)
		mi.top_level = true
		add_child(mi)
		Fx.trail(mi, Color(1.0, 0.85, 0.45), 0.3, 12)
		mi.global_position = player.global_position + Vector3(0, 0.6, 0)
		mi.scale = Vector3.ONE * player.area_mult
		hats.append({"node": mi, "dir": dir, "out": true, "dist": 0.0, "hits": []})

func _move(delta: float) -> void:
	var dmg: float = damage * player.damage_mult
	var spd: float = player.pspeed(speed)
	var hit_r: float = player.area(1.0)
	for i in range(hats.size() - 1, -1, -1):
		var h: Dictionary = hats[i]
		var node: MeshInstance3D = h["node"]
		node.rotation.y += delta * 14.0
		if h["out"]:
			node.global_position += h["dir"] * spd * delta
			h["dist"] += spd * delta
			if player.is_blocked(node.global_position):   # chạm tường thì bay về sớm
				player.projectile_hit_wall(node.global_position)
				h["dist"] = 99999.0
			if h["dist"] >= player.area(reach):
				h["out"] = false
				h["hits"] = []   # lượt về đánh lại được quái cũ
		else:
			var to_player: Vector3 = player.global_position + Vector3(0, 0.6, 0) - node.global_position
			if to_player.length() < 0.8:
				node.queue_free()
				hats.remove_at(i)
				continue
			node.global_position += to_player.normalized() * spd * 1.2 * delta
		for e: Node3D in get_tree().get_nodes_in_group("enemy"):
			if h["hits"].has(e):
				continue
			var off := e.global_position - node.global_position
			off.y = 0.0
			if off.length_squared() < hit_r * hit_r:
				h["hits"].append(e)
				player.deal_damage(e, dmg, self)

# Tiến hóa: Nón Thần Gió
func evolve() -> void:
	evolved = true
	weapon_name = "Nón Thần Gió"
	count += 2
	damage *= 1.8
	reach += 3.0

func upgrade() -> void:
	level += 1
	if level == max_level:   # cấp tối đa: mạnh vọt lên
		count += 1
		damage *= 1.5
		reach += 2.0
		return
	if level % 2 == 0:
		count += 1
	else:
		damage *= 1.3
		reach += 1.0

func next_upgrade_desc() -> String:
	if level + 1 == max_level:
		return "TỐI ĐA: thêm 1 nón, sát thương +50%, bay xa thêm 2m"
	if (level + 1) % 2 == 0:
		return "Ném thêm 1 nón"
	return "Sát thương +30%, bay xa thêm 1m"

func get_stats() -> Array:
	return [
		["Sát thương mỗi nón", "%.1f" % (damage * player.damage_mult)],
		["Số nón", str(count + int(player.amount_bonus))],
		["Tầm bay", "%.1f m" % player.area(reach)],
	]
