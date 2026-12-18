extends "res://scripts/summon_base.gd"

# Bầy quạ đen: quạ bay vòng quanh người chơi, lần lượt bổ nhào mổ quái gần nhất rồi bay về.
# Quạ không tan theo thời gian (life rất dài), mất con nào thì gọi lại sau interval.

var orbit_r := 3.0
var burn := false   # tiến hóa: mổ làm cháy

func _init() -> void:
	weapon_name = "Bầy quạ đen"
	damage = 7.0
	count = 3
	interval = 3.0
	life = 99999.0
	speed_move = 12.0
	reach = 0.9
	hit_cd = 1.4
	color = Color(0.35, 0.3, 0.45)

func _make_body(h: Node3D) -> void:
	if _model(h, "crow", 1.2, Color(1.0, 0.5, 0.2) if evolved else Color.WHITE, 0.8 if evolved else 0.0):
		if evolved:
			Fx.trail(h, Color(1.0, 0.5, 0.2), 0.18, 10)
		return
	var c := Color(1.0, 0.45, 0.15) if evolved else Color(0.12, 0.1, 0.16)
	_box(h, Vector3(0.22, 0.2, 0.45), Vector3.ZERO, c, 0.8 if evolved else 0.1)            # thân
	_box(h, Vector3(0.12, 0.06, 0.14), Vector3(0, 0, 0.28), Color(0.9, 0.7, 0.2), 0.4)    # mỏ
	var wings := Node3D.new()
	wings.name = "Wings"
	h.add_child(wings)
	_box(wings, Vector3(0.9, 0.03, 0.25), Vector3(0, 0.05, 0), c, 0.8 if evolved else 0.1)
	if evolved:
		Fx.trail(h, Color(1.0, 0.5, 0.2), 0.18, 10)

func _tick_minion(m: Dictionary, delta: float) -> void:
	var node: Node3D = m["node"]
	var idx := minions.find(m)
	var t := Time.get_ticks_msec() / 1000.0
	var wings := node.get_node_or_null("Wings") as Node3D
	if wings:
		wings.rotation.z = sin(t * 18.0 + idx) * 0.6
	elif node.get_child_count() > 0:
		(node.get_child(0) as Node3D).scale.x = 1.2 * (1.0 + sin(t * 18.0 + idx) * 0.25)   # vỗ cánh
	var tg = m["target"]
	var goal: Vector3
	if m["cd"] <= 0.0 and (tg == null or not is_instance_valid(tg) or tg.health <= 0.0):
		tg = _nearest(player.global_position, player.area(8.0))
		m["target"] = tg
	if tg != null and is_instance_valid(tg) and m["cd"] <= 0.0:
		goal = tg.global_position + Vector3(0, 0.6, 0)   # bổ nhào
	else:
		var a := t * 1.6 + TAU * idx / maxf(minions.size(), 1)
		goal = player.global_position + Vector3(cos(a) * orbit_r, 2.2, sin(a) * orbit_r)
	var to := goal - node.global_position
	var dist := to.length()
	node.global_position += to / maxf(dist, 0.001) * minf(speed_move * delta, dist)
	if dist > 0.05:
		node.look_at(node.global_position + to, Vector3.UP)
	if tg != null and is_instance_valid(tg) and m["cd"] <= 0.0 and dist <= reach:
		m["cd"] = player.cd(hit_cd)
		m["target"] = null
		player.deal_damage(tg, summon_damage(), self)
		if burn and is_instance_valid(tg):
			var old: Array = player.synergy.burning.get(tg, [0.0, 0.0])
			player.synergy.burning[tg] = [2.5, maxf(summon_damage() * 0.4, old[1])]
		Fx.burst(get_tree().current_scene, node.global_position, Color(1.0, 0.5, 0.2) if evolved else Color(0.6, 0.55, 0.7), 5, 0.1, 4.0, 0.25)

func _spawn(i: int) -> void:
	super._spawn(i)
	(minions[-1]["node"] as Node3D).global_position.y = 2.2

# Tiến hóa: Quạ Lửa (cặp Chí mạng)
func evolve() -> void:
	evolved = true
	weapon_name = "Quạ Lửa"
	damage *= 2.0
	count += 2
	burn = true
	for m: Dictionary in minions:
		(m["node"] as Node3D).queue_free()
	minions.clear()
	timer = 999.0

func upgrade() -> void:
	level += 1
	if level == max_level:
		count += 2
		damage *= 1.5
		return
	match level:
		2: count += 1
		3: damage *= 1.35
		4: hit_cd *= 0.75
		5: count += 1

func next_upgrade_desc() -> String:
	match level + 1:
		2: return "Thêm 1 con quạ"
		3: return "Sát thương +35%"
		4: return "Bổ nhào nhanh hơn 25%"
		5: return "Thêm 1 con quạ"
	return "TỐI ĐA: thêm 2 con quạ, sát thương +50%"

func get_stats() -> Array:
	return [
		["Sát thương mỗi cú mổ", "%.1f" % summon_damage()],
		["Số quạ", str(want_count())],
		["Nghỉ giữa hai lần bổ nhào", "%.2f giây" % player.cd(hit_cd)],
	]
