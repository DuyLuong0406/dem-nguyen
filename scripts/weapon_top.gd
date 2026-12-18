extends Node3D

# Con quay: thả những con quay gỗ xoáy trên mặt đất, tự lao từ quái này sang quái khác, chạm là đánh.

var player: Node3D
var weapon_name := "Con quay"
var level := 1
var max_level := 6

var damage := 9.0
var count := 2
var interval := 4.5
var life := 4.0
var speed_move := 7.0
var size := 0.45
var evolved := false

var timer := 0.0
var tops: Array = []   # {node, target, left, tick}
static var _mesh: Mesh

func _physics_process(delta: float) -> void:
	timer += delta
	if timer >= player.cd(interval):
		timer = 0.0
		_launch()
	for i in range(tops.size() - 1, -1, -1):
		var t: Dictionary = tops[i]
		var node: Node3D = t["node"]
		t["left"] -= delta
		t["tick"] -= delta
		node.rotate_y(delta * 25.0)
		var tg = t["target"]
		if not is_instance_valid(tg) or tg.health <= 0.0 or t["tick"] <= -0.6:
			tg = _pick(node.global_position)
			t["target"] = tg
			t["tick"] = 0.0
		if tg != null:
			var to: Vector3 = tg.global_position - node.global_position
			to.y = 0.0
			node.global_position += to.normalized() * minf(player.pspeed(speed_move) * delta, to.length())
		if t["tick"] <= 0.0:   # mỗi 0.25 giây đánh quái quanh con quay
			var r: float = player.area(size) + 0.6
			var hit := false
			for e: Node3D in get_tree().get_nodes_in_group("enemy"):
				var off := e.global_position - node.global_position
				off.y = 0.0
				if off.length() < r:
					player.deal_damage(e, damage * player.damage_mult, self)
					hit = true
			if hit:
				t["tick"] = 0.25
				Fx.burst(get_tree().current_scene, node.global_position + Vector3(0, 0.3, 0), Color(1.0, 0.75, 0.4), 3, 0.08, 4.0, 0.2)
				if tg != null and randf() < 0.35:
					t["target"] = null   # đổi mục tiêu cho con quay chạy khắp nơi
		if t["left"] <= 0.0:
			node.queue_free()
			tops.remove_at(i)

func _pick(from: Vector3) -> Node3D:
	var best: Node3D = null
	var bd := 9.0
	for e: Node3D in get_tree().get_nodes_in_group("enemy"):
		if not "is_elite" in e:
			continue
		var d := e.global_position.distance_to(from) + randf() * 2.0
		if d < bd:
			bd = d
			best = e
	return best

func _top_mesh() -> Mesh:
	if _mesh == null:
		var c := CylinderMesh.new()
		c.top_radius = 0.5
		c.bottom_radius = 0.02
		c.height = 0.6
		c.radial_segments = 8
		_mesh = c
	return _mesh

func _launch() -> void:
	var n: int = count + int(player.amount_bonus)
	for i in n:
		var holder := Node3D.new()
		holder.top_level = true
		add_child(holder)
		var mi := MeshInstance3D.new()
		mi.mesh = _top_mesh()
		mi.material_override = Fx.glow_mat(Color(0.85, 0.25, 0.15) if not evolved else Color(0.3, 0.8, 1.0), 0.4)
		mi.position.y = 0.35
		holder.add_child(mi)
		var stripe := MeshInstance3D.new()   # sọc vàng quanh thân
		var tor := TorusMesh.new()
		tor.inner_radius = 0.32
		tor.outer_radius = 0.42
		stripe.mesh = tor
		stripe.material_override = Fx.glow_mat(Color(1.0, 0.8, 0.3), 0.6)
		stripe.position.y = 0.5
		holder.add_child(stripe)
		holder.scale = Vector3.ONE * player.area(size) / 0.45
		var a := TAU * i / n
		holder.global_position = player.global_position + Vector3(cos(a), 0, sin(a)) * 0.8
		holder.global_position.y = 0.0
		Fx.trail(holder, Color(1.0, 0.6, 0.3), 0.25, 10)
		tops.append({"node": holder, "target": null, "left": player.dur(life), "tick": 0.0})
	Sound.play(get_tree(), "hat", 0.1)

# Tiến hóa: Con Quay Gió Lốc (cặp Khăn rằn)
func evolve() -> void:
	evolved = true
	weapon_name = "Con Quay Gió Lốc"
	count += 2
	damage *= 1.7
	size *= 1.4

func upgrade() -> void:
	level += 1
	if level == max_level:
		count += 1
		damage *= 1.6
		return
	match level:
		2: count += 1
		3: damage *= 1.3
		4: life += 1.5
		5: size *= 1.25

func next_upgrade_desc() -> String:
	match level + 1:
		2: return "Thêm 1 con quay"
		3: return "Sát thương +30%"
		4: return "Xoay lâu thêm 1.5 giây"
		5: return "Con quay to hơn 25%"
	return "TỐI ĐA: thêm 1 con quay, sát thương +60%"

func get_stats() -> Array:
	return [
		["Sát thương mỗi chạm", "%.1f" % (damage * player.damage_mult)],
		["Số con quay", str(count + int(player.amount_bonus))],
		["Thời gian xoay", "%.1f giây" % player.dur(life)],
		["Hồi chiêu", "%.2f giây" % player.cd(interval)],
	]
