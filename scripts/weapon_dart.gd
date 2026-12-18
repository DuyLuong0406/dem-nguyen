extends Node3D

# Phi tiêu tre: ném phi tiêu theo hướng đang chạy, xuyên qua nhiều quái.

var player: Node3D
var weapon_name := "Phi tiêu tre"
var level := 1
var max_level := 7

var damage := 9.0
var count := 2
var pierce := 2          # số quái mỗi phi tiêu xuyên qua được
var interval := 1.1
var speed := 18.0
var life := 0.75

var timer := 0.0
var darts: Array = []    # mỗi phần tử: {node, dir, life, hits, left}

func _physics_process(delta: float) -> void:
	timer += delta
	if timer >= player.cd(interval):
		timer = 0.0
		_throw()
	_move_darts(delta)

func _throw() -> void:
	var base_dir: Vector3 = player.last_move_dir
	var n := count + int(player.amount_bonus)
	for i in n:
		# xòe nhẹ khi có nhiều phi tiêu
		var spread := (i - (n - 1) * 0.5) * 0.18
		var dir := base_dir.rotated(Vector3.UP, spread).normalized()
		var mesh := CylinderMesh.new()
		mesh.top_radius = 0.045
		mesh.bottom_radius = 0.045
		mesh.height = 0.75
		var mi := MeshInstance3D.new()
		mi.mesh = mesh
		mi.material_override = Fx.glow_mat(Color(1.0, 0.85, 0.3) if evolved else Color(0.5, 0.85, 0.3), 0.5)
		var tip_mesh := CylinderMesh.new()
		tip_mesh.top_radius = 0.0
		tip_mesh.bottom_radius = 0.06
		tip_mesh.height = 0.18
		var tip := MeshInstance3D.new()
		tip.mesh = tip_mesh
		tip.material_override = Fx.glow_mat(Color(0.25, 0.2, 0.1), 0.0)
		tip.position.y = 0.45
		mi.add_child(tip)
		var joint_mesh := CylinderMesh.new()
		joint_mesh.top_radius = 0.06
		joint_mesh.bottom_radius = 0.06
		joint_mesh.height = 0.04
		var joint := MeshInstance3D.new()
		joint.mesh = joint_mesh
		joint.material_override = Fx.glow_mat(Color(0.3, 0.55, 0.15), 0.0)
		mi.add_child(joint)
		# Hình trụ đứng dọc trục Y: xoay nằm ngang để mũi nhọn chỉ về phía trước
		mi.top_level = true
		add_child(mi)
		Fx.trail(mi, Color(1.0, 0.85, 0.3) if evolved else Color(0.55, 0.95, 0.35), 0.25, 12)
		mi.global_position = player.global_position + dir * 0.6
		mi.look_at(mi.global_position + dir, Vector3.UP)
		mi.rotate_object_local(Vector3.RIGHT, -PI / 2.0)
		mi.scale = Vector3.ONE * player.area_mult
		darts.append({"node": mi, "dir": dir, "life": player.dur(life), "hits": [], "left": pierce})

func _move_darts(delta: float) -> void:
	var dmg: float = damage * player.damage_mult
	var spd: float = player.pspeed(speed)
	var hit_r: float = player.area(1.0)
	for i in range(darts.size() - 1, -1, -1):
		var d: Dictionary = darts[i]
		var node: MeshInstance3D = d["node"]
		node.global_position += d["dir"] * spd * delta
		d["life"] -= delta
		if player.is_blocked(node.global_position):   # đâm vào tường thì vỡ
			player.projectile_hit_wall(node.global_position)
			d["life"] = 0.0
		for e: Node3D in get_tree().get_nodes_in_group("enemy"):
			if d["hits"].has(e):
				continue
			var off := e.global_position - node.global_position
			off.y = 0.0
			if off.length_squared() < hit_r * hit_r:
				d["hits"].append(e)
				player.deal_damage(e, dmg, self)
				d["left"] -= 1
				if d["left"] <= 0:
					break
		if d["life"] <= 0.0 or d["left"] <= 0:
			node.queue_free()
			darts.remove_at(i)

var evolved := false

# Tiến hóa: Mưa Tên Tre
func evolve() -> void:
	evolved = true
	weapon_name = "Mưa Tên Tre"
	count += 3
	pierce += 5
	damage *= 2.5

func upgrade() -> void:
	level += 1
	if level == max_level:   # cấp tối đa: mạnh vọt lên
		count += 2
		pierce += 3
		damage *= 1.3
		return
	if level % 2 == 0:
		count += 1
	else:
		damage *= 1.25
		pierce += 1

func next_upgrade_desc() -> String:
	if level + 1 == max_level:
		return "TỐI ĐA: thêm 2 phi tiêu, xuyên thêm 3 quái, sát thương +30%"
	if (level + 1) % 2 == 0:
		return "Ném thêm 1 phi tiêu"
	return "Sát thương +25%, xuyên thêm 1 quái"

func get_stats() -> Array:
	return [
		["Sát thương mỗi phi tiêu", "%.1f" % (damage * player.damage_mult)],
		["Số phi tiêu", str(count + int(player.amount_bonus))],
		["Xuyên qua", "%d quái" % pierce],
	]
