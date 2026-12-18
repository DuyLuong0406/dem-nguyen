extends Node3D

# Gốc chung cho vũ khí Triệu hồi: gọi lính, lính tự tìm quái gần nhất, chạy tới đánh, hết giờ thì tan.
# Lính mạnh theo player.summon_mult, sống lâu theo player.summon_life, thêm con theo player.summon_bonus.

var player: Node3D
var weapon_name := "Triệu hồi"
var level := 1
var max_level := 6
var evolved := false

var damage := 8.0
var count := 2
var interval := 10.0    # giây chờ gọi lại lính khi thiếu
var life := 10.0
var speed_move := 5.5
var reach := 1.2        # tầm đánh
var hit_cd := 0.6       # giây giữa hai đòn của một lính
var color := Color(1, 1, 1)

var timer := 999.0
var minions: Array = []   # {node, target, left, cd}

func _physics_process(delta: float) -> void:
	timer += delta
	if minions.size() < want_count() and timer >= player.cd(interval):
		timer = 0.0
		for i in want_count() - minions.size():
			_spawn(i)
		Sound.play(get_tree(), "pick", 0.1)
	for i in range(minions.size() - 1, -1, -1):
		var m: Dictionary = minions[i]
		var node: Node3D = m["node"]
		m["left"] -= delta
		m["cd"] -= delta
		if m["left"] <= 0.0:
			Fx.burst(get_tree().current_scene, node.global_position + Vector3(0, 0.5, 0), color, 6, 0.15, 3.0, 0.35)
			node.queue_free()
			minions.remove_at(i)
			continue
		_tick_minion(m, delta)

func want_count() -> int:
	return count + int(player.amount_bonus) + int(player.summon_bonus)

func summon_damage() -> float:
	return damage * player.damage_mult * player.summon_mult

# Mặc định: chạy tới quái gần nhất, trong tầm thì đánh; không có quái thì chạy theo người chơi
func _tick_minion(m: Dictionary, delta: float) -> void:
	var node: Node3D = m["node"]
	var tg = m["target"]
	if not is_instance_valid(tg) or tg.health <= 0.0:
		tg = _nearest(node.global_position, 12.0)
		m["target"] = tg
	var goal: Vector3 = player.global_position + Vector3(sin(m["left"]) * 1.5, 0, cos(m["left"]) * 1.5)
	if tg != null:
		goal = tg.global_position
	var to := goal - node.global_position
	to.y = 0.0
	var dist := to.length()
	if dist > reach * 0.8:
		node.global_position += to / maxf(dist, 0.001) * minf(speed_move * delta, dist)
		node.rotation.y = lerp_angle(node.rotation.y, atan2(-to.x, -to.z), minf(delta * 10.0, 1.0))
	node.position.y = absf(sin(m["left"] * 9.0)) * 0.12   # nhún nhảy khi chạy
	if tg != null and dist <= reach and m["cd"] <= 0.0:
		m["cd"] = hit_cd
		_strike(m, tg)

func _strike(m: Dictionary, tg: Node3D) -> void:
	player.deal_damage(tg, summon_damage(), self)
	Fx.burst(get_tree().current_scene, tg.global_position + Vector3(0, 0.5, 0), color, 4, 0.1, 4.0, 0.2)
	var node: Node3D = m["node"]
	node.scale = Vector3(1.25, 0.8, 1.25) * node.get_meta("base_scale", 1.0)
	node.create_tween().tween_property(node, "scale", Vector3.ONE * node.get_meta("base_scale", 1.0), 0.15)

func _nearest(from: Vector3, max_d: float) -> Node3D:
	var best: Node3D = null
	var bd := max_d
	for e: Node3D in get_tree().get_nodes_in_group("enemy"):
		if not "is_elite" in e:
			continue
		var d := e.global_position.distance_to(from)
		if d < bd:
			bd = d
			best = e
	return best

func _spawn(i: int) -> void:
	var holder := Node3D.new()
	holder.top_level = true
	add_child(holder)
	_make_body(holder)
	var a := TAU * i / maxf(want_count(), 1) + randf()
	holder.global_position = player.global_position + Vector3(cos(a), 0, sin(a)) * 1.2
	holder.global_position.y = 0.0
	holder.set_meta("base_scale", 1.0)
	Fx.burst(get_tree().current_scene, holder.global_position + Vector3(0, 0.4, 0), color, 8, 0.18, 3.0, 0.4)
	Fx.ring(get_tree().current_scene, holder.global_position + Vector3(0, 0.05, 0), 0.8, color, 0.35)
	minions.append({"node": holder, "target": null, "left": player.dur(life) * player.summon_life, "cd": 0.3})

# Lớp con dựng hình lính
func _make_body(_holder: Node3D) -> void:
	pass

# Gắn mô hình Blender (assets/models/weapons/<kind>.glb); trả false nếu chưa có để lớp con tự dựng khối
func _model(h: Node3D, kind: String, size: float, tint: Color = Color.WHITE, glow: float = 0.0) -> bool:
	var mi := Models.make(kind, size, tint, glow)
	if mi == null:
		return false
	h.add_child(mi)
	return true

func _box(parent: Node3D, size: Vector3, pos: Vector3, col: Color, glow: float = 0.3) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var b := BoxMesh.new()
	b.size = size
	mi.mesh = b
	mi.material_override = Fx.glow_mat(col, glow)
	mi.position = pos
	parent.add_child(mi)
	return mi
