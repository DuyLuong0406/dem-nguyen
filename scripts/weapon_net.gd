extends Node3D

# Lưới cá: quăng lưới chụp lên chỗ quái đông, quái trong lưới bị giữ chân và kéo dồn vào giữa,
# rồi lưới siết lại gây sát thương cho cả mẻ. Hợp để gom quái cho vũ khí diện rộng.

var player: Node3D
var weapon_name := "Lưới cá"
var level := 1
var max_level := 6

var damage := 30.0
var count := 1
var radius := 2.4
var hold := 1.4
var interval := 3.4
var evolved := false

var timer := 0.0
var nets: Array = []   # {node, pos, t, caught}

func _physics_process(delta: float) -> void:
	timer += delta
	if timer >= player.cd(interval):
		timer = 0.0
		for i in count + int(player.amount_bonus):
			_throw(i)
	var r: float = player.area(radius)
	for i in range(nets.size() - 1, -1, -1):
		var n: Dictionary = nets[i]
		n["t"] -= delta
		var node: Node3D = n["node"]
		if n["t"] > 0.0:
			if n["landed"]:
				node.scale = node.scale.lerp(Vector3(0.35, 1, 0.35) * r, delta * 1.2)   # lưới siết dần
				for e: Node3D in get_tree().get_nodes_in_group("enemy"):
					var off: Vector3 = n["pos"] - e.global_position
					off.y = 0.0
					if off.length() < r + 0.3:
						if not n["caught"].has(e):
							n["caught"][e] = true
							if e.has_method("apply_slow"):
								e.apply_slow(0.0, n["t"])
						e.global_position += off * minf(delta * 2.5, 1.0)   # kéo vào giữa
			continue
		var dmg: float = damage * player.damage_mult
		var scene := get_tree().current_scene
		Fx.burst(scene, n["pos"] + Vector3(0, 0.4, 0), Color(0.85, 0.75, 0.5), 14, 0.15, 5.0, 0.4)
		Sound.play(get_tree(), "net_tight", 0.1)
		for e in n["caught"]:   # không gán kiểu: quái trong lưới có thể đã chết
			if is_instance_valid(e):
				player.deal_damage(e, dmg, self)
				if evolved and is_instance_valid(e) and e.has_method("apply_slow"):
					e.apply_slow(0.0, 1.0)
		node.queue_free()
		nets.remove_at(i)

func _throw(i: int) -> void:
	var p: Vector3 = player.global_position
	var target: Vector3 = p + player.last_move_dir * 4.0
	var best_n := -1
	var cands: Array = []
	for e: Node3D in get_tree().get_nodes_in_group("enemy"):
		if e.global_position.distance_to(p) < 9.0:
			cands.append(e)
	cands.shuffle()
	for c: Node3D in cands.slice(0, 8):
		var cnt := 0
		for e: Node3D in cands:
			if e.global_position.distance_to(c.global_position) < player.area(radius):
				cnt += 1
		if cnt > best_n:
			best_n = cnt
			target = c.global_position
	target += Vector3(randf_range(-1, 1), 0, randf_range(-1, 1)) * i * 2.0
	target.y = 0.0
	var node: Node3D = Models.make(Models.evo("net", evolved), 1.0, Color.WHITE, 0.1)
	if node == null:
		node = Fx.area(Color(0.85, 0.75, 0.5), 0.8, 0.0)
	get_tree().current_scene.add_child(node)
	node.global_position = p + Vector3(0, 1.0, 0)
	node.scale = Vector3.ONE * 0.3
	var r: float = player.area(radius)
	var n := {"node": node, "pos": target, "t": 0.35 + player.dur(hold), "caught": {}, "landed": false}
	nets.append(n)
	var tw := node.create_tween().set_parallel(true)
	tw.tween_property(node, "global_position", target + Vector3(0, 0.12, 0), 0.35).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.tween_property(node, "scale", Vector3(r, 1, r), 0.35)
	tw.tween_property(node, "rotation:y", TAU, 0.35)
	tw.chain().tween_callback(func() -> void:
		n["landed"] = true
		Fx.ring(get_tree().current_scene, target + Vector3(0, 0.1, 0), r, Color(0.85, 0.75, 0.5), 0.3))
	Sound.play(get_tree(), "net", 0.1)

# Tiến hóa: Lưới Trời Lồng Lộng
func evolve() -> void:
	evolved = true
	weapon_name = "Lưới Trời Lồng Lộng"
	count += 1
	radius *= 1.35
	damage *= 1.8

func upgrade() -> void:
	level += 1
	if level == max_level:
		count += 1
		damage *= 1.5
		return
	match level:
		2: damage *= 1.35
		3: radius *= 1.2
		4: interval *= 0.85
		5: hold *= 1.3

func next_upgrade_desc() -> String:
	match level + 1:
		2: return "Sát thương +35%"
		3: return "Lưới rộng thêm 20%"
		4: return "Quăng nhanh hơn 15%"
		5: return "Giữ quái lâu thêm 30%"
	return "TỐI ĐA: thêm 1 lưới, sát thương +50%"

func get_stats() -> Array:
	return [
		["Sát thương khi siết", "%.1f" % (damage * player.damage_mult)],
		["Số lưới", str(count + int(player.amount_bonus))],
		["Bán kính", "%.1f m" % player.area(radius)],
		["Giữ chân", "%.1f giây" % player.dur(hold)],
	]
